# 100T depth-3 canonical enumeration on a 128-core VM — archive

*Completed run 2026-04-20 00:45 UTC. **Superseded as deepest 2026-06-08 by 560T canonical `9a968fa21f74e36ad1d57b53453c867e1324ef9494856bd2a5d5f94ae3b5ee0e`** (10,525,271,997 orderings). 100T canonical remains the standing partition-invariance witness + sha anchor; see [`../../../documentation/CANONICAL_HASHES.md`](../../documentation/CANONICAL_HASHES.md) for the registry and [`../../../documentation/HISTORY.md`](../../documentation/HISTORY.md) "June 1-8, 2026" entry for the 560T campaign.*

**Date:** 2026-04-19
**VM:** one 128-core VM (256 GB RAM), recorded here as Spot; see the purchase-type note below
**Purpose:** First partial enumeration at 10× budget over the canonical
10T d3 run. Establishes a deeper partial sha, supersedes 10T as the
richest partial enumeration dataset.
**Solver build:** the log's stamp is `Build: Apr 19 2026 03:34:46 (git: unknown)`; the nearest commit is `edccb16` (07:49 UTC, just before launch), and `adf1505` (16:35 UTC, during the run) is docs-only (docs-only
follow-ups after; enumeration and merge semantics unchanged since the
10T d3 canonical was established — partition invariance guarantees
the 100T sha depends only on solver + inputs, not subsequent doc edits).

## Canonical sha (100T partition, 2026-04-19)

- **sha256**: `915abf30cc58160fe123c755df2495e7999315afcfc6ef23f0ae22da6b56c3c5`
- **Records (canonical unique orderings)**: **3,432,399,297** (~3.43 billion) <!-- re-corrected 2026-07-04: a 2026-05-30 doc pass changed this to 3,432,399,298 via bytes/32, but that quotient includes the 32-byte header; (109,836,777,536 - 32)/32 = 3,432,399,297, matching analyze section [1]/[28], solutions.meta.json, and the verify log. sha unaffected. See documentation/CANONICAL_HASHES.md section d3 100T. -->

