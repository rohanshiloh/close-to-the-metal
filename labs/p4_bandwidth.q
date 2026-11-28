/ P4 · the memory-bandwidth wall: sum over a large vector with 1..N secondary threads.
/ Relies on kdb+ 4.x spreading sum over secondary threads; the warning below says if it does not.
/   cd ~/Code/close-to-the-metal/labs && ./run.sh p4
\l common.q
gb:"J"$.lab.arg[`gb;"8"]
v:(gb*.lab.gib)?1.0
maxS:system"s"
k:1 2 4 8 12 16 20 24 32 40 48
ks:k where k<=maxS
row:{[k] system"s ",string k; ns:.lab.ns[sum;v;5]; ([] threads:enlist k; gbps:enlist (8*count v)%ns)}
show r:raze row each ks
if[1<count r; if[1.5>last[r`gbps]%first r`gbps; -1 "warning: sum did not scale with \\s on this build"]];
.lab.out["p4_",.lab.arg[`tag;"run"];r]
exit 0
