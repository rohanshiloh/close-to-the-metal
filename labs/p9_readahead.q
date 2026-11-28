/ P9 · page cache and read-ahead for one mapped column. Three modes:
/   -mode make   write one column of floats (default 2 GiB) under -dir
/   -mode seq    one sequential scan of the mapped column
/   -mode rand   one random gather of 1M elements
/   cd ~/Code/close-to-the-metal/labs && ./run.sh p9
\l common.q
dir:.lab.arg[`dir;"/tmp/p9"]; tag:.lab.arg[`tag;"run"]
.p9.make:{
  system"mkdir -p ",dir;
  (hsym `$dir,"/px") set (("J"$.lab.arg[`gb;"2"])*.lab.gib)?100f;
  -1 "wrote ",dir,"/px"; exit 0}
.p9.read:{[m]
  v:get hsym `$dir,"/px"; idx:1000000?count v;
  ms:$[m~"seq"; .lab.ns[sum;v;1]; .lab.ns[{x y}[v];idx;1]]%1e6;
  -1 tag," ",m,": ",string[ms]," ms";
  .lab.out["p9_",tag,"_",m;([] tag:enlist`$tag; mode:enlist`$m; ms:enlist ms)]; exit 0}
.p9.seq:{.p9.read"seq"}
.p9.rand:{.p9.read"rand"}
.lab.go[`.p9;`mode;"seq"]
