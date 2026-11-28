/ P10 · a date-partitioned HDB spread over segments by par.txt. Two modes:
/   -mode make   build it: -root, -segs comma-separated, -days, -rows
/   -mode query  load -root and time one map-reduce query over every partition
/   cd ~/Code/close-to-the-metal/labs && ./run.sh p10
\l common.q
root:.lab.arg[`root;"/data/p10"]
.p10.make:{
  segs:"," vs .lab.arg[`segs;"/tmp/p10/s0,/tmp/p10/s1"];
  rows:"J"$.lab.arg[`rows;"20000000"];
  system"mkdir -p ",root; {system"mkdir -p ",x} each segs;
  (hsym `$root,"/par.txt") 0: segs;
  mk:{[root;rows;d]
    t:([] sym:rows?`3; px:rows?100f; sz:1+rows?1000);
    p:.Q.par[hsym `$root;d;`t];
    (hsym `$string[p],"/") set .Q.en[hsym `$root;t];
    -1 string[d]," -> ",1_string p;}[root;rows];
  mk each 2024.01.01+til "J"$.lab.arg[`days;"20"];
  exit 0}
.p10.query:{
  tag:.lab.arg[`tag;"run"];
  system"l ",root;
  ms:.lab.ns[{select vwap:sz wavg px by date from t};::;1]%1e6;
  -1 tag,": ",string[ms]," ms with \\s ",string system"s";
  .lab.out["p10_",tag;([] tag:enlist`$tag; threads:enlist system"s"; ms:enlist ms)];
  exit 0}
.lab.go[`.p10;`mode;"query"]
