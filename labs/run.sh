#!/usr/bin/env bash
# run.sh <lab> — runs one lab, including every restart and setting change it needs.
#   cd ~/Code/close-to-the-metal/labs && ./run.sh p2
# Settings are environment variables, e.g.  S=8 ./run.sh p2   or   SUBCPU=5 PUBCPU=6 ./run.sh p8
set -euo pipefail
cd "$(dirname "$0")"
drop(){ sync; echo 3 | sudo tee /proc/sys/vm/drop_caches >/dev/null; }

p1(){ numactl -N 0 -m 0 q p1_ladder.q -s 0 -max "${MAX:-33}" -q; }

p2(){ S=${S:-8}
  echo "== unbound"; q p2_numa.q -s "$S" -tag unbound -q
  for p in "local:-N 0 -m 0" "remote:-N 0 -m 1" "preferred:-N 0 --preferred=0" "interleave:-N 0 --interleave=all"; do
    tag=${p%%:*}; echo "== $tag"; numactl ${p#*:} q p2_numa.q -s "$S" -tag "$tag" -q
  done; }

p3(){ numactl -N 0 q p3_firsttouch.q -s 8 -q; }

p4(){ numactl -N 0 -m 0 q p4_bandwidth.q -s 24 -tag node0 -q
  numactl --interleave=all q p4_bandwidth.q -s 48 -tag both -q; }

p5(){ THP=/sys/kernel/mm/transparent_hugepage/enabled
  orig=$(grep -o '\[[a-z]*\]' $THP | tr -d '[]')
  trap 'echo "$orig" | sudo tee $THP >/dev/null' EXIT
  for m in never always; do
    echo $m | sudo tee $THP >/dev/null; echo "== THP $m"
    perf stat -e "${EVENTS:-cycles,dTLB-load-misses,dtlb_load_misses.walk_active}" \
      numactl -N 0 -m 0 q p5_thp.q -s 0 -tag "$m" -q
  done; }

p6(){ A=${A:-4}; B=${B:-5}
  SIB=$(tr '-' ',' < /sys/devices/system/cpu/cpu$A/topology/thread_siblings_list | tr ',' '\n' | grep -vx "$A" | head -1)
  echo "cpu $A: sibling $SIB, separate core $B"
  two(){ taskset -c "$2" q p6_smt.q -s 0 -tag "$1_a" -q & taskset -c "$3" q p6_smt.q -s 0 -tag "$1_b" -q & wait; }
  echo "== alone";          taskset -c "$A" q p6_smt.q -s 0 -tag alone -q
  echo "== SMT siblings";   two siblings "$A" "$SIB"
  echo "== separate cores"; two separate "$A" "$B"; }

p7(){ V=${V:-4}; G=${G:-6}; R=/sys/fs/resctrl
  mountpoint -q $R || sudo mount -t resctrl resctrl $R
  full=$((16#$(cat $R/info/L3/cbm_mask))); n=0; while (( (full >> n) & 1 )); do n=$((n+1)); done
  half=$(( n / 2 ))
  vmask=$(printf '%x' $(( (1 << half) - 1 ))); amask=$(printf '%x' $(( full & ~((1 << half) - 1) )))
  dom=$(cat /sys/devices/system/cpu/cpu$V/cache/index3/id)
  echo "L3 has $n ways: victim $vmask, aggressor $amask, cache domain $dom"
  trap 'kill ${AG:-} 2>/dev/null || true; sudo rmdir $R/victim $R/aggr 2>/dev/null || true' EXIT
  victim(){ taskset -c $V q p7_cat.q -role victim -s 0 -tag "$1" -q; }
  echo "== victim alone"; victim alone
  taskset -c $G q p7_cat.q -role aggressor -s 0 -q & AG=$!; sleep 5
  echo "== victim + aggressor, shared"; victim shared
  sudo mkdir -p $R/victim $R/aggr
  echo "L3:$dom=$vmask" | sudo tee $R/victim/schemata >/dev/null
  echo "L3:$dom=$amask" | sudo tee $R/aggr/schemata   >/dev/null
  echo $V | sudo tee $R/victim/cpus_list >/dev/null
  echo $G | sudo tee $R/aggr/cpus_list   >/dev/null
  echo "== victim + aggressor, partitioned"; victim partitioned; }

p8(){ SUBCPU=${SUBCPU:-5}; PUBCPU=${PUBCPU:-6}; N=${N:-200000}
  GOV=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor)
  trap 'sudo cpupower frequency-set -g "$GOV" >/dev/null; sudo cpupower idle-set -E >/dev/null' EXIT
  step(){ tag=$1; to=$2; S=""; P=""
    if [ "$3" = yes ]; then S="taskset -c $SUBCPU"; P="taskset -c $PUBCPU"; fi
    $S q p8_latency.q -role sub -port 5010 -s 0 -q & SUB=$!; sleep 1
    $P q p8_latency.q -role pub -to "$to" -n "$N" -tag "$tag" -s 0 -q
    kill $SUB; wait $SUB 2>/dev/null || true; }
  step 1_baseline :localhost:5010 no
  step 2_pinned   :localhost:5010 yes
  step 3_unix     :unix://5010    yes
  sudo cpupower frequency-set -g performance >/dev/null
  step 4_governor :unix://5010    yes
  sudo cpupower idle-set -D 2 >/dev/null
  step 5_cstates  :unix://5010    yes; }

p9(){ DIR=${DIR:-/data/p9}
  [ -f "$DIR/px" ] || q p9_readahead.q -mode make -dir "$DIR" -q
  dev=$(findmnt -no SOURCE --target "$DIR"); orig=$(sudo blockdev --getra "$dev")
  trap 'sudo blockdev --setra "$orig" "$dev"' EXIT
  for ra in 128 512 2048 8192 32768; do
    sudo blockdev --setra $ra "$dev"
    for m in seq rand; do drop; q p9_readahead.q -mode $m -dir "$DIR" -tag ra$ra -s 0 -q; done
  done
  q p9_readahead.q -mode seq -dir "$DIR" -tag prewarm -s 0 -q
  echo "== warm: the page cache already holds the file"
  for m in seq rand; do q p9_readahead.q -mode $m -dir "$DIR" -tag warm -s 0 -q; done; }

p10(){ : "${SEG0:?space-separated segment dirs on socket-0 drives}" "${SEG1:?segment dirs on socket-1 drives}"
  ROOT=${ROOT:-/data/p10}
  [ -f "$ROOT/par.txt" ] || q p10_segments.q -mode make -root "$ROOT" -segs "$(echo $SEG0 $SEG1 | tr ' ' ',')" -q
  for s in 0 4 8 16; do drop; q p10_segments.q -mode query -root "$ROOT" -tag all_s$s -s $s -q; done
  for n in 0 1; do mkdir -p "$ROOT$n"; cp "$ROOT/sym" "$ROOT$n/"; eval echo \$SEG$n | tr ' ' '\n' > "$ROOT$n/par.txt"; done
  drop; t0=$(date +%s%N)
  numactl -N 0 -m 0 q p10_segments.q -mode query -root "${ROOT}0" -tag split_node0 -s 8 -q &
  numactl -N 1 -m 1 q p10_segments.q -mode query -root "${ROOT}1" -tag split_node1 -s 8 -q &
  wait; echo "split wall time: $(( ($(date +%s%N) - t0) / 1000000 )) ms"; }

p11(){ for g in 0 1; do echo "== -g $g"; q p11_alloc.q -mode cliff -g $g -s 0 -q; done
  if [ -n "${GROW_GB:-}" ]; then
    echo "== grow, --preferred=0";  numactl -N 0 --preferred=0 q p11_alloc.q -mode grow -gb "$GROW_GB" -s 0 -q
    echo "== grow, -m 0 with -w";   numactl -N 0 -m 0 q p11_alloc.q -mode grow -gb "$GROW_GB" -w "${W:-32768}" -s 0 -q && rc=0 || rc=$?
    echo "q exit code: $rc (expected 1 with -w abort; W must be below node 0's free memory, or the OS refuses first and q reports 'wsfull)"
  fi; }

p12(){ DIR=${DIR:-/data/p12}
  [ -f "$DIR/none" ] || q p12_compress.q -mode write -dir "$DIR" -q
  for s in 0 8; do echo "== -s $s"
    for f in none lz4 zstd; do drop; q p12_compress.q -mode read -dir "$DIR" -f $f -s $s -q; done
  done; }

d1(){ DB=${DB:-/data/health}; q health.q -db "$DB" -s 0 -q; q alerts.q -db "$DB" -q; }

d5(){ q d5_partitions.q -root "${ROOT:-/data/p10}" -s 0 -q; }

lab=${1:-}
if [ -z "$lab" ] || ! declare -F "$lab" >/dev/null; then
  echo "usage: ./run.sh p1|p2|p3|p4|p5|p6|p7|p8|p9|p10|p11|p12|d1|d5"; exit 1
fi
"$lab"
