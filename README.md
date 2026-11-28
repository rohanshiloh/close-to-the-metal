# Close to the Metal

**x86 · NUMA · Linux · q/kdb+**

The hardware beneath a q process: cores, caches, the on-die mesh, memory channels, sockets, PCIe and virtual memory. Also the Linux and q commands that show what it is doing, make it faster, and warn you when it starts to fail. The machine throughout is a two-socket server with Intel Xeon Gold 6442Y processors.

Read it at **https://rohanshiloh.github.io/close-to-the-metal/**

Editor: Rohan Shiloh Shah

## What's inside

| § | Section |
|---|---|
| 1 | The machine, all of it: the full x86 stack in one figure, and where the bus went |
| 2 | A vector meets a cache line |
| 3 | The ladder, the wall and the roof: cache cliffs, memory-level parallelism, roofline |
| 4 | Inside the core: SMT, clocks, SST-BF and C-states |
| 5 | NUMA: policies and first touch |
| 6 | Virtual memory, huge pages and the page cache |
| 7 | q's own memory: the buddy allocator, `-g`, `.Q.gc[]` and `-w` |
| 8 | I/O: the network receive path and the segmented-HDB disk layout |
| 9 | Command reference: one copy-pasteable command per row, Linux and q |
| 10 | Run it |
| 11 | Labs P1–P13: making the hardware work harder |
| 12 | Labs D1–D9: noticing the hardware failing |
| 13–15 | Ten ways to get this wrong · Five rules · References |

## Labs

One q file per lab. Labs with more than one process take `-role`; labs with stages take `-mode`. `run.sh` runs any lab end to end, including restarts, setting changes and clean-up. Results land in `labs/results/` as CSV.

| Lab | Question | File |
|---|---|---|
| P1 | Where are this host's cache cliffs? | `p1_ladder.q` |
| P2 | What does NUMA placement cost one workload? | `p2_numa.q` |
| P3 | Does memory follow a moved process? | `p3_firsttouch.q` |
| P4 | Where is the memory-bandwidth wall? | `p4_bandwidth.q` |
| P5 | Do huge pages help random access? | `p5_thp.q` |
| P6 | What do SMT siblings cost? | `p6_smt.q` |
| P7 | Can cache allocation protect the L3? | `p7_cat.q` |
| P8 | Which settings move tickerplant tail latency? | `p8_latency.q` |
| P9 | Page cache and read-ahead for an HDB column | `p9_readahead.q` |
| P10 | A segmented HDB across drives and sockets | `p10_segments.q` |
| P11 | The allocator and the node | `p11_alloc.q` |
| P12 | Compression as a hardware trade | `p12_compress.q` |
| P13 | DSA for bulk copies (design notes) | — |
| D1–D9 | Host fingerprint, throttling, memory errors, PCIe links, NVMe wear, NIC drops, memory pressure, scheduler jitter, clock health | `health.q` `alerts.q` `d5_partitions.q` |

Shared: `common.q` (helpers and the P2/P3 workload) and `run.sh`.

## Quick start

Run on the two-socket Linux host itself. A one-socket laptop says nothing about NUMA.

```sh
cd ~/Code/close-to-the-metal/labs
lscpu -e; numactl -H
./run.sh p1
DB=/data/health ./run.sh d1
```

Requirements: kdb+ 4.1 or KDB-X, `numactl`, `sysstat`, `perf`, `hwloc`, `kernel-tools` (`cpupower`, `turbostat`), Intel `pcm`, `nvme-cli`, `fio`, `bc`. Several labs need `sudo` for one step each: dropping the page cache, switching THP, the CPU governor, or resctrl. Each script restores the original setting on exit.

## Layout

```
index.html      the document (served by GitHub Pages)
plan.md         working plan and status
labs/           one q file per lab, common.q and run.sh; identical to the code in the document
```

## Companions

- [The Order & Trade Lifecycle](https://rohanshiloh.github.io/order-trade-lifecycle/)
- [Anatomy of a Fill](https://rohanshiloh.github.io/exec-tca-stack/)
- [Sharded Ticks](https://rohanshiloh.github.io/tickerplant.ai/)
