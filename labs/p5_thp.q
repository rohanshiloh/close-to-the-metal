/ P5 · TLB reach: a random gather over a large vector; run.sh repeats it under each THP mode.
/   cd ~/Code/close-to-the-metal/labs && ./run.sh p5
\l common.q
gb:"J"$.lab.arg[`gb;"8"]
n:gb*.lab.gib
v:n?1.0; idx:(n div 8)?n
ns:.lab.ns[{x y}[v];idx;3]%count idx
-1 "ns per random element: ",string ns;
-1 .lab.sh"grep -E 'Rss|AnonHugePages' /proc/",string[.z.i],"/smaps_rollup";
mode:first .lab.sh"cat /sys/kernel/mm/transparent_hugepage/enabled"
.lab.out["p5_",.lab.arg[`tag;"run"];([] thp:enlist mode; nsPerElem:enlist ns)]
exit 0
