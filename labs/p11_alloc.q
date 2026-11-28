/ P11 · the allocator and the node. Two modes:
/   -mode cliff  the power-of-two cliff, then heap vs used (run.sh runs it under -g 0 and -g 1)
/   -mode grow   grow the heap 1 GiB at a time (-gb) and watch which node it lands on
/   cd ~/Code/close-to-the-metal/labs && ./run.sh p11
\l common.q
.p11.cliff:{
  -1 "longs  bytes reported by \\ts";
  {-1 string[x],"   ",string last system"ts ",string[x],"?10";} each 4090+til 10;
  st:{-1 x,": used heap = "," " sv string .Q.w[]`used`heap;};
  st"start";
  `a set til 100000000; st"after a:til 1e8";
  delete a from `.; st"after delete";
  .Q.gc[]; st"after .Q.gc[]";
  exit 0}
.p11.grow:{
  .g.l:();
  step:{[i] .g.l,:enlist .lab.gib?100f; if[0=(i+1) mod 4; -1 "== ",string[i+1]," GiB"; -1 .lab.numa[]]};
  step each til "J"$.lab.arg[`gb;"16"];
  exit 0}
.lab.go[`.p11;`mode;"cliff"]
