/ P6 · a compute-bound kernel that lives in L2 (1 MiB of floats); run.sh pins pairs of it.
/   cd ~/Code/close-to-the-metal/labs && ./run.sh p6
\l common.q
v:131072?1.0
ns:.lab.ns[{sum exp x};v;2000]
tag:.lab.arg[`tag;"run"]
-1 tag,": ",string[ns%1e3]," us per call";
.lab.out["p6_",tag;([] tag:enlist `$tag; usPerCall:enlist ns%1e3)]
exit 0
