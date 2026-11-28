/ P3 · the first-touch trap and its fix: load on node 0, move the threads, then move the pages.
/   cd ~/Code/close-to-the-metal/labs && ./run.sh p3
\l common.q
.work.init[]
cpus1:.lab.arg[`cpus1;first .lab.sh"cat /sys/devices/system/node/node1/cpulist"]
r1:.work.run`local
-1 "moving every thread to node 1 (",cpus1,"); the pages stay on node 0";
.lab.sh"taskset -a -cp ",cpus1," ",string .z.i;
r2:.work.run`remote
-1 .lab.numa[];
-1 "migrating this process's pages from node 0 to node 1";
.lab.sh"migratepages ",string[.z.i]," 0 1";
r3:.work.run`migrated
-1 .lab.numa[];
show r:r1,r2,r3
.lab.out["p3_firsttouch";r]
exit 0
