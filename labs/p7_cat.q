/ P7 · L3 partitioning. Two roles:
/   -role victim     random lookups into a 24 MiB vector: fits the 60 MB L3, not the 2 MB L2
/   -role aggressor  streams 2 GiB through the L3 until killed
/   cd ~/Code/close-to-the-metal/labs && ./run.sh p7
\l common.q
.p7.victim:{
  v:3145728?1.0; idx:100000?count v;
  ns:.lab.ns[{x y}[v];idx;2000]%count idx;
  tag:.lab.arg[`tag;"run"];
  -1 tag,": ",string[ns]," ns per lookup";
  .lab.out["p7_",tag;([] tag:enlist `$tag; nsPerLookup:enlist ns)];
  exit 0}
.p7.aggressor:{v:(2*.lab.gib)?1.0; while[1b; sum v]}
.lab.go[`.p7;`role;"victim"]
