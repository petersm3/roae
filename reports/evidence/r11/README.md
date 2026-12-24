# R11 evidence bundle — four-class Bayes v2 ingredients + the N_gs stop-flag resolution

This directory holds the ingredient runs for the pre-registered four-class model
comparison (design summarized in [TR-2 §"four-class"](../../TR2_THE_RULES_CONFLICT.md);
the full design is staged privately as a separate **v2** freeze under the operator's
resolve-first / publish-only-if-solid decision — no verdict-space element is published
here). **No Bayes factor has been computed from these files, and none now will be** — see the
calibration outcome below.

**Update 2026-07-20 — the §7.2 calibration has RUN, and it VETOED the verdict.** The frozen
ordering-of-operations put a synthetic-draw confusability gate before any KW-facing integration; that
gate has now been executed and **failed**, so the four-class comparison stops here by its own rule. The
greedy-builder class M_G ranks itself first in only **67 of 100** draws against a frozen threshold of 70,
so M_G is not reliably separable from M0 or M_D at this sample size. Per §6.3 no four-class Bayes factor,
posterior, or verdict is computed or published. Full reporting, including what this does and does not
license, is in [TR-2 §"Outcome (2026-07-20)"](../../TR2_THE_RULES_CONFLICT.md).

⚠ **[ANNOTATION 2026-09-19 (Q-661) — the likelihood in `r11_calibration.py` does not match the generator
beside it. The instrument below is FROZEN evidence and is deliberately NOT edited; this note records what
it did.]** `l_builder` divides by `P_complete`, which `solve.py` defines as the probability a builder run
reaches slot 31 without dead-ending — and `r11_builder_run` can only dead-end when `r11_children` returns
empty, which tests C2's forbidden distance-5 step and the C5 transition budget and **never C3**. The draw
path in this same file, however, redraws until `c3_val(seq) <= 776` and asserts it in `draw_validity_gate`.
So the normalizer spans completions the sampler rejects. **The 67/100 above stands exactly as executed and
the §6.3 veto is unaffected** — re-scored with matched denominators the primary rises above 70, but the
size of the rise depends on P(C3 \| complete), which no artifact here records, and across a wide family of
estimates it ranges 77–93 (the estimate family is not archived, so the range is attested, not reproducible; CX-37C-B), so no corrected integer is published. The `uncond` column sets the denominator
to 1 and cannot move at all: it stays at **45/100**, below the bar, so M_G still fails the frozen
sensitivity readings. Whether to re-freeze the design's §2.2 and re-run is an operator decision and is not
queued. Checkable from the committed artifacts: the per-beta completion counts are exactly
`phat × 32000` = 446/450/455/434/379/266/271 from `pcomplete.json`, and rescoring from
`r11_builder_numerator` reproduces the archived `LG` to ~1 part in 10¹⁵ and every archived confusion matrix
cell for cell. See [CORRECTIONS.md](../../../documentation/CORRECTIONS.md) CX-54 and
[TR-2](../../TR2_THE_RULES_CONFLICT.md) v1.33. ⚠ **[M_C NORMALISER RECORDED 2026-11-10 (CX-37B-F) — the M_C likelihood divides by acceptance rates measured around ONE sequence.** `l_corr` in `r11_calibration.py` uses `vf[k]`, the valid fraction of k-edit events around the grand-strict witness (`f11_events.json`, "GRAND"). The M_C generator (`mc_draw`) keeps its drawn precursor and redraws the edit until the result is valid, so the exact normaliser is that precursor's own acceptance rate, which was not measured. Every precursor's rate lies between p_c and 1 (an edit of size 0 is always valid), and that bound is enough to settle the table: in the primary and `corrA` readings no per-precursor rates can change the M0, M_G or M_D rows, and M_C's own first-rank rate stays between 72 and 89 of 100 (84 as executed); in `histZ` nothing can change, and `uncond` has no normaliser. So the veto and every pass or fail are unaffected, and the figures are kept as executed. Codex, fix-verification round, F11-007#1; [CORRECTIONS.md](../../../documentation/CORRECTIONS.md) CX-37B-F.]

**The full sensitivity grid, for every class (added 2026-08-02).** Until this date the four-variant
grid was quoted only for M_G, the class that failed; the passing classes were reported at their
primary number alone. That was selective, so the whole grid is now given. First-rank rate out of 100,
read from `calibration_report.txt`:

| true class | primary | corrA | uncond | histZ |
|---|---:|---:|---:|---:|
| M0 — uniform-valid | 99 | 99 | 99 | 99 |
| **M_G — greedy-builder** | **67** | **67** | **45** | **25** |
| M_D — global-design | 81 | 81 | 86 | 99 |
| M_C — corrupted-precursor | 84 | 84 | 72 | **1** |

Two things a reader needs in order to weigh that table, both checkable from the committed artifacts:

1. **`corrA` is not an independent reading.** It re-scores M_C under the frozen A (bamboo-adjacent)
   corruption-location variant instead of U. The likelihoods do differ, and on some draws by a lot
   (over the 139 draws with L_C > 0: median |ΔL_C/L_C| ≈ 0.3%, maximum ≈ 89%) — but on **0 of 393
   draws does the difference change the arg-max**, so it reproduces
   the primary confusion matrix cell for cell. Four pre-committed variants therefore yield **three**
   distinct outcomes, not four.
2. **The `histZ` column ranks M_D's normalizer, not the other classes' identifiability.** `histZ`
   substitutes `LD_histZ` for `LD` and changes *nothing else* (`r11_calibration.py`, `rank_of`): M0's,
   M_G's and M_C's likelihoods are identical to the primary column. Its Z table is built from the
   unconditioned histogram alone (29,997 cells) rather than the augmented table (30,439 cells) that
   supplies the rare low-violation corners from the strict-pruned conditional runs and the
   grand-strict count — the frozen design records this row as *understating Z, design-favorable*
   before it was run. The measured effect: median log₁₀(L_D^histZ ⁄ L_D) = **5.56**, and every draw
   M_G or M_C wins in the primary column and loses under `histZ` is lost **to M_D** (42 of 42, 83 of 83). So M_C's 1/100 is a
   statement about an inflated M_D likelihood, not evidence that the corrupted-precursor class is
   unidentifiable — and by the same token M_G's 25 is confounded and should not be read as a fourth
   independent failure.

**What survives.** M_G is below the frozen 70 in every unconfounded reading — 67, 67 and 45 — including
the primary configuration on which the frozen verdict is computed, so the §6.3 veto stands exactly as
stated. What the grid removes is the rhetorical weight of the "never once clearing 70 across four
variants" phrasing, which double-counted `corrA` and leaned on the M_D-confounded `histZ` column. This
correction runs *against* our own emphasis and changes no verdict: no four-class Bayes factor or
posterior exists to move.

Calibration artifacts in this directory (master seed 20260720, deterministic):

| file | contents |
|---|---|
| `r11_calibration.py` | the instrument (stdlib-only; reuses the M_G builder in `solve.py`) |
| `calibration_report.txt` | four variant confusion matrices + the §7.2/§6.3 veto verdict |
| `draws.json` | the 393 synthetic draws (100 per class; M_C 93, with 7 recorded draw failures) |
| `scores.json` | every draw scored under all four models |
| `hits.json`, `pcomplete.json`, `gates.json` | rule-hit tables, greedy completion probabilities, pre-gates |

Reproduce with `python3 r11_calibration.py --phase gates|draws|pcomplete|hits|score|report`.
⚠ **[INPUT STATED 2026-09-24 (Codex V3A-157#3, Q-742) — the `score` phase cannot run from this list
alone. It also reads an unconditioned 8-axis histogram dump through `--hist` (default
`~/r11_calib/hist.out`), which none of the six phases produces. The dump behind the committed
`scores.json` is the `r11_hist.out` described below, and it is **not committed**. To run `score`,
first generate a dump with the estimator command given there and pass it as `--hist <path>`. The
phase asserts that the dump's N_can lies within 5 % of `f11_runA.out`'s. The thread count of the
original dump is not recorded, so a regenerated dump is a fresh draw, not the same one: M_D's
likelihoods, and therefore `scores.json` and `calibration_report.txt`, are not reproducible digit for
digit from this bundle. The six committed outputs are the record of the run that was made.]** Note the
KW-facing integration script (`compute_r11_bf.py`) **does not exist and is not planned**: the veto means
there is nothing it would be permitted to report.

The remainder of this directory holds the ingredient outputs and the resolved N_gs stop-flag record.

## The N_gs stop-flag — RESOLVED 2026-07-13 (verdict re-affirmed)

The first direct N_gs run (`r11_ngs.out`) measured **N_gs = 5.00×10²⁵** and reported
it as **outside** the F11 derived bracket [1.03, 3.57]×10²⁵ — a pre-registered
stop-and-investigate flag (TR-2 v1.10). **That flag is now CLOSED**, and the TR-2 v1.7
corruption-vs-tendency verdict is **re-affirmed** (see [TR-2 v1.12](../../TR2_THE_RULES_CONFLICT.md)
§"Stop-flag resolution"). The investigation found that the "bracket" was never a
confidence interval — it was the span between two point estimates that carried no
propagated uncertainty — so a correct direct measurement landing above it is the
expected signature of the flaw, not a real conflict.

A four-seed direct re-measurement battery (see [PHASE2_README.md](PHASE2_README.md) and
`seed1_1001.out` … `seed4_4013.out`) pools to **N_gs = 4.50×10²⁵** with a conservative
propagated relative error of 6.1% (95% CI [3.96, 5.05]×10²⁵). All three pre-registered
convergence gates pass:

- **χ² seed-consistency** — the four seeds agree at ~1σ (χ²₃ = 1.4, p ≈ 0.7). PASS.
- **Derived-CI cross-path** — a Moore-strict-only re-run with a propagated CI
  (`derived_ci.out`) lands 1.9σ below the direct value (consistent; that path is
  intrinsically noisy; at its 65% relerr the σ scale is uncalibrated — see the ⚠ scope note of 2026-09-25 on gate 3 in [PHASE2_README.md](PHASE2_README.md)). PASS.
- **Repaired stratified cross-check** — the stratified-start estimator was initially
  un-poolable because its instrument mis-composed the strict prunes with fixed-prefix
  starts (naive branch sum 3.35σ high). The composition defect was repaired with an
  estimator-only, self-test-neutral fix (build self-test sha unchanged); the repaired
  run (`stratified_repaired.out`) correctly zeroes the 15 of 56 branches whose fixed
  prefix violates a strict predicate and pools to 4.34×10²⁵ — **0.12σ** from the direct
  value, inside its pre-committed 2σ gate. PASS.

Under the directly measured N_gs the headline Bayes factor becomes ≈ 5.2×10³ (variant U)
/ 6.3×10³ (variant A) — still an order of magnitude above the frozen "strong" band in
every one of the 24 sensitivity configurations (declared at computation time; "pre-committed" until 2026-11-11, CX-37C-B); the flip threshold is ≈ 52×
the measured value. The correction moves *against* the published winner (the BF got
smaller); what improved is the evidential footing, from a derived ingredient with
unpropagated error to a directly measured one with stated error.

**Calibration veto (2026-08-03; note added 2026-08-06 —
[CORRECTIONS CX-25](../../../documentation/CORRECTIONS.md)).** The re-affirmation above is itself
now superseded in one respect: the two-model pair behind the verdict (M_corr vs M_tend) later
failed its own pre-registered confusability gate — Half B (M_tend self-recovery) **FAILED at
68/100** against a bar frozen at 70 (Half A passed 93/100). The BF ≈ 5.2×10³ / 6.3×10³ and the
≈0.9998 posterior are **no longer calibrated in the pooled sense**; the numbers are unchanged and
not withdrawn — what is withdrawn is their *calibration support*. See [../f11halfb/](../f11halfb/)
and [TR-2](../../TR2_THE_RULES_CONFLICT.md) §"The result". *(Superseded 2026-08-07 —
[CORRECTIONS CX-26](../../../documentation/CORRECTIONS.md): the BF and posterior are now
**withdrawn as claimed results**, retained only as the as-computed record. The N_gs measurement in
this bundle is unaffected as a measurement.)*

## Ingredient outputs in this directory

⚠ **Every `--estimate-knuth` command in this document requires a stack limit of at least 16 MB** — `ulimit -s 16384` suffices, and `ulimit -s unlimited` is one way to satisfy it, not the requirement itself. Under the default 8 MB stack the estimator does not start: `main` allocates a ~7.24 MiB frame and `estimate_tree_knuth` a further ~1.48 MiB (since 2026-08-21 the binary refuses with an actionable message; previously a bare SIGSEGV). *(Added 2026-08-21, an execution-lane finding — `scripts/exec_lane.sh` executes every command it classifies as runnable on a default environment; the same-day warning propagation (`1e4bd04a`) covered the four estimator guides but missed this file.)* *(Narrowed 2026-09-02, Codex V2-F08 #4, prose batch P37: `ulimit -s unlimited` is a **sufficient** setting that had been published as a **necessary** one — and one that a host or container with a hard stack cap cannot even apply, so the published requirement was a false blocker there. `solve.c`'s `--estimate-knuth` preflight tests `rlim_cur != RLIM_INFINITY && rlim_cur < 16UL*1024*1024` and its message names ">= 16 MB". EXECUTED under TR-9 v1.24 on a locally built binary: `ulimit -s 8192` refuses and exits 1, `ulimit -s 16384` runs the estimator to completion. `solve.c`'s own remedy line still prescribes only `unlimited` and is queued to offer both. This is the sibling propagation of the narrowing TR-9 made on 2026-09-02 and reported but did not sweep.)* ⚠ *(Frame sizes corrected 2026-09-25, Q-826: this note gave `main` as ~7.23 MB and the estimator as about one megabyte (1.02), figures from an earlier tree. `gcc -O3 -pthread -fopenmp -fstack-usage -c solve.c` writes each function's frame size to `solve.su`; on this tree, with gcc 13.3.0, it reports `main` at 7,590,976 bytes (≈7.24 MiB) and `estimate_tree_knuth` at 1,553,296 bytes (≈1.48 MiB). The sum, ≈8.72 MiB, still exceeds 8 MiB and fits in 16 MB, so the requirement stands.)*

- `r11_ngs.out` — the FIRST direct triple-strict count (the instrument F11 documented as
  missing), with its in-walk cross-check line mismatches = 0. **N_gs = 5.00×10²⁵
  (relerr 16.7%)** — the single Phase-1 run that fired the stop-flag; superseded as the
  primary value by the four-seed pooled measurement above (with which it is **0.57σ**
  consistent — this figure read 1.4σ until 2026-08-02; see
  [PHASE2_README.md](PHASE2_README.md) §"Honest residuals" for the σ convention and what
  was wrong with the old number), retained here as the flag's origin record.
- `r11_moore_strict.out` — Moore-joint-strict conditional plane (1,514 cells,
  all g1=g2=0), N_mj = 1.131×10²⁹ — consistent with the published F11 value.
- unconditioned 8-axis joint violation histogram — 150,758 cells; mass sums to 1; seven
  marginals reproduce the run's independent scoreboard lines to <0.3%. The raw dump
  (`r11_hist.out`, 6.5 MB; gzip -9 → 1.7 MB) is **not committed** (over the repository's
  1 MB asset threshold). A dump of the same quantity can be regenerated from the pushed code:
  `SOLVE_KNUTH_SCORE=1 SOLVE_KNUTH_R11_HIST=1 ./solve --estimate-knuth 20000000000`.
  ⚠ **[SCOPED 2026-09-24 (Codex V3A-157#3 / V3B-14#13, Q-742) — this read "is exactly regenerable
  from the pushed code". Knuth seeds are per-thread, so a draw repeats exactly only at the same
  (probes, threads), and no committed file records the thread count of this run. No
  `SOLVE_THREADS` value is added, because one would be a guess. The command regenerates the
  histogram's distribution, not its bytes.]**
  The KW cell (2,2,2,0,0,0,0,0) is absent by rarity, as expected: its estimated mass
  (~10⁻²³ of canonical mass) is ~11 orders below the run's smallest sampled cell
  (5.9×10⁻¹²); scorer correctness is established by the two-language `--r11-verify` gate,
  not by sampling.
- The Phase-2 re-measurement battery (`seed1_1001.out` … `seed4_4013.out`,
  `derived_ci.out`, `stratified.out`, `stratified_repaired.out`, `exact_audit.tsv`,
  `battery.log`, `r11_verify.out`, `smoke.out`, `r11_phase2_battery.sh`) — see
  [PHASE2_README.md](PHASE2_README.md) for the full statistics, gate table, and
  provenance.

## Freeze status of the four-class comparison

The four-class v2 comparison is staged as a **separate private freeze** under the
operator's resolve-first decision: the N_gs ingredient is now solid (all three gates
passed). **Superseded 2026-07-20 (recorded here 2026-08-01):** the synthetic-draw
calibration with its pre-registered confusability veto HAS since been run — see the
update at the top of this file and the artifacts in this directory
(`calibration_report.txt`, `draws.json`, `scores.json`, `hits.json`, `pcomplete.json`,
`gates.json`) — and it **failed its own gate**, so the comparison stops there by rule.
The greedy-builder numerator and the completion simulation ran inside the synthetic calibration; the KW-facing integration
was and remains **not** run. No verdict, Bayes factor, or
posterior for the four-class comparison exists or is published anywhere. When (and if)
a verdict is computed, the full frozen design, every gate outcome, and every marginal
likelihood land in this directory whatever their direction, per the standing
publish-regardless commitment; a gate failure means no verdict exists and the public
status line is updated to say which gate failed.

Developed with AI assistance (Claude, Anthropic); rules and mechanisms credited in the
design doc (Moore, Schulz, Cook, Hacker & Moore, Rutt, McKenna & Mair, Davis,
Van den Berghe). Corrections welcome via [CITATIONS.md](../../../documentation/CITATIONS.md).

## Dated notes (2026-11-04)

Added from Codex's fix-verification round (gpt-6-astra). The drivers are frozen evidence and are not edited. [CORRECTIONS.md](../../../documentation/CORRECTIONS.md) CX-36R-B.

- **`r11_phase2_battery.sh` writes `TIMEOUT` for any exact-count failure.** The exact-count cell is set to `TIMEOUT` whenever no `leaves_canonical_C1C5` value was parsed. That includes a solver that failed for another reason, not only the `timeout` kill. The archived `exact_audit.tsv` holds no `TIMEOUT` cell, so this record is not affected. A re-run should capture the solver's status (`PIPESTATUS[0]`) and write `TIMEOUT` only for status 124, or `ERROR:<rc>` otherwise (Codex F09-A01#3).
- **`r11_stratified_repair.sh` accepts partial provenance.** Every provenance line ends in `|| true`, so a provenance file holding only the compiler line is accepted. That file is not part of this bundle. A re-run should drop `|| true` on the sha line and write `UNAVAILABLE` explicitly for the CPU and compiler lines (Codex F09-A03#23).
