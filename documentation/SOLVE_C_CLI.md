# solve(1) — King Wen sequence enumerator and verifier

> **CLI references:** this documents the **`solve` C binary** (compiled from `solve.c`). See also [`solve.py`](SOLVE_PY_CLI.md) (analysis + ground truth) · [`roae.py`](ROAE_PY_CLI.md) (descriptive analyses) · [`sat.py`](SAT_CLI.md) (SAT / certificate layer).
>
> **Access boundary.** Some subcommand entries cite design, pre-registration, or incident files in
> `roae-private`, the project's private staging repository, which is not publicly accessible. Those
> citations are provenance (what was frozen, when, and why a gate exists), not evidence a reader can
> fetch — a fact whose only cited support is a `roae-private` file is operator-attested. Every
> subcommand documented here is runnable from this repository as published; where an entry names a
> frozen private pre-registration, the checkable public leg is the subcommand's own embedded
> expected values and its two-language gate.

A man-page-style command-line reference for the `solve` binary compiled
from `solve.c`. Covers the subcommands, environment variables,
exit codes, and common workflows. The SYNOPSIS below lists the principal
forms; every subcommand also has its own section under SUBCOMMANDS below,
**except the `--kc-*` family** (the v4-compiler knowledge-compiler branch
tools), which is documented in-source in `solve.c` (see the KC and KC-H
module headers) by branch convention — the SYNOPSIS lists only their
entry points.

## NAME

**solve** — multi-threaded enumerator, verifier, merger, and analyzer
for orderings of the 64 hexagrams satisfying the King Wen constraint
specification (see [SPECIFICATION.md](SPECIFICATION.md)).

## SYNOPSIS

```
solve [time_limit] [threads]                            # default: full enumeration
solve --selftest                                        # regression check (~5 sec)
solve --selftest-resume                                 # checkpoint/resume byte-exactness gate
solve --verify [solutions.bin]                          # constraint check on solutions.bin
solve --merge                                           # combine sub_*.bin shards in CWD
solve --merge-layers <root>                             # merge across layered enumerations
solve --analyze [solutions.bin]                         # statistics across the records of the file
solve --validate [solutions.bin] [--expect-kw]          # C1-C5 + sort + dedup enforced; KW reported (fatal under --expect-kw); VALIDATE=PASS|FAIL
solve --show [N] [--mode M] [--format F] [--from FILE]  # visual sample of records
solve --branch <p1> <o1> [time_limit] [threads]         # single first-level branch
solve --sub-branch <p1> <o1> <p2> <o2> <p3> <o3> [time_limit] [threads]
                                                        # depth-3 sub-branch only
solve --list-branches                                   # 56 valid first-level (p,o) pairs
solve --c3-min [SOLUTIONS_BIN]                          # complement-distance minimum search
solve --yield-report < log                              # per-sub-branch yield analysis from stdin log
solve --symmetry-search                                 # group-theoretic symmetry hunt
solve --null-<family>                                   # null-model comparison families
solve --prove-cascade | --prove-self-comp | --prove-shift
                                                        # symbolic proofs
solve --regression-test [budget]                        # partition-invariance check at one budget
solve --double-regression-test [budget]                 # layered full-enum vs 56-branch sha equivalence
solve --kde-score-stream --fit-file PATH --d N --bandwidth BW --threshold T
                                                        # streaming KDE scorer
solve --emit-shard-manifest [manifest_path]             # write a manifest for sub_*.bin in the CWD
solve --verify-shard-manifest [manifest_path]           # check a manifest vs the CWD's shards
solve --compare-provenance A.json B.json                # assert two solutions.provenance.json are equivalent
python3 solve.py --extended-selftest <solve>            # 9-subtest harness (solve.py command, NOT a solve C subcommand; bare "solve.py" until 2026-11-12, CX-37C-I)
solve --preflight [node_limit]                          # run in-process gates (no enum)
solve --disk-precheck <mount> [gb] [uuid]               # capacity/writability/identity check
solve --print-config                                    # dump build provenance + SOLVE_* env values
solve --canonical-config <SCALE> [--full]               # emit env vars to reproduce a canonical sha
solve --validate-launcher-config <SCALE> <PSB>          # assert launcher PSB matches canonical recipe
solve --verify-rule2 [solutions.bin]                    # McKenna Rule-2 audit
solve --verify-9th-six [solutions.bin]                  # 9th-six between-pair value-6 audit
solve --verify-wrap-parity [solutions.bin]              # wrap-around parity tabulation
solve --f4p-verify | --f5-verify | --f6-verify | --dav-verify | --dav2-verify | --db1-verify
                                                        # two-language functional-battery gates
solve --rc4b-verify [SEQ]                               # R13 HEC two-convention parity gate (KW anchors)
solve --kc-enum-desc DIR [--kc-c3-max T] [--kc-limit M] # REL-DESCENDING in-order enumeration (TR12 Q2 LAST^C15)
solve --kc-enum-desc-selftest                           # its n=9 exhaustive brute-force gate
solve --kc-sample DIR COUNT SEED [--kc-c3-max T] [--kc-class-uniform] [--kc-record]  # walk sampler: exact rejection sampling over ranks from a 64-bit-seeded splitmix64 stream (TR12 Q1c/Q8; reachable-set caveat there); exit 2 KC_SAMPLE_C15_EMPTY if no walk has cd <= T
solve --kc-profile FDIR GDIR "e,x,..."|KW|--kc-walks WALKS.tsv  # per-step rarity/surprise profile of a walk (TR12 Q3/EW-1/V4); --kc-walks = batch, ladders opened once
solve --kc-profile-selftest / --kc-walks-selftest       # its n=9 exhaustive brute-force gate / the batch mode's n=9 byte-identity gate
solve --kc-scan F G OUT.chunk.json --kc-layers A B      # chunked partial atlas over HALF-OPEN layers [A,B)
solve --kc-scan-merge F G OUT.json CHUNK.json ...       # reassemble chunks; PROVES coverage; byte-identical atlas
solve --kc-layers-selftest                              # its n=9 chunk/merge gate (byte-identity + rejections)
solve --kc-scan F G OUT.json --kc-scan-threads T        # parallel layer pass; identical table values at every T
solve --kc-scan-par-selftest                            # its reduction / cache-clone / T-invariance gate
solve --kc-extremal FUNC DIR max|min [--kc-witness]     # TR12 Q5 DP extremal sweep + witness (G-invariance gated)
solve --kc-extremal list                                # print the functional registry
solve --kc-extremal-selftest                            # its n=9 exhaustive brute-force gate
solve --kc-dead-census FDIR GDIR|- [--kc-layers A B]     # atlas query 7: which constraint kills (dead-state census)
solve --kc-dead-census-selftest                         # its n=9 exhaustive brute-force gate
solve --kc-witness-walks FDIR GDIR ATLAS.json           # atlas query 9: one realised walk per extrema witness
solve --kc-witness-walks-selftest                       # its n=9 exhaustive brute-force gate
solve --check-arrangement "h0,...,h63"|KW [--label N]   # first-principles C1..C5 verdict (H3a/CAP-2)
solve --check-arrangement-selftest                      # its KW/historical/mutation battery
solve --verify-certificate CERT.json [--kc-mutate]      # H6 certificate re-verifier + non-vacuity battery
solve --rc1c-verify [SEQ]                               # R6 circular anchor-adjacency (R-C1c) gate (KW A2={21,42})
solve --r11-verify [SEQ]                                # R11 frozen 8-axis violation-bundle gate (KW 2,2,2,0,0,0,0,0)
solve --validate-canonical <expected-sha256-64-hex> <scale>  # pre-campaign drift gate
solve --estimate-knuth <N> [<p1> <o1> ...]              # Knuth random-probe tree-size estimator
solve --knuth-dump-prefix <depth> <seed>                # dev utility: emit a random VALID deep prefix
solve --c3-dist [solutions.bin]                         # C3 complement-distance histogram
solve --f1-exact-c1c2c4 [--layers-dir DIR]              # exact |C1∩C2∩C4| orbit DP
solve --f1-exact-c1c2c4c5 [--f1-pairs N] [--f1-out-of-core DIR]
                                                        # exact |C1∩C2∩C4∩C5| orbit DP
solve --f1-exact-c1c2 --f1-mod P [--f1-start-orbit 0..5|all]
                                                        # exact-mod-P |C1∩C2| (start unpinned)
solve --f1-c3-hist [--f1-pairs N] [--with-c5] [--no-c2] # exact C3 G-histogram (uncapped)
                                                        # G≤95 cumulative = exact |C1∩C2∩C3∩C4|
solve --f1c5-gzip-selftest | --f1c5-verify-layer <v1> <v2>
                                                        # f1c5 layer-codec self-test / cross-check
solve --f1c5-layer-sha FILE|DIR [FILE|DIR ...]          # sha256 of a layer's DECOMPRESSED stream (f/g/t ladders)
solve --f1c5-layer-cmp FILE_A FILE_B                    # decompressed-stream layer byte-compare (f/g/t ladders)
solve --f1c5-sidecar-retrofit DIR [DIR ...] [K]         # regenerate catalog layer-stats sidecars
solve --cpu-features | --cpu-freq [MHZ]                 # ISA / throttle diagnostics
```
## DESCRIPTION

`solve` is a single-binary command-line tool that performs all of the
following on the C1–C5 constraint specification (see
[SPECIFICATION.md](SPECIFICATION.md)):

- Enumerates orderings of 64 hexagrams satisfying C1–C5, writing
  results as a sorted, deduplicated 32-byte-per-record canonical
  binary file `solutions.bin` (format described in
  [SOLUTIONS_FORMAT.md](SOLUTIONS_FORMAT.md)).
- Verifies an existing `solutions.bin` against the constraint
  specification independently of the enumeration code path
  (`--verify`).
- Merges multiple shard files (`sub_*.bin`) into a single sorted
  deduplicated solutions.bin (`--merge`).
- Computes statistics across the records of a solutions file (`--analyze`).
- Performs symbolic proofs of theorems about the constraint system
  (`--prove-*`).
- Compares the King Wen sequence to null-model families (`--null-*`).
- Generates the canonical sha256 anchors recorded in
  [CANONICAL_HASHES.md](CANONICAL_HASHES.md).

The default action (no subcommand) is **full enumeration**: walk the
constraint search tree exhaustively (or up to a node budget) and write
the resulting sorted-deduplicated solutions.bin in the current
directory, accompanied by a sha256 file and a metadata JSON. This is
the action that produces the canonical artifacts (e.g.,
`915abf30…` at d3 100T scale). *(2026-09-27, Q-864, Q-865: in every subcommand, a value-taking option given twice is refused with exit 2 and a `<MODE>_ARGS=REFUSED` line naming both values, where the last one used to win silently; a repeated flag (an option with no value) is still accepted. A numeric argument must be a whole decimal number inside the range the refusal states (or, for `--kde-score-stream --bandwidth` and `--threshold`, a finite decimal), so `9x`, `abc`, `1e6` or an out-of-range value is refused the same way, where `atoi`/`atoll` read it as 0 or a prefix. The enumeration's own positional arguments — the `--branch` / `--sub-branch` pair and orientation, the time limit and the thread count — are not yet covered.)* *(2026-09-27, Q-865 follow-up: they are now read whole too; see the default mode, `--branch` and `--sub-branch` below.)* *(2026-11-04, CX-36N-B, Codex final review F12-001#14: "a repeated flag is still accepted" does not hold where a mode takes a fixed number of arguments: `--canonical-config <scale> --full --full` is refused with exit 2 and `CANONICAL_CONFIG_ARGS=REFUSED`, as that mode's section says.)*

## SUBCOMMANDS

### --help / -h

```
solve --help
```

Print a short orientation: the build line, the `--selftest` check, and the
handful of common modes (`--verify`, `--validate`, `--estimate-knuth`,
`--list-branches`, `--branch`, `--merge`). The listing is deliberately not
exhaustive; this document is the full reference. One caveat on "full": until
2026-09-01 five variables the binary reads had no mention here at all — the
Purdom/fiber estimator controls `SOLVE_KNUTH_PURDOM_W`,
`SOLVE_KNUTH_PURDOM_DEPTH`, `SOLVE_KNUTH_FIBER`, `SOLVE_KNUTH_FIBER_XCHECK`
and `SOLVE_KNUTH_FIBER_PERM` (solve.c:42363-42426). They are named here now, but
they still have no row in the ENVIRONMENT tables below; read them out of
`solve.c` directly. Every other `SOLVE_*` variable `solve.c` reads is
documented in this file (measured 2026-09-01 by diffing every
`getenv("SOLVE_*")` against the names appearing here). Exits 0. *(2026-09-27, Q-852: `--help` and `-h` take no arguments; any argument is refused with exit 2 and a `HELP_ARGS=REFUSED` line, and nothing is printed. Before that it was accepted and silently ignored.)*

`SOLVE_KNUTH_FIBER=1` announces itself on stdout with a whole-line
`FIBER_MODE=` token, and all three of its values are worth knowing because two
of them are refusals that exit 1 rather than modes that run:

* `FIBER_MODE=ACTIVE-UNRESTRICTED` — the W/m canonical-class (record) estimator
  is running, on the unrestricted fiber. This is the only value under which a
  `records_*` figure from a fiber run may be published.
* `FIBER_MODE=REFUSED-STRICT-WALK` — refused because a strict or scoring walk
  was requested alongside it. The estimator is unbiased for the record count
  only because the reciprocals of the fiber size sum to exactly 1 over a pair-order
  class, and that holds only when the walk can reach **every** member of the
  fiber. A strict walk prunes orientation candidates in-walk while the
  divisor still counts the unrestricted fiber, so each strict class contributes
  less than 1 and every `records_*` figure undercounts it — measured on the
  shipped witness as a 537.6× per-class undercount. Before 2026-09-04 this
  combination ran with no refusal at all; no published figure came from it.
* `FIBER_MODE=REFUSED-C5-BUDGET` — refused because a custom C5 budget was set.
  The fiber DP's within-budget semantics are validated only for the standard
  and RELAX_C5 budgets, so an arbitrary budget would be an unvalidated estimand
  rather than a wrong number.

Added 2026-08-28. Until then there was **no** `--help` handler and no
unknown-argument rejection at the top level: any unrecognised first argument
fell through to the default enumeration, so `./solve --help` acquired
`solve.lock` and started an unbounded full run. An unrecognised leading
`--option` is now rejected with an error (pointing here) instead of silently
enumerating.

### (default — no subcommand)

```
solve [time_limit] [threads]
```

Run a full multi-threaded enumeration. Writes `solutions.bin`,
`solutions.sha256`, and `solutions.meta.json` to CWD. With
`SOLVE_DFS_CHECKPOINT=1` (recommended), also writes per-sub-branch
`.dfs_state` sidecar files and a `checkpoint.txt` so the run can
resume after interrupt or eviction. *(2026-09-27, Q-828: every enumeration run (this default mode, `--branch`, and the parallel `--sub-branch` path) now prints a whole line `ENUM_RUN=FINISHED` or `ENUM_RUN=STOPPED` on stdout as it ends. `STOPPED` means a SIGTERM/SIGINT or the time limit ended the run. Such a run still checkpoints and exits **0**, so the exit status cannot tell it from a finished one, and under `SOLVE_SKIP_AUTOMERGE` it printed the same closing line and no report. `FINISHED` means the run ended on its own: the tree was exhausted or the node budget reached. The token is printed just before the exit-0 return (under `SOLVE_SKIP_AUTOMERGE`) or just before the report's banner; a refused or failed run exits non-zero without it, and a resumed run that finds every sub-branch already completed in `checkpoint.txt` prints `All N sub-branches already completed.`, exits 0 and prints no token, because it enumerated nothing. Gate on `grep -qx ENUM_RUN=FINISHED`, as `scripts/build_pgo.sh` does. The report lines `*** SEARCH COMPLETE in …` / `TIMED OUT after …` are unchanged.)* *(2026-09-27, Q-881: an enumeration (this mode and `--branch`) writes `enum_incomplete.txt` in CWD, durably, just before its workers start, and removes it only when every sub-branch has been walked: when the run ends without being stopped, or when a relaunch finds every sub-branch already complete. A stop, an eviction, a crash, or a run still in progress leaves it, and `--merge` refuses a directory that holds it (exit 35, see `--merge`). If it cannot be written the run refuses to start: `ENUM_MARKER=UNWRITABLE`, exit 10. A run stopped by a signal or the time limit no longer runs its bundled merge: it prints a WARNING, a whole line `ENUM_AUTOMERGE=SKIPPED` and its report, writes no `solutions.bin`, and still exits 0 with `ENUM_RUN=STOPPED`. Before this it merged the shards it had and wrote a `solutions.bin` of a partial set with exit 0. Relaunch the same command to resume; the merge runs when the run finishes. With `SOLVE_MERGE_ALLOW_INCOMPLETE=1` the stopped run merges its partial set as before, with the warnings `--merge` describes. Q-619 #2: a sub-branch the stop cut short leaves its partial shard without a `.budget` sidecar, and the relaunch walks it again instead of promoting that shard.)* *(2026-10-01, Q-888 (1), (2), lane B31: the parallel `--sub-branch` path now writes and removes `enum_incomplete.txt` as well, removing it only after its shard and checkpoint line are written and only when it was not stopped. A stopped `--branch` no longer exits 0: see `--branch`. The full enumeration and the parallel `--sub-branch` path still exit 0 when stopped.)* *(2026-10-02, Q-317 (5), batch 33: on the line after `ENUM_RUN=…` each of these exits now also prints a whole line `BUDGET_EXHAUSTED=YES`, `BUDGET_EXHAUSTED=NO` or `BUDGET_EXHAUSTED=UNKNOWN`. `YES` means a node budget, not completion, ended at least one sub-branch of the run's output. The default mode and `--branch` decide it from `checkpoint.txt` and every `checkpoint_t<N>.txt` in CWD, by the merge gate's per-cell rule: a sub-branch counts when its last word is `BUDGETED`, that is, it has no `EXHAUSTED`/`COMPLETE` line and is not an `INTERRUPTED` cell left unfinished. So a cell that an earlier process of a resumed run budgeted counts, and a cell later walked to `EXHAUSTED` does not. `--branch` counts only its own `<p1> <o1>` cells, the single-threaded `--sub-branch` only its one cell. In the default mode `YES` agrees with the report's `Enumeration: BUDGET-LIMITED` line. `NO` means no recorded sub-branch ended on a budget; a stopped run whose cells were all cut by the stop prints `NO` as well, so read it beside `ENUM_RUN`. `UNKNOWN` means a checkpoint file could not be read. The parallel `--sub-branch` path is described there. `*** SEARCH COMPLETE` and `"status": "SEARCH_COMPLETE"` are unchanged: that status still means only that no signal or time limit ended the run (Q-49; DEPLOYMENT.md §"Completion and archival"). Every published enumeration is budgeted, so run with this binary each would print `BUDGET_EXHAUSTED=YES` beside `SEARCH_COMPLETE`. Read the token with `grep -qx`; it is printed only where `ENUM_RUN` is.)* *(2026-10-03, Q-941, batch 36: `UNKNOWN` is also printed when a checkpoint line names a sub-branch with a status that is not `EXHAUSTED`, `BUDGETED`, `COMPLETE` or `INTERRUPTED`; the reader behind the token cannot classify such a line, and the same reader makes `--merge` refuse the directory; see `--merge`.)*

- `time_limit` — wall-clock seconds; `0` means run to completion.
  Default 0. *(2026-09-27, Q-865 follow-up: `time_limit` and `threads` must each be a whole decimal number in 0..2147483647; `0` keeps its meaning, and an empty string is still read as 0, as before. Anything else, such as `foo`, `60s`, `+5` or a thread count of `-4`, is refused with exit 2 and a `SOLVE_ARGS=REFUSED` line naming it (`BRANCH_ARGS=REFUSED` or `SUB_BRANCH_ARGS=REFUSED` under those modes), before `solve.lock`, the binary snapshot, `build.sha` or the shard manifest is written. Before that `atoi` read `foo` as 0, which is no time limit, `9x` as 9, and a negative thread count was clamped to 1 or ignored.)* *(2026-09-27, lane HR: a third positional argument, such as the `5` in `solve 0 4 5`, was ignored; it is now refused with exit 2 and `SOLVE_ARGS=REFUSED`, before anything is printed or written. An empty extra argument counts as one.)*
- `threads` — number of pthreads to use. Default `nproc`, clamped to the
  sub-branch count and to a 256 ceiling (`SOLVE_THREADS`, solve.c:49424-49431). *(Corrected
  2026-09-01: this line previously capped the default at 128.)*

Output sha matches a canonical entry in
[CANONICAL_HASHES.md](CANONICAL_HASHES.md) iff inputs (env vars +
solver version) match. Mismatch **within the tested toolchain class**
(see [DEVELOPMENT.md](DEVELOPMENT.md):1665) is a bug, not a new result;
across toolchain classes, see the scope note under REPRODUCIBILITY below.
*(Qualifier added 2026-09-01.)*

Wall time scales with `SOLVE_NODE_LIMIT / threads`; see
[CANONICAL_HASHES.md](CANONICAL_HASHES.md) for budget-to-wall
mappings.

#### `solve_results.json` — the run summary schema (version `2.0`)

A single-VM run also writes `solve_results.json`. (In split enum/merge mode the enum VM never
reaches the writer, so its absence there is normal — see [DEPLOYMENT.md](DEPLOYMENT.md).) Every
rate below is a **percentage of `counts.c3_valid`**, not of `total_solutions`, and is `0` when
`c3_valid` is 0 — so a rate array of zeros can mean "no C3-valid solutions", not "no matches".

`run` — how the run was parameterised:

| key | what it holds |
|---|---|
| `start_utc` / `end_utc` | run window. `end_utc` is **computed as `start + elapsed_seconds`**, not read from the clock at write time |
| `time_limit_seconds` | the wall-clock limit that was in force; `0` = run to completion |
| `branches_total` | branches the run was decomposed into, against which `branches_completed` is read |
| `hash_table_initial_log2` | log2 of the dedup hash table's initial size — the parameter behind `counts.hash_dedup_collisions` |
| `cpu_cores` | online cores on the host (`_SC_NPROCESSORS_ONLN`), which is **not** the same as `run.threads` and is recorded so the two can be compared |
| `resumed_branches` | branches satisfied from `checkpoint.txt` rather than walked in this process. A non-zero value means this file summarises a resumed run |

`counts` — what the search found:

| key | what it holds |
|---|---|
| `nodes_explored` | total DFS nodes across all threads |
| `total_solutions` | complete orderings found, **before** the C3 filter |
| `c3_valid` | those satisfying C3. This is the denominator of every rate in the file |
| `unique_orderings` | distinct orderings after dedup — also what `output.solutions_bin_records` reports |
| `king_wen_found` | whether the King Wen sequence itself was among them |
| `hash_dedup_collisions` | hash collisions during dedup. Diagnostic for the table sizing above, not a correctness signal |

`position_match`, `adjacency`, `complement_distance`, `super_pairs`, `pair_frequency` — the
comparison of what was found against the King Wen sequence:

| key | what it holds |
|---|---|
| `position_match` | `.rates[32]` percentages and `.counts[32]` raw counts of solutions agreeing with King Wen at each position |
| `edit_distance` | `.histogram` (distance → count, zero buckets omitted) and `.closest[]`, the top solutions by distance. Each `closest` entry carries `diff_positions` — the positions where it differs, emitted **1-based**, unlike every other position index in this file — and the full 64-element `sequence` |
| `adjacency.per_boundary_rates` | 31 percentages, one per adjacent pair boundary |
| `adjacency.match_histogram` | number-of-matching-boundaries → count, zero buckets omitted |
| `adjacency.c6_satisfied` / `c7_satisfied` / `c6_and_c7_satisfied` | counts satisfying C6, C7, and both. The joint count is emitted separately because it is **not** derivable from the two margins |
| `complement_distance.kw_value_x64` | the King Wen complement distance as an **exact integer scaled by 64** — the value to compare against, since it carries no rounding |
| `complement_distance.kw_value` | the same number divided by 64 and printed to 4 decimals. Convenience only; prefer `kw_value_x64` for any equality test |
| `super_pairs.count` | how many super-pairs the run used; `.match_rates[32]` and `.mapping[32]` accompany it |
| `super_pairs.match_rates` | per-position super-pair agreement rates |
| `pair_frequency[32][]` | per position, up to the **top 3** pairs by frequency: `pair` (emitted **1-based**), `count`, `pct`, and `n_different` — the number of *distinct* pairs seen at that position, which is a property of the position and is therefore repeated identically in all three of its entries |

`output` — the bytes the run produced:

| key | what it holds |
|---|---|
| `solutions_bin_records` | records written; equals `counts.unique_orderings` |
| `solutions_bin_record_size` | bytes per record (`SOL_RECORD_SIZE`) |
| `SOLBIN_BYTES` | a **schema marker**, not a size: the constant string `LOGICAL-VERIFIED`, asserting that `solutions_bin_bytes` in *this* file holds the logical size (header + records). Until 2026-09-04 that key held the record-stream size while its name claimed the file size — always exactly `solutions_bin_header_size` short. The marker is how a consumer tells an archived results file's convention apart without guessing; see [CORRECTIONS.md](CORRECTIONS.md) |


### --selftest

```
solve --selftest
```

Regression test — forks a child running a fixed-budget tiny
enumeration scenario (`SOLVE_THREADS` = 4, or the online CPU count when that
is smaller, at least 1; `SOLVE_NODE_LIMIT=100000000`; default depth-2). The sha does not depend on the thread count. *(2026-11-04, CX-36N-B, Codex final review F12-001#11: this read a fixed `SOLVE_THREADS=4`.)* Computes the resulting `solutions.bin` sha256 and
compares it to the canonical baseline `403f7202…`. Prints PASS or
FAIL.

Runs in ~5 seconds. Every commit to solve.c MUST preserve this sha;
divergence is a regression. *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `SELFTEST_ARGS=REFUSED` line, before the child enumeration starts. Before that it was accepted and silently ignored.)* *(2026-10-01, Q-886 (3): the child's stderr is no longer sent to /dev/null. It is captured in the selftest's temp dir; runtime-library diagnostics in it (UBSan `runtime error:`, any `…Sanitizer` report, `libgomp:` messages) are relayed to stderr on every run, prefixed `[--selftest child] `, and on a failure the last 60 lines are relayed too. The child's stdout is still discarded, and the selftest's own stdout and sha are unchanged. The canonical-scale auto-selftest no longer discards `--selftest`'s stderr either.)*

Exits 0 on PASS and **40** on a sha mismatch (`solve.c:40919-40927`, "validation
mismatch"). *(Corrected 2026-09-01: this line previously gave 1 and the EXIT STATUS table
gave 50 for the same failure; the binary returns neither.)* It also exits **40** on a failed child run, **30** when no SHA-256 tool is on PATH, and **10** when its scratch directory cannot be made.

### --selftest-resume

```
solve --selftest-resume
```

Resume-correctness gate (distinct from `--selftest`). Runs a 50M-node
enumeration to completion, **extends the budget** by re-running the same
directory at 200M so the second pass resumes from the `.dfs_state`
checkpoint, and compares the result against a clean single-shot 200M run in a
fresh directory. Guards the budget-upgrade-resume / asymmetric-extension code
path that canonical extensions (e.g. 560T → 1120T) rely on. *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `SELFTEST_RESUME_ARGS=REFUSED` line, before any phase starts. Before that it was accepted and silently ignored.)*

> ⚠️ **It sends no signal.** All three phases are `system()` calls allowed to
> exit normally at their node limit, each checked with `if (rc != 0) return
> 40`; there is no `kill`, no SIGTERM, and no termination during a checkpoint
> write anywhere in the block (solve.c:41296-41311). So it does **not** cover
> interruption or eviction recovery. The real SIGTERM-mid-walk exercise is
> elsewhere in this tree: `solve.py` extended-selftest **subtest 8**
> ("single-branch eviction-resume invariance"), which calls `proc.terminate()`
> during a `--branch` walk and then resumes — solve.py:7298-7353.
> *(Corrected 2026-09-01: this paragraph described the gate as interrupting
> the run and as covering eviction recovery.)* ⚠ *(Scoped 2026-09-25, CX-134: until that fix the per-branch file subtest 8 hashes held 0 records, so its clean-vs-resumed sha comparison compared two copies of one header-only sha (`4cd43b2b…`) and could fail only on an exit code; its first content check is its PASS on the fixed binary (measured 2026-09-25). See documentation/CORRECTIONS.md CX-134.)* ⚠ *(Scoped 2026-10-22, CX-35V-D: until then the interrupted phase was launched without `SOLVE_ALLOW_SUB_CANONICAL`, so from a clean environment it exited 25 at the sub-canonical gate before walking and the test compared two clean runs. It now launches with the override, sends SIGTERM once a checkpoint exists, and requires `ENUM_RUN=STOPPED` in the interrupted run's log.)*

Any commit touching the checkpoint format or resume logic MUST keep this
passing (see the checkpoint-format merge gate). Exits 0 on PASS, non-zero
on FAIL.

### --selftest-resume-d3

```
solve --selftest-resume-d3
```

Depth-3 **hard-kill**/resume sha-equivalence mini-gate (2026-07-17). The
depth-3 sibling of `--selftest-resume`, covering what that gate does not:
`--selftest-resume` exercises depth-2 budget-**extension** resume, while
canonical campaigns run depth-3 with hard-kill (Spot-eviction / SIGKILL)
resume. Runs two legs at a pinned deterministic shape (depth 3, 4 threads,
`SOLVE_PER_SUB_BRANCH_LIMIT=10000`, `SOLVE_NODE_LIMIT`≈1.58B,
iterative+checkpoint, fsync batch 16, `SOLVE_SKIP_AUTOMERGE=1` + explicit
`--merge` per leg): leg A uninterrupted; leg B interrupted mid-run by the
`SOLVE_KILL_AFTER_NODES` (#165) SIGKILL hook (default twice), then resumed
to completion. PASS iff both merged `solutions.bin` gz-aware shas match. *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `SELFTEST_RESUME_D3_ARGS=REFUSED` line, before either leg starts. Before that it was accepted and silently ignored.)*

Knobs (defaults in parentheses): `SOLVE_D3_GATE_ENGINE` (self — path of the
solve binary to drive, enabling cross-build regression discrimination),
`SOLVE_D3_GATE_THREADS` (4), `SOLVE_D3_GATE_PSB` (10000),
`SOLVE_D3_GATE_NODE_LIMIT` (1583640000), `SOLVE_D3_GATE_KILL_NODES`
(130000000), `SOLVE_D3_GATE_KILLS` (2), `SOLVE_D3_GATE_TMPBASE` (`/tmp`;
use `/dev/shm` on low-IOPS OS disks). Sub-canonical scale ⇒ shas are
code-specific: legs compare within one engine build only, never across
builds. Exits **0** PASS / **41** sha mismatch (regression signal) /
**42** vacuous (kill never fired or no frontier existed) / **40** leg or
merge infrastructure failure / **10**/**30** setup errors. On FAIL the
two run dirs are kept for evidence.

### --validate-canonical

```
solve --validate-canonical <expected-sha256-64-hex> <scale>
```

Pre-campaign drift-detection gate (task #110). `<scale>` ∈ {`1T`,
`11.2T`, `100T`} (alternate forms `1`, `11`, `100`). Runs a fresh
canonical enum at the requested scale in a temp dir with the canonical
env vars, sha256s the resulting `solutions.bin`, and compares to
`<expected-sha256>`. The cheapest way to confirm a build reproduces a
published anchor **at the published per-cell budget** BEFORE committing a
full-scale campaign — the budget is injected from `CANONICAL_RECIPES`, never
derived (the 2026-06-17 fix). Compare against the registry row for the
published recipe: at 1T that is `5a0f0bc2…`, **not** `74d39760…`
([CANONICAL_HASHES.md](CANONICAL_HASHES.md) §d3 1T). Prints the host
fingerprint on mismatch. ⚠ [CORRECTED 2026-09-04 — this read "the cheapest
way to catch host-environment drift (gcc/glibc/kernel/CPU-microcode patch
deltas)". No host-environment drift event is on the project's record; the
event once cited as one was a per-cell-budget difference. See
[CORRECTIONS.md](CORRECTIONS.md) §"2026-09-04 — the 1T anchor pair was two
per-cell budgets".] *(2026-09-27, Q-852: it takes exactly two arguments; any further argument is refused with exit 2 and a `VALIDATE_CANONICAL_ARGS=REFUSED` line naming the first one, before anything runs. Before that it was accepted and silently ignored.)* *(2026-11-03, FV2-E2, from Codex's fix-verification round: D1400 (F04-001#14): the child enumeration now also unsets `SOLVE_SKIP_AUTOMERGE` and `SOLVE_MERGE_MODE`, so a parent that exported `SOLVE_SKIP_AUTOMERGE=1` no longer makes the child skip its merge and fail the sha comparison with a misleading reason. D1399 (F04-001#21): a mismatch prints no host-fingerprint diff; the source comment that promised one from `$SOLVE_REFERENCE_FINGERPRINT` described a variable nothing reads and is corrected)*

Early in the run — before the enum starts, and flushed immediately so it
survives a kill — it prints the whole-line token `EXPECTED_SHA_ECHO=lowercase`
beside the expected sha it echoed back. It attests one narrow thing: the
comparison is made against a **case-normalised** copy of the digest you passed,
so an upper-case or mixed-case argument is not a mismatch. `lowercase` is the
only value; the token exists because the alternative — a silent normalisation —
turns "your sha was typed in caps" into "your build does not reproduce", which
is the most expensive wrong answer this gate can give.

Recommended pre-560T: `solve --validate-canonical 0c0fe37c… 11.2T`
(the 11.2T anchor, the project's most-witnessed canonical). *(2026-11-04, CX-36N-B, Codex final review F12-001#13: this called it "the drift-robust anchor". The robustness gap that implied was a per-cell-budget difference, and no host-drift event is on record; see the correction above and [CANONICAL_HASHES.md](CANONICAL_HASHES.md).)* Exits **0** match / **33** mismatch /
**2** usage error / **10** infra error / **40** enum error. A usage error is fewer than two arguments, an expected sha that is not 64 hex characters, or a scale other than the three listed. An executable path that cannot be read from `/proc/self/exe` is one of the infra errors.

### --preflight

```
solve --preflight [node_limit]     # default 560000000000000 (= 560T nodes)
```

In-process pre-flight aggregator (2026-05-28). Runs every gate solve.c
can check from inside its own process — auto-selftest (sha
`403f7202…`), disk-space projection, disk-IOPS probe — in report mode,
**without running the enum**. One command to confirm a campaign VM is
ready. Run it FROM the campaign run-dir (the gates check the cwd). *(2026-09-27, Q-852: it takes at most one argument; any further argument is refused with exit 2 and a `PREFLIGHT_ARGS=REFUSED` line naming the first one, before any gate runs. Before that it was accepted and silently ignored.)*

`node_limit` is a **bare node count**, not a scale token. It is parsed with
`strtoll` under an endptr-must-be-NUL check (`--preflight`, solve.c:41889-41904),
so any trailing character is REFUSED: `--preflight 560T` and `--preflight 11.2T`
both print `PREFLIGHT=REFUSED-BAD-ARG` and exit **2**. Pass the integer
(`560000000000000`, `11200000000000`), or omit the argument and take the built-in
default `560000000000000` (`--preflight`, solve.c:41889-41904).

Does NOT cover what lives outside the process: VM/eviction (the
external monitor, task #55), full disk SMART/fsck (the project's
`disk_health_precheck.sh`, a private campaign script that is not in this
repository: run `smartctl` and `fsck` yourself), or disk identity (use `--disk-precheck`). *(2026-11-04, CX-36N-B, Codex final review F12-001#7: this named the script as if it shipped. The binary's own `--preflight` text still names it.)* *(2026-11-14, CX-37C-P: it no longer does; it says to run `smartctl` and `fsck`.)*

Exit codes are two, but the outcomes are three — read them with that in
mind:

- **0**, printed as `RESULT: all in-process gates PASS.` — emitted **only when all three gates
  actually RAN** (see below).
- the first failing gate's exit code (**24** / **29** / **31**), printed
  as `RESULT: FAIL - first failing gate exit N. Do NOT launch.`
- **2** for a refused argument, or for a run in which any gate was **SKIPPED**.

> ✅ **SKIPPED is now a distinct verdict, and a bad argument is refused (landed 2026-09-04,
> Codex v2 `solve.c@18678` — a finding identifier, not a line in this tree; the fix is at
> `--preflight`, solve.c:41873-41883).** This section previously described two defects as open; both are closed and the description below is what the code now does.
>
> **The argument is parsed strictly.** It is a node **count**, not a scale label: `560T` and
> `560Q` are *not* parsed. They used to be silently truncated by `atoll` to 560 and 0
> respectively, which turned a typo into a green light for a budget nobody asked about. Any
> trailing character now gives `PREFLIGHT=REFUSED-BAD-ARG` and exit 2. Pass
> `560000000000000`.
>
> **Skipped gates are counted and named.** Each of the three gates returns 0 unconditionally when
> `node_limit` is sub-canonical (< 1T), which is indistinguishable from a pass — so
> `./solve --preflight 560` used to print `RESULT: all in-process gates PASS` having executed
> **nothing**. The dispatcher now applies that same threshold itself, prints
> `-> SKIPPED (sub-canonical: ...)` per gate, and emits whole-line `PREFLIGHT_GATES_RAN=<n>` and
> `PREFLIGHT_GATES_SKIPPED=<n>` tokens. When anything was skipped the verdict is
> `RESULT: N gate(s) SKIPPED — this preflight attests NOTHING at this budget` with exit 2, and
> the all-PASS line is not printed at all.
>
> **Still read the per-gate lines.** A gate's `SOLVE_SKIP_*` override is now counted as SKIPPED too, with exit 2 (2026-10-23, Codex F12-001#2). A gate can also decline for reasons the dispatcher cannot
> see — the check being unavailable (`statvfs` fails; the probe
> cannot create files or threads; `/proc/self/exe` is unreadable). Those still report as
> `PASS (rc=0)`; each prints its own loud `SKIPPED` line to stderr. Gates:
> `tests.py::TestSolveCliHardeningTokens`, both legs red-tested against the pre-fix binary.

### --disk-precheck

```
solve --disk-precheck <mountpoint> [required_gb] [expected_uuid]
```

Native local disk pre-check (2026-05-28) — the in-binary subset of
`disk_health_precheck.sh`: capacity (`statvfs`), writability
(write+fsync+read smoke test), and identity (marker file +
filesystem UUID via `findmnt`). SMART + fsck stay outside the binary
(they shell out to `smartctl`/`fsck` regardless; the bash script is private and not in this repository, see `--preflight` above); this is the fast,
no-extra-deps check runnable from the solve binary already on the VM. *(2026-09-27, Q-852: it takes at most three arguments; any further argument is refused with exit 2 and a `DISK_PRECHECK_ARGS=REFUSED` line naming the first one, before the disk is touched. Before that it was accepted and silently ignored.)* *(2026-09-27, Q-865: `required_gb` must be a whole number in 0..2^40; anything else, such as `12GB`, is refused with exit 2 and a `DISK_PRECHECK_ARGS=REFUSED` line naming it, before anything runs. Before that `atoll` read it as 0 or as its numeric prefix.)*

`required_gb` default 1200 (560T placeholder — calibrate from the #62
11.2T dry-run footprint). Marker file: `$SOLVE_DISK_MARKER` (default
`solutions.sha256`). Exits **0** pass / **1** warning (e.g. no
expected UUID passed, or marker missing) / **2** usage / **5**
identity mismatch (wrong disk — do NOT launch) / **6** insufficient
capacity / **7** read-write smoke test failed. Exit **6** is also returned when `statvfs` fails on the mountpoint, as it does for a path that does not exist. Exit **7** covers a mountpoint that is a regular file, a read-only filesystem and a directory the user cannot write to. A marker whose first field is not 64 lowercase hex characters, an empty marker included, is a warning (exit **1**) like a missing marker.

### --print-config

```
solve --print-config
```

Config introspection (2026-05-28). Dumps build provenance — `git_hash`,
`build_source_sha`, `canonical_selftest_sha256` and an ISA pointer
(solve.c:43039-43044) — then a **fixed, hand-maintained subset** of `SOLVE_*`
variables with each one's effective value (its value, or `(unset)` = built-in
default in effect). Purpose: when a future change drifts the canonical sha,
the config delta for the covered variables is **explicit** rather than
reverse-engineered. *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `PRINT_CONFIG_ARGS=REFUSED` line, before anything is printed. Before that it was accepted and silently ignored.)* *(2026-11-03, FV2-E2, from Codex's fix-verification round: D1411 (F04-001#20): after the curated list it prints every other `SOLVE_*` variable set in the environment (for example `SOLVE_COMPRESS`, `SOLVE_HASH_LOG2`), so no set variable is hidden; defaults are still shown as `(unset)`, not resolved)*

> ⚠️ **Coverage is partial, and the omissions are sha-relevant.** Measured on
> this tree by diffing the printed rows against every `getenv("SOLVE_*")` in
> `solve.c`: the binary **reads 101** distinct `SOLVE_*` variables and
> **prints 35** — **66 are omitted**. Among them are `SOLVE_COMPRESS`,
> `SOLVE_GZIP_LEVEL`, `SOLVE_HASH_LOG2`, `SOLVE_MERGE_TEMP_GZIP_LEVEL`,
> `SOLVE_MERGE_THREADS` and `SOLVE_SKIP_TEMP_SPACE_CHECK`, plus the whole
> `SOLVE_KNUTH_*` estimator surface and the `SOLVE_F1_*` layer surface. No
> printed variable is one the binary never reads, so the list is a stale
> subset rather than a wrong one — but a config dump omitting two-thirds of
> the surface cannot on its own support a reproducibility claim. Read it
> together with this document's ENVIRONMENT section, and record compile-time
> choices separately. Build **date/time are not printed either**, contrary to
> what this section used to promise. Generating the printed list from the
> source at build time is an open code change.
> *(Corrected 2026-09-01: this section previously promised build date/time and
> complete coverage of the `SOLVE_*` surface.)*

Complements `--cpu-features` (ISA) and the
`canonical-host-fingerprint.json` sidecar (host env). Compile-time choices (LTO/PGO/-march/AVX-512) are not
runtime-introspectable — record them at build time (DEVELOPMENT.md
reproducible-build recipe + `build.sha`). No enumeration; exits 0.

### --canonical-config

```
solve --canonical-config <SCALE>            # 3 sha-determining env vars
solve --canonical-config <SCALE> --full     # also emit DFS_ITERATIVE=1 + DFS_CHECKPOINT=1
```

PSB calculator (2026-06-13). Hardcoded recipe table inside `solve.c` is
the authoritative source for `SOLVE_PER_SUB_BRANCH_LIMIT` per canonical
scale — the same values published in
[CANONICAL_HASHES.md §Reproducibility parameters](CANONICAL_HASHES.md#reproducibility-parameters).
Known scales: `1T 5.6T 10T 11.2T 100T 560T d2-10T`. *(2026-09-27, Q-852: after SCALE it accepts only `--full`; any other argument, or one after `--full`, is refused with exit 2 (not 25) and a `CANONICAL_CONFIG_ARGS=REFUSED` line naming it. Before that it was accepted and silently ignored, so a misspelt `--ful` printed the short form.)*

Output is sha-determining only — `SOLVE_DEPTH`, `SOLVE_NODE_LIMIT`,
`SOLVE_PER_SUB_BRANCH_LIMIT`. Deliberately does NOT emit `SOLVE_THREADS`
(not sha-determining; depends on caller hardware) or
campaign-operational vars (`SOLVE_ALLOW_BUILD_MISMATCH`,
`SOLVE_SKIP_AUTOMERGE`, `SOLVE_SKIP_IOPS_CHECK`).

Use case: launchers that want to avoid hardcoding PSB:

```
set -a; eval "$(./solve --canonical-config 100T)"; set +a
SOLVE_THREADS=128 ./solve 0 128
```

`set -a` is load-bearing: `--canonical-config` emits **bare** assignments
(`printf("SOLVE_DEPTH=%d\n", …)`, solve.c:43110) with no `export`, so a plain
`eval $(…)` creates shell variables that the child `./solve` never sees.
Measured on this tree: after `eval $(./solve --canonical-config 100T)`,
`$SOLVE_DEPTH` is `3` in the shell but `env | grep -c '^SOLVE_'` is **0**;
with the `set -a` form it is **3**. *(Corrected 2026-09-01.)*

Exit 0 on success; exit 25 on unknown scale or missing arg. Sha-neutral:
argv-dispatched, never on the enum path. No enumeration; exits immediately.

Motivated by the 2026-06-12 PSB math error (see
`petersm3/roae-private:LESSONS_LEARNED_2026_06_12_PSB_MATH_ERROR.md`)
where two re-derive launchers shipped with PSBs re-derived from a wrong
floor formula, costing ~16h of wall before being
caught against the recipe table.

### --estimate-knuth

```
solve --estimate-knuth <N_probes> [<p1> <o1> [<p2> <o2> ... up to <p28> <o28>]]
```

Knuth (1975) random-probe estimator (#195, exploration) for the **un-budgeted**
C1–C5 backtrack tree — estimates its total size *without enumerating it* and
without any shard/`solutions.bin` data (pure compute). Each probe is one random
root→dead-end walk: weight `W=1`; at a node with `d` live (C1/C2/C4/C5-satisfying)
children, `W*=d` and descend to a uniform-random one; stop at a dead end or a
depth-32 leaf. Averaging `N` independent probes is an **unbiased** estimate of:
`tree_nodes` (total nodes), `leaves_C1C2C4C5` (complete orderings), and
`leaves_canonical_C1C5` (C3-valid = canonical, un-deduped). Prints mean, 95 % CI,
relative error, and hit-rate for each. `SOLVE_THREADS` sets parallelism (default
`nproc`); each thread uses a **distinct** xorshift seed, derived as
`base ^ ((i+1) * 0x9E3779B97F4A7C15)` (`solve.c`). *(2026-11-03, FV2-E2, from Codex's fix-verification round: D1408 (F04-001#18): an infeasible prefix, and a subtree-sampler target depth out of range, now exit **1**; they printed the refusal and exited 0 with no estimate. D1460 (F04-001#4): under `SOLVE_KNUTH_C67=1` a prefix that places another pair in slots 24-27 is refused (exit 1), as G6 refused it under `SOLVE_KNUTH_PIN_SLOTS`. D1469 (F04-004#8): with `SOLVE_KNUTH_GENDER_STRICT=1` and scoring off, the cross-check line reads `UNCHECKED` (it runs inside the scorer) instead of a count of 0. D1466 (F02-013#2): the R-C1c line carries `se=` for each of its three masses. D1471 (F04-001#6): `SOLVE_KNUTH_SUBTREE_DEPTH` with `SOLVE_KNUTH_SEED` set is refused (exit 1): the subtree sampler seeds from the depth only)*

⚠ **[CORRECTED 2026-09-03 — this read "an independent xorshift seed" (Codex v2,
lane B sibling sweep).]** Distinct is not independent, and the distinction is
mechanical rather than pedantic: **xorshift64 has a single cycle of length
2⁶⁴−1**, so seeding threads differently chooses different *starting points on the
same orbit*, not different streams. Two threads whose start points happen to fall
within one thread's consumption of the cycle will replay the same values, and
nothing in the estimator detects that. The overlap probability is negligible at
the scales run here (~10⁻⁵ pairwise at the headline budget), so **no published
figure is affected** — but the guarantee the old word implied does not exist, and
a reader sizing a much larger run should know which property they actually have.
A genuinely independent construction would need a generator with provably
disjoint substreams, which this is not.

- No prefix → the whole C1–C5 tree (all 56 first-level branches).
- A `<p> <o>` prefix (up to **28** levels, e.g. `22 0 30 1 20 0`) scopes the estimate
  to one branch / sub-branch.
- `N_probes = 0` → **exact deterministic** subtree count instead of estimation
  (only tractable for a deep prefix; used to validate the estimator against
  ground truth — matches to <1 % at prefix depths 22/24/26).

> ✅ **Output-honesty fixes landed 2026-09-04** (Codex v2 `solve.c@8073`, `@8136`, `@8137/@8093/@8149`,
> `@8341`, `@8343` — the adjudication's own finding identifiers, written with `@` because they are not line numbers in this tree). All are estimator-only and sha-neutral.
>
> **`CI=UNAVAILABLE` and `STARVATION` replace two CIs that were never meaningful.** Every
> interval now uses the **sample** variance (divisor `N-1`, not `N`) — the old intervals were
> biased narrow, worst exactly where it matters. At `N < 2` the variance is undefined and the
> code used to print an interval anyway: at `N=1` a zero-width `95%CI=[x, x]` with
> `relerr=0.00%`, which reads as infinite precision rather than as no information. It now prints
> `CI=UNAVAILABLE (N<2 probes)`. And **`est=0` with `0` hits is a sampling artifact, not a
> bound** — it now prints `STARVATION (0 hits in N probes)` and no interval, because none is
> meaningful. Measured at `N=2`: `relerr` moves 28.06 % → 39.68 % on `tree_nodes` (the honest,
> wider interval) and the two leaf layers switch from `95%CI=[0,0]` to `STARVATION`. The fiber
> layers had **no hit counters at all** and now have them. All three emission sites go through
> one helper, because three sites drifted apart once and would again.
>
> **The reported probe count is now the count that RAN.** `pthread_create`'s return was
> discarded, and the denominator was built from the *planned* quota, so a worker that never
> launched still contributed its full share while running nothing — a silently biased number at
> exit 0 (measured 2× low under a create-failing preload). Both `pthread_create` and
> `pthread_join` are checked (`ESTIMATOR=ABORTED-WORKER-LAUNCH`, exit 70), the denominator comes
> from a worker-side executed-probe counter, and a `KNUTH-PROBES planned=<n> executed=<n>` line
> plus a whole-line `KNUTH_PROBES=EXECUTED-EQ-PLANNED` token is printed. A shortfall is fatal.
> The one legitimate zero — a strict-dead prefix, where no probe *should* run — is named
> `KNUTH_PROBES=SKIPPED-DEAD-PREFIX` rather than lumped in with a failure.
>
> ⚠ **Exact mode (`N_probes = 0`) does NOT support the strict walk predicates, and now says so.**
> `exact_count()` prunes on C1/C2/C5 only — it has no Moore-parity, Moore-rhythm or
> Schulz-gender predicate. Two consequences, both now fixed. It **ignored its own dead-prefix
> guard**: with a strict flag set and a prefix that violates it, the code printed
> `STRICT-PREFIX DEAD … reporting zero estimates` and then printed *non-zero counts* directly
> beneath — worse, it spent unbounded time enumerating a subtree it had just proven empty
> (measured 2026-09-04: the pre-fix binary did not finish an 11-level dead prefix in 120 s; the
> fixed one returns zeros instantly with `EXACT_COUNT=DEAD-PREFIX`). And on a *live* prefix it
> silently counted the **unrestricted** subtree while strict flags were active, so the
> "validation anchor" validated a different tree than the estimator was sampling. That
> combination is now **refused** — `EXACT_COUNT=REFUSED-STRICT-UNSUPPORTED`, exit 2 — rather
> than implemented, because duplicating the worker's predicate logic in a second place is how
> the R11 gate-2 defect arose. Unset the strict flags, or use the sampling estimator, which does
> implement them. **Supported matrix:** exact mode ⟂ strict flags (refused); sampling mode ×
> strict flags (supported); either mode × a plain prefix (supported).

Sha-neutral: argv-dispatched, reuses (copies) the `backtrack()` prune predicates,
never touches the enumeration/merge path (`--selftest` unchanged). No shard data. *(2026-09-27, Q-865: `<N_probes>` must be an unsigned decimal number (0 is the exact mode), each `<pN>` a pair index in 0..31 and each `<oN>` 0 or 1, read whole; anything else is refused with exit 2 and `ESTIMATE_KNUTH_ARGS=REFUSED`, before the stack check. `atoi` read a non-numeric pair as pair 0.)*
Exits 0 on a completed estimate. Exits **1**, with a stderr message and no `ESTIMATE_KNUTH_ARGS` line, when `<N_probes>` is missing, when the prefix is not a whole number of `<p> <o>` pairs or has more than 28, and when the stack limit is finite and under 16 MB (`ulimit -s 16384` is enough; the default 8 MB is refused). The thread count is capped at 256 and is 1 when `<N_probes>` is smaller than it. Reuses the same C1–C5 constraints as the enumerator so it walks the
identical tree. See `petersm3/roae-private:SEARCH_SPACE_CHARACTERIZATION_PLAN.md`
and `ANALYSIS_195_*` for method + results.

### --knuth-dump-prefix

```
solve --knuth-dump-prefix <depth> <seed>
```

**Dev/calibration utility** (companion to `--estimate-knuth`). Emits a single random
VALID (C1–C5) deep prefix, to the requested `<depth>`, as a `"<pair> <orient> ..."`
list on stdout — the input format the `--estimate-knuth` prefix argument consumes.
Used to generate the deep prefixes for the exact-count calibration audit that
validates the Knuth random-probe estimator against ground truth. `<seed>` seeds the
walk so a prefix is reproducible. Sha-neutral: argv-dispatched, off the
enumeration/estimator hot path — never touches `--selftest` or the enum. Exits 0. A missing `<depth>` or `<seed>` prints the usage line and exits **1**, with no token. A `<seed>` of 0 runs as `0x9E3779B97F4A7C15`. *(2026-09-27, Q-852: it takes exactly two arguments; any further argument is refused with exit 2 and a `KNUTH_DUMP_PREFIX_ARGS=REFUSED` line naming the first one, before the descent runs. Before that it was accepted and silently ignored.)* *(2026-09-27, Q-865: `<depth>` must be a whole number in 1..30, where `atoi` read garbage as 0 and a value outside 1..30 was clamped silently; `<seed>` must be an unsigned integer, decimal or `0x` hex, as `strtoull` base 0 reads it, with no sign. Anything else is refused with exit 2 and `KNUTH_DUMP_PREFIX_ARGS=REFUSED`.)* *(2026-11-03, FV2-E2, from Codex's fix-verification round: D1405 (F12-001#5): `<depth>` is 1..28, the most prefix levels `--estimate-knuth` reads, so every prefix it emits round-trips; 29 and 30 are refused with exit 2. D1404 (F12-001#4): a greedy descent that dead-ends short of `<depth>` still prints the prefix and `PREFIX_DEPTH_REACHED <n>`, and now exits **1**)*

### --validate-launcher-config

```
solve --validate-launcher-config <SCALE> <PSB>
```

Pre-flight gate (2026-06-13, companion to `--canonical-config`). Asserts
the caller's `SOLVE_PER_SUB_BRANCH_LIMIT` matches the canonical recipe
for the given scale. Intended for launcher pre-flight:

```
./solve --validate-launcher-config 100T "$PSB_OVERRIDE" || exit 1
```

Exit codes:
- `0` — PSB matches recipe; safe to launch.
- `1` — PSB mismatch; sha-reproduction will fail. Stderr includes the
  diff and the fix (`solve --canonical-config <SCALE>`).
- `25` — **unknown scale (a typo)** or bad arg count. Stderr lists the scales
  that carry a published PSB, generated from the recipe table itself. (Note:
  exit 25 is also used elsewhere by the sub-canonical hard-gate —
  `SOLVE_NODE_LIMIT < 1T` without `SOLVE_PER_SUB_BRANCH_LIMIT` set and without
  `SOLVE_ALLOW_SUB_CANONICAL=1`; see the Hardening overrides table. The two uses
  are distinguished by the stderr message and by which subcommand was invoked.) *(2026-09-27, Q-852: it takes exactly two arguments; any further argument is refused with exit 2 and a `VALIDATE_LAUNCHER_CONFIG_ARGS=REFUSED` line naming the first one, with exit 2, not 25,. Before that it was accepted and silently ignored.)* *(2026-09-27, Q-865: `<PSB>` must be a whole decimal number of 1 or more; anything else, such as `1e3`, is refused with exit 2 and a `VALIDATE_LAUNCHER_CONFIG_ARGS=REFUSED` line naming it, before anything runs. Before that `atoll` read it as 0 or as its numeric prefix, and compared that with the recipe.)*
- `34` — **known scale, nothing to validate.** The scale is real and
  `--canonical-config` resolves it, but it publishes no per-sub-branch budget, so
  there is no PSB to check. Currently only `d2-10T`: depth-2 mechanics do not use
  one, and a launcher targeting it must not set `SOLVE_PER_SUB_BRANCH_LIMIT` at
  all. **This is not an error condition** — a launcher pre-flight should treat 34
  as "proceed without a PSB", not as an abort.

  *Added 2026-08-29 (Q-345). Before that, a known-but-PSB-less scale fell through
  to the `25 unknown scale` path and was reported with the byte-identical message
  and exit code as a typo, while `--canonical-config` resolved the same scale
  cleanly — so the two subcommands disagreed about whether it existed. A
  pre-flight that reports "unknown scale" for a real configuration fails **open**
  for any caller that does not inspect the exit code, which is the whole point of
  a pre-flight. Q-324 corrected the documentation; this corrects the code beneath
  it.*

Sha-neutral. No enumeration; exits immediately. Bake into every
canonical-targeting launcher; catches PSB typos before any VM is
provisioned.

### --cpu-features

```
solve --cpu-features
```

Diagnostic. Prints `__builtin_cpu_supports` results for all AVX-512
sub-extensions (f / bw / dq / vl / vpopcntdq / vnni / bitalg / vbmi /
vbmi2) plus avx2, bmi2, popcnt, fma. Concludes with the composite
verdict `v2 AVX-512 dispatch ready: YES/NO` based on the
foundation+bw+vpopcntdq triple that a **future** v2 dispatcher would require. *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `CPU_FEATURES_ARGS=REFUSED` line, before anything is printed. Before that it was accepted and silently ignored.)*

> ⚠️ **This build has no vectorised path.** The subcommand's own header says
> it reports capability "used by *future* AVX-512 runtime dispatch" with "no
> behavioral change to canonical enumeration" (solve.c:43203-43212), yet on a
> capable host it printed (until 2026-11-03) a YES verdict asserting a vectorised path will be
> selected (`avx512_ready`, solve.c:43230-43232). Measured on this tree:
> `solve.c` contains 17
> `avx512`/`AVX-512` strings and **zero** occurrences of `_mm512_*`,
> `immintrin.h`, or `__attribute__((target(...)))` — there is no vectorised
> path to select, so a YES here does not explain throughput. Rewording that
> printf was an open code change until 2026-11-03. *(Doc corrected 2026-09-01: this sentence
> previously attributed the triple, in the present tense, to a dispatcher that
> exists in this build.)* *(2026-11-03, Codex final review F12-001#15: the printf is reworded; on a capable host it prints `YES - capable, but this build has no vectorized path; scalar code runs`.)*

No enumeration; instantaneous. Used by the private benchmark script's fingerprint
capture and by pre-flight checks before AVX-512 work.

Exits 0 always.

### --cpu-freq

```
solve --cpu-freq [THRESHOLD_MHZ]
```

Diagnostic. Reads `cpu MHz` from `/proc/cpuinfo`, reports cores / min /
avg / max across all cores, and emits a HEALTHY or THROTTLED verdict
against `THRESHOLD_MHZ` (default 2000). Useful mid-bench to detect
thermal throttling that would invalidate the run — 128-core hosts on regular
(non-Spot) capacity have been observed to hand back hosts
running at ~600 MHz instead of the expected 2596 MHz base / 3700 MHz
boost. This subcommand IS the pre-flight probe; the project's campaign launcher
calls it directly and logs `[--cpu-freq] cores=... below=N`. (This line
previously named a companion script that does not exist in this repository.
Corrected 2026-08-09.) *(2026-09-27, Q-852: it takes at most one argument; any further argument is refused with exit 2 and a `CPU_FREQ_ARGS=REFUSED` line naming the first one, before /proc/cpuinfo is read. Before that it was accepted and silently ignored.)* *(2026-09-27, Q-865: The threshold must be a whole number of MHz in 1..1000000; anything else, such as `2x`, is refused with exit 2 and a `CPU_FREQ_ARGS=REFUSED` line naming it, before anything runs. Before that `atol` read it as 0 or as its numeric prefix.)*

No enumeration; instantaneous. Exits 0 if HEALTHY, 1 if any core is
below threshold, 2 on I/O error.

### --extended-selftest (solve.py, NOT a solve C subcommand)

```
python3 solve.py --extended-selftest <path-to-solve-binary>  # bare "solve.py" until 2026-11-12, CX-37C-I: the file is not executable, so the bare name exits 127
```

A `solve.py` command (the `extended_selftest` function in solve.py) — **not** a `solve`
C subcommand; `solve --extended-selftest` is not dispatched by the binary.
Runs the 9-subtest harness covering single-thread / multi-thread / different
node limits / clean and resumed runs. Stricter than `--selftest`. It is a regression suite to run by hand
before a change to the DFS, resume or merge code; no gate script in this repository runs it. *(2026-10-01, Codex R12b #16: subtest 1 now also compares the three agreeing shas with the canonical selftest sha `403f7202…`, as its docstring always said; before that it checked only that the three paths agreed with one another, so a regression common to all three passed.)* *(2026-12-14, Codex F12-009#7: subtests 2 and 3 now also compare their 200M single-shot shas with the reference recorded in [CANONICAL_HASHES.md](CANONICAL_HASHES.md); before that the four 200M shas were compared only with each other.)*

### --compare-depth-profile (solve.py only)

```
python3 solve.py --compare-depth-profile RUN_A.log RUN_B.log [--compare-depth-profile-threshold 0.005]  # bare "solve.py" until 2026-11-12, CX-37C-I: the file is not executable, so the bare name exits 127
```

`solve.py` companion command (not a `solve` C subcommand). Tree-walk
validator: parses the `DEPTH_PROFILE depth=<d> nodes=<n>` lines from
two run logs (each produced with `SOLVE_DEPTH_PROFILE=1`; `.gz` logs
accepted) and reports per-depth plus overall **L1 / distribution
divergence**, PASS if under the threshold (default 0.5%). For
cross-build / cross-architecture / cross-thread determinism checks.
Tolerance-based, **not** byte-exact: the parallel per-sub-branch budget
cutoff overshoots by a thread-timing-dependent amount, so node counts
wiggle slightly even on identical inputs — for the full enumeration the solution sha256 is the
byte-exact anchor, but a budgeted parallel `--sub-branch` shard sha is no anchor, because there the record set itself varies run to run (⚠ *corrected 2026-09-27, Q-871; see §--sub-branch*); this catches *gross* tree-walk divergence. For full
(EXHAUSTED) runs the profiles match exactly. Exit 0 = PASS, 1 = FAIL,
2 = missing/empty profile, or one whose `DEPTH_PROFILE` lines total zero nodes (since 2026-10-22, CX-35V-D: two zero-node profiles compared as divergence 0 and printed PASS).

### --verify

```
solve --verify [solutions.bin]
```

Independent constraint verification: reads every record of the
specified file (default `solutions.bin` in CWD), reconstructs the
full 64-hexagram sequence, and checks C1, C2, C3, C4, C5
independently of the enumeration code path. Catches enumeration
bugs that produce subtly wrong outputs.

Auto-detects ROAE-header (full canonical solutions.bin) vs raw
shard mode (sub_*.bin file with no header). *(2026-10-03, Q-706: shard mode checks C1-C5 and decoding only. A raw shard is written in hash-slot order and is not deduplicated across shards, so the sort-order and duplicate checks are skipped, and the output now says so: both counter lines read `not checked (shard mode)`, the PASS sentence says `shard mode: sort order and duplicates NOT checked`, and a whole-line `VERIFY_SCOPE=shard` token is printed (`VERIFY_SCOPE=full` for a file with a header). Before this, shard mode printed 0 for both counters and `sorted, no duplicates` in its PASS sentence, so a shard holding the same record twice passed with that sentence. Pinned by `tests.py`'s `TestSolveVerifyShardScope`.)*

Reports PASS or per-record failure counts. Fast — the constraint
checks are pure-arithmetic per record. *(2026-09-26, Q-845: it checks ONE file, plus the optional `--expect-kw`. A second file name is refused with exit 2 and a `VERIFY_ARGS=REFUSED` line, before any file is read. Before that the argument loop let the last file name win, so `./solve --verify a.bin b.bin` verified `b.bin` alone and said nothing about `a.bin`.)* *(2026-09-26, Q-849: an argument that begins with `-` and is not `--expect-kw` is refused with exit 2 and a `VERIFY_ARGS=REFUSED` line; name such a file as `./-name`. Before that an unknown option was taken as the file name.)* Verdict and exit: `VERIFY=PASS` exit 0; `VERIFY=FAIL` exit 1 (a C1-C5, decode, sort-order or duplicate failure, or King Wen absent under `--expect-kw`); `VERIFY=ERROR` exit **30** when nothing could be vouched for: the header's record count and the file's size disagree (truncated, short or surplus data), a record byte has reserved bit 0 set, or the file holds zero records. Exit 10 (file cannot be opened) and exit 20 (bad magic with a size that is not a whole number of records, or an unsupported header version) print no `VERIFY=` line.

### --validate

```
solve --validate [solutions.bin]
```

Parallel (OpenMP + mmap) whole-file checker: per-record C1-C5,
strict-ascending sort order, and King Wen presence. Unlike
`--verify` it has no headerless-shard fallback — it requires a
valid `ROAE` header and aborts on bad magic or unknown version. *(2026-09-26, Q-845: it checks ONE file, plus the optional `--expect-kw`. A second file name is refused with exit 2 and a `VALIDATE_ARGS=REFUSED` line, before any file is read. Before that the last file name won and the others were silently skipped.)* *(2026-09-26, Q-849: an argument that begins with `-` and is not `--expect-kw` is refused with exit 2 and a `VALIDATE_ARGS=REFUSED` line; name such a file as `./-name`. Before that an unknown option was taken as the file name.)* *(2026-10-02, batch 34, Codex review A11R #1: it, `--verify` and every other reader of the `ROAE` header also refuse a header whose record count cannot be framed, that is, whose `32 + 32·N` byte size does not fit a signed 64-bit count, with `ERROR: header declares N records; a solutions.bin of that many records cannot be framed (more than M), so the count is corrupt (A11R #1)`, and the file then fails as a header with an unsupported version does (`--verify` exit 20, `--validate` exit 1); no new exit code. Before this such a count wrapped negative, and `--verify` passed a header-only file with exit 0.)*

> ⚠️ **King Wen presence is reported, not enforced — in *both* checkers.**
> `kw_found_v` is printed (`solve.c:45011` for `--validate`, `:44563` for
> `--verify`) and is folded into neither verdict: `--validate` returns
> `errors > 0 ? 1 : 0` and prints `VALIDATE=PASS|FAIL` (`solve.c:45039-45040`);
> `--verify`'s `total_fail` (`solve.c:44592`) sums C1-C5, decode, sort and dup
> only. Measured on this tree: an artifact with the King Wen record deleted
> and its header count patched prints `King Wen present:  No` and
> `ALL CONSTRAINTS VERIFIED`, exiting **0** — and `--verify` on the same file
> also exits 0. Sort order and cross-record duplicates *are* enforced — the
> sorted-order loop clears `sorted_ok` and counts the error (solve.c:44904-44905);
> the same fixtures, deliberately unsorted or carrying an adjacent duplicate,
> both exit **1**. So treat the KW line as a banner and check it by eye.
>
> **`--expect-kw` closes the open change, opt-in (added 2026-09-04).** Both checkers now accept
> `--expect-kw`, mirroring `verify.py --expect-kw`: with it, King Wen's absence is folded into the
> verdict and the run exits non-zero; without it, behaviour is exactly as described above. Both
> **`--validate` now emits `VALIDATE=PASS|FAIL` too (added 2026-09-04).** Until then it had **no
> `KEY=value` verdict token at all** — only the prose `Result: ALL CONSTRAINTS VERIFIED`, which a
> harness could gate on only by matching output *shape*. That is the failure that cost this project a
> run once already, when a monitor grepped `"SEARCH COMPLETE"` against a solver writing
> `"SEARCH_COMPLETE"` (`HISTORY.md`). Both prose lines are unchanged and kept for human readers;
> `grep -qx VALIDATE=PASS` is now the machine-readable sibling. `--verify` has emitted
> `VERIFY=PASS|FAIL` since it was written, and it has a third value, `VERIFY=ERROR` (exit 30), for a file it can vouch for nothing about: a record count that disagrees with the file's size, a reserved bit set, or zero records.
>
> print a whole-line `KW_REQUIRED=YES|NO` token so a log says which contract was in force. It is
> **not** the default, and must not become one: the "expect exactly one canonical KW record per
> file" rule was retracted 2026-09-02 (registry `RP-60347080`) because a shard or a budgeted slice
> legitimately lacks the record, and `tests.py`'s `TestSolveVerifyKingWenScope` pins the
> reported-not-enforced default with a mutation test that goes red on exactly that change.
>
> ⓘ **Line citations in this box were re-measured 2026-09-04 and five were stale** — they read
> lines 21451, 21063, 21456, 21065 and 21359, which now land in unrelated KC walk and RNG
> code (line 21451 was then a `memcmp`, line 21359 a `kc_splitmix64` call). `solve.c` grew by roughly 16,500
> lines between the citation and this reading. The claims themselves were all still true; only the
> coordinates had moved. The two `solve.c@21051/@21439` references below are NOT tree coordinates
> and were left alone: they are the Codex adjudication's own identifiers for the finding (written with
> `@`, not `:`, so they cannot be read as line numbers), used the same way in the `validate_mode` engine comment at solve.c:44809-44819. ⓘ *Note appended 2026-09-26 (Q-519); the sentence above is kept as written:* its reason is half wrong. This document writes the identifier with `@`, but the `validate_mode` engine comment, and the `--expect-kw` and `--verify` King Wen comments in `solve.c`, write the same identifier with a colon in place of each `@`, which is exactly the line-number form (not reproduced here, because `scripts/citation_line_gate.sh` would read it as a line citation). Leaving the identifier unremapped is still right: it names a Codex finding, not a line of this tree. The colon-prefixed copies in `solve.c` look the same as real line citations, so a bulk citation remap over `solve.c` comments would rewrite them unless it is told to skip them.
>
> `--validate`'s runtime banner also used to list "King Wen presence" among the things it
> *checks*, which contradicted this note; corrected 2026-09-04 (Codex v2 `solve.c@21051/@21439` — this document wrote the number 21058, colon-prefixed, for that identifier until 2026-09-07; solve.c's own copies all read `21051`).
> The behaviour was always deliberate — the promise was the defect. *(Added 2026-09-01;
> extended 2026-09-04.)*

**Not a superset of `--verify`.** `--verify` already checks sort
order and duplicates (and reports King Wen presence — see the note
above; neither checker enforces it). Both detect duplicates the same way:
adjacent records that compare equal under `compare_canonical` (orient bits
masked) are two records of one canonical pair-order class — the class this
format is deduplicated by — and both checkers fail them.
⚠ **[CORRECTED 2026-10-02, batch 34, Codex review A11R #2 — this paragraph said `--validate` "only flags
records that compare equal under `compare_solutions`, i.e. byte-identical ones", so two orientation variants of one ordering passed `--validate` and failed `--verify`. That described the code
accurately and was the defect: `--validate` printed `VALIDATE=PASS` on a two-record file of King Wen and King Wen with one pair reversed. It now reports
`duplicate pair-order class at index N` and fails. See documentation/CORRECTIONS.md.]** `--validate` still stops
at the first ordering violation, while `--verify` counts them all.
Run both: treat `--verify` as the dedup authority and `--validate`
as the fast parallel constraint sweep over large files.
*(Corrected 2026-08-01, solve.c sweep: this section previously
called `--validate` a "stricter version of `--verify`".)*

### --verify-rule2

> ✅ **Live subcommand** — dispatched by `solve.c` (implemented/restored 2026-06, task #156).
> gz-aware (#169), sha-preserving (post-enumeration analysis, no enumeration-path impact). See [MCKENNA.md](MCKENNA.md) for context.

```
solve --verify-rule2 [solutions.bin]
```

[McKenna](CITATIONS.md#mckenna-mckenna1975) Rule 2 audit (cf. *The Invisible Landscape*, Chapter 9): for
each record, count value-1 transitions and check whether each occurs
at a "C2-forced position" — i.e., the orient-flip alternative for
the surrounding pair would have produced a value-5 transition. King
Wen's two value-1 transitions occur only at such C2-forced positions
per McKenna; this subcommand measures the violation rate across the
records a `solutions.bin` **declares**. Sha-preserving (post-enumeration
analysis, no impact on the enumeration code path). See [MCKENNA.md](MCKENNA.md) for context. *(2026-09-27, Q-852: it takes at most one argument; any further argument is refused with exit 2 and a `VERIFY_RULE2_ARGS=REFUSED` line naming the first one, before the file is opened. Before that it was accepted and silently ignored.)* Verdict and exit, all three readers: `RULE2=TABULATED …` (a tabulation, never a FAIL), `NINTH_SIX=PASS|FAIL`, `WRAP_PARITY=PASS|FAIL`; FAIL is exit 1. A file with zero records prints `RULE2=ERROR` / `NINTH_SIX=ERROR` / `WRAP_PARITY=ERROR` and exits **30**. A bad magic, a reserved bit or an out-of-range pair index prints the same `*=ERROR` token and exits 20. Two exit-20 paths do not print the mode's own token: a short read prints only `ERROR: short read near record N` on stderr, and data after the declared records prints `VERIFY=ERROR`. An absent file is exit 10 with no token. Gate on the exit code.

> ⚠️ **Input-trust limits — these apply equally to `--verify-9th-six`
> and `--verify-wrap-parity`.** The three audit readers are tabulators,
> not validators; they trust the artifact more than `--verify` does.
>
> - **Framing: ✅ checked since 2026-10-23 (G6, Codex F04-001#19).** After the declared records each reader now requires the end of the stream (`verify_stream_ends_here`, as `--verify` does), prints `VERIFY=ERROR` and exits 20 on the fixture below; `--analyze` refuses it too. Before that fix: the record count came from the header
>   (`hdr_records`, solve.c:40962-40967) and the read loop is bounded by it (`n_records`, solve.c:40984),
>   with no comparison against the file's logical size. The Q-277
>   invariant — logical size == 32-byte header + 32 bytes per declared record —
>   landed in `--verify` only (`SOL_HEADER_SIZE`, solve.c:44415-44416); the three audit
>   readers were not swept. Measured on the earlier tree: a 96-byte artifact
>   whose header declares 1 record but carries 2 reports `records=1`,
>   scans only the first, and prints `RULE2=TABULATED` — likewise
>   `NINTH_SIX=PASS` and `WRAP_PARITY=PASS` — with the surplus record
>   silently unexamined, while `--verify` on the same file prints
>   `VERIFY=ERROR`.
> - **Pair indices: ✅ bounds-checked since 2026-09-25 (Q-520).** A record byte decodes to
>   `pidx = (rec[i] >> 2) & 0x3F` in the `--verify-rule2` scan loop (solve.c:40954-40984),
>   and indexes the global `pairs`/`n_pairs` table (solve.c:476-477), which has 32
>   entries. Before the fix there was no guard: a record byte of `0x80` (pidx 32) read past
>   the array and still printed a normal `RULE2=TABULATED` at exit 0. Each block is now
>   scanned by `sol_pidx_scan` before decoding; a bad byte prints `RULE2=ERROR` (`NINTH_SIX=`,
>   `WRAP_PARITY=`) and `ERROR: PAIR_INDEX_OUT_OF_RANGE: …` and exits 20. Since 2026-09-26 (Q-853) the same scan also refuses a record byte with reserved bit 0 set, checked across the record before its pair indices as `--verify` does: `ERROR: RESERVED_BIT_SET: PATH record R byte B = 0xVV has reserved bit 0 set; MUST be zero per SOLUTIONS_FORMAT.md; refusing to decode`, the same `*=ERROR` token, exit 20 (`--c3-min` also exits 20; `--analyze`/`--c3-dist` exit 1).
>
> So run these on artifacts `--verify` has already accepted; on a
> hand-crafted or corrupt file their verdicts are not trustworthy.
> Adding the framing invariant to all three readers is an open code change.

### --verify-9th-six

> ✅ **Live subcommand** — dispatched by `solve.c` (task #156). gz-aware (#169),
> sha-preserving (post-enumeration analysis). See [MCKENNA.md](MCKENNA.md) for context.

```
solve --verify-9th-six [solutions.bin]
```

Audit of the "9th six" — the single between-pair value-6 transition
that every C1-C5 record contains (C5's `6:9` budget = 8 within-pair
value-6 from WPD=6 pairs + exactly 1 between-pair). Tabulates the
distribution of which boundary index that between-pair value-6 lands
at. In King Wen, it lands at boundary 19 (the transition between
hexagrams 38 and 39, the unique "synthetic" value-6 noted by McKenna
in Chapter 9). Sha-preserving. Subject to the input-trust limits noted
under `--verify-rule2` above — unchecked framing. Pair indices are
bounds-checked (`sol_pidx_scan`, Q-520): a byte decoding to pair index 32 or more exits 20. *(2026-11-04, CX-36N-B, Codex final review F12-001#10: this said "unchecked `pidx` bound".)* *(2026-09-27, Q-852: it takes at most one argument; any further argument is refused with exit 2 and a `VERIFY_9TH_SIX_ARGS=REFUSED` line naming the first one, before the file is opened. Before that it was accepted and silently ignored.)*

### --verify-wrap-parity

```
solve --verify-wrap-parity [solutions.bin]
```

Tabulates the wrap-around parity of every record — whether the value between the
last and first hexagram is odd (d ∈ {1, 3, 5}; d = 5 is a valid wrap, see [CIRCULAR_KING_WEN.md](CIRCULAR_KING_WEN.md), though the 560T canonical has none; *2026-11-04, CX-36N-B, Codex final review F12-001#9: this read "(d=1/3 split)"*) — and reports the odd/even fractions
and the d=1 vs d=3 breakdown. At the 560T canonical, 100% of records are odd-wrap
(91.83% d=3, 8.17% d=1). gz-aware (#169), sha-preserving (post-enumeration analysis).
Subject to the input-trust limits noted under
`--verify-rule2` above — unchecked framing. Pair indices are bounds-checked (`sol_pidx_scan`, Q-520): a byte decoding to pair index 32 or more exits 20. *(2026-11-04, CX-36N-B, Codex final review F12-001#10: this said "unchecked `pidx` bound".)* *(2026-09-27, Q-852: it takes at most one argument; any further argument is refused with exit 2 and a `VERIFY_WRAP_PARITY_ARGS=REFUSED` line naming the first one, before the file is opened. Before that it was accepted and silently ignored.)*

### --f4p-verify

```
solve --f4p-verify
```

Two-language gate for the 13 F4' ordering-layer functionals (the pre-registered
battery of [documentation/CRITIQUE.md](CRITIQUE.md) §F4'): computes each on the King Wen sequence
and checks against the embedded KW expected values. Ground truth is
`solve.py --f4p-verify`; the two outputs must match line-for-line (verify_all.sh
diffs them). Exit 0 iff all 13 match. Sha-neutral (argv-dispatched, never on the
enumeration path). Population scoring of the same functionals:
`SOLVE_KNUTH_SCORE_F4P` below. *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `F4P_VERIFY_ARGS=REFUSED` line, before anything is computed. Before that it was accepted and silently ignored.)*

### --dav-verify

```
solve --dav-verify
```

Two-language gate for the 9 [Davis (2012)](CITATIONS.md#davis2012) composite candidates (pre-registered in
documentation/CRITIQUE.md §Davis): computes each on the King Wen sequence and checks
against the embedded KW expected values. Ground truth is `solve.py --dav-verify`;
outputs must match byte-for-byte. Exit 0 iff all 9 match. Sha-neutral. Population
scoring: `SOLVE_KNUTH_SCORE_DAV` below. *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `DAV_VERIFY_ARGS=REFUSED` line, before anything is computed. Before that it was accepted and silently ignored.)*

### --dav2-verify

```
solve --dav2-verify
```

Two-language gate for the 2 [Davis (2012)](CITATIONS.md#davis2012) wave-2 candidates
(`tquartet` = C-D9 coordinated per-trigram-rotation quartet at Davis's compactness, KW=1;
`xunslots` = C-D10 Xun-bearing hexagrams at the twelve x7/x8 decade slots, KW=5;
pre-registered in `roae-private/R8_DAVIS_PREREG_2026_07_10.md` §3.1/§3.2): computes each
on the King Wen sequence and checks against the embedded KW expected values. Ground truth
is `solve.py --dav2-verify`; outputs must match byte-for-byte. Exit 0 iff both match.
Sha-neutral. Population scoring: `SOLVE_KNUTH_SCORE_DAV2` below. (C-D5 `namedsize` is
operator-declined — prereg §3.3 — and is deliberately not implemented.) *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `DAV2_VERIFY_ARGS=REFUSED` line, before anything is computed. Before that it was accepted and silently ignored.)*

### --db1-verify

```
solve --db1-verify
```

Two-language gate for Drasny's **"Rule of Ten"** candidate **D-B1** (Rule-of-Ten
conformity count), operational spec frozen in
`roae-private/DRASNY_RULE_OF_TEN_SCOPING_2026_07_11.md` (measured 2026-07-11:
verified true and reported as a data-like fitted description — a tautology of a
KW-extracted template, no p attached; [TR-10 §3b](../reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md)). Asserts that the bit-structural precedence classifier
(`B ≻ A ≻ F ≻ C ≻ D ≻ E ≻ G`) reproduces Drasny's Table 4.1 (book p. 75) for all 64
hexagrams with his G1 and G2 merged into one class (seven classes, as the conformity score needs; Codex FV-G4-C6#3) — flip-equivariant, C1-pair-consistent, zero
residue, group sizes (A,B,C,D,E,F,G)=(5,4,4,4,6,3,6) — and that the King Wen
pair→slot conformity count **X = 22** (deviant slots 2 5 7 10 11 15 18 24 31 32, i.e.
Drasny's Table 4.2 list of 10 deviant pairs), plus the analytic uniform-permutation
null mean **E[X] = 190/32**. Ground truth / SPEC is `solve.py --db1-verify`; outputs
must match byte-for-byte. Exit 0 iff all pass. Sha-neutral (argv-dispatched, never on
the enum/selftest path). Population scoring (Null B): `SOLVE_KNUTH_SCORE_DB1` below.
Attribution: József Drasny (*The Yi-globe*, 2007/2011); the classifier reduction and
conformity operationalization are ROAE's. **Name-collision note:** unrelated to Scott
Davis's (2012, p. 126) separately-named "rule of ten" (#18/#27 ten ordinals apart,
registry C-D14). *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `DB1_VERIFY_ARGS=REFUSED` line, before anything is computed. Before that it was accepted and silently ignored.)*

### --rc4b-verify

```
solve --rc4b-verify [SEQ]
```

Two-language gate for the **R13 HEC two-convention** parity predicates (exception-clause
robustness re-run of the published R-C4 rows; design frozen 2026-07-11, private repo).
Without an argument, computes on the King Wen sequence — over the 36 inversion-class
positions in first-occurrence order, with [Schulz 1990](CITATIONS.md#schulz1990-motifs) /
[Cook 2006](CITATIONS.md#cook2006) minority-line gender (popcount < 3 male → odd class
position, > 3 female → even; popcounts {0, 3, 6} exempt) — and asserts the analytic KW
anchors:

- `rc4_viol` = 2, at class positions 25 and 26 (adjacent; the exception pair first
  recognized by Zhu Yuansheng, 13th c., per Schulz 2018 fn. 42);
- `rc4a_le2` — the published ≤2-violation relaxation (R-C4-A) passes;
- `rc4b_exc_form` — the Cook-faithful exception form (**R-C4-B**: 0 violations OR exactly
  2 at adjacent positions, i.e. strict parity up to one adjacent-transposition defect;
  a subset of R-C4-A by construction) passes;
- `rc4c_kw_locus` — 2 violations exactly at {25, 26} (**R-C4-C**; KW-anchored,
  data-like, report-only) passes;
- `rc3_exact` / `rc3w_sgap` — the level-3 class positions equal KW's
  {7,10,12,19,24,27,30,31,33,36} and contain the {6,4,2,2,0} gap window.

With a 64-int `SEQ` argument, instead prints
`viol,vp0,vp1,rc4a,rc4b,rc4c,rc3,rc3w` for cross-language / corpus-control gating.
Ground truth is `solve.py --rc4b-verify`; outputs must match byte-for-byte. Exit 0 iff
all anchors pass. Sha-neutral (argv-dispatched, never on the enum/selftest path). *(2026-09-27, Q-852: it takes at most one argument (SEQ); any further argument is refused with exit 2 and a `RC4B_VERIFY_ARGS=REFUSED` line naming the first one, before anything is computed. Before that it was accepted and silently ignored.)* A `SEQ` that is not 64 distinct whole numbers 0..63 (a wrong count, a repeat, a value out of range, or a token that is not a decimal number) prints `--rc4b-verify: need 64 distinct ints 0..63 (a permutation), got …` on stderr and exits **1**, with nothing on stdout.
Population scoring: the R-C4-B/R-C4-C mass lines ride `SOLVE_KNUTH_SCORE=1` (paired with
the published R-C4 line on identical probes); optional per-leaf T1 assertion:
`SOLVE_RC4B_ASSERT_T1` below.

### --rc1c-verify

```
solve --rc1c-verify [SEQ]
```

Two-language gate for the **R6 circular anchor-adjacency** predicate (**R-C1c**):
whether the A2 anchor pair `{21, 42}` falls in pair slot 2 or slot 32, and whether
those slots are adjacent, on a circular (wrap-around) reading. Without an argument,
computes on the King Wen sequence and asserts the analytic KW anchors — `slot2 = 0`,
`slot32 = 1`, `adjacent = 1`. With a 64-int `SEQ` argument, instead prints
`slot2,slot32,adjacent` for cross-language / corpus-control gating. Ground truth is
`solve.py --rc1c-verify`; outputs must match byte-for-byte. Exit 0 iff all anchors
pass. Sha-neutral (argv-dispatched, never on the enum/selftest path). *(2026-09-27, Q-852: it takes at most one argument (SEQ); any further argument is refused with exit 2 and a `RC1C_VERIFY_ARGS=REFUSED` line naming the first one, before anything is computed. Before that it was accepted and silently ignored.)* A `SEQ` that is not 64 distinct whole numbers 0..63 (a wrong count, a repeat, a value out of range, or a token that is not a decimal number) prints `--rc1c-verify: need 64 distinct ints 0..63 (a permutation), got …` on stderr and exits **1**, with nothing on stdout.

### --r11-verify

```
solve --r11-verify [SEQ]
```

Two-language gate for the **R11 frozen 8-axis violation bundle** — the g1..g6
tier-1 (T1) axes plus the g7, g8 tier-2 (T2) axes. (**"tier-1/tier-2" here is the
*scoring-axis class* — T1 = principled rules stated ahead of the data, T2 = data-like rules — and
is unrelated to the campaign "Tier 1" of the 11.2T canonical in the wall-clock table below, or to
the "Tier 1 determinism-hardening" of `SOLVE_SKIP_HOST_FINGERPRINT`. The archived evidence files
`dav_tier1.out`, `f5_tier1.out` and `perm_tier1.out` all carry *this* sense.) Without an argument, computes each
on the King Wen sequence and asserts the frozen KW expected vector `2,2,2,0,0,0,0,0`.
With a 64-int `SEQ` argument, instead prints the 8 values for cross-language /
corpus-control gating. This is the KW-reproduction gate for the `SOLVE_KNUTH_R11_HIST`
instrument. Ground truth is `solve.py --r11-verify`; the eight values must match. The two outputs are not byte-identical: `solve.py` also prints a `violation positions` line after its PASS line, which the C mode does not. *(2026-11-04, CX-36N-B, Codex final review F12-001#4: this said the outputs must match byte-for-byte.)*
Exit 0 iff the vector matches. Sha-neutral (argv-dispatched, never on the enum/selftest
path). *(2026-09-27, Q-852: it takes at most one argument (SEQ); any further argument is refused with exit 2 and a `R11_VERIFY_ARGS=REFUSED` line naming the first one, before anything is computed. Before that it was accepted and silently ignored.)* A `SEQ` that is not 64 distinct whole numbers 0..63 (a wrong count, a repeat, a value out of range, or a token that is not a decimal number) prints `--r11-verify: need 64 distinct ints 0..63 (a permutation), got …` on stderr and exits **1**, with nothing on stdout.

### --f5-verify

```
solve --f5-verify
```

Two-language gate for the 11 frozen F5 orientation-layer functionals
(pre-registered and frozen 2026-07-05 before any population measurement;
[Bonferroni](CITATIONS.md#bonferroni1936) N=11): computes each on the King Wen sequence and checks against
the embedded frozen-spec KW values (computed against `solve.py`
`binary_hexagrams`; #11 `f5_vdb_nuc` is a port of `solve.py vdb_nucorient` —
`solve.py --vdb-verify`, KW=29). Exit 0 iff all 11 match. Sha-neutral.
Population scoring: `SOLVE_KNUTH_SCORE_F5` below; explicit-sequence hook:
`SOLVE_F5_TESTVEC`. *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `F5_VERIFY_ARGS=REFUSED` line, before anything is computed. Before that it was accepted and silently ignored.)*

### --f6-verify

```
solve --f6-verify
```

Two-language gate for the 7 FROZEN F6 Nielsen-audit functionals — [Wu Deng's](CITATIONS.md#wudeng)
warp/weft skeleton (`warp_blocks`, `warp_pow2`, `warp_adj`, `wudeng_profile`,
`wudeng_slots`) plus the [Jing Fang](CITATIONS.md#jingfang) eight-palace
(bagong) measures (`palace_adj`, `palace_types`). Computes each on the King Wen
sequence and checks against the embedded frozen-spec KW values (KW =
6,6,1,1,8,2,24, computed against `solve.py binary_hexagrams`). Ground truth is
`solve.py --f6-verify`; the two outputs must match. Exit 0 iff all 7 match.
Sha-neutral (argv-dispatched, never on the enumeration path). Population
scoring: `SOLVE_KNUTH_SCORE_F6` below; `=2` + `SOLVE_F6_TESTVEC`:
explicit-sequence cross-verification hook. *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `F6_VERIFY_ARGS=REFUSED` line, before anything is computed. Before that it was accepted and silently ignored.)*

### --vdb-verify (solve.py only)

```
python3 solve.py --vdb-verify  # bare "solve.py" until 2026-11-12, CX-37C-I: the file is not executable, so the bare name exits 127
```

`solve.py` companion command (not a `solve` C subcommand). Verifies the 8 Van
den Berghe (c.1998–2005) structural candidates (elementary-pair skeleton,
special-pair placement, counter-couple slope locality, six-pair group closure,
sunrise, landscape, …) on the King Wen sequence against embedded expected
values. Prints one `vdb_<name>: <value> OK/FAIL` line per candidate. Exit 0 iff
all 8 match. Two-language convention: any `solve` C `--vdb-verify` must
reproduce this output byte-identically. `f5_vdb_nuc` (#11 of the F5 battery) is
a port of this tool's `vdb_nucorient` (KW=29). Sha-neutral.

### --registry-verify (solve.py only)

```
python3 solve.py --registry-verify  # bare "solve.py" until 2026-11-12, CX-37C-I: the file is not executable, so the bare name exits 127
```

`solve.py` companion command (not a `solve` C subcommand). Ground-truth checker
for the candidate-rule registry (`CANDIDATE_REGISTRY_2026_07`): runs every
`reg_*` checker against the King Wen sequence and asserts each equals its
registry KW-expected value. Prints one `reg_<id>: <value> OK/FAIL` line per
rule, then an `ALL N REGISTRY CHECKS PASS` / `N of M ... FAILED` summary. Exit 0
on full PASS, 1 on any mismatch. This is the ground truth for the per-leaf
`SOLVE_KNUTH_SCORE_REG` population scorer. Sha-neutral.

### --books-verify (solve.py only)

```
python3 solve.py --books-verify  # bare "solve.py" until 2026-11-12, CX-37C-I: the file is not executable, so the bare name exits 127
```

`solve.py` companion command (not a `solve` C subcommand). Book-claims
verification battery (added 2026-07-05, operator-approved "write code to prove
the statements in the book"): programmatically verifies, against the King Wen
sequence, the 14 machine-checkable structural claims surfaced by the 2026-07
book audits — Wu Deng's (1249–1333) warp/weft skeleton (WD-1..4), [Lai Zhide's](CITATIONS.md#laizhide)
(1525–1604) great-image endpoint feeders (LZ-1..2), [Goldenberg's (1975, JCP 2)](CITATIONS.md#goldenberg1975)
GF(2)⁶ algebra theorems T1–T4 + T7 including his H5↔H63-via-H7 mediator
example (G-T1..T7), the [Jing Fang](CITATIONS.md#jingfang) (77–37 BCE) eight-palace table against
[Nielsen 2003](CITATIONS.md#nielsen2003) Table 2 in all 64 cells (JF-1, re-exposing the corpus-gate
check), and the classical [Yu Fan](CITATIONS.md#yufan) (164–233) fandui/pangtong pair-structure
statement including Nielsen's printed 32-couple pangtong table (YF-1..2).
Classical items sourced via Nielsen, Bent (2003), *A Companion to Yi jing
Numerology and Cosmology*; Goldenberg encoded from the primary text (official
ILL scan read 2026-07-11; all five encoded claims G-T1..T4, T7 verified
first-hand), with [Hacker, Moore & Patsco (2002)](CITATIONS.md#hacker-moore2002) B:154
the entry that first surfaced the theorem statements. *(Source status
corrected 2026-09-01: this sentence previously graded the attribution as
annotation-only with the primary source still unread — a status the
attribution block at solve.py:10514-10517 and the ledger entry at
[CITATIONS.md](CITATIONS.md):2830 had already superseded on 2026-07-11.)* Prints one PASS/FAIL line per claim
with expected + computed values. Exit 0 iff all 14 pass. Wall <1 s.
Attribution per claim function in solve.py; master ledger
[CITATIONS.md](CITATIONS.md).

### --r7-verify (solve.py only)

```
python3 solve.py --r7-verify  # bare "solve.py" until 2026-11-12, CX-37C-I: the file is not executable, so the bare name exits 127
```

`solve.py` companion command (not a `solve` C subcommand). Deterministic anchor gate for
**R7 — the cross-tradition corpus-control battery** (design frozen 2026-07-11 in an operator-held
record, printed as `<private design record>`). R7 asks whether ROAE's extraction
methodology manufactures ×10³-class "design" discriminators for *any* systematic ordering
of the 64 hexagrams, or correctly identifies which orderings are structured, where, and how
much. `--r7-verify` asserts the frozen anchors without running the N=10⁶ measurement:

- **FC-2 construction cross-validation** — the [Mawangdui](CITATIONS.md#shaughnessy2022) array parsed from
  `roae.py` equals the one built from `solve.c --null-historical`'s `kw[]`/`md_idx[]`
  (corrected 2026-07-05 erratum array); each of KW / [Jing Fang](CITATIONS.md#jingfang) / Mawangdui /
  Fu Xi is a permutation of 0..63.
- **Jing Fang family J1–J5** reproduces its tradition (palace-orbit representation): J1
  partition holds with t_b = [Qian,Zhen,Kan,Gen,Kun,Xun,Li,Dui]; J2∧J3 determine the
  sequence uniquely (residual 0 bits); the derived J4 complement symmetry; J5 diff-wave
  multiset {1:48, 3:15}.
- **Mawangdui family M1–M5** (trigram-octet representation): M1 constant-upper octets with
  M4 upper order [Qian,Gen,Kan,Zhen,Kun,Dui,Li,Xun]; M2 pure heads; M3 Λ-promotion lowers;
  M5 diff-wave {1:21,2:10,3:29,4:2,5:1}; and **M1∧M3∧M4 reconstruct the corrected silk-text
  array EXACTLY** (Shaughnessy 2022 Table 11.2).
- **Cross-application matrix** a-priori/theorem cells (§5): C1/C2/C3 and J1/M1/M-joint/B1
  applied to all four orderings match the frozen pass/fail table — including the honest
  off-home M1 pass on Fu Xi (excluded from the manufacture alarm only by the joint-M
  requirement, which Fu Xi fails at M2/M3/M4).
- **FC-1 positive-control expectation** reproduced at the pilot N=10⁴ (already-observed
  ledger): Jing Fang and Mawangdui each flag ≥8/11 EXTREME (both 9/11), KW extremes ==
  {a,b,f} (the C1/C2/C3 axes). A battery that fails to flag the provably-algorithmic Jing
  Fang is declared broken, published as such — no threshold tuning. The Jing Fang leg is a positive control for the attested palace order only: over all 8! = 40,320 palace orders the count is 5 to 9 of 11 at this pilot null, and 21,506 orders fall below the gate of 8 (`python3 solve.py --r7-palace-sweep`). The Mawangdui leg does not depend on it.

Prints one PASS/FAIL line per anchor; exit 0 iff all pass. Report-only (nothing promotes to
a solver constraint). Sha-neutral (solve.py-only; no `solve.c` change; off every
enum/selftest path). Attribution: the classical orderings are not project inventions and the
J/M formalizations are hedged, not claimed novel — see the solve.py `r7_verify` header and
[CITATIONS.md](CITATIONS.md).

### --r7-corpus (solve.py only)

```
python3 solve.py --r7-corpus [--r7-n N] [--r7-seed S]  # bare "solve.py" until 2026-11-12, CX-37C-I: the file is not executable, so the bare name exits 127
```

`solve.py` companion command (not a `solve` C subcommand). Runs the full R7 battery — the
operator-gated **measurement** (execution is separate from code review). For each historical
ordering it evaluates that ordering's own natural constraint family in its own
representation, then emits, as markdown to stdout:

- the **L0 uniform-null scoreboard** — the 11 F8 observables (a,b,c1,c2,d,e,f,g,h,i,j,
  normative implementation from the F8 pilot) × 4 orderings, percentile + EXTREME flags;
- the **KW pair-preserving second null** (project-standard);
- the **cross-application matrix** (families × orderings) with the off-home manufacture
  alarm — FC-3 fires on any off-home pass among {C1, J1, joint-M, B1} or any off-home
  ×10³-class enrichment;
- the **Jing Fang L1 exact** enrichment (all 8!=40,320 J1-conditioned block assignments —
  no subsampling where the space permits) and the **Mawangdui L1 sampled** ladder;
- the **MDL pricing row** (KW ≈126.6-bit residual vs Jing Fang / Mawangdui / Fu Xi 0-bit
  residuals);
- the **FC-1..FC-4 falsification-gate verdicts**, stated as outcomes of pre-committed gates.

Report-only; every cell is printed whatever it says. **Heavy** at the frozen defaults
(`--r7-n 1000000 --r7-seed 42`): hours-class on one core → run on a **small (4- or 8-core) Spot worker**,
NOT the 2-core orchestrator (heavy-ops-offboard rule). `--r7-n`/`--r7-seed` override only for
smoke tests; the canonical measurement uses the frozen defaults. Sha-neutral.

> **Note (design vs. code, surfaced during implementation):** the exact Jing Fang L1
> enumeration shows comp-sum 1024 is reached by the full block-distance-maximizing set
> (9,216/40,320 ≈ 22.9%, percentile ≈88.6), not by the 384/40,320 (~0.95%, ≥99th percentile)
> the frozen §8 FC-4 anchor states — the design conflated "reaches comp-sum 1024" with
> "satisfies J4" (J4=384 is a strict subset). The measurement stands; only the design's
> stated FC-4 percentile prediction needed a dated amendment, and it has one:
> Amendment 1 (2026-07-12) corrected the FC-4 anchor counts; `solve.py --r7-verify` names it in its header, and `--r7-corpus` prints this discrepancy inline. *(2026-11-04, CX-36N-B, Codex final review F12-001#12: this said the amendment was still needed.)*

### --compute-stats (solve.py only)

```
python3 solve.py --compute-stats SOLUTIONS_BIN OUT_DIR  # bare "solve.py" until 2026-11-12, CX-37C-I: the file is not executable, so the bare name exits 127
```

`solve.py` companion command (P2 distributional-analysis pipeline, stage 1). Streams
a `solutions.bin` and emits per-chunk parquet files of the observable statistics for
every enumerated ordering. `OUT_DIR` becomes the `CHUNKS_DIR` input to the
`--marginals` / `--bivariate` / `--joint-density` stages below. See
[DISTRIBUTIONAL_ANALYSIS.md](DISTRIBUTIONAL_ANALYSIS.md) for the full pipeline and
interpretation.

### --marginals (solve.py only)

```
python3 solve.py --marginals CHUNKS_DIR OUT_MD  # bare "solve.py" until 2026-11-12, CX-37C-I: the file is not executable, so the bare name exits 127
```

`solve.py` companion command (P2 stage 2). Computes per-dimension marginal
percentiles across the enumerated population, with King Wen's position marked, and
writes a Markdown report to `OUT_MD`. Consumes the `CHUNKS_DIR` from `--compute-stats`.

### --bivariate (solve.py only)

```
python3 solve.py --bivariate CHUNKS_DIR OUT_DIR  # bare "solve.py" until 2026-11-12, CX-37C-I: the file is not executable, so the bare name exits 127
```

`solve.py` companion command (P2 stage 2). Renders hexbin heatmaps for 5 observable
pairs with King Wen marked, into `OUT_DIR`. Consumes the `--compute-stats` chunks.

### --joint-density (solve.py only)

```
python3 solve.py --joint-density CHUNKS_DIR OUT_MD  # bare "solve.py" until 2026-11-12, CX-37C-I: the file is not executable, so the bare name exits 127
```

`solve.py` companion command (P2 stage 3). ⚠ **[CORRECTED 2026-09-22 (V3A-055#1, sibling of the SOLVE_PY_CLI.md entry) — this pipeline reproduces figures WITHDRAWN AS EVIDENCE on 2026-07-26 ([DISTRIBUTIONAL_ANALYSIS.md](DISTRIBUTIONAL_ANALYSIS.md):347-349), and neither this entry nor its `solve.py` counterpart carried that warning. The command and its dimension count are unchanged; the omission was the defect.]** KDE joint density over the 7 informative
dimensions plus a bootstrap confidence interval on King Wen's percentile; writes a
Markdown report to `OUT_MD`. A refined `--joint-density-v2` variant adds an automatic
variance filter and CV bandwidth selection (`--joint-density-bandwidth silverman|cv`,
default `cv`; sampled by default, `--joint-density-exhaustive` for exact). See
[DISTRIBUTIONAL_ANALYSIS.md](DISTRIBUTIONAL_ANALYSIS.md).

### --f1-exact-c1c2c4

```
solve --f1-exact-c1c2c4 [--layers-dir DIR] [--f1-subset U1|U2|U3|"L.I,L.I,...[@START]"]
```

**Exact** (integer, not estimated) count of |C1 ∩ C2 ∩ C4| via the S₄-orbit-quotient
layered dynamic program (#215; the quotient uses the [TR-5](../reports/TR5_SYMMETRY.md) symmetry group, which is
what makes the DP fit in memory). Published value: 7.5706×10⁴¹ (4 s.f. of the exact
42-digit integer) — the C2-layer row of [documentation/DESCRIPTION_LENGTH.md](DESCRIPTION_LENGTH.md), exactly
divisible by 24 as the TR-5 free-action theorem requires. *(2026-10-02, Q-946: the run's full-31
divisibility gate now asserts 48 | N — the order-48 lift acts freely on orientation-explicit sequences,
[TR-5](../reports/TR5_SYMMETRY.md) §4, the strength that report says the space affords — and prints
`N mod 48 = 0 (asserted; …)` beside the unchanged `N / 24 (orbit count …)` line; the same change is
made at `--f1-exact-c1c2c4c5`. The landed integer is ≡ 0 (mod 48). The gate is a consequence check,
not a restatement of the method: the quotient DP computes each partial state's stabiliser and never
assumes the free action on complete sequences.)* `--layers-dir` checkpoints per-layer state for
resume; `--f1-subset` restricts to group-closed subsets (validation gates).
Sha-neutral (argv-dispatched, never on the enumeration path). A run that prints a total ends with one stdout line that says which kind of process made it: `F1_RESUMED=0` (the process started at layer 0), `F1_RESUMED=1 from_layer=K layer_digest=OK` (it resumed from layer K of `--layers-dir`, and that layer's sha256 matched `f1_layer_sha.ledger`), or `F1_RESUMED=1 from_layer=K layer_digest=UNVERIFIED` (it resumed a layer that has no ledger line, under `SOLVE_F1_ADOPT_UNVERIFIED=1`). The line describes that one process: after more than one resume, `layer_digest=OK` covers the last resume layer only. A `SOLVE_F1_MAX_LAYER` probe, a killed run and a refused resume (exit 71) print no total and no `F1_RESUMED` line.

### --f1-exact-c1c2c4c5

```
solve --f1-exact-c1c2c4c5 [--f1-pairs N] [--layers-dir DIR | --f1-out-of-core DIR] [--resume-from-layers] [--f1-b0 a,b,c,d,e]
```

Extension of the orbit DP with the capped C5-residual dimension (#217): exact
|C1 ∩ C2 ∩ C4 ∩ C5| over group-closed pair-orbit unions. `--f1-pairs N` with
N ∈ {3,4,6,7,9,10,12,13,15,16,18,19,21,22,24,25,27,28,31} (default 31 = full
run at KW's budget). Sha-neutral. `--f1-b0 a,b,c,d,e` (Q-918, added 2026-10-02) replaces the boundary budget B0 at a **reduced** rung. Without it, B0 at a rung N < 31 is read off one deterministic first-completion witness (the `[f1c5] B0 … [deterministic-DFS witness]` stderr line); with it, B0 is the five given counts for the classes d = 1, 2, 3, 4, 6, in that order, and the same line ends `[--f1-b0 override]`. The layer headers and the manifest carry the given `b0=` exactly as they carry a derived one, so a ladder built with an override is read back unchanged, and a `--layers-dir` holding a ladder built under a different budget is refused at resume (the existing manifest check). The option exists for the Q-918 transition oracle: no DFS-derived budget has a nonzero d=6 count at any reduced rung, so the d=6 residual channel is never exercised there, and an instance with all five budgets nonzero and distinct (N = 16, `1,2,3,4,6`) is needed to see class-relabeling defects. Counts it produces are counts **for that synthetic budget** and are not published rung values. Refusals (exit 2, with the line `F1_EXACT_C1C2C4C5_ARGS=REFUSED`): `--f1-pairs 31` (the full-31 budget is King Wen's (2,8,13,7,1), derived and self-checked, and is never overridden); a value that is not exactly five comma-separated decimal integers each in [0, 31]; a sum other than N (one boundary transition per pair); a rid space ∏(b+1) > 65535 (unreachable when the sum is at most 28, kept as a clean refusal ahead of the allocator's own check); and `--f1-b0` given twice. A budget that passes can still admit no walk at all (N = 13, `1,2,3,3,4` measures 0): the run then prints `total = 0` with a stderr note instead of aborting, since zero is a property of the chosen budget, not a defect. Measured with the option (2026-10-02, 2-core box, under 1 s each): N = 9 `2,5,0,2,0` (the derived budget) gives 26,112, identical to the run without the option; N = 9 `1,2,2,2,2` gives 135,360; N = 16 `1,2,3,4,6` gives 1,747,353,600. Without the option every behaviour is unchanged. Argv-dispatched, never on the enumeration path → **Sha-neutral** (`./solve --selftest` still prints `403f7202…`).

A rung must be a union of WHOLE pair-orbits, and the orbit sizes are
{3,3,3,4,6,6,6}, so that set is exactly the realizable pair counts — the other
twelve values (1,2,5,8,11,14,17,20,23,26,29,30) are not expressible at all and
are rejected. Note nothing lies strictly between 28 and 31: the smallest orbit
is 3, so the largest proper union is 31−3 = 28. Sizes 3,4,6,7,10,12,15,21,22
were added 2026-08-09; sizes 9…28 are the historical validation unions whose
counts are published in [TR-11 §4b](../reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md).
Several distinct unions can share a size (127 unions in all); `--f1-pairs`
selects one per size, so it does not reach the alternatives.

`--f1-out-of-core DIR` (#221) runs the same DP with a different memory
strategy: NO layer's entries are ever held in RAM in full — only fixed
streaming buffers plus the two live layers' indexes (12 B/mask). Layers live
in DIR (same atomic per-layer files + manifest as `--layers-dir`; with
`SOLVE_F1_OOC_FORMAT=v1` the two modes' layer files are byte-identical — under
the v2 out-of-core default they are content-identical, byte-different; see
`--f1c5-verify-layer`); the next layer's gather streams the
previous layer's file via bucketed, coalesced sequential reads (no per-entry
random file access), and the layer being BUILT is streamed back to disk
chunk-by-chunk as it is emitted (2026-07-05 fix — the original #221 build
accumulated the whole built layer in RAM, which OOMs at full-31 where mid
layers exceed 100 GB; peak RSS is now ~2.2x `SOLVE_F1_OOC_SCRATCH_MB` plus
read windows, independent of layer size). Purpose:
(a) reproducibility of the exact count on commodity hardware (~64 GB RAM +
~4 TB disk); (b) independent-path validation — the identical integer via a
different memory strategy; (c) Spot-safety — layer files are free checkpoints.
Per-layer `[f1c5-ooc]` stderr telemetry reports bytes read/written, effective
MB/s, and current/peak RSS so the memory claim is verifiable from the log.
Buffer knobs: `SOLVE_F1_OOC_READ_MB`, `SOLVE_F1_OOC_SCRATCH_MB`,
`SOLVE_F1_OOC_GAP_KB` (see env table). `--resume-from-layers` requires resume
from DIR's last complete layer (hard error if there is nothing to resume);
without it resume is still automatic when a matching manifest exists,
mirroring `--layers-dir`. Mutually exclusive with `--layers-dir`.

Layer files use the **v2 zlib-blocked format by default** (`SOLVE_F1_OOC_FORMAT`;
per-block RFC-1950 zlib via `compress2` — **not** gzip-framed `.gz`, despite the
"gzip" shorthand in the tool/env names; see
[F1C5_LAYER_FORMAT.md](F1C5_LAYER_FORMAT.md) — compression level via
`SOLVE_F1_OOC_GZIP_LEVEL`, default 6) — smaller disk/I-O than the raw
`v1` reference, with the count format- and level-invariant. For long multi-day runs
(e.g. the full n=31 count) the DP also writes an **intra-layer checkpoint** every
`SOLVE_F1_CKPT_SEC` seconds (default 300), so `--resume-from-layers` resumes *mid-layer*
after a Spot eviction rather than restarting the current layer. (#223)

**Finalize-durability marker, and the digest the adopt path now compares
(⚠ CONTRACT CHANGE, 2026-09-10).** A layer is durable (rename + dir-fsync)
before the multi-hour catalog-sidecar pass that follows it, but the manifest —
the only thing the resume loader reads — advances only *after* that pass. An
eviction in that window used to discard a finished layer and force a complete
re-sweep (~44 h on full-31 layer 17, 2026-08-05). The `.finalized` marker
closes the window: it is written atomically right after the layer file is
durable, and a resume that finds one ADOPTS the layer instead of re-sweeping
it. It records the layer's decompressed-stream sha256 — the same digest
`--f1c5-layer-sha` prints — and so does the append-only
`<pfx>_layer_sha.ledger`.

Until 2026-09-10 the adopt path read that digest, **printed** it, and never
compared it; this document said so, deliberately, in the
`SOLVE_F1_FINALIZE_SHA` row ("adoption never depends on the digest"). That was
design-as-written, and it was wrong. What it costs was measured, not argued:
flip one byte of a finalized n=9 f layer 1 (byte 100, the low byte of
`off[2]`), resume, and the build adopts the altered layer, logs the ORIGINAL
digest for a file that no longer has it, and **exits 0 with
total = 18,768 instead of 26,112**. Nothing structural can see it — a bumped
offset is still monotone with the right endpoints, so the header check, the
byte-size check and `f1c5_v2_index_load` all pass. Neither can `--kc-g-check`
on a large fraction of instances: it merge-joins the f and g spans by key, so a
displaced entry whose key has no partner in the other ladder's span contributes
nothing and the cut identity still holds (measured: 3 of 4 sampled f-layer-5
displacements were silent, with the correct total and `KC_SCAN=OK`
downstream). Neither can `--kc-ladder-verify` when the eviction lands during
the sidecar pass — the window the marker exists for — because the resume
regenerates the sidecar from the altered bytes and the sidecar then agrees with
them.

So the adopt path now recomputes the layer's decompressed-stream digest and
**refuses to adopt** unless it equals the marker's, cross-checking the
append-only ledger as well whenever it carries a line for that layer
(`f1c5_finalized_try_adopt`, solve.c:15776). The refusal is **not** fatal
and cannot make an eviction-resume impossible: refusing to adopt puts the
driver on the `if (!adopted)` branch it has always had — a full sweep of
that one layer, i.e. exactly the pre-marker behaviour. Adoption is an
optimisation, not a durability requirement. **One case sits outside that
sentence, and sat outside it before this gate existed:** a layer whose
*compressed* blocks are structurally corrupt does not produce a refusal
token at all — `f1c5_inflate_block`'s `F1_CHECK` calls `exit(71)`. The
digest recompute streams the whole decompressed layer, so it MEETS that
corruption earlier than the build would have; it does not create it. The
same layer aborted the same way on first use before 2026-09-10, and
`f1c5_v2_index_load` — which the adopt path already ran — has always aborted
on a corrupt index the same way. What the gate changed is *when* you learn,
not *whether* the process survives. A marker that records no digest at all
(`SOLVE_F1_FINALIZE_SHA=0`) is "cannot attest" and is likewise not adopted,
because a check that passes when its subject is absent is not a check;
`SOLVE_F1_ADOPT_UNVERIFIED=1` is the loud opt-out for that one case, and it
cannot wave through a digest that is present and disagrees. Every outcome
prints a whole-line verdict token for scripted callers: `F1C5_ADOPT_DIGEST=`
`OK` | `MISMATCH` | `LEDGER-MISMATCH` | `MISSING` | `UNCOMPUTABLE` |
`UNVERIFIED` — only `OK` and the opted-in `UNVERIFIED` are followed by an
adoption; the other four (`MISMATCH`, `LEDGER-MISMATCH`, `MISSING`,
`UNCOMPUTABLE`) are refusals. Cost: one decompressed-stream read of the
adopted layer, paid only on a resume that meets a marker (never on a fresh
sequential build, where no marker for the layer being built exists yet).

### --f1-exact-c1c2

```
solve --f1-exact-c1c2 --f1-mod P [--f1-start-orbit 0..5|all] [--f1-subset "L.I,L.I,..."]
```

**Exact-mod-P** count of |C1 ∩ C2| with the **start unpinned** (E1, 2026-07-25):
complete 64-hexagram sequences built from the 32 KW pairs (C1), no Hamming-5
adjacent transition (C2), and **no C4 start pin**. This is a *distinct quantity*
from `--f1-exact-c1c2c4` above: that DP seeds only the C4-pinned start (first
pair Qian/Kun = (63, 0)) and delivers |C1 ∩ C2 ∩ C4| as a full-precision
192-bit integer; `--f1-exact-c1c2` seeds layer 1 with *every* (pair,
orientation) start and delivers the larger start-free count |C1 ∩ C2| — but as
a residue mod a chosen prime. Three runs at distinct primes below 2⁶² (62-bit primes) plus offline
CRT reconstruct the exact integer (rigorous, since |C1 ∩ C2| ≤ |C1| =
32!·2³² ≈ 1.13×10⁴⁵ < p₁p₂p₃ ≈ 9.8×10⁵⁵). ⚠ **[CORRECTED 2026-09-25 (Q-700, Codex V3A-054#5) — this read "Three runs at distinct 63-bit primes plus offline CRT".** The binary refuses a 63-bit modulus: `--f1-mod` must satisfy 2 < P < 2⁶² (`F1_CHECK(P > 2 && P < (1ULL << 62) …)` in `f1u_exact_main`). Executed 2026-09-25 on this tree: `--f1-mod 9223372036854775783` (the largest prime below 2⁶³) exits **71** at that check. The three moduli [TR-9](../reports/TR9_PRICING_THE_CONSTRAINTS.md) publishes are 2⁶² − 57, 2⁶² − 87 and 2⁶² − 117, each 62 bits long. `verify.c --ie-count` is a different instrument and does run at the three largest primes below 2⁶³.]** Purpose: remove the last sampled figure in the
C2-rarity chain (the "~4.3% of pair-constrained orderings" estimate in
[SPECIFICATION.md](SPECIFICATION.md)). *(2026-11-03, FV2-E2, from Codex's fix-verification round: D1392 (F12-002#10): `--f1-mod` must be unsigned decimal digits; a leading `-` (which `strtoull` wrapped modulo 2^64, so `-18446744073709551611` ran as P=5), an overflow, and an empty value now exit **71** with the other invalid values)*

Method: the #215 orbit-quotient layered DP with a complement-extended
48-element mask-quotient group (lifted by XOR-63, a Hamming isometry that maps
the KW pairing to itself) and mod-P `uint64` values, which shrink the peak
footprint to ~13.1 GB (fits an 8-core/15 GB box, vs ~39 GB for 192-bit
counters at this quotient).

- `--f1-mod P` — **required**. The modulus: a decimal odd prime with
  2 < P < 2⁶², primality checked at startup (deterministic Miller–Rabin). A **missing** `--f1-mod` is a usage error
  (exit 2); a *malformed, even, out-of-range or composite* P fails the startup `F1_CHECK` assertion and
  exits **71** (the `F1_CHECK` macro in `solve.c`), as does an invalid `--f1-start-orbit` value.
- `--f1-start-orbit 0..5|all` (default `all`) — restrict the layer-1 seed to
  one of the six ⟨G48, XOR-63⟩-orbits of the 64 possible first-pair exit
  hexagrams (census asserted at startup: sizes {2,12,24,8,6,12}, representatives
  {0,1,3,7,12,13}). Per-orbit totals sum to the start-unpinned count. The
  start-orbit-0 run doubles as the full-scale validation gate: it must
  reproduce 2 × the `--f1-exact-c1c2c4` exact integer, reduced mod P.
- `--f1-subset "L.I,L.I,..."` — restrict to a union of extended-group
  pair-orbits (`1.0,3.0,4.0,6.0,6.1,12.0`; validation rungs). In subset mode an
  internal plain-DP cross-check runs when n ≤ 16 and the exit code reflects its
  PASS/FAIL.

Prints per-layer `[f1u]` telemetry to stderr and final
`F1U RESULT ... residue=<r>` / `F1U DONE` lines to stdout. Exit 0 on success
(including a passing subset gate), 1 on a subset-gate mismatch, 2 on usage
errors. Test/probe-only env knob (never on enum paths):
`SOLVE_F1U_MAX_LAYER=K` stops after layer K completes (memory/timing probe;
partial result, exit 0). Sha-neutral (argv-dispatched, never on the
enumeration path).

### --f1-c3-hist

```
solve --f1-c3-hist [--f1-pairs N] [--with-c5] [--no-c2] [--layers-dir DIR | --f1-out-of-core DIR] [--resume-from-layers]
```

The **C3 "G-channel"** (BACKLOG-2a): augments the orbit-DP state with the
running C3 slot-gap sum G — `C3 = 16 + 8·G` universally over C1-valid
orderings (`c3_slot_decomposition`, machine-checked in
`lean/C3Decomposition.lean`; KW has G = 95, so `C3 ≤ 776 ⟺ G ≤ 95`,
inclusive) — and emits the **exact final-layer G-histogram**. The mode is
**uncapped** (no G-prune): the histogram answers *every* threshold at once,
and its `G ≤ 95` cumulative (`G_HIST_CUM_LE_95`) is the derived exact
**|C1 ∩ C2 ∩ C3 ∩ C4|** under the default base. Bases:

- default (no flags): **C1 ∩ C2 ∩ C4** (the C5 residual is disabled, rid ≡ 0)
  — the BACKLOG-2a production base. Gate: the histogram total must equal the
  `--f1-exact-c1c2c4` count (full-31: 7.5706…×10⁴¹).
- `--with-c5`: keeps the exact C5 boundary-budget residual (#217 semantics) —
  the rung-validation base; totals must reproduce the published rung counts
  (n=9 → 26,112; n=13 → 2,063,395,607,040; n=16 → 267,765,117,419,520 —
  verified 2026-07-22).
- `--no-c2`: drops the C2 adjacency test — the **C1 ∩ C4 null** gate base. At
  full-31 the histogram must equal 2³¹ × the exact null G-distribution:
  support exactly [12, 228], `E[G] = 128` (asserted in-binary as the integer
  identity `WSUM == 128 × TOTAL`), and
  `P(G ≤ 95) = 641983711307479 / 7919632354008375` exactly. Mutually
  exclusive with `--with-c5`.

Key packing keeps **28 B/entry**: `key32 = (gofs << 22) | (last << 16) | rid`
with `gofs = g + 496` (10 bits; running |g| ≤ 496 for every rung). The cost
of the channel is an *entry-count* multiplier only — measured uncapped
multipliers vs the rid-free base at the validation rungs: ~5–6× (n=9), ~10×
(n=13), ~17–19× (n=16), rising with the achievable G-width (a full-31 run
should expect substantially more; measure, don't extrapolate). Storage,
checkpointing, `--f1-out-of-core`, the v2 zlib-blocked layer format, and the
intra-layer checkpoint are all inherited from #217/#221/#223 unchanged, under
distinct layer magics (`F1C3LAY1`/`F1C3LAY2`/`F1C3BLD1`) and a manifest
`gmode=` line, so a G-run and an f1c5 run can never resume from each other's
directories (hard abort in both directions). All `SOLVE_F1_*` env knobs apply. *(2026-10-03, Q-418: the per-layer stats sidecars (`f1c5_layer_stats_NN.json`, default on, `SOLVE_F1_LAYER_SIDECARS=0` disables) are now written for these layers too, with a `layer_family` key naming the G-carrying key packing; `last` is decoded with the G offset stripped. Before that the sidecar reader accepted only the f1c5/g/t magics, so every `--f1-c3-hist` layer printed `WARN: [sidecar] digest failed … sidecar skipped`, exit 0, and no sidecar was written; executed at n=9, 10 of 10 layers. `--f1c5-sidecar-retrofit DIR` regenerates them for a directory built earlier.)*

Built-in gates (hard aborts): KW witness at init (static couple slot-gap sum
= 95 AND the incremental open/close accumulator over KW's walk = 95); every
gathered g inside the per-layer worst-case band (printed at startup); at
full-31, support within the proven [12, 228], per-bin **mod-48 divisibility**
(the free 48-action — the order-48 lift, since `rev` flips orientation and fixes
no sequence — preserves G, so it acts on every G-fiber and each fibre is a
disjoint union of 48-orbits; applied under **either** base, i.e. no longer
skipped under `--no-c2`. Was mod-24 and C2-on-only until 2026-08-10; both limits
were weaker than the space affords, and were lifted on measurement of 987 bins
across six runs and two bases with zero exceptions), and the G=95 bin populated. Output: one `G_HIST g=<g>
count=<exact>` line per nonzero bin plus `G_HIST_TOTAL`, `G_HIST_WSUM`
(Σ g·count) and `G_HIST_CUM_LE_95`. Sha-neutral (argv-dispatched, never on
the enumeration path; the #215/#217 kernels are untouched).

### --f1-dec-selftest

```
solve --f1-dec-selftest        # reads "l2 l1 l0" triples on stdin
```

Renders 192-bit limb triples through the real `f1_dec()` and prints
`l2 l1 l0 <decimal>` for each. It carries **no expected values of its own** — the
battery and the arithmetic live in `verify.py --f1-dec-roundtrip`, so this mode
cannot pass by containing the answer. *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `F1_DEC_SELFTEST_ARGS=REFUSED` line, before stdin is read. Before that it was accepted and silently ignored.)*

Why it exists: `f1_dec()` renders every exact count this project publishes, up to
the 40-digit `|C1∩C2∩C4∩C5|`, but its only end-to-end exercise was the n=9 rung
total **26112** — five digits, entirely inside limb 0. The multi-limb carry in
`f1_divmod_small()` had no proof at any width. Argv-dispatched and never on the
enumeration path, so the canonical `--selftest` sha is unchanged.

### --f1c5-gzip-selftest

```
solve --f1c5-gzip-selftest
```

Self-test of the `--f1-out-of-core` **v2** per-block zlib layer codec (#223
retool; the codec is RFC-1950 zlib, not gzip — the flag name is historical):
round-trips the per-block zlib compress/decompress path across compression
levels and asserts byte-identical recovery of the key/value block payload. Exit
0 on PASS, non-zero on any round-trip mismatch or allocation failure. It exercises
the block codec only — no layer header or index is written or read (2026-10-23, Codex F04-005#9; the key blocks are round-tripped since then too); sha-neutral (argv-dispatched,
never on the enumeration path). *(2026-09-26, Q-849: it takes no arguments; any argument is refused with exit 2 and a `F1C5_GZIP_SELFTEST_ARGS=REFUSED` line, before the round-trip runs. Before that it was accepted and silently ignored.)*

### --f1c5-verify-layer

```
solve --f1c5-verify-layer <v1_raw> <v2_zlib>
```

Cross-checks one `--f1-out-of-core` layer file written in the **v1** raw format
(`F1C5LAY1` magic) against the same layer written in the **v2** zlib-blocked
format (`F1C5LAY2` magic; the placeholder read `<v2_gzip>` until 2026-09-27 (Q-833) — the
codec is RFC-1950 zlib), asserting they decode to byte-identical mask/entry
content (#223). Both path arguments are required (exit 2 on usage error or read
error); exit 1 on a content mismatch, 0 on match. This is the format-invariance
check that backs the "count is format-invariant" claim for the OOC DP.
Sha-neutral. *(2026-09-27, Q-852: it takes exactly two arguments; any further argument is refused with exit 2 and a `F1C5_VERIFY_LAYER_ARGS=REFUSED` line naming the first one, before either file is opened. Before that it was accepted and silently ignored.)* *(2026-10-01, Codex R12b #14: it now also compares the header fields that say which layer of which run each file is — `n`, `k`, `start_exit`, `pl_hash` and `b0` — and refuses trailing bytes after the v1 value array or after the last v2 value block; each is a `MISMATCH:` line and exit 1. Before that two files that differed only in those fields, or carried stale bytes at the end, were reported `IDENTICAL`.)*

### --f1c5-layer-sha

```
solve --f1c5-layer-sha FILE|DIR [FILE|DIR ...]
```

Prints, for each f1c5 layer file, the sha256 of its **decompressed logical
stream** — `masks[nm] | off[nm+1] | keys[ne] | vals[ne]`, exactly the bytes the
v2 layer reader yields to the DP, inflated in order through the same per-block
codec the engine uses (CR-3b, 2026-07-16). Because the digest is defined on
decompressed bytes, it is **immune to zlib version/level byte differences** in
the compressed file: the same layer written at `SOLVE_F1_OOC_GZIP_LEVEL=1` and
`=9` (raw-byte shas differ) produces the same `--f1c5-layer-sha`. Both formats
are accepted — a **v1** raw (`F1C5LAY1`) and **v2** zlib-blocked (`F1C5LAY2`)
layer of the same build digest identically (for v1 the logical stream *is* the
file body after the 72-byte header, so `tail -c +73 file | sha256sum`
reproduces the digest independently). **Stage-G g-ladder layers** (`F1C5GLY1`/
`F1C5GLY2` magic, `g_layer_NN.bin`) and **Stage-T t-ladder layers**
(`F1C5TLY1`/`F1C5TLY2`, `t_layer_NN.bin`) share the identical binary format
and are accepted the same way (operator g-ladder directive, 2026-07-17; t
added with the t-ladder). The layer
header is not digested. This is the zlib-independent registration digest for
Stage-F, Stage-G **and Stage-T** layer ladders (V2 layer-sha registration).

Output per file: `sha256(decompressed) <hex>  <file>  (kind=f|g|t, blocks=N, bytes=M)`
where `kind` reports the ladder family from the magic, N is the number of
compressed blocks inflated (0 for v1) and M the decompressed logical byte
count. A DIR argument expands to its `f1c5_layer_NN.bin`, `g_layer_NN.bin`
**and** `t_layer_NN.bin` files in layer order; a layer file that exists but
cannot be read is an error (`ERROR: cannot open <file>`, exit 2), never skipped.
⚠ *(corrected 2026-09-25, Q-782: until then the DIR form tested each name with
`access(R_OK)` and silently SKIPPED an unreadable layer, exiting 0 on the rest,
which contradicted the exit-status sentence below; digest lines for readable
layers are unchanged.)* The digest itself is computed by the
system SHA-256 tool (`sha256sum` / `shasum -a 256` — the project's standard
external digest mechanism), streamed with bounded memory (one block in
flight). Integrity checks (block-size match, index monotonicity, exact file
size) mirror the resume loader's; truncation or corruption fails loudly. Exit
0 on success, 2 on file/tool error, 30 if no SHA-256 tool is on PATH.
Sha-neutral (argv-dispatched, never on the enumeration/count path).

### --f1c5-layer-cmp

```
solve --f1c5-layer-cmp FILE_A FILE_B
```

Byte-compares the **decompressed logical streams** of two layer files (f1c5
`F1C5LAY1/2`, Stage-G g-ladder `F1C5GLY1/2`, or Stage-T t-ladder
`F1C5TLY1/2`), streaming both in lockstep
with bounded memory (CR-3b, 2026-07-16; g acceptance 2026-07-17). Formats
and compression levels may differ (v1 vs v2, or v2 written at different zlib
levels) — equality is defined on the logical stream, so this is the
zlib-independent equality check for Stage-F/G layer comparisons. Comparing an
f layer against a g layer prints a kind-mismatch warning but proceeds. On
mismatch it reports the **first divergence offset** in the decompressed
stream, the section it falls in (`masks`/`off`/`keys`/`vals`) with the element
index, and the differing byte values; a length divergence reports which stream
ended first and at what offset. Exit 0 identical, 1 divergent, 2 error.
Sha-neutral.

### --f1c5-sidecar-retrofit

```
solve --f1c5-sidecar-retrofit DIR [DIR ...] [K]
```

Regenerates the **catalog future-proofing layer-stats sidecars**
(`<pfx>_layer_stats_NN.json`) for every retained f1c5/g/t layer in DIR, using
DIR's manifest for context, in hash-chain order (f ascending, g and t
descending layer index). Each sidecar records: log2-bucketed value histograms,
entries-per-mask and exact branching-factor distributions, per-layer u192 mass
marginals grouped by `last` and by budget vector (rid) in the
canonical-quotient frame, the top-16 heaviest/lightest states with
identities, numerical-headroom telemetry (peak u192 magnitude vs the 192-bit
overflow guard), and a **decompressed-stream sha256 hash chain** (own layer +
input layer, same digest as `--f1c5-layer-sha`) making the ladder
self-authenticating. *(2026-09-27, Q-864: the optional layer index K, a bare integer 0..31 among the DIRs, may be given once; a second one is refused with exit 2 and `F1C5_SIDECAR_RETROFIT_ARGS=REFUSED`. Before that the last one won and the first was never retrofitted.)* *(2026-09-27, Q-874: a layer file that is absent is not retained and is skipped, as before; one that exists but cannot be read is an error, `ERROR: [sidecar] cannot open` plus `F1C5_SIDECAR_RETROFIT_LAYER=UNREADABLE`, and the exit is 2; a `<pfx>_manifest.txt` that exists but cannot be read is the same error with `F1C5_SIDECAR_RETROFIT_MANIFEST=UNREADABLE`. Before that both were skipped silently with exit 0, and only the regenerated-sidecar count showed the layer case.)* *(2026-09-27, Q-875: a layer whose sidecar could not be regenerated (the digest or stats pass failed, or the sidecar could not be written) was still counted as regenerated and the run exited 0. It is now `ERROR: [sidecar] …: sidecar not regenerated cleanly` plus `F1C5_SIDECAR_RETROFIT_LAYER=FAILED`, left out of the per-ladder `N layer sidecar(s) regenerated` count, and exit 2. The same applies when a chain input layer (k−1 for f, k+1 for g and t) EXISTS but neither its sidecar nor the layer can be digested: the sidecar is still written with `input_sha256_decompressed: "unavailable"`, and the run exits 2. An ABSENT input with no sidecar (a pruned layer) is still recorded as `"unavailable"` with exit 0, as designed. The builders' automatic sidecar pass stays non-fatal.)* *(2026-09-29, Codex KCV R13, CX-241: before a layer's sidecar is regenerated, the layer header's `b0` must equal the manifest's; a mismatch is `ERROR: [sidecar] <path>: layer header b0 != manifest b0` plus `F1C5_SIDECAR_RETROFIT_LAYER=BUDGET-MISMATCH`, the layer is not counted and the exit is 2, and a header shorter than 72 bytes is `F1C5_SIDECAR_RETROFIT_LAYER=UNREADABLE`. Before that the budget came from the manifest alone, so a sidecar's branching statistics could be computed under a budget the layer was not built with.)* The header's `n`, `k`, `start_exit` and `pl_hash` must equal the manifest's too; a difference is `F1C5_SIDECAR_RETROFIT_LAYER=IDENTITY-MISMATCH`, the layer is not counted and the exit is 2. A directory whose name is an integer 0..31 must be written `./NAME`; given bare it is refused with exit 2. *(2026-10-03, Q-418: the builders' automatic pass stays non-fatal but is no longer silent: a sidecar that is enabled and was not written prints `ERROR: [sidecar] … was committed WITHOUT its stats sidecar` and `F1C5_LAYER_SIDECAR=MISSING`. Retrofit also covers the `--f1-c3-hist` layers (`F1C3LAY1`/`F1C3LAY2`) of an `f1c5_*` directory.)*

**Schema v2 (2026-07-18, future-proofing for the full-31 t-ladder)** adds:
a `channels` self-description array (channel name + unit string — the format
hook for future multi-channel co-scheduled runs); a rolling `chain_sha256`
(`sha256(chain_prev_hex || own_sha_hex)`, genesis = `sha256(own_sha_hex)`) so
any single sidecar pins its whole lineage; `full_entries` — the complete
(mask, last, rid, value) dump for layers with ≤ 4096 entries (branch roots and
genesis layers; lets the Exhaustion Atlas assemble from sidecars alone);
`orbit_size_census` (mask-count and entry-count per G-orbit size — the
quotient-frame/raw-frame expansion record); runtime provenance (`threads`,
`gzip_level`, `rss_peak_mb`, `utc_epoch`, `host_fingerprint`, and on the
out-of-core build paths `build_wall_s` per layer); for g/t layers built
out-of-core, `x_input_sha256` — the f-layer own-sha whose mask domain the
layer rode (cross-ladder provenance); and two sanitized env passthroughs,
`SOLVE_SIDECAR_CONVENTION_CERT` (e.g. the t-unit node-convention certificate
sha) and `SOLVE_SIDECAR_PROVENANCE` (free-form launcher note), recorded as
`convention_cert` / `provenance_note` when set. All scalar/provenance keys
stay in the JSON head (first 8 KB, the head-key reader contract); the large
arrays are tail-emitted. v1 keys and their formats are unchanged;
`--kc-ladder-verify` cross-checks are key-scoped and pass on both versions.
Known boundary unchanged: cd (C3) is not part of the DP state, so C3-value
distributions remain non-retrofittable re-runs by design. Builds emit these sidecars automatically at a layer
commit, except that a build which finds the layer's sidecar already on disk leaves it untouched (`[sidecar] EXISTS … left untouched`) (the Stage-F f-build, Stage-G g-build and Stage-T t-build, in-memory
and out-of-core; `SOLVE_F1_LAYER_SIDECARS=0` disables); this subcommand retrofits
ladders built before the feature or with the gate off. Emission is structurally
byte-neutral (read-only on layer bytes; writes only separate `.json` files,
atomically) and non-fatal (a failed write, file `fsync` or `rename` warns and the build continues; the directory `fsync` is best-effort and its failure is not reported).
Known boundary: extended-state questions (e.g. exact C3-value distributions)
are **not** retrofittable from these aggregates — they are re-runs by design.
Exit 0 ok, 2 error, 30 if no SHA-256 tool is on PATH. Sha-neutral. *(2026-10-01, Q-465: `threads` is the OpenMP request, `omp_get_max_threads()`; `threads_granted` beside it is the grant, measured inside a parallel region. The `[f1] run:`, `[f1u] run:`, `[kc-g]` and `[kc-t]` start lines likewise print `granted=` beside `threads=`.)*

### --check-arrangement

```
solve --check-arrangement "h0,h1,...,h63"|KW [--cert-out FILE] [--label NAME]
solve --check-arrangement-selftest
```

**First-principles constraint verdict** for an explicit 64-hexagram
arrangement (values 0–63; `KW` = the built-in King Wen sequence) — the
H3a/CAP-2 claim-verifier (TR-12 Q7). Deliberately an **independent
re-implementation** of C1–C5 inside the KC-H module (self-contained; derives
the pair-partner table and C5's distance multiset from the KW array alone;
calls nothing on the enumeration path), so it can serve as a cross-check
against `verify.py`/`solve.py` and the enum predicates rather than
restating them. Reports, in the **pinned check order C1→C2→C3→C4→C5**:
per-constraint HOLD/FAIL with first-offending detail, the exact C3
complement-distance value (ceiling 776), the boundary-distance histogram,
the first violated constraint, and BOTH space verdicts — SUPER
(C1∧C2∧C4∧C5, the compiled walk superspace) and C15 (SUPER ∧ C3≤776).
`--cert-out` writes a JSON arrangement certificate re-verifiable (and
mutation-testable) via `--verify-certificate`. `--label NAME` (Q-795) sets that certificate's `label` field to NAME; without it the field reads `KW` for the built-in sequence and `explicit` for any other, byte-identical to before. NAME must be 1–64 characters of `[A-Za-z0-9._-]` starting with a letter or digit, because it is written into the JSON verbatim; anything else, or a `--label` with no value, is refused with exit **2** before the check runs. The label is free text to `--verify-certificate` (not recomputed, not mutated). The TR-12 battery passes `--label <target>` for the pinned Q7 SAT witnesses, and row `a2_q7_ranks` names a witness by this field, falling back to the certificate filename only when the label is `explicit` or absent. The selftest battery covers
KW (IN, C3=776 exactly), a distinct IN member (orientation-flip variant),
single-constraint violations (reversed KW = C4 only), and the three
historical arrangements (Fu Xi, Jing Fang, Mawangdui — all OUT with pinned
expected profiles incl. Mawangdui's single d=5 seam and C3=2048). Exit
**0** = IN (C15), **1** = OUT, **2** = parse/usage. Sha-neutral. *(2026-09-26, Q-849: `--check-arrangement-selftest` takes no arguments; any argument is refused with exit 2 and a `CHECK_ARRANGEMENT_SELFTEST_ARGS=REFUSED` line, before the battery runs. Before that it was accepted and silently ignored.)* *(2026-09-27, Q-852: `--check-arrangement` itself reads every argument after the arrangement: `--cert-out` with no value, an unknown option or an extra positional is refused with exit 2 and a `CHECK_ARRANGEMENT_ARGS=REFUSED` line naming it. Before that the loop scanned argument pairs and skipped anything it did not know, so `--cert-out` as the last argument wrote no certificate and exited 0. A value-less `--label` keeps its own `--label must be 1..64 chars` refusal.)*

**The `roae-arrangement-certificate` object, key by key.** `--cert-out FILE`
writes it; `--verify-certificate` recomputes every field from the arrangement
alone. Beyond the identity fields (`type`, `version`, `label`, `arrangement`,
`engine_git`, `engine_source_sha`) and the five booleans `c1`…`c5`:

| key | what it asserts |
|---|---|
| `check_order` | the literal string `C1,C2,C3,C4,C5 (pinned)`. It is a constant, and that is the point: `first_violation` below is only meaningful against a fixed order, so the order is written into the artifact instead of being assumed by its reader |
| `perm_ok` | 1 iff the 64 values are a permutation of 0..63 — each in range and none repeated. 🔴 **It is checked first and it short-circuits.** When it is 0 the constraint booleans are all left at 0 and `first_violation` reads `C1`, because an arrangement that is not a permutation is "not even C1-checkable". Do not read `c2: 0` beside `perm_ok: 0` as a measured C2 verdict |
| `c3_value` | the C3 statistic itself: the sum over all 64 hexagrams of the distance between a hexagram's position and its complement's, `SUM_v abs(pos(v) − pos(v XOR 63))`. The boolean `c3` is exactly `c3_value <= 776`, so the certificate publishes the margin, not just the verdict — King Wen sits at 776, the ceiling |
| `c2_d5_count` | how many of the 63 adjacent boundaries have Hamming distance exactly 5. C2 is "no 5-line transition", so `c2` is `c2_d5_count == 0` and this key says how far from satisfied a failing arrangement is |
| `dist_hist` | the full boundary-distance histogram, seven counts for d = 0..6 over the 63 adjacent pairs. C5 is `dist_hist` equalling King Wen's multiset, which is `[0,2,20,13,19,0,9]` — re-derived from the built-in King Wen array on every run and hard-checked against that literal, so a drift in the derivation aborts rather than silently regrading |
| `first_violation` | the name of the first constraint that failed under the pinned order, or `NONE` when all five hold. One string, not a set: it is the *earliest* failure, and a certificate reporting `C2` says nothing about C3, C4 or C5, all of which were still evaluated and appear as their own booleans |
| `verdict_super` | `IN` or `OUT` for the walk **superspace**, C1 & C2 & C4 & C5 — deliberately without C3. This is the space the enumeration walks, so an arrangement can be `verdict_super: IN` and still be outside the constrained set |
| `verdict_c15` | `IN` or `OUT` for C15 = all five, i.e. `verdict_super` and `c3` together. This is the one the exit code follows: 0 for `IN`, 1 for `OUT` |
| `space_labels` | the literal `SUPER=C1&C2&C4&C5 (walk superspace); C15=C1-C5 (C3<=776)`. It exists so that the two verdicts above cannot be quoted without their definitions travelling with them |

### --verify-certificate

```
solve --verify-certificate CERT.json [--kc-mutate]
                                     [--kc-fdir F] [--kc-gdir G]
                                     [--kc-ooc] [--kc-cache-mb MB]
```

**H6 one-command certificate re-verifier.** Reads a JSON certificate emitted
by the H-tier tools and **re-derives every claim** from the referenced
dirs/files, fail-closed per check. Supported types: `roae-h3b-rank-certificate`
(from `--kc-o3-cert`: rank3/m/orient_idx/class_first recomputed via the O3
ranker, unrank roundtrip, neighbor bracket re-unranked + re-ranked +
strict-order-checked via the independent comparator, N/pl_hash/n
cross-checked), `roae-h1-oracle-certificate` (from `--kc-oracle`: every input
file re-streamed, stream shas + all tallies + verdict compared), and
`roae-arrangement-certificate` (from `--check-arrangement`: full recompute;
since 2026-11-01, FV2-E1, also `check_order` and `space_labels` must equal the pinned
literals, the arrangement must be exactly 64 unsigned values, `dist_hist` exactly seven, and
every integer field a run of decimal digits — a 65th value, a minus sign, `776x` or garbage
in those two strings used to verify). The certificate file must be one balanced JSON object
of at most 1 MiB with nothing but whitespace after it; a truncated, oversized or trailed file
is an error (exit 2) whatever its type.
`--kc-fdir`/`--kc-gdir` override the ladder paths recorded in the
certificate (e.g. after a dir move). `--kc-mutate` runs the **non-vacuity
mutation battery** ("test the test"): after the baseline verification
passes, a fixed list of single-field mutations of the recomputed fields (shas, tallies, ranks, verdicts, totals; never free-text labels or notes) is applied in memory, one at a time, and the verifier must
CATCH each mutation; any uncaught mutation fails the run. ⚠ **[CORRECTED 2026-09-25 (Q-700, Codex V3A-054#6) — this read "every certificate field is mutated".** The battery is one hand-written list per certificate type, and the source comment scopes it to the recomputed fields. An arrangement certificate gets 13 mutations. Its 64-slot arrangement is touched by one swap and its seven-bin distance histogram by one bin. Its `label`, `check_order`, `space_labels`, `checker` and `engine_*` strings are never mutated. An h1-oracle certificate's list has 7 entries, and the file-level ones touch only the first input file's record. An h3b rank certificate's list has 11, and an entry that does not apply at the certified rank prints `SKIPPED`. The arrangement count was executed 2026-09-25 on this tree (`--check-arrangement KW --cert-out`, then `--verify-certificate … --kc-mutate`: 13 `CAUGHT` lines, exit 0). The other two counts are the lists' lengths in `solve.c`.]** Outputs are
certificates, not proofs. Exit **0** verified (and, with `--kc-mutate`, all
mutations caught) / **1** any mismatch or uncaught mutation / **2**
usage/parse/open errors. Sha-neutral. The `--kc-*` H-tier family
(`--kc-oracle`, `--kc-ladder-verify`, `--kc-o3-cert`, `--kc-scan`,
`--kc-scan-merge`, `--kc-ar2`, `--kc-enum-desc`, `--kc-profile`,
`--kc-extremal`, `--kc-dead-census`, `--kc-witness-walks` + their selftests,
including `--kc-enum-desc-selftest`, `--kc-profile-selftest`, `--kc-walks-selftest`,
`--kc-layers-selftest`, `--kc-extremal-selftest`, `--kc-dead-census-selftest`
and `--kc-witness-walks-selftest`, and the modifiers `--kc-tsv` / `--kc-alts` /
`--kc-layers` / `--kc-witness` / `--kc-json` / `--kc-gdir` / `--kc-out` /
`--kc-local-max`) is documented in-source in the KC/KC-H/KC-P/KC-X/KC-D/KC-W
module headers in `solve.c`, per the `--kc-*` convention. *(2026-09-27, Q-852: an unknown option, or `--kc-fdir`/`--kc-gdir`/`--kc-cache-mb` with no value, is refused with exit 2 and a `VERIFY_CERTIFICATE_ARGS=REFUSED` line naming it, before the certificate is read. Before that it was skipped.)*

#### Verdict tokens of the H-tier verifiers

Each of these is a whole line, to be consumed with `grep -qx` and never by matching a substring
or the `VERDICT:` prose line beside it. Every one of them distinguishes **"checked and agreed"**
from **"checked nothing"**, which is the distinction a two-valued PASS/FAIL token cannot carry.

| token | emitted by | values |
|---|---|---|
| `CERT_DIGEST` | `--verify-certificate` | `MATCHED` every recorded file digest in the certificate is well-formed and equals the digest re-derived from the file now. `MISMATCH` all digests are well-formed and at least one differs. `UNAVAILABLE` at least one side of at least one comparison is **not a well-formed sha** — a sentinel such as `unknown`, or an absent field — so that comparison proved nothing. `UNAVAILABLE` takes precedence over `MISMATCH`, and it is what stops `--kc-mutate` from reporting "all mutations caught" over a sentinel-vs-sentinel comparison: a mutation battery can prove the comparison is *wired*, never that the compared value was *meaningful* |
| `KC_LADDER_IDENTITIES` | `--kc-ladder-verify` | an integer: how many f\*g cut identities were **evaluated**. In practice `0` or `n+1` — it is set to `n+1` when a `GDIR` was supplied and `kc_g_check` actually ran, and left at `0` when no `GDIR` was given or the g ladder could not be opened. It is a census of what ran, not a tally of individual comparisons |
| `KC_LADDER_RESULT` | `--kc-ladder-verify` | `FAIL` at least one failure. `STRUCTURE-ONLY` zero failures but `KC_LADDER_IDENTITIES=0`: per-layer decompressed-stream shas, layer masses, the layer-stats sidecars, the boundary identities (f layer-`n` orbit mass == total; `g(0)` == total) and the hash chain were all checked, and **the f\*g cut identity — the V3 gate — was not run at all**. `PASS` zero failures **and** at least one identity evaluated. Read `STRUCTURE-ONLY` as "supply a `GDIR`", not as a pass |
| `KC_AR2_CHECKS` | `--kc-ar2` | an integer: how many battery checks executed. The witness leg needs a walk — given as argv, or the built-in King Wen walk when `n == 31` — and the exhaustive leg runs only when the space is small enough (`total <= 2^22`), so with neither available this is legitimately `0` |
| `KC_AR2_RESULT` | `--kc-ar2` | `FAIL` at least one check failed. `VACUOUS` zero failures out of **zero checks executed** — no witness walk and a space too large for the exhaustive leg, so nothing was verified. `PASS` zero failures and at least one check executed |

`STRUCTURE-ONLY` and `VACUOUS` exist for the same reason and were added by the same review class:
a gate that measured nothing must never be readable as agreement. Do not map either onto `PASS`
in a consuming script.

**Keys of the two H-tier certificate objects that a reader most often has to
interpret.** Both also carry the ladder identity (`n`, `N_total`, `pl_hash`,
`fdir`, `engine_git`, `engine_source_sha`); the H3b rank certificate also carries `gdir`. The H1 oracle certificate has no `gdir` key, because H1 reads only the forward ladder. *(2026-11-04, CX-36N-B, Codex final review F12-002#16: this listed `gdir` for both.)*

`roae-h1-oracle-certificate` (from `--kc-oracle`):

| key | what it means |
|---|---|
| `n_files` | how many `BIN` inputs were streamed. Each contributes its own `file_<i>_*` block — path, stream sha256, header count, records, members, and the six defect tallies (`invalid`, `f0`, `malformed`, `dupclass`, `orderviol`, `c3_over`, plus `repr_mismatch` under `--kc-oracle-repr`). A verdict over zero files is not a pass, and this is the key that says so. Beside it, `c3max` is the `--kc-c3-max T` bound the run applied, and `-1` when none was given; at `-1` no `c3_over` tally is taken and C3 plays no part in the verdict |
| `membership_semantics` | the literal definition the `members` tallies were computed against: *member ⟺ forward-valid AND every prefix state has f ≥ 1 (H1)*. Both halves matter — forward validity alone admits a prefix the ladder shows is dead — and writing it into the artifact is what lets a `members` count be compared across engine versions rather than assumed to mean the same thing |

`roae-h3b-rank-certificate` (from `--kc-o3-cert`). The four `neighbor_*` keys
are the **bracket**: they publish the immediate predecessor and successor of
the ranked walk under the O3 order, so a verifier can confirm the rank is
positioned correctly rather than merely self-consistent.

| key | what it means, and what re-verification checks |
|---|---|
| `neighbor_prev_rank` | the decimal `rank3 − 1`, or the string `NONE` at rank 0. `--verify-certificate` checks three separate things about it: that it really is `rank3 − 1` as decimal arithmetic; that unranking it reproduces `neighbor_prev_walk`; and that re-ranking **that** walk returns the same number — an unrank/rank round trip, not a restatement |
| `neighbor_prev_walk` | the walk at that rank, in the standard `entry,exit,…` form, or `NONE`. Re-verification additionally requires the independent comparator to place it **strictly before** the certified walk, so a bracket that unranks consistently but orders wrongly still fails |
| `neighbor_next_rank` | the same for `rank3 + 1`, or `NONE` when the certified walk is the last one (`rank3 + 1 == N_total`) |
| `neighbor_next_walk` | the same, and required to compare strictly **after** the certified walk |
| `class_rank_note` | a standing caveat, not a measurement: the certified `rank3` is a **walk** rank. The class rank — the number of distinct *records* preceding — is **not computed**; what the certificate gives instead is the class block `[class_first_rank3, class_first_rank3 + m)`. Quoting `rank3` as a record rank is the error this key exists to prevent |
| `c15_note` | the second standing caveat, and it is about **cost, not computability**: an exact **C15** rank/count was **priced and permanently declined** ([TR-12](../reports/TR12_QUERY_PROGRAM.md) §9), not ruled out. Every rank in this certificate is over the C1&C2&C4&C5 superspace, and any C15 figure elsewhere in the corpus is a labelled estimate. ⚠ **[CORRECTED 2026-09-19 — this read "a **C15** rank is not exactly computable (the C3 obstruction, TR-11 §10(ii))". That states a purchasing decision as a limit in principle, and it cites §10(ii) for a framing that section itself withdrew: [TR-11](../reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md) §10(ii) **v1.5 (2026-07-21)** replaced "open structural obstruction … no feasible exact design in hand" with "the remaining barrier is footprint **cost**, not structure", on the machine-checked identity C3 = 16 + 8·G ([`lean/C3Decomposition.lean`](../lean/C3Decomposition.lean), `c3_slot_decomposition`), which lets a DP carry C3 as a bounded scalar; the bounded-state instrument that does so is built and documented above as `--f1-c3-hist --with-c5`. The 2026-09-05 pass that corrected this same claim at this file's §`--kc-profile` site and in [VERIFY.md](VERIFY.md) did not reach this row. **No dollar figure replaces the withdrawn claim, deliberately:** TR-11 **v1.10 (2026-07-22)** withdrew its own §10(ii) cost band, and TR-12 §9 redacts rather than restates the figures, per [CAMPAIGN_METHODOLOGY.md](CAMPAIGN_METHODOLOGY.md) §7 rule 9. Nothing an instrument reaches changed: the f/g/t ladders still carry no C3 channel, and the C15 population count remains the TR-4 estimate.]** |

### --kc-enum-desc

```
solve --kc-enum-desc DIR [--kc-c3-max T] [--kc-limit M]
                         [--kc-ooc] [--kc-cache-mb MB]
solve --kc-enum-desc-selftest
```

Descending in-order enumeration over the compiled f ladder in `DIR` (TR-12
§8 item 6, query Q2). It is the **same** enumerator as `--kc-enum` with every
choice loop reversed — one implementation, one direction flag — so it has the
identical argv surface, needs only the f ladder (no g ladder), and honours
`--kc-c3-max` / `--kc-limit` / `--kc-ooc` / `--kc-cache-mb` identically. *(2026-11-03, FV2-E2, from Codex's fix-verification round: D1391 (F12-002#16): every failure, the shared argument errors such as a bad `--kc-c3-max` included, now ends with `KC_ENUM_DESC=FAIL`)*

Element *r* of the descending stream is element *N−1−r* of the ascending one.
Consequently `--kc-limit 1` emits the **last** walk in the order, and
`--kc-enum-desc DIR --kc-c3-max T --kc-limit 1` emits `LAST^C15` — the
counterpart of the `FIRST^C15` that `--kc-enum … --kc-limit 1` already gives.
The C3 in-path prune is direction-independent (`partial_cd` is a monotone
lower bound on the prefix), so the admissible set is identical either way.

**Order label — this matters and must not be dropped when quoting a result.**
The order is **REL** (reverse-exit lexicographic: walks ordered by
`(exit_n, exit_{n-1}, …, exit_1)`), the compiler's native descent order. It is
**not** O3, the citable order. Every emitted `#provenance` line says
`order=REL-DESCENDING`. O3-order endpoints come from
`--kc-o3-unrank FDIR GDIR 0|N-1`, which needs both ladders. Publishing a REL
endpoint as "the last solution" without the order label conflates two
different orders.

Output is the usual one-walk-per-line `entry,exit,entry,exit,…` stream,
followed by a `#provenance` line (engine, git, source sha, `n`, order label,
`object=WALK`, and the `space=` label — `C1C2C4C5-SUPERSPACE`, or
`C1C2C4C5+walk-cd<=T` when `--kc-c3-max` was passed) and the verdict token
`KC_ENUM_DESC=OK` (`KC_ENUM_DESC=FAIL` on an open/parse failure). Exit **0**
ok / **2** usage or ladder-open error. *(2026-10-01, Q-320 item 6: the `#provenance` line also carries `limit=M` and `c3max=T`, the `--kc-limit` and `--kc-c3-max` values the run used, or `limit=none` and `c3max=none` when either was not given. Before this it stamped only `space=`, so an output cut to a prefix by `--kc-limit` and the numeric T behind `walk-cd<=T` were not recorded. The n=9 golden `scripts/tr12_expected/n9/a1_q2d.txt` carries this line and was re-stamped.)*

`--kc-enum-desc-selftest` is the reduced-n gate: it builds an n=9 ladder in a
scratch directory and cross-checks the descending stream against the
independent forward brute enumerator and an independent reverse-exit-lex
comparator — count, exact element-wise reversal of the ascending stream,
strict REL-monotonicity, the `--kc-limit 1` extremes at both ends, the
C3-filtered mirror, and an end-to-end leg that re-invokes the real binary so
the argv wiring itself is gated. It prints one `PASS`/`FAIL` line per gate and
ends with `KC_ENUM_DESC_SELFTEST=PASS` or `=FAIL`; exit **0** / **1**. It runs
in well under a second, is argv-dispatched only, and is **never** reached from
`--selftest` (whose output is sha-pinned).

### --kc-profile

```
solve --kc-profile FDIR GDIR "e,x,..."|KW|--kc-walks WALKS.tsv [--kc-tsv OUT.tsv] [--kc-alts]
                                          [--kc-ooc] [--kc-cache-mb MB]
solve --kc-profile-selftest
solve --kc-walks-selftest
```

The TR-12 §1 **Q3** rarity/surprise profile of an **arbitrary** walk — the data
behind **EW-1** (the surprise-localization ledger) and figure **V4**
(`viz_kc_shells.md`). One row per prefix step *k*: the pair placed, `f` and `g`
at the node reached, the completions still remaining, and the surprise measure
Q3 defines. `FDIR` is an f (forward) retained-layers dir, `GDIR` the matching g
(suffix-DP) ladder; **both are required** — `f` comes from the first, everything
else from the second. The walk argument is `"e,x,e,x,…"` (2·n values) or the
literal `KW` (full-31 ladders only). *(2026-10-01, Q-326 item 6: the two ladders must share n, start exit, pair-table hash and budget, the binding `--kc-g-check` and `--kc-o3-rank` already apply; a mismatch stops the run with `[kc-g] f/g ladder context mismatch` and exit 71. Until then only n and the total were compared. `--kc-extremal --kc-gdir` applies the same check.)*

Q3's definitions, in the terms the columns use: with `s_i` the walk's prefix
state after *i* placements, `g(s_i)` is the exact number of completions
remaining, `f(s_i)` the number of prefixes reaching that state, and
`p_i = g(s_i) / Σ_{c admissible at s_{i−1}} g(s_{i−1}∘c) = g(s_i)/g(s_{i−1})`
(the denominator equals `g(s_{i−1})` by the DP recurrence). The self-check
`Π p_i = 1/N` follows by telescoping from `g(s_0)=N` and `g(s_n)=1`.

**Columns** (tab-separated; a label line, then a real header row, then *n* data
rows):

| column | meaning |
|---|---|
| `step` | 1-based prefix step *k* |
| `pair` | global pair label of the pair placed |
| `entry`, `exit` | the two hexagrams placed, in order |
| `orient` | 1 if the exit is the pair's `pa` element, else 0 |
| `dclass` | boundary distance class of the transition, in {1,2,3,4,6} |
| `alts` | number of admissible successors at `s_{k−1}` with ≥1 completion |
| `f` | `f(s_k)` — prefixes reaching that state (quotient count) |
| `g` | `g(s_k)` — completions remaining (V4's "neighborhood shell") |
| `g_parent` | `g(s_{k−1})` |
| `p_num`, `p_den` | `p_k` as an **exact** rational: `g(s_k) / g(s_{k−1})` |
| `bits` | `−log₂ p_k`, EW-1's surprise bar — **display-only double** |
| `g_alt_min`, `g_alt_max` | V4's optional band: min/max `g` over the step's alternatives |
| `choice_rank` | 1-based rank of the chosen alternative's `g` among the alternatives, **descending g** (1 = the walk took the fattest branch) |

**Tie rule for `choice_rank`, pinned because EW-1 quotes this column:** ties in
`g` are broken by `(global pair label, orient)` **ascending**.

`--kc-alts` additionally emits one `#alt` row per admissible successor per step
— Q3's "g of each alternative" in full. It is off by default because at n=31
step 1 alone has up to 62 alternatives. `--kc-tsv OUT.tsv` writes the label
line + header + data rows to a file through the **same writer** used for
stdout, so the file is the stdout table (label line, header, n rows) verbatim, then the two one-column trailers `KC_PROFILE_PRODUCT=…` and `KC_PROFILE=OK` (n + 4 lines; the stdout `#profile-summary` and `#provenance` lines are not in it). *(2026-11-14, Codex final review F12-024#16: this said the file is the stdout block verbatim; the trailers date from RCQ02 F3, 2026-09-09)* `scripts/tr12_repro.sh` row `a2_q3_profile` writes it as `<artifact-root>/q3_profile_exact.tsv`, and the atlas consumer accepts it as `--atlas-q3-trace`.
⚠ *(corrected 2026-09-25, Q-684: this read that the file is the artifact TR-12 files as `q3_profile_kw.tsv`. That table is the consumer's output, with different columns.)*

**Batch mode — `--kc-walks WALKS.tsv` (Q-785, 2026-09-25).** Atlas query 1b
profiles the 1,000 Q8 gallery walks and row 8 King Wen's flip neighbours; as
separate calls, every one of them pays a ladder open (the whole f+g index,
gigabytes at full-31) and the per-process footprint caps how many can run at
once. `--kc-walks WALKS.tsv` **in place of the walk argument** opens the pair
**once** and profiles every walk of the file in input order. One walk per line,
`NAME<TAB>SPEC` or `SPEC` alone (the name then defaults to `line<L>`); `SPEC`
is `KW` or exactly 2·n comma-separated one- or two-digit integers; blank lines
and `#` lines are skipped. For walk *i* the batch emits a label line
`#walk<TAB>index=i<TAB>name=NAME<TAB>line=L<TAB>walk=SPEC` followed by
**exactly the stdout block a single `--kc-profile FDIR GDIR SPEC [--kc-alts]`
call emits** for that walk (or the bare `KC_PROFILE=FAIL` of a non-member),
then, after the last walk, `#batch-summary<TAB>walks=N<TAB>ok=K<TAB>fail=N−K`
and `KC_PROFILE_WALKS=OK|FAIL`. So (bash) `grep -v -e $'^#walk\t'
-e $'^#batch-summary\t' -e '^KC_PROFILE_WALKS='` of the batch stdout is the
N single stdouts concatenated, **byte for byte**, and `--kc-tsv OUT.tsv` is the
N single `--kc-tsv` files concatenated, each block preceded by its `#walk`
line, through the same writer (the `#walk` line has five columns, so the
16-column table grammar skips it exactly as it skips every trailer). **The two
failure modes are told apart by exit code.** A *malformed* line — a third
column, an empty field, a non-digit, the wrong count of integers, a value over
63, a name of 64+ bytes, a line of 4096+ bytes — rejects the whole file
**before anything is emitted**: exit **2**, the defective line named on stderr,
and a `--kc-tsv` target removed, so nothing half-written is left behind. A
well-formed *non-member* is reported **by name and file line** on stderr, its
block is the single call's `KC_PROFILE=FAIL`, the batch continues, and the run
exits **1** and removes its `--kc-tsv`, exactly as a single failed call does. A
positional walk beside `--kc-walks`, `--kc-walks` twice, and `--kc-c3-max` are
refused (exit **2**). Nothing carries over between walks: each is re-resolved
from its own line and the profile is zeroed before every walk.
`--kc-walks-selftest` is the batch mode's n=9 gate: 224 walks — the six
`--kc-profile-selftest` witnesses, all 54 of their single-slot orientation
flips (the Q8-style flip neighbours, members *and* non-members), a duplicate,
and seeded walks from the brute list — run once through the batch and once each
as single calls, and the two outputs must be **byte-identical** after the three
batch line kinds are dropped (W1 with `--kc-alts` and non-members present; W2
stdout and `--kc-tsv` on the member subset; the gate prints the byte counts it
compared), plus the non-member naming (W3), the malformed-line refusal on four
defect shapes (W4) and the argument refusals (W5). It emits
`KC_WALKS_SELFTEST=PASS|FAIL`, runs in about a second, is argv-dispatched only
and is **never** reached from `--selftest`.

**Order / object / space labels.** There is no ranking here: rows follow the
walk's own path, labelled `order=NATIVE-WALK-PATH`, `object=WALK`,
`space=C1C2C4C5-SUPERSPACE`. `p_k` is a conditional probability under the
**uniform measure on SUPER**, and `g` counts SUPER completions.

**`--kc-c3-max` is refused, not ignored** (exit **2**). A C3-conditioned
profile is not computable **from these ladders**, which carry no C3 channel;
Q3's C15 companion is a *sampled* rejection correction and rides
`--kc-sample`. ⚠ **[CORRECTED 2026-09-05 — this read "is not computable (the
C3 counting obstruction)". That states an instrument limit as a limit in
principle, and it cites a framing this project has withdrawn:
[TR-11](../reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md) §10(ii) v1.5
(2026-07-21) replaced "open structural obstruction … no feasible exact design
in hand" with "the remaining barrier is footprint cost, not structure", on the
machine-checked identity C3 = 16 + 8·G
([`lean/C3Decomposition.lean`](../lean/C3Decomposition.lean),
`c3_slot_decomposition`), which lets a DP carry C3 as a bounded scalar. What
is true of this mode is narrower and its effect is unchanged: the g-ladder it
reads carries no C3 channel, so it refuses the flag rather than answering
approximately. The bounded-state instrument that does carry C3 is a different
one — `--f1-c3-hist --with-c5`, documented above — and a full-31 run of it was
priced and declined on cost, never ruled out as impossible.]**

**Exactness.** `p_k` ships as the exact rational `p_num/p_den`; nothing is
verified through the floating-point `bits` column. The product self-check is
not floating point either — `KC_PROFILE_PRODUCT=EXACT` attests the conjunction
`g(s_0) == N` **and** `g(s_n) == 1` **and** `Σ over alternatives of g ==
g_parent at every step`, which telescopes to `Π p_i = 1/N` exactly. Reader-side
arithmetic over `p_num`/`p_den` is a separate obligation (TR-12 §R step 7): the
columns are emitted so the reader can multiply the rationals out independently
rather than take the engine's word for it.

Output ends with `#profile-summary` (the two endpoint checks, the flow-identity
count, `sum_bits` vs `log₂N`), a `#provenance` line, then
`KC_PROFILE_PRODUCT=EXACT|MISMATCH` and `KC_PROFILE=OK|FAIL`. Exit **0** ok /
**1** invalid walk or a failed exactness check (no rows are emitted for an
invalid walk) / **2** usage, ladder-open, or a rejected `--kc-c3-max`.

**Relationship to `--kc-o3-rank --kc-trace`.** The O3 ranker's trace covers the
`p_i` / `bits` columns and the product self-check, but it discards the
alternatives' individual `g` values, has no `choice_rank`, emits `#`-prefixed
diagnostic rows rather than the TSV deliverable, and only runs as a side effect
of a full O3 rank. `--kc-profile` recomputes the profile **independently** from
f/g point lookups alone — no frontier, no `kc_o3_mass`. Its gate then requires
**row-for-row agreement** between the two, so the two implementations
cross-check each other inside one binary.

`--kc-profile-selftest` is the reduced-n gate: it builds n=9 f and g ladders in
a scratch directory and cross-checks six fixed witness walks (REL rank 0,
`N−1`, `⌊N/2⌋`, plus three seeded ranks) against the exhaustive brute
enumeration of all 26,112 walks — P1 the flow identity and every alternative's
`g` against brute prefix-completion counts, P2 the `g` column, P3
`orbit(cm)·f` against a brute count of all distinct oriented prefixes landing
on that stored state, P4 `alts`, P5 the band and `choice_rank`, P6 row-for-row
agreement with `--kc-o3-rank --kc-trace`, P7 the product token, P8 rejection of
a non-member walk, P9 an argv leg that calls `kc_profile_main` directly (not the dispatcher)
including `--kc-tsv`, and P10 the `--kc-c3-max` refusal. It prints one
`PASS`/`FAIL` line per gate and ends with `KC_PROFILE_SELFTEST=PASS` or
`=FAIL`; exit **0** / **1**. It runs in well under a second, is
argv-dispatched only, and is **never** reached from `--selftest` (whose output
is sha-pinned).

### --kc-layers / --kc-scan-merge

```
solve --kc-scan FDIR GDIR OUT.chunk.json --kc-layers A B
                [--kc-tdir TDIR] [--kc-raw] [--kc-ooc] [--kc-cache-mb MB]
solve --kc-scan-merge FDIR GDIR OUT.json CHUNK.json [CHUNK.json ...]
                [--kc-tdir TDIR] [--kc-raw] [--kc-ooc] [--kc-cache-mb MB]
solve --kc-layers-selftest
```

🔴 **`--kc-tdir` is bracketed above because it is syntactically optional — it is not scientifically
optional.** It supplies the only value-level check on `fmass[k]` for `k < n`, and on a merged table
those masses are carried from one chunk each and never recomputed. Without it the cross-chunk
identity `t(root) == sum_k fmass[k]` is skipped, `gate_fails` stays 0, and the atlas reports
`"fails": 0` with every other gate `true`. The atlas discloses the skip as
`gates.t_root_eq_f_layer_sum: "not-run (requires --kc-tdir)"` (2026-08-25); see the mandatory merge
recipe in `VERIFY.md`. *(2026-10-01, Q-533 and Q-320 item 3: `--kc-scan`, whole-run and `--kc-layers` chunk mode, now removes a pre-existing regular-file OUT before it opens any ladder, the rule `--kc-scan-merge` has followed since 2026-09-04, so a failed run no longer leaves the previous run's atlas or chunk standing under OUT; a measurement run still never touches OUT. A ladder that fails to open now prints `KC_SCAN=FAIL` (`KC_SCAN_CHUNK=FAIL` in chunk or measurement mode), as `--kc-layers` given without its two values does; both used to exit 2 with no verdict token. Q-326 item 6: `--kc-scan` and `--kc-scan-merge` now refuse an f/g pair whose n, start exit, pair-table hash or budget differ, with exit 2, a stderr line naming each field and `KC_SCAN=FAIL` / `KC_SCAN_MERGE=FAIL`. They used to bind only n and the total, which two ladders over different pair tables can share.)*

**The atlas `gates` object — what it advertises, and what it does not.** `kc_h_scan_tail` runs
**nineteen** distinct gate families; the JSON advertises **fourteen** of them.
The fourteen, in emission order (the last seven share one table row), with the invariant each asserts:

| key | invariant asserted |
|---|---|
| `per_layer_flow_eq_N` | `flow[k] == N` at every layer `k` in `[0, n)` |
| `raw_marginal_sums_eq_N` | `sum over pairs of rawmarg[k][pair] == N` at every layer (`"not-emitted"` only in an atlas written before `--kc-raw` became mandatory above n=13; see `marginals_raw` under the `frames` object) |
| `class_row_sums_eq_N` | **(2026-09-08)** `sum over the five distance classes of cls[k][d] == N` at every layer — the class row closes |
| `quotient_marginal_sums_eq_N` | **(2026-09-08)** `sum over quotient-frame slots of qmarg[k][q] == N` at every layer — the quotient row closes |
| `class_column_sums_eq_b0_N` | **(2026-09-08)** `sum over layers of cls[k][d] == b0[d] * N` for each distance class `d` — the class COLUMN closes |
| `branch_masses_sum_eq_N` | the branch atlas' per-branch masses sum to `N` |
| `t_root_eq_f_layer_sum` | `t(root) == sum_k fmass[k]` — the cross-chunk identity; `"not-run (requires --kc-tdir)"` when there is no t ladder |
| `entries_eq_header_ne`, `count_identities`, `outdeg_identities`, `hist_bounds_and_sums`, `digit_row_sums_eq_N`, `extrema_relookup`, `kernel_marginals_eq_cls_raw` | the logging tables' chunk-local gates (2026-09-11; see "The logging tables" under `--kc-layers`), re-run in the tail; `kernel_marginals_eq_cls_raw` is `"not-emitted"` in an atlas that has no raw frame, which `--kc-scan` and `--kc-scan-merge` no longer write |
| `tail_checks` (a sibling object, not a `gates` key) | `vertical_raw_eq_N`, `digit_cross_table_eq_cls_prefix`, `kernel_cross_layer_eq`, `kernel_rev_column_eq`, `kernel_g_invariance`: `"PASS"` / `"FAIL"` / `"n/a"` / `"not-run"`, and `fails`. Report-only unless `SOLVE_KC_SCAN_TAIL_STRICT=1` (the F3 rule) |

Each of the three new keys is gated against `fkc->total`, **not** against `flow[k]`, so it stays
meaningful when `flow` is itself the tampered value. Until 2026-09-08 the two row invariants were
checked only at n=9 inside `--kc-scan-selftest` and **nowhere in the path that attests full-31**;
the column invariant did not exist.

🔴 **Fourteen is not completeness, and the object must not be read as a census.** Five further gate
families run in the tail and reach the JSON only through `fails`:
`t-recursion prefix total != f-ladder layer masses`, `branch <i> leaves != g mass`,
`branch <i> t == 0 (t-ladder domain defect)`, `1 + sum of branch t != t(root)`, and
`t-ladder != small-n direct recursion`. Three of those five — the first, the second and the last —
are guarded by the direct t recursion, which the tail attempts only when `N <= 2^27`, so **at n=31
they do not run at all**; the other two run whenever `--kc-tdir` is given. Any failure among the
nineteen increments `gate_fails`, and `gate_fails` is what `fails` reports. The object is therefore
**coarse but never false-positive**: by the emitter's standing convention every advertised field
except `t_root_eq_f_layer_sum` collapses to the string `"see fails"` the moment *any* gate failed, including one it does not name; `t_root_eq_f_layer_sum` reports its own check (`true` while that identity holds, whatever else failed), and the two raw-frame keys read `"not-emitted"` without the raw frame. *(2026-11-14, Codex final review F12-024#21: this said every field collapses)*
Read `fails` first; the fourteen keys say which invariants were *asserted*, not how many exist.

🔴 **There is deliberately NO vertical `quotient_marginal` gate, and adding one would be
mathematically wrong.** The symmetric-looking counterpart `sum over layers of qmarg[k][q]` has no
closed form. `kc_glookup` reaches the g ladder through `kc_flookup`, which calls `f1_canon` on
**every** lookup, so `q` is a bit index into *this* layer's canonical mask and does not denote the
same slot at layer `k+1`; summing a quotient marginal down the layer axis adds together labels
drawn from different frames. The class axis has no such problem — `d` is a distance class, the
same object at every layer, and `kc_finish_init` asserts `sum_d b0[d] == n` on every ladder-open
path — which is why `class_column_sums_eq_b0_N` exists and its quotient counterpart does not.
Do not "complete the set."

**Chunk mode runs the two ROW gates and not the vertical one.** A `--kc-layers A B` chunk holds
only `[A, B)`, and a sum over a partial `k` range is not `b0[d] * N`. The column gate runs once, in
the tail, over the assembled table — which the merge reaches only after proving
`KC_SCAN_MERGE_COVERAGE=COMPLETE`. It is also the **only** gate in the set that can see a
mass-preserving *rearrangement*: swapping `cls[k][d1]` with `cls[k][d2]` inside one layer row
leaves `flow[k]` and both row sums untouched, so every row gate is blind to it. `--kc-layers-selftest`
legs R1, R2 and R3 show the three new gates able to fail, R3 by exactly that swap.

Both paths report the outcome as `KEY=value` tokens intended for `grep -qx`:
`KC_SCAN_TIDENTITY=` / `KC_SCAN=` on `--kc-scan`, and `KC_SCAN_MERGE_TIDENTITY=` / `KC_SCAN_MERGE=`
on `--kc-scan-merge`, each taking `VERIFIED`, `SKIPPED` or `FAILED` (`OK`/`FAIL` for the run tokens).
**`SKIPPED` is reported alongside `OK`**, because a run with no t ladder has not failed anything — it
has merely checked less. Do not gate on the `VERDICT:` sentence, which cannot distinguish the two.

Chunked, eviction-survivable `--kc-scan`. The full-31 atlas scan is a single
unresumable pass far longer than a Spot MTBE of roughly **15 h**;
`--kc-layers A B` splits it into independent per-layer-range processes, so an
evicted chunk is simply re-run and completed chunks are durable. The
granularity floor is one layer — this is not mid-layer resume.

🔴 **The "48–85 h" wall this file used to give is WITHDRAWN (2026-09-05), and no
replacement figure is published here.** That number was an *assumed* total read volume (~10.9 TB, the
f and g ladders' combined **footprint** as then estimated; ⚠ *Q-725, 2026-09-24: the measured footprint is 3.29 TB + 8.27 TB = **11.57 TB**, per TR-12 §R.0's measured table, so even that estimate was low*) divided by a measured rate. The assumption is wrong, and it
is wrong in the direction that matters: `kc_h_scan_layers` does **not** stream the g ladder. It
streams f sequentially and then, for **every f entry** at layer `k`, issues up to `2·(31−k)` **random point
lookups** into g (`kc_glookup`; one per orientation that passes C2 and the budget test, the refused ones are skipped before the lookup, so 56 of the 62 at the full-31 root), served through a fixed-size OOC block cache that at n=31 covers a
small fraction of a single mid layer. The physical read volume is therefore very much larger than the
ladders' size, and the wall is correspondingly longer — days-to-weeks in the chunked shape below, not
hours. It has never been measured end to end, so this file states the mechanism and gives no number.
See [CORRECTIONS.md](CORRECTIONS.md).

**`A B` is a HALF-OPEN range `[A, B)`** over the transition layers
`k ∈ [0, n)`. Off-by-one here is the primary bug risk, which is why the merge's
coverage proof exists and why the range is restated in the chunk file itself.

**Why the split is sound.** Chunking is a *loop-bound* restriction, not a data
restriction. The scan streams the f layers directly by path and serves the g
side by random lookups against the whole, untrimmed g ladder, so both ladders
stay complete and open exactly as in a whole run and only the outer `k` loop's
range changes — no directory, manifest, or total is touched. (Chunking by
*trimming* a ladder directory does not work: the reader requires layers `0..n`,
and f/g total equality is a hard abort.) Every accumulator the layer pass
touches is indexed by `k` alone; everything else — `fmass[n]`, the branch
atlas, the t recursion, the t ladder — is tail-side and is recomputed whole by
the merge.

A chunk writes a `roae-kc-scan-chunk` object (**not** an atlas): the per-layer
rows for its range, `fmass` for its range, the identity bindings, and the
decompressed-stream digest of each f layer it read. It ends with
`KC_SCAN_CHUNK_RANGE=A-B` and `KC_SCAN_CHUNK=OK|FAIL`; exit **0** / **1** if a
per-layer gate failed / **2** on usage or IO. **Durable before rc 0 (Q-553, 2026-09-26):** every KC artifact writer (chunk, atlas, merge, `--kc-profile --kc-tsv`, and the `--kc-t-cert`, `--kc-o3-cert`, `--check-arrangement --cert-out`, `--kc-oracle --kc-cert-out`, `--kc-extremal --kc-json`, `--kc-dead-census --kc-out` and `--kc-witness-walks --kc-out` outputs) now fflushes and fsyncs a regular-file output and fsyncs its directory before it reports success; a failed fsync is a failed write (the partial file is removed, the writer's FAIL token is printed where it has one, and the exit is nonzero). Until then a clean `fclose` was the whole check, so `KC_SCAN_CHUNK=OK` meant only that the bytes had reached the page cache, and a caller that renames `CHUNK.part` onto `CHUNK` on exit 0 could publish a short chunk after a host power loss. The rename's own directory fsync is the caller's to do. *(2026-11-03, FV2-E2 D1446: one carve-out, now printed rather than silent: a directory fsync that fails with EINVAL, which a filesystem without directory fsync returns, is not a failure; the writer prints `[kc] WARN: directory fsync of DIR is unsupported here (EINVAL)` on stderr and reports success, since the file's own fsync succeeded.)* **Stale outputs (2026-11-01, FV2-E1):** the same writers (`--kc-profile --kc-tsv`, `--kc-t-cert`, `--kc-o3-cert`, `--check-arrangement --cert-out`, `--kc-oracle --kc-cert-out`, `--kc-extremal --kc-json`, `--kc-dead-census --kc-out`, `--kc-witness-walks --kc-out`; the scan and the merge already did) now remove a regular file at their output path on entry, once their arguments are accepted, so a run that fails before writing no longer leaves the previous run's artifact there; an output that is the same file as one of the invocation's arguments is refused (exit 2) and the file is kept. `--kc-ar2` refuses `--kc-cert-out` (`KC_AR2_ARGS=REFUSED`, exit 2): it writes no certificate, and the option was accepted, shown in its usage line and ignored.

Chunk **schema 2** (2026-09-04) names the ladder bytes and the producing binary explicitly, and
these are the fields the merge's legs 2 and 3 re-derive and compare — a chunk is only as
attributable as they are:

| chunk key | what it records |
|---|---|
| `f_layer_sha_NN` (`f_layer_sha_00`, `f_layer_sha_01`, …) | the decompressed-stream sha256 of `f1c5_layer_NN.bin` as this chunk read it, one per layer in the chunk's own `[k_lo, k_hi)` range |
| `g_layer_sha_NN` (`g_layer_sha_01`, …, `g_layer_sha_04`, …) | the same digest for `g_layer_NN.bin`. A transition layer `k` reads g layer `k+1`, so the g indices are shifted by one and a chunk covering `[0,4)` records `g_layer_sha_01` through `g_layer_sha_04` |
| `engine_exe_sha` | the sha256 of the **running executable** that produced the chunk, read at run time from `/proc/self/exe` — not the source digest. It is what makes `KC_SCAN_MERGE_ENGINE=EXE-BOUND` possible, and it is what a build carrying `SOURCE_SHA=unknown` still has |
| `elapsed_sec` | wall seconds this chunk spent in the layer pass. Diagnostic and load-balancing only; no gate reads it, and it is one of the few fields that legitimately differs between two byte-equal reruns |

Chunk **schema 3** (2026-09-11, the scan LOGGING build; `"version": 3`, and the merge refuses any
other version through its identity leg) adds three things. A schema-2 chunk is void anyway: a new
binary changes `engine_exe_sha`.

| chunk key | what it records |
|---|---|
| `row_sha_NN` (one per layer in the range, emitted alongside `fmass_NN`, **before** `layers`) | the per-row content digest (build list L1): sha256 of a separated fixed-width header `k ‖ f_layer_sha_k ‖ g_layer_sha_{k+1} ‖ engine_exe_sha ‖ fmass_k` (each followed by `\n`) and then **exactly** the row's bytes from its opening `{` to its closing `}` — the bytes `kc_h_chunk_row` extracts, with the writer's trailing comma stripped. Minted from the in-memory table at write time. The merge recomputes it over the row it extracted, with the **chunk's own** `engine_exe_sha` (so a `SOURCE-BOUND` merge across two executables of one source still passes), and refuses on mismatch with `KC_SCAN_MERGE_ROWBIND=MISMATCH:k=NN` — the first failing `k` ascending in the first failing chunk in argv order — leaving no atlas. A byte-preserving textual swap of two `by_class` objects inside a chunk, a parser offset, a compensating pair of `fmass` edits: all refused here, before any cell is parsed. Rows are single lines; the writer asserts that and that each row carries exactly one `"flow":` and one `"marginal_quotient":` |
| `scan_threads` | the team size, now emitted for **every** chunk (schema 2 emitted it only for `T ≠ 1`, to keep a default chunk byte-identical to the pre-parallel writer; schema 3 spends that property). Still outside the identity set: chunks scanned at different `T` merge |
| `telemetry` | one object, after the identity fields and outside `KC_MERGE_ID`, never in the atlas (L9). Every key is prefixed `tm_` and is unique at its nesting level; every string passes through the JSON escaper; anything unavailable is `null`; no host name is recorded. Contents: `tm_t_start_utc`/`tm_t_end_utc`, `tm_scan_sec`, `tm_sec_digest_f`/`tm_sec_digest_g` (the leg-3 digest walls — design open item O2 measured for free), `tm_rows_sec`; `tm_config` (`tm_scan_threads_requested`, `tm_gcache_mb_per_thread`, `tm_cache_mb`, `tm_force_ooc`, `tm_unit_entries`, `tm_omp_schedule`, `tm_g_mode`, `tm_g_slots`, `tm_tables`, `tm_stats`, and `tm_g_counter_semantics`: the g counters are **block accesses** — every key/value probe of the binary search calls `kc_ooc_block`, so `tm_g_misses / tm_lookups` is the miss rate per lookup and `tm_g_hits` is per probe); `tm_host` (`tm_affinity_cpus`, `tm_rlimit_as`, `tm_rlimit_nofile`, `tm_uname_release`, `tm_uname_machine`, `tm_cpu_model`, `tm_nproc`, `tm_mem_total`, `tm_zlib_version`, `tm_compiler`, `tm_openmp`, `tm_glibc`, `tm_argv` as an array, `tm_env` = every `SOLVE_*` / `OMP_*` / `GOMP_*` variable as found); `tm_files` (`tm_f_layer_bytes_NN`, `tm_g_layer_bytes_NN` by `stat()`); `tm_sidecars` (`tm_f_sidecar_sha_NN`, `tm_g_sidecar_sha_NN`: the ladders' `own_sha256_decompressed`, `null` on rehearsal ladders); and `tm_layers`, one object per layer (`tm_k`, `tm_filled`, `tm_granted` — the team size actually granted — `tm_nm`, `tm_ne`, `tm_nblk`, `tm_units`, `tm_unit_entries_used`, `tm_dyn_chunk`, `tm_layer_wall_sec`, `tm_reduce_sec`, `tm_layer_cpu_user_sec`/`tm_layer_cpu_sys_sec`, `tm_rss_mb`/`tm_peak_rss_mb`, `tm_layer_io_read_bytes`) each with `tm_threads`, one object per thread (`tm_tid`, `tm_items`, `tm_entries`, `tm_lookups`, `tm_g_hits`, `tm_g_misses`, `tm_g_bytes_read`, `tm_g_sec_read`, `tm_g_sec_inflate`, `tm_g_max_inflate_sec` with its witness `tm_g_max_inflate_at_layer`/`tm_g_max_inflate_at_blk`, `tm_max_unit_sec` with `tm_max_unit_at_unit`/`tm_max_unit_at_blk`/`tm_max_unit_at_offset_sec`, `tm_f_blocks`, `tm_f_logical`, `tm_thr_wall_sec`, `tm_thr_cpu_user_sec`/`tm_thr_cpu_sys_sec`, `tm_thr_io_read_bytes`) |

Every layer row of a schema-3 chunk (and of an atlas at schema 2) also carries the logging tables
described under `--kc-scan` below (`counts`, `extrema`, `hist`, `digits`, `outdeg`, `kwrank`,
`rid_mass`, `kernel`), which the merge parses sequentially from their unique keys, **re-renders**
from the parsed table through the one row writer and requires to reproduce the extracted bytes
(a parser reading `d2` into `d1` passes the digest and the row sums; not this), and re-gates in the
tail. On `KC_SCAN_MERGE=OK` — and only then — the merge writes `<OUT>.merge_telemetry.json`
(`"type": "roae-kc-scan-merge-telemetry"`, `tm_schema`, `tm_t_end_utc`, `tm_merge_wall_sec`,
`tm_tail_sec`, `tm_row_digest_sec`, `tm_chunks` (how many were submitted), `tm_f_digest_sec` /
`tm_g_digest_sec` per layer, and `tm_manifest`: `tm_merger_exe_sha`, `tm_merger_git`,
`tm_atlas_sha256`, `tm_tdir`, `tm_t_root`, `tm_t_layer_sha_01`, and `tm_chunks_accepted`, one
`{tm_path, tm_k_lo, tm_k_hi, tm_sha256}` per accepted chunk in argv order). It is a sidecar, never
an atlas field, so "no atlas after a non-OK exit" keeps meaning "no output". The chunk's own
`telemetry` object likewise opens with `tm_schema`.


**The merged atlas is byte-identical to a whole-run atlas** over the same
ladders and the same argv paths — by construction, not by hope: the merge
writes through the *unmodified* atlas emitter, layer rows come from the single
row writer shared by both files, and the branch atlas / `fmass[n]` / t work are
recomputed by the merge rather than serialised. Chunk submission order is
irrelevant; rows are placed by `k`.

**The merge PROVES coverage; it never assumes it.** Five independent legs:

1. **Coverage, exactly once.** Every `k ∈ [0, n)` must be covered by exactly
   one chunk's `[k_lo, k_hi)`. A gap or a double-count (which would silently
   *double* a flow value) is reported per `k` and the merge writes **no output
   file at all**.
2. **Identity binding.** `n`, `N_total`, `pl_hash`, `start_exit`, `b0`,
   `want_raw`, `fdir`, `gdir`, `engine_git`, `engine_source_sha` must agree
   across every chunk *and* with the ladders the merge just opened. Chunks from
   two ladders never merge, nor chunks whose well-formed source digests differ; two executables built from one source (equal `engine_source_sha`) do merge, as `SOURCE-BOUND` (see `KC_SCAN_MERGE_ENGINE` below). *(2026-11-14, Codex final review F12-024#17: this said chunks from two builds never merge)*
3. **Ladder-bytes binding, re-checked at merge time.** The merge recomputes
   each f layer's decompressed-stream sha256 (the `--f1c5-layer-sha` digest)
   and requires it to equal what the chunk recorded — so "all chunks read the
   same ladder" is a *checked* statement, and a ladder mutated between chunk
   runs is caught.
4. **Every gate re-run on the assembled table.** The chunks' own `gate_fails`
   is not trusted. Leg 1 × the per-layer `flow[k] == N` gate is a complete-
   coverage argument at layer granularity: a truncated layer stream or an early
   loop exit yields `flow[k] < N`.
5. **The cross-chunk arithmetic identity.** With `--kc-tdir`,
   `t(root) == Σ_{k=0..n} fmass[k]`. Every `fmass[k]` for `k < n` came from a
   *different* chunk, while `fmass[n]` and `t(root)` come from the merge's own
   reads — one 192-bit equation ties all chunks to one independently computed
   total. **`--kc-tdir` is therefore effectively required for a production
   merged atlas.** A merge without it still runs, but prints
   `KC_SCAN_MERGE_TIDENTITY=SKIPPED` and a loud degraded-attestation warning.

Verdict block: `KC_SCAN_MERGE_COVERAGE=COMPLETE|INCOMPLETE|ABORTED`,
`KC_SCAN_MERGE_TIDENTITY=VERIFIED|SKIPPED|FAILED|NOT-REACHED`,
`KC_SCAN_MERGE=OK|FAIL`. Exit **0** ok / **1** coverage incomplete or a gate
failed / **2** hard abort (identity or ladder-digest mismatch, unreadable
chunk). Preserve every chunk JSON alongside the merged atlas — together with
the merge's verdict block they are the completeness evidence.

🔴 **Three further merge tokens are printed only on the ABORT path, and one only on the success
path — so a consumer that expects the same five lines every run will misread the output.**

| token | printed when | values, and what each actually means |
|---|---|---|
| `KC_SCAN_MERGE_IDENTITY` | abort path **only** (`COVERAGE=ABORTED`) | `MISMATCH` if any chunk disagreed with the merger on `type`, `version`, `N_total`, `pl_hash`, `b0`, `fdir`, `gdir`, `engine_git`, `n`, `start_exit`, `want_raw`, or on engine identity. `OK` means the abort was caused by something else — a ladder-digest mismatch or an unparseable chunk — **not** that the merge succeeded. There is no `KC_SCAN_MERGE_IDENTITY` line at all on a successful merge |
| `KC_SCAN_MERGE_ENGINE` | **every** run, on both paths | `MISMATCH` / `NOT-REACHED` on the abort path; `SOURCE-BOUND` / `EXE-BOUND` on the success path. `EXE-BOUND` is the strong form: every chunk's run-time executable digest (`engine_exe_sha`) matched the merger's own. `SOURCE-BOUND` means at least one chunk was admitted on agreeing, well-formed `engine_source_sha` values while its **executable bytes differed** — same source, a differently-compiled binary. `NOT-REACHED` means the run aborted before engine identity became the deciding question |
| `KC_SCAN_MERGE_LADDER` | abort path **only** | `MISMATCH` if a recomputed `f1c5_layer_NN.bin` or `g_layer_NN.bin` decompressed-stream digest disagreed with the value the chunk recorded, or if a layer could not be digested at all. `OK` has the same narrow meaning as above: this leg is not why the merge aborted |
| `KC_SCAN_MERGE_ROWBIND` | **every** run (2026-09-11) | `OK` when every row's recomputed content digest (`row_sha_NN`, schema 3) matched; `MISMATCH:k=NN` names the first row, ascending, of the first chunk in argv order whose bytes are not the ones the scan minted — the merge aborts (exit 2, `COVERAGE=ABORTED`, no atlas); `NOT-REACHED` when an identity or ladder leg aborted first |
| `KC_SCAN_TAILCHECK` | every `--kc-scan` whole run and every merge that reaches the tail | `PASS`/`FAIL`/`NOT-RUN` over the five report-only tail checks (`vertical_raw_eq_N`, `digit_cross_table_eq_cls_prefix`, `kernel_cross_layer_eq`, `kernel_rev_column_eq`, `kernel_g_invariance`), each also printed as a `[kc-scan] TAIL-CHECK <name>: PASS\|FAIL\|n/a` line and recorded in the atlas's `tail_checks` object. They REPORT by default (the atlas is still written and `KC_SCAN=OK` can accompany a `FAIL`) and REFUSE under `SOLVE_KC_SCAN_TAIL_STRICT=1` — see the F3 rule below — `NOT-RUN` added 2026-09-12 (Q-547): four of the five checks are evaluated only under `--kc-raw`, and the old two-valued token printed `PASS` when they had not run. Consumers grep this whole line (`query_program_run.sh:477` and three sites in `kcpar_vm_tests.sh`, private project scripts that are not in this repository; *2026-11-04, CX-36N-B, Codex final review F12-002#17*), so a third value closes the banking gate with no consumer change. |

Two well-formed `engine_source_sha` values that **differ** abort regardless of the executable
digests, so `SOURCE-BOUND` is never weaker than an exact source match; what it gives up is the
compiler, flags and libc, which the source sha does not cover. A sentinel (`unknown`, absent,
malformed) never matches on either axis — before 2026-09-04 the comparison was `"unknown"` against
`"unknown"`, and chunks from two different binaries merged into a fully-gated but wrong atlas.


**Operational note.** Layer cost is strongly peaked mid-ladder (at n=9 the f
layer entry counts run 1, 4, 19, 58, 139, 244, 271, 160, 48, 6 — a ~270×
spread), so choose chunk boundaries by *measured* per-layer cost, not by layer
index. Time a probe with
`solve --kc-scan F G /dev/null --kc-raw --kc-layers $k $((k+1))` per k (above n=13 the scan is
refused without `--kc-raw`). Chunks are a Spot workload; the merge is short, uncheckpointable and reads both ladders, so
it belongs on a right-sized Standard VM.

`--kc-layers-selftest` is the reduced-n gate (n=9, well under a minute,
argv-dispatched only, **never** reached from `--selftest`, whose output is
sha-pinned). It re-invokes the binary as real processes and checks L1 the
whole-run reference atlas, L2 chunks `[0,3) [3,6) [6,9)` merging to bytes
identical to the whole run, L3 nine single-layer chunks doing the same, L4 a
shuffled submission order doing the same, L5 a gap and L5b a missing middle
chunk both rejected with the offending layers named and **no atlas written**,
L6 an overlap rejected as a double-count, L7 a mixed-identity chunk aborting,
L8 a chunk bound to different ladder bytes aborting, L9 a tampered accumulator
failing the merge's re-run per-layer gate, L10 the t-identity leg and the
measured `t_root_t_units == 229861`, L11 every chunk's own tokens and
`flow == 26112 == N`, and L12 the degraded no-`--kc-tdir` attestation. It ends
with `KC_LAYERS_SELFTEST=PASS|FAIL`; exit **0** / **1**.

`--kc-scan-selftest` is the separate reduced-n battery for the **unchunked** `--kc-scan`
path (`kc_scan_selftest`): positive legs plus negative legs. N1 flips a bit of the extractor's
in-memory table and requires the brute-force comparison to catch it; it corrupts no file and runs no scan. N2 flips a byte inside an f layer on disk and requires the scan to fail closed, then restores it and requires the scan to pass again. N3 perturbs one kernel cell and requires the brute comparator to catch it. *(2026-11-04, CX-36N-B, Codex final review F12-002#15: this said both N1 and N2 flip a byte inside an f layer.)*
It prints one `PASS`/`FAIL` line per leg and ends with `KC_SCAN_SELFTEST=PASS|FAIL`, where `FAIL`
means at least one leg failed; exit **0** / **1**. It is argv-dispatched only and is never reached
from `--selftest`.

#### Parallel `--kc-scan` (`--kc-scan-threads`, added 2026-09-11)

```
solve --kc-scan FDIR GDIR OUT.json [...] [--kc-scan-threads T] [--kc-gcache-mb-per-thread C]
solve --kc-scan-par-selftest
```

`--kc-scan-threads T` (or `SOLVE_KC_SCAN_THREADS`; the flag wins; **default 1**) runs the layer pass
as an OpenMP team of `T` threads **inside each f layer**. The layer's entries are cut into
contiguous work units (one v2 block of 65,536 entries by default) handed out with
`schedule(dynamic, CH)`, `CH ≈ units/(8·T)`. Each thread seeks its own two f streams to its unit,
finds the unit's first mask by binary search on the offset table, rebuilds that mask's orbit
expansion, and accumulates into its own zeroed table. The master reduces the thread tables into
the layer row by exact 192-bit addition after the team joins, and only then prints the per-layer
`[kc-scan] layer …` line, so stdout is unchanged. **Every table value in the atlas and in every
chunk is identical at every `T`:** every accumulator is an exact sum of non-negative integers, so the
partition and the reduction order cannot change any value, and no partial sum can overflow unless the
serial sum would. The acceptance test compares those values against `T=1`, not the gates, because a
mis-routed raw marginal preserves every row sum. A plain `cmp` of two chunks fails: each records its own `scan_threads`, `elapsed_sec` and `telemetry` (below). *(2026-11-04, CX-36N-B, Codex final review F12-002#7: this said the atlas and every chunk are byte-identical at every `T`, with `cmp` as the test.)* **A short team is refused (Q-563, 2026-09-26):** `T` is a request to OpenMP, and an `OMP_THREAD_LIMIT` or `OMP_DYNAMIC` in the environment can grant fewer. The layer pass now compares the granted count with `T` at every layer and, on a shortfall, prints `KC_SCAN_THREADS_GRANTED=<granted>/<T>` on stderr and fails the run (`KC_SCAN=FAIL` or `KC_SCAN_CHUNK=FAIL`, nonzero exit, no chunk left). The table would still have been exact; what a silently smaller team changes is the wall, which the `granted=` field of `KC_SCAN_LAYER_STAT` recorded and nothing compared.

Out-of-core g readers are **not** thread-safe. So with `T > 1`, or whenever
`--kc-gcache-mb-per-thread C` is given, each thread gets its own **cache clone**: the layer table
(fds and index arrays) is shared read-only, and the slots, bucket table, inflate scratch and
counters are the thread's own. `C` sizes each clone. The default is the g reader's own size
(`--kc-cache-mb`, else `SOLVE_KC_CACHE_MB`, else 2048 MB), so **at `T = 64` pass both a small
`--kc-cache-mb` and an explicit `--kc-gcache-mb-per-thread`**. Resident memory is roughly
`--kc-cache-mb + T·C + indexes + T·(two f-stream index copies)`. The f and t readers are always
opened with the minimal cache (the 4-slot floor): the scan streams f by path and makes about `2n`
t lookups. An in-memory g needs no clone; the threads share it read-only.

Every chunk carries an informational `"scan_threads": T` next to `elapsed_sec` (schema 3; schema 2
emitted it only at `T ≠ 1`). It sits **outside** the merge's identity set, so chunks scanned at
different `T` merge.

**The logging tables (2026-09-11; build list `SCAN_LOGGING_BUILD_LIST_2026_09_11.md` REV2).** The
scan is the one expensive pass, and a quantity computable only inside it cannot be recovered without
paying for the pass again. Every layer row of the atlas (schema `"version": 2`) and of every chunk
therefore carries, after `marginal_raw`, eight further objects. All are exact, order-independent
sums or extrema under one pinned total order, so the atlas stays byte-identical at every thread
count; every key is unique at every nesting level and none is spelled like `flow`, `dN`, `qN` or
`pairN`, which the merge reads by first occurrence.

| row key | contents |
|---|---|
| `counts` | `st_entries` (f entries visited — gated equal to the layer header's `n_entries`), `st_lookups`, `st_pruned` (budget-pruned candidates), `st_zero_g`, `st_dead` (entries with no nonzero continuation), `st_dead_fmass`/`st_live_fmass` (their orbit-weighted f mass, accumulated independently, summing to `fmass[k]`), `st_nz1..st_nz6` and `st_nzo1..st_nzo6` (nonzero transitions per class, canonical and orbit-weighted). Gates: `st_pruned + st_lookups == 2(n−k)·st_entries`, `st_lookups == Σ st_nz + st_zero_g` |
| `extrema` | per class `ext1..ext6`, the `max` and `min` (nonzero) transition product `w = f·g` with its witness `x_w`, `x_cm`, `x_lastc`, `x_rid`, `x_q`, `x_o`, `x_qpair` (= `pl[q]`, quotient-frame), `x_fv`, `x_gv`; `null` when the class has no nonzero transition at this layer. Ties are broken by the smaller `(cm, key, q, o)`, the same order the cross-thread reduction uses. Gate (chunk write **and** tail): each factor re-looked-up on the ladders equals the witness's, `w == f·g`, and the witness is legal (`q ∉ cm`, class admissible, `popcount(cm) == k`, `rsum[rid] == k`, canonical `cm`) |
| `hist` | per class `hb1..hb6`, the magnitude histogram of `w` at bucket `lgB`, `B = floor(log2 w)`: `hc` (count), `ho` (Σ orbit size), `hw` (Σ w), `hwo` (Σ w·orbit). Zero buckets skipped. Gates: `hc·2^B ≤ hw ≤ hc·(2^{B+1}−1)` and `ho·2^B ≤ hwo ≤ ho·(2^{B+1}−1)`, computed in KCP4 E7's subtraction form — `lo = hc << B`, then `hw ≥ lo` and `hw − lo ≤ lo − hc` — which needs no multiply and so assumes no 192-bit headroom (a shift that would not fit fails the gate rather than aborting); `Σ_B hc == st_nzN`, `Σ_B ho == st_nzoN`, `Σ_B hwo == dN`. ⚠ *Corrected 2026-09-12 (Codex KCP5 #3, adjudicated by Fable): both gates previously computed the HALF-OPEN form `hc ≤ (hw >> B) < 2·hc`, which accepts `hw` up to `hc·2^{B+1} − 1` — a window of width `hc − 1` above the stated maximum. The bounds printed here were always the intended ones; the code now matches them.* |
| `digits` | per class `dg1..dg6`, `j0..j<b0[d]>`: walk mass through f entries whose residual records `j` class-d transitions already used (from the entry's admissible nonzero mass). Gates: each row sums to `N`; `j0 == N` at layer 0 |
| `outdeg` | `odC` = `{dc, df, dw}`: entries with exactly `C` nonzero admissible children, their f mass and the walk mass through them (`od0` always emitted). Gates: `od0` equals `st_dead`/`st_dead_fmass` and carries zero walk mass; `Σ dc == st_entries`, `Σ C·dc == Σ st_nz`, `Σ dw == N`, `Σ df == fmass[k]` |
| `kwrank` | the reference walk's step (`kw_src` = `KW` at n = 31, `O3-MIDPOINT` — the TR-12 battery's anchor `unrank_O3(floor(N/2))` — at every other n; `kw_exit`, `kw_cls`, `kw_w` = its own transition product at this layer, derived by the scan from its ladders and re-derived by the merge, which refuses a disagreeing row) and per class `kwr1..kwr6` the exact rank bins `lt`/`eq`/`gt` of every nonzero `w` against `kw_w`, each `{rc, ro, rw}` (count, Σ orbit, Σ w·orbit). Gates: the bins partition `st_nzN`/`st_nzoN`/`dN`; the reference walk's own transition sits in its class's `eq` bin (`rc ≥ 1`) |
| `rid_mass` | `r<rid>`: walk mass through f entries at residual `rid`, for the rids of this layer (`rsum[rid] == k`); the full residual joint (catalog asset B9), 6,048 cells at n = 31 in total across layers. Gates: the layer's rids sum to `N`; `r0 == N` at layer 0; every `digits` cell equals the matching marginal of `rid_mass` (two independent accumulations) |
| `kernel` | raw-frame only (with `marginal_raw`): `m<a>_<b>`, the raw transition kernel `M_k[a][b]` — orbit-expanded walk mass through the layer's transitions with raw exit hexagram `a` and raw entry hexagram `b`. Zero cells skipped. Gates: total `N`; class marginal `== dN`; pair marginal `== pairP` (a second expansion of the same map); mass only at admissible `(a, b)` and, at layer 0, only from `start_exit` |

The atlas's `gates` object gains `entries_eq_header_ne`, `count_identities`, `outdeg_identities`,
`hist_bounds_and_sums`, `digit_row_sums_eq_N`, `extrema_relookup` and `kernel_marginals_eq_cls_raw`
(`"not-emitted"` in an atlas that has no raw frame, which `--kc-scan` and `--kc-scan-merge` no longer write), all refusing, and a `tail_checks` object recording the
five report-only checks (`"not-run"` where the raw frame is absent — it read `"n/a"` until 2026-09-12, a third vocabulary nothing refused, Q-547 — or `"not-run"` on a table the tail
never reached) with their own `fails` count.

**The F3 rule.** A wrong *refusing* tail gate at n = 31 removes the atlas and strands every banked
chunk, because the merge refuses chunks from any other build. So the identities that are theorems
about the ensemble rather than by-construction identities of adjacent statements — `Σ_k
marginal_raw[k][p] == N` (Q-500), `Σ_j j·digits[k][d][j] == Σ_{k'<k} dN[k']`, the kernel's
cross-layer identity `Σ_b M_k[a][b] == Σ_{a'} M_{k−1}[a'][partner(a)]`, its rev-column identity
and its G-invariance — ship as **report-only** checks with their proofs attached
(`FABLE_SCAN_LOGGING_LIST_REVIEW_2026_09_11.md` §2, a private review note that is not in this
repository; *2026-11-04, CX-36N-B, Codex final review F12-002#17*) until they are green at n = 12/13 on v2 out-of-core ladders; `SOLVE_KC_SCAN_TAIL_STRICT=1` makes each failure a `GATE FAIL`, and the
n = 12/13 VM leg runs strict. Everything else above is chunk-local and refusing.

⚠ **Corrected 2026-09-12 (Codex KCP5 #1, adjudicated by Fable).** This paragraph read: *"The
consumer (`solve.py atlas_load`) re-sums every atlas-visible identity at load in all cases."*
**That was false.** `atlas_load` refused on `gates.fails` and validated the documented count
fields, but read **none** of the row tables this build added — not `tail_checks`, and not
`counts`, `extrema`, `hist`, `digits`, `outdeg`, `kwrank`, `rid_mass` or `kernel`. Combined
with report-only tail checks, an atlas could carry `tail_checks.fails ≥ 1` beside
`gates.fails = 0` and still be queried. What the consumer does now, stated exactly: it refuses
an atlas whose `gates.fails` is missing or non-zero, **and** one whose `tail_checks` is absent,
incomplete, malformed, not-run, internally inconsistent (the `fails` count disagreeing with the
verdict strings; the `n/a`-beside-`marginal_raw` guard was REMOVED 2026-09-12 as dead — `n/a` was produced precisely when `marginal_raw` was absent, so it could fire only on a forged atlas, Q-561), or carrying any `FAIL`. It still
does not independently re-sum the row tables; the producer's recomputed verdict is what it
checks, and that verdict is now read in full rather than in part.

**Instrumentation and measurement knobs** (stderr, `KEY=value`; all off by default because the
TR-12 battery captures `--kc-scan` stderr into a golden):

| variable | default | effect |
|---|---|---|
| `SOLVE_KC_SCAN_STATS` | `0` | `1` prints one `KC_SCAN_STAT k=… tid=…` line per (layer, thread) and one `KC_SCAN_LAYER_STAT k=…` line per layer: `items`, `entries`, `lookups` (g lookups issued), `g_hits`, `g_misses`, `g_bytes_read`, `g_sec_read`, `g_sec_inflate`, `f_blocks`, `f_logical`, `wall_sec`, `cpu_user_sec`/`cpu_sys_sec` (`getrusage`, per thread and per process), `io_read_bytes` (`/proc/thread-self/io` / `/proc/self/io`; `-1` = unavailable), and per layer `rss_mb`/`peak_rss_mb`, `g_mode` (`in-memory`/`shared`/`clone`), `g_slots`, `granted` threads |
| `SOLVE_KC_SCAN_START_BLOCK` | unset | **measurement run**: scan each layer from block `b` |
| `SOLVE_KC_SCAN_STOP_AFTER_BLOCKS` | unset | **measurement run**: scan at most `B` blocks per layer (in total across the team) |
| `SOLVE_KC_SCAN_BLOCK_STRIDE` | `1` | measurement only: take every `s`-th block (the design's interleave run M5). Refused without one of the two knobs above |
| `SOLVE_KC_SCAN_UNIT_ENTRIES` | `65536` | entries per work unit. A test lever: small units (e.g. `7`) make every n=9 layer, which is under one block, split across threads mid-mask. Results are identical for every value |
| `SOLVE_KC_SCAN_SELFKILL` | unset | **test hook** for the H-4 kill-and-resume drill: `team:K` makes the process `raise(SIGKILL)` inside the thread team at transition layer `K`, as soon as any thread finishes its first work unit of that layer while the rest of the team is mid-flight; `reduce:K` raises it inside the reduction, after the first thread slice of layer `K` has been added and before the next; `merge:K` (2026-09-11) is honoured by `--kc-scan-merge` only and raises it inside the merge's chunk loop after `K` chunks (`K ≥ 1`) have been consumed and before anything is written at OUT — an external `kill -9` never landed inside a merge that finishes in under a second. The scan parses `merge:K` and ignores it; the merge ignores `team:`/`reduce:`. External timing cannot land a signal inside a microsecond reduction. Prints one stderr line naming the kill point. Malformed values are refused (exit 2). Never set it in production |
| `SOLVE_KC_SCAN_TABLES` | `1` | `0` skips the logging tables' accumulations (build list L10) so their per-lookup cost can be measured against the same pass with them on. The table would be incomplete by construction, so this is a **measurement run**: whole layers, `KC_SCAN_CHUNK=MEASUREMENT`, no chunk and no atlas; `--kc-scan-selftest` refuses it like the other measurement knobs |
| `SOLVE_KC_SCAN_TAIL_STRICT` | `0` | `1` turns the five report-only tail checks (and the per-layer `kernel_g_invariance` check in chunk mode) into refusing gates — the n = 12/13 VM leg G18. Strict parse: anything else is refused (exit 2) |

Setting either measurement knob makes the run a **measurement**. It is a partial layer pass that
prints the stats lines and `KC_SCAN_CHUNK=MEASUREMENT`, exits 0, and **writes no chunk and no
atlas**: `OUT` is not opened, created or removed, and the tail and gates are skipped. A partial
table must never reach disk. A malformed value of any of these variables is refused (exit 2),
never read as its default. `--kc-scan-selftest` and the other in-process callers refuse the two
measurement knobs.

`--kc-scan-par-selftest` checks the reduction with thread values ≥ 2⁶⁴ and ≥ 2¹²⁸. Its expected
values are derived by hand, and two cells are also pinned to independently computed decimals. It
checks that the reduction is order-independent, that `(2¹⁹²−1)+1` aborts with exit 70 while a sum
reaching exactly `2¹⁹²−1` does not, and that a clone shares no mutable pointer with its source or
its siblings while sharing the read-only layer table. `kc_ooc_free` on a clone aborts. Finally it
runs the in-process layer table at `T ∈ {1,2,3,8}` with 7-entry units and 4-slot clones over
in-memory v1, out-of-core v1 and out-of-core v2 g readers; each must equal the `T=1` reference
exactly, and the source reader must be untouched by clone traffic. It ends
`KC_SCAN_PAR_SELFTEST=PASS|FAIL`; exit **0** / **1**. Design: `roae-private`
`KC_SCAN_PARALLEL_DESIGN_2026_09_11.md` (Claude Fable); implementation by Claude (Opus).

#### Atlas field: `fmass` (added 2026-08-22)

The atlas carries `"fmass": ["1", …]`, an `n+1` element array of decimal strings: **`fmass[k]` is
the orbit-weighted f layer mass, i.e. the EXACT number of valid depth-`k` prefixes** — the `M_j`
sequence the XA section is stated in. `fmass[0] == 1` is the anchor.

It was previously computed by the scan, consumed by the internal gates, and freed without ever
being written out. Emitting it costs one `fprintf` and lets a reader re-derive

```
t(root) == Σ_{k=0..n} fmass[k]
```

**from the atlas alone**, rather than taking the engine's own `t_root_t_units` on trust. Verified at
n=13: both sides are `5,163,044,120,623`.

⚠ Not to be confused with the **chunk** format's `fmass_00`, `fmass_01`, … keys, which are private
merge-support fields on `roae-kc-scan-chunk`, not part of the atlas schema.

**The atlas's `frames` object, and the t-unit caveat.** Every number in the
atlas belongs to one of two frames, and the atlas states which rather than
leaving it to the reader. The first two rows below are keys of `frames`; `t_units_note` is a key at the atlas's top level, not inside `frames`. *(2026-11-04, CX-36N-B, Codex final review F12-024#15: the table placed all three inside `frames`.)*

| key | what it declares |
|---|---|
| `marginals_quotient` | the marginals reported by default are **canonical-quotient**: orbit-weighted, with pair labels that are quotient-frame identities and **not** raw pair identities. Two rows carrying the same label in this frame are the same orbit, not the same raw pair |
| `marginals_raw` | the raw-frame marginals, obtained by explicit G-expansion. 🔴 They are emitted only under `--kc-raw`; without that flag the key's value ends `— NOT EMITTED (pass --kc-raw)`, so the key is always present and its absence can never be mistaken for a zero. `flow`, by contrast, is RAW-exact in both modes, because the distance class is G-invariant *(2026-11-03, FV2-E2 D1363, Q-1052, operator's choice of 2026-11-01: above n=13 `--kc-scan` (whole atlas or chunk) and `--kc-scan-merge` refuse to run without `--kc-raw` (`KC_SCAN_RAW=REFUSED`, exit 2, the message names the flag), because an atlas without the raw frame is one the standard loader in VERIFY.md rejects; a MEASUREMENT run (the `SOLVE_KC_SCAN_*` measurement knobs, which write no chunk and no atlas) is not refused. At n <= 13 the raw frame is still forced on. Codex F09-H01#10.)* |
| `t_units_note` | the standing scope statement for every `t_*` figure in the object: `t(s) = 1 + sum_c t(s.c)` counts search-tree size in **valid-prefix units** of the pruned DFS. Mapping those to `SOLVE_NODE_LIMIT` node-counter semantics is a *separate* convention, and explicitly **not** claimed here. `--kc-t-cert` certifies the valid-prefix counting the mapping starts from; it does not make the mapping either (its `solve_node_limit_mapping` key says so), which is the W0-D worker run's job. *(2026-11-04, CX-36N-B, Codex final review F12-024#10: this said the mapping is certified by `--kc-t-cert`.)* A t-unit figure quoted as a node count without that certificate is an unwarranted conversion |

### --kc-t-cert — the t-unit node-accounting certificate

Argument grammar: see the `--kc-t-cert` entry in the derived subcommand tables below.

**What it is.** `kc_t_cert_main` builds the f ladder and the t ladder from scratch at n=9 and
n=13, checks the t recurrence against an **independent** brute-force DFS — `kc_brute` /
`kc_t_brute_subtree`, which count one node per recursive visit and share no code with the
ladder — and writes a `roae-kc-t-node-convention-certificate` JSON. Exit **0** every gate held /
**1** one or more gate failed / **2** the output file could not be written. The run ends with a
`[kc-t-cert] VERDICT: PASS|FAIL (N gate failures)` **prose** line: there is no `KEY=value` token
here to `grep -qx`, so gate on the exit code or on `gates.fails` in the JSON.

**The `convention` object — what a t unit IS.** These fields are *declarations*, not
measurements: they pin the counting convention that the rest of the certificate is evidence for.

| key | what it pins |
|---|---|
| `unit` | one t unit = one valid oriented prefix = one search-tree node of the pruned DFS over the C1C2C4C5 **superspace** |
| `recurrence` | `t(s) = 1 + sum over valid oriented placements c of t(s.c)`, with `t = 1` at depth `n` |
| `root_counted` | `true` — the empty prefix is itself one node. This is the `1 +` in the recurrence, and it is what the two branch gates check rather than assume |
| `orientation_branching` | joint/explicit: one child edge is one **(pair, orientation)** placement; there is **no** separate orientation-only node level |
| `pair_branching` | and no pair-only intermediate node either — the two halves of a placement are never charged as two nodes |
| `leaf` | a full walk (depth `n`) counts **1** node, not 0 |
| `dead_ends_counted` | `true` — a prefix that reaches no completion still counts as a node |
| `space` | `C1C2C4C5-SUPERSPACE (no C3 filter)`; C3 does not prune anything counted here |
| `reference_dfs` | names `kc_brute_rec` as the comparison side and records that per-state subtrees are counted by the **same** code path, so the exhaustive leg is not comparing two dialects of one implementation |
| `solve_node_limit_mapping` | 🔴 explicitly **NOT CLAIMED HERE**. Nothing in this certificate maps a t unit onto the production enumerator's `SOLVE_NODE_LIMIT` counter; that mapping is the W0-D worker run's job, and this instrument is its input, not its answer |

**The measured fields.** `n9` and `n13` carry the numbers the gates were computed from, so a
reader can recompute each gate from the certificate alone rather than trusting `gates`.

| key | in | what it holds |
|---|---|---|
| `N_walks` | both | the number of full walks. ⚠ At n=9 this is the **literal `26112`** written into the emitter, not a value the run measured; at n=13 it is the ladder's own `total` as a decimal string. Only the n=13 field is evidence |
| `t_root` | both | `t(root)` read off the t ladder — `u64` at n=9, decimal string at n=13 |
| `brute_dfs_nodes` | n9 | total visits of the independent brute DFS over the same superspace (`BR.nodes`); the right-hand side of `n9_t_root_eq_brute_nodes`. Beside it, `depth_counter_sum` is the sum of `nodes_by_depth`, which `n9_depth_counter_eq_f_masses` also compares with `brute_dfs_nodes`. ⚠ *(Corrected 2026-11-03, Q-1053, from Codex finding F12-002#4: until then this field printed `depth_counter_sum`'s value, not the `BR.nodes` the gate compared, and `depth_counter_sum` was not emitted. The two agree on every published run, so no verdict changed.)* |
| `nodes_by_depth` | n9 | an `n+1` element array: entry `k` is the number of DFS visits at depth `k`, tallied by a separate recursive walk that consults no ladder. `f_layer_masses` (in both `n9` and `n13`; decimal strings at n=13) is the `n+1` f layer masses `M[k]` these counts are compared with *(added 2026-11-03, Q-1053)* |
| `states_cross_checked_exhaustively` | n9 | how many t-ladder memo cells were individually re-derived against the brute DFS — the size of the exhaustive leg's evidence. It is **every** stored state, not a sample. `per_state` lists them, one row each, with the columns `per_state_columns` names: depth, mask, `last`, `rid` (the cell key), the ladder's `t` and the brute subtree count it was compared with *(added 2026-11-03, Q-1053; until then only the count was emitted, and the leg stopped at the first failing cell)* |
| `brute_subtree_nodes` | n9 branch rows | the brute DFS's node count for that one child subtree, beside the ladder's `t` for the same state |
| `global_pair` | branch rows | the placed pair's index in the **global** 0..31 pair labelling (`kc->c.pl[q]`), not its index within this ladder's `n` active pairs. The branch atlas emitted by `--kc-scan` uses the same key with the same meaning |
| `sum_f_layer_masses` | n13 | the f layer masses summed over all depths `0..n`; the right-hand side of `n13_t_root_eq_sum_masses` |
| `brute_depth_cap` | n13 | the deepest depth the n=13 brute recount actually reached. **Depths beyond it are unchecked**, and publishing the cap is how the certificate says so |
| `brute_cap_rule` | n13 | how that cap was chosen: `largest cap with cumulative visits <= 2e8`. `kc_t_pick_cap` also stops at the first layer mass too large for one 64-bit limb |
| `nodes_by_depth_to_cap` | n13 | the per-depth visit counts, `brute_depth_cap + 1` of them — the truncated counterpart of `nodes_by_depth` |

**The `gates` object — the seven invariants, and which size each runs at.** Four run at n=9 and
three at n=13; a single `--kc-t-cert` run performs all seven, and there is no flag that selects a
size. Each is `true`/`false`, and `fails` is the count of `false` ones — the same number the exit
code is derived from (`rc = fails ? 1 : 0`).

| key | n | invariant asserted |
|---|---|---|
| `n9_t_root_eq_brute_nodes` | 9 | `t(root)` read off the ladder fits in one 64-bit limb **and** equals the independent brute DFS's total visit count. The ladder's summary number and a from-scratch walk of the same space agree |
| `n9_depth_counter_eq_f_masses` | 9 | at **every** depth `k` in `0..n`, a third counter — a plain DFS that only tallies visits per depth and reads no ladder — equals the f layer mass `M9[k]` in 192-bit arithmetic, **and** those counts sum to the brute DFS total. This is a *distribution* check: a defect that moved nodes between depths without changing the total fails here and passes the gate above |
| `n9_exhaustive_per_state` | 9 | for **every** state stored in the t ladder — every (depth, mask, exit, residue) memo cell, `states_cross_checked_exhaustively` of them — the stored `t` fits in one limb and equals the brute DFS subtree node count re-derived for that same state. The only leg that checks the ladder's **interior** rather than its totals |
| `n9_branches` | 9 | over the root's admissible depth-1 children (one per surviving (pair, orientation) placement), each child's ladder `t` equals its brute subtree count, **and** `1 + sum of the children's t == t(root)`. The leading `1 +` is `root_counted: true` being verified, not assumed |
| `n13_t_root_eq_sum_masses` | 13 | `t(root) == sum over k of the f layer masses`, in 192-bit arithmetic. There is **no** brute reference at this size: this is the ladder's two independent summary paths — the t recurrence and the f layer masses — agreeing with each other |
| `n13_depth_limited_brute` | 13 | the brute per-depth visit counts equal the f layer masses for `k` in `0..brute_depth_cap` **only**. The same invariant as `n9_depth_counter_eq_f_masses`, truncated to the depths a ~2×10⁸-visit budget reaches; deeper layers are not checked by this gate |
| `n13_branches` | 13 | every depth-1 branch has a **non-zero** `t` (a zero would be a t-ladder domain defect, not merely a small subtree) **and** `1 + sum of the branches' t == t(root)`. Unlike `n9_branches` there is deliberately **no** per-branch brute cross-check at n=13 — those subtrees are far too large to walk |

🔴 **The two sizes carry different weight, and the object does not say so.** At n=9 the reference
is genuinely foreign code and the check is exhaustive over every memo cell; at n=13 nothing
outside the ladder confirms it except the recount to `brute_depth_cap`, and the remaining depths
rest on the ladder's internal agreement with itself. `"n13_t_root_eq_sum_masses": true` is a
consistency result, not a corroboration. Read the n=13 legs as spot checks — which is exactly
what the module header calls them — and read `brute_depth_cap` before quoting them.

### --kc-extremal

```
solve --kc-extremal FUNC DIR max|min [--kc-witness] [--kc-json OUT.json]
                    [--kc-gdir GDIR] [--kc-ooc] [--kc-cache-mb MB]
solve --kc-extremal list
solve --kc-extremal-selftest
```

The TR-12 **Q5** per-functional **DP extremal sweep with an explicit witness
walk**, over the C1&C2&C4&C5 SUPERSPACE. For a functional that is
*edge-additive* on the compiled DP graph,

```
Phi(w) = SUM over j = 1..n of weight(j, last_{j-1}, entry_j, exit_j)
```

it builds a backward max-plus / min-plus ladder `X(s)` on the **f ladder's
exact state space** — geometry (masks, offsets, keys) mirrored byte-identically
from the f layer, only the value channel differs, exactly as the Stage-T
ladder does — and then extracts the witness by a **forward greedy descent**
from the root. No backpointers are stored: `X` is kept for every state, so the
descent costs `n · 2n` lookups. That is the whole reason the DP runs backward.

Values are stored biased: `l0 = Phi_suffix + 2^31`, with **`l0 == 0` as the
NULL sentinel** for a dead-end prefix. This is a real semantic difference from
the t ladder (which counts dead-end nodes and so never stores 0) and it is
asserted on every read; a value outside the biased range is a defect, not a
data condition.

`DIR` is an f (forward) retained-layers dir. **No g ladder is required** —
reachability is f's state space and the NULL sentinel handles dead ends. Pass
one with `--kc-gdir` only to enable the free structural cross-gate
`X(s) == NULL <=> g(s) == 0` over every stored state, reported as
`KC_EXTREMAL_NULL_VS_G=CONSISTENT|INCONSISTENT`.

**The G-invariance gate, and why the tool refuses rather than approximates.**
The ladders are an **orbit quotient**: a stored state's `(last, entry, exit)`
live in the canonical representative's frame, which differs from a given raw
walk's frame by a group element. A DP over the quotient computes the extremum
over *orbits*, which equals the extremum over raw walks **iff the edge weight
is invariant under every frame map the DP applies**. Those maps are exactly the
24 `el[g].hmap[]`, so the question is finite and is settled by brute force
before the DP runs: `<= 24 * 64 * 64 * n` comparisons. The verdict is
`KC_EXTREMAL_INVARIANT=yes|no`; on `no` the tool prints the concrete
counterexample `(g, step, last, entry, exit, w, w_mapped)`, emits **no value**,
and exits **1**. A non-invariant functional needs the plain unquotiented DP,
which is memory-infeasible at full-31 and is deferred (TR-12 §Q5 caveat 1).
Because G48 acts by permuting the six *line positions*, `popcount(h)` and
`popcount(a ^ b)` are invariant while any specific line, trigram or hexagram is
not — but the gate decides per functional rather than the reader reasoning
about it.

`--kc-c3-max` is **rejected** with an explicit error: the KC f/g/t ladders carry
no running-G channel, so a C3-conditioned extremal sweep cannot be answered from
them. That is an **instrument** boundary, not a mathematical one — C3 *is*
DP-optimisable (running slot-gap sum G, range ±496, orbit-invariant, machine-checked
as `runningG_orbit_invariant` in `lean/PruneGInvariance.lean`, implemented as
`--f1-c3-hist --with-c5`), and the full-31 run of that DP was priced and then
permanently declined on cost (TR-12 §9). ⚠ **[CORRECTED 2026-09-11 (V3A-134#10)** —
this read "C3 is not DP-optimisable, only a monotone in-path prune", which the same
binary's `--f1-c3-hist` refutes.]

**The v1 registry** (`--kc-extremal list`, which prints name / class /
invariance expectation / `py_ref` / note and exits 0):

| FUNC | weight | status |
|---|---|---|
| `dclass:1` `dclass:2` `dclass:3` `dclass:4` `dclass:6` | `[ boundary distance class of (last, entry) == D ]` | invariant; **C5-forced CONSTANT** — `max == min == b0[D]` |
| `linechanges` | `popcount(last ^ entry)` (Q5's per-line change count) | invariant; **also constant** — `SUM_c b0[c]*dval[c]` |
| `graycode` | `[ popcount(last ^ entry) == 1 ]` | invariant; alias of `dclass:1` (exercises the alias path) |
| `yangcount` | `popcount(exit)` | invariant and **genuinely non-constant** — the row that exercises the DP |
| `entryyang` | `popcount(entry)` | invariant; exact complement of `yangcount`, a free cross-check |
| `posyang0` | bit 0 of `exit` | **NON-INVARIANT negative control.** Must trip `KC_EXTREMAL_INVARIANT=no`. Never publishable. |

Reporting the C5-forced rows as *constants* rather than as extrema is
deliberate — TR-12 §Q5 asks for exactly that, and `constant_on_space=yes|no`
plus `opposite_extreme=` are emitted on every run so the reader never has to
infer it. Class (b) functionals ("small extra state": `--markov`
self-transition counts, `--yinyang` running-balance *excursion*, prefix
level-cover masks) are **not** in v1 — each multiplies the state space by a
factor K and breaks the byte-identical f-geometry mirroring, and is a separate,
sized item.

**Scope: v1 is in-memory only (n ≤ 22).** An out-of-core f ladder is refused
with an explanatory error rather than silently mishandled. The streaming,
eviction-resumable OOC extremal builder is the full-31 enabler and is a
separate, unbuilt item, so **full-31 is not reachable from this subcommand**;
TR-12 §7 independently rules Q5 wave 3, deferred and not budgeted. *(2026-10-01, Q-326 item 7: this is recorded as a permanent scope limit. `--kc-extremal` has no n=31 path and none is planned; the refusal above is the intended behaviour, not a gap awaiting a fix. Any n=31 extremal value would have to come from a separately reviewed instrument.)*

`--kc-witness` runs the greedy descent and emits the witness in the standard
`entry,exit,…` form. `KC_EXTREMAL_WITNESS=VERIFIED` requires **all three** of:
the descent produced a walk; `kc_member` accepts it; and a **straight-line
evaluator that never touches the DP** re-evaluates `Phi` on it to exactly
`extreme_value`. Anything less is `=FAILED`, `KC_EXTREMAL=FAIL`, exit 1.
TR-12 §Q5 additionally requires the witness to be re-checked in `solve.py` —
that is a **run-harness obligation**, not something a second evaluator inside
the same binary can discharge, and no Q5 number should ship without it.

`--kc-json OUT.json` writes a `roae-kc-extremal-certificate` object carrying
the same fields plus the ladder identity (`n`, `start_exit`, `N_total`, `pl_hash`,
`pairs` and `b0` — the pair list in `pl` order and the C5 budget, added 2026-10-01 (Q-905) so
`solve.py` can bind the witness to the universe rather than to any canonical pairs —
`fdir`, `gdir`, `engine_git`, `engine_source_sha`) and `null_vs_g`, the
`--kc-gdir` cross-gate's verdict (`"CONSISTENT"`, `"INCONSISTENT"`, or `null`
when no `--kc-gdir` was given or the functional was refused). Output is a
certificate, not a proof. `solve.py --kc-x-recheck` refuses a certificate with
no `start_exit` (`FAIL-no-start-exit`), a `start_exit` other than the G-fixed
`0` or `63` (`FAIL-bad-start-exit`), a `null_vs_g` of `"INCONSISTENT"`
(`FAIL-null-vs-g`), and a non-null `gdir` with no `null_vs_g` (`FAIL-no-null-vs-g`).
Until 2026-09-24 the cross-gate's verdict was on stdout only, so a certificate
written after `KC_EXTREMAL_NULL_VS_G=INCONSISTENT` looked like a passing one
(Q-771).

Verdict tokens: `KC_EXTREMAL_INVARIANT=yes|no`, `KC_EXTREMAL_WITNESS=VERIFIED|
FAILED|NOT-REQUESTED` (`NOT-REQUESTED` without `--kc-witness`; *(2026-11-14, Codex final review F12-024#12: it was missing here)*), `KC_EXTREMAL_NULL_VS_G=CONSISTENT|INCONSISTENT` (with `--kc-gdir`),
`KC_EXTREMAL_LIST=OK` (list mode) and `KC_EXTREMAL=OK|FAIL`. Exit **0** / **1**
(gate failure or refused functional) / **2** (usage, unknown functional, bad
direction, `--kc-c3-max`, or an out-of-core ladder).
With `--kc-json` there is one more, `KC_EXTREMAL_CERT=WRITTEN|FAILED`
(`solve.c:38269`, `solve.c:38353`): `WRITTEN` means the certificate file is on disk and was
closed cleanly; `FAILED` means it could not be opened, written or closed — the partial file is
removed, and the run is forced to `KC_EXTREMAL=FAIL`, exit **2**, because the artifact that was
asked for does not exist. Until 2026-09-08 an unwritable `--kc-json` still exited 0 with
`KC_EXTREMAL=OK` (KCQ03 #3). The token is also printed on the refused-functional path, so a
`--kc-json` requested for a non-invariant functional still says whether its (valueless)
certificate was written.

`--kc-extremal-selftest` is the reduced-n gate: it builds n=9 f and g ladders
in a scratch dir and cross-checks the DP against exhaustive brute force over
all 26,112 walks. **K1** pins `X(s) == NULL <=> g(s) == 0` over every stored
state of every layer in both directions, plus the byte-identical f-geometry
mirror and the biased-range assert; **K2** checks the C5-forced known answers
against the budget table with no brute force at all; **K3** requires the DP's
`extreme_value` to equal the brute extremum for every invariant functional in
both directions; **K4** requires the witness to be a member re-evaluating to
that value; **K5** requires at least one brute walk to attain it (which is what
catches a witness that is extremal by luck on a wrong DP); **K6** requires the
non-invariant control to be refused with no value emitted; **K6b** pins the
invariance gate's *coverage* — the gate records a per-`g` verdict for every
frame map it visits into a vector the selftest pre-fills with a not-visited
sentinel, so a scan that stops at 23 of the 24 maps fails the row, and each
verdict is compared against one recomputed from `el[g].hmap` and the reference
weights (K6 alone could not see this: every registry row's first counterexample
is at `g <= 1`); **K7** records, as
evidence rather than as a pass/fail row, what the forced quotient DP returns
for that control versus brute; **K8** requires max and min to bracket all
26,112 values; **K9** checks the `yangcount`/`entryyang` complementarity and
that `yangcount` is genuinely non-constant; **K10**–**K12** exercise the argv
surface, the certificate JSON, `list`, and the refusals — **K10** runs *both*
directions and **pins the number**: the whole `extreme_value` /
`constant_on_space` / `opposite_extreme` line, the `witness_value` line, and
the certificate's `direction`, `extreme_value` and `witness_value` are matched
against the brute extrema computed in-process, so a run that prints the
minimum under `max` with every token green now fails. It prints one
`PASS`/`FAIL` line per gate and ends with `KC_EXTREMAL_SELFTEST=PASS|FAIL`;
exit **0** / **1**. It runs in about a second, is argv-dispatched only, and is
**never** reached from `--selftest` (whose output is sha-pinned).

**Keys of that certificate that are not simply the printed values repeated:**

| key | what it means |
|---|---|
| `functional_class` | the registry's own class label for the functional — `edge-additive` for every v1 row, `edge-additive (alias of dclass:1)` for `graycode`, and `edge-additive` for `posyang0` too: `NON-INVARIANT (negative control)` is that row's separate *expectation* field, not its class, and the certificate writes the class. *(2026-11-04, CX-36N-B, Codex final review F12-024#14: this gave `posyang0` the class `NON-INVARIANT (negative control)`.)* It records **which DP the value came from**, and v1 supports only the edge-additive one: a class-(b) functional would need extra state and is not in this registry |
| `g_invariant` | the verdict of the pre-DP brute-force check described above, over all 24 frame maps × 64 last × 64 entry × n steps. `false` and the tool emits **no value at all** and exits 1, so a certificate carrying an `extreme_value` always carries `g_invariant: true` beside it — the keys `extreme_value`, `constant_on_space` and the whole witness block are written only inside the `true` branch |
| `witness_value` | Φ re-evaluated on the emitted witness walk by a **straight-line evaluator that never touches the DP**. It is a second, independent measurement of the same quantity, which is why it is published separately from `extreme_value` rather than assumed equal to it |
| `witness_member` | `kc_member` accepting the witness walk — i.e. the greedy descent produced something that really is in the space, not merely something the ladder can score |
| `witness_verified` | the conjunction, and the only one of the three a reader should quote: `witness_member` **and** `witness_value == extreme_value`. Anything less makes it `false`, and the run reports `KC_EXTREMAL_WITNESS=FAILED`, `KC_EXTREMAL=FAIL`, exit 1 |
| `witness_status` | the same verdict as a **string**, so a reader grepping the file needs no boolean arithmetic: `VERIFIED` (`witness_verified` is `true`), `FAILED` (a witness was requested and did not verify — or, with `--kc-witness` given, the descent produced no walk at all), or `NOT-REQUESTED` (no `--kc-witness`; `witness` is then the literal `null`, written explicitly so a certificate that never had a witness cannot be read as one whose witness was elided — KCQ03 #2). Written at `solve.c:38127-38133`; `VERIFIED` is only ever emitted from the have-witness branch |
| `pairs`, `b0` | the ladder's pair universe and its C5 boundary budget (Q-905, 2026-10-01): `pairs[i]` is `[pa, pb]` for subset index `i` in `pl` order, in King Wen orientation (pair `p` is `(KW[2p], KW[2p+1])`), and `b0` is the per-class budget over the classes 1,2,3,4,6 — the same two things the ladder manifest's `pl=` and `b0=` lines carry. `pl_hash` alone named the universe but gave `solve.py` nothing to recompute it from, so `--kc-x-recheck` accepted a witness over the wrong pairs or across a forbidden boundary; it now recomputes `pl_hash` from `pairs`, re-derives `b0`, and refuses a witness outside either before evaluating Φ (`FAIL-witness-outside-universe`, `FAIL-witness-outside-budget`; see SOLVE_PY_CLI.md) |
| `two_language_obligation` | a standing, unconditional obligation written into every certificate: *the witness must be re-evaluated in `solve.py` by the run harness before any Q5 number ships*. A second evaluator inside the same binary cannot discharge it — it shares the binary's assumptions — so this key is the artifact's own statement that it is not yet sufficient for publication |

### --kc-dead-census

```
solve --kc-dead-census FDIR GDIR|- [--kc-layers A B] [--kc-out OUT.tsv]
                              [--kc-local-max R] [--kc-ooc] [--kc-cache-mb MB]
solve --kc-dead-census-selftest
```

Atlas query **7** — *which constraint kills?* — of the 2026-09-21 atlas generation
pass. The atlas's `rid_mass` and `digits` tables carry **live** walk mass only, and its
`counts` table carries the dead f-mass per layer without a residual axis, so the
question cannot be answered from the atlas. This subcommand answers it from the
ladders in one **same-layer streaming pass** per layer (the `--kc-g-check` pattern:
one sequential read of the f and g entry lists, a two-pointer merge on the key-sorted
spans, no random access), so the late layers a full-31 census needs stream at
decompression speed.

A stored f-state `s = (k, cm, lastc, rid)` is **dead** (doomed) when `f(s) > 0` and
`g(s) == 0`: some prefix reaches it, no completion leaves it. An f entry with no g
entry reads `g == 0`, as does an explicit zero; both are counted (`g_absent`,
`g_zero`). For every dead state the census records its **local** situation, which
needs no lookup:

| column | meaning |
|---|---|
| `layer` | the transition layer *k* (a dead state at *k* has *k* pairs placed) |
| `kill` | `C2` — every candidate successor is a distance-5 entry (the C2 prune); `C5` — every candidate is C2- or C5-blocked with **no** C2 among them; `MIXED` — both C2- and C5-blocked candidates, nothing admissible; `DEEP` — at least one **admissible** candidate, every one of which is itself dead (`g(s) = Σ g(s∘c) = 0`): the death is decided further down |
| `c5_classes` | the classes among the C5-blocked candidates (`d1+d3`, or `-`) |
| `exhausted` | the classes whose residual digit sits **at** its budget `b0[d]` (literal: a zero-budget class reads exhausted from layer 0, which is why the n=9 fixture shows `d3+d6` everywhere; at n=31 every budget is positive) |
| `states` | canonical dead states in the cell (Σ over a layer = the atlas's `st_dead`) |
| `prefixes` | orbit-weighted f-mass `f(s)·orbit(cm)` = raw doomed prefixes at those states (Σ = `st_dead_fmass`) |
| `c2_blocked`, `c5_blocked`, `admissible` | the candidate-successor counts, weighted the same way (blocked **edges** per prefix, summed) |

The `#L` rows give per-layer totals — `dead_states`, `dead_prefixes`, `live_states`,
`live_prefixes`, `fmass`, `fresh_dead_prefixes` — and the `#range-*` rows the totals
over the requested range by kill type and by C5 class. **Fresh deaths** are exact from
two same-layer passes, no `k+1` lookup: every admissible extension of a dead prefix is
dead and every prefix has one parent, so
`fresh(k) = dead_prefixes(k) − Σ_{dead s at k−1} f(s)·orbit(cm)·admissible(s)`; the
column reads `-` when layer *k−1* is outside the range. `--kc-layers A B` is the
half-open range `[A, B) ⊆ [0, n)` (default all); `--kc-out` writes the same table to a
file, verdict tokens appended, and a failed run leaves no file.

**The g-free shortcut, proved and gated rather than assumed.** Row 7 of the
generation pass conjectured that at `k ≥ 27` the census "may be computable from the f
layer plus the local predicate, no g needed". It is, exactly: `g(s)` is the number of
completions of *s* under the same transition rule the brute DFS uses (Stage-G gate
GA4), so `g(s) > 0` iff an exhaustive search over the remaining `n−k` pairs reaches a
leaf. With `GDIR` given as `-` the census decides liveness by that search
(`kc_dead_alive_local`) and **refuses** any layer with more than `R` remaining pairs
(`--kc-local-max`, default 5: at most `5!·2⁵ = 3840` leaves per state). The selftest
requires the g-ladder census and the g-free census to agree **cell for cell** on every
layer both can serve, and the atlas-query run script cross-checks the two on the real
n=31 ladders at layers 27–30.

Output ends with `#provenance`, `KC_DEAD_CENSUS_IDENTITY=OK|FAIL` (the identity
`dead + live == fmass` at every layer) and `KC_DEAD_CENSUS=OK|FAIL`; a refused g-free layer
prints `KC_DEAD_CENSUS_IDENTITY=NOT-REACHED` and `KC_DEAD_CENSUS=REFUSED` instead (until
2026-11-01, FV2-E1, it printed `FAIL` twice and exited 1). Exit **0** ok /
**1** a failed identity or an f/g mask-list mismatch / **2** usage, ladder-open, a bad
range, or a refused g-free layer. Unknown options are rejected, never ignored.

`--kc-dead-census-selftest` is the reduced-n gate: it builds n=9 f and g ladders in a
scratch directory and checks the g-ladder census, **cell for cell**, against an
**independent** forward brute force over the whole prefix tree — one that decides death
by its own subtree leaf count and computes `exhausted`/`kill` from an explicit
per-class step histogram (no `rid` decoding, no ladder): D1 prefixes per cell, D2
distinct canonical states per cell, D3 fresh deaths per layer against the brute
"dead child of a live parent" count, D4 the g-free census against the g-ladder census
on every layer with ≤ 5 remaining pairs (and refusal beyond), D5 the identity at every
layer, D6 an argv leg that calls `kc_dead_census_main` directly (not the dispatcher). Two negatives prove the comparator
has power: N1 a corrupted census cell **is** caught; N2 a brute tally keyed **wrongly**
(exhausted at `b0−1`) is **rejected**. A planted source mutant with that wrong key
turns D1 red (measured 2026-09-24). Ends with `KC_DEAD_CENSUS_SELFTEST=PASS|FAIL`; exit
**0** / **1**; well under a second; argv-dispatched only and **never** reached from
`--selftest`.

### --kc-witness-walks

```
solve --kc-witness-walks FDIR GDIR ATLAS.json [--kc-out OUT.tsv]
                                [--kc-ooc] [--kc-cache-mb MB]
solve --kc-witness-walks-selftest
```

Atlas query **9** — *what do the most- and least-crowded corridors look like as
walks?* The atlas's L4 `extrema` table names, per transition layer *k* and distance
class *d*, the max-`w` and min-nonzero-`w` **transition** under the pinned total order
(`kc_h_ext_better`): a source state `(k, cm, lastc, rid)`, the pair `q` placed with
orientation `o`, and `w = f(src)·g(dst)`, the number of walks crossing that transition.
The witness is a state plus a step; the walks are not in the atlas. This realises
**one** walk per witness — **backward** through f exactly as `kc_enum_rec` descends
(the first predecessor whose `last` is an element of a pair still in the mask, whose
class is spendable, and whose `f > 0`; at most `2(j−1)` lookups per layer), then **the
witness step**, then **forward** through g taking the first admissible successor with
`g > 0` at every step (the first completion; at most `2(n−j)` lookups per layer).

Each walk is then **checked, not trusted**, and every check is a column: `realised`,
`valid` (`kc_validate`, forward semantics independent of the descent), `through` (its
layer-*k* state equals the witness **and** `E[k]` is the witness's exit), `f_ok`,
`g_ok`, `w_ok` (`f(src)`, `g(dst)` and their product re-looked-up and equal to the
atlas's `x_fv` / `x_gv` / `x_w`); a failing row fails the run. The witness fields are
read from the atlas JSON in place with the `kcj_*` reader `--kc-scan-merge` uses (each
layer row holds exactly one `"extrema"` block, in layer order; a `--kc-layers` chunk
is read over the half-open `[k_lo, k_hi)` its header declares — until 2026-11-01, FV2-E1, the
reader demanded every layer and refused a chunk as malformed, while this sentence said it worked). Duplicates are realised, not merged: one transition can be the witness of
several `(class, max|min)` cells, and each row names its own cell. The walk column is
the `e,x,…` form `--kc-profile` and `--check-arrangement` accept (prefix `63,0,` for the
latter).

Output ends with `#provenance`, `KC_WITNESS_WALKS_N=<rows>`,
`KC_WITNESS_WALKS_OK=<rows passing every check>` and `KC_WITNESS_WALKS=OK|FAIL`; with
`--kc-out` the same table plus tokens goes to a file, removed on FAIL. Exit **0** /
**1** any failing row / **2** usage, ladder-open or a malformed atlas. This is a
certificate about the ladders, not a claim about the corridors: TR-12 §9 already rules
that a minimum-mass corridor "distinguishes nothing by itself", and nothing here reopens
that.

`--kc-witness-walks-selftest` is the reduced-n gate: it builds n=9 f and g ladders and
a real atlas through `--kc-scan`'s own driver, then W0 the witness count equals an
independent count of `x_w` fields in the file, W1 every realised walk validates, W2
every one is a member of the exhaustive brute enumeration of all 26,112 walks, W3 every
one passes through its witness state **and** takes the witness step, W4 `f`, `g`, `w`
agree with the atlas, W5 an argv leg that calls `kc_witness_walks_main` directly (not the dispatcher) whose row count equals
the witness count. Two negatives: N1 a **valid** walk that deviates at the witness step
(another admissible `g > 0` successor, completed from there) is **rejected** with
`through=0`; N2 a corrupted walk (a repeated exit) is rejected as invalid. A planted
source mutant that realises through the flipped orientation turns W3 red (measured
2026-09-24). Ends with `KC_WITNESS_WALKS_SELFTEST=PASS|FAIL`; exit **0** / **1**;
under a second; argv-dispatched only and **never** reached from `--selftest`.

### --merge

```
solve --merge
```

Scans CWD for `sub_*.bin` shard files (depth-2 or depth-3 naming
`sub_P1_O1_P2_O2[_P3_O3].bin`), reads them all, sorts globally,
deduplicates by canonical form, and writes
`solutions.bin` + `solutions.sha256` + `solutions.meta.json`. *(2026-11-03, FV2-E2, from Codex's fix-verification round: D1447 (F04-003#3, F04-008#23): with no checkpoint file the merge still cross-checks `shard_manifest.txt`, so a listed shard that is absent is refused (`MERGE_SHARD=MISSING`, exit 20). D1449 (F04-008#25): a manifest line that is not `sub_*.bin<TAB>…` is refused (`MERGE_MANIFEST=MALFORMED`, exit 20), and a manifest listing no shard in a directory holding `sub_*` files is refused (`MERGE_MANIFEST=EMPTY`). D1448 (F04-008#24): a `BUDGETED` line without a budget field no longer finishes an `INTERRUPTED` cell in the merge gate (the resume loader's rule). D1440 (F04-008#8): a shard name of 64 bytes or more is refused by name (`MERGE_SHARD=NAME-TOO-LONG`, exit 20). D1441 (F12-007#14): the in-memory disk preflight compares bytes, so free space under 1 GiB no longer skips it. D1429 (F04-003#18): the optional post-merge `--analyze` writes `solutions.analytics.txt.tmp` and renames it only on success)*

It takes no arguments: any argument is refused with exit **2** and a `MERGE_ARGS=REFUSED` line, and nothing is read. A directory with no non-empty `sub_*.bin` prints `No sub_*.bin files found.` and exits **1**. By default uses in-memory merge when the records need at most 80 % of physical RAM; otherwise it sorts
externally in `SOLVE_TEMP_DIR` (the current directory when unset). External sort writes
chunks named `temp_sorted_*.bin` to the temp dir and merges them
into the final solutions.bin. The output is written to `solutions.bin.tmp`, checked, and renamed to `solutions.bin`. A merge that fails while the temp file is written or checked leaves an earlier `solutions.bin` and its sidecars as they were, removes the temp file and prints `MERGE_OUTPUT=WRITE_FAILED`. The old `solutions.sha256` and `solutions.meta.json` are removed just before the rename; if one of them cannot be removed the merge stops there with the same line, the earlier `solutions.bin` stays, and a sidecar already removed stays removed. A merge over an existing `solutions.bin` needs room for both files until the rename. This holds for the in-memory and the external merge and for the merge at the end of an enumeration, and the `--branch` output `solutions_<p1>_<o1>.bin` is written the same way.

`SOLVE_TEMP_DIR` should point to a directory with at least **1.5× the sum of
the input shard bytes** of free space — that is the quantity the pre-merge
pre-flight actually measures (`for (i…) in_bytes += sb.st_size`, then
`need = in_bytes * 1.5` against `statvfs`, solve.c:11620-11629), and it
matches the `SOLVE_SKIP_TEMP_SPACE_CHECK` row in the environment table below.
*(Corrected 2026-09-01: this rule was previously stated against the expected
*output* size. Input bytes exceed output bytes by the dedup ratio — several-fold at canonical
scale — so the old rule under-provisions and the merge aborts before starting.)*

Skip files matching `*.tmp` (in-progress writes). Refuses to run
if any sub_*.bin file size is not a multiple of 32 bytes
(SOL_RECORD_SIZE). ⚠ *(Added 2026-09-26, Q-840: at startup it prints one stderr line comparing the directory's `build.sha` with its own digest: `MERGE_BUILD_SHA=MATCH`, `=MISMATCH` (followed by a WARN naming both), `=ABSENT` or `=UNKNOWN`. A mismatch is a warning, not a refusal. The shards' builds and the merging build are both recorded in `solutions.provenance.json`. `--merge` never writes `build.sha`.)* ⚠ *(2026-09-26, Q-848: a fifth verdict, `MERGE_BUILD_SHA=MALFORMED`, followed by a WARN saying why, when `build.sha` is present but not exactly 64 lowercase hex; the merge proceeds and leaves it untouched, and `merge_dir_build_sha256` is empty. `=ABSENT` now means no `build.sha` or an empty or whitespace-only one; before this date it also covered a token under 64 characters, while a longer token was cut to 64 characters and compared.)* ⚠ *(Q-875, 2026-09-27: a `sub_*.bin` that exists but cannot be read, or whose logical size cannot be read (for example a gz file under 4 bytes), was skipped in silence by the scan and the merge wrote a sha over fewer shards with exit 0. It is now `ERROR: merge input … exists but cannot be read or sized` plus `MERGE_SHARD=UNREADABLE` and exit 20, in `--merge` and in the end-of-enumeration merge alike; a shard that becomes unreadable between the scan and the external sort's Phase 1 gets the same `MERGE_SHARD=UNREADABLE` line and exit 1 (before this date the external sort skipped it and its completeness check failed the run without naming the file). An empty (0-byte) shard is still skipped. A `sub_*.bin.provenance.json` that exists but cannot be opened, is empty, is over 2 MiB or reads short is named by `MERGE_PROVENANCE_SIDECAR=UNREADABLE` or `=UNUSABLE`, counted in `solutions.provenance.json` as `sidecars_unusable`, and the run ends with `MERGE_PROVENANCE=INCOMPLETE` and exit 2 after writing every output; `solutions.bin` and its sha are unaffected. Before this date such a sidecar was skipped in silence.)* *(2026-09-27, Q-881 and Q-317 (4): after its shard scan and before it reads a record, `--merge` reads `checkpoint.txt` and every `checkpoint_t<N>.txt` in CWD, the files a resume reads, and refuses: when `enum_incomplete.txt` is present, the enumeration there has not finished (stopped, evicted, crashed or still running); when a sub-branch has an `INTERRUPTED` line at budget B and no `EXHAUSTED`/`COMPLETE` line and no `BUDGETED` line at B or above (budget 0 is uncapped, so only `EXHAUSTED` covers it), the run was stopped by an earlier binary and never resumed. Either prints `ERROR:` lines naming the file or up to 10 sub-branches and a whole line `MERGE_INPUT=INCOMPLETE`, and exits **35**. A line that claims N > 0 solutions for a shard that is absent, or that holds fewer than N records (an empty file included), prints `ERROR:` lines naming up to 10 shards and `MERGE_SHARD=MISSING` (any absent) or `MERGE_SHARD=SHORT`, and exits 20. Nothing is written in either case. A merge that passes prints `Checkpoint cross-ref: E EXHAUSTED, B BUDGETED, 0 INTERRUPTED sub-branch(es) …` and writes the same bytes as before; with no checkpoint file it says so and proceeds. The end-of-enumeration merge runs the same check; it used to read only `checkpoint.txt`, which a current run leaves empty, and had no arm for an absent shard. Before this, `--merge` over a SIGTERM-stopped run's directory exited 0 with a partial `solutions.bin`. `SOLVE_MERGE_ALLOW_INCOMPLETE=1` is the override for the two `MERGE_INPUT=INCOMPLETE` cases only: the merge goes ahead with `WARNING:` lines in place of the `ERROR:` lines and a whole line `MERGE_INPUT=INCOMPLETE_ALLOWED`, for DEVELOPMENT.md's "run N minutes, take what we got" exploratory `time_limit` runs; what it writes is a partial set, never a reproducible result. An absent or short shard has no override.)* *(2026-09-30, Q-910: under `SOLVE_MEMORY_FLUSH_COUNT` a parallel `--sub-branch` run moves its records into `sub_flush_chunk_*.bin` before it writes its checkpoint line, and that line claims 0 solutions, so the absent-or-short check has no count to compare for it. When the directory holds any `sub_flush_chunk_*` file, the merge prints a `NOTE:` saying that check is skipped for those records, not passed; nothing else changes.)* *(2026-09-27, Q-881 follow-up, lane HAJ: the override never applies at canonical scale. With `SOLVE_MERGE_ALLOW_INCOMPLETE=1`, an enumeration whose node budget is at or above 1T (1,000,000,000,000 nodes), or that has neither a node budget nor a time limit, stops at startup with an `ERROR:` line naming the variable, a whole line `MERGE_OVERRIDE=REFUSED` and exit **35**, before its workers start. The budget is `SOLVE_NODE_LIMIT`, or `SOLVE_PER_SUB_BRANCH_LIMIT` times the number of sub-branches when that is larger. The run writes the budget and its time limit into `enum_incomplete.txt` (`run_node_budget=`, `time_limit_seconds=`). A merge that would use the override reads them from there, or failing that `node_limit=` from `resume_contract.txt` when `per_sub_branch_limit=` is 0. It refuses with `MERGE_OVERRIDE=REFUSED`, `MERGE_INPUT=INCOMPLETE` and exit **35** when the budget is at or above 1T, or when the run had no node budget and no time limit, or when neither file gives the budget (a marker written before this change, or a directory with no marker and no usable `resume_contract.txt`). A time-limited run with no node budget, the documented use, still merges as before.)* *(2026-10-01, Q-888 (3), lane B31: the merge gate also reads `shard_manifest.txt`, which the full enumeration writes after its startup promotion and again after its worker join, and refuses with exit 20 and `MERGE_SHARD=MISSING` when a shard it lists is absent and no checkpoint line claims that shard. Before this, a shard whose line was lost (a promoted line, for example) could be deleted and the merge exited 0 without its records. The check is presence only. When the directory has no manifest (a `--branch` or `--sub-branch` directory, or a run under `SOLVE_SKIP_AUTO_MANIFEST=1`) the merge prints a `NOTE:` that the check is skipped, not passed; an unreadable manifest is refused. A merge that passes prints `Shard manifest cross-ref: all N shard(s) listed in shard_manifest.txt are present`.)* *(2026-10-02, Q-888 (4), batch 33: a legacy promoted partial is now refused by name and cleared by a relaunch. A directory that a binary older than CX-235 (2026-09-27) stopped, relaunched and finished, where the relaunch promoted the stopped cell's partial shard, carries an `INTERRUPTED` line for that cell and a `[v3.1 promoted]` `BUDGETED` line at the same budget, and no thread-written line that finishes it; until this date the gate read that pair as a cell finished at that budget and merged the directory with exit 0. A finished cell whose own checkpoint line was lost before promotion leaves the same pair, and nothing on disk tells the two apart: the shard is whole in both (the rename is atomic), the sidecar matches in both, and the promoted line is the same in both. The promoted line's count equals the `INTERRUPTED` line's count in the partial case, but a re-walk that found nothing new after the stop leaves the same equality and a second stop whose line was lost leaves a larger count, so the counts are not used in either direction. The gate now refuses the signature itself: a sub-branch with an `INTERRUPTED` line that no thread-written `EXHAUSTED`/`COMPLETE`/`BUDGETED` line finishes and that only a `[v3.1 promoted]` line covers prints `ERROR:` lines naming up to 10 shards and a whole line `MERGE_INPUT=LEGACY_PROMOTED_SUSPECT`, and exits **35**; nothing is written. `SOLVE_MERGE_ALLOW_INCOMPLETE=1` treats it exactly as it treats an `INTERRUPTED` cell (`WARNING:` lines, `MERGE_INPUT=INCOMPLETE_ALLOWED`, with lane HAJ's canonical-scale refusal in front of it). It is cleared by relaunching the same enumeration command in that directory: a current binary does not treat such a cell as done (the promoted line is ignored for skip purposes, with a `WARN` naming the shard), promotion refuses the shard (Q-619 #2), the cell is walked again from its start at the current budget, its flush replaces the shard and its own line finishes the pair, after which the merge passes and writes the bytes an uninterrupted run writes. A cell with a promoted line and no `INTERRUPTED` line (a finished shard whose line was never written, the common eviction case) is accepted by both arms as before, and a finished directory is unchanged. The cost of a false positive is one cell walked again; the cost of the old acceptance was a shard short of records inside a merge that exited 0. A current binary never writes the pair for a stopped cell: a flush made after a stop writes no `.budget` sidecar, and promotion refuses a shard whose cell has an unfinished `INTERRUPTED` line (Q-619 #2); the exposure is directories written by a binary older than CX-235. `BUDGET_EXHAUSTED` still counts a promoted line as `BUDGETED` cover.)* *(2026-10-03, Q-941, batch 36, the item CX-264 part 7 listed for a decision: a `Sub-branch` line in `checkpoint.txt` or a `checkpoint_t<N>.txt` that names a cell but whose status, the word after `Sub-branch `, is not `EXHAUSTED`, `BUDGETED`, `COMPLETE` or `INTERRUPTED` is refused. The gate prints an `ERROR:` naming the file, the cell and the status word, then `ERROR: … refusing to merge: a checkpoint line's status is one no writer emits …` and a whole line `MERGE_INPUT=UNRECOGNIZED_STATUS`, and exits **20**, the code of the absent-or-short shard refusals; nothing is written. `SOLVE_MERGE_ALLOW_INCOMPLETE=1` does not apply: the override merges a set known to be partial, and this is a set whose record cannot be read. Until this date the gate searched a line for `INTERRUPTED`, then `BUDGETED`, and counted any other line as `EXHAUSTED`, so a damaged or foreign line marked its cell done; the resume loader has refused such a line since CX-264 (A11R #7), and the two now classify by one list. The remedy is to inspect the file and repair or remove the line by hand: a relaunch does not clear it, because the resume ignores the line with a `WARNING` and walks the cell again, but the line stays and the gate reads every line. `--merge-layers` and the end-of-enumeration merge run the same gate. A directory whose every line carries one of the four words merges exactly as before.)*

### --merge-layers

```
solve --merge-layers <run_root>
```

Walks subdirs of `<run_root>` in lexical order ("layers"), and
for each sub-branch tuple produces the LAST layer's shard as the
canonical version (last-writer-wins). Symlinks the winning shards
into `<run_root>/_merged_/` along with a `MANIFEST.txt` recording
provenance, then runs the standard merge in that directory. *(2026-09-26, Q-839 sibling sweep: it takes exactly one argument, the layer root; any further argument is refused with exit 2 and a `MERGE_LAYERS_ARGS=REFUSED` line. Before that it was accepted and silently ignored.)* *(2026-09-27, Q-881: each layer is checked as `--merge` checks CWD, in sort order, before any link is made: a layer holding `enum_incomplete.txt` or an unfinished `INTERRUPTED` sub-branch exits 35 with `MERGE_INPUT=INCOMPLETE`, and a layer whose checkpoint line claims records for an absent or short shard exits 20 with `MERGE_SHARD=MISSING` or `=SHORT`.)* *(2026-11-03, FV2-E2, from Codex's fix-verification round: D1395 (F04-007#6): `MANIFEST.txt` must list every distinct shard; an unreadable merged directory or link now exits 20 with `MERGE_LAYERS_MANIFEST=INCOMPLETE` instead of announcing a short manifest)* With no argument it prints `Usage: solve --merge-layers <root>` on stderr and exits **1**, not 2; nothing is written.

> 🔴 **`<run_root>` must be an ABSOLUTE path.** The symlink target is built as
> `<run_root>/<layer>/<shard>` with `<run_root>` taken verbatim from `argv[2]`
> into `layer_root` (solve.c:40561; the target is assembled at solve.c:40621-40622),
> and the link is created inside `<run_root>/_merged_/`, so a relative root resolves
> relative to `_merged_/` and is therefore dangling. The merge that follows does not skip a
> dangling link: its shard scan refuses a `sub_*.bin` it cannot size or read (`ERROR: merge
> input … exists but cannot be read or sized`,
> `MERGE_SHARD=UNREADABLE`, exit **20**, solve.c:47545), and no `solutions.bin` is written. When two
> layers hold the same shard name the run stops earlier, at the second link (`ERROR: symlink …`, exit 20).
> The identical tree under an absolute root merges normally and writes `solutions.bin`. `realpath()`-ing
> the root inside `solve.c` is an open code change.
> *(Added 2026-09-01.)*

Used when extending an enumeration with deeper-budget runs on a
subset of sub-branches without rewriting earlier layer shards.

Convention: layer dirs are named `<NN>_<scope>_<budget>_<date>/`,
e.g., `01_full_5T_2026_04_29/`, `02_extend_dead_50T_2026_04_30/`.

### --analyze

```
solve --analyze [solutions.bin]
```

Computes statistics across all records of the solutions file: complement-
distance distribution, position-2 marginal distribution, line-
autocorrelation per position, K-N pair-frequency tables,
boundary-uniqueness exhaustive search, and more. *(2026-09-26, Q-839 sibling sweep: it takes at most one argument, the solutions file; any further argument is refused with exit 2 and an `ANALYZE_ARGS=REFUSED` line. Before that it was accepted and silently ignored.)*

Outputs a long human-readable report to stdout. Used during
research to characterize where King Wen sits in the
distribution of that file's records. ⚠ *(Label changed 2026-09-25, Q-830: §[9]'s second list, the ten boundary pairs with the lowest overlap coefficient joint/min(single), printed in descending order, is now headed "lowest-OVERLAP". It was headed "most-INDEPENDENT", which that ratio cannot measure. Analyze logs archived before this date keep the old heading. Only the heading changed; every figure prints as before.)* ⚠ *(Changed 2026-09-26, V3A-134#9: §[25], the per-sub-branch table read from the `checkpoint.txt` beside the input file, kept only the first 4,096 checkpoint lines, dropped `pair3`/`orient3`, gave each depth-3 row the records of its whole depth-2 prefix, and counted a resumed cell once per line. It now prints one row per cell (the later line wins) with that cell's own records in the input file, and says how many lines it replaced or skipped. §[25] and §[27] now also read the per-thread `checkpoint_t<N>.txt` files that workers have written since task #106; before, they read `checkpoint.txt` alone, which on such a run holds only the lines written at startup for promoted shards. Analyze logs archived before this date keep the old table. Also 2026-09-26, Q-331 item 3: §[22]'s line "KW percentile within C1-C5 dataset" now reads "Share of records with cd <= KW's cd (at-or-below CDF, not a null percentile)"; the value is unchanged and is 100% by C3.)*

`-fopenmp` parallelizes the hot loops in this subcommand.

### --show

```
solve --show [N] [--mode first|last|random] [--format kw|binary|glyph|raw]
            [--from FILE] [--from-first M] [--seed S]
```

Visual-inspection sample of solutions.bin records. *(2026-09-26, Q-839 sibling sweep: an argument that is not one of the forms above, such as a bare file name or a flag missing its value, is refused with exit 2 and a `SHOW_ARGS=REFUSED` line. Before that it was silently ignored, so `solve --show FILE` showed `solutions.bin` in the CWD; name a file with `--from FILE`.)* An unknown value for `--mode` or `--format` is a different path: `ERROR: unknown --mode …` / `ERROR: unknown --format …`, exit **1**, no `SHOW_ARGS` line. *(2026-09-26, Q-855: a shown record that is not a valid record is flagged, not hidden. A record byte with reserved bit 0 set used to print exactly like the canonical record, in every format including `raw`, with exit 0; a pair index of 32..63 printed `<decode failed>` with exit 0. Such a record is still printed, with `  <-- RESERVED_BIT_SET: byte B = 0xVV; NOT a valid record` or `  <-- PAIR_INDEX_OUT_OF_RANGE: …` appended to its line, an `ERROR: RESERVED_BIT_SET: PATH record R byte B = 0xVV has reserved bit 0 set; MUST be zero per SOLUTIONS_FORMAT.md; shown for inspection only` (or the `PAIR_INDEX_OUT_OF_RANGE` text) line on stderr, and the run ends with a `SHOW_RECORDS=MALFORMED` line on stdout and exit 20. Bit 0 is checked across the record before its pair indices, as `--verify` does. `--show` is a viewer, so it prints the record rather than refusing it; the exit code is what a script checks. A well-formed record prints exactly as before.)* *(2026-09-27, batch-21 follow-up: a record that cannot be read — a failed `gzseek`, or a short `gzfread`, as when a header declares more records than the file holds or a `.gz` is truncated — was a `[R]: <gzfread truncated>` line on stderr with exit 0. The run now ends with a `SHOW_RECORDS=IO_ERROR` line on stdout and exit 10 (the I/O-error code), and stderr says how many of the records asked for could not be read. It takes precedence over `SHOW_RECORDS=MALFORMED`: the sample is incomplete.)* *(2026-09-27, Q-864, Q-865: N may be given once, before or after the options, and `--mode`, `--format`, `--from`, `--from-first` and `--seed` once each; a second copy is refused with exit 2 and `SHOW_ARGS=REFUSED`, where the last one used to win. N must be 1 or more, M 0 or more and S in 0..4294967295, all whole decimal numbers; `5x` used to show 5 records and `--seed -1` wrapped to 4294967295.)*

Default: first 10 records of `solutions.bin` in CWD, in `kw` format
(King Wen pair numbers like `[1,2] [3,4] ...`).

Modes:
- `first` — first N records (lex-smallest).
- `last` — last N records.
- `random` — N uniform-random records. Use `--from-first M` to
  restrict the random pool to records 0..M-1. Use `--seed S` for
  reproducible random sampling.

Formats:
- `kw` — King Wen hexagram numbers in pairs, e.g., `[1,2] [3,4]`.
- `binary` — 6-bit line patterns: `111111 000000 | 010001 100010 | …`.
- `glyph` — Unicode hexagram glyphs (U+4DC0..U+4DFF), requires
  UTF-8 terminal: `䷀䷁ ䷂䷃ ䷄䷅ …`.
- `raw` — `pair_index/orient` per byte: `0/0 1/0 2/0 …` (debugging).

Record addressing is O(1) index arithmetic (header offset + index ×
`SOL_RECORD_SIZE`), but the seek itself is not. `--show` computes that
offset and calls `gzseek` (`SOL_RECORD_SIZE` stride, solve.c:44656-44657),
and on the **default** artifact — `SOLVE_COMPRESS` defaults to gzip, and a
default-configuration run writes a `solutions.bin` beginning `1f 8b`,
measured — a forward seek decompresses through everything it skips, so seek
cost is O(offset): for `--mode last` on the 102 GB canonical that is
essentially the whole file. The `show_mode` block (solve.c:44624-44629) says
so itself: *"forward seeks decompress through; this is a small-sample
inspection tool, not a hot path"*. For true random access use
`SOLVE_COMPRESS=0` artifacts. *(Corrected 2026-09-01: this paragraph asserted
O(N) and O(1) seek cost in one sentence and named the gz canonical as its O(1) example.)*

Useful for visual-validating C4 (every record's first pair should
print as `[1,2]` / `䷀䷁`) or eyeballing record structure.

### --branch

```
solve --branch <p1> <o1> [time_limit] [threads]
```

Single first-level branch: enumerates only those orderings whose
first non-fixed pair is `(p1, o1)`. The fixed pair-0 (`63→0` at slot 0) per C4 is implicit.

Used for partition-invariant 56-branch reconstruction and for
single-branch deep-walk experiments.

`p1` ∈ {1..31}, `o1` ∈ {0, 1}. With C2 some `(p1, o1)` are
infeasible (transition from hex-0 to first hex of pair `p1` is
hamming-5); 6 of the 62 candidates fail-fast, leaving 56 effective
branches. See `--list-branches`. *(2026-09-27, Q-865 follow-up: `p1` must be a whole decimal number in 0..31 and `o1` 0 or 1, and `time_limit` and `threads` are read as in the default mode; anything else is refused with exit 2 and `BRANCH_ARGS=REFUSED` before anything is written. `atoi` read `1x` as 1 and `abc` as 0. An in-range pair that names no branch, such as 0, still fails later with exit 1.)* *(2026-09-27, lane HR: an argument after `threads`, such as the `9` in `--branch 1 0 0 4 9`, was ignored; it is now refused with exit 2 and `BRANCH_ARGS=REFUSED`, before anything is printed or written.)*

Output: `sub_*.bin` shards in CWD; the merge at the end writes
`solutions_<p1>_<o1>.bin` (with `.sha256`, `.meta.json` and `results_<p1>_<o1>.json`) from every `sub_<p1>_<o1>_*.bin` in CWD, so it equals `./solve --merge` run over those shards. ⚠ *(Corrected 2026-09-25, Q-825: this said the merge produces `solutions.bin`. The file is `solutions_<p1>_<o1>.bin`, and before the Q-825 fix it always held 0 records, because it was built from in-memory tables that every sub-branch flush clears; the shards held the solutions. `tests.py` `TestBranchModeOutputHoldsTheShards` checks it against `--merge`.)* ⚠ *(2026-09-26, Q-844: it now runs the full enumeration's `build.sha` check before it reads `checkpoint.txt`: a first run writes `build.sha`, and a `build.sha` written by a different binary exits **26** unless `SOLVE_ALLOW_BUILD_MISMATCH=1`. Until this date it ran no check, so a resume in a directory another binary had used was not refused. See the exit-26 row.)* *(2026-10-01, Q-888 (1), lane B31: a run stopped by a signal or its time limit writes its partial set to `solutions_<p1>_<o1>.partial.bin`, `.partial.sha256` and `.partial.bin.meta.json`, never to the `.bin`/`.sha256`/`.meta.json` names above (`results_<p1>_<o1>.json` is still written under its final name), prints its report and then a whole line `BRANCH_OUTPUT=PARTIAL`, and exits **36**. Before this it wrote the final names from a partial set and exited 0, so only `"status": "TIMED_OUT"` in `results_<p1>_<o1>.json` told it apart; CX-235's marker already stopped a later `--merge` of such a directory. Relaunch the same command to resume: the run that finishes writes the final names and exits 0. The `.partial` files are left in place. The same applies to the single-threaded `--sub-branch`, which shares this output step.)*

### --sub-branch

```
solve --sub-branch <p1> <o1> <p2> <o2> <p3> <o3> [time_limit] [threads]
```

Depth-3 sub-branch only: enumerates orderings whose first three
non-fixed pair placements are exactly `(p1, o1, p2, o2, p3, o3)`.
Used for targeted exhaustion of single sub-branches at extreme
node budgets (10T, 100T, 1000T). *(2026-09-27, Q-865 follow-up: each `pN` must be a whole decimal number in 0..31 and each `oN` 0 or 1, and `time_limit` and `threads` are read as in the default mode; anything else is refused with exit 2 and `SUB_BRANCH_ARGS=REFUSED` before anything is written. `atoi` read `3.0` as 3 and `x` as 0. Pairs in range that name no sub-branch, such as `p2` equal to `p1`, still fail later with exit 1.)* *(2026-09-27, lane HR: an argument after `threads` was ignored; it is now refused with exit 2 and `SUB_BRANCH_ARGS=REFUSED`, before anything is printed or written.)* With fewer than six positional arguments it prints its usage text on stdout and exits **1**, not 2; nothing is written.

Output: shard files `sub_P1_O1_P2_O2_P3_O3.bin` in CWD; checkpoint
+ DFS state sidecar files for resume. Single-threaded (the default, `[threads]` = 1, or `SOLVE_SUB_BRANCH_PARALLELISM=single`) it also writes `solutions_<p1>_<o1>.bin` holding that one shard's records; with more than one thread (the parallel path) it writes the shard only. ⚠ *(Added 2026-09-25, Q-825: before that day's fix the single-threaded `solutions_<p1>_<o1>.bin` always held 0 records and the report printed `Unique pair orderings: 0`, while the shard held the solutions.)* ⚠ *(2026-09-26, Q-844: it now runs the full enumeration's `build.sha` check after its arguments are validated, so a refused request writes nothing: a first run writes `build.sha`, and a `build.sha` written by a different binary exits **26** unless `SOLVE_ALLOW_BUILD_MISMATCH=1`. Until this date it ran no check, so a resume in a directory another binary had used was not refused. See the exit-26 row.)* ⚠ *(2026-09-27, Q-871: **a budgeted parallel run is not reproducible.** With more than one thread under a global `SOLVE_NODE_LIMIT`, the node total is held within about threads × 65,536 nodes, but each in-flight task is cut wherever its worker stood when the shared counter crossed the budget, and that depends on thread scheduling. So the record set, the record count and the shard sha can differ between two runs of one command, as well as between thread counts; a BUDGETED parallel count is a lower bound on the cell, not a reproducible figure. The shard is written in hash-table slot order (CX-150), so even two runs with the same record set can write different shard bytes: compare sets, or the sorted `--merge` output. A complete (unbudgeted) run walks every task, so its record set does not depend on the thread count; the single-threaded path is byte-identical run to run. `SOLVE_PER_TASK_NODE_LIMIT` without a global budget cuts each task at a fixed node count, so its set is fixed by the inputs, but a task cut at that cap is still counted as completed and the run reports EXHAUSTED (recorded under Q-317, not yet fixed). Until this date the source comments called the parallel output byte-identical to single-threaded, budgeted runs included; that was false.)* *(2026-10-01, Q-888 (2), lane B31: the parallel path now writes `enum_incomplete.txt` just before its workers start and removes it after its shard and checkpoint line, only when it was not stopped, as `--branch` and the default mode do. A stop, a crash or a kill leaves it, and `--merge` refuses the directory. Q-317 (2): a depth-5 task stopped by `SOLVE_PER_TASK_NODE_LIMIT` is now `completed=0` in `per_task_stats.csv`, and a run in which any task was capped writes `BUDGETED`, not `EXHAUSTED`, in its checkpoint line and its `*** Parallel --sub-branch …` line. A resume does not skip a capped task: each worker's task list (`sub_ckpt_task_done<tid>.txt`) records it as not done, so the relaunch walks it again up to the relaunch's cap. A stopped single-threaded run follows `--branch`: `.partial` names, exit 36.)* *(2026-10-02, Q-317 (5), batch 33: the parallel path prints `BUDGET_EXHAUSTED=YES` after `ENUM_RUN` when its node budget or a per-task cap fired in this process, the condition its `BUDGETED` status uses, and `BUDGET_EXHAUSTED=NO` otherwise, stopped or not. It reads no checkpoint file for this. A resume walks a capped task again, so under the same cap it prints `YES` once it reaches one. A resume can print `NO` over tasks an earlier process capped only if it skips them, which needs the per-worker task lists to be absent and `SOLVE_CKPT_ACCEPT_LEGACY=1`; its status line has the same limit. The single-threaded path follows `--branch` and counts its one cell's checkpoint lines. See the default mode's Q-317 (5) note.)*

### --list-branches

```
solve --list-branches
```

Prints the 56 valid first-level `(p1, o1)` branches (those that
don't fail-fast on C2 at the first transition). Each line:
a row of a table headed `Pair Orient  SubBr   Hexagrams (first, second)` (pair index, orientation, sub-branch count, and the pair's two hexagrams in branch order), for example `     1      0     54   (17, 34)  <-- King Wen` (a completed branch also shows `DONE`), after a short build/hash-table preamble and before a closing `Total valid branches: 56 (N completed)` line. When the current directory holds a `solve_output.txt` with a per-branch node summary, the last column is instead `Nodes(prior)` followed by a `Status` column. ⚠ *(Corrected 2026-09-26: this said each line was `p1 o1` with optional commentary; the example row is measured output.)* Useful for scripting `--branch`
loops. It takes no arguments: since 2026-09-26 (Q-839) any argument is refused with exit 2 and a `LIST_BRANCHES_ARGS=REFUSED` line; before that it was accepted and silently ignored, and the enumeration banner (`No time limit — running to completion.` plus its usage block) was printed ahead of the list.

### --c3-min

```
solve --c3-min [SOLUTIONS_BIN]
```

Searches the canonical solution set for the orderings with minimum
total complement distance. Used in the c3-minimum analysis that
established KW sits at the C3 *ceiling* (776), not the floor. `SOLUTIONS_BIN` defaults to `solutions.bin`. *(2026-09-26, Q-845: the code has always read this one optional argument; the synopsis showed none and now shows it. Any further argument is refused with exit 2 and a `C3_MIN_ARGS=REFUSED` line. Before that it was accepted and silently ignored.)* *(2026-11-03, FV2-E2, from Codex's fix-verification round: D1396 (F04-008#9): data after the declared record count is refused (framing mismatch, exit 20), as `--verify` refuses it)*

Prints the whole-line token `C3MIN_SCOPE=FILE` before its results, and that
token is the mode's scope disclaimer in machine-readable form: **every verdict
below it ranges over the records of the file it was given and nothing else.**
A `solutions.bin` is a node-budgeted C1–C5 slice — a lower bound over a
reproducible slice, not the C1+C2 population — so a minimum, a maximum or a
uniqueness observed here is a property of that file, not a theorem. `FILE` is
the only value the token takes today; it exists so that a consumer reading the
output cannot silently promote a file-scoped extremum into a population claim. A file with zero records is refused: `C3MIN=ERROR`, exit 30.

### --c3-dist

```
solve --c3-dist [SOLUTIONS_BIN]
```

`--analyze` fast-path that emits **only** the C3 complement-distance
histogram over the records of the solutions file (sibling of `--c3-min`; the same C3
observable, tabulated across all of the file's records rather than reduced to
the minimum). Runs the analyze reader with the `c3dist_only` flag set, so
it skips the other analyze passes. `SOLUTIONS_BIN` defaults to
`solutions.bin`. Read-only; sha-neutral. *(2026-09-26, Q-839 sibling sweep: it takes at most one argument, the solutions file; any further argument is refused with exit 2 and a `C3_DIST_ARGS=REFUSED` line. Before that it was accepted and silently ignored.)*

### --yield-report

```
solve --yield-report < log
```

Reads a depth-3 enumeration log on stdin and produces a
per-sub-branch yield-clustering report. Identifies dead branches,
dominant branches, and orientation-symmetry patterns. *(2026-09-26, Q-845: it takes no arguments and reads only stdin. An argument, a log file name for instance, is refused with exit 2 and a `YIELD_REPORT_ARGS=REFUSED` line. Before that it was ignored and stdin was read as usual.)* A log with no `Wrote N solutions to sub_*.bin` line, an empty stdin included, prints `ERROR: no 'Wrote N solutions to sub_*.bin' lines found on stdin` on stderr and exits **1**; no report is printed.

### --symmetry-search

```
solve --symmetry-search [--validate-counts]
```

Group-theoretic symmetry hunt across the solution space. Searches
for non-trivial automorphisms of the C1-C5 ordering structure.
It finds the group: of the 720 bit-permutations it enumerates, **48
preserve C1**, and 47 of those act non-trivially on the (pair, orient) space. That is the order-48 group of bit permutations commuting with bit-reversal, which [SYMMETRY_SEARCH.md](SYMMETRY_SEARCH.md) proves is an exact symmetry of C1–C5 (machine-checked in Lean). ⚠ **[CORRECTED 2026-09-25 (Q-700, Codex V3A-054#3) — this read "Has produced negative results to date (no non-trivial group discovered)."** SYMMETRY_SEARCH.md withdrew that negative on 2026-07-02, and this entry was not updated. Executed 2026-09-25 on this tree: `./solve --symmetry-search` prints `C1-preserving: 48 (6.7%)` and `Non-trivial on (pair,orient) space: 47`, and it does not print the "NO non-trivial bit-permutation" branch.]**

`--validate-counts` annotates each candidate symmetry with empirical
yield equality across orientations. *(2026-09-26, Q-845: `--validate-counts` is the only argument it takes. Any other, or any second one, is refused with exit 2 and a `SYMMETRY_SEARCH_ARGS=REFUSED` line. Before that an argument other than `--validate-counts` was silently ignored, so a misspelt `--validate-count` ran phases 1 and 2 alone and exited 0.)* *(2026-10-01, Codex R12b #12: a log with no `Wrote N solutions to sub_*.bin` lines is now an error — a `SYMMETRY_PHASE3=NO_INPUT` line on stderr and exit 1 — and a σ with zero compared pairs is labelled `NO EVIDENCE (0 sigma-pairs compared)` instead of `**CANDIDATE SYMMETRY**`. Before that an empty stdin printed all 47 as candidates and exited 0.)*

### --null-*

```
solve --null-debruijn-exact
solve --null-gray
solve --null-latin
solve --null-latin-col
solve --null-lex
solve --null-historical
solve --null-random [N]
solve --null-pair-constrained [N]
solve --null-latin-explain
solve --null-gray-random [N]
```

Null-model comparisons: how does King Wen rank against various
classes of structured sequences (DeBruijn, Gray code, Latin square
construction, lex-ordered, historical orderings like Mawangdui /
Fu Xi, random pair-constrained, etc.)?

Each variant tests KW's structural metrics against a different
null distribution. Used to qualify "robust" findings (where KW is
extreme against multiple null models) from "constraint-extraction"
findings (where KW appears extreme only against unconstrained
random). *(2026-09-26, Q-845: `--null-random`, `--null-pair-constrained` and `--null-gray-random` take one optional argument, the sample count `N` (default 1000000000), which must be a positive decimal integer. The other seven take none. Anything else is refused with exit 2 and a `NULL_<FAMILY>_ARGS=REFUSED` line, for example `NULL_GRAY_ARGS=REFUSED`. Before that an extra argument was silently ignored, and `N` went through `strtoull` unchecked, so `1e6` ran 1 sample, a word ran 0, and `-5` wrapped to about 1.8 × 10¹⁹ samples, which does not finish.)*

`--null-gray-random` prints the whole-line token `GRAY_SCOPE=INDUCED` ahead of
its rates, and that word is load-bearing. The sampler walks to an unvisited
neighbour at each step, which is a **non-uniform** sampler over *open*
Hamiltonian **paths** in Q₆ — cycle closure is not enforced. Every rate it
reports therefore bounds that sampler's own induced distribution and says
nothing about the uniform ~10²² Hamiltonian-**cycle** (true Gray-code) family.
`INDUCED` is the only value emitted; a run that ever sampled the cycle family
uniformly would need a different one, and until then the token is the standing
refusal to let this null be quoted as the Gray-code null.

### --prove-cascade

```
solve --prove-cascade
```

Cascade determinism. The binary's own banner (`PROOF ATTEMPT`, solve.c:48166) is
`PROOF ATTEMPT (shift-pattern subspace only): position 2 determines positions 3-19`: for each valid branch it
enumerates all 2^17 = 131,072 binary paths across positions 3-19 — at each
position the two candidates being pair *i* (KW) and pair *i-1* (shifted) —
and checks budget feasibility of every path; the cascade is deterministic
iff exactly one survives per branch. Finishes in seconds at small
N; exponential at deeper N. Each config is capped at `PROVE_CONFIG_TIMEOUT` seconds (default 300; `0` = no cap). *(2026-09-26, Q-839 sibling sweep: it takes no arguments, and any argument is refused with exit 2 and a `PROVE_CASCADE_ARGS=REFUSED` line. Before that it was accepted and silently ignored.)* *(2026-09-27, lane HL: a config that hits the cap prints `TIMEOUT (<nodes> nodes in <limit>s). Inconclusive.` with the limit it ran under. The `<limit>` had been a literal 300, so under `PROVE_CONFIG_TIMEOUT=1` every such line still read `in 300s`. The default output is unchanged.)* *(2026-09-27, lane HN, Q-872: each non-KW config is searched once per orientation of the branch pair, and the cap applies to each search. A config now reads `exhausted (<nodes> nodes). Eliminated.` only when every orientation's search ran to completion with no witness. Before, the verdict read a flag reset for each orientation, so orientation 0 hitting the cap and orientation 1 finishing printed `Eliminated` and counted toward `<k> eliminated`. A config with an orientation whose fixed prefix could not be placed now prints `prefix not placed in an orientation (<nodes> nodes). Inconclusive.`; before, a config with no search at all printed the previous config's verdict word. The `Config N/M: searching positions 19-31...` banner now prints once per config, not once per orientation. No published figure used an eliminated count: the 2026-04 survey in `documentation/HISTORY.md` reports only configs FOUND, and a witness is valid whatever the flag said.)* *(2026-09-27, lane HQ, Q-873: (1) positions 3-19 of a config are placed in ONE orientation per pair, the first whose two distances fit the budget, and no other orientation of that prefix is searched, so `Eliminated` covers that placement only. Phase 2 now prints a `Scope (0-based positions):` paragraph saying so before any verdict, a `(<f> found a C3-valid completion, <i> inconclusive; eliminated = for the one prefix orientation placed)` line under the summary, and a closing `THEOREM PROVED FOR THE PLACED ORIENTATIONS ONLY` in place of `THEOREM FULLY PROVED`, whose budget-proved count had been a literal 16. (2) `THEOREM PARTIALLY PROVED: Some non-KW configurations have C3-valid completions` now needs a config that FOUND one; a run whose other configs are only TIMEOUT or prefix-not-placed prints `NOT PROVED: no non-KW configuration was found to have a C3-valid completion` with the inconclusive count. The QED range `positions 20-32` is 1-based and was right; it now also names the 0-based `19-31` that the Phase 2 lines print. (3) The cap is now ONE budget per config across its orientations, as this entry has always said; it was a fresh cap per orientation, so a config could run twice the limit its `TIMEOUT (<nodes> nodes in <limit>s)` line prints. The cap is also tested every 2^20 nodes on a monotonic clock; it was tested every 5e7 nodes against whole-second time, about 1.5 s apart, so under `PROVE_CONFIG_TIMEOUT=1` a config ran about 3 s. The node count on a TIMEOUT line is therefore smaller than before, and a config whose orientations together exceed the cap is now TIMEOUT. The line of a config that stays within its budget is byte-identical.)* *(2026-09-27, lane HV: the Phase 2 heading `Phase 2: Full proof with C3 check (exhaustive search of positions 19-31)` now reads `Phase 2: Placed-orientation search with C3 check (positions 19-31, for one placed prefix orientation per config)`, and the summary `Full proof: <n> configs tested, <k> eliminated` now reads `Placed-orientation search: <n> configs tested, <k> eliminated`, so neither says more than the one placed orientation that was searched. The counts, the verdict lines and the closing message are unchanged.)* *(2026-10-03, Q-317 (Codex A04), batch 36: Phase 1 counted a branch's unique pair sequences in a table of 1,000 rows written under a guard of 131,072, the number of binary paths and not the table's size, so a branch with more than 1,000 unique sequences would have written past the table; Phase 2 re-derived them into a table of 100 rows under a guard of 100, so a branch with more than 100 would have been adjudicated on its first 100 in silence and the closing theorem line was still reachable. A feasible path is a function of its bit pattern, so each phase now keeps a set of 2^17 bits, one per path, and Phase 2's table has 2^17 rows under a guard of 2^17, which cannot be false. The King Wen distribution reaches 18 unique sequences per branch (12 branches), so no run reached either bound, and a run's output is byte-identical: the counts, the verdicts and the closing message are unchanged.)*

### --prove-self-comp

```
solve --prove-self-comp
```

Existence result, not a bound. The binary's own banner is
`PROOF: All self-complementary branches produce valid orderings` (solve.c:47965):
for each self-complementary pair at position 2 it runs a
bounded backtracking search and reports that at least one C1-C5-valid
ordering exists. C3 enters only as a constraint on that walk; nothing here
bounds self-complementary configurations by the C3 ceiling.
*(Corrected 2026-09-01, against the printed banner.)* *(2026-09-26, Q-839 sibling sweep: it takes no arguments, and any argument is refused with exit 2 and a `PROVE_SELF_COMP_ARGS=REFUSED` line. Before that it was accepted and silently ignored.)*

### --prove-shift

```
solve --prove-shift
```

Per-position candidate count, not a distributional invariance. The binary's
own banner is
`PROOF: Positions 3-19 have exactly 2 budget-feasible candidates` (solve.c:48032): at each position 3-19 it tests all 30 unused
pairs and reports how many are budget-feasible.
*(Corrected 2026-09-01, against the printed banner.)* *(2026-09-26, Q-839 sibling sweep: it takes no arguments, and any argument is refused with exit 2 and a `PROVE_SHIFT_ARGS=REFUSED` line. Before that it was accepted and silently ignored.)*

### --regression-test

```
solve --regression-test [budget]        # node budget, default 5600000000000 (5.6T)
```

**Partition-invariance regression, not a recorded-sha matrix.** At a single
budget B (argv[2], a whole decimal integer, as the correction below says; default 5.6T; *2026-11-04, CX-36N-B, Codex final review F12-003#7: this read "`atoll`-parsed"*) it runs one full enumeration
and one 56-first-level-branch reconstruction at B/56 each, merges the second,
and compares the two **freshly produced** hashes
(`strcmp(sha_full, sha_56)`, solve.c:43544). There is no scope list and no baseline from
[CANONICAL_HASHES.md](CANONICAL_HASHES.md) anywhere in the block — the
subcommand's own header comment states the property it checks
(solve.c:43344-43361). Note the practical consequence: it cannot catch a
common-mode regression that moves both paths identically. Exits 50 on a
phase failure and **60** on a sha mismatch ("partition invariance VIOLATED"; this read "50 on any phase failure or sha mismatch" until 2026-10-22, CX-35V-J, Codex F04-007#9). *(2026-09-27, Q-852: it takes at most one argument (the budget); any further argument is refused with exit 2 and a `REGRESSION_TEST_ARGS=REFUSED` line naming the first one, before any enumeration starts. Before that it was accepted and silently ignored.)* *(2026-09-27, Q-865: The budget must be a whole decimal number of 1 or more; anything else, such as `1e6`, is refused with exit 2 and a `REGRESSION_TEST_ARGS=REFUSED` line naming it, before anything runs. Before that `atoll` read it as 0 or as its numeric prefix, so `1e6` ran a budget of 1.)* *(2026-11-03, FV2-E2, from Codex's fix-verification round: D1417 (F04-007#5): the working dirs live under a fresh `regress_XXXXXX` (`dregress_XXXXXX` for `--double-regression-test`) root per invocation, so two runs never remove each other's trees; D1397 (F04-007#4): a PASS needs two 64-hex digests, so a missing hash tool that fails the same way on both sides is a FAIL)* `--regression-test`, `--double-regression-test`, `--selftest`, `--selftest-resume`, `--selftest-resume-d3` and `--validate-canonical` each read this binary's own path from `/proc/self/exe` for their child runs. If that path cannot be read (no `/proc` mounted), each exits **10** before any child run. `--regression-test` and `--double-regression-test` also exit 10 when the path is too long to quote for the shell (`ERROR: the executable path is too long to quote for the shell`), and `--selftest-resume-d3` does the same at a higher limit (`ERROR: --selftest-resume-d3: engine path too long to quote`).

*(Corrected 2026-09-01. The argument is a budget, not a scope name: measured,
`solve --regression-test 100B` parses as **100 nodes** — it does
not resolve `100B` as a scale. ⚠ **[AMENDED 2026-09-02 — this note said it "proceeds", and that half
is false. Measured on a stock build of `main`: `./solve --regression-test 100B` returns **rc 50** and
prints `[regression-test] FAIL: full-enum phase exit=6400`. It parses the budget as 100 nodes and then
FAILS; it does not proceed. Found by the exec-lane sweep, which executes published commands rather
than reading them — this line had been read and corrected once already without being run.]** This section previously described a multi-scope
matrix compared against recorded hashes.)*

### --double-regression-test

```
solve --double-regression-test [budget]   # node budget, per layer
```

Two-path regression: full-enum at depth-3 vs 56-branch
reconstruction at the same per-sub-branch budget, both merged
globally. Both paths must produce byte-identical sha256. Used to
verify the partition invariance theorem at empirical scales. *(2026-09-27, Q-852: it takes at most one argument (the budget); any further argument is refused with exit 2 and a `DOUBLE_REGRESSION_TEST_ARGS=REFUSED` line naming the first one, before any enumeration starts. Before that it was accepted and silently ignored.)* *(2026-09-27, Q-865: The budget must be a whole decimal number of 1 or more; anything else, such as `1e6`, is refused with exit 2 and a `DOUBLE_REGRESSION_TEST_ARGS=REFUSED` line naming it, before anything runs. Before that `atoll` read it as 0 or as its numeric prefix.)*

Reads/writes test artifacts under a base directory taken **only** from
`SOLVE_REGRESS_DIR`; when that is unset the default is `/mnt/work` if it
exists, else `/tmp` (`SOLVE_REGRESS_DIR`, solve.c:43621-43624). The positional argument is a node
**budget**, not a directory — measured, `solve --double-regression-test
/tmp/somedir` prints `budget must be positive` and exits 2.
*(Corrected 2026-09-01.)*

### --emit-shard-manifest

```
solve --emit-shard-manifest [manifest_path]      # default shard_manifest.txt
```

Scans the **current working directory** for `sub_*.bin`, computes each
shard's logical (decompressed) size and sha256, and writes `<filename><TAB><logical_size_bytes><TAB><sha256>`
per line (for a gz-framed shard the size is the decompressed byte count, not the size on disk). There is **no header**: the writer is a single
`LC_ALL=C find … | xargs … printf | sort` pipeline (solve.c:3427-3442) that emits
sorted data lines and nothing else — no manifest version, no build sha, no
emission timestamp. *(Corrected 2026-09-01; measured by running
`--emit-shard-manifest` on a 996-shard tree and reading line 1.)* **Scope (2026-09-26, Q-831):** each sha is of the shard's stream **as written**, which is hash-table slot order, so a manifest pins one run's shards against themselves (its purpose) and is **not** an acceptance test across runs: a run with a different `SOLVE_HASH_LOG2`, or a different table-resize history, writes the same records in a different order. Measured, 3,726 of 3,731 common shards differ between `SOLVE_HASH_LOG2=16` and `22` while every sorted record set matches; compare sorted record sets across runs ([PARTITION_INVARIANCE.md](PARTITION_INVARIANCE.md) §2.1). *(2026-09-27, Q-852: it takes at most one argument (the manifest path); any further argument is refused with exit 2 and a `EMIT_SHARD_MANIFEST_ARGS=REFUSED` line naming the first one, before any shard is read. Before that it was accepted and silently ignored.)*

The optional argument is the manifest's **output path**, not a directory
to walk (`manifest_path`, solve.c:43296). The scan target is hard-coded `.`
(`LC_ALL=C find . -maxdepth 1 -name 'sub_*.bin'`, solve.c:3428), so
`--emit-shard-manifest /data/run42` scans the CWD and writes a *file*
named `/data/run42` — it does not scan `/data/run42` and does not
produce `/data/run42/shard_manifest.txt`. To manifest another directory,
`cd` into it first.

The path is interpolated **unquoted** into the emitting shell pipeline
(`LC_ALL=C sort > %s`, solve.c:3441) and into the `wc -l < manifest_path` count (solve.c:43315), so a path
containing spaces or shell metacharacters is not handled as a literal
filename: measured on this tree, `--emit-shard-manifest 'x;touch
INJECTED_PROOF'` created a file `INJECTED_PROOF`, printed
`mv: missing destination file operand`, and still returned 0. Pass plain
paths. Quoting these interpolations (and refusing metacharacters) is an
open code change.

*(2026-11-01, FV2-E1:)* every regular `sub_*.bin` the scan selects must get its row. A shard
that cannot be read or hashed, or a gz shard whose stream fails `gzip -t`, makes the emit fail
with `SHARD_MANIFEST=INCOMPLETE` and installs nothing (an existing manifest is kept). Until then
the pipeline's status was `sort`'s, so such a shard was left out of an installed manifest, or
hashed short, at rc 0.

Used by the auto-emit gate (default, suppressed via
`SOLVE_SKIP_AUTO_MANIFEST=1`): solve auto-emits a `shard_manifest.txt` at
**two** points only — promotion/startup, after `promote_orphaned_shards`,
and the end of the enumeration, finished or stopped by a signal or the time limit (Q-877, 2026-09-27: it said "clean completion"). Those are the sole call sites of
`auto_emit_shard_manifest_default()` (solve.c:49966 and solve.c:50409); it
does **not** fire on each shard-flush rename, as this paragraph used to say,
so between those two points the manifest can lag the shard set. Operator-invocable for
explicit re-baselining. *(Corrected 2026-09-01.)*

### --verify-shard-manifest

```
solve --verify-shard-manifest [manifest_path]    # default shard_manifest.txt
```

Reads the manifest at `manifest_path` (the argument is the manifest
*file*, not a directory — `manifest_path` at solve.c:43296), re-computes the sha256 of
every shard named in it **relative to the current working directory**,
and reports MISSING / SHRUNK / DIVERGED / EXTRA entries. Exits 22 on any anomaly. A manifest line whose size is not a decimal byte count, or whose sha is not 64 lowercase hex digits, is reported `DIVERGED` with `malformed-manifest-size` / `malformed-manifest-sha` in place of the computed sha *(2026-10-02, batch 34, Codex review A11R #6: a size of `bogus` made `head -c` read nothing and the size comparisons error out on stderr only, so a line carrying the empty-stream sha PASSED with exit 0)*. Run at every canonical-enum *(2026-11-01, FV2-E1: a size of 19 or more digits is malformed too; it overflowed the shell's integer tests, both of which then failed, so the row rested on the sha alone. On a resume the startup auto-verify keeps its advisory exit, but now names each failing shard that carries no `.dfs_state` (`UNEXPLAINED: <shard> ...`) and prints `AUTO_MANIFEST_UNEXPLAINED=<n>`; it used to compare only the failure count with the number of `.dfs_state` files.)*
startup as the auto-verify gate — catches cross-run shard-set
contamination before the new enumeration begins building on top of
ambiguous prior state. *(2026-09-27, Q-852: it takes at most one argument (the manifest path); any further argument is refused with exit 2 and a `VERIFY_SHARD_MANIFEST_ARGS=REFUSED` line naming the first one, before the manifest is read. Before that it was accepted and silently ignored.)* A manifest that cannot be opened is exit **30**, not 22 (`ERROR: cannot open manifest …`), and a missing SHA-256 tool is exit 30 too; both still print the `FAIL - resume path corrupted shards` line, which in those two cases says nothing about the shards.

An unlisted shard (present in the directory but not named in the manifest)
is **fatal**, like MISSING / SHRUNK / DIVERGED: `dir_shards > total` prints
one `UNLISTED: <name>` line per offender and returns 22 (solve.c:3712-3747).
That guard is deliberate — the merge step reads what is *present*, so an
unlisted shard would enter the merged result unverified. Measured on this
tree: dropping one extra `sub_*.bin` into a manifested directory drove
`--verify-shard-manifest` to exit **22**.
*(Corrected 2026-09-01 — this paragraph previously told operators the
condition was survivable and self-healing, which inverts the guard Q-367
added to stop the merge.)*

### --compare-provenance

```
solve --compare-provenance A.json B.json
```

Assert that two `solutions.provenance.json` files are structurally
equivalent — i.e., they were produced by enumerations targeting the
same canonical set, even if via different execution paths
(single-shot vs branch-merged vs extension-merged). Normalizes away
fields that legitimately differ across paths: timestamps, host
fingerprints, merge-invocation metadata, sum_compute_seconds,
campaign_wall_seconds, extensions_observed timestamps. *(2026-09-27, Q-852: it takes exactly two arguments; any further argument is refused with exit 2 and a `COMPARE_PROVENANCE_ARGS=REFUSED` line naming the first one, before either file is read. Before that it was accepted and silently ignored.)*

Must-match fields:
- `solutions_bin_sha256`
- `solutions_bin_record_count`
- `shard_count`
- `shards_by_final_status` (the EXHAUSTED / BUDGETED / INTERRUPTED counts)
- `final_budget_distribution` (the budget → shard-count map)
- `cumulative.total_nodes_explored`
- `cumulative.total_records_emitted`

Exits 0 on PASS and 1 on FAIL, with one `[PASS]` / `[FAIL]` line per field. Exit 1 is also returned, with no per-field lines, when fewer than two files are given (usage line) and when either file cannot be read, is empty or is larger than 16 MiB (`ERROR: cannot read provenance file(s): A=… B=…`). All output is on stderr and there is no `KEY=value` verdict token: gate on the exit code, and read stderr to tell a mismatch from an unreadable file. Used
by Phase G of task #101 (pre-560T PI + extension test) to witness
metadata equivalence end-to-end.

### --kde-score-stream

```
solve --kde-score-stream --fit-file PATH --d N --bandwidth BW --threshold T
```

Streaming Gaussian-KDE log-density evaluator for the joint-density analysis
pipeline. **Both ends are float64 vectors, not `solutions.bin` records:**
`--fit-file PATH` holds the fit points as raw `float64`, `n_fit × d`; stdin
carries the **query** points, `d` float64 values per record
(solve.c:43814-43829). Output is **one aggregate line** —
`<n_below> <n_total>`, the count of queries whose log-density is at or below
`--threshold` and the number scored (`solve.c:43857`) — not a per-record
stream. Driven by `solve.py`; piping a packed 32-byte-record artifact into it
reinterprets record bytes as IEEE doubles. Used by
[DISTRIBUTIONAL_ANALYSIS.md](DISTRIBUTIONAL_ANALYSIS.md). *(2026-09-27, Q-852: every argument is read. An unknown option, or one of the four with no value, is refused with exit 2 and a `KDE_SCORE_STREAM_ARGS=REFUSED` line naming it; before that the loop skipped it, and a value-less option in last place was dropped. `--threshold` is now required like the other three (usage, exit 2): a missing one was read as 0.0.)* *(2026-09-27, Q-864, Q-865: each of the four options may be given once; `--d` must be a whole number in 1..4096, and `--bandwidth` and `--threshold` finite decimals, read whole. A repeat or anything else is refused with exit 2 and `KDE_SCORE_STREAM_ARGS=REFUSED`; `atoi`/`atof` read garbage as 0 or a prefix.)* *(2026-11-03, FV2-E2, from Codex's fix-verification round: D1419 (F04-001#16): a `--bandwidth` outside [1e-100, 1e100] is refused (`KDE_ARGS=REFUSED`, exit 2): there `bw*bw` overflows or underflows a double, which made the normaliser infinite; the arithmetic for an accepted bandwidth is unchanged)*

*(Corrected 2026-09-01: this section previously named the packed record
artifact as the stdin format and a per-record index/score stream as the
output; both ends were wrong.)*

## ENVIRONMENT
*(2026-09-27, lane HE: every numeric `SOLVE_*` variable in the tables below is parsed whole before any work, and a malformed value exits **2** with an `ERROR: environment variable <VAR> must be …` line and a `SOLVE_ENV=REFUSED name=<VAR> value=<v>` line per bad variable. Before, the use sites read them with `atoi`/`atoll`/`atof`, so `SOLVE_NODE_LIMIT=1e12` ran with a limit of 1, `SOLVE_THREADS=abc` fell back to the default and `SOLVE_COMPRESS=true` turned compression off. A 0/1 switch must be exactly `0` or `1`; a count must be decimal digits (no sign, space, `+`, exponent or suffix such as `100M`) inside its range. Values a variable clamps are still accepted and clamped; values it used to ignore in favour of its default (a gzip level outside 1–9, `SOLVE_HASH_LOG2` outside 16–30) are refused. **Unset** means the default, as before; **empty** (`VAR=`) is treated as unset. Presence-only switches (`SOLVE_SKIP_AUTOMERGE`, `SOLVE_CONCENTRATE_BUDGET`), paths, word values and lists are not part of this check.)* *(2026-09-27, lane HAJ: `SOLVE_CONCENTRATE_BUDGET` is no longer presence-only. It must be `0` or `1`, and, unlike the variables in the tables, an empty value is refused, not treated as unset; see its row.)* *(2026-09-27, lane HI: `PROVE_CONFIG_TIMEOUT` is now checked the same way (0 or more), and so are the three word values `SOLVE_MERGE_MODE`, `SOLVE_SUB_BRANCH_PARALLELISM` and `SOLVE_F1_OOC_FORMAT`: an unknown word, which used to fall back to the default without a word, now exits **2** with the same `SOLVE_ENV=REFUSED name=<VAR> value=<v>` line. Their accepted words are listed in their rows; the match is exact and case-sensitive, and empty is unset.)*
### Core (DFS / merge / threading)

| Variable | Default | Effect |
|---|---|---|
| `SOLVE_THREADS` | `nproc` (`sysconf(_SC_NPROCESSORS_ONLN)`; 8 if that fails), then clamped to the sub-branch count and to a hard ceiling of **256** | Number of pthreads for enumeration. ⚠ Row corrected 2026-09-01: this cell previously capped the default at 128. That cap lives only in `manifest_thread_count()` (solve.c:3400-3407), a different function; the enumeration path is solve.c:49424-49431. ⚠ *Range corrected 2026-09-12 (KCP5 transcript sweep): this read `solve.c:3400-3405`, which stops one line SHORT of `if (threads > 128) threads = 128;` at `:3406` — the clamp the sentence exists to cite. The citation gate passed it because `manifest_thread_count` appears at `:3400`, so a candidate matched inside the span while the referent sat outside it.* |
| `SOLVE_DEPTH` | **2** | DFS sub-branch depth: 2 (3,030 sub-branches) or 3 (158,364 sub-branches). The **code** default is 2 ("Default 2 for byte-identical behavior with the canonical 10T baseline", solve.c) — but every d3 canonical needs an explicit `SOLVE_DEPTH=3`; it is sha-determining, so omitting it silently enumerates the d2 partition |
| `SOLVE_NODE_LIMIT` | 0 (no limit) | Total node budget across the enumeration |
| `SOLVE_PER_SUB_BRANCH_LIMIT` | derived | Per-sub-branch node cap; overrides auto-divide of `SOLVE_NODE_LIMIT`. Setting this also suppresses the sub-canonical hard-gate (intended for partition-invariance and within-code-state runs). A run in a directory whose checkpoint lines record a HIGHER per-cell budget keeps those cells as done, so its merge holds the higher budget's records for them; it prints a WARN and `RESUME_BUDGET=STORED_HIGHER cells=<n>`. Use a fresh directory for a run at a lower budget. |
| `SOLVE_PER_TASK_NODE_LIMIT` | `0` (off) | Per-task cap for parallel `--sub-branch`: each depth-5 task (one `(p4, o4, p5, o5)` extension of the requested depth-3 sub-branch) stops after this many nodes of its own DFS. It is checked only at each worker's ~65,536-node counter flush, so a task can run past the cap by up to about that many nodes; the single-threaded path has no per-task cap. ⚠ *(Corrected 2026-09-27: this cell said "depth-3 sub-branch granularity", but the cap is per depth-5 task, not per sub-branch: the baseline `task_node_start` is reset at each task claim, solve.c:10862, and compared at solve.c:5344-5345.)* ⚠ Row corrected 2026-09-01: read "derived". `static long long per_task_node_limit = 0;` — *"0 = off (preserves prior behavior + canonical shas)"* (solve.c:1571) *(2026-10-01, Q-317 (2), lane B31: a task the cap stops is reported `completed=0` in `per_task_stats.csv` and counted as partial, and the sub-branch is `BUDGETED`. It used to be `completed=1` and `EXHAUSTED`, which read as a walked subtree. A resume walks a capped task again up to the relaunch's cap (the per-worker task lists record it as not done).)* |
| `SOLVE_DFS_ITERATIVE` | 0 (recursive); **1 if `SOLVE_NODE_LIMIT >= 1T` (canonical-scale default since 2026-05-26)** | `=1`: iterative DFS using explicit stack frames (resume-capable) |
| `SOLVE_DFS_CHECKPOINT` | 0 (off); **1 if `SOLVE_NODE_LIMIT >= 1T` (canonical-scale default since 2026-05-26)** | `=1`: write `.dfs_state` per-sub-branch sidecar + `checkpoint.txt` for resume after interrupt or eviction. Also stamps/enforces the **resume-shape contract** (`resume_contract.txt`, 2026-07-17): resuming over a live `*.dfs_state` frontier with a different thread count or depth than the interrupted run is **FATAL (exit 34)** — kill/resume byte-reproducibility is only asserted for same build + same shape. Legacy dirs without a stamp get a WARN + stamp. *(2026-10-02, Q-941, batch 33: a cell whose `.dfs_state` is present resumes through the LOAD path, which reads the cell's prior shard into memory first. Since 2026-09-04 a prior gz shard that is truncated or corrupt refuses the resume with `FATAL: prior shard … did not end cleanly …`, a whole line `TRUNC_SHARD_RESUME=REFUSED` and exit **32**; now a prior shard holding a record with no valid structure (bit 0 set in a byte, or the 32 pair indices not a permutation of 0..31, which is what a zero-filled block that never reached the disk reads as) is refused the same way, with an `ERROR: shard … record N has no valid record structure … (Q-941)` line first. The run does not walk the cell fresh: the records the `.dfs_state` attests may be lost, so the operator restores the shard from backup, or removes the shard and its `.dfs_state` to redo the cell from scratch. The same shard, as an orphan with no `.dfs_state`, is refused at promotion and walked again from its start.)* *(2026-10-02, batch 34, Codex review A11R #7 and #8: on resume, a `Sub-branch` line in `checkpoint.txt` or a `checkpoint_t<N>.txt` whose status is not `EXHAUSTED`, `BUDGETED`, `COMPLETE` or `INTERRUPTED` prints `WARNING: checkpoint line with unrecognized status '…' ignored; that sub-branch is NOT marked complete and will be re-walked (A11R #7)`, and that cell is walked again; before this such a line counted as completion and the cell's shard could be skipped. A `.dfs_state` (v2) whose `used` flags, budgets, prefix or frames disagree with the search state the writer captures prints `WARN: dfs_state_read_v2: <file>: <field> (index N); refusing to resume from an inconsistent sidecar (A11R #8)`, and that cell is walked fresh instead of resumed. Neither adds an exit code; a run with clean sidecars and checkpoint lines resumes as before.)* *(2026-10-03, Q-941, batch 36: the merge-input gate's checkpoint reader now classifies a line by the same four words, from one list shared with this loader, and refuses any other with exit 20 and `MERGE_INPUT=UNRECOGNIZED_STATUS`; see `--merge`.)* |
| `SOLVE_RESUME_SHAPE_OVERRIDE` | 0 | `=1`: downgrade a resume-shape contract violation from FATAL to a loud WARNING and proceed. Byte-reproducibility vs an uninterrupted same-shape run is **voided** for that run dir — never use on a canonical campaign. |
| `SOLVE_CKPT_INTERVAL` | `60` (seconds) | Wall-time interval between checkpoint writes. ⚠ Row corrected 2026-09-01: read 30. `static int sub_ckpt_interval_sec = 60;` (solve.c:1145) — chosen to match Azure spot eviction notice (30-60 s) *(2026-10-02, Q-941 addendum, batch 33: on resume the worker snapshots `sub_ckpt_wrk*.bin` are consolidated into one table. A record that finds no slot there, possible only at the 2^30 table cap, now stops the run with `FATAL: sub_ckpt_load: … hash table 100% full … (Q-941)` and exit 1; it used to be dropped silently and still counted in the `Checkpoint resume: loaded N records` line. See `SOLVE_HASH_LOG2`.)* |
| `SOLVE_TEMP_DIR` | (CWD) | Where `--merge` external sort writes `temp_sorted_*.bin` chunks; needs ~1.5× the **sum of input shard bytes** (⚠ row corrected 2026-09-01: read "output size"; the `in_bytes` × 1.5 pre-flight at solve.c:11620-11629) |
| `SOLVE_MERGE_MODE` | auto | `external`: force external sort (use chunks). `memory`: force in-memory merge (fail if doesn't fit). Accepted words: `auto`, `memory`, `external`; any other non-empty value exits 2 (`SOLVE_ENV=REFUSED`; lane HI, 2026-09-27 — it used to mean `auto`). |
| `SOLVE_MERGE_CHUNK_GB` | 4 | Per-chunk size for external merge sort. 1–1048576; `0` is refused (2026-09-27, lane HE) |
| `SOLVE_COMPRESS` | 1 (gzip) | `=0`: write shards/outputs raw (uncompressed). Default writes gzip; reads auto-detect via magic bytes, so raw and gz interoperate. A raw shard has no CRC, so a raw orphan shard (one with no checkpoint line) is promoted on resume only when the last `records_emitted` in its `.provenance.json` equals its record count; otherwise its sub-branch is walked again |
| `SOLVE_GZIP_LEVEL` | 9 | gzip level for shards and the final `solutions.bin` (the durable/archival artifacts). 1–9; any other value is refused with exit 2 (2026-09-27, lane HE; it used to fall back to 9 silently) |
| `SOLVE_MERGE_TEMP_GZIP_LEVEL` | 6 | gzip level for **transient** external-merge temp chunks only (`temp_sorted_*.bin`, `temp_merge_records_<pid>.bin`) — the "knee" of the speed/ratio curve. **The final `solutions.bin` and any preserved copy stay `SOLVE_GZIP_LEVEL` (9) regardless of this** — it never touches a durable artifact |
| `SOLVE_MERGE_THREADS` | 1 (serial) | `=N`: parallelize external-merge Phase 1 (sort+gz-write of chunks) across N threads; RAM/nproc-capped. Default 1 = the validated serial path |
| `SOLVE_SKIP_TEMP_SPACE_CHECK` | 0 | `=1`: skip the pre-merge free-space pre-flight (sum of input shard bytes ×1.5 vs `statvfs(SOLVE_TEMP_DIR)`) |
| `SOLVE_MEMORY_FLUSH_COUNT` | unset = **off** | Global records-before-flush threshold, divided across workers (floor 1000/worker). Read only by the parallel single-`--sub-branch` path; a full enumeration, `--branch` or a serial `--sub-branch` ignores it. *(2026-11-04, CX-36N-B, Codex final review F12-003#10.)* ⚠ Row corrected 2026-09-01: read `200000000`, implying automatic flushing. The Tier-2 memory-relief flush is enabled **only** when the variable is set to a positive value (`if (env_flush && atoll(env_flush) > 0)`, solve.c:49006-49008); unset means no memory-relief flushing at all ⚠ *Added 2026-09-26 (Q-444): the flushed `sub_flush_chunk_*.bin` files are merged by `./solve --merge` with no arguments, run in the run directory. Until then the end-of-run hint named `./solve --merge sub_flush_chunk_*.bin`, which `--merge` refuses (`MERGE_ARGS=REFUSED`).* |
| `SOLVE_DEPTH_PROFILE` | 0 (off) | `=1`: emit per-depth node-count histogram to log |
| `SOLVE_CONCENTRATE_BUDGET` | unset (off) | **`1` = on; `0` or unset = off.** *(2026-09-27, lane HAJ: strictly `0` or `1`; any other value, an empty one included, exits **2** with `SOLVE_ENV=REFUSED name=SOLVE_CONCENTRATE_BUDGET value=<v>`. Until then the code tested presence, not value, so `=0` and an empty value turned it on. An empty value is refused rather than read as unset, because a launch that set it empty was running with it on.)* On a checkpoint resume, divides `SOLVE_NODE_LIMIT` by the count of *remaining* sub-branches instead of the full partition. Sha-affecting: the output then depends on how many branches were pre-completed, so it is **not** reproducible. `SOLVE_CONCENTRATE_BUDGET=0` now means off (before 2026-09-27 it turned it on). *(Row corrected 2026-08-01, solve.c sweep: it previously read default `0` and described "concentrate budget on richest sub-branches", neither of which matches `solve.c`.)* |
| `SOLVE_DEAD_LIMIT` | — (removed) | **Has no effect, and no longer read at all.** The dead-sub-branch skip it names was never implemented, and it will not be: skipping a sub-branch would change what a budgeted run outputs. Until 2026-10-02 it was parsed into a variable nothing read; that parse, its startup env-check entry and its `--print-config` line are removed (CX-268). The env check does not refuse a `SOLVE_*` name it does not know, so a launcher that still sets it keeps working. *(Row corrected 2026-08-01, solve.c sweep; updated 2026-10-02.)* |
| `SOLVE_SUB_BRANCH_PARALLELISM` | unset | Value domain is **`{single, force-parallel}`** only (solve.c:43985-43995): `single` forces the serial path, `force-parallel` forces the parallel path even at one worker. ⚠ Row corrected 2026-09-01: this cell previously advertised a numeric core count as the value; a number matches neither recognised string and changes nothing; worker count comes from `SOLVE_THREADS` / the positional `threads` argument, and the parallel path is taken whenever that is > 1. *(2026-09-27, lane HI: any other non-empty value, a number included, now exits 2 with `SOLVE_ENV=REFUSED name=SOLVE_SUB_BRANCH_PARALLELISM value=<v>` instead of changing nothing.)* |
| `SOLVE_REGRESS_DIR` | `/mnt/work` if it exists, else `/tmp` | Directory for `--regression-test` / `--double-regression-test` artifacts (solve.c:43409, :43621-43624). ⚠ Row corrected 2026-09-01: previously `./` |
| `SOLVE_HASH_LOG2` | 24 | Hash table slots = 2^N; default 16M slots × 32 bytes = 512 MB per thread. 16–30; any other value is refused with exit 2 (2026-09-27, lane HE; it used to be ignored silently) *(2026-10-02, Q-941 addendum, batch 33: the table doubles past 3/4 load and the growth is capped at 2^30 (`WARN: thread N hash table resize 2^30 → 2^31 skipped (capped at 2^30)`, printed once), so a worker's table can fill only past 2^30 unique records, far above any shipped run. The per-thread insert has always stopped there with `FATAL: thread N hash table 100% full …` and exit 1. The two resume loaders, the per-cell LOAD path (`SOLVE_DFS_CHECKPOINT`) and the worker-snapshot consolidation (`SOLVE_CKPT_INTERVAL`), used to drop such a record without a message and continue; they now stop with `FATAL: dfs_state_load_prior_shard: …` or `FATAL: sub_ckpt_load: thread N hash table 100% full at 2^K (M entries) after R records of <file> (Q-941)` and exit 1, with the operator action in the line. The success path is unchanged.)* |
| `SOLVE_RESUME_HISTORY` | (none) | Operator-supplied annotation written to `solutions.sha256` metadata. Use to record interruption/eviction context for forensic continuity. Unset, the line reads `(none - clean single-shot run)`, or `(not supplied - this run resumed from on-disk checkpoint state)` when the run imported checkpoint state (and a resumed shard's provenance write says it resumed from its `.dfs_state`) — until 2026-11-01 (FV2-E1) a resumed run also read "clean". |
| `PROVE_CONFIG_TIMEOUT` | 300 (per-config; `0` = no limit) | Per-config wall-time cap (seconds) for the `--prove-cascade` multi-config survey. Default 300 s (5-min survey); set `0` to run each config to completion. *(2026-09-27, lane HI: must be a decimal integer ≥ 0; anything else exits 2 with `SOLVE_ENV=REFUSED name=PROVE_CONFIG_TIMEOUT value=<v>`. It was read with `atoi`, so `5m` meant 5 s, `abc` meant no cap, and a negative also meant no cap.)* |
| `PATH` | inherited | Used to locate `solve` binary for self-spawning subprocesses |
| `SOLVE_SKIP_AUTOMERGE` | 0 (off) | `=set` (any value): skip the automatic `--merge` at enum completion; leave shards in place. Used for split enum/merge campaigns (separate right-sized merge VM) and the #149 milestone-staging ladder. |
| `SOLVE_FSYNC_BATCH_SIZE` | 1 | Batch N checkpoint fsyncs per flush to amortize fsync cost on fsync-bound disks (#108b). Higher = fewer fsyncs, larger replay window on crash. A batch sync that fails, or cannot open the directory, stops the run with exit **10** and `FSYNC_BATCH=SYNC_FAILED`. *(2026-10-01, Q-888 (5), lane B31: with batching, a crash can leave a renamed gz shard whose data did not all reach the disk, and its size trailer can pass the promotion's size check. A gz shard that `promote_orphaned_shards()` would promote is now inflated and its CRC-32 and size trailer checked first; a failure refuses the promotion, with a `WARN … (Q-888 (5))` line, and the cell is walked again. Only orphaned shards, which no checkpoint line records, are inflated.)* *(2026-10-02, Q-888 (5), batch 33: whether a real crash under batching leaves such a file was not measured, and by decision will not be. That needs crash injection on a block device, and the CRC check refuses the file either way, so the check is recorded as a defence, not as the cure of an observed failure.)* *(2026-10-02, Q-941, batch 33: the CRC check covers a shard that still has its gzip header. A renamed shard whose data never reached the disk can instead come back zero-filled, with no header, at a size that is a multiple of 32 whenever the writer's was; `promote_orphaned_shards()` read such a file as a raw shard and, until this date, promoted it on its size. A shard with no gzip header is now read record by record and refused, with a `WARN: orphaned shard … has no gzip header and no valid record structure … (Q-941)` line, unless every record is well formed: bit 0 clear in each of its 32 bytes and the 32 pair indices (`byte >> 2`) a permutation of 0..31, which is how every record is built, so no shard a writer produced is refused; a valid raw shard (`SOLVE_COMPRESS=0`) is promoted as before. The "walked again" above holds when the cell has no `.dfs_state`. With one, the relaunch's LOAD path refuses to resume from the refused shard (`TRUNC_SHARD_RESUME=REFUSED`, exit 32; see `SOLVE_DFS_CHECKPOINT`) until the operator restores the shard or removes it and its `.dfs_state`; both refusal lines now say so, where the Q-888 (5) line used to promise the re-walk unconditionally. The refusal leaves the shard in place in either case.)* |
| `SOLVE_MANIFEST_THREADS` | `SOLVE_THREADS` | Override the thread count for the parallel `shard_manifest.txt` sha256 sweep (#116). |
| `SOLVE_DISK_MARKER` | `solutions.sha256` | Marker filename `--disk-precheck` looks for on the mount. Its presence is REPORTED, never treated as proof of disk identity; its size and first field are printed verbatim. ⚠ **[CORRECTED 2026-09-07 — this read "Custom marker filename for `--disk-precheck` to test free space against (otherwise a default probe path is used)", which was wrong twice: the default is not "(none)", and free space is never tested against the marker.]** |
| `SOLVE_DISK_MARKER_SHA` | (none) | 64-hex digest the marker file's first field must equal. UNSET (the default): the marker leg reports only, and a missing, empty, unreadable or non-64-hex marker is a WARN. SET: a mismatch, or a marker with no readable 64-hex first field, exits **5** — the same wrong-disk code the UUID leg uses. It mirrors `--disk-precheck`'s optional third positional argument: identity is reported by default and asserted only when the operator supplies the expected value. Added 2026-09-07, because the marker leg previously printed "present: PASS" for a bare `stat()` — a zero-byte file satisfied it — under a comment claiming it "proves the mount holds the canonical disk's contents". A `stat()` cannot prove that, and a data disk was destroyed by a wrong-disk operation on 2026-05-06. |

### Hardening overrides (2026-05-25/26 — every gate has an explicit escape)

All hardening gates fire by default on canonical-enum dispatch (no `--xxx` subcommand). Each can be individually suppressed via env var. Suppressing a gate is operator-acknowledgment that they understand the failure mode being bypassed.

| Variable | Default | What it disables |
|---|---|---|
| `SOLVE_ALLOW_SUB_CANONICAL` | 0 | Sub-canonical hard-gate (exit 25): allows `SOLVE_NODE_LIMIT < 1T` without `SOLVE_PER_SUB_BRANCH_LIMIT` set. Output sha will be code-specific (see [HISTORY.md](HISTORY.md) "100B canonical drift" 2026-05-25). |
| `SOLVE_SKIP_CANONICAL_LOCK` | 0 | LOCK file (exit 27): allows concurrent `solve` invocations on the same cwd. Risk: interleaved shard writes / checkpoint corruption. |
| `SOLVE_ALLOW_BUILD_MISMATCH` | 0 | `build.sha` check (exit 26): allows resuming with a binary that differs from the one that last wrote `build.sha`. Risk: cross-lineage merge contamination. Canonical launchers (LAUNCH_*) handle legitimate rebuild scenarios by deleting stale `build.sha` post-rebuild (preserved as `parent_build.sha.<timestamp>` for archival), so the override is no longer required for normal campaign flow as of 2026-06-13. Override remains available for ad-hoc operator-authorized resumes after a manual mid-campaign rebuild. See [DEVELOPMENT.md §build.sha invariant](DEVELOPMENT.md#buildsha-invariant-outlier-4). ⚠ *(2026-09-26, Q-848: it also lets a run proceed past a malformed `build.sha`, with a WARN, and rewrites it.)* |
| `SOLVE_ALLOW_MISSING_BUDGET_SIDECAR` | 0 | `.budget` sidecar strict-default (orphan refuse): allows promotion of legacy shards without sidecars (pre-2026-05-25 runs). Risk: Outlier #5 budget-mismatch. *(2026-09-27, Q-619 #2: it does not allow a shard whose sub-branch the checkpoint records as `INTERRUPTED` with no line finishing it; that shard holds only the records found before a stop, and is always refused with a WARN and walked again.)* |
| `SOLVE_SKIP_AUTO_MANIFEST` | 0 | Auto-emit + auto-verify `shard_manifest.txt` (exit 22): disables both startup verify and post-promote emit. |
| `SOLVE_SKIP_AUTO_SELFTEST` | 0 | Auto-selftest before canonical launch (exit 24): skips the smoke test that confirms binary produces canonical selftest sha. |
| `SOLVE_SKIP_DISK_CHECK` | 0 | Disk-space pre-check (exit 29): skips the projected-vs-available check at canonical-enum startup. |
| `SOLVE_SKIP_BINARY_SNAPSHOT` | 0 | `solve.binary.snapshot` write at canonical-enum startup. |
| `SOLVE_SKIP_STACK_RAISE` | 0 | `setrlimit(RLIMIT_STACK, RLIM_INFINITY)` at `--merge` startup (exit 28). |
| `SOLVE_MERGE_NOFILE` | (auto) | `--merge` auto-raises `RLIMIT_NOFILE` soft→hard at startup so the Phase-2 k-way merge can open every sorted chunk at once (thousands at canonical scale — a 1 GB-chunk 560T merge makes ~1,308). `=N` pins the soft-limit target instead of the hard limit. Only ever *raises*, never lowers. Non-fatal (a low hard cap surfaces later as a clear "Too many open files"). Sha-neutral. #196. |
| `SOLVE_SKIP_NOFILE_RAISE` | 0 | `=1`: disable the `--merge` `RLIMIT_NOFILE` auto-raise (mirror of `SOLVE_SKIP_STACK_RAISE`). |
| `SOLVE_KNUTH_C67` | 0 | `=1`: `--estimate-knuth` (both probe and exact modes) additionally enforces the spec's C6/C7 adjacency constraints (slots 24–27 pinned to KW's pairs, orientation free) — estimates \|C1–C7\| instead of \|C1–C5\|. Estimator-only; sha-neutral. Uniqueness-conjecture probe (2026-07-02). |
| `SOLVE_KNUTH_PIN_SLOTS` | comma list of slots 1–31 | Pin listed slots to KW's pairs during Knuth walks (orientation free); generalizes `SOLVE_KNUTH_C67`. F2 S(k) boundary-information curve. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_BOUNDARY_COND` | `0` (off; set `=1` to enable) | Per-boundary KW-agreement mass accumulators (31; the `--analyze` §[6] predicate on the estimator); conditional on the pin prefix if set. Estimator-only, sha-neutral. ⚠ Row corrected 2026-09-01: this cell read `1`. `static int knuth_bcond = 0;` (solve.c:5733) and the flag is set only by `if (getenv("SOLVE_KNUTH_BOUNDARY_COND") && atoi(...) == 1)` (solve.c:42306), so an `--estimate-knuth` run gets none of the 31 accumulators unless you set it. ⚠ *Line numbers corrected 2026-09-12 (Codex KCP5 #5): this note cited `solve.c:5573`, which is `double sum_bcond[31];` — an accumulator FIELD, not the declaration. The citation gate passed it because it accepts a candidate identifier matching anywhere in the cited span, including inside a trailing comment.* |
| `SOLVE_KNUTH_C5_BUDGET` | unset | Override the C5 transition-budget multiset for the estimator with an explicit `"d:count,d:count,…"` vector (the FULL 63-transition budget; e.g. the circular subspace `1:1,2:20,3:14,4:19,6:9`) — R6 §4, same mechanism as `SOLVE_KNUTH_RELAX_C5`. Self-gate: KW's standard linear multiset `1:2,2:20,3:13,4:19,6:9` must reproduce N_lin within CI. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_SEED` | unset | `=<u64>` (decimal, `0x…` hex, or octal with a leading `0`, as `strtoull` base 0 reads it: `010` means 8 and `08` is refused; *2026-11-04, CX-36N-B, Codex final review F12-003#11: this read "(0x… or decimal)"*): override the fixed per-thread RNG seed base for the Knuth walk (R11 Phase-2 independent-seed replicate — a second seed family for CI reproducibility). Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_DEPTH_PROFILE` | 0 | `=1`: emit the R5 §8 Stage-B1 per-DFS-depth W-weighted live-children (offspring) histogram — the truncated-Galton–Watson fit input. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_SUBTREE_DEPTH` | unset | `=<td>`: switch `--estimate-knuth` to the R5 §8 Stage-B2 two-stage subtree sampler at prefix depth `td` (bypasses the aggregate estimator). Estimator-only, sha-neutral. *(2026-11-03, FV2-E2 D1471: refused together with `SOLVE_KNUTH_SEED`, which the sampler does not read, as G6 refused it with the strict walks and pins.)* |
| `SOLVE_KNUTH_SUBTREE_ROOTS` | 10000 | Number of subtree roots for the Stage-B2 sampler (requires `SOLVE_KNUTH_SUBTREE_DEPTH`). Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_SUBTREE_PROBES` | 1000 | Probes per root for the Stage-B2 subtree sampler (requires `SOLVE_KNUTH_SUBTREE_DEPTH`). Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_SCORE_REG` | `0` (off; set `>=1` to enable) | Score all 31 registry candidate rules ([Schulz 1990](CITATIONS.md#schulz1990-motifs)/[2011](CITATIONS.md#schulz2011)/[2016](CITATIONS.md#schulz2016)/diss, [McKenna-Mair 1979](CITATIONS.md#mckenna-mair1979), [Drasny](CITATIONS.md#drasny2007), [Schöter](CITATIONS.md#schoter1998) — attribution per rule in code) per canonical leaf; ground truth: `solve.py --registry-verify`. Estimator-only, sha-neutral. ⚠ Row corrected 2026-09-01: this cell read `1`. `static int knuth_score_reg = 0;` (solve.c:5783) and the flag is set only by `if (getenv("SOLVE_KNUTH_SCORE_REG") && atoi(...) >= 1)` (solve.c:42258), so registry scoring is silent unless you set it. ⚠ *Line numbers corrected 2026-09-12 (Codex KCP5 #5): this note cited `solve.c:5578`, which is `double sum_reg[31];` — an accumulator FIELD, not the declaration.* |
| `SOLVE_KNUTH_SCORE_PERM` | 0 | `=1`: score the 13 FROZEN R3 permutation-cycle functionals per canonical leaf (`perm_ncyc_bot`, `perm_lcyc_bot`, `perm_ord_bot`, … `perm_desc_top`; KW = 7,33,1,1,1320,31,1,3,52,0,1,260,30). Observable axis anchor: [Ge 2026](CITATIONS.md#ge2026) (KW cycle type of the top permutation (52,10,2)). Ground truth / two-language gate: `solve.py --perm-verify`. `=2` + `SOLVE_PERM_TESTVEC`: explicit-sequence cross-verification hook. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_PERM_HIST` | 0 | `=1` (requires `SOLVE_KNUTH_SCORE_PERM=1`): additionally emit `perm_hist <name> <value> <mass>` per-functional weighted value histograms (the two `ord` functionals are wide-binned into 512 bins, Landau bound g(64)=2,042,040). Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_SCORE` | 0 | `=1`: `--estimate-knuth` additionally reports weighted canonical-mass fractions for externally-attributed candidate rules — R-C1 final-pair anchor + R-C2 first-7 level coverage ([Cook 2006](CITATIONS.md#cook2006)), R-C5 18:18 split (Zhang Xingcheng + Zhu Xi, 12th c. / Hu Yigui 1247 / [Hacker & Moore 2003](CITATIONS.md#hacker-moore2003) / Cook 2006), R-M1 pair-positioning parity ([Moore 2005](CITATIONS.md#moore2005)). Since 2026-07-12 also reports, paired on the same probes as the R-C4 gender/parity line, the R13 two-convention masses **R-C4-B** (exception form: 0 violations OR exactly 2 at adjacent class positions; subset of the published ≤2 relaxation) and **R-C4-C** (2 violations exactly at {25,26}; data-like, report-only) — KW gate `--rc4b-verify`. See CITATIONS.md §Attributed candidate rules. Estimator-only; sha-neutral (2026-07-02). Since 2026-09-24 it also prints seven **wrap-bin** lines, one per wrap distance w = 0..6, after the `wrap-distance mass` line. Each reads `[score] wrap-bin d<w> : frac=<f> se=<se>` and then `abs est=<n> se=<se> relerr=<r>%`. `frac` is the bin's fraction of canonical mass, with the delta-method se. `abs est` is the absolute estimate `sWR[w]/N` of the canonical-leaf count whose wrap distance is w, with se = √(sample variance / N). Under a `SOLVE_KNUTH_C5_BUDGET` override with linear multiset L, that absolute bin is N(L)·f_w(L), one term of TR-7's circular census ([reports/evidence/circular_census/](../reports/evidence/circular_census/)). The `wrap-distance mass` line's "odd-only per theorem" label holds only for King Wen's linear multiset. An override with 16 odd transitions, such as `1:2,2:19,3:14,4:19,6:9`, puts all its mass in the even bins, and only the wrap-bin lines show it. Print-only; sha-neutral (2026-09-24). |
| `SOLVE_KNUTH_MOORE_STRICT` | 0 | `=1`: prune the Knuth walk to orderings satisfying BOTH Moore rules strictly (2005 pair-positioning parity 18/18 AND [1989](CITATIONS.md#moore1989) rising/falling 0-breaks) — `leaves_canonical` then estimates the joint-strict space ([TR-1](../reports/TR1_EIGHT_CENTURIES_MEASURED.md) §4: ≈1.13×10²⁹, 95% CI [1.09, 1.17]×10²⁹; archived reports/evidence/r11/r11_moore_strict.out — NOT the F11 B/C runs, which report 1.16583e29 and 1.091306e29) ⚠ **[CORRECTED 2026-08-28 — the ±4.7% was a PREREGISTERED ANCHOR TOLERANCE BAND, not an error bar: `reports/evidence/f11/compute_f11_bf.py:85` names its check "Moore-joint size outside the +/-4.7% anchor band". The published 1.13×10²⁹ comes from `reports/evidence/r11/r11_moore_strict.out` (`est=1.131036e+29`, 95%CI [1.0942e+29, 1.1679e+29], relerr 1.66%), NOT from `f11_runB.out`, which reports 1.16583e29. See CORRECTIONS.md]**. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_GENDER_STRICT` | 0 | `=1`: prune the walk to orderings satisfying the Schulz 1990 gender/position-parity rule strictly (0 violations; semantics identical to the rc4 leaf scorer / `solve.py rc4_violations`; exception first noted by Zhu Yuansheng, 13th c.). Composes with `SOLVE_KNUTH_MOORE_STRICT` to estimate the triple-strict ("grand-strict") space (F11 M_corr precursor set). Prints a leaf-scorer cross-check line (mismatches must be 0). Estimator-only, sha-neutral. |
| `SOLVE_RC4B_ASSERT_T1` | 0 | `=1` (requires `SOLVE_KNUTH_SCORE=1`): per-leaf T1 assertion for the R13 R-C4-B instrument — on every canonical leaf where the adjacent-defect clause fires, assert that the level-3 (neuter, gender-exempt) class-position set is disjoint from the two violating positions, so the repairing adjacent transposition moves no level-3 class (the analytic convention-invariance argument for the level-3 rows). Prints `checked=<n> fail=<n>` (expected fail=0). An assertion, not a measurement. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_F11_HIST` | 0 | `=1` (requires `SOLVE_KNUTH_SCORE=1`): emit the F11 joint violation histogram — `f11_hist v1 v2 v3 <mass>` lines over (v1 = 18 − Moore-2005 parity compliance, v2 = Moore-1989 rhythm breaks, v3 = Schulz-1990 gender violations; KW = (2,2,2)) — the M_tend normalizer ingredient of the [TR-2](../reports/TR2_THE_RULES_CONFLICT.md) v1.7 Bayes comparison (archived instance: reports/evidence/f11/f11_runA.out). Under strict walks the fractions are conditional on the pruned space. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_SCORE_F4P` | 0 | `=1`: score the 13 pre-registered F4' ordering-layer functionals per canonical leaf (below/at/above-KW weighted masses; CRITIQUE.md §F4'; [TR-9](../reports/TR9_PRICING_THE_CONSTRAINTS.md) v1.3). Ground truth / two-language gate: `--f4p-verify`. Archived tier-1 run: reports/evidence/f4p_tier1.out. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_F4P_HIST` | 0 | `=1` (with `SOLVE_KNUTH_SCORE_F4P=1`): additionally emit `f4p_hist <name> <value> <mass>` full per-functional weighted value histograms. ⚠ *[CORRECTED 2026-11-10 (CX-37B-C) — for `yang_drift`, `dist_autocorr`, `front_load` and `value_trend` the histogram has 512 equal-width bins, and in every bin but the first the printed value is one below the smallest value the bin holds, so it names no value in that bin (read such a row as the bin that starts at the printed value + 1). In `reports/evidence/f4p_tier1.out` all 244 such rows are labelled this way. The scoreboard rows and every below/at/above mass are computed leaf by leaf, not from the bins, and do not change. Codex, fix-verification round, F02-005#2; [CORRECTIONS.md](CORRECTIONS.md) CX-37B-C.]* Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_SCORE_DAV` | 0 | `=1`: score the 9 pre-registered Davis (2012) composite candidates per canonical leaf (CRITIQUE.md §Davis; [TR-10](../reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md) §3). Ground truth / two-language gate: `--dav-verify`. Archived tier-1 run: reports/evidence/dav_tier1.out. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_DAV_HIST` | 0 | `=1` (with `SOLVE_KNUTH_SCORE_DAV=1`): additionally emit `dav_hist` per-candidate weighted value histograms. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_SCORE_DAV2` | 0 | `=1`: score the 2 pre-registered Davis (2012) wave-2 candidates (`tquartet` C-D9 bounds 0..55; `xunslots` C-D10 bounds 0..12) per canonical leaf (`roae-private/R8_DAVIS_PREREG_2026_07_10.md` §3.1/§3.2). Ground truth / two-language gate: `--dav2-verify`. Estimator-only, sha-neutral. C-D5 `namedsize` is operator-declined (prereg §3.3). |
| `SOLVE_KNUTH_DAV2_HIST` | 0 | `=1` (with `SOLVE_KNUTH_SCORE_DAV2=1`): additionally emit `dav2_hist` per-candidate weighted value histograms. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_SCORE_DB1` | 0 | `=1`: score Drasny's "Rule of Ten" candidate D-B1 (conformity count X, bounds 0..32; KW X=22) per canonical leaf — **Null B**, the dispositive population null over C1–C5 space (`roae-private/DRASNY_RULE_OF_TEN_SCOPING_2026_07_11.md` §2). Emits `[db1 rule-of-ten] mean … below/at/above/atinc` (weighted canonical-mass fractions relative to KW's X=22). Ground truth / two-language gate: `--db1-verify`. Estimator-only, sha-neutral. Attribution: József Drasny (*The Yi-globe* 2007/2011); classifier reduction ROAE's. Unrelated to Davis 2012's separately-named "rule of ten" (C-D14). |
| `SOLVE_KNUTH_DB1_HIST` | 0 | `=1` (with `SOLVE_KNUTH_SCORE_DB1=1`): additionally emit `db1_hist <X> <mass>` weighted conformity-count histogram lines (X = 0..32). Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_SCORE_F5` | 0 | `=1`: score the 11 FROZEN F5 orientation-layer functionals per canonical leaf (below/at/above-KW weighted masses). Leaves are orientation-BEARING (the walk enumerates orientation branches pre-dedup) as the F5 preregistration §4 requires — canonical `solutions.bin` records are orient-dedup'd and must NOT feed F5 scoring. Ground truth / two-language gate: `--f5-verify` (+ `solve.py --vdb-verify` for #11). `=2` + `SOLVE_F5_TESTVEC`: cross-verification hook. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_F5_HIST` | 0 | `=1` (with `SOLVE_KNUTH_SCORE_F5=1`): additionally emit `f5_hist <name> <value> <mass>` full per-functional weighted value histograms. Estimator-only, sha-neutral. |
| `SOLVE_F5_TESTVEC` | unset | With `SOLVE_KNUTH_SCORE_F5=2`: evaluate the 11 F5 functionals on an explicit sequence (`"h0,h1,...,h63"`, hexagram VALUES not KW indices), print them comma-separated, exit. Verifies a non-lex-oriented sequence scores as itself (F5 preregistration §4 gate); also used for corpus/gauge control snapshots. Test-only, sha-neutral. |
| `SOLVE_KNUTH_SCORE_F6` | 0 | `=1`: score the 7 FROZEN F6 Nielsen-audit functionals per canonical leaf (below/at/above-KW weighted masses; Wu Deng warp/weft + [Jing Fang](CITATIONS.md#jingfang) bagong). Ground truth / two-language gate: `--f6-verify`. `=2` + `SOLVE_F6_TESTVEC`: explicit-sequence cross-verification hook. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_F6_HIST` | 0 | `=1` (with `SOLVE_KNUTH_SCORE_F6=1`): additionally emit `f6_hist <name> <value> <mass>` full per-functional weighted value histograms. Estimator-only, sha-neutral. |
| `SOLVE_KNUTH_RELAX_C5` | 0 | `=1`: relax C5 to C2-only in the Knuth walk (transition budgets unbounded except d=5 forbidden), so `leaves_C1C2C4C5` counts \|C1 ∩ C2 ∩ C4\| — used to price C5's marginal compression in DESCRIPTION_LENGTH.md (superseded for the headline number by the exact `--f1-exact-c1c2c4` DP). Estimator-only, sha-neutral. |
| `SOLVE_F1_OOC_READ_MB` | 256 | `--f1-out-of-core` (#221): read-window buffer size in MB for the bucketed streaming gather (auto-raised to fit one full predecessor span, auto-clamped to the previous layer's size). Sha-neutral. |
| `SOLVE_F1_OOC_SCRATCH_MB` | 1024 | `--f1-out-of-core` (#221): dense per-chunk gather-scratch budget in MB; sets how many targets are gathered per streaming pass (larger = fewer passes = less read amplification; the emit staging buffer scales with it, total RSS ~2.2x this value). For full-31 raise it (e.g. 16384 on a 64 GiB box) to keep per-layer read amplification tractable. Sha-neutral. |
| `SOLVE_F1_OOC_GAP_KB` | 1024 | `--f1-out-of-core` (#221): gap read-through threshold in KB — adjacent needed file spans closer than this are coalesced into one sequential read instead of a seek. Sha-neutral. |
| `SOLVE_F1_OOC_FORMAT` | `v2` | `--f1-out-of-core` (#223): per-layer file format. `v2` (default) = zlib-blocked (per-block RFC-1950 zlib, not gzip-framed `.gz` — [F1C5_LAYER_FORMAT.md](F1C5_LAYER_FORMAT.md)) with a kidx/vidx seek index (smaller disk + I/O). `v1` = raw uncompressed (pristine reference). The count is **format-invariant** → Sha-neutral. Accepted values: `v1` (or `1`) and `v2`; any other non-empty value exits 2 with `SOLVE_ENV=REFUSED` (lane HI, 2026-09-27 — it used to mean `v2`). |
| `SOLVE_F1_OOC_GZIP_LEVEL` | 6 | `--f1-out-of-core` (#223, `v2` only): zlib compression level 1–9 for the per-block layer compression (the env name's "GZIP" is historical — the codec is zlib). Default 6 — measured knee (level 9 is ~2× slower for only ~3% smaller). **Level-invariant** → Sha-neutral. |
| `SOLVE_F1_CKPT_SEC` | 300 | `--f1-out-of-core` (#223): intra-layer checkpoint cadence in seconds. The DP snapshots a CRC32-guarded chunk-boundary marker (`f1c5_build.ckpt`) every interval; `--resume-from-layers` then resumes **mid-layer** from it after an interruption/eviction (not just at a layer boundary). Sha-neutral. |
| `SOLVE_F1_MAX_LAYER` | `n` (all layers) | `--f1-exact-c1c2c4c5` / `--f1-out-of-core` "PROBE MODE": stop the layered DP after layer `k=N` (clamped to `[1, n]`) instead of running to completion. Used for validation and partial builds (e.g. checking early-layer counts or exercising resume without a full multi-day run). Emits a `[f1] PROBE MODE` stderr line. A capped build is a partial count, not the published exact integer. Sha-neutral. |
| `SOLVE_F1_KEEP_LAYERS` | 0 | `--f1-exact-c1c2c4c5` / `--f1-out-of-core`: when `=1`, retain **every** layer file `0..n` instead of rolling the two-layer window (the default drops layer `k-2` as the window advances). The preserve-all-layers substrate for the knowledge-compiler query tool and a full on-disk ladder for archival. Peak disk becomes the **full** ladder (full-31: **3.29 TB MEASURED** — 3,293,894,951,830 B by `du -sb FDIR` on 2026-08-02, [TR-12](../reports/TR12_QUERY_PROGRAM.md) §R.0's measured table; a 4 TB volume holds it with little headroom), not the ~1×-largest-layer transient. ⚠ **[CORRECTED 2026-09-24 (Q-725) — this cell gave a 2.5 to 2.7 TB *projection* from the 2026-07-23 partial measurement (1.624 TB at `k = 0..16`, 17 of 32 layers, plus a mask-palindrome projection) and said to plan a 4 TB disk. The completed ladder measured 3.29 TB, above the whole projected range.]** This row sizes the **f** ladder only: the g ladder (`--kc-g-build`) is a separate **8.27 TB** and the t ladder **3.48 TB**, both measured (same TR-12 table); f+g+t together need ~15 TB. The flag only suppresses the `k-2` unlink; the count and the layer bytes are unchanged → **Sha-neutral**. Emits a `[f1c5] KEEP-LAYERS` stderr banner. |
| `SOLVE_F1_STREAM_COLD_CMD` | (unset) | `--f1-exact-c1c2c4c5` / `--f1-out-of-core`: operational archival hook. When set, the command is run on each about-to-be-deleted finalized layer file **before** the rolling-window `unlink`, invoked as `<cmd> <layer_path> <k>` — so a layer can be streamed to other storage as the DP advances without keeping the whole ladder on local disk (contrast `SOLVE_F1_KEEP_LAYERS`, which keeps all layers). The hook's exit status is logged (`[f1c5] STREAM-COLD` / `STREAM-COLD WARNING`) but **non-fatal**: the DP continues; since 2026-10-23 (G6, Codex F04-005#6) a failed hook KEEPS the layer on disk instead of deleting the only copy, and the layer path reaches the hook as one quoted shell word. Fires only when the window would delete a layer (not under `KEEP_LAYERS`); the final two layers are never window-deleted, so grab those directly at the end. Purely off the arithmetic path → **Sha-neutral**. |
| `SOLVE_F1_PROGRESS_JSON` | 1 (on when a run dir exists) | `--f1-exact-c1c2c4c5` / `--f1-out-of-core`: emit `f1c5_progress.json` in the run dir, written at layer begin, layer end, each out-of-core chunk boundary (those at most once per 5 s) and run completion, not on a timer, and written **atomically** (temp + `rename`, so a reader never sees a torn write). Pure observability — reports `schema_version`, `phase` (`counting`/`finalizing_write`/`layer_complete`/`resuming`/`done`), `cumulative_count` (running partial count), the in-progress `layer{masks_target, masks_done, entries_done, bin_bytes_target/written, rates, eta}`, a `completed[]` per-layer table, and `resumes{}`. Set `=0` to disable. It only reads state the DP already tracks and writes a side file (best-effort; a failed emit never aborts the run) → **Sha-neutral**. |
| `SOLVE_SKIP_AUTO_VERIFY` | 0 | Auto-`solve --verify solutions.bin` after `--merge` (exit 30 on C1-C5 fail). On that failure `solutions.bin`, `solutions.sha256` and `solutions.meta.json` are renamed with a `.REJECTED` suffix (`MERGE_OUTPUT=REJECTED`), so no rejected output keeps a final name. |
| `SOLVE_MERGE_RUN_ANALYZE` | 0 | **Opt-in:** when `=1`, `--merge` forks `solve --analyze` after solutions.bin finalize and captures output to `solutions.analytics.txt`. Off by default because of the wall-time cost (~30 min at 11.2T, ~2-4h at 560T). Recommended ON for archival merges. |
| `SOLVE_ALLOW_MISSING_BUDGET_SIDECAR` | 0 | (existing, repeated for cross-reference) — also bypasses the per-shard `.budget` integrity gate for legacy shards. |
| `SOLVE_SKIP_IOPS_CHECK` | 0 | IOPS pre-flight gate (exit 31): skips the startup fsync-rate probe entirely. Recommended on every eviction-resume / post-`az vm start` launch (cold caches give noisy readings; the first-launch gate is authoritative). See #107/#115. |
| `SOLVE_ALLOW_SLOW_IOPS` | 0 | IOPS gate verdict (exit 31): runs the probe but proceeds even when the projected fsync-wall-fraction exceeds threshold (operator accepts the fsync-bound slowdown). |
| `SOLVE_SKIP_HOST_FINGERPRINT` | 0 | `canonical-host-fingerprint.json` write at canonical-enum startup (Tier 1 determinism-hardening provenance; #110). Since 2026-09-27 (Q-866) the capture comes after the lock, `build.sha` and shard-manifest checks, so a run refused with exit 27, 26 or 22 leaves no fingerprint. |

### Test / internal hooks (not for production use)

These variables exist for the test harness, the two-language cross-verification
gates, and the checkpoint kill-resume drills. They are **not** user-facing
features — they inject failures or feed explicit test vectors, and have no place
in a canonical or analysis run. All are sha-neutral. Listed here for
completeness and honesty, not as knobs to set.

| Variable | Default | Effect |
|---|---|---|
| `SOLVE_KILL_AFTER_NODES` | unset | Deterministic eviction-injection hook (#165): abort the enumeration after `g_kill_after_nodes` DFS nodes, simulating a Spot eviction at a fixed point so checkpoint/resume can be tested reproducibly. Three test hooks of the same kind serve the external merge: just before Phase 2 reopens its first sorted temp chunk, `SOLVE_TEST_TEMP_CHUNK_COPY=<path>` copies the chunk to `<path>` and `SOLVE_TEST_TEMP_CHUNK_FLIP=<byte offset>:<mask>` XORs one byte of it, and just before the final copy reopens `temp_merge_records_<pid>.bin`, `SOLVE_TEST_MERGE_RECORDS_FLIP=<byte offset>:<mask>` XORs one byte of that file, so a damaged temp can be tested without a debugger; a temp that does not end cleanly stops the merge with `MERGE_TEMP_CHUNK=DAMAGED`. |
| `SOLVE_D3_GATE_ENGINE` / `_THREADS` / `_PSB` / `_NODE_LIMIT` / `_KILL_NODES` / `_KILLS` / `_TMPBASE` | see `--selftest-resume-d3` | Knobs of the depth-3 hard-kill/resume mini-gate; read only by `--selftest-resume-d3`, never by an enum run. |
| `SOLVE_F1_ADOPT_UNVERIFIED` | unset (`0`) | Operator escape hatch for the adopt-time digest gate (2026-09-10), and for ONE case: a `.finalized` marker that records **no** digest, i.e. a ladder built with `SOLVE_F1_FINALIZE_SHA=0`. Unset, such a layer is not adopted and is re-swept; `=1` adopts it, unattested, with a `WARN` and `F1C5_ADOPT_DIGEST=UNVERIFIED`. The in-run resume (`--resume-from-layers`) follows the same rule: a resume layer with no recorded digest (no sha-ledger line and no stats sidecar) is refused with exit 71 and `F1C5_RESUME_DIGEST=MISSING`, and `=1` resumes it, unattested, with a `WARN` and `F1C5_RESUME_DIGEST=UNVERIFIED`. The plain `--f1-exact-c1c2c4` ladder follows the same rule: each `f1_layer_NN.bin` has its sha256 in the append-only `f1_layer_sha.ledger`, a resume layer with no line is refused with exit 71 and `F1_RESUME_DIGEST=MISSING` unless this is `=1` (`F1_RESUME_DIGEST=UNVERIFIED`), a line that disagrees is refused with `F1_RESUME_DIGEST=MISMATCH` whatever this is set to, and a layer whose sha256 cannot be recomputed while its line exists is refused with exit 71 and `F1_RESUME_DIGEST=UNCOMPUTABLE`. It is read only on those branches, so it **cannot** skip a comparison that is possible: a recorded digest that disagrees with the layer on disk refuses the adoption whatever this is set to. Listed here rather than in the operator tables because setting it makes a ladder unattested at that layer, and every count derived from it inherits that. Sha-neutral (module code; adoption is a resume-path optimisation, not an arithmetic input). |
| `SOLVE_F1_KILL_AFTER_CHUNK` | unset (`-1`) | `--f1-out-of-core` deterministic kill hook: terminate the layer build after N emitted chunks, to exercise mid-layer `--resume-from-layers` recovery. |
| `SOLVE_F1_FINALIZE_SHA` | `1` | OOC v2 layer finalize (f/g/t builders): compute the decompressed-stream sha256 inline during the finalize concat (same digest as `--f1c5-layer-sha`) and record it in the post-finalize `.finalized` marker + the append-only `<pfx>_layer_sha.ledger`. `=0` degrades the marker to size+identity only, and **therefore disables adoption**: the adopt path now requires the digest. ⚠ **Row corrected 2026-09-10** — it read "`=0` degrades the marker to size+identity only (adoption never depends on the digest)". That parenthesis described the code accurately and the design was the defect: a one-byte edit of a finalized layer was adopted, logged under the OLD digest, and produced a wrong total with exit 0 (18,768 for 26,112 at n=9). The adopt path now compares the digest and refuses on mismatch — see the finalize-durability paragraph under `--f1-exact-c1c2c4c5`, and `SOLVE_F1_ADOPT_UNVERIFIED`. |
| `SOLVE_F1_KILL_PRE_CONCAT` | unset | Finalize-durability drill hook (f/g/t OOC v2): `_exit(137)` at finalize entry of layer K (sidecars flushed, concat not started) — exercises intra-layer-checkpoint concat redo. |
| `SOLVE_F1_KILL_IN_FINALIZE` | unset | Finalize-durability drill hook (f/g/t OOC v2): `_exit(137)` mid-concat of layer K after the kblk sidecar is consumed — the worst-case in-window kill. Since 2026-11-01 (FV2-E1) the block sidecars are removed only after the layer is renamed, its marker written and the intra-layer checkpoint retired, so a restart RESUMES from the checkpoint (`[f1c5-ooc] RESUME intra-layer checkpoint`); until then they were unlinked as they were consumed and the layer was rebuilt from scratch (the window this row called "the accepted residual window"). |
| `SOLVE_F1_KILL_BEFORE_MANIFEST` / `SOLVE_KC_G_KILL_BEFORE_MANIFEST` | unset | Finalize-durability drill hooks (f-side / g+t-side): `_exit(137)` after the catalog sidecar of layer K is emitted but before the manifest advances — exercises the post-finalize marker ADOPT path (layer NOT re-swept on restart). |
| `SOLVE_F1_TEST_LAYER_DELAY_MS` | 0 | `--f1-out-of-core` per-layer artificial delay in milliseconds; widens the eviction window in resume drills / timing tests. |
| `SOLVE_F6_TESTVEC` | unset | With `SOLVE_KNUTH_SCORE_F6=2`: evaluate the 7 F6 functionals on an explicit 64-int sequence (`"h0,h1,...,h63"`), print them comma-separated in `f6_names` order, exit. Two-language test vector gating the C port against `solve.py` f6_* ground truth. |
| `SOLVE_REG_TESTVEC` | unset | With `SOLVE_KNUTH_SCORE_REG=2`: evaluate `score_registry` on an explicit 64-int sequence with W=1, print the 31 candidate-rule indicators (0/1, comma-separated, `REGISTRY_KW_EXPECTED` order), exit. Gates the C registry port against `solve.py` reg_* ground truth. |
| `SOLVE_PERM_TESTVEC` | unset | With `SOLVE_KNUTH_SCORE_PERM=2`: evaluate the 13 R3 perm functionals + 2 template-match indicators on an explicit 64-int sequence (`"h0,...,h63"`), print them, exit. Two-language test vector gating the C `perm_*` port against `solve.py` `perm_*` / `--perm-verify` ground truth. |
| `SOLVE_GZ_TEST_SHARDS` | 0 | `=1`: run a paranoid per-shard `gzip -t` CRC integrity test after each shard write (#169). Default OFF — a full decompress per shard roughly doubles compression CPU across ~65K shards, and the gzfwrite return-count + durable-close checks already cover write completeness. |
| `SOLVE_KNUTH_H2` | `0` | `1` enables the H2 near-precursor edit-ball mass accumulator during a Knuth-estimator run (`grep -n SOLVE_KNUTH_H2 solve.c`). Private semi-fitted hypothesis — magnitude only, not promoted to a published claim. Sha-neutral. |
| `SOLVE_KNUTH_H2_DUMP` | unset | Path for the per-leaf H2 dump consumed by `solve.py --h2-verify` / `--h2-mass`. Sha-neutral. |
| `SOLVE_F1U_MAX_LAYER` | unset | Stop the start-unpinned `--f1-exact-c1c2` walk after layer K completes — a memory/timing probe (`grep -n SOLVE_F1U_MAX_LAYER solve.c`). Produces a PARTIAL count; never use for a published figure. Sha-neutral. |

## EXIT STATUS

| Code | Meaning |
|---|---|
| 0 | Success *(2026-09-27, Q-875: a merge whose `solutions.bin`, sha and auto-verify are complete but whose provenance roll-up could not read every `sub_*.bin.provenance.json` exits **2** with `MERGE_PROVENANCE=INCOMPLETE` — in `--merge` and in the in-process end-of-enumeration merge; the fork-merge path reports the child's 2 as 30. See `--merge`. Since 2026-10-23 (G6, CX-35X-C) a merge or run whose `solve_results.json`, `solutions.meta.json` or `solutions.provenance.json` could not be written, flushed, fsynced, closed or renamed also exits **2** with `REPORT_WRITE=FAILED`; `solutions.bin` and its sha are unaffected.)* |
| 1 | General failure (invalid args, constraint check failed, regression test FAIL) |
| 10 | I/O error (file not found, opendir failed, malloc failed; since 2026-09-27 also a record `--show` could not read, with `SHOW_RECORDS=IO_ERROR`; a failed batch sync under `SOLVE_FSYNC_BATCH_SIZE>1`, with `FSYNC_BATCH=SYNC_FAILED`) |
| 20 | Format error (file size not a multiple of 32 bytes; corrupted header; truncated record — for `--verify`, a count/size disagreement in a file with a valid header is exit 30 with `VERIFY=ERROR`, see row 30; since 2026-09-27, Q-875, also a `sub_*.bin` the merge scan cannot read or size, `MERGE_SHARD=UNREADABLE`; since 2026-10-03, Q-941, also a checkpoint line whose status is one no writer emits, `MERGE_INPUT=UNRECOGNIZED_STATUS`) |
| **21** | **Resume-state invariant violation** — `backtrack()` detected malformed `dfs_resume_partition_prefix_len` or `(pair_idx, orient)` frame out of `[0,31]×[0,1]`. Indicates checkpoint or `.dfs_state` is corrupted. Recovery: clear affected sub-branches' `.dfs_state` + `.bin` files and let LOAD path re-walk. (Phase E.2 defense, re-landed 2026-05-25.) ⚠ *Scoped 2026-09-26 (Q-837, the exit-21 sibling of V3A-054 #1, whose exit-22 recipe was cured in CX-52):* "let LOAD path re-walk" holds only for a cell with **no completion line**. The loader marks a cell complete from its `checkpoint.txt` / `checkpoint_t*.txt` line alone (see exit 22), so if an affected cell also has a completion line, deleting its `.dfs_state` and `.bin` **silently loses its results** — delete that cell's completion line(s) too, or it is never re-walked. |
| **22** | **Shard-manifest verify failed** — MISSING / SHRUNK / DIVERGED shard detected by `--verify-shard-manifest` or by the auto-verify at canonical-enum startup. Recovery: investigate the named shard. For **DIVERGED**, do NOT trust the new content. For **MISSING / SHRUNK**, removing the manifest row is **NOT sufficient, and on its own it silently loses results**: the loader marks a cell complete from `checkpoint.txt` / `checkpoint_t*.txt` lines ALONE — `load_sub_checkpoint_file` sets `completed_sub_bitmap` from those lines and issues no `stat`, `access` or `fopen` at all — and the scheduler then skips that cell via `is_sub_branch_completed` with no existence test — so the cell is never re-walked. You must ALSO delete that cell's completion line(s) from `checkpoint.txt` **and** the per-thread `checkpoint_t*.txt`, then confirm on restart that the run reports **`N remaining > 0`**. ⚠ **[CORRECTED 2026-09-19 — this row read "for MISSING / SHRUNK delete from manifest and let LOAD path re-walk", and it never re-walks. Measured across five runs: baseline 1,097 shards, merge 135,780 records, sha `403f7202…`; the recipe **as written** returned **rc 0**, printed `auto-verify-manifest PASS` and `0 remaining`, never recreated the shard, and on a second victim merged **135,581 records — 199 canonical classes silently lost — and reported PASS**. The recipe PLUS dropping the checkpoint line recreated the shard and reproduced the baseline sha **byte-identically**. Deleting a shard while KEEPING its manifest row correctly exits 22 — so **the gate works, and the documented recipe defeated it**. Note the asymmetry that makes shard-absence alone unusable as the trigger: a zero-solution cell legitimately has no shard (1,933 of 3,030 cells in the measured fixture), so the precise re-walk condition is a completed checkpoint line with solutions > 0 and no shard on disk. The binary repeats the same advice in its own `auto-verify-manifest FAIL` error text; that is a code change, is **not** cured here, and is tracked as Q-641 *(cured 2026-09-26: the error text now says not to delete shards or manifest rows, and points to this row)*. (Both sites are cited by symbol rather than line number, because `solve.c` line numbers drift — the convention this file's other markers already follow.) See documentation/CORRECTIONS.md CX-52.]** |
| **24** | **Auto-selftest failed** — binary does not reproduce canonical selftest sha `403f7202…`. Compile toolchain regression. Recovery: rebuild with verified flags, investigate compiler/libc/optimizer differences. Override: `SOLVE_SKIP_AUTO_SELFTEST=1` only after investigation. |
| **25** | **Sub-canonical scale gate** — `SOLVE_NODE_LIMIT < 1T` without `SOLVE_PER_SUB_BRANCH_LIMIT` set (canonical-grade reproducibility requires ≥1T). Recovery: either raise `SOLVE_NODE_LIMIT` to ≥1T, OR set `SOLVE_PER_SUB_BRANCH_LIMIT` (partition-invariance use case), OR set `SOLVE_ALLOW_SUB_CANONICAL=1` (acknowledged sub-canonical run). |
| **26** | **Build provenance mismatch** — `build.sha` in cwd was written by a different binary than the current one. Recovery: restore the prior binary (continue cleanly), OR `SOLVE_ALLOW_BUILD_MISMATCH=1` + accept lineage-mix risk, OR `rm build.sha` and restart from scratch. ⚠ *(2026-09-26, Q-837: a `build.sha` equal to the digest of the host's current `sha256sum`, which is what binaries built before 2026-09-26 wrote, is not exit 26: it is reported with a WARN and rewritten with this binary's sha, and the run proceeds. A legacy digest of a different `sha256sum` build (coreutils upgraded since, or another host) is not recognised and does exit 26. It names no solve build, so establish the build from the provenance sidecars' `git_hash` before choosing a recovery.)* ⚠ *(2026-09-26, follow-up to the note above: "not recognised" is now narrower. When the live digest misses, the binary also checks a committed table of the `/usr/bin/sha256sum` digests from every Ubuntu coreutils 8.32, 9.4 and 9.5 package (amd64 and arm64, 30 builds, recomputed from the published .deb files), so a directory written under an older package, such as the 9.4-3ubuntu6.2 amd64 digest read on a 6.3 host, is reported with a WARN naming the package and rewritten instead of exiting 26. A digest in neither place (another distro, a `shasum` host, whose legacy value is perl's digest) still exits 26, and the message now says that a prior sha equal to `sha256sum $(command -v sha256sum)` on the host that wrote it names no build: take the build from the sidecars' `git_hash`, then `rm build.sha`. The digest of any other solve build still exits 26.)* ⚠ *(2026-09-26, Q-844: the paths that exit 26 are the full enumeration, `--branch` and `--sub-branch`; the last two ran no check before this date. `--merge` never exits 26 on this account: it prints `MERGE_BUILD_SHA=MISMATCH` and proceeds.)* ⚠ *(2026-09-26, Q-848: those three paths also exit 26, with `ERROR: build.sha is malformed`, when `build.sha` is present but not exactly 64 lowercase hex digits (optionally followed by a newline, or by a space or tab and the rest of that line as `sha256sum` writes it), and leave it untouched; before this date they overwrote it as on a first run. An empty `build.sha` is still treated as a first run. Recovery: restore it from the run's archive, OR `rm build.sha` once the build is known from the sidecars' `git_hash`, OR `SOLVE_ALLOW_BUILD_MISMATCH=1`, which rewrites it.)* *(2026-11-03, FV2-E2 D1432, Codex F04-001#9: when the binary's own digest cannot be measured (no sha256 tool, a failed popen, an unparsable digest) the three paths now exit **26** with `BUILD_SHA_GATE=UNMEASURED` instead of warning and starting unguarded; `SOLVE_ALLOW_BUILD_MISMATCH=1` proceeds as before. D1437, Codex F04-001#10: a failed write, flush, fsync or close of `build.sha.tmp` leaves no `build.sha` (it used to rename an empty stamp into place and print `CREATED`).)* |
| **27** | **LOCK file held by live process** — concurrent `solve` invocation on same cwd refused. Recovery: kill the conflicting process OR use a different cwd. Stale locks (dead PID or different hostname) auto-reclaimed. A `solve.lock` that names no owner (an empty file, or anything but `<pid> <host>` with a positive pid) is not reclaimed: the run is refused with exit 27 and `ERROR: solve.lock exists but names no owner …` until the file is removed by hand. |
| **28** | **`--merge` cannot raise RLIMIT_STACK** — `setrlimit` could not raise to unlimited or to ≥64MB hard cap. External-merge spill would silently SIGSEGV. Recovery: run `ulimit -s unlimited` in shell before `solve --merge`. |
| **29** | **Disk-space pre-check failed** — projected required bytes for `SOLVE_NODE_LIMIT` exceed free bytes in cwd's filesystem. Recovery: move to a larger filesystem, OR `SOLVE_SKIP_DISK_CHECK=1` if you're confident the projection is wrong. |
| 30 | Logic error (decode failed mid-record; depth mismatch; iterator stack overflow); `--verify` with `VERIFY=ERROR` (framing mismatch, reserved bit set, zero records); `--verify-rule2`, `--verify-9th-six`, `--verify-wrap-parity` on a zero-record file; `--c3-min` on a zero-record file (`C3MIN=ERROR`); no SHA-256 tool on PATH in the modes listed under the table; `--verify-shard-manifest` when the manifest cannot be opened — or auto-verify-solutions FAIL after merge (C1-C5 violation). For auto-verify case: do NOT archive solutions.bin; investigate. |
| **31** | **Disk-IOPS pre-check failed** (task #107, retooled #115) — the projected fsync-wait would consume too large a fraction of the estimated enum wall (default cap 25%). The gate runs a **concurrent** probe (`min(threads,32)` pthreads measuring *aggregate* fsync/sec, so it adapts to the box — 64 vs 128 cores — and to the storage's real parallel throughput, not a single-thread number), projects expected fsyncs (`node_limit / 1.4e7 / SOLVE_FSYNC_BATCH_SIZE`) against estimated wall (`node_limit / (threads × 1e7)`), and refuses if `fsync_wait / est_wall > 0.25`. (The earlier revision gated on a raw single-thread "below 1000 fsync/sec" threshold, which mis-fired on an SSD-backed disk — 218/sec single-thread but 2464/sec concurrent.) Canonical enum's per-shard/.budget/.dfs_state/per-thread-checkpoint fsyncs bottleneck on slow storage. The probe result is recorded in `canonical-host-fingerprint.json` under `disk_iops`. Recovery: put the run-dir on an SSD-backed disk, OR `SOLVE_SKIP_IOPS_CHECK=1` (skip probe) / `SOLVE_ALLOW_SLOW_IOPS=1` (probe + proceed). |
| **34** | **Resume-shape contract violation** (2026-07-17) — a live `*.dfs_state` frontier is present and `resume_contract.txt` records a different thread count or depth than this run's, or (since 2026-11-01, FV2-E1) has no well-formed `threads=`/`depth=` pair (`RESUME_CONTRACT=MALFORMED`; a blanked line used to read as a match). Kill/resume byte-reproducibility is only asserted for same build + same shape. Recovery: rerun with the stamped `SOLVE_THREADS`/`SOLVE_DEPTH`, or `SOLVE_RESUME_SHAPE_OVERRIDE=1` (voids byte-reproducibility for that dir). |
| 50 | **Regression-test / internal-consistency failure** — a phase failure in `--regression-test` / `--double-regression-test` (a sha mismatch there is **60**; corrected 2026-10-22, CX-35V-J), or a startup King Wen self-check failure (`solve.c` has 26 lines with `return 50;` ("19 `return 50` sites" until 2026-12-02, CX-37H-F); e.g. `solve.c:43453-43456`, a `--regression-test` full-enumeration phase failing in `dir_full`; and `solve.c:44329`, the `e2_kw_pin` King Wen self-check). ⚠ Row corrected 2026-09-01: this row previously attributed code 50 to a `--selftest` sha mismatch. `--selftest` returns **40** on sha mismatch (`solve.c:40923-40927`), not 50. |

**Subcommand-specific exit codes** (distinct from the enum-path codes above): `--merge`, `--merge-layers` and the end-of-enumeration merge exit **35** when the input is an enumeration that has not finished, with `MERGE_INPUT=INCOMPLETE` (Q-881, 2026-09-27; see `--merge`). *(2026-10-02, Q-888 (4), batch 33: the same three paths also exit **35** with `MERGE_INPUT=LEGACY_PROMOTED_SUSPECT` when a sub-branch's `INTERRUPTED` line is finished only by a `[v3.1 promoted]` line, the signature a binary older than CX-235 left when it promoted a stopped cell's partial shard; relaunching the enumeration there walks the cell again and clears it; see `--merge`.)* An enumeration launch, `--merge`, `--merge-layers` or the end-of-enumeration merge also exits **35**, with `MERGE_OVERRIDE=REFUSED`, when `SOLVE_MERGE_ALLOW_INCOMPLETE=1` meets a run at canonical scale or one whose budget cannot be determined (Q-881 follow-up, lane HAJ, 2026-09-27; see `--merge`). `--branch`, and `--sub-branch` on its single-threaded path, exit **36** with `BRANCH_OUTPUT=PARTIAL` when a signal or the time limit stopped the run; the partial set is under the `.partial` names (Q-888 (1), lane B31, 2026-10-01; see `--branch`). *(2026-10-03, Q-941, batch 36: `--merge`, `--merge-layers` and the end-of-enumeration merge exit **20** with `MERGE_INPUT=UNRECOGNIZED_STATUS` when a checkpoint line names a sub-branch with a status that is not `EXHAUSTED`, `BUDGETED`, `COMPLETE` or `INTERRUPTED`; there is no override; see `--merge`.)* No SHA-256 tool on PATH (`sha256sum` / `shasum`): **30** from `--selftest`, `--selftest-resume`, `--selftest-resume-d3`, `--validate-canonical`, `--regression-test`, `--double-regression-test`, `--emit-shard-manifest` and `--verify-shard-manifest`; **10** from `--merge` and the enumeration modes. `--validate`, `--analyze` and `--c3-dist` do not use 10 and 20: an absent, unmappable or malformed file is exit **1**. `--validate` prints `VALIDATE=FAIL` when it read the records, and no `VALIDATE=` line when it stopped at the open or at the header (absent file, bad magic, unsupported version).
- `--validate-canonical`: **33** sha mismatch, **40** enum error, **30** no SHA-256 tool on PATH (in addition to 0/2/10).
- `--selftest-resume-d3`: **41** sha mismatch (regression signal), **42** vacuous gate (kill never fired / no frontier), **40** leg or merge failure (in addition to 0/10/30).
- `--disk-precheck`: **5** identity mismatch (wrong disk), **6** insufficient capacity, **7** read-write smoke test failed (in addition to 0/1/2).
- `--preflight`: returns the first failing in-process gate's code (24 / 29 / 31), else 0.
- `--canonical-config` / `--validate-launcher-config`: **25** = unknown scale or bad arg count
  (distinct from the enum-path sub-canonical gate that also uses 25; disambiguated by which
  subcommand was invoked and by the stderr message — see those subcommands' sections).
- `--validate-launcher-config`: **34** = known scale that publishes no PSB, so there is nothing
  to validate (not an error; see that subcommand's section).

## EXAMPLES

**Run the canonical 11.2T enumeration (matches sha `0c0fe37c…`):**

```
ulimit -s unlimited
SOLVE_DEPTH=3 SOLVE_NODE_LIMIT=11200000000000 SOLVE_PER_SUB_BRANCH_LIMIT=70723196 \
SOLVE_DFS_ITERATIVE=1 SOLVE_DFS_CHECKPOINT=1 SOLVE_THREADS=128 \
solve 0 128
```

> ⚠️ **Corrected 2026-09-01 — the `ulimit` line used to sit *after* the assignments,
> which silently discarded all six of them.** An assignment prefix applies only to the
> single command it precedes, and `ulimit` is a *regular* builtin (not one of POSIX's
> special builtins), so the assignments died with it and `solve` on the next line
> inherited none. Measured on this tree, running the old block verbatim:
> `env | grep -c '^SOLVE_'` = **0**, identical under `bash` and under `dash`. The run
> that followed took the built-in defaults — depth **2** (`solve_depth`, `solve.c:1576`) and no node
> limit — i.e. an unbounded depth-2 enumeration on the wrong lineage, with no error
> raised. With `ulimit` moved above, the same measurement returns **6**.

Wall: ~2.1h on a 128-core VM. Output: `solutions.bin` (24.3 GB) +
sha256 + meta.json.

**Verify an existing canonical against the spec:**

```
solve --verify solutions.bin
```

Wall: ~30-60 min on a 128-core VM for the 100T canonical (102 GB).

**Quick visual sanity check (first 5 records as Unicode hexagrams):**

```
solve --show 5 --format glyph
```

**Reproduce a single first-level branch:**

```
ulimit -s unlimited
SOLVE_DEPTH=3 SOLVE_NODE_LIMIT=2000000000000 SOLVE_PER_SUB_BRANCH_LIMIT=631456644 \
SOLVE_DFS_ITERATIVE=1 SOLVE_DFS_CHECKPOINT=1 SOLVE_THREADS=128 \
solve --branch 22 0 0 128   # (22,0) is a valid first-level branch (see --list-branches);
                            # ⚠ corrected 2026-08-21: this example named branch (4 0), which is
                            # not in the valid set — the solver prunes it at depth 1 and exits 1.
                            # Found by the execution lane (scripts/exec_lane.sh) running the
                            # documented example verbatim.
```

**Merge shards into a final solutions.bin:**

```
export SOLVE_TEMP_DIR=/mnt/work/merge_scratch
solve --merge
```

**Run the self-test gate before any commit:**

```
solve --selftest
# Expect: sha 403f7202a33a9337b781f4ee17e497d5c0773c2656e16fa0db87eeccd6f3332e
```

**Two-path regression check (5.6T scale):**

```
export SOLVE_REGRESS_DIR=/mnt/work/regress
solve --double-regression-test 5600000000000    # argv is a node BUDGET, not a directory
```

## FILES

**Reads:**
- `sub_*.bin` — shard files (depth-2 or depth-3 naming) in CWD or
  the path implied by subcommand argument.
- `sub_*.bin.budget` — per-shard budget sidecar (one int64 per line:
  the `SOLVE_PER_SUB_BRANCH_LIMIT` under which the shard was last
  written). Read by `promote_orphaned_shards` to gate the orphan-
  promotion path; mismatch refuses promotion and forces re-walk
  through `.dfs_state` LOAD (Outlier #5 mitigation). Strict-default
  since 2026-05-25; override with `SOLVE_ALLOW_MISSING_BUDGET_SIDECAR=1`. *(2026-10-02, Q-888 (4), batch 33: a shard whose sub-branch has an `INTERRUPTED` line and whose only finishing checkpoint line is a `[v3.1 promoted]` one is not treated as done at startup, whatever its sidecar says: the resume un-marks the cell with a `WARN` naming the shard, promotion refuses it (Q-619 #2), and the cell is walked again; its flush replaces the shard. The override does not change that.)* *(2026-10-02, Q-941, batch 33: a shard with no gzip header is also refused when any of its records is not well formed (see `SOLVE_FSYNC_BATCH_SIZE`); and a refused shard whose cell still has a `.dfs_state` is not re-walked by the relaunch but refused again by the LOAD path with `TRUNC_SHARD_RESUME=REFUSED`, exit 32, until the shard is restored or it and the `.dfs_state` are removed.)*
- `solutions.bin` (when verifying / analyzing / showing).
- `checkpoint.txt` and `checkpoint_t<N>.txt` (resume state for interrupted runs; the workers' lines are in the per-thread files).
- `*.dfs_state` (per-sub-branch DFS-frame sidecars when
  `SOLVE_DFS_CHECKPOINT=1`). **v2 sidecar layout, and the zero-yield flag (added 2026-09-25, Q-730).** A v2 sidecar is one `DFSCheckpointState_v2`, 440 bytes: magic the 32-bit value `0x44465353` in host byte order (on disk, on the little-endian hosts this project runs on, the bytes `53 53 46 44`, ASCII `SSFD`), `format_version` 2, the 34 stack frames and state arrays, then `prior_budget` (int64, byte offset 400), `prior_nodes_walked` (408), `prior_solutions_found` (416), and `reserved2[16]` (424–439). Since `075931f4` (2026-09-05, Q-414), `reserved2[0]` is a **flags byte**. Bit 0, `DFS_V2_FLAG_YIELD_ATTESTED` (0x01), means that `prior_solutions_found` holds the cell's solution count captured before the shard flush, so a 0 there really means zero yield. Bits 1–7 are undefined. **Reader rules (since 2026-09-25, Q-732):** the flags byte at offset 424 attests only when the whole byte equals `DFS_V2_FLAG_YIELD_ATTESTED` (0x01); any other non-zero value, 0xFF included, is read as not attested and the `[dfs-v2] READ` line ends in `WARN: unknown flag bits, yield NOT attested`. (Before Q-732 the reader masked bit 0 and ignored the rest, so such a byte read as attested.) A file stamped `format_version` 2 must be exactly 440 bytes: a longer one is refused with `WARN: dfs_state_read_v2: <file> is stamped v2 but longer than 440 bytes`, falls through to the v1 reader, which refuses it too, and its cell is walked from node 0. **Frame domain (Q-627, 2026-09-27):** the reader also refuses a v2 sidecar whose live frames `0..sp` or filled `seq` prefix are out of domain, because the walk uses them as array indices: `step` must run consecutively from frame 0 and lie in [1, 32], `p` in [0, 31], `orient` in {0, 1}, `prev_tail` in [0, 63], `bd` and `wd` in [0, 6] on every frame below the top one, the top frame's `phase` must be 0 (ENTER), and `seq[0 .. 2·step_top − 1]` must lie in [0, 63]. A refusal prints `WARN: dfs_state_read_v2: <file>: <field> out of domain at index <i>; refusing to resume from a corrupted or foreign sidecar`, falls through to the v1 reader as above, and the cell is walked from node 0; in the measured case the walked cell ended with the same shard as the resumed one. The top frame's `bd`/`wd` and `seq` from `2·step_top` on are not checked: the walk writes them before it reads them, and they can hold stale or unset bytes. (Before Q-627 these fields were copied unchecked, and an out-of-domain frame indexed outside `nodes_at_depth`, `seq` or `budget`.) The `#167` resume guard resumes a cell whose `sub_*.bin` is absent only when all three hold: the v2 resume is active, the flags byte equals `DFS_V2_FLAG_YIELD_ATTESTED`, and the count is 0. Any other shard-less sidecar is discarded and its cell walked from node 0. `sizeof`, magic and `format_version` did not change, so a pre-fix binary reads a new sidecar exactly as before (it ignores `reserved2`). **Scope:** v1 sidecars and v2 sidecars written before `075931f4` have the flag clear. A fixed binary therefore still re-walks their zero-yield cells, and Q-732's equality rule does not change that: a clear byte is never an attestation, and nothing in an unflagged sidecar can be upgraded to one after the fact. That includes every sidecar in the June-8 560 T archive, so any resume or extension of it at a higher budget re-walks its zero-yield cells by design (58.8 % of its cells; [CAMPAIGN_METHODOLOGY.md](CAMPAIGN_METHODOLOGY.md) §7 rule 9). Gate: `scripts/selftest_resume_167_gate.sh` (`RESUME_167_*` tokens; its `--battery` mutants M7 and M8 plant a 0xFF flags byte and a 576-byte v2 sidecar and require the refusal; [DEVELOPMENT.md](DEVELOPMENT.md)).
- `build.sha` — sha256 of the binary that last touched this cwd. ⚠ *(2026-09-26, Q-837: only a `build.sha` written from 2026-09-26 on; an older one holds the `sha256sum` tool's digest, see the exit-26 row.)* ⚠ *(2026-09-26, Q-848: read as exactly 64 lowercase hex; a present file that is not is refused, see the exit-26 row.)*
  Read on canonical-enum dispatch; mismatch exits 26 unless
  `SOLVE_ALLOW_BUILD_MISMATCH=1`.
- `shard_manifest.txt` — auto-verified at canonical-enum startup
  (exit 22 on MISSING / SHRUNK / DIVERGED, and on shards it does not name unless `enum_incomplete.txt` marks a run in progress and nothing else failed) unless
  `SOLVE_SKIP_AUTO_MANIFEST=1`.

**Writes:**
- `solutions.bin` — canonical sorted-deduplicated output.
- `solutions.sha256` — first line: sha256 of the logical (decompressed) `solutions.bin` stream, then the file name. Then `#` metadata lines, always written: date,
  `Build: src <source sha> (git: <hash>)`, the unique-orderings count, the resume-mode flags and `SOLVE_RESUME_HISTORY`; the enumeration path also writes record-format, node, branch, budget and thread lines. No host line is written.
- `solutions.meta.json` — record count, format version, encoding,
  generation timestamp, generator commit (when GIT_HASH was passed
  at build).
- `sub_*.bin` — per-sub-branch shards during enumeration.
- `sub_*.bin.budget` — per-shard budget sidecar (auto-written by
  `flush_sub_solutions` / `flush_sub_solutions_d3` after the shard
  rename).
- `sub_*.bin.provenance.json` — per-shard provenance sidecar
  (write-utc, binary sha [copied from `build.sha`, so the `sha256sum` tool's digest before 2026-09-26, Q-837], host fingerprint, budget, nodes explored,
  records emitted, status, append-only `writes[]` array tracking
  extension history). Auto-emitted by the same flush sites; auto-
  detects extension when prior `final_per_sub_branch_limit` < current.
  Task #102 (metadata equivalence) 2026-05-26.
- `solutions.provenance.json` — aggregate provenance written by
  `--merge` and by the full-enum auto-merge path. Rolls up
  shard-level provenance across the campaign (shard count by status,
  budget distribution, extensions observed, binary/git/host
  fingerprint sets, cumulative node + record counts, earliest +
  latest write UTCs). Comparable via `--compare-provenance`.
- `solutions.analytics.txt` — optional captured output of
  `solve --analyze solutions.bin` post-merge; opt-in via
  `SOLVE_MERGE_RUN_ANALYZE=1`.
- `results_P_O.json.<utc>.bak` — per-branch run analytics archive
  (auto-renamed before each `--branch` run's `results_P_O.json` to
  preserve extension-run history).
- `checkpoint_t<N>.txt` — running enumeration state for resume, one file per worker thread (default mode and `--branch`). `checkpoint.txt` holds only the lines written for shards promoted at startup and the line a `--sub-branch` run appends. A resume and `--merge` read both.
- `progress.txt` — human-readable progress reporting.
- `solve.lock` — PID + hostname LOCK file. Held for the duration of
  any canonical-enum invocation; refuses concurrent invocations on
  the same cwd (exit 27). Stale locks (dead PID or different host)
  are auto-reclaimed. Override: `SOLVE_SKIP_CANONICAL_LOCK=1`. A lock file that names no owner is not reclaimed (exit 27, see EXIT STATUS).
- `build.sha` — sha256 of the running binary (from 2026-09-26; earlier binaries wrote the `sha256sum` tool's digest, Q-837), written at canonical-
  enum startup if absent (and, from 2026-09-26, Q-844, at `--branch` / `--sub-branch` startup). Future invocations cross-check. *(Since 2026-09-27, Q-866: on the enumeration path a FIRST `build.sha` is written after the shard-manifest check, so a run refused with exit 22 leaves none; the check itself still runs before it and refuses a mismatch with exit 26. A legacy tool digest, or a mismatch or malformed file under `SOLVE_ALLOW_BUILD_MISMATCH=1`, is still rewritten at the check.)*
- `shard_manifest.txt` — auto-emitted at promotion/startup (after
  `promote_orphaned_shards`) and at the end of the enumeration, finished or stopped by a signal or the time limit (Q-877, 2026-09-27) — those two points
  only, not after every flush (`auto_emit_shard_manifest_default`, solve.c:49966 and solve.c:50409) — unless
  `SOLVE_SKIP_AUTO_MANIFEST=1`.
- `solve.binary.snapshot` — copy of the running solve binary, captured
  at canonical-enum startup (unless `SOLVE_SKIP_BINARY_SNAPSHOT=1`). *(Since 2026-09-27 it is written after the lock, `build.sha` and shard-manifest checks, so a run refused with exit 27, 26 or 22 leaves no snapshot. Before that it was written first, and a refused run left a snapshot of a binary that never enumerated there.)*
  Forensic artifact for cross-build reproduction.
- `temp_sorted_*.bin` and `temp_merge_records_<pid>.bin` — external-sort chunks and the deduplicated-record temp in `SOLVE_TEMP_DIR`
  during `--merge`; `solutions.bin.tmp` (`solutions_<p1>_<o1>.bin.tmp` for `--branch`) — the output before it is checked and renamed, removed when the merge fails.

**Note on temp file hygiene:** failed `--merge` runs may leave
`*.tmp` orphan files. solve.c's `--merge` skips them automatically
on retry — every shard-listing loop drops names containing `.tmp`.
External cleanup is not required but is a disk-hygiene best practice.

## REPRODUCIBILITY

- The default action and `--branch` / `--sub-branch` produce
  byte-identical sha256 across thread count (above a minimum) and merge
  mode (in-memory vs external), given matching solver version and inputs, per-cell budgets (a parallel `--sub-branch` run under one global `SOLVE_NODE_LIMIT` varies its record set between runs — solve.c's determinism note) and a sha taken over decompressed bytes (gzip framing varies with zlib version and level — [PARTITION_INVARIANCE.md](PARTITION_INVARIANCE.md); Codex final review, F12-003#12) —
  that much is the partition-invariance theorem (abstract merge model; the implementation bridges B1–B4 are assumed, lean/README §"Tier 3")
  ([PARTITION_INVARIANCE.md](PARTITION_INVARIANCE.md)), which is about
  partition granularity and says nothing about hardware or region.
  **Across hardware and region the guarantee is scoped, not absolute:** it
  holds *within the tested toolchain class*
  ([SOLUTIONS_FORMAT.md](SOLUTIONS_FORMAT.md) §Reproducibility;
  [DEVELOPMENT.md](DEVELOPMENT.md):1665). ⚠ [CORRECTED 2026-09-04 — this read
  "a host-level drift event is on the record, and at 1T scale
  CAMPAIGN_METHODOLOGY.md:604-607 notes that moving between hosts *in the
  same SKU class* can change the sha". **No host-level drift event is on the
  record**: the 1T pair once cited as one is two per-cell budgets, measured
  on one binary and one host 2026-09-04
  ([CORRECTIONS.md](CORRECTIONS.md) §"2026-09-04 — the 1T anchor pair was two
  per-cell budgets"). The scope above is a statement of what has been tested,
  not of an observed failure.] The
  strongest expectation a third-party reproducer should hold is same VM size
  class, same region, at 11.2T and above
  ([CAMPAIGN_METHODOLOGY.md](CAMPAIGN_METHODOLOGY.md):648-651).
  *(Scope restored 2026-09-01: this bullet asserted byte-identity across
  hardware and region without qualification.)*
- Canonical sha256 anchors are recorded in
  [CANONICAL_HASHES.md](CANONICAL_HASHES.md). The selftest sha
  `403f7202…` MUST be preserved by every commit; the pre-push gate (`scripts/pre_push_compile_gate.sh`: compile + `--selftest` sha) fails otherwise.
- `--verify` is a constraint check, not a sha check — it tests
  that the file's records satisfy the spec, regardless of which
  solver produced them.
- `--analyze` is non-deterministic in output formatting (some
  histogram reports use double precision); its raw counts are
  deterministic. *(2026-09-26, follow-up to CX-161: the §[7] and §[15] best triples and the §[8] and §[15] 4-subset lists no longer depend on the thread count or on thread timing. Ties go to the lexicographically smallest triple, and each list holds the lexicographically smallest rows in sorted order, which is what one thread always printed. Before this, two runs of one binary could print different lists and best triples; the counts were the same.)* *(2026-11-14, engine batch 2, CX-37C-O, from Codex F04-003#15 and F04-003#12: if a section's result is withheld or cut short because a memory allocation or a checkpoint read failed, it prints `SKIPPED`. The run then ends `==== analyze INCOMPLETE … ====` and `ANALYZE=INCOMPLETE`, exit 1, not `analyze done`, exit 0. Section 20's `KW complement` lines come from the record the stream pass identified as King Wen, not from record 0, and are not printed when King Wen is absent. A run with no failure on a file that holds King Wen at record 0 prints the same output as before.)*
- `--prove-*` results are deterministic but do not produce
  sha-anchored artifacts.

## PERFORMANCE

Approximate wall-clock on a 128-core Spot VM (AMD EPYC 9V45, 128 vCPU)
with `SOLVE_DFS_CHECKPOINT=1`:

| Subcommand / scale | Wall | Notes |
|---|---|---|
| `--selftest` | ~5 sec | Runs on 4 threads internally |
| `solve 0 128` at d3 11.2T | ~2.1 h | Tier 1 canonical (campaign-scale tier — see [LARGE_SCALE_CAMPAIGNS.md](LARGE_SCALE_CAMPAIGNS.md); not the `tier-1` scoring axes above) |
| `solve 0 128` at d3 100T | ~11-19 h | 100T canonical; varies with sub-branch yield distribution |
| `solve 0 128` at d3 560T | ~7.1 days (171.5 h incl. eviction defers) | 560T canonical — completed 2026-06, re-verified 2026-06-30 (`9a968fa2…`, 10.525 B records) |
| `--branch p o 0 128` at d3 100T | ~12-15 min | One first-level branch |
| `--verify` on 102 GB solutions.bin | ~30-60 min | I/O bound on Standard HDD |
| `verify.py --jobs 128` on 102 GB | ~25-30 min | Python parallel verify |
| `--merge` on 60K shards (414 GB raw) | ~2-3 h | Standard HDD I/O bound |
| `--analyze` on 102 GB | ~30-60 min | OpenMP-parallelized |

Single-thread `--branch p o 0 1`: ~22M nodes/sec on the AMD EPYC 9V45.
*(Architecture corrected 2026-09-01 in both lines above: the processor underlying
the 128-core VM size is AMD EPYC 9V45 (96-core, 128-vCPU), per
[DEPLOYMENT.md](DEPLOYMENT.md):296, which names the specific part. Both lines read "Zen 5 Turin" before, and that label was right at the family level.)*
⚠ *(Corrected 2026-11-19, CX-37G-H: this note ended "which retracts the earlier Zen-5-family attribution these two lines carried." DEPLOYMENT.md said so on 2026-09-01 and took it back on 2026-09-25 (Q-763, CX-125): the 9V45 is the cloud part of the Zen 5 "Turin" generation. The 2026-09-01 edit named the part more exactly; it did not fix a wrong family.)*
Multi-thread saturates at ~2.5B nodes/sec on 128 threads.

## SEE ALSO

- [SPECIFICATION.md](SPECIFICATION.md) — formal C1–C5 constraint definitions
- [SOLUTIONS_FORMAT.md](SOLUTIONS_FORMAT.md) — binary output format
- [CANONICAL_HASHES.md](CANONICAL_HASHES.md) — sha256 anchors
- [PARTITION_INVARIANCE.md](PARTITION_INVARIANCE.md) — reproducibility theorem
- [DEVELOPMENT.md](DEVELOPMENT.md) — build instructions + invariants
- [DEPLOYMENT.md](DEPLOYMENT.md) — Azure VM sizing + deployment patterns
- [BRANCHES_EXPLAINED.md](BRANCHES_EXPLAINED.md) — what branches and sub-branches mean
- `solve.py` — Python companion for analysis and verification (`verify.py`,
  distributional analysis subcommands, extended-selftest driver)

## NOTES

**Always set `ulimit -s unlimited`** before running large
enumerations or ASan-instrumented builds. main()'s frame can
exceed the default 8 MB stack limit at depth 3 with 128 threads.
A pre-`main()` constructor (added 2026-05-06 task #75) warns at
startup if RLIMIT_STACK is below the build's recommended threshold.

**Memory:** the hash table sizes at 2^N slots × 32 bytes per
thread, defaults to 512 MB/thread. At 128 threads that's 64 GB
of RAM. Need at least ~80 GB system RAM for safe operation at
the canonical budgets. The 128-core VM has 256 GB
([DEPLOYMENT.md](DEPLOYMENT.md):197, :1163, :1187) — still ample.
*(Corrected 2026-09-01: this read 384 GB.)*

**Single C source file:** all functionality lives in `solve.c`
per the project's standing rule. No new `.c` files allowed; new
analysis tools become subcommands instead. **Host byte order (Q-627, 2026-09-27):** solve.c builds only for a little-endian host, and its 192-bit counter type `F1U192` must be exactly 24 bytes; two `_Static_assert`s refuse anything else at compile time, because those counters and their checkpoints are written in native byte order.

**License:** see [LICENSE.md](../LICENSE.md). solve.c links only to
glibc, pthread, m, gomp, and **zlib** (`-lz`); no third-party C dependencies
beyond the system zlib, which the project treats as a native library.
*(Corrected 2026-09-01: the list omitted zlib and so could not provision a
build host. Measured — `gcc -O0 -fopenmp -o solve solve.c -lm -lpthread`
fails with 13 undefined references (`gzopen`, `gzread`, `gzseek`, `crc32`,
`compress2`, `uncompress`, …); adding `-lz` links at rc 0. Confirmed at
solve.c:333 (`#include <zlib.h>`) and in the binary's own printed build line,
solve.c:40366: `gcc -O3 -pthread -fopenmp -o solve solve.c -lm -lz`.)*

## HISTORY

Recent material changes (full record in [HISTORY.md](HISTORY.md)):

- 2026-05-26 Metadata equivalence retool (task #102) landed:
  - Per-shard `.provenance.json` sidecar (append-only `writes[]` array;
    captures budget, nodes, records, status, binary sha (the `sha256sum` tool's digest until 2026-09-26, Q-837), host fingerprint,
    write-utc per write; auto-detects extension on subsequent writes)
  - Aggregate `solutions.provenance.json` written by `--merge` and
    full-enum auto-merge (campaign-level rollup; comparable across paths)
  - `--compare-provenance A.json B.json` subcommand for structural
    equivalence (normalizes timestamps + host fingerprints)
  - `SOLVE_MERGE_RUN_ANALYZE=1` opt-in for post-merge `--analyze` capture
  - Per-branch `results_P_O.json` archived to `.<utc>.bak` on extension
    runs (preserves first-write analytics)
- 2026-05-25/26 v3.1 hardening + dummy-proof defaults landed:
  - Sub-canonical hard-gate (exit 25) on `SOLVE_NODE_LIMIT < 1T`
  - LOCK file `solve.lock` (exit 27)
  - `build.sha` provenance gate (exit 26)
  - `.budget` sidecar strict-default (Outlier #5)
  - Auto-emit + auto-verify `shard_manifest.txt` (exit 22) with new
    `--emit-shard-manifest` / `--verify-shard-manifest` subcommands
  - Phase E.2 resume invariants re-landed (exit 21)
  - Auto-selftest on canonical-enum startup (exit 24)
  - Auto-raise `RLIMIT_STACK` at `--merge` (exit 28)
  - Auto-`solve --verify` after `--merge` (exit 30 on C1-C5 fail)
  - Disk-space pre-check (exit 29)
  - `solve.binary.snapshot` capture
  - `SOLVE_DFS_ITERATIVE` + `SOLVE_DFS_CHECKPOINT` default to 1 at
    canonical scale (`SOLVE_NODE_LIMIT >= 1T`)
  - `SOLVE_RESUME_HISTORY` env var for forensic continuity notes
- 2026-05-07 added `--show` for visual sample inspection
- 2026-05-06 fixed all_top stack-buffer-overflow at line 12058
  (#54); selftest sha `403f7202…` preserved
- 2026-05-06 added pre-main constructor `check_stack_ulimit()`
  (#75) to warn on insufficient RLIMIT_STACK
- 2026-05-04 added C3 complement-distance check to `--verify`
  (#66)
- 2026-05-01 fixed `completed_sub_key` bit overlap in depth-2
  resume path (commit d11bc0d); depth-3 was unaffected
- 2026-04 11.2T canonical established (sha `0c0fe37c…`); 100T
  canonical established (sha `915abf30…`)

## Knowledge-compiler and verifier flags — derived from `solve.c`, 2026-08-26

Every entry below is derived from the flag's actual `strcmp` site in `solve.c`, with the
line number given so a reader can check it. Where `solve.c` carries its own `Usage:` string
that string is reproduced verbatim and is authoritative; where it does not, the entry states
only what the parse site establishes — kind, arity and value type — and says nothing about
semantics it cannot support. **A confident wrong sentence in a CLI doc is worse than a
missing one**, so unknowns are left explicitly unknown. *(2026-09-27, Q-852: every `--kc-*-selftest` refuses any argument with exit 2 and a `<MODE>_ARGS=REFUSED` line (for example `KC_SELFTEST_ARGS=REFUSED`). `--kc-midn`, `--kc-oocverify`, `--kc-g-build`, `--kc-g-check`, `--kc-g-check-layer`, `--kc-t-build`, `--kc-t-check`, `--kc-o3-cert`, `--kc-ar2`, `--kc-ladder-verify` and `--kc-scan` refuse an unknown option, a value-less option or an extra positional the same way; `--kc-g-status`, `--kc-t-cert` and `--kc-extremal list` refuse an argument after their last one; and `--kc-build`, `--kc-count`, `--kc-enum`, `--kc-enum-desc` (DIR), `--kc-unrank`, `--kc-rank`, `--kc-member`, `--kc-repr` (DIR and one more) and `--kc-sample` (DIR COUNT SEED) refuse a positional beyond those. Before that each was accepted and silently ignored.)* *(2026-09-27, Q-864, Q-865: a value-taking `--kc-*` option given twice is refused with exit 2 and `<MODE>_ARGS=REFUSED` (`--kc-oracle` also prints `KC_ORACLE=ERROR`, `--kc-scan` `KC_SCAN=FAIL` and `--kc-scan-merge` `KC_SCAN_MERGE=FAIL`), where the last one used to win. Every `--kc-cache-mb` must be a whole number in 0..4194304 (0 = the default), every `--f1-pairs` and `--kc-midn` / `--kc-oocverify` N in 1..31, `--kc-layers A B` and `--kc-local-max` in 0..31, `--kc-roundtrips` in 1..100000000, `--kc-chi2-samples` in 1..1000000000, `--kc-limit` 0 or more, `--kc-dump` 0 or more, the `--kc-oracle` `--kc-c3-max` -1 or more, and the `--kc-sample` COUNT 1 or more and SEED an unsigned decimal; they were read with `atoi`/`atoll`, which took `9x` as 9 and `abc` as 0.)* *(2026-10-01, Q-326 item 2: the out-of-core ladder reader, which every `--kc-*` query uses at n=31, refuses a manifest that declares n=31 with any tuple other than the production one, start exit 0, pairs 1..31 in order and budget (2,8,13,7,1), with exit 2 and a stderr line naming the fields. It used to check only that the budget summed to n, so a ladder built over another start or budget would have been answered as though it were the King Wen universe. Reduced-n ladders are unaffected.)*

### Subcommands

#### `--kc-ar2-selftest`

Dispatched as a subcommand at `solve.c:39228`; takes **none**.
`solve.c` carries no `Usage:` string for it, so no argument grammar is asserted here.

#### `--kc-build`

Dispatched as a subcommand at `solve.c:39356`; takes **see code**.
Run without DIR it prints `Usage: solve --kc-build DIR [args] [--f1-pairs N] [--kc-c3-max T] [--kc-limit M] [--kc-ooc] [--kc-cache-mb MB] [--kc-class-uniform] [--kc-record]` (from a shared `%s` template, which is why no literal `Usage:` string names it). *(2026-11-14, Codex final review F12-003#15: this said solve.c carries no `Usage:` string for it)*

#### `--kc-cert-selftest`

Dispatched as a subcommand at `solve.c:39205` (the `--kc-cert-selftest` dispatch line); takes **none**.
`solve.c` carries no `Usage:` string for it, so no argument grammar is asserted here.

#### `--kc-count`

Dispatched as a subcommand at `solve.c:39367`; takes **see code**.
Run without DIR it prints `Usage: solve --kc-count DIR [args] [--f1-pairs N] [--kc-c3-max T] [--kc-limit M] [--kc-ooc] [--kc-cache-mb MB] [--kc-class-uniform] [--kc-record]` (from a shared `%s` template, which is why no literal `Usage:` string names it). *(2026-11-14, Codex final review F12-003#15: this said solve.c carries no `Usage:` string for it)*

#### `--kc-g-status`

```
Usage: solve --kc-g-status GDIR
```

Reports what ladder artifacts a directory actually holds — which prefix (`g`, `t` or `f1c5`), how
far its manifest reaches, and whether a finalize marker is outstanding. **Read-only; it builds
nothing and writes nothing.** It errors rather than reporting an empty ladder when `GDIR` contains
no manifest at all, because "no artifacts" and "a ladder at layer 0" are different facts and a
status tool that conflates them is worse than no status tool.

Added with the Stage-G build telemetry (#119) so that an interrupted build can be inspected without
inferring its state from file mtimes.

#### `--kc-g-check-layer`

```
Usage: solve --kc-g-check-layer K GDIR FDIR [--kc-ooc] [--kc-cache-mb MB]
```

Verifies a **single** g-layer `K` against the f ladder in `FDIR` rather than re-walking the whole
ladder — the identity gate applied at one layer. Use it to localise a suspected corruption to a
specific layer after `--kc-g-selftest` or a full verify reports a mismatch, and to re-check one
layer after a resume without paying for the whole pass.

#### `--kc-g-build`

```
Usage: solve --kc-g-build GDIR [--f1-pairs N] [--kc-g-ooc] GDIR: the g-ladder directory (g_layer_NN.bin + g_manifest.txt). Full-31 needs its own 8.27 TB (MEASURED; `du -sb GDIR`). This is 2.5x the f ladder, NOT the same size class -- a 4 TB disk is not enough, and neither is an 8 TB disk shared with f. Provision >= 10 TB for GDIR alone. n <= 22 builds in-memory (v1); n >= 24 or --kc-g-ooc streams out-of-core (v2 default; SOLVE_F1_OOC_FORMAT=v1 override) with eviction resume 
```
*Grammar reproduced from `solve.c:39002`.*

**Progress output on stderr (this builder also serves `--kc-t-build`; `pfx` is `g` or `t`).** Two
line kinds carry byte and time accounting, and the distinction between them matters when reading a
long build:

```
[kc-g-seg] SEGMENT_START utc=... seg_bytes_w=0 seg_sec=0
[kc-g-hb]  <utc> layer k=.. pass=1/N masks=../.. (..%) entries_out=.. read=..GB write=..GB
           windows=.. elapsed=..s seg_bytes_w=.. seg_bytes_r=.. seg_sec=.. mono_viol=..
[kc-g-seg] layer k=../N SEGMENT seg_bytes_w=.. seg_bytes_r=.. seg_sec=.. layer_bytes_w=..
           layer_sec=.. adopted=0|1 mono_viol=..
```

* `read=` / `write=` are **per layer** and reset at each layer boundary — `F1C5OocIo io` is declared
  inside the per-layer loop. They are what the layer table consumes; do not difference them across a
  boundary.
* `seg_bytes_w` / `seg_bytes_r` / `seg_sec` are **cumulative since this process started**, in raw
  bytes and seconds. `seg_bytes_w` is monotone: it never decreases within one process, so a fall is
  never a legitimate reading. A restart begins a new segment with a fresh `SEGMENT_START` line and
  `seg_sec` back near zero — an explicit boundary, not a mid-run drop.
* `mono_viol` counts readings that went backwards anyway. It must be `0`. It is printed rather than
  clamped, because silently repairing the symptom would destroy the evidence of an accounting bug.
* `adopted=1` marks a layer already complete on disk and skipped, which correctly contributes zero
  bytes to the segment.

A layer's rate is the sum over its segments, so process downtime drops out — that is the point of
emitting seconds alongside bytes rather than only at layer completion, and it is what separates a
slow layer from an interrupted one. Background and the falsifiable proofs: `roae-private/`
`STAGET_PER_SEGMENT_INSTRUMENTED.md`.

**Environment.** These are read by the ladder builders and were previously undocumented:

| variable | default | effect |
|---|---|---|
| `SOLVE_KC_G_HEARTBEAT_SEC` | `300` | Seconds between `[kc-*-hb]` heartbeats. `<= 0` disables both the heartbeat and the pass-boundary announcements. An unparsable value is refused with exit 2 (2026-09-27, lane HE; it used to disable them too). stderr-only and sha-neutral. |
| `SOLVE_KC_CACHE_MB` | `2048` | LRU block-cache size for the out-of-core layer reader, when `--kc-cache-mb` is not given. `0` falls back to the default rather than disabling the cache; a negative, non-numeric or above-4194304 value is refused with exit 2 (2026-09-27, lane HE). |
| `SOLVE_KC_G_STOP_AT_K` | `0` | Probe hook: stop the **g** ladder build after reaching layer `k`. Clamped to `[0, n]`. A ladder stopped this way is INCOMPLETE and says so on stderr. Needs the out-of-core builder (`--kc-g-ooc`); the in-memory build refuses a positive value. *(2026-11-04, CX-36N-B, Codex final review F12-003#13.)* |
| `SOLVE_KC_T_STOP_AT_K` | `0` | The same hook for the **t** ladder build; it needs `--kc-ooc`, and the in-memory build refuses a positive value. |
| `SOLVE_KC_SCRATCH` | `/tmp` | Base directory under which the `kc` selftests `mkdtemp` their scratch dir. Not to be confused with the standard `TMPDIR` (default `/tmp`, also used when it is empty or longer than 4,000 characters): `--selftest` makes its `solve_selftest_XXXXXX` scratch directory there and exits **10** before enumerating if it cannot, and the digest helpers make their temp files there *(added 2026-11-03, Codex F12-019#8)*. |

#### `--kc-g-check`

```
Usage: solve --kc-g-check FDIR GDIR [--kc-ooc] [--kc-cache-mb MB] FDIR: an f (forward) retained-layers dir (--kc-build or Stage F); GDIR: the matching g ladder (--kc-g-build). Verifies, for EVERY layer k, sum over canonical masks of orbit * sum f*g == N, plus g(0,root) == N — 31 exact identities at full-31 (V3), integrity checks on the FILES: any consistent transition DAG satisfies them.
```
*Grammar reproduced from `solve.c:39076`.*

#### `--kc-g-selftest`

Dispatched as a subcommand at `solve.c:39001`; takes **none**.
`solve.c` carries no `Usage:` string for it, so no argument grammar is asserted here.

#### `--kc-ladder-selftest`

Dispatched as a subcommand at `solve.c:39203`; takes **none**.
`solve.c` carries no `Usage:` string for it, so no argument grammar is asserted here.

#### `--kc-member`

```
Usage: solve --kc-member DIR "e,x,..."
```
*Grammar reproduced from `solve.c:39418`.*

#### `--kc-midn`

```
Usage: solve --kc-midn N [--kc-roundtrips R] [--kc-chi2-samples M]
```
*Grammar reproduced from `solve.c:38971`.*

#### `--kc-o3-rank` / `--kc-o3-unrank`

Dispatched together at `solve.c:39038`. `solve.c` carries one `Usage:` template for both,
naming `--kc-trace` and `--kc-bracket` (`solve.c:39041-39052`; the subcommand and its third
positional are `%s` slots filled in at print time), which renders as:

```
Usage: solve --kc-o3-rank FDIR GDIR "e,x,..." [--kc-trace] [--kc-bracket] [--kc-ooc] [--kc-cache-mb MB]
Usage: solve --kc-o3-unrank FDIR GDIR RANK [--kc-trace] [--kc-bracket] [--kc-ooc] [--kc-cache-mb MB]
```

Rank and unrank in the ratified citable order **O3** over the C1&C2&C4&C5 SUPERSPACE;
both ladders are required. The two modifiers each add an emission:

* `--kc-trace` prints one `#o3-trace` row per placement (the f·g descent trace TR-12 Q3 /
  EW-1 ride on) and then the whole-line token **`KC_O3_TRACE=OK|FAIL`** — `OK` when every
  per-step flow identity (sum of `g` over all admissible successors equals `g` of the parent)
  and both endpoint identities (`g(s_0) = N`, `g(s_n) = 1`) held exactly, so that
  `product(p_i)` telescopes to `1/N`; `FAIL` otherwise, with an `ERROR: [kc-o3] trace
  identities FAILED` line on stderr and exit **1**.
  `KC_O3_TRACE` is printed at `solve.c:24851` (rank) and at `solve.c:24889` (unrank),
  where the trace additionally runs an unrank→rank round-trip. The
  token exists because the trace's own summary line used to say `FAILED` while the command
  still exited 0, so a harness row could pass on "it ran" (F-5 D2).
* `--kc-bracket` emits the rank r−1 / r / r+1 neighbour certificate (TR-12 Q1).

Unknown options are **rejected** with exit **2**, never ignored — see *Rejected near-miss
spellings* below for why that sentence is in this document.

#### `--kc-o3-selftest`

Dispatched as a subcommand at `solve.c:39037`; takes **none**.
`solve.c` carries no `Usage:` string for it, so no argument grammar is asserted here.

#### `--kc-oocverify`

```
Usage: SOLVE_KC_CACHE_MB=64 solve --kc-oocverify N [--kc-roundtrips R] [--kc-scratch DIR]
⚠ **The cache size must come from the `SOLVE_KC_CACHE_MB` environment variable.** With the
default cache this subcommand exits **71**, and `--kc-cache-mb` is **silently ignored here** —
measured 2026-09-11: rc 71 both with the default and with `--kc-cache-mb 64`, rc 0 with
`SOLVE_KC_CACHE_MB=64`. *(2026-11-04, CX-36N-B, Codex final review F12-003#14: since Q-852 `--kc-cache-mb` is no longer ignored but refused: after `N` only `--kc-roundtrips` and `--kc-scratch` are read, and anything else exits 2. The environment variable is still the only way to set the cache.)* The usage line above omitted this until then, which is the likeliest
reason a working verifier had three mentions and zero invokers repo-wide.
```
*Grammar reproduced from `solve.c:38986`, the `--kc-oocverify` dispatch line.*

#### `--kc-oracle`

```
Usage: solve --kc-oracle FDIR BIN [BIN...] [--kc-c3-max T] [--kc-dump K]
             [--kc-expect-count DEC] [--kc-oracle-repr]
             [--kc-cert-out FILE] [--kc-ooc] [--kc-cache-mb MB]
```
H1 merge oracle: streams `solutions.bin` files (plain or gzip) against the f
ladder in `FDIR` and checks membership (f-ladder), adjacent dedup + O3 order, and
count conservation. The first `K` counterexamples are dumped; `--kc-cert-out`
writes an optional JSON certificate, re-verifiable via `--verify-certificate`.
**Exit 0 PASS / 1 FAIL**. `KC_ORACLE=ERROR` exits **2** when nothing was streamed (a usage error, no input file, or an f ladder that does not open) and **1** when a stream was opened and could not be read through.
*Grammar and description reproduced from `solve.c:26424`.*

**Verdict token, added 2026-09-11 (F-5 round 3 §5 F).** The last line of stdout is a whole-line
`KC_ORACLE=PASS|FAIL|ERROR`, consumable with `grep -qx`. `ERROR` is the **could-not-measure** value
and is never agreement: at least one input stream was not checked at all (unreadable, bad magic,
wrong container version, or a short read mid-stream), so there is no verdict over its contents.
`FAIL` means the records *were* streamed and a check on them failed, or a requested
`--kc-cert-out` could not be written. Until this landed the subcommand emitted **no token at all**,
and the human-readable `[kc-oracle] VERDICT:` line was printed *above* the certificate block — so a
certificate that failed to write exited 1 with `VERDICT: PASS` as the last verdict on stdout. The
certificate block now runs first. Guarded by `scripts/kc_writer_devfull_gate.sh` (probe
`oracle_cert`).

⚠ **Added 2026-09-07 (Q-410).** The flag was dispatched at `solve.c:39202` and
printed the grammar above, and this reference had **no section for it** — only
prose mentions and a section for the neighbouring `--kc-oracle-selftest`. GATE 2
passed throughout, because it compares the *set of flag names* and the name does
appear in prose. A flag can be present and its signature entirely undocumented.

#### `--kc-oracle-selftest`

Dispatched as a subcommand at `solve.c:39201`; takes **none**.
`solve.c` carries no `Usage:` string for it, so no argument grammar is asserted here.

#### `--kc-rank`

```
Usage: solve --kc-rank DIR "e,x,..."
```
*Grammar reproduced from `solve.c:39405`.*

#### `--kc-repr`

```
Usage: solve --kc-repr DIR "e,x,..." [--kc-c3-max T]
```
*Grammar reproduced from `solve.c:39426`.*

#### `--kc-scan-selftest`

Dispatched as a subcommand at `solve.c:39206`; takes **none**.
`solve.c` carries no `Usage:` string for it, so no argument grammar is asserted here.

#### `--kc-selftest`

Dispatched as a subcommand at `solve.c:38969`; takes **none**.
`solve.c` carries no `Usage:` string for it, so no argument grammar is asserted here.

#### `--kc-t-build`

Dispatched as a subcommand at `solve.c:39166`; takes **see code**.
Run without FDIR TDIR it prints `Usage: solve --kc-t-build FDIR TDIR [--kc-ooc] [--kc-cache-mb MB]` (from a shared `%s` template, which is why no literal `Usage:` string names it). *(2026-11-14, Codex final review F12-003#15: this said solve.c carries no `Usage:` string for it)*

#### `--kc-t-cert`

```
Usage: solve --kc-t-cert OUT.json Emits the t-unit node-accounting convention certificate: pins what the t-ladder counts (valid oriented prefixes; root counted; joint pair+orientation branching; dead ends counted) and verifies it byte-exactly against the independent brute DFS at n=9 (EXHAUSTIVE, every stored state) with n=13 spot totals. The SOLVE_NODE_LIMIT mapping is NOT claimed here (W0-D worke
```
*Grammar reproduced from `solve.c:39151`.*

#### `--kc-t-check`

Dispatched as a subcommand at `solve.c:39166`; takes **see code**.
Run without FDIR TDIR it prints `Usage: solve --kc-t-check FDIR TDIR [--kc-ooc] [--kc-cache-mb MB]` (from a shared `%s` template, which is why no literal `Usage:` string names it). *(2026-11-14, Codex final review F12-003#15: this said solve.c carries no `Usage:` string for it)*

#### `--kc-t-selftest`

Dispatched as a subcommand at `solve.c:39150`; takes **none**.
`solve.c` carries no `Usage:` string for it, so no argument grammar is asserted here.

#### `--kc-unrank`

```
Usage: solve --kc-unrank DIR RANK [--kc-record [--kc-c3-max T]]
```
*Grammar reproduced from `solve.c:39372`.*

`--kc-c3-max` is read only by the `--kc-record` class-representative step, so it is
accepted **only together with** `--kc-record`. Given without it, the run is refused
with exit **2** and nothing is computed (`… does not accept: --kc-c3-max (--kc-c3-max
needs --kc-record here)`). Until 2026-09-24 it was accepted and silently ignored
(RCQ02 F4, Q-765); `scripts/q326_kc_query_surface_gate.sh` pins both arms.

### Modifiers

| flag | arity | parsed at | sets |
|---|---|---|---|
| `--kc-bracket` | none (boolean) | `solve.c:39061` | `o3bracket` |
| `--kc-cert-out` | 1 string | `solve.c:26444` | `cert_out` |
| `--kc-chi2-samples` | 1 integer | `solve.c:38980` | `M` |
| `--kc-class-uniform` | none (boolean) | `solve.c:39305` | `class_uniform` |
| `--kc-dump` | 1 integer | `solve.c:26443` | `dump_max` |
| `--kc-expect-count` | 1 string | `solve.c:26445` | `expect` (since 2026-10-22 also written into the certificate as `"expect_count"` and re-applied by `--verify-certificate`, CX-35V-I) |
| `--kc-g-ooc` | none (boolean) | `solve.c:39019` | `gooc` |
| `--kc-oracle-repr` | none (boolean) | `solve.c:26440` | `check_repr` |
| `--kc-record` | none (boolean) | `solve.c:39306` | `want_record` |
| `--kc-roundtrips` | 1 integer | `solve.c:38979` | `R` |
| `--kc-scratch` | 1 string | `solve.c:38996` | `scratch` |
| `--knuth-dump-prefix` | see code | `solve.c:42122` | — |
| `--r11-verify` | see code | `solve.c:42629` | — |
| `--rc1c-verify` | see code | `solve.c:42602` | — |

### Rejected near-miss spellings

Three strings appear in `solve.c` that are **not** flags and are documented here so that a
reader who types one learns why it is refused rather than concluding it is a feature. Each is
a one-character near-miss of a real modifier, and each names the reason the parser now
fails **closed**: until 2026-09-08 an unrecognised modifier on these three subcommands was
silently ignored, so the misspelling ran the command *without* the behaviour asked for and
still printed an `OK` token (Codex KCQ03 #4). The remedy was not to accept the misspelling
but to reject every unknown option with exit **2**, and the comments at the rejection
sites record the specific string that had been observed.

| typed | meant | subcommand | rejected at | what it used to do |
|---|---|---|---|---|
| `--kc-alt` | `--kc-alts` | `--kc-profile` | `solve.c:32929-32935` | ran with 0 `#alt` rows and `KC_PROFILE=OK` |
| `--kc-braket` | `--kc-bracket` | `--kc-o3-rank` / `--kc-o3-unrank` | `solve.c:39048-39055` | ran with 0 bracket lines and exit 0 |
| `--kc-witnes` | `--kc-witness` | `--kc-extremal` | `solve.c:38212-38219` | produced `KC_EXTREMAL=OK` with no witness |

The rejection message lists the accepted modifiers for that subcommand, so the correction is
on screen. None of the three is parsed anywhere, and none should be added to a script: a
harness that matches `KC_PROFILE=OK` / `KC_EXTREMAL=OK` / exit 0 would, before the fix,
have passed on exactly the run that did not do what its row claimed.

## Q-OY1 / Q-992 scorer — added 2026-10-09

The scorer and two-language gate of the pre-registered Q-OY1 / Q-992 tests. This section sits at the end
of the file so that no line of this document that other files cite by number moves.

### --qoy-verify

```
solve --qoy-verify KW|FILE
```

The C side of the two-language gate for the pre-registered Q-OY1 / Q-992 statistics
([reports/evidence/qoy1_q992/PREREGISTRATION.md](../reports/evidence/qoy1_q992/PREREGISTRATION.md) §2 and §7.1).
With `KW` it prints one line for the King Wen sequence; with `FILE` it prints one line per
ordering in the file (64 whitespace-separated integers per line, each line a permutation of 0..63).
Each line reads `qoy X=… W=… T=… A=… D=… NSAME=… CONSISTENT=YES|NO IDS=<32 coset ids>`, followed by
`QOY_VERIFY_N=<count>`. The SPEC side is `solve.py --qoy-verify`, and `solve.py --qoy-gate <binary>`
compares the two byte-for-byte. It takes exactly one argument; anything else is refused with exit 2
and `QOY_VERIFY_ARGS=REFUSED`, and an input line that is not a permutation is refused with exit 2 and
`QOY_VERIFY_INPUT=REFUSED`. Sha-neutral. Population scoring: `SOLVE_KNUTH_SCORE_QOY` below. Results:
[LITERATURE_RULES_POPULATION_TESTS.md](LITERATURE_RULES_POPULATION_TESTS.md) §"Addendum (2026-10-09): two pre-registered tests that came back UNINFORMATIVE".

### Environment variable

| Variable | Default | Effect |
|---|---|---|
| `SOLVE_KNUTH_SCORE_QOY` | 0 | `=1` (with `SOLVE_KNUTH_SCORE=1`): score the pre-registered Q-OY1 / Q-992 statistics per canonical leaf ([reports/evidence/qoy1_q992/PREREGISTRATION.md](../reports/evidence/qoy1_q992/PREREGISTRATION.md) §2): `X` (cross-boundary trigram-swap adjacencies, 0..11), `D` (circular gap dispersion of the eight H16-coset-0 pair slots, 0..504), and the descriptive `W`, `A`, `NSAME` and coset-0 slot occupancy. Prints the raw weighted sums `QOY_RAW_SC`, `QOY_RAW_QC` and `QOY_RAW_N` and the `qoy_hist` and `qoy_occ` lines at full precision so that runs can be pooled; `QOY_LEAVES_SCORED`; the counters `QOY_W_NOT6_LEAVES`, `QOY_INCONSISTENT_LEAVES` and `QOY_CLAMPED` (each must be 0 on a C1 population); King Wen's own values `QOY_KW_X` and `QOY_KW_D`, computed from the KW table; and one `[qoy …]` summary line per statistic. Ground truth / two-language gate: `--qoy-verify`. Estimator-only, sha-neutral. |

## Pilot A C8-screen scorer — added 2026-10-11

The scorer and two-language gate of the pre-registered Pilot A screen: a family of 1,349 label-free
slot and adjacency statistics (the boundary and entry membership counts under all 651 order-16 XOR
subgroups, the eight trigram relations across the 31 slot boundaries, and the positional structure of
the difference wave, the yang-count walk, the pair yang-sum classes and the trigram content of the
slots), counted and frozen in the private pre-registration before any measurement. This section sits
at the end of the file so that no line of this document that other files cite by number moves. None
of the four paths below reads the King Wen table: King Wen's values come only from
`solve.py --c8-kw`.

### --c8-verify

```
solve --c8-verify FILE
```

The C side of the two-language gate. `FILE` holds orderings, 64 whitespace-separated integers per
line, each a permutation of 0..63 whose every slot is a C1 pair. One line per ordering,
`c8 v1 … v1349` (the 1,349 member values in the frozen member order), then `C8_VERIFY_N=<count>`.
The SPEC side is `solve.py --c8-print`, and `solve.py --c8-verify <binary>` compares the two
byte-for-byte. Anything but exactly one argument is refused with exit 2 and `C8_VERIFY_ARGS=REFUSED`;
an input line that is not a C1 permutation, or one on which a member is undefined, is refused with
exit 2 and `C8_VERIFY_INPUT=REFUSED`. There is no `KW` argument. Sha-neutral.

### --c8-list

```
solve --c8-list members|subgroups
```

`members` prints the member table, one `id TAB stratum TAB lo TAB hi` line per member (the declared
range); `subgroups` prints the 651 order-16 subgroups, each as its comma-joined sorted 16-tuple, in
the canonical order. With the final newline removed, the two outputs hash (sha256) to the frozen
`MEMBER_LIST_SHA256=529fb27a…` (as amended by amendment 1 A1; the frozen value was `486cac40…`) and `SUBGROUP_LIST_SHA256=44e8a16b…`. Any other argument is refused
with exit 2 and `C8_LIST_ARGS=REFUSED`.

### --c8-null0

```
SOLVE_KNUTH_SEED=<u64> solve --c8-null0 N
```

The pair-only null N0: `N` uniform draws from the orientation-explicit orderings of the 32 C1 pairs
with (63, 0) pinned in slot 1 (Fisher–Yates over the 31 free pairs, a fair orientation coin per free
pair; the pairs come from the reversal/complement rule, not from the King Wen table). Single-threaded,
so the output is a function of the seed alone. `SOLVE_KNUTH_SEED` is required (no default stream;
refused with exit 2 and `C8_NULL0_SEED=REFUSED`), and `N` must be one positive decimal integer
(else exit 2 and `C8_NULL0_ARGS=REFUSED`). Prints `C8_NULL0_DRAWS`, `C8_NULL0_SEED`,
`C8_NULL0_NOT_C1` (must be 0) and then the same block as the estimator below, every draw with weight 1.

### Environment variable

| Variable | Default | Effect |
|---|---|---|
| `SOLVE_KNUTH_SCORE_C8` | 0 | `=1` (with `SOLVE_KNUTH_SCORE=1`): score the 1,349 Pilot A members per canonical leaf of `--estimate-knuth`. Prints `C8_MEMBERS=1349`; the raw weighted sums `C8_RAW_SC`, `C8_RAW_QC` and `C8_RAW_N` at full precision so that runs can be pooled; `C8_LEAVES_SCORED`; `C8_CLAMPED`, the number of values outside a member's declared range (each is binned at the nearer end; the pre-registration requires 0); `C8_UNDEFINED`, the number of member evaluations whose reference definition is undefined (an empty position set; 0 on every C1 ordering); and one `c8_hist <member-id> <value> <sum_w> <sum_w2>` line per non-empty bin, the squared-weight twin giving the delta-method SE of any tail mass; then one `c8_hcnt <member-id> <value> <leaves>` line per non-empty bin, the number of scored leaves in it (the pre-registration's leaf-count condition counts leaves, which weighted sums cannot give). No King Wen line. Ground truth and two-language gate: `--c8-verify`. Estimator-only, sha-neutral. |

## S5 same-layer join — added 2026-10-15

### --kc-midjoin

```
solve --kc-midjoin FDIR GDIR OUTDIR [--kc-layers A B] [--kc-walk KW|"e,x,..."]
                   [--kc-tdir TDIR] [--kc-top K] [--kc-kw-f-tsv PROFILE.tsv]
                   [--kc-masks-out DIR] [--kc-read-mb MB] [--kc-inflate-threads T] [--kc-force]
solve --kc-midjoin-selftest
```

**S5**, the same-layer streaming join (design by Claude Fable 5.1, built by Claude Opus,
2026-10-15; backlog Q-822). Layer *k* of the f and g ladders holds the canonical states
`s = (cm, lastc, rid)` with `popcount(cm) = k`, and exactly `f(s)·g(s)` full walks cross `s`.
`--kc-g-check` sums that identity over a layer and checks it equals the walk count `N`. This
subcommand reads the same identity out **per mask** and **per state**, in one sequential pass
over the f and g layer files in step. Nothing here is new mathematics.

Per layer it computes:

- **Which pair-sets carry the mass.** For every canonical mask,
  `W_k(cm) = orbit(cm) · Σ f·g` over the states stored in both ladders. That is the exact number
  of full walks whose depth-*k* pair-set lies in the orbit of `cm`, and `Σ_cm W_k(cm) = N` on
  every layer (`MIDJOIN_CUT_IDENTITY`). The JSON gives the top-K masks, Lorenz masses (top 1, 10,
  100 and 1000 masks, and the top 1 %, 10 % and 50 % of masks, each rounded up), a log2
  histogram of `W`, the entropy of `W/N` (a display-only double), and the walk's own mask: its
  `W`, its 1-based rank by descending `W` (ties by ascending mask), and the mass below and equal.
- **The walk's percentile among the layer-k states.** `f(s)` is compared with the walk's own
  `f` and counted as exact integer triples `(lt, eq, gt)` under three weightings: `state` (one per
  stored canonical state), `orbit` (`orbit(cm)` per state, i.e. raw states) and `mass`
  (`orbit·f·g` per state, i.e. walks). Only the `mass` weighting has a known null: its mid-rank
  `(lt + eq/2)/N` averages exactly 1/2 over a uniformly random walk. The `state` and `orbit`
  weightings do not, because any walk tends to pass through well-trodden states. The same triples
  are given for `g(s)` and for the through-mass `w(s) = orbit·f·g`. All three range over the
  f-stored states, and a state with no g entry reads `g = 0`.
- Also: a histogram of `f` under the three weightings, binned by bit length and the three bits after the leading one
  (linear eighths of the leading mantissa, not equal 1/8-octave bins — Codex FV-S5-C#23), so any other walk can be
  bracketed later without another pass; the dead-state count (`f > 0`, `g = 0`, the same number
  as `--kc-dead-census`'s `dead_states`); and the g-only count (g keys with no f partner, the
  stored-domain superset of `GT_LADDER_FORMAT.md`).

`--kc-tdir` adds a third stream with the per-mask search-cost marginal `orbit · Σ f·t`. The t
ladder has f's geometry, and a mismatch is a failure. Without it the `t` block is `null`.

**Options.** `--kc-layers A B` is the half-open range `[A, B)`; the default is `[0, n+1)`, so
layer `n` (the degenerate `Σ f = N` layer) is included. `--kc-walk` defaults to `KW`, which
needs a full-31 ladder; a reduced instance takes an explicit walk, `2n` hexagrams, entry then
exit per pair. The walk must be a member. `--kc-top` is K for the top lists (default 64).
`--kc-kw-f-tsv` takes a `--kc-profile` table of the same walk (for example the committed
`reports/evidence/tr12/banked_n31_20260922/q3_profile_exact.tsv`) and requires its `f` and `g`
columns, and its entry and exit hexagrams, to equal the values read from the ladders at every
layer from 1 up. The table must carry every step `1..n`; one that does not is refused before any
layer streams (`MIDJOIN=FAIL:kw-tsv-incomplete`, exit 1), so `MIDJOIN_KW_F_PIN=OK` means every
requested layer from 1 up was pinned (layer 0 has no row and reads `SKIP` in its own JSON). A
difference is `MIDJOIN_KW_F_PIN=MISMATCH`, and the run stops.
`--kc-masks-out DIR` writes the full per-mask table of each layer to
`DIR/midjoin_masks_<kk>.bin` as `nm × (u32 mask, 3 × u64 W)`, little-endian. Its sha256 goes
into the JSON. This dump is off by default, is meant to stay on the machine that ran it, and is
about 2.5 GB over a full-31 run.

**Reader.** The layer files are read from `F1C5_LAYER_FORMAT.md` directly, not through the
out-of-core block cache. In a v2 file every key block comes before every value block, so a
pass that reads keys and values in step has two cursors per file. Each section is therefore read
in `--kc-read-mb` windows (default 64 MB), and a seek happens once per window rather than once
per block. `--kc-inflate-threads 0` decodes on the merge thread. This is the reference path.
`T ≥ 1` gives each ladder one producer thread that reads the windows and inflates batches of `T`
blocks in parallel into a bounded ring. The default is `min(2, nproc/3)`. Both paths call the
same fetch and decode code in the same block order, and the selftest requires their JSON to be
byte-identical. A v2 file's block size is taken from its header, as the format document requires.
Opening never aborts: a bad header, a size that is not the format's, a corrupt index or a short
read is a `FAIL:<reason>` token. All ladder files are opened read-only, and no result is written
outside OUTDIR (and `--kc-masks-out`); the binary-digest helpers use a scratch file `/tmp/solve_exesha_<pid>` / `/tmp/solve_msha_<pid>` (Codex FV-S5-C#18).

**Outputs**, all in OUTDIR:

- `midjoin_layer_<kk>.json`, one per layer, schema `midjoin_v1`. Integers that can exceed 2⁵³
  are decimal strings. Five lines describe the run rather than the result: `resume_key`,
  `inputs`, `provenance` (engine identity, UTC times, wall seconds, bytes read, reader settings),
  `masks_dump` and `summary_row`. Every other line is result, and is what the byte-identity gates
  compare.
- `midjoin_summary.tsv`, one row per layer: `k n_masks n_states f_KW P_f_state P_f_orbit P_f_mass
  P_g_mass P_w_mass top1_share top10_share kw_mask_rank kw_mask_P_mass wall_s MB_s`. The `P_*`
  columns are mid-rank doubles for display; the JSON holds the integers. The file is regenerated
  from the JSONs at the end of every run.
- `midjoin_progress.json`, rewritten atomically at the start and end of each layer and every
  60 s during it (bytes read, rate, a layer ETA) — checked once every 4,096 masks, so the interval is
  at least 60 s, not exactly 60 s (Codex FV-S5-C#19). A wrapper should key on its `layer` field, not
  on its age. The heartbeat also goes to stderr.

**Resume and failure.** The unit of resume is one layer. A layer's JSON reaches its final name
only by tmp, fsync, rename. On restart, a layer whose JSON has the same `resume_key` (instance,
`N`, input file names and sizes, walk, K, whether the dump was asked for, and the engine identity:
`SOURCE_SHA`, or the running binary's sha256 when that is `unknown`) prints
`MIDJOIN_LAYER=<k>:RESUMED` and is skipped. A JSON with another key is refused,
`MIDJOIN=FAIL:stale-result-<k>`, and the file is left alone. `--kc-force` recomputes every
layer. At most one layer is lost to a kill. ⚠ *(Scope, 2026-10-23, Codex FV-S5-K2#1/#3: the key binds the input files' NAMES and SIZES, not their content, and a resumed JSON is matched by its key and marker text, not re-parsed; so a same-size change to a ladder with OUTDIR retained is RESUMED. After any change to the inputs, recompute with `--kc-force` or check with `verify.py --check-midjoin`. When the engine identity is `unavailable` (no `SOURCE_SHA`, no sha256 tool) a matching key is not trusted and the layer is recomputed; `--kc-force` may be given once.)* Every requested layer's header and exact file size is
checked before any layer streams. Each of these stops the run with
`MIDJOIN_LAYER=<k>:FAIL:<reason>`, no new JSON for that layer (after a failed `--kc-force` rerun the previous
run's JSON stays; it is replaced only on success — Codex FV-S5-G#12), and exit 1: an f/g or f/t context
mismatch (refused before any stream, and printed as `MIDJOIN=FAIL:context-mismatch` alone — Codex FV-S5-C#21), a mask-list mismatch, a key out of order or outside its
domain, a zero f value, a g-only key at layer 0, an inflate error, a file size that is not the
format's, a short read, `Σ W ≠ N`, the stream never reaching the walk's state or reaching it with
another value than the point read, a pin mismatch, a profile table that is malformed or missing a
step, t geometry different from f's. A 192-bit
overflow exits 70, as everywhere in the engine. Nothing is warn-and-continue: a v1 layer whose header pad is not 0, a manifest that names a pair twice, a profile step/entry/exit that is not a plain decimal in range, and a `midjoin_progress.json` that cannot be written also stop the run (2026-10-23).

**Tokens**, whole lines on stdout: `MIDJOIN_LAYER=<k>:OK|RESUMED|FAIL:<reason>` per layer, then
`MIDJOIN_CUT_IDENTITY=OK|FAIL`, `MIDJOIN_KW_F_PIN=OK|MISMATCH|SKIP` and last
`MIDJOIN=OK|FAIL:<reason>`. Exit **0** only on `MIDJOIN=OK`; **1** on any failure; **2** on
usage, an unwritable OUTDIR (refused before any ladder is opened), a range outside `[0, n+1)`,
or a walk that is not a member. Unknown, repeated or non-numeric options are refused with
`KC_MIDJOIN_ARGS=REFUSED`.

`--kc-midjoin-selftest` builds n=9 and n=13 ladders in a scratch directory and checks:

- **G1**, at n=9: every `W_k(cm)`, every triple (f, g and w under all three weightings), the
  histogram, the dead count, the walk's f, g, w and t, and the per-mask f·t marginal, against an
  **independent forward brute force** over the whole prefix tree. The brute force has its own
  residual arithmetic and reads no ladder. Since 2026-11-07 (Q-1004, CX-36Y-B) G1 also checks the ORDER fields from the brute values alone: the descending order of the masks with ties by ascending mask (the order `masks.top` prints) and the walk mask's `n_gt`, `n_eq` and rank, for `W` and for the f·t marginal. Until then a mutant that reversed the tie order passed the selftest, and only `verify.py --check-midjoin` caught it (Fable's S5 M2 review, note N1).
- **G2**: `Σ W = N`, dead equals `--kc-dead-census`, `lt+eq+gt` equals the f entry count, and
  joined plus g-only equals the g entry count.
- **G3**, at n=9 and n=13: the streaming reader against an in-memory reader of the same layers
  (`kc_load` arrays and `kc_flookup` point reads), gated JSON byte-identical.
- **G4**: the same over v1 cut into 61-entry blocks, over v2 re-blocked at 61 entries per block
  with a 4 KB window (synchronous, 1-, 2- and 3-thread producers) and a 1 MB window (2-thread producers;
  Codex FV-S5-K2#17), and over v2 as the engine
  writes it.
- **G5**: the pin against the walk's own `--kc-profile` table, and its refusal of a table whose
  step-4 `f` is off by one.
- Negatives: a corrupted brute cell, and a corrupted JSON line, are caught.

It ends with `KC_MIDJOIN_SELFTEST=PASS|FAIL`, exit **0** / **1**, in a few seconds. It is
argv-dispatched only and **never** reached from `--selftest`, whose canonical sha is unchanged.
`tests.py::TestS5MidjoinQ822` adds the independent Python leg
(`verify.py --check-midjoin`, see VERIFY.md), the red tests (a rewritten g value, a stale JSON, a
context mismatch, a truncated layer, a pin off by one, and a `SIGKILL` mid-layer followed by a
byte-identical resume) and the argv refusals. `tests.py::TestS5MidjoinMutants` compiles five
source mutants of the accumulator (orbit weight dropped from `W`, the g cursor left in place on
an equal key, ties folded into `lt`, the walk's key built without its hexagram lift, the orbit
dropped from the mass weight). Each one turns the selftest red. A sixth, MJ-M6 (the sort's tie order reversed), is in `tests.py::TestBatchEngine1` and must turn both the selftest and `verify.py --check-midjoin` red (Q-1004, 2026-11-07). The TR-12 battery runs the mode itself as row `a0_midjoin` (`TR12_MIDJOIN`, CX-36Y-C, Q-1005): at n=9 on its own ladders, with a second leg on n=13 ladders it builds, each re-checked by `verify.py --check-midjoin`; above n=13 the row is `SKIP:full-pass-is-a-separate-run`.

**JSON schema (`midjoin_v1`).** Every key the files carry:

| key | meaning |
|---|---|
| `schema`, `n`, `k`, `start_exit`, `pl_hash`, `b0`, `N` | the instance, the layer and the walk count |
| `resume_key` | the string a restart compares (see Resume) |
| `inputs` → `f`, `g`, `t` → `file`, `bytes`, `format`, `n_masks`, `n_entries` | the three input layer files (`t` is `null` without `--kc-tdir`) |
| `provenance` → `source_sha`, `git`, `binary_sha256`, `utc_start`, `utc_end`, `wall_s`, `bytes_read_f`, `bytes_read_g`, `bytes_read_t`, `inflate_threads`, `read_mb`, `reader` | the run that wrote the file |
| `masks_dump` → `file`, `bytes`, `sha256` | the `--kc-masks-out` file of this layer, or `null` |
| `identity` → `sum_orbit_f_g`, `cut_identity` | `Σ_cm W_k(cm)`, equal to `N`, and `OK` |
| `walk` → `label`, `walk`, `state` (`cm`, `lastc`, `rid`, `raw_mask`, `raw_last`, `orbit`), `f`, `g`, `w`, `f_pin` | the walk, its raw and canonical state at depth k, its f, g and through-mass `w = orbit·f·g`, and the pin verdict (`OK` or `SKIP`) |
| `states` → `n_f`, `n_joined`, `dead`, `g_zero`, `g_only`, `n_entries_f`, `n_entries_g` | f-stored states; those with a g key; those with g = 0 (absent or zero); those with an explicit zero g; g keys with no f partner; the two entry counts |
| `states` → `f_pct`, `g_pct`, `w_pct` → `state`, `orbit`, `mass` | the `(lt, eq, gt)` triples; the `mass` entries are decimal strings |
| `states` → `f_hist_log2x8` → `state`, `orbit`, `mass` | `[bin, weight]` pairs; bin `8·(bits−1) + (the 3 bits after the leading one)`, or `8·(bits−1)` below 4 bits; integer only |
| `masks` → `n`, `n_nonzero_W`, `W_hist_log2` | the mask count, the masks with `W > 0`, and `[bitlength(W), count]` pairs |
| `masks` → `top` → `cm`, `orbit`, `W` | the K masks with the largest `W`, ties by ascending mask |
| `masks` → `lorenz` → `top1`, `top10`, `top100`, `top1000`, `top_1pct`, `top_10pct`, `top_50pct` | `[masks counted, their total W]` |
| `masks` → `entropy_bits` | `−Σ (W/N) log2 (W/N)`, a display-only double |
| `masks` → `kw` → `cm`, `orbit`, `W`, `rank`, `n_gt`, `n_eq`, `n_lt`, `mass_lt`, `mass_eq` | the walk's mask: its `W`, its 1-based rank, how many masks have larger, equal and smaller `W`, and the total `W` below and equal |
| `t` → `n_entries_t`, `sum_orbit_f_t`, `walk_t`, `top` (`cm`, `FT`), `kw` (`FT`, `rank`, `mass_lt`, `mass_eq`) | with `--kc-tdir` only: `FT = orbit·Σ f·t` per mask, its layer total (the number of search-tree nodes at depth ≥ k), the walk's t, the top K masks by `FT`, and the walk's mask among them; `null` otherwise |
| `summary_row` | this layer's row of `midjoin_summary.tsv`, tabs escaped |
| `MIDJOIN_LAYER` | `OK`, the last key; a file without it is not a finished layer |

`midjoin_progress.json` carries `layer`, `phase` (`start`, `stream` or `end`), `utc`, `bytes_f`,
`bytes_f_total`, `bytes_g`, `bytes_g_total`, `bytes_t`, `bytes_t_total`, `rate_MBs` and
`layer_eta_s` (the layer's remaining seconds, from the slower of the f and g fractions read).

**Environment.** `SOLVE_KC_MIDJOIN_KILL_AT=k` is a test hook: the process sends itself `SIGKILL`
halfway through the masks of layer `k`, so the resume path can be exercised on a ladder small
enough to stream in milliseconds (`tests.py` red test R6). Never set it on a real run. An
unparsable value is refused with exit 2.

What is not built: an intra-layer checkpoint (the largest full-31 layer is hours of g-side I/O),
and any run on the full-31 ladders. The full pass has not been run, and no result from it is
published.
