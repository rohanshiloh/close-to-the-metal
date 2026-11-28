# Close to the Metal — build plan

Working title: *Close to the Metal — x86, NUMA and Linux beneath q/kdb+* (repo slug `close-to-the-metal`).
Style: Tufte sidenotes, key-concept boxes and dark/light theme from *The Order & Trade Lifecycle*. Lab cards and Run It steps from *Sharded Ticks* and *Anatomy of a Fill*.
## Target host: 2 × Intel Xeon Gold 6442Y (Sapphire Rapids, Q1'23)

Source: Intel ARK. Each socket has:

- 24 cores / 48 threads, on one MCC die
- 2.6 GHz base, 4.0 GHz max turbo, 225 W TDP
- 60 MB L3 (2.5 MB per core), plus 2 MB L2 and 48K/32K L1 per core
- 3 UPI links at 16 GT/s; Gold parts scale to 2 sockets
- 8 × DDR5-4800 at 1DPC (4400 at 2DPC), ≈ 307 GB/s peak per socket
- 80 PCIe 5.0 lanes
- Speed Select:
  - SST-PP profiles: 24 cores @ 2.6, 20 @ 2.7, 16 @ 2.9
  - SST-BF: 8 high-priority cores @ 2.8 GHz, 16 low-priority
- Accelerators by default: DSA × 1; QAT, IAA and DLB are 0 (On Demand)
- RDT (CAT/MBA) and AMX are present
- Box: 48 cores, 96 logical CPUs. With SNC2 enabled it shows 4 NUMA nodes.

Fig. 1 is now drawn for this part. Still wanted from the box (exact CPU numbering, DIMM population, SNC setting, which NIC/NVMe sit on which node):
`lscpu -e`, `numactl -H`, `lstopo-no-graphics`, `dmidecode -t memory`, `lspci -tv`.

## Status

- [x] Fig. 1: the complete machine. Panel A is the board, B the PCIe devices, C one core, D the latency ladder and E virtual memory.
- [x] Fig. 1 recalibrated to the 6442Y. The core count, L3, UPI, SST and accelerators all match ARK.
- [x] References: all 14 sources supplied, plus the kernel-bypass primer and Intel ARK. The Medium page could not be fetched (Medium blocked it). The HN thread is flagged as read-with-salt.
- [x] Built: §1–15 in index.html. 15 figures, margin notes and key-concept boxes, three command tables (observe / change / q side), Run It, labs P1–P13 and D1–D9, Ten Ways to Get This Wrong, Five Rules, references.
- [x] Lab sources in labs/ (17 files): one q file per lab (-role / -mode), common.q, and run.sh <lab> for every multi-process or multi-setting lab.
- [x] Removed the CosmicLearn references and the Intel ARK reference.
- [ ] Run P1 on the host and replace the illustrative curves in Figs. 3–5 and the latencies in Fig. 1 with measured ones.
- [ ] P13 (DSA) is design notes only: it needs a C shim.

## Diagrams

