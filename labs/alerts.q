/ alerts.q — what got worse since the last run, and what drifted from this host's own week
/   cd ~/Code/close-to-the-metal/labs && q alerts.q -db /data/health -q
\l common.q
system"l ",.lab.arg[`db;"health"]
d:update dv:v-prev v by host,probe,k from `time xasc select from hc
cur:select from d where time=(max;time) fby host
base:select med:med v by host,k from d where probe in `bench`sched, time>.z.p-7D
rise:select from cur where dv>0, (probe in `edac`nic)|(k like "*throttle*")|(k like "*media_errors")|(k like "*_gap")|k in `pswpin`pswpout`compact_stall
level:select from cur where ((k like "*crit_warn")&v>0)|((k like "*pct_used")&v>80)|((k like "*avg10")&v>10)|((k=`tsc)&v=0)|(k=`offset_us)&100<abs v
drift:select from (cur lj base) where probe in `bench`sched, ((((k like "*_ns")|k=`jitter_max_us))&v>1.25*med)|(k=`bw1_gbps)&v<0.8*med
a:(update rule:`rise from rise),(update rule:`level from level),update rule:`drift from delete med from drift
show $[count a; `rule`host`probe`k`v`dv xcols a; "no alerts"]
exit 0
