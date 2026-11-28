/ D5 · cold read time per partition, grouped by segment, so one slow drive stands out
/   cd ~/Code/close-to-the-metal/labs && ./run.sh d5        (needs passwordless sudo to drop caches)
\l common.q
system"l ",.lab.arg[`root;"/data/p10"]
drop:{.lab.sh"sudo -n sh -c 'sync; echo 3 > /proc/sys/vm/drop_caches'"}
one:{[d] drop[]; t0:.z.p; exec sum px from t where date=d; (`long$.z.p-t0)%1e6}
r:([] date:date; seg:{1_string first ` vs first ` vs .Q.par[`:.;x;`t]} each date; ms:one each date)
show select partitions:count i, avgMs:avg ms, maxMs:max ms by seg from r
.lab.out["d5_partitions";r]
exit 0