1. **The machine** (built): sockets, DIMMs/channels, IMCs, mesh tiles (core, L1, L2, L3 slice, CHA), PCU, PCIe/CXL, UPI, PCH, NIC/NVMe/CXL/GPU, core internals, latency ladder, VA→PA path.
2. **A q vector meets a cache line**: header and 8 longs per 64 B line; simple list vs mixed list (pointer chase); why `0h` costs 4×.
3. **The cache cliffs**: measured throughput of `sum`/`+`/`deltas` vs vector size, 4 KB → 16 GB, with plateaus at L1/L2/L3/DRAM. Drawn from Lab P1 output.
4. **Prefetch & memory-level parallelism**: sequential scan vs random gather; 16 fill buffers; Little's law (bandwidth = lines in flight × 64 B ÷ latency).
5. **NUMA policies side by side**: default (local-then-spill), `--membind`, `--preferred`, `--interleave`, with page placement per node; first-touch trap.
6. **The page walk in detail**: CR3 → PML4 → PDPT → PD → PT; TLB reach at 4 KB / 2 MB / 1 GB; THP `always`/`madvise`/`never`.
7. **mmap and the page cache for an HDB column**: query → minor/major fault → page cache → NVMe → DMA; read-ahead window; cold vs warm.
8. **q's buddy allocator**: power-of-two blocks, the 4094→4095 longs cliff, `used` vs `heap` vs `peak`, `-g 0`/`-g 1`/`.Q.gc[]`, and which NUMA node the heap lands on.
9. **The placement map**: an ideal 2-socket layout. FH and TP on the NIC's node; RDB `--membind`; HDB pool split by `--preferred`; gateway; IRQs and housekeeping cores; isolated cores.
10. **SMT**: two threads, one set of ports. When siblings help (I/O wait) and when they hurt (vector compute).
11. **The network receive path** (draws on the kernel-bypass primer): NIC DMA → DDIO into L3 → IRQ → softirq/NAPI → socket buffer → `copy_to_user` → wake-up → q `.z.ps`. Each step is marked with the counter that sees it (`/proc/interrupts`, `%soft` in mpstat, `cswch` in pidstat). A side strip shows Linux-native busy polling (`net.core.busy_poll`, `SO_BUSY_POLL`) and notes that full bypass (Onload, DPDK) lives upstream of q, in the feed handler.
12. **Storage layout**: segmented HDB across NVMe on both sockets, `par.txt`, threads per drive, NVMe queue → CPU mapping.
13. **Roofline for q primitives**: arithmetic intensity vs GB/s. Which primitives are memory-bound (nearly all), and why `-s` stops scaling at the memory wall.
14. **Frequency and power**: P-states, turbo bins vs active cores, C-state exit latency, uncore frequency; why a latency-critical process idles badly.
15. **SST-BF core map**: which 8 cores on each socket are high-priority (from `/sys/devices/system/cpu/cpu*/cpufreq/base_frequency`), and the TP, FH and RDB placement that follows from it.
16. **Degradation signal map**: each component in Fig. 1 coloured by the counter or log that reveals its failure (EDAC, MCE, SMART, PCIe link width, thermal throttle, ethtool drops).

## Margin notes / key-concept boxes

