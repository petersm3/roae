# 560T depth-3 canonical enumeration — run record (figures and the `--analyze` log)

*Added 2026-10-02 (Q-943). Until this date the directory held only `viz/`, with no README, sha or
meta record. This file says what the directory holds and where the run's identity is recorded. It
adds no new measurement.*

## What this run is

The d3 560T canonical, the deepest enumeration the project has published. Its identity is recorded
in [`documentation/CANONICAL_HASHES.md`](../../documentation/CANONICAL_HASHES.md) §"d3 560T — current
deepest", which is the source for the three values below:

- **sha256:** `9a968fa21f74e36ad1d57b53453c867e1324ef9494856bd2a5d5f94ae3b5ee0e`
- **Records:** 10,525,271,997
- **File size:** 336,808,703,936 bytes (32-byte header + 10,525,271,997 × 32-byte records)

The same section gives the run's parameters, its 2026-06-21 to 2026-06-30 SUSPECT period, and the
from-scratch re-run that reproduced the sha byte for byte.

## What is in this directory

- `viz/` — figures drawn from the run: the four PCA projections of the solution set (`viz_*.png` and
  `.svg`), the growth curve across the canonicals, and the re-run's telemetry plots with their viewer
  page [index.html](viz/index.html). They are explained in [`viz/archive/viz_pca.md`](../../viz/archive/viz_pca.md)
  and [`viz/archive/viz_graphs.md`](../../viz/archive/viz_graphs.md). They are kept as committed and
  are not regenerated.
- `analyze_v3_560T.log` — the `--analyze` log, described below.

## What is not in this directory

Unlike the 100T record in [`../20260419_100T_d3_d128westus3/`](../20260419_100T_d3_d128westus3/),
this directory has no `solutions.sha256`, no `solutions.meta.json` and no run logs (enumeration,
`--analyze`, `--c3-min` or verify). The solutions file itself (about 337 GB) is not in this
repository. Any 560T figure cited elsewhere, such as the `--c3-min` counts in
[TR-12](../../reports/TR12_QUERY_PROGRAM.md), is cited and cannot be re-run from this tree. ⚠ *(Added 2026-12-14, CX-37H-P: the 2026-06-11 `--analyze` log is now in this directory; see the section below. The enumeration, `--c3-min` and verify logs are still not here.)*

## The `--analyze` log (added 2026-12-14, CX-37H-P)

[`analyze_v3_560T.log`](analyze_v3_560T.log) is the log of the `./solve --analyze` run on this canonical,
started 2026-06-11T04:58:40Z and ended 08:45:51Z (`analyze done in 13631s`). It is the run cited as
`analyze_v3_560T.log` in [BOUNDARY_MINIMUM.md](../../documentation/BOUNDARY_MINIMUM.md),
[PARTITION_STABILITY_BOUNDARIES.md](../../documentation/PARTITION_STABILITY_BOUNDARIES.md) and
[CAMPAIGN_METHODOLOGY.md](../../documentation/CAMPAIGN_METHODOLOGY.md) rule 8.

- **sha256:** `44b82ea0d380f63c2a7cec36268e8761a1504d973fe3f08d3253c8a5c20a32da`
- **Size:** 132,505 bytes, 1,813 lines.
- **Redactions:** three, each replaced by `[cloud detail redacted]`: the machine size name on line 1, and the
  mount path of the run directory on line 7 (before `/solutions.bin`) and line 1651 (before `/checkpoint.txt`).
  By the project's byte comparison with the unredacted log, which is not in this repository and which a reader cannot repeat, nothing else differs: every count, time and section heading is as the run printed it.
- **What it shows:** section headings [1] to [13] and [16] to [28]. Section [14] printed its heading, `START`,
  one line on the grouping it was about to do, and `SKIPPED: malloc(421010879880 bytes) failed; need more RAM
  for section 14` (line 749). No [15] heading or results appear; the next section printed is [16] (line 751). Section [8] prints its heading and `DONE` without a `START` line.
- **The program's own remarks:** the log also carries fixed messages the program printed at that build, for example `=> 4-boundary minimum proven for this dataset.` (line 236) and a note about a percentile (lines 1392 to 1394). They are the program's wording, not this repository's current statements. Lines 234 and 235 report that no three boundaries are enough (`Triples reaching <=1 survivors: 0`), and line 236 is the program's remark on that; section [8], on lines 238 to 241, then reports that no four are (`total working 4-subsets: 0`). The heading of section [17] (line 924) calls `{2, 25, 27}` the best triple; on this input the best triple is `{4, 25, 27}` (line 234), and `solve.c` now prints that heading with the words "a FIXED historical choice". [BOUNDARY_MINIMUM.md](../../documentation/BOUNDARY_MINIMUM.md) gives the result.
- **What it does not show:** the sha256 of the file it read. The log prints the record count (10,525,271,997)
  and the file size (336,808,703,936 bytes), which match the canonical above, but not the file's sha256; that
  the input was the `9a968fa2…` file rests on those two values, which a reader can check, and on the operator's
  run records, which are not in this repository. The build line reads `git: unknown`, so the log does not name the
  solver commit either. It does not print the machine's core count or memory.

*Developed with AI assistance (Claude, Anthropic). Errors are Claude's; corrections welcome.*
