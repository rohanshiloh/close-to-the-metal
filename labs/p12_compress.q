/ P12 · compression as a hardware trade. Two modes:
/   -mode write  one tick-price column written uncompressed, lz4 (algorithm 4) and zstd (algorithm 5)
/   -mode read   cold read of one variant (-f none|lz4|zstd): wall time against CPU time
/   cd ~/Code/close-to-the-metal/labs && ./run.sh p12
\l common.q
dir:.lab.arg[`dir;"/data/p12"]
.p12.write:{
  system"mkdir -p ",dir;
  px:10000+sums -1+(("J"$.lab.arg[`gb;"2"])*.lab.gib)?3;     / a tick-price walk in longs: compressible, like real prices
  (hsym `$dir,"/none") set px;
  (hsym `$dir,"/lz4";17;4;5) set px;
  (hsym `$dir,"/zstd";17;5;1) set px;
  {s:-21!hsym `$dir,"/",x; -1 x,": ",$[count s; string[s`compressedLength]," bytes on disk"; "uncompressed"];} each ("none";"lz4";"zstd");
  exit 0}
.p12.read:{
  f:.lab.arg[`f;"none"];
  c0:.lab.cpums[]; t0:.z.p;
  s:sum get hsym `$dir,"/",f;
  ms:(`long$.z.p-t0)%1e6; cpu:.lab.cpums[]-c0;
  -1 f,": wall ",string[ms]," ms, cpu ",string[cpu]," ms";
  .lab.out["p12_",f,"_s",string system"s";([] file:enlist`$f; threads:enlist system"s"; wallMs:enlist ms; cpuMs:enlist cpu)];
  exit 0}
.lab.go[`.p12;`mode;"read"]