Socket vs core vs logical CPU (written) · cache line and spatial locality · temporal locality · hardware prefetchers (L1 IP, L2 streamer, adjacent line) · memory-level parallelism and fill buffers · bandwidth vs latency (Little's law) · NUMA local vs remote · first-touch placement · interleave ≠ default policy · sub-NUMA clustering (SNC2/4) · UPI and coherence traffic (MESIF, snoop filter) · TLB and page walk · huge pages vs THP and khugepaged/compaction stalls · page cache and mmap · minor vs major faults · q buddy allocator and power-of-two cliffs · copy-on-write and reference counts · `-g` and `.Q.gc[]` · SMT sibling contention · turbo, P-states and C-states · AVX-512 frequency licence (smaller on SPR than SKX) · PCIe lanes and device locality · DMA, IRQ and softirq · DDIO · tsc clocksource and vDSO time · CXL memory tiers · false sharing (for C shims and peach writing adjacent slots) · Intel RDT / cache allocation (CAT) · roofline · interrupts vs polling (from the primer) · `SO_BUSY_POLL` / `net.core.busy_poll` · SST-BF and SST-PP on the 6442Y · tail latency: report p99/p99.9, not the mean (primer) · TMA top-down buckets (retiring, bad speculation, frontend-bound, backend-bound → memory-bound) · why q is "mechanically sympathetic" and where it is not (each/over, mixed lists, symbol interning).

## Command reference table (to build)

Columns: command · key options · what it tells you · which part of Fig. 1 · q-side counterpart.

- **Topology**: `lscpu` (`-e`, `--extended=CPU,NODE,SOCKET,CORE,CACHE`), `lstopo`/`lstopo-no-graphics` (`--of svg`), `numactl -H`, `lspci -tv` / `lspci -vv` (LnkCap/LnkSta), `dmidecode -t memory|processor`, `/sys/devices/system/node/*`, `/sys/devices/system/cpu/cpu*/topology/thread_siblings_list`, `cat /sys/class/net/*/device/numa_node`.
- **Placement**: `taskset -c` / `-p`, `numactl` (`-N/--cpunodebind`, `-m/--membind`, `--preferred`, `--interleave`, `-C/--physcpubind`, `-s`), `chrt -f`, cgroup v2 `cpuset.cpus`/`cpuset.mems`, `isolcpus=` / `nohz_full=` / `rcu_nocbs=` kernel args, IRQ affinity (`/proc/irq/*/smp_affinity_list`, `irqbalance --banirq`).
- **CPU & cache observation**: `perf stat -e cycles,instructions,cache-misses,LLC-load-misses,dTLB-load-misses -p`, `perf record -g` / `perf top -p`, `perf c2c` (false sharing), `perf mem`, `turbostat`, Intel PCM (`pcm`, `pcm-memory`, `pcm-numa`, `pcm-pcie`), `mpstat -P ALL 1`, `pidstat -u -w -t -p`.
- **Memory**: `numastat -m` / `-p PID`, `/proc/PID/numa_maps`, `/proc/meminfo` (AnonHugePages, HugePages_*), THP sysfs (`enabled`, `defrag`, `khugepaged/*`), `/proc/vmstat` (thp_*, compact_stall, numa_hit/miss/foreign), `vmstat 1` (si/so, free, cache; probably what "vstats" meant), `sysctl vm.swappiness vm.max_map_count vm.zone_reclaim_mode kernel.numa_balancing`, `/proc/pressure/{cpu,memory,io}`.
- **Storage**: `iostat -x 1` (r_await, aqu-sz, %util), `blockdev --getra/--setra`, `lsblk -t` (scheduler, rotational), `cat /sys/block/*/queue/scheduler`, `fio`, `nvme smart-log`, `smartctl -a`, `echo 3 > /proc/sys/vm/drop_caches` (lab use only), `vmtouch`, KX `nano`.
- **Network**: `ethtool -l/-g/-c/-S`, `ethtool -i`, `/proc/interrupts`, `/proc/net/softnet_stat`, `ss -tinm`, `sysctl net.core.*`.
- **Power & clocks**: `cpupower frequency-info` / `frequency-set -g performance`, `cpupower idle-info` / `idle-set -D`, `x86_energy_perf_policy`, `/sys/devices/system/clocksource/clocksource0/current_clocksource`, `chronyc tracking`.
- **RAS / health**: `dmesg -T`, `journalctl -k`, `ras-mc-ctl --summary/--errors`, EDAC `/sys/devices/system/edac/mc/*/{ce,ue}_count`, `mcelog`, `ipmitool sensor`/`sel list`.
- **q side**: `\t`, `\t:n`, `\ts`, `.Q.w[]` (used, heap, peak, wmax, mmap, mphy, syms, symw), `\w`, `-w`, `-g`, `.Q.gc[]`, `-s` / `\s`, `peach`, `.Q.fc`, `.z.c`, `.z.i` (for `numastat -p .z.i`), `system`, `-19!` / `.z.zd` (compression), `-21!` (compression stats), `.z.W` (output queues), `.z.ts`, `.z.p` for jitter.

### Linux observation tools → what hardware they measure

Each tool maps to the component of Fig. 1 it shows, and to the q symptom it explains.

| Tool | Key options | Columns that matter | Hardware it measures (Fig. 1) |
|---|---|---|---|
| `vmstat` | `1`, `-w`, `-S M`, `-s`, `-d` | `r` (run queue), `b` (D-state), `si/so`, `free/buff/cache`, `bi/bo`, `in`, `cs`, `us sy id wa st` | Cores (runnable vs busy), DRAM (free, page cache), swap device, block I/O, interrupt and context-switch rate |
| `pidstat` | `-u -t -p PID 1`, `-w`, `-r`, `-d`, `-h` | `%usr %system %wait CPU`, `cswch/s nvcswch/s`, `minflt/s majflt/s RSS`, `kB_rd/s kB_wr/s iodelay` | Per q process and thread: which logical CPU it ran on, scheduler interference (`nvcswch`), page faults (TLB/page cache, panel E), disk reads per process |
| `iostat` | `-x 1`, `-c`, `-p ALL`, `-z` | `r/s rkB/s r_await aqu-sz %util`, `%iowait %steal` | NVMe queues and block layer (panel B); device saturation and latency per drive in a segmented HDB |
| `mpstat` | `-P ALL 1`, `-I SUM/CPU` | `%usr %sys %iowait %irq %soft %idle` per CPU | Which logical CPUs take IRQs and softirqs. Shows NIC interrupts landing on the TP's core. |
| `sar` | `-u -P ALL`, `-q`, `-r`, `-B`, `-W`, `-n DEV,EDEV`, `-d` | run queue/load; memory; `pgmajfault/s`; swapping; NIC rx/tx and errors | History of all of the above (sysstat collector). Use it for "when did it get slow". |
| `numastat` | `-m`, `-p PID`, `-n` | per-node `MemFree`, `FilePages`, process pages per node, `numa_miss/foreign` | DRAM per NUMA node, and remote allocation (panel A, UPI) |
| `turbostat` | `--interval 1`, `--show Busy%,Bzy_MHz,CPU%c6,PkgTmp,PkgWatt` | Busy%, actual MHz, C-state residency, package temp and power | PCU: frequency, throttling, C-states, SST-BF cores at 2.8 GHz |
| `perf stat` | `-e cycles,instructions,LLC-load-misses,dTLB-load-misses,cycle_activity.stalls_l3_miss -p PID`, `-a -A` | IPC, miss rates, stall cycles | The core and caches (panels C/D); TLB (panel E) |
| `perf c2c` / `perf mem` | `record -p PID`, `report` | HITM lines, load-latency buckets | Cache-line contention between cores and sockets; where loads are served from |
| `pcm` / `pcm-memory` / `pcm-numa` / `pcm-pcie` | `1` | per-channel DRAM GB/s, local vs remote, UPI utilisation, PCIe traffic | IMCs, UPI links and PCIe root ports directly (Intel PCM) |
| `ethtool` | `-S`, `-l`, `-g`, `-c`, `-i` | `rx_missed`, ring sizes, queue count, coalescing | NIC rings and queues (panel B) |
| `/proc/interrupts`, `/proc/net/softnet_stat` | `watch -d` | per-CPU IRQ counts, `dropped`, `time_squeeze` | IRQ placement; softirq overload |
| `/proc/pressure/{cpu,memory,io}` | `cat` | `some/full avg10` | Time stalled waiting for each resource (PSI) |
| `free`, `top`/`htop` | `free -m`; htop with the NUMA and CPU columns | used/cache/available; per-thread CPU | Quick look only |
| `lscpu`, `lstopo`, `numactl -H`, `lspci -vv`, `dmidecode` | `-e`; `--of svg`; LnkSta vs LnkCap | topology, distances, PCIe link width and speed, DIMM population | The static map that Fig. 1 is drawn from |

## Labs: hardware performance (not "use peach")

- **P1 · The cache ladder from q.** Sweep vector size 4 KB → 16 GB through `sum`, `+`, `deltas` and a random gather. Plot ns/element. Read L1/L2/L3/DRAM sizes off the cliffs and check them against `lscpu`. Fills Fig. 1 panel D with real numbers.
- **P2 · NUMA placement, measured.** One RDB-style workload run unbound, under `-N0 -m0`, under `-N0 -m1` (deliberately remote), under `--interleave=all` and under `--preferred`. Measure with `\t`, `numastat -p`, `perf stat`. Reproduce KX's ~34% unbound penalty, or refute it.
- **P3 · The first-touch trap.** Load a table in a process bound to node 0, then migrate the CPUs to node 1 (`taskset -p`). Memory stays remote. Fix it with `migratepages` / `numactl --membind` at start, and show the before/after.
- **P4 · Memory bandwidth wall.** A STREAM-like q kernel under `-s 1..N`. Find the thread count where DRAM bandwidth saturates; compare 1 vs 2 sockets and SNC on/off; confirm with `pcm-memory`.
- **P5 · TLB and huge pages.** A random gather over a 4–32 GB vector with THP `never` / `madvise` / `always`. Measure `dTLB-load-misses` and page-walk cycles, and watch compaction stalls in `/proc/vmstat`.
- **P6 · SMT: sibling vs separate core.** Two compute-bound q processes on hyperthread siblings vs separate physical cores, and `-s` sized to logical vs physical. Measure IPC with `perf stat`.
- **P7 · Cache partitioning (Intel RDT/CAT).** A noisy-neighbour HDB scan evicting a TP/CEP process's L3. Isolate it with `resctrl` / `pqos`, measure the tail of `.u.upd` latency before and after.
- **P8 · Latency-critical tickerplant.** TP on an SST-BF high-priority core on the NIC's node, isolated core (`isolcpus`/`nohz_full`), IRQs moved off it, `performance` governor, deep C-states off, `tsc` clocksource. Measure the loopback publish→`upd` latency histogram (p50/p99/p99.9) for each step added. The final step adds Linux busy polling (`net.core.busy_poll`/`busy_read`) on the TP's socket. Vendor bypass stacks are out of scope.
- **P9 · Page cache and read-ahead for the HDB.** Cold vs warm partition scans; `blockdev --setra` sweep; `p#` sym layout for sequential reads vs scattered access. Compare against `nano` seq/reread numbers.
- **P10 · Segmented HDB across drives and sockets.** `par.txt` over NVMe devices on both sockets, with secondary threads pinned per socket so reads stay local. Compare `nano multiproc.sh` scaling with q query scaling.
- **P11 · The allocator and the node.** Power-of-two cliffs (4094 vs 4095 longs), `-g 0` vs `-g 1`, `.Q.gc[]`. Show the heap filling node 0 and spilling to node 1 (`numastat -p`) as `used` grows, and use `-w` to keep it local.
- **P13 · DSA for bulk copies (stretch).** The 6442Y ships one DSA device. Test whether offloading large memcpy work (e.g. EOD save buffers, via a C shim) frees core cycles, against plain `memcpy`. Measure, don't assume.
- **P12 · Compression as a hardware trade.** `-19!` with lz4/zstd/qipc on the same partition. When it is I/O-bound compression wins; when it is CPU-bound it loses. Find the crossover with `iostat` + `perf`. (Also check the KDB-X note on IPC compression via `.Q.ipc`.)

## Labs: detecting hardware degradation

- **D1 · Host fingerprint.** A q micro-benchmark suite (cache ladder, bandwidth, IPC loopback, `nano`) written daily to a kdb+ table per host. Alert on drift against a rolling baseline. This is the harness the other D-labs feed.
- **D2 · Thermal and frequency throttling.** A fixed-work q loop timed on `.z.ts`, set against `turbostat` frequency and package temperature, and `perf stat` cycles vs ref-cycles. Detect a host that is quietly running at a lower clock.
- **D3 · Memory errors and lost channels.** EDAC CE/UE counters, `ras-mc-ctl`, `mcelog`, and `dmidecode` to show a missing or degraded DIMM. Pair them with a P4 bandwidth drop as the q-visible symptom.
- **D4 · PCIe link downgrade.** `lspci -vv` LnkSta vs LnkCap (x16→x8, Gen5→Gen3) on the NIC and NVMe. The q symptom is an `nano` read ceiling or a drop in feed throughput.
- **D5 · Storage wear and latency.** `nvme smart-log` (media errors, percentage used, temperature), `iostat` await percentiles, and per-partition q read times flagging a slow drive in a segmented HDB.
- **D6 · NIC drops and softirq saturation.** `ethtool -S` (rx_missed, ring overflows), `/proc/net/softnet_stat`, and IRQs landing on the wrong node, correlated with TP gaps and `.z.W` growth.
- **D7 · Memory pressure creep.** PSI, swap-in/out, compaction stalls, THP collapse and `numa_miss`, tracked against `.Q.w[]` and `numastat -p` over a trading day.
- **D8 · Scheduler interference.** Run-queue latency, involuntary context switches (`pidstat -w`) and steal time in VMs, measured with `.z.p` jitter on an isolated vs non-isolated core.
- **D9 · Clock health.** A clocksource fallback from `tsc` to `hpet` (`dmesg`, "clocksource unstable"), and chrony offset. The q symptom is timestamp jumps and slower `.z.p` calls.

## Needed from the host

```
cd ~ && lscpu; numactl -H; lstopo-no-graphics --no-io; \
  sudo dmidecode -t memory | grep -E 'Locator|Size|Speed' ; lspci -tv; uname -r; \
  cat /sys/kernel/mm/transparent_hugepage/enabled
```
