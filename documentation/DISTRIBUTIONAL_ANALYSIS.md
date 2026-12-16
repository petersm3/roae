# Distributional analysis of the King Wen sequence

Where does the King Wen sequence sit in the joint distribution of observable
statistics computed across the canonical C1-C5 valid orderings?

This document reframes the "is King Wen unique?" question into a rigorous
probabilistic form: compute a k-dimensional observable-statistic vector for
every canonical record, estimate the joint distribution, and report KW's
position as a percentile with bootstrap confidence intervals.

**What the data are, precisely (corrected 2026-08-30).** The partial-enumeration
data are a large, *structured* subsample — not a random sample of the constraint
space. Every one of the 158,364 partition cells contributes its first
budget-limited nodes **in deterministic DFS order**
([CAMPAIGN_METHODOLOGY.md](CAMPAIGN_METHODOLOGY.md) §"Why this works:
prefix-determinism per cell"), and no cell completed
([SOLVE_SUMMARY.md](SOLVE_SUMMARY.md) §"Caveats on these rates": "a partial, **non-uniform**
sample … shallower solutions overrepresented … indicative, not definitive").
No record carries an inclusion probability, so no figure below is a
random-sampling estimate of a full-space quantity. Every percentile, histogram
and tail probability computed from the slice is **exact for the 100 T canonical slice and scoped to it**; the KDE joint-density percentile (§"Joint density — de-circularized re-analysis (2026-07-26)") is a
sampled estimate, with its seeds and bandwidths stated there (scoped 2026-10-17, CX-35T-L); extension to the full C1-C5 space is an open question, not a
result. *(An earlier revision of this paragraph described the data as a random
sample of the constraint space and called the resulting claims "defensible
without requiring full enumeration"; that framing is withdrawn.)*

**Scope of the analysis below:** this analysis was computed on the
**100 T d3 canonical** (3,432,399,297 orderings, sha256 `915abf30…`). The
**560 T canonical** (10,525,271,997 orderings, sha `9a968fa2…`, established
2026-06-08) is the new deepest published enumeration. A re-run of this
distributional analysis at 560 T was previously queued; it is **descoped**
as of 2026-07-26 — the joint-KDE headline it would have re-run is withdrawn
below, and re-running a withdrawn analysis at larger scale has no object.
The 100 T results below remain valid as a strict-subset
analysis (the 100 T solution set is a subset of the 560 T set under the same
partition strategy). **No prediction is offered for how these percentiles move
at 560 T, or at full enumeration** *(corrected 2026-08-30)*. An earlier revision
argued the shift would be small "because the 100 T sample is already a
3.4-billion-record sample with tight CIs"; that argument is withdrawn. Bootstrap
CIs quantify resampling variation *within* the algorithm-selected slice, and
because inclusion in the slice is a deterministic function of DFS position
rather than a random draw, CI width bounds no part of the selection effect. That
effect is measured, not hypothetical: [TR-5](../reports/TR5_SYMMETRY.md) §5
finds King Wen **present** in the 560 T canonical while **all 23 of its exact
record-level twins are absent** — membership in a budgeted slice demonstrably
correlates with structure. The deciding experiment is a leaf sampler with known
inclusion probabilities (a design-weighted CDF over the full space); it has not
been run.

## Observable-statistics vector (10 dimensions)

Each canonical ordering is characterized by the following statistics,
computed over 3.43 billion records using streaming parquet output
([`solve.py --compute-stats`](SOLVE_C_CLI.md#--compute-stats-solvepy-only)). See `roae-private/P2_OBSERVABLES_SCHEMA.md` *(private staging repo — not publicly accessible)*
for the frozen schema.

| # | Dim | Meaning | Family |
|---|---|---|---|
| 1 | `edit_dist_kw` | Positions where this ordering's pair differs from KW's pair (0-32) | KW-relative |
| 2 | `c3_total` | Sum of complement-distances (424-776) | Structural |
| 3 | `c6_c7_count` | Satisfies C6 (pos 27-28) + C7 (pos 25-26) adjacency constraints (0-2) | KW-extracted *(reclassified 2026-07-26; was "Structural" — C6/C7 are KW's own adjacency pins)* |
| 4 | `position_2_pair` | Pair at byte 1 (categorical stratifier, 0-31) | Structural |
| 5 | `mean_transition_hamming` | Mean 6-bit Hamming distance across 63 transitions | Spectral |
| 6 | `max_transition_hamming` | Max of those 63 distances | Spectral |
| 7 | `fft_dominant_freq` | Argmax k of |FFT(hexagram-sequence)[k]\| for k ∈ 1..31 (the Nyquist bin k = 32 is **excluded by construction** — see Appendix B) \| Spectral |
| 8 | `fft_peak_amplitude` | Amplitude at the dominant frequency | Spectral |
| 9 | `shift_conformant_count` | Positions 3-19 where pair_idx[p] ∈ {p, p-1} (0-17) | KW-extracted *(reclassified 2026-07-26; was "Structural" — scores agreement with KW's own pair numbering)* |
| 10 | `first_position_deviation` | 1-indexed position where first differs from KW (33 = identical) | KW-relative |

**Convention caveat on the two FFT dimensions (added 2026-08-30).**
`fft_dominant_freq` and `fft_peak_amplitude` are computed on the
*orientation-bearing* hexagram-value sequence, so they are **not** functions of
the pair-order key alone. A pair-order key typically admits many C1-C5-valid
orientation completions — `python3 verify.py --check-flips` prints the census for
King Wen's own record: of the 31 candidate single-slot orientation flips
(slot 1 is pinned by C4), **9 remain C1-C5-valid**, all with C3 = 776 and King
Wen's exact C5 transition histogram. Those 9 carry *different* amplitudes:
flipping the slot holding the pair (40, 5) moves `fft_peak_amplitude` from
374.766594 to **403.112887** (+7.6%) while changing nothing the constraints can
see. Across the 9, the amplitude spans **343.237527-403.112887**;
`fft_dominant_freq` stays 16 in all of them. ⚠ **[CORRECTED 2026-09-25 — the amplitudes in this paragraph, in the snippet below and in the Nyquist snippet of §"Marginal-distribution comparison" were the float32 values. The snippets passed a float32 array to `np.fft.fft`. numpy 2.x transforms a float32 input in complex64, and numpy 1.x converts it to complex128 first, so the printed amplitudes depended on the numpy build and differed in the 5th or 6th decimal place (the float32 values were the numpy 2.x outputs). The snippets now cast the input to float64 before the transform, as `solve.py`'s `--compute-stats` extractor does from the same date, and print identical values under numpy 1.26.4 and numpy 2.4.4, which are the values given here. The +7.6% and the dominant frequency 16 are unchanged. The snippets print the float64 amplitude rounded to 6 decimals. The `--compute-stats` column stores it as float32, so King Wen's stored value is 374.7666015625. The σ(KW) snippet in §"Marginal-distribution comparison" now casts to float64 as well. Its 4-decimal output was the same on both builds and has not changed.]**

```bash
python3 -c "
import solve, numpy as np
KW = solve.binary_hexagrams
kw_trans = sorted(solve.bit_diff(KW[i], KW[i+1]) for i in range(63))
def valid(s):
    return (solve.has_pair_structure_c1(s) and (s[0], s[1]) == (63, 0)
            and solve.count_five_line_transitions_c2(s) == 0
            and solve.total_complement_distance_c3(s) <= 776
            and sorted(solve.bit_diff(s[i], s[i+1]) for i in range(63)) == kw_trans)
def feat(q):
    x = np.array(q, dtype=np.float32); x = x - x.mean()
    a = np.abs(np.fft.fft(x.astype(np.float64))[1:32]); return int(a.argmax()) + 1, round(float(a.max()), 6)
print('KW', feat(KW))
for i in range(32):
    s = list(KW); s[2*i], s[2*i+1] = s[2*i+1], s[2*i]
    if valid(s): print(i, (KW[2*i], KW[2*i+1]), feat(s), solve.total_complement_distance_c3(s))
"
# KW (16, 374.766594) ... slot 17 = pair (40, 5) -> (16, 403.112887), C3 776
```

A canonical class retains **one** representative (`solve.c`: *"Lex-smallest
record wins"*; before normalization the least-among-*visited* variant moves with
the budget — [VERIFY.md](VERIFY.md) §"Direct evidence that a key has many valid
orientations"). This document's population
predates any *declared* representative convention, and King Wen is anchored here
at its **received** orientation, which is not shown to be its class's lex-least.
Every percentile below that consumes `fft_peak_amplitude` — the 95.476th
percentile, the one-sided p ≈ 0.045, the 0.757% joint tail and the ≈ 30%
headline (all computed with a float32 FFT; see the 2026-09-25 revision note at the end of this document) — is therefore **scoped to the retained representatives under that
undeclared retention convention**. Making the statistic well-defined requires
either recomputing both columns under a key-determined normalization (for the
population *and* for King Wen) or replacing them with fiber-averaged
observables; neither has been done, and the direction of the shift is not even
signed — King Wen's own valid re-orientations move the amplitude both up and
down.

## Univariate marginal percentiles

For each of the 9 non-stratifier dimensions, KW's exact percentile in the
marginal was computed by streaming histogram aggregation across all 3.43B
records. (Subcommand: `solve.py --marginals`; full table in
`roae-private/P2_MARGINALS.md`.) *(private staging repo — not publicly accessible)* ⚠ **[Scope 2026-09-25: the two FFT rows of this table come from a float32 FFT and have not been recomputed under the float64 extractor; see the 2026-09-25 revision note at the end of this document.]** ⚠ **[Precision 2026-10-15: kept as computed; no recompute is scheduled. The percentages of the two FFT rows are expected to hold at their printed precision. Their counts are float32-FFT counts: the `~`-marked amplitude counts may differ as exact values under the float64 extractor, and the dominant-frequency counts are expected not to but are not re-verified. See the 2026-10-15 revision note at the end of this document.]**

| Dim | KW value | Records < KW | Records == KW | **KW percentile** |
|---|---|---|---|---|
| `edit_dist_kw` | **0** | 0 | 1 | **0.0000%** (unique to KW) |
| `c3_total` | **776** | 3,092,219,648 | 340,179,649 | **95.04%** |
| `c6_c7_count` | **2** | 3,432,200,621 | 198,676 | **99.997%** |
| `max_transition_hamming` | 6 | 0 | 3,432,399,297 | 50.00% (invariant) |
| `fft_dominant_freq` | **16** | 776,656,635 | 433,156,350 | **28.94%** |
| `shift_conformant_count` | **17** | 3,429,763,541 | 2,635,756 | **99.96%** |
| `first_position_deviation` | **33** | 3,432,399,296 | 1 | **100.00%** (unique) |
| `mean_transition_hamming` | 3.3492 | 0 | 3,432,399,297 | 50.00% (invariant) |
| `fft_peak_amplitude` | ~374.77 | ~3,276,971,650 | ~324,161 (same histogram bin, not equal value) | **~95.48%** |

**Interpretation of marginals:**

- **Two dimensions are invariant** across all 3.43B canonical records:
  `mean_transition_hamming = 3.3492` and `max_transition_hamming = 6`. The
  *identical transition-Hamming distribution* is enforced by **C5** — the
  budget constraint that requires every valid ordering's per-k transition
  counts to equal King Wen's exact vector (proof: Appendix A, "Immediate
  from C5"). C1 and C2 contribute only *support* restrictions: a permutation
  cannot repeat a value (excludes k = 0), C2's "no-5-line" rule excludes
  k = 5, and 6-bit values cap the distance at 6 (excludes k = 7). That is
  strictly weaker than fixing the multiset — C1 + C2 leave the counts on
  {1, 2, 3, 4, 6} free, and C5 is what pins them. *(Corrected 2026-08-30:
  this bullet previously credited "the C2 'no-5-line' constraint combined
  with the C1 pair structure", contradicting Appendix A's own proof.)*
  These dimensions carry zero information for distinguishing KW from
  other valid orderings — a structural finding in its own right.

- **KW sits at the high extreme in three dimensions, plus one that is
  extreme by construction:** `c6_c7_count` (99.997% — only 198,676 tie at
  2), `shift_conformant_count` (99.96% — 2.6M tie at 17), and
  `first_position_deviation` (100% — literally unique). `c3_total` (95.04%-ile)
  is at the high extreme **by construction, not as a finding**: the canonical
  population is filtered at C3 ≤ 776 = KW's own value, so KW's top-cohort
  placement on this dimension is guaranteed by the truncation (cf. the
  analogous tautology note in [HISTORY.md](HISTORY.md) §[22]); the only
  informative content of this marginal is the tie share (9.9% of records tie
  at the ceiling 776 with KW). *(Caveat added 2026-07-22.)*

- **KW sits at the low end in `fft_dominant_freq` (28.94%-ile).** The
  dominant frequency of KW's hexagram-value sequence is 16 (a period-4
  oscillation) — lower than the typical canonical ordering's dominant
  frequency (mean ~20). The percentile placement reflects the half-bin
  convention over a heavily tied distribution, not rarity: k = 16 is the
  second-largest bin (12.62% of records share it; the mode is k = 30) —
  see Appendix B.

Each marginal-percentile gives a per-dimension view of KW's position.
None is itself dispositive.

## Bivariate structure

Five hexbin heatmaps of the 100T canonical joint distribution (1.7M
sampled points — 500 per parquet chunk (`solve.py` `p2_bivariate`), so uniform within a chunk, not across records, and a short final chunk is over-represented — KW marked with gold star) are archived at
`roae-private/viz/`: *(private staging repo — not publicly accessible)*

- `viz_edit_dist_kw__c3_total.png`
- `viz_c3_total__shift_conformant_count.png`
- `viz_fft_dominant_freq__fft_peak_amplitude.png`
- `viz_mean_transition_hamming__fft_peak_amplitude.png`
- `viz_position_2_pair__edit_dist_kw.png`

Visual observations:

- In **edit_dist × c3_total**: KW (0, 776) sits at the extreme top-left
  corner — isolated from the main distribution mass which is concentrated
  near (28, 720).
- In **c3_total × shift_conformant_count**: KW (776, 17) is in a
  top-right corner region that holds relatively few records. Both
  dimensions push KW toward their extremes jointly.
- In **fft_dominant_freq × fft_peak_amplitude**: KW (16, ~375) is in a
  modestly-populated region. The density is higher near
  (21, ~300) — "typical" orderings have higher frequency with lower amplitude.

## Joint density — de-circularized re-analysis (2026-07-26)

An adversarial circularity audit (2026-07-26) found that five of the seven KDE
dimensions are KW-referencing: `edit_dist_kw` and `first_position_deviation` are
tautological (only KW itself can score 0 / 33 — any reference ordering is the unique
minimizer of distance-to-itself), `shift_conformant_count` and `c6_c7_count` score
agreement with KW's own pair placement and adjacency pins (KW-extracted, priced
data-like in METHODS), and `c3_total`'s ceiling placement is guaranteed by the
C3 ≤ 776 population filter. The joint-KDE figures previously headlined here
("joint-density rank < 10⁻⁵", "log-density −128,260, ~12,800× lower than any sampled
ordering") are therefore the predicted signature of scoring a sequence against
templates extracted from that sequence — the same diagnosis this project renders for
D-B1 in TR-10 — and are **withdrawn as evidence**. They are retained in
[HISTORY.md](HISTORY.md) only as a record of the error.

Re-run on the two dimensions with KW-independent definitions (`fft_dominant_freq`,
`fft_peak_amplitude`), same population (100T d3 canonical, 3,432,399,297 records),
same pipeline (validated by exact reproduction of both the published marginals table
and the original −128,260.1287 figure before de-circularization): **KW's joint-density
percentile is ≈ 30%** (5 seeds × 2 bandwidth methods: 28.6–32.1%, per-run bootstrap
95% CIs ≤ ±1 pp; exact full-population 2-D histogram cross-check: 31–33% across bin
widths). KW's log-density lies within the sampled range, slightly below the mean.
KW is **distributionally unremarkable on the non-circular dimensions**. Its only mild
deviation is `fft_peak_amplitude` at the exact 95.476th percentile (one-sided
p ≈ 0.045), which does not survive the project's look-elsewhere correction
(battery bars 1.8×10⁻³ / 5.5×10⁻⁴). Exact joint tail:
P(freq = 16 ∧ amp ≥ KW's) = 0.757% — ~26 million valid orderings sit at or beyond KW. ⚠ **[Scope 2026-09-25: these figures, and the 29.32 / 31.01 / 33.85% below, come from a float32 FFT. See the 2026-09-25 revision note at the end of this document: 95.476th and 0.757% are predicted to hold at their printed precision, the 2-decimal histogram percentages may move by one in the last digit, and none has been recomputed.]** ⚠ **[Precision 2026-10-15: no recompute is scheduled. The 95.476th percentile and 0.757% stand as float32-FFT values expected to hold at their printed precision; the last printed digit of each 2-decimal histogram percentage is not guaranteed. See the 2026-10-15 revision note at the end of this document.]** ⚠ **[Reference value 2026-11-10 (CX-37B-D): `solve.py` holds King Wen's amplitude as the rounded literal 374.77, while every record, King Wen's own included, is stored as a float32 value (King Wen's is 374.7666); the same holds for `mean_transition_hamming`, literal 3.3492064 against the float32 value 3.3492064476, and the two also share a `--marginals` bin. This moves none of the figures above at its printed precision. The `--marginals` row (~95.48%, the 95.476th percentile) is binned, and 374.77 and 374.7666 fall in the same bin. The 0.757% joint tail and the 2-D histogram percentages were computed with King Wen's own computed value. Only the KDE runs behind the 28.6–32.1% seed range placed King Wen at the literal, which moves its standardized point by about 10⁻⁴ of a standard deviation; they have not been re-run, as the 2026-10-15 note already records. Codex, fix-verification round, F04-010#2; [CORRECTIONS.md](CORRECTIONS.md) CX-37B-D.]** ⚠ **[Corrected 2026-12-15 (CX-37H-Q): the sentence "Only the KDE runs behind the 28.6–32.1% seed range placed King Wen at the literal, which moves its standardized point by about 10⁻⁴ of a standard deviation" is wrong about those runs. The script that made them read King Wen's own record and placed King Wen at its float32 value, 374.7665710449219 (374.7666 above), not at the literal 374.77. So the 28.6–32.1% range was computed with King Wen's own value, not with the literal. The public `--joint-density-v2` command does take King Wen's point from the literal, but no run of that command produced the range. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-Q.]**
(Both dimensions carry the two scope caveats recorded above: they are computed on
the orientation-bearing sequence under an undeclared retention convention, and on
`k ∈ [1,31]` with the Nyquist bin excluded — see the schema-table caveat and
Appendix B.)

**Reproducing this figure — the flags are public, the inputs are not (gap recorded
2026-08-30; the two flags wired 2026-11-06, FV2-P D1490).** The [Reproducibility](#reproducibility) section's
`solve.py --joint-density` runs the **seven-dimensional** analysis whose headline
is withdrawn above; it does not run this two-dimensional re-analysis. The
re-analysis's parameters exist in the code — `p2_joint_density_v2` accepts
`dims=`, `seed=` and `bandwidth_method=` — and since 2026-11-06 `--joint-density-dims` and
`--joint-density-seed` reach them from the command line ([SOLVE_PY_CLI.md](SOLVE_PY_CLI.md)). The
recipe is `solve.py --joint-density-v2 <chunks_dir> <out.md>
--joint-density-dims fft_dominant_freq,fft_peak_amplitude --joint-density-seed
<seed> --joint-density-bandwidth {silverman,cv}`, run once per recorded seed over
the `--compute-stats` parquet chunks of the sha-`915abf30…` 100 T canonical. Those
chunks, the list of recorded seeds and an archived output are not public, so the ≈ 30% figure, any of its
five seeds and the 2-D histogram cross-check still **cannot be regenerated from the public tree alone**. ⚠ **[Corrected 2026-12-15 (CX-37H-Q): this recipe is the nearest public command, not the code that made the 28.6–32.1% range. The ten runs were made on 2026-07-26 by an inline script that called `solve.py`'s chunk sampler (`_p2_v2_load_sample`) and scikit-learn directly; no `--joint-density-v2` run produced them. Two differences are known. The script placed King Wen at its float32 amplitude, where the command uses the literal 374.77 (the 2026-12-15 note above). And for each seed the script ran `silverman` and then `cv` on one random stream, so each `cv` run drew its random numbers after the `silverman` run of the same seed, while a separate `--joint-density-bandwidth cv` call starts a new stream. A run of this recipe on the same chunks is therefore not expected to return the ten recorded values exactly, and no such run is on record. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-Q.]**
⚠ **[Corrected 2026-11-14 (CX-37C-U): until this date this paragraph was headed "the public CLI does not reach it"
and said that `--joint-density-dims` and `--joint-density-seed` "are **not exposed on the command line**, and the CLI dispatch passes neither. Consequently **no public invocation at this revision reproduces the ≈ 30% figure, any of its five seeds, or the 2-D histogram cross-check**, and the figure is published ahead of its public reproduction command.
The outstanding fix is to wire those two parameters through argparse and document them in SOLVE_PY_CLI.md". That was true until 2026-11-06, when FV2-P (D1490) wired both flags; what is still missing is the inputs and an archived output.]** The
per-run outputs (seeds, bandwidths, bin edges) are archived in
`roae-private/P2_JOINT_DENSITY.md` *(private staging repo — not publicly
accessible)*. ⚠ **[Corrected 2026-12-15 (CX-37H-Q): that file holds only the withdrawn seven-dimensional result; it has no seeds and no two-dimensional runs. The per-run outputs of the 2026-07-26 re-analysis (for each of the ten runs: seed, bandwidth method, bandwidth, percentile, bootstrap 95% interval and King Wen's log-density) are in that run's `honest_results.json`, with the per-run lines in its `worker.log` *(both in the private staging repo — not publicly accessible)*. Neither holds bin edges; the histogram cross-check is recorded by bin width (0.5, 1 and 2). [CORRECTIONS.md](CORRECTIONS.md) CX-37H-Q.]**

*[Note added 2026-12-16 (Q-1281): what made the 28.6–32.1% range, and from what input. The ten runs behind it were made on 2026-07-26 by a script that ran Python inline. For each seed it started one random generator, `numpy.random.default_rng(seed)`, called `solve.py`'s chunk sampler `_p2_v2_load_sample` (30 rows from each chunk, 102,990 rows in all), and then called scikit-learn's `KernelDensity` and `GridSearchCV` directly. No `--joint-density-v2` invocation produced these ten results. The recipe above is therefore the nearest public command, not a reproduction. Three differences between the script and the command are known in the density step, the step that runs on the chunks; the first two are the ones the 2026-12-15 note above gives. First, the script placed King Wen at its own float32 amplitude, 374.7665710449219, where the command uses the literal 374.77. This applies to both bandwidth methods. Second, the script ran `silverman` and then `cv` on the one generator of each seed. This applies to `cv` only. Both runs of a seed used the same 102,990-row fit sample, drawn first, but each `cv` run drew its cross-validation subset, its scored rows and its bootstrap resamples from the stream left after the `silverman` run. With the same chunks and the same sampling code, a separate `--joint-density-bandwidth cv --joint-density-seed <seed>` call starts with the same fit sample but skips the `silverman` scoring and bootstrap draws, so it does not replay the script's random sequence for `cv`. Exact agreement with the five recorded `cv` results is not expected, and no run of the command on these chunks is on record. Third, the command runs a step the script did not: before it standardizes the fit sample, it drops any dimension whose standard deviation in that sample (the population form, with the number of rows as its divisor), divided by the size of its mean, is below one millionth (where the size of the mean is 10⁻¹² or less, it divides by 1 instead). That step is not expected to drop either of these two dimensions, but the run did not record the sample figures that would confirm it. The `solve.py` revision and the NumPy and scikit-learn versions the script ran with were not recorded, and no comparison of the command's output with the ten recorded results is on record for either bandwidth method. The input was the 100 T d3 canonical `solutions.bin`, sha256 `915abf30cc58160fe123c755df2495e7999315afcfc6ef23f0ae22da6b56c3c5` (3,432,399,297 records), which is not in the public tree. It was cut into chunks by `solve.py --compute-stats solutions.bin <chunks_dir> --compute-stats-workers 4 --compute-stats-chunk-size 1000000`, which gave 3,433 chunks, the last one short. Those chunks were not kept, so the statement in the Reproducibility section below that all intermediate data are preserved does not hold for them; a note of the same date there says so. A fourth difference lies before the density step, in how the chunks are made. The `solve.py` arguments just given are the run's own, with the chunk directory shown as `<chunks_dir>` and the Python launcher left out, but `solve.py`'s `--compute-stats` has since been changed to cast its FFT input to float64 (the 2026-09-25 revision note at the end of this page). Chunks made with the public `solve.py` from the same input are therefore not expected to be identical to the run's chunks, and by that note King Wen's own amplitude in them is 374.7666015625, not the 374.7665710449219 the run read. The effect of this on the 28.6–32.1% range has not been assessed. Each run scored 30,000 rows drawn without replacement from its seed's shared fit sample. Each of its 1,000 bootstrap resamples drew 9,000 of those 30,000 scores with replacement, with the fitted density held fixed, and the interval runs from the 2.5th to the 97.5th percentile of the 1,000 resampled percentages. The table below gives the ten runs as the run recorded them: the bandwidth, the percentage and King Wen's log-density as the run's log printed them, the count from its results file, and the bootstrap interval from its results file rounded to two decimals. Each value in the percentage column is 100 times the count divided by 30,000, rounded to three decimals; the count takes in every scored row whose fitted log-density is at or below King Wen's, ties included. With this table the five seeds and the ten per-run results, at the precision shown, are public. To that extent the statements on this page that the list of seeds is not public (in the paragraph above and in the Reproducibility section below), and the statement in the Reproducibility section that the per-run outputs are not public, no longer hold. The table lets a reader check each percentage against its count, and the range against the ten percentages. The input is still not public, its chunks were not kept, and the run's own results file, log and script are still private, so the ≈ 30% figure still cannot be regenerated from the public tree alone. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-S.]*

| Seed | Bandwidth method | Bandwidth | Scored rows at or below King Wen | % at or below King Wen | Bootstrap 95% interval (%) | King Wen's log-density |
|---|---|---|---|---|---|---|
| 42 | `silverman` | 0.1461 | 9,530 of 30,000 | 31.767 | 30.83–32.70 | -2.6420 |
| 42 | `cv` | 0.1110 | 9,644 of 30,000 | 32.147 | 31.16–33.10 | -2.5841 |
| 43 | `silverman` | 0.1461 | 8,703 of 30,000 | 29.010 | 28.12–29.98 | -2.7182 |
| 43 | `cv` | 0.1110 | 8,832 of 30,000 | 29.440 | 28.46–30.37 | -2.6734 |
| 44 | `silverman` | 0.1461 | 9,055 of 30,000 | 30.183 | 29.33–31.13 | -2.6730 |
| 44 | `cv` | 0.1688 | 8,719 of 30,000 | 29.063 | 28.19–30.09 | -2.7162 |
| 45 | `silverman` | 0.1461 | 9,199 of 30,000 | 30.663 | 29.71–31.58 | -2.6707 |
| 45 | `cv` | 0.1110 | 9,396 of 30,000 | 31.320 | 30.33–32.28 | -2.6088 |
| 46 | `silverman` | 0.1461 | 8,865 of 30,000 | 29.550 | 28.59–30.47 | -2.6937 |
| 46 | `cv` | 0.1688 | 8,584 of 30,000 | 28.613 | 27.69–29.53 | -2.7345 |

*[Precision 2026-12-16 (Q-1281): on "per-run bootstrap 95% CIs ≤ ±1 pp" in the summary above. The figures in this note are measured on the unrounded intervals in the run's results file and are given to three decimals. Half the distance between the two ends is less than 1 percentage point for every one of the ten intervals; the largest is 0.972 (seed 45, `cv`). So the phrase holds as a half-width. It does not hold for every end measured from the run's own percentage: the upper end of the seed 44 `cv` interval is 1.026 points above that run's percentage (30.089 against 29.063). The other nineteen ends are within 1 point of their run's percentage; the largest of those nineteen distances is 0.991 (seed 42, `cv`, lower end). No interval and no percentage changes. Raised by OpenAI Codex in review of the table above. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-S.]*

**Independent re-measurement (2026-08-30 — exact, full population, no
sampling).** Both feature columns were regenerated from the same sha-verified
`solutions.bin` and the statistic recomputed as an **exact full-population 2-D
joint histogram** — deterministic, no KDE, no seed, no bandwidth choice, no
subsampling. It reproduces the published values: the joint tail
`P(freq = 16 ∧ amp ≥ KW's) = 0.757%` **exactly**, and KW's percentile at
**29.32 / 31.01 / 33.85%** for amplitude bin widths 0.20 / 0.50 / 0.10 —
bracketing both the ≈ 30% headline and its "31-33% across bin widths"
cross-check. The exact histogram is a better instrument for this statistic than
the 5-seed KDE and is preferred if the figure is restated. Detail and evidence:
`roae-private/FINDING_FFT_NYQUIST_RECOMPUTE_RESULT_2026_08_30.md` *(private
staging repo — not publicly accessible)*. ⚠ **[Precision 2026-10-15: "reproduces … exactly" compares two float32-FFT computations with each other. Under the float64 extractor 0.757% is expected to hold, and the last printed digit of 29.32 / 31.01 / 33.85% is not guaranteed. No recompute is scheduled. See the 2026-10-15 revision note at the end of this document.]**

## What this establishes

*Scope (all three claims below): every figure is a position **within the 100 T d3
canonical** (3,432,399,297 records, sha256 `915abf30…`) — a deterministic
budget-limited slice, not a random sample of the C1-C5 space. Figures derived
from `fft_dominant_freq` / `fft_peak_amplitude` additionally carry the two FFT
caveats recorded above: `k ∈ [1,31]` (Nyquist excluded) and the undeclared
orientation-retention convention.*

1. **KW is distributionally unremarkable on the KW-independent dimensions**
   (corrected 2026-07-26). On the two dimensions with KW-independent
   definitions (`fft_dominant_freq`, `fft_peak_amplitude`), KW's
   joint-density percentile is ≈ 30% — inside the population bulk of the
   3.43 billion C1-C5 valid orderings. The previously claimed joint
   atypicality ("rank < 10⁻⁵") was driven entirely by KW-referencing
   dimensions and is withdrawn (see the re-analysis section above).

2. **The marginals table remains a valid descriptive record.** KW's extreme
   marginal placements are confined to the KW-relative and KW-extracted
   dimensions (where they are guaranteed or near-guaranteed by
   construction); on the KW-independent dimensions KW is near the median
   in `fft_dominant_freq` (29%-ile, a bulk-typical value) and at the
   95.5th percentile in `fft_peak_amplitude` — a mild deviation that fails
   the project's look-elsewhere bars.

3. **Two of the proposed observable dimensions are structurally invariant**
   across all C1-C5 valid orderings: `mean_transition_hamming` and
   `max_transition_hamming`. This is itself a structural finding — **C5**,
   the transition-budget constraint, forces the transition-Hamming
   distribution to be identical across every valid ordering (Appendix A);
   C1 and C2 only restrict the support. *(Corrected 2026-08-30 from
   "the C1+C2 constraint forces …".)*

## What this does not establish

- **Not a uniqueness proof — and the original version of this analysis was
  itself an instance of the extraction problem.** Recall from
  [SOLVE_SUMMARY.md](SOLVE_SUMMARY.md#an-important-caveat): specific "KW-property extraction"
  can make almost any C1+C2 ordering appear uniquely determined. An earlier
  version of this document claimed the analysis "avoids that extraction
  problem by using dimensions chosen for general information content";
  the 2026-07-26 circularity audit found the opposite — five of the seven
  KDE dimensions were KW-referencing, and the withdrawn joint-density
  headline was the predicted signature of that extraction. *[Note added 2026-12-15 (Q-1283; a counting argument of this kind, for C1 orderings, was made earlier in external review, Codex F03-009#2): "can make almost any C1+C2 ordering appear uniquely determined" in this bullet is not a measured frequency, and it does not follow from the extraction reasoning, which shows only that a target satisfies the constraints read off it. The unreproduced historical run, a bounded 50,000-sample search, describes its targets as pair-constrained (C1) orderings, not C1+C2 orderings. Counted exactly, "almost any" does not hold for the following population and set: take an ordering uniformly at random from C1∩C2∩C4 and count the C1∩C2∩C4 orderings that have its transition counts and a complement distance no larger than its own; at most 52,360 × N of the 7.57×10⁴¹ orderings have a count of N or fewer, which is fewer than 1 in 10³¹ for N = one million. The exact frequency is still unknown. The full note, with what it withdraws, is in [SOLVE.md](SOLVE.md) §"is the constraint framework special". [CORRECTIONS.md](CORRECTIONS.md) CX-37H-R.]*
- **Not a claim about the designers' intent.** Statistical atypicality
  in observable features does not reveal whether this was deliberate
  mathematical design or the accumulation of practice-based aesthetic
  choices over generations. As elsewhere in the ROAE record: the sequence
  is the same either way; only the history differs.

## Reproducibility

All scripts and intermediate data are preserved:
⚠ **[Corrected 2026-12-16 (CX-37H-S): "All scripts and intermediate data are preserved" does not hold for the per-chunk parquet output of `--compute-stats` listed below. The chunk set made for the 2026-07-26 two-dimensional re-analysis was not kept (the Q-1281 note in §"Reproducing this figure" above), and the chunk sets of the other runs behind this page are not on record as kept either. Making chunks again with `--compute-stats` needs the input `solutions.bin`, which is not in the public tree and would itself have to be obtained or regenerated, and with the public `solve.py` they are not expected to be identical to the earlier ones (the 2026-09-25 revision note at the end of this page). Separately, on the list below: the five seeds and the ten per-run results are now public, at the precision shown, in the Q-1281 table above, so the bullet on the 2-dim ≈ 30% headline no longer holds where it says the per-seed list and the per-run outputs are not public. Apart from that pointer, this note covers the per-chunk parquet only; the other items in this list were not re-checked for it. Raised by OpenAI Codex in review of the Q-1281 note. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-S.]**

- **Input:** `solutions.bin` on the managed data disk (sha256
  `915abf30…`, 3,432,399,297 records)
- **Stat computation:** `solve.py --compute-stats` — per-record 10-dim
  vector, output as per-chunk parquet directory
- **Marginal analysis:** `solve.py --marginals` (streaming histograms)
- **Bivariate plots:** `solve.py --bivariate` (matplotlib hexbin +
  uniform subsample)
- **Joint density — the withdrawn 7-dim headline:** `solve.py --joint-density`
  (sklearn KDE + bootstrap). This reproduces the figures **withdrawn as evidence**
  in 2026-07-26 and retained only in [HISTORY.md](HISTORY.md); it does *not*
  reproduce the ≈ 30% de-circularized result.
- **Joint density — the de-circularized 2-dim ≈ 30% headline:** no public
  invocation reproduces it at this revision. `p2_joint_density_v2` accepts
  `dims=`/`seed=`, but neither is wired to a CLI flag. See §"Joint density —
  de-circularized re-analysis" for the recipe and the outstanding fix. ⚠ **[Corrected 2026-12-15 (CX-37H-Q): this bullet was missed when the flags were wired. Since 2026-11-06 (FV2-P D1490) `--joint-density-dims` and `--joint-density-seed` reach `p2_joint_density_v2` from the command line, and §"Reproducing this figure" above gives the nearest public command and says how it differs from the script that made the figure. The ≈ 30% figure still cannot be regenerated from the public tree alone: the per-seed list, the input chunks and the per-run outputs are not public. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-Q.]**
- All four subcommands consolidated into `solve.py` on 2026-04-21 per the
  single-Python-file rule; previously lived as `scripts/compute_stats.py`,
  `scripts/p2_marginals.py`, `scripts/p2_bivariate.py`,
  `scripts/p2_joint_density.py` in the staging repo.
- **Archived outputs:** `P2_MARGINALS.md` and `viz/` in the **private staging repo (not publicly accessible)**,
  `roae-private/P2_JOINT_DENSITY.md` *(private staging repo — not publicly accessible)* ⚠ **[Corrected 2026-12-15 (CX-37H-Q): that file holds only the withdrawn seven-dimensional result. The per-run outputs of the two-dimensional re-analysis are in the 2026-07-26 run's `honest_results.json` and `worker.log` *(private staging repo — not publicly accessible)*. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-Q.]**

## Appendix A: Theorem of invariant transition-Hamming distribution

**Claim.** For every ordering `S = (s₀, s₁, …, s₆₃)` satisfying C1-C5,
the multiset of 63 consecutive-hexagram Hamming distances
`{popcount(sᵢ ⊕ sᵢ₊₁) : 0 ≤ i < 63}` is identical to King Wen's:

```
{ Hamming distance : count }
     k=1 : 2
     k=2 : 20
     k=3 : 13
     k=4 : 19
     k=5 : 0      (forbidden by C2)
     k=6 : 9
     k=0 : 0      (impossible: a permutation cannot repeat values)
     k=7 : 0      (impossible: 6-bit values have max Hamming distance 6)
   ─────────
     total 63
```

**Proof.** Immediate from C5. C5 is defined as a "budget" constraint:
`budget[k] = |{i : popcount(KW[i] ⊕ KW[i+1]) = k}|` for each `k ∈ {0,…,6}`,
and the enumerator requires that any valid ordering's per-k transition
counts match this exact vector. (See `init_kw_dist` in `solve.c`, which
populates `kw_dist[]`, and every step of `backtrack`, which
decrements `budget[]` on transition placement.) QED.

**Consequences.**

1. **Any real-valued statistic of the 63-transition multiset is constant
   across all C1-C5 valid orderings.** This includes the mean (3.3492…),
   median (3), max (6), min (1), variance, skew, etc. These are not
   observable properties that distinguish KW from other valid orderings —
   they are shared-by-construction.

2. **`mean_transition_hamming` and `max_transition_hamming` should not
   have been included in the original observable-statistics schema**
   (P2_OBSERVABLES_SCHEMA.md). This is a schema bug, now documented as
   a finding: these two dimensions carry zero discriminative information
   and contribute only noise to joint-distribution estimates.

3. **The 32 within-pair Hamming distances are additionally invariant**,
   determined purely by which 32 pairs (the C1 pair classes derived
   from KW) are used. Each pair `{a,b}` contributes `popcount(a ⊕ b)`,
   a property of the pair itself, not its position. Since any valid
   ordering uses each of the 32 pair classes exactly once, the multiset
   of within-pair distances is the same across all orderings.

4. **The 31 between-pair Hamming distances therefore also have the same
   multiset across all orderings** (derivable as full multiset minus
   within-pair multiset). But individual between-pair distances at
   specific positions vary — this is where inter-ordering differentiation
   actually lives in the Hamming-distance family of observables.

A strengthened observable schema would drop mean and max in favor of
*position-conditional* transition features (e.g., "Hamming distance at
position 5-6") which can distinguish orderings.

## Appendix B: Mechanistic interpretation of KW's FFT dominant frequency

KW's hexagram-value sequence `(s₀, s₁, …, s₆₃)` has a length-64 FFT with
a clear dominant frequency at **k = 16** (period = 64/16 = 4), amplitude
374.77. The top-5 FFT amplitudes are:

| k | Period | Amplitude | Note |
|---|---|---|---|
| **16** | **4.0** | **374.77** | Dominant |
| 15 | 4.267 | 267.38 | Neighbor of k=16 |
| 30 | 2.133 | 259.94 | Near-Nyquist |
| 22 | 2.909 | 257.88 | |
| 26 | 2.462 | 182.48 | |

The concentration at k=16 means that, **in the received integer encoding of the
hexagrams**, the strongest oscillatory structure in KW's value sequence has a
period of exactly 4 positions — i.e., the signal approximately repeats every
2 pairs (each pair occupies 2 positions).

**Encoding-scoped: this reading is a property of the labels, not of the
ordering (added 2026-08-30).** The FFT is taken over raw integer hexagram IDs,
which are *not* invariant under the order-48 bit-permutation group that
[TR-5](../reports/TR5_SYMMETRY.md) proves leaves C1-C5 exactly invariant.
Applying the bit permutation (2, 0, 4, 1, 5, 3) to every hexagram value carries
King Wen to an **exact structural twin** — still C1-C5-valid, still C3 = 776 —
whose `(fft_dominant_freq, fft_peak_amplitude)` is **(21, 264.9626)** rather
than (16, 374.7666). The twin's dominant period is 64/21, not 4. TR-5 §6 states
the doctrine plainly: *"any statistic not invariant under S₄ record-relabeling
is measuring the labeling."*

```bash
python3 -c "
import solve, numpy as np
KW = solve.binary_hexagrams
P = (2, 0, 4, 1, 5, 3)                 # a member of TR-5's order-48 group
sig = lambda h: sum(((h >> b) & 1) << i for i, b in enumerate(P))
for nm, q in (('KW', KW), ('sigma(KW)', [sig(h) for h in KW])):
    x = np.array(q, dtype=np.float32); x = x - x.mean()
    a = np.abs(np.fft.fft(x.astype(np.float64))[1:32])
    print(nm, int(a.argmax()) + 1, round(float(a.max()), 4),
          'C3', solve.total_complement_distance_c3(q))
"
# KW 16 374.7666 C3 776   |   sigma(KW) 21 264.9626 C3 776
```

The percentile *arithmetic* is unaffected — the C1-C5 population is closed under
the group, so KW's position within a **fixed** encoding is well defined, and the
≈ 30% / 0.757% / 95.476th-percentile figures stand as encoding-scoped statements (and as float32-FFT figures; see the 2026-09-25 revision note at the end of this document).
What does not survive is the mechanistic reading: the period-4 interpretation
below is scoped to the received binary encoding and is **not** a structural
property of the sequence. The invariant alternatives — line-channel spectra with
a permutation-invariant aggregation, or a published orbit-sensitivity census over
all 48 transforms — have not been computed.

**Marginal-distribution comparison (refinement of the earlier marginal result).**

From the 3.43B-record marginal analysis (all counts below are
**`k ∈ [1,31]`-scoped** — see the Nyquist note that follows):

- Records with `fft_dominant_freq < 16`: 776,656,635 (22.6%)
- Records with `fft_dominant_freq = 16`: **433,156,350** (**12.62%** — the
  **second-largest** bin; the mode is **k = 30** with 493,989,408 records,
  14.39% — *corrected 2026-07-26; this line previously called k = 16 the
  "largest single bin"*)
- Records with `fft_dominant_freq > 16`: 2,222,586,312 (64.8%)

So KW's k=16 is a **bulk-typical value** — the second-largest bin of the
fft_dominant_freq distribution, not a rare value (*corrected 2026-07-26
from an earlier claim that k = 16 was itself the mode; the exact full
histogram puts the mode at k = 30*). The "29th percentile"
report for KW reflects the standard convention (half-bin rank among tied
records), not rarity — KW shares its dominant frequency with 433 million
other C1-C5 valid orderings.

**Interpretation (a proposed explanation, not tested: no shuffle or other control was run).** Period-4 structure is common across valid orderings
because the pair structure (C1) creates a natural length-2 alternation
(the a-then-b within each pair), and the aggregation of 32 such
alternations produces frequency content concentrated at or near the
**Nyquist bin** (k = 32 in a length-64 FFT) and its nearby bins. *(Corrected
2026-08-30: this read "half-Nyquist"; k = 32 **is** Nyquist for a length-64
signal, not half of it.)*

**k = 32 cannot appear in the histogram above — it is excluded by construction,
not absent from the data (added 2026-08-30).** The feature extractor computes
`amp = np.abs(F[:, 1:32])` (`solve.py`, `--compute-stats`), and the upper bound
of a NumPy slice is exclusive, so `fft_dominant_freq` ranges over `k ∈ [1,31]`
only and the Nyquist bin is never a candidate — even though k = 32 is exactly
where C1's within-pair a/b alternation (period 2) lands. An earlier revision of
this paragraph asked why the mass concentrates "at bins like k = 30 and k = 16
rather than exactly at k=32" and answered that it "requires deeper analysis";
the question was malformed — the pipeline forbids the answer it was looking for.
The residual observation still holds for the bins that *are* available: the pair
structure is not strictly periodic (different pairs have different Hamming
distances between their a and b), so period-2 content spreads across nearby bins.

**Measured impact of the exclusion (2026-08-30 — exact, full population).** The
extractor was re-run over the same 3,432,399,297-record 100 T canonical
(sha256 `915abf30…`) with the one-line fix `F[:, 1:33]`, and the two feature
columns compared cell-by-cell against the published ones:

- **3,496,831 records (0.1019%) change cell** — exactly those whose true
  spectral peak sits at Nyquist, which the fix moves to a new `k = 32` row. No
  other record moves. The truncation therefore **re-ranked** those records; it
  was not a uniform relabeling.
- **King Wen is not among them.** KW's Nyquist magnitude is **58.0** against a
  peak of 374.77, so bin 32 never wins for KW and its `(16, 374.766594)` is
  identical under both slices. ⚠ **[CORRECTED 2026-09-25 — this amplitude and the snippet's output below were the float32 values of a numpy 2.x run; see the correction after the convention caveat on the two FFT dimensions.]**
- **The published headline does not move:** ≤ **0.10 pp** at every amplitude bin
  width tested (29.32 → 29.41% at width 0.20; 31.01 → 31.10% at 0.50;
  33.85 → 33.84% at 0.10), an order of magnitude inside the published 28.6-32.1%
  seed spread — and the exact joint tail `P(freq = 16 ∧ amp ≥ KW's) = 0.757%` is
  unchanged. ⚠ **[Scope 2026-09-25: the counts and percentages in this list, and the dominant-frequency counts above, come from a float32 FFT. See the 2026-09-25 revision note at the end of this document. The 3,496,831 and the dominant-frequency counts are not re-verified under the float64 extractor, the 2-decimal percentages may move by one in the last digit, and 0.757% is predicted to hold. None has been recomputed.]** ⚠ **[Precision 2026-10-15: no recompute is scheduled. 3,496,831 and the dominant-frequency counts are exact counts of float32-FFT runs and are not re-verified as exact values, and 29.41 / 31.10 / 33.84% carry the same last-digit caveat as 29.32 / 31.01 / 33.85%. See the 2026-10-15 revision note at the end of this document.]**

**No published figure in this document requires revision on this account.** The
`k ∈ [1,31]` scope label is kept because the histogram above was computed under
the old slice. The fix `F[:, 1:33]` is correct on its own terms — 3.5 M records
carried a wrong dominant frequency and a wrong peak amplitude — and had not
landed in the public extractor as of 2026-08-30. Detail and evidence:
`roae-private/FINDING_FFT_NYQUIST_RECOMPUTE_RESULT_2026_08_30.md` *(private
staging repo — not publicly accessible)*.

```bash
python3 -c "
import solve, numpy as np
x = np.array(solve.binary_hexagrams, dtype=np.float32); x = x - x.mean()
F = np.abs(np.fft.fft(x.astype(np.float64)))
print('published slice k in [1,31]:', int(F[1:32].argmax()) + 1, round(float(F[1:32].max()), 6))
print('fixed slice     k in [1,32]:', int(F[1:33].argmax()) + 1, round(float(F[1:33].max()), 6))
print('KW Nyquist magnitude |F[32]| =', round(float(F[32]), 1))
"
# published slice 16 374.766594 | fixed slice 16 374.766594 | Nyquist 58.0
```

**The scientific refinement:** the earlier marginal writeup overstated
KW's fft_dominant_freq "distinctiveness." KW is in the distribution
bulk for this dimension (second-largest bin), not the tail. A
bulk-typical value is not distinguishing. This is an important
correction for the joint-density narrative.

## Relationship to other claims

This analysis is distinct from, and complementary to, the yield-clustering
and orientation-symmetry finding documented in SOLVE_SUMMARY.md §Observed
structural regularity. The yield-clustering result is about the enumeration
tree's per-sub-branch partition structure; this result is about the
record-level feature distribution.

Both are latent findings in the 100T canonical that were not visible
until the appropriate analytical lens was applied. Neither requires
further enumeration.

**Relationship to [Chan 2026](CITATIONS.md#chan2026) (arXiv:2604.09234).** Chan's independent
work analyzes King Wen against 100,000 random permutations of all
64 hexagrams (no constraint pre-filter). ROAE's framing is different
— we measure KW's position within the C1+C2+C3+C4+C5-constrained
solution space (~759M orderings at 11.2T, ~3.4B at 100T). The two
analyses use different baselines and address different questions:
Chan asks "is KW distinctive vs arbitrary permutations?", ROAE asks
"is KW distinctive vs other constraint-satisfying orderings?".
Chan finds KW at extreme tails of his unconstrained-permutation
baselines (mean Hamming, lag-1 autocorrelation, asymmetry findings);
ROAE's de-circularized re-analysis (2026-07-26, above) finds KW
distributionally unremarkable *within* the constraint-satisfying
population on the KW-independent dimensions — not a contradiction,
since the baselines and questions differ. Where these analyses
overlap on common observables (mean Hamming, alternation), Chan's
prior art is acknowledged — see [CITATIONS.md](CITATIONS.md) and
[SOLVE.md](SOLVE.md) / [CRITIQUE.md](CRITIQUE.md) for inline citations.

## Trigram-level addendum (2026-07-03)

The inferential trigram extension ([`roae.py --trigrams`](ROAE_PY_CLI.md)) places KW's trigram-level statistics against a
**C1-only null**, not against this document's C1-C5 canonical population ⚠ **[CORRECTED 2026-08-30 — this
read "in the same pair-preserving null framework used throughout this document". It is not the same
framework, and two different nulls in fact coexist in this addendum under that one label. `roae.py
--trigrams` builds its 10,000-ordering null by shuffling all 32 King Wen pair blocks and randomizing each
block's orientation — that imposes **C1 and nothing else**: no C2, no C3, no C4, no C5 — whereas every
other analysis in this document is computed over the budgeted C1-C5 canonical. The Classic-ends figure,
separately, conditions on C4 analytically. The canonical-population versions of the figures below are
**unmeasured**.]** Each figure is labelled with the null it was actually computed against.

**`C1-only null`** — upper/lower trigram change rates are
population-typical (47th/27th percentile).

**`C1+C4 null`** — the pure-hexagram Classic-ends concentration is **unremarkable
once its own caveat is computed** (4/6; constrained null **P = 87/465 = 0.187**, exact) ⚠ **[CORRECTED
2026-08-28 — this read "mildly notable (4/6, null P = 0.034, with the C4-fixes-two-positions caveat)".
The caveat named the right baseline and **nothing ever computed it**: the sampler shuffles all 32 pair
blocks, so 0.034 = 43/1240 is the UNCONSTRAINED null. C4 pins the pure block {63,0} into pair slot 1,
which is already an end slot, so the constrained question is whether ≥1 of the remaining 3 pure blocks
falls in slots {15,32} among 31: P = 1 − C(28,2)/C(31,2) = **87/465 = 0.1871**, exact, no simulation
needed. That is **5.40×** the published value and the verdict reverses — "mildly notable" does not
survive its own stated caveat. Verified two algebraic ways and by Monte Carlo (0.1869, 2×10⁶ draws).
The 0.034 is retained above only as the unconstrained comparison.]**

**`C1-only null`** — **no significant monotonic rank correlation was detected** between King Wen's positions
and Jing Fang's palace ordering (Spearman rho = 0.14, C1-only null P = 0.12, n = 64) ⚠ **[CORRECTED
2026-08-30 — this read "KW is statistically independent of Jing Fang's palace ordering … while being
organizationally unrelated". P = 0.12 is a **failure to reject** the no-monotonic-association null. It
establishes neither independence (a null cannot be accepted) nor the absence of non-monotonic dependence
(Spearman's alternative covers monotonic rank association only), and at n = 64 the power against small
effects is limited. The supported statement is the one now given. Claiming the orderings are
organizationally unrelated would require an equivalence test against a declared effect bound; none has been
run.]** The two great classical orderings do share constraint principles (both avoid 5-line transitions;
see the no-5 shared-property analysis).

The nuclear-map terminal set {0, 21, 42, 63} coincides exactly with C4's fixed
pair plus the final alternating pair — a classical fact whose alignment with the sequence's anchors is
noted without a significance claim (it is a property of the hexagram set, not of the ordering).

---

*Revision 2026-07-04 (primary-evidence sweep): the d3 100T record count cited in this document was corrected 3,432,399,298 → 3,432,399,297 — a 2026-05-30 doc-pass "correction" divided the file size by 32 without subtracting the 32-byte header; the sha256 anchor `915abf30…` is unaffected. See [CANONICAL_HASHES.md](CANONICAL_HASHES.md) §d3 100T.*

*Revision 2026-07-22 (C3 scope-consistency sweep): `c3_total`'s 95.04th-percentile marginal is guaranteed by the C3 ≤ 776 population filter (the canonical is truncated at KW's own value), so it is no longer counted as one of the joint-KDE outlier drivers — "4 of 8 extreme dimensions" is restated throughout as "3 of 8, plus one by construction". The only informative content of the `c3_total` marginal is its ceiling-tie share (9.9% at 100T). The KDE itself was not re-run; whether the joint-outlier magnitude changes with `c3_total` excluded is explicitly left open. No numbers in the tables changed.*

*Revision 2026-08-30 (prose-correction batch P08 — scoping and null labels; **no measured value in any table changed**): (1) the opening framing no longer describes the partial-enumeration data as a random sample of the constraint space — every cell contributes a deterministic budget-limited DFS prefix, so the figures are exact-for-the-100 T-slice and scoped to it; (2) the "560 T shifts will be small because the CIs are tight" argument is withdrawn — CI width bounds resampling variation inside the algorithm-selected slice, not selection, and TR-5 §5 measures the selection effect directly (KW present at 560 T, all 23 twins absent); (3) the invariant transition-Hamming distribution is re-attributed from "C1+C2" to **C5**, matching Appendix A's own proof, with C1/C2 credited only for the support restrictions (two sites); (4) the two FFT dimensions are labelled with the two scope caveats they carry — an **undeclared orientation-retention convention** (9 of KW's 31 single-slot orientation flips are C1-C5-valid and span `fft_peak_amplitude` 343.24-403.11) and an **encoding dependence** (the order-48 relabeling group carries KW's (16, 374.7666) to a valid twin's (21, 264.9626), so Appendix B's period-4 mechanism is encoding-scoped, not structural); (5) the Nyquist bin k = 32 is documented as **excluded by construction** by `amp = np.abs(F[:, 1:32])`, the "half-Nyquist" mislabel is corrected, and the malformed "why not exactly k = 32?" question is retired — with the 2026-08-30 exact full-population recompute recorded: 3,496,831 records (0.1019%) change cell, KW is not among them (Nyquist magnitude 58.0 vs peak 374.77), the headline moves ≤ 0.10 pp and the 0.757% joint tail is unchanged; (6) the ≈ 30% headline is flagged as **published ahead of its public reproduction command** — `solve.py --joint-density` runs the withdrawn 7-dim analysis, and `--joint-density-dims`/`--joint-density-seed` are not wired to the CLI; (7) the trigram addendum's figures are relabelled with the nulls actually used (**C1-only** shuffle; **C1+C4** analytic for 87/465), not "the same framework used throughout this document"; (8) "KW is statistically independent of Jing Fang's palace ordering" is corrected to "no significant monotonic rank correlation was detected" (P = 0.12 is a failure to reject). Reproduction commands for the FFT figures in (4) and (5) are inline in the document.*

*Revision 2026-07-26 (de-circularization): the joint-KDE headline ("rank < 10⁻⁵", "log-density −128,260, ~12,800× lower") is **withdrawn as evidence** — an adversarial circularity audit found five of the seven KDE dimensions KW-referencing (two tautological, two KW-extracted, one extreme by population construction). The section is replaced by the honest re-analysis on the two KW-independent FFT dimensions (KW joint-density percentile ≈ 30%, distributionally unremarkable); the schema table's Family column is reclassified accordingly; Appendix B's "k = 16 is the mode" is corrected (the mode is k = 30 at 14.39%; k = 16 is the second-largest bin at 12.62%); and the queued 560 T re-run is descoped. Marginal counts, the invariance theorem, and all shas are unchanged.*

*Revision 2026-09-25 (float32 FFT; **no 100 T figure changed**; the snippet amplitudes corrected the same day are recorded after the convention caveat on the two FFT dimensions): ⚠ the 100 T FFT figures in this document come from a float32 FFT. The runs behind the two FFT rows of the marginals table, the joint-density re-analysis, the exact 2-D histogram and the Nyquist re-measurement used `solve.py`'s `--compute-stats` extractor on numpy 2.x while it passed a float32 array to `np.fft.fft`, so the transform ran in complex64. The runs' own records of King Wen's amplitude carry the numpy 2.x float32 value, and a numpy 2.x run reproduced the marginals table's FFT counts exactly. `solve.py` now casts that array to float64, which reproduces what numpy 1.x computed. King Wen's stored `fft_peak_amplitude` moves up by one float32 step, to 374.7666015625. On a synthetic sample of random pair orderings (not the 100 T population; its command and seed were not recorded, so no figure from it is published), the cast moved the stored amplitude on roughly a third of records by at most one float32 step and moved `fft_dominant_freq` on a handful. No figure in this document has been recomputed under the float64 extractor. The expected effect below is a prediction from those rates, not a measurement. (1) Predicted to hold at the printed precision: the 95.476th percentile and its one-sided p ≈ 0.045, the 0.757% joint tail, ~95.48%, and the 2-decimal dominant-frequency percentages (28.94%, 12.62%, 14.39%). (2) May move by one in the last printed digit: the 2-decimal exact-histogram percentages 29.32 / 31.01 / 33.85% and 29.41 / 31.10 / 33.84%; one histogram cell crossing King Wen's count moves the percentile by about 0.0055 pp at width 0.20. (3) Exact counts, not re-verified: the dominant-frequency counts, the `~`-marked amplitude counts of the marginals table (expected to differ by about 10²), and the 3,496,831 records that change cell under the Nyquist fix. (4) Not assessed: the KDE seed range 28.6–32.1%. Settling these needs a `--compute-stats` recompute of the 100 T canonical with the float64 extractor; that recompute has not been run.*

*Revision 2026-10-15 (float32 FFT, the decision recorded; **no figure changed and none recomputed**): the exact recompute that the 2026-09-25 note names as the way to settle the 100 T FFT figures will not be run. It would need the 100 T canonical `solutions.bin`, which is not in the tree, regenerated first (CANONICAL_HASHES.md: approximately 11-19 hours on a 128-vCPU machine, longer in proportion on fewer cores) and then the `--compute-stats` and exact-histogram passes run over it, and no conclusion of this document rests on the digits it could move. The figures are kept as computed, with a float32 FFT, and each is scoped to the precision it is expected to keep under the float64 extractor that `solve.py` now uses. (1) Expected to hold at the printed precision: the 95.476th percentile and its one-sided p ≈ 0.045, the 0.757% joint tail, ~95.48%, and the dominant-frequency percentages (28.94%, 12.62%, 14.39%, 22.6%, 64.8%). (2) Last printed digit not guaranteed: the exact-histogram percentages 29.32 / 31.01 / 33.85% and their Nyquist-fix counterparts 29.41 / 31.10 / 33.84%, because one histogram cell crossing King Wen's count moves the percentile by about 0.0055 pp at width 0.20. (3) At risk as exact values: the 3,496,831 records that change cell under the Nyquist fix, and the `~`-marked amplitude counts of the marginals table, which the table already gives as approximate. The dominant-frequency counts (776,656,635, 433,156,350, 493,989,408 and 2,222,586,312) are expected not to change, but they are not re-verified. (4) Not assessed: the KDE seed range 28.6–32.1%. These are predictions from per-record rates measured on random pair orderings, not measurements on the 100 T population (see the 2026-09-25 note). The conclusions do not depend on the at-risk digits: the ≈ 30% headline lies inside its own 28.6–32.1% seed spread, and the 95.476th percentile misses the look-elsewhere bars by more than an order of magnitude. Short dated notes beside the figures point here.*
