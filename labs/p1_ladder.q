/ P1 · the cache ladder: ns per element for a sequential sum and a random gather,
/ against working-set size from 4 KiB to 2^max bytes (default 2^33 = 8 GiB; needs ~3x that in RAM).
/ -s 0 keeps every primitive on one core: kdb+ 4.x spreads large vectors over secondary threads.
/   cd ~/Code/close-to-the-metal/labs && ./run.sh p1
\l common.q
maxE:"J"$.lab.arg[`max;"33"]
touches:134217728                                    / ~128M element-touches per point
point:{[e]
  n:`long$2 xexp e-3;
  v:n?1.0; idx:n?n;
  reps:1|touches div n;
  s:.lab.ns[sum;v;reps]%n;
  g:.lab.ns[{x y}[v];idx;reps]%n;
  -1 (string 8*n)," bytes  seq ",string[s]," ns  gather ",string[g]," ns";
  ([] bytes:enlist 8*n; seqNs:enlist s; gatherNs:enlist g)}
-1 .lab.sh"lscpu | grep -i cache";
r:raze point each 12+til maxE-11
.lab.out["p1_ladder";r]
exit 0
