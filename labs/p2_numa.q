/ P2 · one RDB-style workload under whatever NUMA policy it was started with.
/   cd ~/Code/close-to-the-metal/labs && ./run.sh p2        (runs it under five policies)
\l common.q
.work.init[]
tag:`$.lab.arg[`tag;"run"]
show r:.work.run tag
-1 .lab.numa[];
.lab.out["p2_",string tag;r]
exit 0
