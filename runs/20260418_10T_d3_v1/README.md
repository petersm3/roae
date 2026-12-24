# DEPRECATED — 10T depth-3 partial enumeration (2026-04-18)

**Status: the `solutions.bin` this directory documents is a DEPRECATED canonical.**
Added 2026-08-01; the 2026-05-13 deprecation had reached
[`runs/20260419_10T_d3_d128westus3/README.md`](../20260419_10T_d3_d128westus3/README.md)
but not these two directories, which are where the sidecars actually live.

| | |
|---|---|
| sha in `solutions.sha256` | `f7b8c4fbf2980a169a203b17a6a92c3d175515b00ee74de661d80e949aa6187e` — **DEPRECATED** |
| count in `solutions.meta.json` | 706,422,987 — 4,607 fewer than the current canonical |
| current d3 10T canonical | `b85c887128ce9881229741380a799c4e1608335df438cedc3da9e087fd94dbbc` |
| current d3 10T count | 706,427,594 |

**Why deprecated.** The run predates the 2026-04-30 resume fixes, and its count is 4,607 below the current canonical's.
Resume loss does not explain the difference: this run, `../20260418_10T_d3_fresh/` and `../20260419_10T_d3_d128westus3/` each merged 56,404 shard files and 2,772,506,921 pre-dedup records to this same sha, and two of the three ran start to finish without a resume. The logs of those two runs give a per-cell budget of 63,145,664 nodes; the current canonical's recipe uses 63,146,557. Whether that accounts for the 4,607 records has not been tested — see
[`documentation/CANONICAL_HASHES.md`](../../documentation/CANONICAL_HASHES.md) §Deprecated
and [`documentation/HISTORY.md`](../../documentation/HISTORY.md).

Do **not** cite the sha or the count above as a current canonical. The logs and checkpoints
here are retained for the historical record and for eviction/resume forensics; they remain
accurate accounts of what that run did.

## Dated notes (2026-10-22)

Added from Codex's final review (gpt-6-astra); the record above is kept as written. [CORRECTIONS.md](../../documentation/CORRECTIONS.md) CX-35X-K.

- **4,607.** "incomplete by 4,607 records lost through imperfect mid-walk resume" states the cause as settled. The undercount is measured; the cause is the better-fitting hypothesis in [HISTORY.md](../../documentation/HISTORY.md) (the f42f2ae re-assessment) and "likely" in CANONICAL_HASHES.md §Deprecated (Codex F12-020#14).

## Redaction note (2026-11-15)

`merge_output.log` line 15 named the merge scratch disk's mount path; that path alone is now `<scratch-dir>` (backlog Q-1140, cloud-sweep batch B8, under the operator's 2026-11-14 rule that public text names no machine size, region or resource name; in-place redaction as in CX-239 part 4, with the CX-36B-C placeholder forms from Codex findings F10-001#3, F10-002#4 and F10-003#3, gpt-6-astra). No other byte changed, and the log keeps its line count.

| file | sha256 before the redaction | sha256 after |
|---|---|---|
| `merge_output.log` | `45989fb18d36f134cbb25ca447368c5b73b828ea4bd8be64700636b1b9c0d928` | `f17c97c091560db6ffc1806811edff2b5de3ed85b9665b3292f3f6388368bab1` |
