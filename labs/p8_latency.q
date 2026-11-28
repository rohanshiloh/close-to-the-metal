/ P8 · publish-to-receive latency. Two roles:
/   -role sub   listens on -port and records the latency of every message
/   -role pub   sends -n timestamped messages to -to at a fixed gap, each flushed at once
/   cd ~/Code/close-to-the-metal/labs && ./run.sh p8
\l common.q
.p8.lat:0#0j
upd:{[t;x] .p8.lat,:`long$.z.p-x}
report:{[tag]
  p:0.5 0.9 0.99 0.999 1;
  r:([] tag:count[p]#`$tag; pct:p; ns:.lab.pct[.p8.lat;p]);
  .lab.out["p8_",tag;r]; .p8.lat:0#0j; r}
.p8.sub:{system"p ",.lab.arg[`port;"5010"]}
.p8.pub:{
  h:hopen `$.lab.arg[`to;":localhost:5010"];
  n:"J"$.lab.arg[`n;"200000"];
  gap:"n"$1000*"J"$.lab.arg[`gapus;"20"];
  spin:{[d] e:.z.p+d; while[.z.p<e; ::]};
  send:{[h] neg[h](`upd;`t;.z.p); neg[h][]};
  do[2000; send h; spin gap];
  h".p8.lat:0#0j";                                 / discard the warm-up
  do[n; send h; spin gap];
  show h(`report;.lab.arg[`tag;"run"]);
  exit 0}
.lab.go[`.p8;`role;"sub"]
