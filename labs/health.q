/ health.q — hardware fingerprint and health probes, one row per measurement per run,
/ appended to the splayed table hc under -db. From cron, every five minutes:
/   */5 * * * * cd ~/Code/close-to-the-metal/labs && numactl -N 0 -m 0 q health.q -db /data/health -s 0 -q
\l common.q
db:.lab.arg[`db;"health"]
now:.z.p; host:`$string .z.h
.hc.r:([] time:`timestamp$(); host:`symbol$(); probe:`symbol$(); k:`symbol$(); v:`float$())
add:{[p;ks;vs] if[count ks,(); `.hc.r insert (count[ks]#now; count[ks]#host; count[ks]#p; ks,(); "f"$vs,())]}
num:{"F"$x}
hex:{16 sv "0123456789abcdef"?x}

/ D1 · fingerprint: a four-point ladder and single-core bandwidth
bench:{
  g:{[b] n:b div 8; v:n?1.0; i:n?n; .lab.ns[{x y}[v];i;1|8388608 div n]%n};
  add[`bench;`l1_ns`l2_ns`l3_ns`dram_ns; g each 16384 1048576 33554432 536870912];
  v:67108864?1.0;
  add[`bench;enlist`bw1_gbps;enlist (8*count v)%.lab.ns[sum;v;3]]}

/ D2 · frequency, thermal throttling, package temperature
freq:{
  f:num .lab.sh"cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq";
  if[count f; add[`freq;`mhz_min`mhz_med`mhz_max;(min f;med f;max f)%1000]];
  add[`freq;`throttle_core`throttle_pkg;
    (sum num .lab.sh"cat /sys/devices/system/cpu/cpu*/thermal_throttle/core_throttle_count";
     sum num .lab.sh"cat /sys/devices/system/cpu/cpu*/thermal_throttle/package_throttle_count")];
  t:num .lab.sh"for d in $(grep -l coretemp /sys/class/hwmon/*/name); do cat ${d%/name}/temp1_input; done";
  add[`freq;`$"pkg_temp_c",/:string til count t;t%1000]}

/ D3 · corrected and uncorrected memory errors per memory controller (EDAC)
edac:{
  m:.lab.sh"ls /sys/devices/system/edac/mc 2>/dev/null | grep ^mc";
  if[not count m; :()];
  ce:{"F"$first .lab.sh"cat /sys/devices/system/edac/mc/",x,"/ce_count"} each m;
  ue:{"F"$first .lab.sh"cat /sys/devices/system/edac/mc/",x,"/ue_count"} each m;
  add[`edac;(`$m,\:"_ce"),`$m,\:"_ue";ce,ue]}

/ D4 · PCIe links trained below their capability (width or speed gap)
pcie:{
  one:{[d] p:"/sys/bus/pci/devices/",d,"/";
    v:.lab.sh"cat ",p,"current_link_width ",p,"max_link_width ",p,"current_link_speed ",p,"max_link_speed 2>/dev/null";
    $[4=count v; (d;"F"$v 0;"F"$v 1;"F"$first " " vs v 2;"F"$first " " vs v 3); ()]};
  r:one each .lab.sh"ls /sys/bus/pci/devices";
  r:r where 0<count each r;
  r:r where 0<r[;2];
  if[not count r; :()];
  add[`pcie;`$r[;0],\:"_width_gap";r[;2]-r[;1]];
  add[`pcie;`$r[;0],\:"_speed_gap";r[;4]-r[;3]]}

/ D5 · NVMe health; needs passwordless sudo for nvme-cli, skipped otherwise
nvme:{
  ds:.lab.sh"ls /dev | grep -E '^nvme[0-9]+$'";
  {[d] j:.lab.sh"sudo -n nvme smart-log /dev/",d," -o json 2>/dev/null";
    if[not count j; :()];
    s:.j.k raze j;
    add[`nvme;`$d,/:("_media_errors";"_pct_used";"_temp_c";"_crit_warn");
      (s`media_errors;s`percent_used;s[`temperature]-273;s`critical_warning)]} each ds;}

/ D6 · NIC drops and softirq overload
nic:{
  ifs:.lab.sh"ls /sys/class/net | grep -v '^lo$'";
  ks:`rx_dropped`rx_errors`rx_missed_errors`rx_fifo_errors;
  {[i;ks] add[`nic;`$i,/:"_",/:string ks;{"F"$first .lab.sh"cat /sys/class/net/",x,"/statistics/",y}[i] each string ks]}[;ks] each ifs;
  w:" " vs' .lab.sh"cat /proc/net/softnet_stat";
  add[`nic;`softnet_dropped`softnet_squeeze;(sum hex each w[;1];sum hex each w[;2])]}

/ D7 · memory pressure: swap, compaction, NUMA misses, PSI
vm:{
  w:" " vs' .lab.sh"cat /proc/vmstat";
  d:(`$w[;0])!"F"$w[;1];
  ks:`numa_miss`numa_foreign`compact_stall`thp_fault_fallback`pgmajfault`pswpin`pswpout;
  add[`vmstat;ks;d ks];
  {[r] l:first .lab.sh"cat /proc/pressure/",r;
    add[`psi;enlist`$r,"_some_avg10";enlist "F"$last "=" vs (" " vs l)1]} each ("cpu";"memory";"io");}

/ D8 · scheduler interference: steal time, a spinning loop's worst gap, chosen PIDs' involuntary switches
jit:{[d] e:.z.p+d; p:.z.p; m:0; while[e>c:.z.p; m|:`long$c-p; p:c]; m}
sched:{
  f:{x where 0<count each x}" " vs first .lab.sh"grep '^cpu ' /proc/stat";
  add[`sched;enlist`steal_ticks;enlist "F"$f 8];
  add[`sched;enlist`jitter_max_us;enlist jit[0D00:00:00.2]%1e3];
  if[count p:.lab.arg[`pids;""];
    {add[`sched;enlist`$"nvcsw_",x;enlist "F"$last "\t" vs first .lab.sh"grep nonvoluntary_ctxt_switches /proc/",x,"/status"]} each "," vs p]}

/ D9 · clock: is the clocksource still tsc, and how far off does chrony think we are
clock:{
  add[`clock;enlist`tsc;enlist "f"$"tsc"~first .lab.sh"cat /sys/devices/system/clocksource/clocksource0/current_clocksource"];
  c:.lab.sh"chronyc -c tracking";
  if[count c; add[`clock;enlist`offset_us;enlist 1e6*"F"$("," vs first c)4]]}

{@[value x;::;{-1 "probe failed: ",x}]} each `bench`freq`edac`pcie`nvme`nic`vm`sched`clock;
system"mkdir -p ",db
(hsym `$db,"/hc/") upsert .Q.en[hsym `$db] .hc.r
-1 string[count .hc.r]," rows -> ",db,"/hc";
exit 0
