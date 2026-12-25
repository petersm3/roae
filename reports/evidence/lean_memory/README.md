# The memory `lean KingWen.lean` and `lean Automorphism.lean` need (2026-12-24)

**What this is.** `lean/README.md`, `documentation/DEVELOPMENT.md`, `documentation/VERIFY.md` and
`reports/certificates/verify_all.sh` said that a machine with 8 GB of memory cannot check `lean/KingWen.lean` or
`lean/Automorphism.lean`. That was inferred from the peak resident size of a run on a larger machine (8.04 GB and
9.6 GB). It had not been measured. This directory holds a measurement: each file is checked under a memory cap, with
swap off, and the cap is lowered until the run is killed.

## Result

Lean 4.31.0, the tree at commit `56cd278d`, an 8-core machine with 15,982 MiB of memory and no swap. MiB is 2^20
bytes, and the kB of `/usr/bin/time` is 1,024 bytes. 8 GB is 7,629 MiB.

| file | no cap: wall, peak resident size | least cap that ended with exit status 0 | greatest cap under which the run was killed |
|---|---|---:|---:|
| `KingWen.lean` | 2 min 3 s, 7,793,716 kB = 7,611 MiB | 7,300 MiB | 7,200 MiB |
| `Automorphism.lean` | 4 min 12 s, 9,332,316 kB = 9,114 MiB | 9,216 MiB | 8,500 MiB |

Every run that ended with exit status 0 printed all of the file's `#print axioms` reports (47 for
`KingWen.lean`, 8 for `Automorphism.lean`). Every killed run printed none. All runs are in
`summary_2026-12-24.txt`, one `RUN` line each.

**What it says.** `KingWen.lean` needs between 7,200 and 7,300 MiB charged to the run. That is less than
8 GB, so "an 8 GB machine cannot check `KingWen.lean`" was wrong as a statement of what is possible. The margin is
small: a machine sold as 8 GB has at most 8,192 MiB, and its kernel and other programs take their share first.
`Automorphism.lean` needs between 8,500 and 9,216 MiB, more than a machine with 8 GB or with 8 GiB has.

## Reproduce

```bash
bash reports/evidence/lean_memory/measure.sh lean /tmp/lean_memory KingWen.lean none 8G 7500M 7400M 7300M 7200M 7100M 7G 6G
bash reports/evidence/lean_memory/measure.sh lean /tmp/lean_memory Automorphism.lean none 10G 9500M 9G 8500M 8G 7500M
```

Run it from the top of a clone, with nothing else running, on a machine with more than 10 GB of memory. It needs
`lean` on `PATH`, `/usr/bin/time`, `systemd-run` and `sudo`. The two commands above are the ones that wrote
`summary_2026-12-24.txt`, with another output directory; the log's last line (`end` and a time) was added by the
shell that called them. They take about 36 minutes together.

## Limits

- One machine, one kernel, one Lean version, each cap run once. The boundary is known to within the step between
  the two caps in the table, not more exactly.
- The cap counts memory charged to the run. The toolchain's library files were already in the file cache when
  the capped runs started, and cached file pages are not charged again. That would explain why the peak resident
  size of a passing run (7,611 MiB with no cap) is above the least passing cap; it was not measured
  separately. A first run after boot must also read those files.
- A cap on a larger machine is not an 8 GB machine. No run on a machine with 8 GB is recorded here.
- The peak resident size of an uncapped run is what the run reached, not the least memory that works.
- Nothing here checks any proof. A killed run disproves nothing.
