# F5 evidence bundle — the orientation-layer battery (TR-1 §7)

Raw outputs and the exact-fiber instrument behind [TR-1](../../TR1_EIGHT_CENTURIES_MEASURED.md)
§"The orientation layer, measured" (2026-07-05). Instrument: public `solve.c` / `solve.py` @
`db66657` (`SOLVE_KNUTH_SCORE_F5`, [`--f5-verify`](../../../documentation/SOLVE_C_CLI.md#--f5-verify), `SOLVE_F5_TESTVEC`, `vdb_nucorient` /
`--vdb-verify`).

| File | What it is |
|---|---|
| `f5_modec_fiber.py` | Mode C (dispositive): exact enumeration of the full 1,720,320-vector **C4-oriented** orientation fiber of King Wen's pair sequence (slot-0 orientation fixed per the frozen spec §3) + exact scoring of all 11 frozen functionals. *Scope note 2026-07-26: the pair-only-C4 fiber (both slot-0 orientations) is 2,703,360 vectors; the re-check on it is `f5_pair_only_fiber.py` in this directory (published 2026-09-04) and TR-1 §7 v1.16* |
| `f5_modec_fiber.out` | Archived Mode C output: exact histograms, two-sided p-values, structure gates, convention control; its sampled-tier line 194 prints "report as bound" for a zero sampled mass at or above King Wen's 29 — under METHODS §"Statistics conventions" a zero-hit estimate is starvation and bounds nothing, and the exact Mode C row (line 20, 12 of 1,720,320) is the dispositive figure; the script is kept unedited so the byte-identical reproduction below still holds *(2026-10-16, CX-373)* |
| `f5_pair_only_fiber.py` | The **two-opening re-check** (2026-07-26): extends the Mode C instrument from the C4-oriented fiber to the **pair-only-C4 fiber** — both slot-0 orientations, 1,720,320 forward + 983,040 reversed = **2,703,360** vectors — and re-scores all 11 frozen functionals exactly on every one. This is the instrument [TR-1](../../TR1_EIGHT_CENTURIES_MEASURED.md) §7 v1.16 promised; published 2026-09-04 |
| `f5_pair_only_fiber.out` | Its archived output: fiber sizes, the 400-sample cross-implementation + C5 + C3=776 gate (200 of them slot-0-reversed), the 11-functional table on the enlarged fiber, and the `vdb_nuc` tail detail |
| `f5_pair_only_verify30.py` | Companion check: the two X=30 vectors are re-scored by reconstructing each full 64-hexagram sequence and calling public `solve.py` `vdb_nucorient` on it **directly** — not through the per-slot decomposition the fiber scan uses — with permutation, C5-multiset and C3=776 checks on each |
| `f5_pair_only_verify30.out` | Its archived output: both maximal vectors, their bit patterns, opening `(0, 63)`, full `f5_all` scores and full sequences |
| `f5_ground_truth.py` | Independent pure-Python implementation of the 11 functionals (two-language gate vs the `solve.c` scorer; #11 delegates to `solve.py vdb_nucorient`, the single implementation) |
| `f5_tier1.out` | Mode U (unconditional population): 2×10⁹ weighted Knuth probes, per-functional below/at/above masses + full `f5_hist` histograms (64-core Spot VM, 2026-07-05) |
| `f5_corpus_gate.out` | Corpus + gauge control values (KW / Mawangdui / [Jing Fang](../../../documentation/CITATIONS.md#jingfang) / upside-down / back-to-front), on-VM C scorer. Mawangdui row corrected 2026-07-05 (the on-VM run scored an erroneous array; see the in-file note + CITATIONS.md errata) |
| `c230_launch.log` | VM launch/teardown log for the tier-1 run (≈5 min VM life). *Redacted 2026-09-27 (Q-868): line 79 printed a machine-absolute path into the operator's private repository; that path alone is now `<private evidence dir>`, and no other byte of the log changed. sha256 of the file as archived, before the redaction: `eff33fbc0a3f8d5f92767c2a82285b9d558afefb86e6af218031fa98a207fba1`.* *Redacted again 2026-11-15 (backlog Q-1140, cloud-sweep batch B8, under the operator's 2026-11-14 rule that public text names no machine size, region or resource name; in-place redaction as in CX-239 part 4, with the CX-36B-C placeholder forms from Codex findings F10-001#3, F10-002#4 and F10-003#3, gpt-6-astra): line 2 (the `az` CLI's own warning) names two machine sizes and line 5 a size and a region, each now `[cloud detail redacted]`; the VM name on lines 5 and 78 is now `<vm>`; no other byte changed and the log keeps its 79 lines. sha256 before this second redaction: `4b7fb8efced891daaa2f2b38ec133d6ddfca0b77b0435bb81205d71a0d415fc6`; after: `cd196c0c2991d252fbda78bbfd2ed7a7c23c3a01a982d45de364f5f88e17d9c1`.* |

## Reproduce

All commands below were exercised on 2026-07-05 before publication; the Mode C rerun
reproduced `f5_modec_fiber.out` **byte-identically** (~11 s, needs numpy). *(Note 2026-10-02, Q-943: "needs numpy" means NumPy 2.0 or later. The archived output prints NumPy scalars in the NumPy 2 form, for example `np.int32(15)` at line 5, and NumPy 1.x prints the same value as a bare `15`, so a NumPy 1.x rerun cannot match. A rerun on this date with NumPy 2.4.4 matched the archived file except for the three `#` annotation lines 199–201, the archived copy's note on the 2026-07-05 Mawangdui correction, which the script does not print. So the `diff` below shows those three lines and nothing else.)*

⚠ **Every `--estimate-knuth` command in this document requires a stack limit of at least 16 MB** — `ulimit -s 16384` suffices, and `ulimit -s unlimited` is one way to satisfy it, not the requirement itself. Under the default 8 MB stack the estimator does not start: `main` allocates a ~7.24 MiB frame and `estimate_tree_knuth` a further ~1.48 MiB (since 2026-08-21 the binary refuses with an actionable message; previously a bare SIGSEGV). *(Added 2026-08-21, an execution-lane finding — `scripts/exec_lane.sh` executes every command it classifies as runnable on a default environment; the same-day warning propagation (`1e4bd04a`) covered the four estimator guides but missed this file.)* *(Narrowed 2026-09-02, Codex V2-F08 #4, prose batch P37: `ulimit -s unlimited` is a **sufficient** setting that had been published as a **necessary** one — and one that a host or container with a hard stack cap cannot even apply, so the published requirement was a false blocker there. `solve.c`'s `--estimate-knuth` preflight tests `rlim_cur != RLIM_INFINITY && rlim_cur < 16UL*1024*1024` and its message names ">= 16 MB". EXECUTED under TR-9 v1.24 on a locally built binary: `ulimit -s 8192` refuses and exits 1, `ulimit -s 16384` runs the estimator to completion. `solve.c`'s own remedy line still prescribes only `unlimited` and is queued to offer both. This is the sibling propagation of the narrowing TR-9 made on 2026-09-02 and reported but did not sweep.)* ⚠ *(Frame sizes corrected 2026-09-25, Q-826: this note gave `main` as ~7.23 MB and the estimator as about one megabyte (1.02), figures from an earlier tree. `gcc -O3 -pthread -fopenmp -fstack-usage -c solve.c` writes each function's frame size to `solve.su`; on this tree, with gcc 13.3.0, it reports `main` at 7,590,976 bytes (≈7.24 MiB) and `estimate_tree_knuth` at 1,553,296 bytes (≈1.48 MiB). The sum, ≈8.72 MiB, still exceeds 8 MiB and fits in 16 MB, so the requirement stands.)*

```bash
# KW ground-truth gates (repo root):
./solve --f5-verify                 # 11/11 OK
python3 solve.py --vdb-verify       # vdb_nucorient: 29 OK

# Mode C — exact fiber analysis (dispositive; this directory):
cd reports/evidence/f5
python3 f5_modec_fiber.py > /tmp/f5_modec_fiber_rerun.out
diff f5_modec_fiber.out /tmp/f5_modec_fiber_rerun.out   # differs only in the three annotation lines 199-201 (NumPy 2.0 or later)
python3 f5_ground_truth.py                              # 11/11 OK, PASS

# The 2026-07-26 two-opening re-check (this directory; both exercised 2026-09-04
# from this published copy, byte-identical to the archived output):
python3 f5_pair_only_fiber.py    > /tmp/f5_pair_only_fiber_rerun.out      # ~21 s, needs NumPy 2.0 or later (Ubuntu 24.04's apt numpy is 1.26 and prints the scalars differently)
diff f5_pair_only_fiber.out    /tmp/f5_pair_only_fiber_rerun.out          # byte-identical
python3 f5_pair_only_verify30.py > /tmp/f5_pair_only_verify30_rerun.out   # ~56 s
diff f5_pair_only_verify30.out /tmp/f5_pair_only_verify30_rerun.out       # byte-identical

# Mode U — tier-1 population run (as archived in f5_tier1.out; 64-core VM, ~4 min):
SOLVE_KNUTH_SCORE_F5=1 SOLVE_KNUTH_F5_HIST=1 SOLVE_THREADS=64 \
  ./solve --estimate-knuth 2000000000

# Corpus/gauge control values (explicit-sequence hook):
SOLVE_KNUTH_SCORE_F5=2 SOLVE_F5_TESTVEC="<h0,...,h63>" ./solve
```

Every number in TR-1 §7 traces to `f5_modec_fiber.out`, `f5_tier1.out`, or
`f5_corpus_gate.out`; two-sided p = min(1, 2·min(P(X≤kw), P(X≥kw))), atom-inclusive.

*Provenance note: all four `.py` files are the archived private originals with a
portability edit — the `solve.py` import path is located relative to this directory
(repo root = `../../..`) instead of the original machine-absolute path. The byte-identical
reruns above were performed with the edited (published) copies. ⚠ The two
`f5_pair_only_*` files carry **one further edit each, in comment text only**: a module
docstring was added to `f5_pair_only_verify30.py` (the private original, named
`verify30.py`, had none) and the docstring of `f5_pair_only_fiber.py` lost the line
"Scratchpad instrument for the F1 retraction fix; not a repo file." — true when written in
July, false the moment the file shipped — and gained the attribution and usage lines. No
executable line differs from the private original in either file, which is why their
archived outputs still reproduce byte-for-byte.*

*Scope of what the two-opening re-check changes, stated plainly: it does **not** revise the
Mode C figures above, which are correct for the fiber they are computed on. It enlarges the
fiber. On the enlarged fiber King Wen's `vdb_nuc` = 29 is **no longer the maximum** — two
vectors reach 30, both in the reversed (o0 = 1) branch, both opening `(0, 63)` — and the
published one-sided P(X ≥ 29) = 6.9754×10⁻⁶ becomes 30/2,703,360 = 1.109730×10⁻⁵ one-sided,
2.219460×10⁻⁵ two-sided. TR-1 §7 and [CLAIMS_DECIDED.md](../../../documentation/CLAIMS_DECIDED.md)
carry that correction; these files are its evidence.*

*Attribution: the 11 functionals are anchored to [Cook 2006](../../../documentation/CITATIONS.md#cook2006) (f1), [Moore 1989](../../../documentation/CITATIONS.md#moore1989) (f2, f3), the
Dazhuan/Xici yang-precedence reading via [Schulz 1990](../../../documentation/CITATIONS.md#schulz1990-motifs) and Cook 2006 (f4), [Davis 2012](../../../documentation/CITATIONS.md#davis2012) (f5),
[Shao Yong](../../../documentation/CITATIONS.md#shaoyong) / [Leibniz 1703](../../../documentation/CITATIONS.md#leibniz1703) (f6), [Chan 2026](../../../documentation/CITATIONS.md#chan2026) (f7), [McKenna & McKenna 1975](../../../documentation/CITATIONS.md#mckenna-mckenna1975) (f8–f10), and [Van den
Berghe](../../../documentation/CITATIONS.md#vandenberghe1999) c. 1999–2002 (f11, the nuclear orientation rule). Operationalizations, fiber method,
and analysis: Claude (Fable), 2026-07-05; errors are Claude's — corrections invited.*