- **Solutions.bin size**: 109,836,777,536 bytes (102.3 GB)
- **Pre-dedup records processed**: 13,832,832,979
- **Merge chunks produced**: 104, from 60,533 input shard files (external merge via a 2 TB SSD-backed scratch disk) *(corrected 2026-11-01: was "60,533", the input-file count; `enum_output.log.gz` says `104 sorted chunks created`, and 13,832,832,979 records / 134,217,728 per chunk rounds up to 104. See the note on merge chunks below. Codex F07-010#7, F12-020#10; [CORRECTIONS.md](../../documentation/CORRECTIONS.md) CX-36J-C.)*
- **Distinct from 10T sha** `f7b8c4fbf2980a169a203b17a6a92c3d175515b00ee74de661d80e949aa6187e` because 100T has a different `SOLVE_NODE_LIMIT` parameter. **DEPRECATION NOTE (added 2026-08-01):** that 10T d3 sha, and the 706,422,987 count derived from it, were **deprecated 2026-05-13** as a pre-resume-fix *undercount* (4,607 records short; resume loss does not explain the difference, see [`../20260418_10T_d3_fresh/README.md`](../20260418_10T_d3_fresh/README.md)); the current 10T d3 canonical is `b85c887128ce9881229741380a799c4e1608335df438cedc3da9e087fd94dbbc` / 706,427,594 records — see [CANONICAL_HASHES.md](../../documentation/CANONICAL_HASHES.md) §Deprecated. Every 10T figure in this file (including the ~4.86x ratio below) is computed from the deprecated undercount and is left as-published for the historical record. The 100T sha, count and analysis in this file are unaffected. Both were valid canonical references at their respective budgets at archive time (per [PARTITION_INVARIANCE.md](../../documentation/PARTITION_INVARIANCE.md), sha is a function of solver + inputs).

## Relationship to 10T canonical

100T d3 solution set is a **proper superset** of 10T d3's. Every ordering found in 10T (706,422,987) is also in 100T (because each sub-branch at 100T has 10× the budget and explores strictly more of its tree before hitting the node-budget ceiling). The increment over 10T reflects sub-branch trees that needed >63M but ≤631M nodes to surface their C3-valid configurations.

**Count comparison:**
- 10T d3: 706,422,987 canonical orderings
- 100T d3: **3,432,399,297** canonical orderings
- Ratio: **~4.86×** at 10× the node budget (diminishing-returns scaling — expected, since early sub-branches saturate quickly while deep/hard sub-branches need proportionally more budget to surface more orderings).

Expected count at launch was 1-2B; actual 3.43B exceeded the estimate.

## Run parameters

- Format version: 1
- Header size: 32 bytes
- Record size: 32 bytes
- `SOLVE_DEPTH=3`, 158,364 sub-branches
- `SOLVE_NODE_LIMIT=100000000000000` (100T)
- `SOLVE_THREADS=128` (all 128 cores)
- External merge: `SOLVE_MERGE_MODE=external SOLVE_TEMP_DIR=<scratch-dir>` (a 2 TB SSD-backed managed disk, attached for the merge and deleted after it)

## Timings

| Phase | Wall time | Wall seconds |
|---|---|---|
| Enumeration (158,364 sub-branches × 631M-node budget each, 128 threads) | **11h 22m 07s** | **40,927** |
| External merge (2 TB SSD-backed scratch disk) | **5h 25m 38s** | **19,538** |
| **Total (enum + merge)** | **16h 47m 45s** | **60,465** |

Projected at launch (2026-04-19 08:00 UTC): enum ~11h (**actual 11h 22m 07s ✓ on target**), merge ~2-3h (**actual 5h 25m 38s** — longer than projected; the 2-3h estimate was a rough guess, not a rigorous projection; 100T pre-dedup input at 13.8B records is ~10× the 10T input so ~10× merge time is realistic in retrospect), total ~13-14h (**actual 16h 48m** — a bit long but within tolerances).

**Enumeration complete (ENUMDONE fired 2026-04-19 ~19:20 UTC)**. Average rate ~2,445 M nodes/s over the run (largest printed rate 2,482 M/s). Node budget 158,364 × 631,456,644 = 99,999,999,970,416; the last progress line prints 100000.1B nodes. Final sub-branch (158,364/158,364, pair1=31 orient1=1 pair2=30 orient2=0) completed at 40,925s wall. All 158,364 sub-branches BUDGETED (hit per-branch node ceiling rather than exhausted).

## What's in this directory

| File | Size | Purpose |
|---|---|---|
| `solutions.sha256` | 80 B | sha256 digest (primary integrity check) |
| `solutions.meta.json` | ~710 B | format version, record count, generator, timestamp |
| `enum_output.log.gz` | ~MB | compressed enumeration stdout |
| ~~`external_merge.log.gz`~~ | - | **NOT PRESENT** (corrected 2026-08-01): this file was never produced or committed. The external-merge stdout, including the `ALL CONSTRAINTS VERIFIED` line, is inside `enum_output.log.gz`. |
| `README.md` | this file | run narrative + placeholders filled in |

## What's NOT in this directory (and why)

`solutions.bin` (actual 102.3 GB at 100T depth — exceeded the 30-65 GB estimate) is NOT archived here. It lives on the data disk (a 1.5 TB standard managed disk). The sha is the reproducibility anchor; regenerating the bytes is a ~17-hour compute task if ever needed (measured 16h 47m 45s enum+merge; see Timings) (partition invariance guarantees byte-identical reproduction).

## How to re-obtain `solutions.bin`

Option 1 - re-enumerate from scratch (budget **~17 h** on a 128-core Spot VM, per this run's own measured Timings table above: 11h 22m 07s enum + 5h 25m 38s merge = 16h 47m 45s. The "~13 hrs" this line previously carried was the pre-run projection, not the measurement):
```
ssh solver@<a 128-core VM (256 GB RAM) with a 1.5 TB disk>
SOLVE_DEPTH=3 SOLVE_NODE_LIMIT=100000000000000 SOLVE_THREADS=128 ./solve 0
SOLVE_MERGE_MODE=external SOLVE_TEMP_DIR=<scratch-dir> ./solve --merge
gzip -dc solutions.bin | sha256sum  # must equal 915abf30cc58160fe123c755df2495e7999315afcfc6ef23f0ae22da6b56c3c5
                                    # (this run predates #169 and wrote a RAW solutions.bin, for which plain
                                    #  `sha256sum solutions.bin` is correct; a re-derivation on current solve.c
                                    #  gets a gz-framed file, hence the gzip -dc form)
```

Option 2 — attach the data disk to a VM in the disk's own region and read it directly.

## Verification status at archive time

- `./solve --merge` internal post-validation: **PASS** ("ALL CONSTRAINTS VERIFIED" in merge log; 0 errors)
- King Wen present: YES (in merge-stage validation)
- All records C1-C5 valid: YES (0 errors across all 3,432,399,297 records) — see the C3 note below
- Sort order + dedup: OK (no duplicates, strict sort order)
- Independent `--verify` pass: **PASS** — *"VERIFY PASS: all 3432399297 records satisfy C1-C5, sorted, no duplicates"*, KW present. See `verify_output.log` in this directory.
- **C3 scope note (added 2026-08-01).** The archived `verify_output.log` was produced by the
  2026-04-19 binary, which checked **C1, C2, C4, C5 only** — its results block has no `C3 failures`
  line. The per-constraint C3 check was added to `--verify` on 2026-05-05 (commit `1267a8e`,
  "solve.c: add C3 complement-distance check to --verify"), 16 days after this run, and the current
  summary string reads `satisfy C1-C5 (incl. C3)` (solve.c:44608) — a different string from the one
  quoted above. So the quoted `--verify` line, and the "All records C1-C5 valid" bullet above,
  rest on four conjuncts, not five, **as far as `verify_output.log` is concerned**.
  C3 is nevertheless verified for this artifact, by a different instrument in this same directory:
  `c3_min_output.log` walks all 3,432,399,297 records and reports `Maximum C3 observed: 776`, i.e.
  no record exceeds the C3 ceiling. No published count or sha changes; only the provenance pointer
  for the C3 conjunct does. Re-running `--verify` with a current binary would fold C3 back into the
  single log.
- `--analyze` output: **COMPLETE** (wall 4156s = 69m 16s). Headline findings:
  - **5-boundary minimum at 100T d3** (SUPERSEDES earlier "4-boundary minimum" finding from d2/d3 10T). Section [8] exhaustive test: 0 working 4-subsets. Greedy-optimal 5-set: **{1, 4, 21, 25, 27}**. Boundaries {25, 27} still mandatory (present in the 5-set).
  - **Shift-pattern conformance: 2,635,756 / 3.43B = 0.077%** (vs 0.062% at d3 10T and 2.69% at d2 10T). Trajectory: d2 → d3 10T → d3 100T is not monotonically decreasing — 100T slight increase over 10T suggests some rare shift-conforming orderings surface only at deeper budget.
  - **Mean per-position Shannon entropy: 2.37 bits** (out of 5.0 max). Position 3 highest (4.52 bits / 31 distinct pairs). Positions 5-6 near-zero (0.49, 0.78 bits — highly constrained).
  - **Complement closure: 0 records** have their complement also in the set (matches d2/d3 10T finding; structural property).
  - **Edit-distance distribution: heavily right-skewed**, mode at distance 30 (867M records = 25.3% of canonical). KW's 15-nearest-neighbor region is sparse: only 10.87% of records within edit distance 25 of KW. KW sits in a sparsely-populated neighborhood of the solution manifold.
  - **C3 distribution (range from section [22]; the tie and minimum counts from `c3_min_output.log`)**: KW C3 = 776 is the ceiling; 9.91% of records tie at C3=776; minimum C3 = 424 (221 records). See `c3_min_output.log` for the dedicated analysis.
  - Full output in `analyze_output.log.gz` (17.7 KB compressed, 1,224 lines).

## Visualization

- 8 files in `viz/` (4 PNG + 4 SVG): `viz_edit_distance`, `viz_complement_dist`, `viz_position2_cluster`, `viz_adjacency`. **Correction 2026-08-01: all 8 ARE committed** (`git ls-files viz/`, run in this directory, lists them); the "NOT committed" clause here was stale. ⚠ *(corrected 2026-09-26: this parenthetical also read "and `viz/README.md` says so". Whether the top-level [viz/README.md](../../viz/README.md) lists these eight files depends on the revision; its PCA page, [viz_pca.md](../../viz/archive/viz_pca.md), draws the 560T canonical's copies, not these. The evidence for this directory is the `git ls-files` listing.)*
- Generated 2026-04-20 on the worker VM after MERGEDONE.
- **Sampling methodology (fully deterministic, seed=42):**
  - Uniformly-random 1M-record subsample from the 3.43B canonical via one-pass vectorized reservoir sampling (Algorithm R) — produces identical output on every re-run with the same file + seed.
  - PCA projection to 2D on the full 1M sample.
  - Plot layer: further uniform subsample to 200k points for readability (also seed=42).
- **King Wen injection (guaranteed marking):** Because KW is 1 in 3.43B, a random 1M sample catches it with probability ≈0.029% (1,000,000 / 3,432,399,297; effectively never; Q-896, 2026-09-28: this read ~0.003%). To guarantee the reference point appears in every plot:
  - If KW happens to be in the reservoir → no modification (leaves the random sample untouched).
  - If KW is NOT in the reservoir → the last reservoir slot (index k-1 = 999,999) is overwritten with KW's canonical record; one uniformly random sample is displaced. At k=1M the statistical distribution of the remaining 999,999 samples is preserved to six-plus decimal places.
  - This behavior is deterministic: same seed + same file → same inject-or-not decision → same plots.
  - In the 2026-04-20 run on this canonical, KW was not in the random sample (as expected) and was injected at index 999,999.
- visualize.py fixes applied this session (locally, not committed per uncommitted-viz directive):
  1. **Format-v1 magic-byte detection** — was auto-detecting format by file-size modulo, which collided at 100T scale (odd record count × 32 + 32 header happens to be divisible by 64).
  2. **Vectorized reservoir sampling** — replaced 1M random-index mmap-seek pattern (~80 min on a standard (slower) disk due to seek-per-record) with one-pass sequential read + in-chunk numpy-vectorized reservoir update. Empirical: ~7 min on this file (page-cache-warm) vs ~60 min for Python-loop scalar reservoir vs ~80 min for the original mmap-seek approach.
  3. **KW injection** — as described above.
  4. **Plot subtitle provenance** — subtitles now show sample size / total record count / seed so plots are self-describing.
- `--c3-min` (Open Question #7 Phase A Day 1 MVP): **COMPLETE** (the archived `c3_min_output.log`, the pass with max-counting, reports wall time 735 s).
  - **Minimum C3 observed: 424** (221 records at min)
  - **Maximum C3 observed: 776** (= KW's value, the constraint ceiling)
  - **Count at maximum: 340,179,649 records** (9.9108% of all canonical orderings — nearly 10% of the canonical set ties with KW at exactly 776)
  - KW verified present at C3 = 776
  - **Histogram bottom 10**: 424:221, 432:6378, 440:12283, 448:47606, 456:83077, 464:201693, 472:293340, 480:540141, 488:702851, 496:1155122
  - **Histogram top 10**: 776:340M, 768:328M, 760:290M, 752:278M, 744:245M, 736:234M, 728:206M, 720:194M, 712:170M, 704:158M — heavy concentration near the ceiling
  - **Finding (Phase A MVP, decisively negative for both directions)**:
    - "Minimize C3" does NOT pick KW (picks 221 records at C3=424)
    - "Maximize C3" does NOT uniquely pick KW (picks ~340M records, ~10% of canonical set)
    - KW is in a **large equivalence cohort of 340M records** all at C3=776 — NOT a distinguished extremum
    - The distribution is heavily right-skewed toward the C3 ceiling (9.91% at max vs 0.0000064% at min)
    - **KW's 776 is the mode of the distribution, not the tail** — a substantial re-framing of the "KW keeps complements close" narrative
  - **Implication for derivability**: simple C3 extremality cannot derive KW. The search for a "natural axiom set" now needs to consider either (a) non-scalar properties or (b) the specific position of KW within the 340M-cohort at the C3 ceiling.
  - See `c3_min_output.log` in this directory for the full output (derivability-strategy context lives in the operator's private planning notes, outside this repository).

## 4-corners validation context

This run was generated on a 128-core Zen 5 (Turin) VM using external-merge mode. The 10T d3 companion run (see `../20260419_10T_d3_d128westus3/`) empirically validated that this hardware + merge-mode combo produces byte-identical output to an older 64-core compute-optimised Zen 4 VM in a second region, via both external and in-memory paths. The 100T sha here is expected to be reproducible via the same 4 corners (Zen 4 + external merge, Zen 4 + heap-sort, Zen 5 + external, Zen 5 + heap-sort — though only the Zen 5 external path has been run at 100T scale so far).

## Dated notes (2026-10-22)

Added from Codex's final review (gpt-6-astra); the record above is kept as written. [CORRECTIONS.md](../../documentation/CORRECTIONS.md) CX-35X-K.

- **Merge chunks.** "Merge chunks produced: 60,533" is the number of input shard files (the merge log's `Input files: 60533`). The external merge wrote **104** sorted chunks of 134,217,728 records each (4 GiB), the `Chunk N: … sorted + written` lines in `enum_output.log.gz` (Codex F07-010#9, F12-020#10).
- **Pre-dedup ratio.** The 100T pre-dedup input (13,832,832,979 records) is about **5×** the 10T companion run's (2,772,506,921 in `../20260419_10T_d3_d128westus3/external_merge.log.gz`), not the tenfold the Timings paragraph says; the budget, not the input, grew tenfold (F07-010#10, F12-020#11).
- **Units.** 109,836,777,536 bytes is 109.84 GB, or 102.29 GiB; "102.3 GB" on this page is the GiB figure (F07-010#13).
- **Skew.** Both distributions called "right-skewed" under the analysis notes have their long tail toward *smaller* values: the edit-distance histogram (§[28], mode 30, range 0–31) has standardized skewness ≈ −1.84, and the C3 distribution piles up at the 776 ceiling with its tail toward the 424 minimum. Read "left-skewed" (F07-010#11, F12-020#12).
- **Purchase type.** The header says Spot; [HISTORY.md](../../documentation/HISTORY.md)'s retrospective on this run records that the VM was created on regular (non-interruptible) capacity by mistake (F07-010#12).
- **Re-enumeration recipe.** As printed, Option 1 merges twice: the first command merges automatically at the end of enumeration (default merge settings, scratch in the working directory) unless `SOLVE_SKIP_AUTOMERGE=1` is set, and the second command merges again. For one enumeration and one scratch merge, put `SOLVE_SKIP_AUTOMERGE=1` on the first command (F12-020#6).
- **4,607.** The deprecation note's "4,607 records lost via imperfect resume" states a cause the cited sources hold as the better-fitting hypothesis ([HISTORY.md](../../documentation/HISTORY.md), the f42f2ae re-assessment; CANONICAL_HASHES.md says "likely"); the undercount itself is measured (F12-020#14).
- **`analyze_output.log.gz`.** Two sections of the archived log are known defective and the log is kept as written: §[25] read 4,096 of the 158,364 cells and keyed depth-3 cells by their depth-2 prefix, so its "Total solutions … 5281823723" exceeds the file's 3,432,399,297 records (the producer was fixed in CX-151); and §[7]'s line "4-boundary minimum proven for this dataset" follows only a disproof of all triples, which gives a lower bound of four — §[8] then finds zero working 4-subsets, and the minimum at 100T is five, as the analysis notes above say (F07-010#6, F07-010#19).
