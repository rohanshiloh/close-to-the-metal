/ common.q — helpers shared by every lab:  \l common.q
.lab.home:first system"pwd"
.lab.gib:134217728                                   / floats or longs per GiB
.lab.arg:{[k;d] o:.Q.opt .z.x; $[k in key o; first o k; d]}
.lab.ns:{[f;x;reps] t0:.z.p; do[reps; f x]; (`long$.z.p-t0)%reps}   / mean ns per call
.lab.sh:{@[system;x;{()}]}                          / shell, empty on failure
.lab.numa:{.lab.sh"numastat -p ",string .z.i}
.lab.cpums:{10*sum "J"$13 14#" "vs first .lab.sh"cat /proc/",string[.z.i],"/stat"}
.lab.pct:{[v;p] s:asc v; s "j"$p*-1+count s}
.lab.out:{[name;t]
  system"mkdir -p ",.lab.home,"/results";
  f:hsym `$.lab.home,"/results/",name,".csv";
  f 0: csv 0: t; -1 "wrote results/",name,".csv";}
/ run the function named by -role or -mode in a lab's namespace, e.g. .lab.go[`.p7;`role;"victim"]
.lab.go:{[ns;a;d] r:`$.lab.arg[a;d];
  if[not r in 1_key ns; -2 "unknown -",string[a]," ",string[r],"; expected one of: "," " sv string 1_key ns; exit 1];
  ((value ns) r)[]}

/ the RDB-style workload shared by P2 and P3: one in-memory table, three queries
.work.init:{[] n:"J"$.lab.arg[`rows;"50000000"];
  `t set ([] sym:n?`3; px:n?100f; sz:1+n?1000; tm:asc n?0D06:30);}
.work.q:`vwapBySym`filterSum`bars5m!(
  {select vwap:sz wavg px by sym from t};
  {exec sum px*sz from t where sz>500};
  {select hi:max px, lo:min px by 5 xbar `minute$tm from t})
.work.run:{[tag] ([] tag:3#tag; query:key .work.q; ms:{.lab.ns[x;::;5]%1e6} each value .work.q)}
