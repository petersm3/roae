# Solving the King Wen Sequence

> **Authority note (legacy narrative).** This page predates the 2026-07 technical-report suite and is
> retained as the project's working scientific record. Where this page and the
> [technical reports](../reports/README.md) (or [CRITIQUE.md](CRITIQUE.md)) disagree, **the reports
> win** — the discrepancy is a bug in this page (the same convention as
> [CLAIMS_DECIDED.md](CLAIMS_DECIDED.md)).

> Canonical sha256 hashes, record counts, and reproducibility parameters are listed in [CANONICAL_HASHES.md](CANONICAL_HASHES.md). The deepest published partial enumeration is the **d3 560T canonical (10,525,271,997 orderings, sha `9a968fa2…`, 2026-06-08, CANONICAL-verified 2026-06-30)**; the d3 100T canonical (3,432,399,297 orderings, `915abf30…`) is the next-deepest and remains the dataset under which many of the findings in this document were originally computed. Both are validated via the Partition Invariance theorem in [PARTITION_INVARIANCE.md](PARTITION_INVARIANCE.md). See [HISTORY.md](HISTORY.md) for narrative provenance. Full `solve.c` command-line reference (subcommands, env vars, exit codes): [SOLVE_C_CLI.md](SOLVE_C_CLI.md). The 560T `--analyze` pass completed 2026-06-11; findings that re-evaluated at 560T (boundary-minimum analysis, KW vs C3-minimum, top pairwise MI, conditional entropy) are summarized in [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §"560T canonical results" and in [CRITIQUE.md](CRITIQUE.md) §"Update (2026-06-11, corrected 2026-07-04)". Structural findings depending on KW's membership in the canonical set transfer directly to 560T because the 100T set is a strict subset of the 560T set.
>
> **C3 below the ceiling (2026-04-20, from the d3 100T [--c3-min](SOLVE_C_CLI.md#--c3-min) analysis):** King Wen's C3 of 776 is the highest value among the 3.43B canonical records, and that holds by the rule's definition: C3 is defined as C3 ≤ 776, King Wen's own value ([SPECIFICATION.md](SPECIFICATION.md) §C3), so no C1–C5 record can exceed it. The measurement is the spread below the ceiling. Minimum C3 = 424 (221 records). KW sits at the ceiling of the constraint C3 ≤ 776, NOT the floor. The common framing "KW places complements unusually close" is now refined: relative to orderings satisfying every *other* constraint (C1+C2+C4+C5 — the differential population, C3 itself not applied), yes (KW is at the 3.9th percentile of that sampled population; scope label corrected 2026-07-22 — earlier text said "C1-only", but the project's own C1-scope figures are 6.4-8.1% — C3|C1 = 6.42% via `--null-pair-constrained` (exact: 6.4211367496%, `verify.py --check-null-g --unpinned`), exact 8.106% at C1&C4 via `verify.py --check-null-g` — so no C1-only scope supports 3.9% — and the 3.9% is itself **flagged 2026-08-01**, see §Rule 3); relative to the C1–C5 canonical population that solve.c enumerates, KW is at the ceiling that every record must meet or undercut, with 90.09 % of canonical records strictly below it in C3 (3,092,219,648 of 3,432,399,297) and the remaining 9.91 % (340,179,649 records) tied with it at 776 ([c3_min_output.log](../runs/20260419_100T_d3_d128westus3/c3_min_output.log)). **This breaks the derivability axiom "minimize C3"** (negative result for Open Question #7 Phase A Day 1 MVP). The 221 C3=424 records form a "C3-extremal family" structurally distinct from KW. ⚠ *(Reworded 2026-11-14, CX-37C-Z: this banner was headed "Novel 2026-04-20 finding", and said KW "is actually at the C3-maximum" and "no record exceeds it on complement proximity". Those words stated a position that holds by the rule's definition as a finding. The old text is quoted in full in [CORRECTIONS.md](CORRECTIONS.md) CX-37C-Z.)*
>
> **Legacy shorthand:** `solve.c`'s console strings and older project text call the enumerated population "the C1+C2+C3 canonical" — historical naming for the **C1–C5** canonical; see [METHODS.md](../reports/METHODS.md) §"Legacy shorthand".
>
> Older figures (31.6M, 742M) were invalidated by the sub-branch filename collision bug and the hash-table probe-cap bug respectively (both fixed 2026-04). This document has been revised; legacy paragraphs referring to 742M should be read as historical context only, and any "X at dataset-size Y" claim should be verified against the **current** canonical rows in [CANONICAL_HASHES.md](CANONICAL_HASHES.md) — d3 10T `b85c8871…`, 706,427,594 records (two cross-build archives, listed in CANONICAL_HASHES.md §d3 10T) and d2 10T `a09280fb…`, 286,357,503 records (`runs/20260418_10T_d2_fresh/`). **Caveat:** several d3 figures below are still sourced from `runs/20260418_10T_d3_fresh/analyze_output.log.gz`, which documents the **deprecated** d3 10T canonical `f7b8c4fb…` (706,422,987 records, −4,607 vs the current `b85c8871…`; see CANONICAL_HASHES.md §Deprecated canonicals and that directory's own DEPRECATED README). Those figures are sha-labelled where they appear and have not been re-derived on the current canonical.

Can the King Wen sequence be reconstructed from a small set of rules?

For a plain-language version, see [SOLVE_SUMMARY.md](SOLVE_SUMMARY.md).

## The question

The [King Wen sequence](https://en.wikipedia.org/wiki/King_Wen_sequence) is one specific ordering of 64 hexagrams out of 64! (~10^89) possibilities. ROAE's analysis has identified several mathematical constraints the sequence satisfies. This document asks: are those constraints sufficient to *reconstruct* the sequence from scratch? The initial companion prototype (`solve.py`, Python) explored this question interactively; the production enumerator (`solve.c`, multi-threaded C) produces the canonical shas cited above.

## The rules

Six constraints were identified during analysis, listed in order of discovery. Mathematical analysis (Theorem 2 below) later showed **Rule 4 (XOR) is redundant** — derivable from Rule 1 alone. The formal constraint set is therefore **five constraints, numbered C1–C5** in [SPECIFICATION.md](SPECIFICATION.md) — of which **four are logically independent: {C1, C3, C4, C5}**. C2 is implied by C5's histogram (zero 5s) and is retained only as an O(1) solver pre-filter, exactly as the table below records. *(Corrected 2026-08-30: this read "the minimum independent rule set is therefore five rules", contradicting both its own table and [SPECIFICATION.md](SPECIFICATION.md) §Numbering note, which give the minimum independent set as {C1, C3, C4, C5}.)*

| Discovery order | Formal label | Independent? |
|---|---|---|
| Rule 1 — Pair structure | **C1** | ✓ required |
| Rule 2 — No 5-line transitions | **C2** | implied by C5 (zero 5s in the histogram); kept as O(1) solver pre-filter |
| Rule 3 — Complement proximity | **C3** | ✓ required |
| Rule 4 — XOR algebraic | — | ✗ **redundant — Theorem 2 of C1** |
| Rule 5 — Starting pair | **C4** | ✓ required |
| Rule 6 — Difference wave distribution | **C5** | ✓ required (and implies C2) |

For boundary-level adjacency constraints (C6, C7) needed to single out KW within the C1–C5 family, see §Differential analysis and SPECIFICATION.md.

### Rule 1: Pair structure (C1)

Group all 64 hexagrams into 32 consecutive pairs. Each pair must be a hexagram and its 180-degree rotation (reverse). For the 8 symmetric hexagrams that equal their own reverse (forming 4 complement pairs), the bitwise complement (inverse) is used instead. This pairing is unique — there is exactly one way to assign the 32 pairs.

### Rule 2: No 5-line transitions (C2)

No two consecutive hexagrams may differ by exactly 5 lines. Within reverse/inverse pairs this is automatic, so the constraint applies only at the 31 between-pair boundaries.

**Proof that within-pair distance is never 5:** For reverse pairs, reversing a 6-bit number compares bits in symmetric pairs: (0,5), (1,4), (2,3). Each mismatch contributes 2 to the Hamming distance (once at each position in the pair), so the distance is always 2 × (number of mismatched pairs) = 0, 2, 4, or 6. For inverse pairs, every bit is flipped, so the distance is always 6. In both cases, the distance is even and can never be 5.

### Rule 3: Complement proximity (C3)

The constraint applies a ceiling on the mean positional distance between each hexagram and its complement (all lines toggled): `cd(S) ≤ 12.125`. King Wen's mean complement distance is 12.125 exactly (12.1 to 1 decimal); unconstrained random orderings average ~21.7, and the exact mean under the pair-constrained (C1&C4) null is 16.25 (from E[G] = 128, `verify.py --check-null-g`; scope label corrected 2026-07-22 — the ~21.7 figure was previously misattributed to pair-constrained orderings). KW satisfies the constraint by construction (the threshold is KW's value). *(Added 2026-09-25, V3A-135#3: a third mean belongs beside these two — the **pair-only (C1)** null, opening pair free, is **16.75** = (8 within-pair complement couples at distance 1 + 24 cross-pair couples at mean distance 22)/32. The default `solve.py` rule-set printout had kept the pre-2026-07-22 scope label for ~21.7 until this date; it now prints all three means with their scopes.)*

**Note on the threshold (and what's defensible).** The formal constraint in [SPECIFICATION.md](SPECIFICATION.md) is `cd(S) ≤ 12.125`, where 12.125 is King Wen's *exact* complement distance — extracted from the sequence rather than derived independently. The constraint is therefore **reverse-engineered**: King Wen satisfies it by construction.

> ### ⚠ FLAGGED 2026-08-01 — the "3.9th percentile" figure is withdrawn from citation
>
> **This is the authoritative statement of the flag.** *Scope corrected 2026-08-08: this previously
> read "Every other occurrence of the 3.9th-percentile figure in this repository points here." That
> was a **repository-scope** claim and it was false — true of the `*.md` corpus, but the figure also
> occurs in **code and data** (`solve.c`, `solve.py`, `enumeration/`), where several sites do not
> point here and at least one asserts the withdrawn framing affirmatively. Those sites are tracked in
> task #140 and are being corrected through the sha-anchored `solve.c` pipeline (#67) rather than by
> hand-editing an anchored file. The mechanism is the one CX-13 hit: a correction whose `Documents:`
> scope names four markdown files does not reach a `printf`.* The number is not retracted-as-known-wrong-and-replaced;
> it is flagged as **not supported by the population it is labelled with**, on two independent grounds,
> and it should not be cited pending the measurement named at the end.
>
> **(1) It contradicts the suite's own ledger, at the same scope and the same counting convention.**
> At the C1+C2+C4+C5 scope the percentile just *is* the C3 acceptance rate, because C3 is the predicate
> `cd ≤ 776` and 776 is King Wen's own value. [METHODS.md](../reports/METHODS.md) §"Canonical
> quantities" publishes both endpoints in the **raw orientation-explicit** convention:
> |C1∩C2∩C4∩C5| = 1.097051×10³⁹ (**exact**, two-instrument) and |C1–C5| = 1.3287×10³⁸ (Knuth estimate,
> ±0.02%). Their ratio is **12.1%**, not 3.9% — a factor of ~3.1, and no convention gap can absorb it
> because both rows carry the same convention label.
> [TR-9](../reports/TR9_PRICING_THE_CONSTRAINTS.md)'s bit ledger agrees independently: the C3 layer
> costs ≈3 marginal bits (129.7 → 126.6), i.e. a factor of ≈8–9, i.e. ≈12%. Removing the ceiling-tie
> mass (~10% of the canonical, so ~1.2% of the pre-C3 population) still leaves ≈11% strictly below KW.
> The direction is wrong too: the exact bare C1&C4 tail is 8.106% and the exact C3|C1 rate is
> 6.4211367496%, so conditioning further should not drop the rate to 3.9%.
>
> **(2) The measured population is, with overwhelming likelihood under uniform sampling (a sample's minimum can exceed the population's; the inference is statistical, not logical — the 3.9 % figure it concerns is already flagged do-not-cite), not the labelled population.** The 3.9% is a statistic of
> the **13,296-ordering `solve.py` differential sample**, whose stated complement-distance range is
> **[11.75, 14.5]** (see [Differential analysis](#differential-analysis) below). But the *stricter*
> C1–C5 canonical — a **subset** of C1+C2+C4+C5 — contains orderings at cd = 6.625 (100T) and 6.125
> (560T). A uniform sample of 13,296 orderings from a population that reaches that far below 11.75 would
> almost surely reach below 11.75 too, so the sample is almost certainly not a uniform sample of C1+C2+C4+C5; it is a narrow budgeted slice, and this suite's own repeated
> lesson (TR-5, TR-7, and the "yield-16 laggard" episode in [CRITIQUE.md](CRITIQUE.md)) is that
> budgeted slices are biased windows, not miniature populations.
>
> **What survives untouched.** KW's complement distance is genuinely low against unconstrained random
> permutations (0th percentile), and **8.106% exact** under the bare pair-constrained C1&C4 null
> (`verify.py --check-null-g`). Both are separately sourced and unaffected. The C3-ceiling finding
> (KW sits at the C3 *maximum* within the C1–C5 canonical; that position holds by the rule's definition, since the ceiling is KW's own 776 — 2026-11-14, CX-37C-Z) is unaffected. What does **not** survive is
> the specific "3.9th percentile / lowest 4%" claim at the C1+C2+C4+C5 scope, and any novelty or
> "genuinely unusual" framing resting on it.
>
> **What would settle it.** A weighted-Knuth estimate of the indicator `cd ≤ 776` over
> C1∩C2∩C4∩C5 — the same instrument already used for every other population fraction in the suite —
> reported with its probe count, `SOLVE_THREADS`, and CI per [METHODS.md](../reports/METHODS.md)
> §"Knuth estimator CIs". The ledger ratio already predicts ≈12.1%; that run would confirm it directly and
> supply the interval the current figure has never had. Until then the honest statement at this scope
> is **"≈12% by the ledger"**; the n=31 battery has since estimated it directly, `P(cd ≤ 387) = 0.120937` [0.120299, 0.121578] (an ESTIMATE with a 95 % Wilson interval, row `a1_q4ac`; [TR-12](../reports/TR12_QUERY_PROGRAM.md) §Q4). *(Added 2026-10-02: that estimate is the measurement this paragraph asked for. It is a uniform sample of C1∩C2∩C4∩C5 rather than a weighted-Knuth run, with the same indicator (walk units `cd ≤ 387`, `cd = 2·(walk_cd + 1)`). It agrees with the ledger: 1.3287×10³⁸ / 1.097051×10³⁹ = 0.12112 lies inside its interval. No separate weighted-Knuth run is planned.)*

What is **scientifically defensible** for publication:
- KW's complement distance is low relative to orderings satisfying every other rule — Rules 1, 2, 5, 6, i.e., C1+C2+C4+C5, with Rule 3 (C3) itself not applied — and **the size of that effect is ≈12%**: 12.1% by the ledger and 12.09% [12.03%, 12.16%] by direct estimate (attested; see the flag block above) *(corrected 2026-10-02: this read "currently unresolved", which predates the estimate)*, and the long-published 3.9th-percentile figure is flagged above and should not be cited. Under the bare pair-slot null (C1&C4 only — no C2/C5 conditioning), the exact tail is **P(C3 ≤ 776) = 8.106%** (`verify.py --check-null-g`). *(Scope label corrected 2026-07-22: earlier versions of the docs variously attributed the 3.9% to C1-only, C1+C2 / Rules-1-2, and Rules-1-6 populations; the measured population was labelled C1+C2+C4+C5 — which the 2026-08-01 flag above shows it is not.)*
- Within the **C1–C5 canonical** (3.43B orderings at 100T d3), KW sits at the **C3 ceiling (= 776)**, not the floor; ~340M orderings tie with KW at 776, minimum is 424. ([SOLVE_SUMMARY.md §Rule 3](SOLVE_SUMMARY.md).)
- These two statements are about different reference populations and are both true. The "low percentile" framing is appropriate at the C1+C2+C4+C5 scope — though its *magnitude* is flagged above (the ledger and a direct estimate both give ≈12%, not 3.9%); the "ceiling cohort" framing is the correct C1–C5 framing.

What is **NOT defensible** in publication:
- Claiming `cd ≤ 12.125` is a derived / structurally significant threshold. It isn't. It's KW's value, used as a filter.
- Claiming KW "minimizes" complement distance simpliciter, without scope qualification. The minimization is **false at every measured scope**: sampled Rules 1-2 (C1+C2) orderings beat 12.125 — five witnesses at cd 8.5, 9.9, 10.6, 11.6, 11.8 (`python3 solve.py --narrow --seed 42 --trials 100000`) — and it's false relative to the C1–C5 canonical, whose minimum cd is 6.125 at 560T.
- Implicitly inferring uniqueness from KW satisfying the constraint. The constraint was chosen to admit KW; that admission is tautological. The non-tautological finding is the percentile/ceiling structure described above.

### Rule 4: XOR algebraic constraint (REDUNDANT — Theorem 2 of C1)

The XOR of each pair must produce one of exactly 7 values: `001100`, `010010`, `011110`, `100001`, `101101`, `110011`, `111111`. **This is not an independent rule** — it is a mathematical consequence of Rule 1 (every reverse/complement pairing of {0..63} draws its XOR values from exactly these 7, and the Rule-1 pairing attains all seven of them; see Theorem 2 below, including its 2026-09-21 correction on which half is universal). Retained in this list for historical/discovery-narrative purposes only; the formal constraint set in [SPECIFICATION.md](SPECIFICATION.md) drops it. The Monte Carlo Level 3 result below empirically confirms it adds zero filtering.

### Rule 5: Starting pair (C4)

The sequence begins with ䷀ #1 (#1, 111111) and ䷁ #2 (#2, 000000).

### Rule 6: Difference wave distribution (C5)

The difference wave (Hamming distances between consecutive hexagrams) must have exactly this distribution: two 1-line transitions, twenty 2-line, thirteen 3-line, nineteen 4-line, and nine 6-line. No 0-line or 5-line transitions.

The mean of this distribution is `(1·2 + 2·20 + 3·13 + 4·19 + 6·9) / 63 = 211/63 ≈ 3.349`. **Note:** [Chan (2026, arXiv:2604.09234)](CITATIONS.md#chan2026) independently reported KW's mean Hamming distance between consecutive hexagrams as 3.35 at the 98.2nd percentile vs 100,000 random permutation baselines — i.e., ROAE's structural constraint C5 and Chan's statistical-vs-random framing describe the same numerical phenomenon. Chan's research predates ROAE; the distinctness-of-mean-Hamming observation is Chan's prior art under the statistical framing. ROAE's contribution is encoding the EXACT distribution multiset (not just the mean) as a hard constraint and enumerating its solution space. See [CITATIONS.md](CITATIONS.md).

## Method

The solver samples random pair-constrained sequences and tests how many survive each cumulative level of constraints. This estimates how much each rule narrows the solution space.

The search space is 32! x 2^32 (~1.1 x 10^45) — the number of ways to order 32 pairs and choose an orientation for each. Exhaustive enumeration is impossible, so we use Monte Carlo sampling (100,000 trials per level).

## Results

With `--seed 42 --trials 100000`:

| Level | Constraint | Surviving | Rate |
|-------|-----------|-----------|------|
| 0 | Pair structure (baseline) | 100,000 | 100% |
| 1 | + No 5-line transitions | 4,271 | 4.27% |
| 2 | + Complement distance <= 12.1 | 314 | 0.31% |
| 3 | + XOR products within 7 values | 314 | 0.31% |
| 4 | + Starts with ䷀ #1 / ䷁ #2 | 5 | 0.005% |
| 5 | + Exact difference distribution | 0 | 0% |

### What each level tells us

**Level 1 (4.27%):** The no-5 constraint eliminates ~96% of pair-constrained orderings. This is consistent with ROAE's finding that ~4% of pair-constrained orderings avoid 5-line transitions.

**Level 2 (0.31%):** Complement proximity is a powerful constraint, eliminating ~93% of the Level 1 survivors. This confirms that complement placement is a genuine independent constraint, not a side effect of the pair structure.

**Level 3 (0.31%):** The XOR constraint adds nothing — every sequence that satisfies Levels 1-2 also satisfies Level 3. The XOR algebraic regularity is a *consequence* of the pair structure and complement proximity, not an independent rule.

**Level 4 (0.005%):** Fixing the starting pair eliminates almost everything. Only 5 out of 100,000 pair-constrained sequences satisfy all four non-trivial constraints AND start with ䷀ #1 / ䷁ #2.

**Level 5 (0%):** Zero samples survive all six rules. The combination is extraordinarily selective — but we cannot determine from sampling alone whether it produces exactly one sequence (King Wen) or a small number of alternatives. The total C1–C5 space is now estimated at ≈10³⁸ (see [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md)), so "a small number of alternatives" is superseded — the space is astronomically large, and King Wen is one of many valid orderings.

### Are the 5 Level 4 survivors similar to King Wen?

No. The survivors share only 1-2 of 32 pair positions with King Wen, and their difference waves match only 16-24 of 63 transitions. They satisfy the same global constraints but have completely different local structure.

## Interpretation

The six rules narrow the space from ~10^45 sequences — but **not to something unique**. *(Corrected 2026-08-01: this paragraph said "possibly unique". The C1–C5 space is measured at ≈1.33×10³⁸ orderings, and even adding the identifying C6/C7 adjacency pins leaves ≈5.21×10³¹ — see [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md) and [TR-4](../reports/TR4_SIZE_OF_THE_SPACE.md) §4. The uniqueness reading was refuted 2026-07-02 and is one of this project's principal results; it should not be described here as an open possibility.)* The strongest individual constraints are:

1. **Pair structure** — reduces the problem from 64! to 32! x 2^32 (from ~10^89 to ~10^45)
2. **Complement proximity** — eliminates roughly **92–94%** of pair-constrained orderings (C3 passes at ~6–8% given C1: exactly 6.4211367496% under the C1 null and 8.106% under C1&C4, `verify.py --check-null-g`; Level-2 Monte-Carlo gives 7.35% at C1+C2). *(Corrected 2026-08-01 from "~99.7%", an early sampling-era figure contradicted by every exact measurement since.)*
3. **Starting pair** — eliminates ~98.4% of remaining orderings
4. **Difference distribution** — eliminates all remaining samples

The XOR constraint is redundant. It's a real algebraic property but it's implied by the other constraints.

## Open questions

1. ~~**Is King Wen the unique solution?**~~ **ANSWERED — NO (2026-07-02).** The early sampling (0 survivors at Level 5 from 100,000 trials) reflected the limits of sampling, not uniqueness. Unbiased Knuth estimation over the exact production search tree measures **≈1.33×10³⁸** C1–C5 orderings, and **≈5.21×10³¹** still satisfy C1–C7 — so the published constraint system does not determine the sequence, and within the enumerated datasets King Wen is singled out only with identifying boundaries beyond C1–C7 ([BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md)). See [TR-4](../reports/TR4_SIZE_OF_THE_SPACE.md) §4 and [CLAIMS_DECIDED.md](CLAIMS_DECIDED.md). *(This question was left listed as open here for a month after it was settled — the refutation is a headline result of the project, not an outstanding item.)*

2. **What is the missing local rule?** The global constraints (complement distance, difference distribution) eliminate most sequences, but the 5 Level 4 survivors show that local ordering information is needed to pin down King Wen. What rule governs *which* pairs are adjacent to *which*?

3. **Can the difference distribution be derived?** *(Partially answered.)* Rule 6 (C5) specifies the exact counts of each transition type. It is **not** derivable from the others — but the implication runs the other way: **C2 is implied by C5's histogram**, so the formal minimum independent rule set is **{C1, C3, C4, C5}** (C2 is retained in the solver only as an O(1) boundary pre-filter). See [SPECIFICATION.md](SPECIFICATION.md) §Numbering note. What remains open is whether C5 itself has a first-principles derivation rather than being extracted from King Wen.

4. **Is there a constructive algorithm?** *(Partially answered — and only at a narrow scope.)* Dataset-uniqueness needs C1–C5 **plus an identifying set of greedy boundary constraints** — `{4, 27, 25, 21, 1}` at 100T and 560T, four at either 10T dataset ([BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md)) ([SPECIFICATION.md](SPECIFICATION.md) §"Constructive algorithm", the paragraph following the recipe); C1–C7 alone does not suffice even within the enumerated datasets (14 non-KW records survive C6+C7+boundary-4 at 560T), and full-space uniqueness of C1–C7 was **refuted 2026-07-02** (≈5.21×10³¹ survivors). `python3 solve.py --reconstruct` does **not** run that recipe: it *replays* King Wen's own choice at every step (`# Pick King Wen's actual choice`) and displays the per-step branching count, so its closing "matches King Wen exactly" is true by construction, not a derivation. *(Corrected 2026-09-02, code batch C3: until then that mode's summary text asserted "the specification's uniqueness holds globally" — refuted — and printed it on every default run. It now states the scope above, with the 5.21×10³¹ and 14-survivor figures sourced from [SPECIFICATION.md](SPECIFICATION.md); `tests.py` reads them out of that page and requires the runtime output to carry them, so the two cannot drift apart again. The unqualified "matches King Wen exactly" is scoped in the output too.)* What remains open is whether a **greedy** construction suffices: it does not, because individual steps admit multiple locally valid choices and uniqueness is a global property requiring lookahead or backtracking.

## Local ordering analysis

Three analyses investigate the missing local rule (`--local`):

### Pair adjacency graph (`--graph`)

The no-5 constraint barely restricts pair adjacency. Nearly every pair can neighbor every other pair (mean 31/31 neighbors). The graph is almost complete, meaning the no-5 rule provides essentially no local filtering. The local rule must come from something other than Hamming distance constraints. *(2026-09-25, V3A-135#5: the mode's closing "total path freedom" line summed the decimal DIGIT COUNTS of the per-step option counts instead of their logarithms, printing ~10^53 for a product that is 31! ≈ 8.2228×10³³; it now prints log₁₀ of the product, ~10^33.9. No document had cited the old figure.)*

### Boundary features (`--boundaries`)

At the 31 between-pair boundaries, the analysis checks for trigram relationships: shared upper trigram, shared lower trigram, upper-to-lower exchange, and lower-to-upper exchange. Results:

- **ANY trigram link: 12/31 (39%)** — but random pair-constrained orderings average 12.4/31 (King Wen at 37th percentile). Trigram linking is **not** the local rule — it's completely typical.
- Hamming distance at boundaries peaks at 3 (42%), with 2 (26%) and 4 (23%) common. No single distance dominates.

### Sequential construction (`--construct`)

Building the sequence pair by pair, at each step the solver counts valid next-pairs under the no-5 constraint. Mean options per step: ~28.9 valid oriented choices (out of ~32 available oriented choices). Almost no steps are forced — 30 of 31 steps are genuine decision points.

Three heuristics were tested against King Wen's actual choices:

| Heuristic | Correct | Rate |
|-----------|---------|------|
| Minimum Hamming distance | 3/31 | 10% |
| Maximum Hamming distance | 6/31 | 19% |
| Trigram link at boundary | 12/31 | 39% |

**Each heuristic must be scored against its own null, and they are not the same null.** For a *selection* heuristic — pick one of the ~29 options open at a step — uniform random choice would match King Wen about 1 time in 31 only if no two options tied, and on the two Hamming-distance rows many do. The applicable null is the **tie-aware** one — the expected rate if each next pair were drawn uniformly from that step's valid options, ties counted — and `python3 solve.py --construct` prints it per heuristic: **14.90%** for minimum distance and **20.21%** for maximum distance, against King Wen's 9.68% (3/31) and 19.35% (6/31). King Wen sits **below** both, so neither is a preference. ⚠ **[CORRECTED 2026-09-25 (V3A-135#2) — this sentence said 3/31 and 6/31 sit at and modestly above a one-in-31 baseline and that a tie-aware null had not been computed. Computed, the tie-aware nulls put King Wen at or below on all three rows (the trigram row's selection-framed null is 43.03% against 38.71%). No headline figure moves.]** The trigram row is **not** a selection test but a *presence* test, and its null is the one measured in §Boundary features above: random pair-constrained orderings average **12.4/31** any-trigram-link boundaries. Against that null King Wen's 12/31 is **completely typical** (37th percentile) — so trigram linking is not a "best predictor" at all, and it is not the local rule. *(Corrected 2026-08-30: this passage previously scored all three rows against a single "~1 per heuristic" baseline and ranked trigram linking first at 39% — a one-in-29 selection baseline applied to a statistic whose own null is ~40%, contradicting §Boundary features fourteen lines earlier.)* The local rule is not a simple "always pick the option with a shared trigram" or "always pick the nearest neighbor."

### What the local analyses reveal

The local ordering rule remains undiscovered. It is:
- **Not about Hamming distance** at boundaries (no consistent preference)
- **Not about trigram sharing** (39% match, but random achieves the same rate)
- **Not forced by the no-5 constraint** (nearly every pair can neighbor every other)
- **Something more complex** — possibly involving multi-step lookahead, global optimization, or a principle not captured by pairwise boundary features

## Deep analysis

Six additional analyses probe the structure more deeply (`--deep`):

### Constrained enumeration (`--enumerate`)

Backtracking search with the constraint rules finds **King Wen among the solutions**, but also finds millions of other valid sequences. An early 30-second search (7.2M nodes) found 16,248 solutions before budget exhaustion; large-scale enumerations under the current canonical solver find hundreds of millions of unique pair orderings (d3 10T: 706,427,594; d2 10T: 286,357,503). **The five constraints (C1-C5) are NOT sufficient to uniquely determine King Wen.**

The closest non-King-Wen solution matches 62/64 positions (just one pair orientation flipped). Many solutions share 25-30 of 32 pair positions with King Wen. The rules constrain the space heavily but leave substantial local freedom.

### Information content (`--info`)

The known rules remove **~169 of the 296 bits** needed to specify a permutation of 64 (log₂ 64! = 296.0), leaving **~127 bits** of unknown information: the measured C1–C5 population is 1.3287×10³⁸ ≈ 2^126.6 ([TR-9](../reports/TR9_PRICING_THE_CONSTRAINTS.md) §"The measured ledger" is the authority for this row). Any rule that would pin King Wen down from C1–C5 therefore has to encode ~127 additional bits; adding the C6/C7 adjacency pins leaves ≈5.21×10³¹ ≈ 2^105.4, so ~105 bits remain even then. *(Corrected 2026-08-30: this passage previously reported ~176 bits removed and ~120 remaining — stale `--info`-era arithmetic that matches no current published scope, and it understated the measured C1–C5 population by a factor of ~100. Corrected in the tool 2026-09-02, code batch C3: `solve.py --info` printed those superseded figures as its headline answer for the next three days. The heuristic ladder is kept, now labelled `HISTORICAL ESTIMATE`, and the report closes on a **MEASURED** block derived from `H2_N_CAN` — the same constant the rest of `solve.py` uses — so the command's own arithmetic cannot drift away from this row. `tests.py` asserts that the printed bit figures equal `log₂` of the published populations.)*

### Trigram path analysis (`--trigram-paths`)

Upper and lower trigram paths through the sequence are unremarkable:
- Self-transitions: 4-5 per path (random mean: 3.5, ~53rd-73rd percentile)
- Both trigrams change simultaneously in 54/63 transitions (86%), slightly below random (89%, 14th percentile)
- Uses 46-49 of 64 possible trigram transition types (43-44 of the 56 non-self types)

No trigram path property distinguishes King Wen from random pair-constrained orderings.

### Line-by-line decomposition (`--line-decomp`)

Each line position traces a binary sequence through the 64 hexagrams. All 6 lines have exactly 32 ones and 32 zeros (forced by the complete permutation). Autocorrelation is slightly negative for all lines (typical of pair-constrained orderings). **Line 2 is anomalous**: its autocorrelation (-0.016) is at the 93rd percentile — much less negative than random. This could indicate that line 2 was given special treatment in the ordering, or it could be a chance finding among 6 tests.

### Pair neighborhoods (`--pair-neighborhoods`)

Within a window of 2 pairs, nearby pairs share a trigram 57% of the time. Complement pairs are a mean distance of 5.9 pair-positions apart (range 0-23).

### Constraint residuals (`--residuals`)

62 sequences satisfying Rules 1-4 were sampled from 1M trials. They differ substantially from King Wen: mean 2.0/32 pair positions match, 20.3/63 wave values match. The survivors have similar complement distances but very different local structure, confirming that Rules 1-4 constrain global properties but not local ordering.

## Differential analysis

The most powerful analysis (`--differential`) generates solutions satisfying C1, C2, C4 and C5 by default (C3 is applied only with `--differential-apply-c3`) **up to a node/time budget — never exhaustively** (`solve.py` aborts the backtrack and clears its `exhausted` flag on `max_nodes` or `time_limit`; the 2026-08-28 correction at §"C solver" applies here too), de-duplicates them by pair ordering, computes 26 features for each, and identifies features where King Wen is extremal (min or max) *within that budgeted slice*.

### Results

A 1-billion-node search (63 minutes) found 560,472 raw solutions, which de-duplicate to **13,296 unique pair orderings** (mean 42.2 orientation variants each). Current canonical enumerations at 10T node budget yield hundreds of millions: d3 partition 706M unique, d2 partition 286M unique — the true solution space under exhaustive enumeration is likely larger still.

**8 features where King Wen is extremal (rank 13,296/13,296).** However, **6 of the 8 are trivially forced by Rule 6 (C5, the difference distribution)**: entropy, mean boundary distance, boundary distance variance, mean within-pair distance, total path length — and **mean line autocorrelation** — are identical across ALL solutions; a seventh, max run length, was also identical across this slice but is **not** forced by C5. *(Corrected 2026-11-01: was "7 of the 8 are trivially forced", with max run length in the list. Max run length is the longest run of equal consecutive Hamming distances, an arrangement statistic that C5's histogram does not fix: King Wen with its pair slots 2 and 25 exchanged, the pair placed in slot 25 reversed, satisfies C1–C5 and has max run length 4 against King Wen's 3. Codex F12-023#1; [CORRECTIONS.md](CORRECTIONS.md) CX-36J-B.)* *(2026-09-25, V3A-135#4: the `--differential` printout itself now labels a feature whose minimum equals its maximum `constant` and never counts it as extremal, and `--rule7` no longer prints Rule 7b as an exact maximum; both still did until this date.)*

*Why mean line autocorrelation is a C5 identity (corrected — it was previously listed as a genuine extremal feature of King Wen).* Every bit-line of a full 64-hexagram ordering contains exactly 32 ones, so `mean_b = 1/2` and `var_b = 1/4` exactly, and the lag-1 autocorrelation the code computes reduces to `(63 − 2·t_l)/64`, where `t_l` is that line's count of adjacent changes. Summing over the 6 lines, `Σ t_l` is exactly the total Hamming path length, which C5's histogram `{1:2, 2:20, 3:13, 4:19, 6:9}` fixes at `1·2 + 2·20 + 3·13 + 4·19 + 6·9 = 211`. So **every** C5-satisfying ordering has mean line autocorrelation `(378 − 422)/384 = −44/384 = −0.1145833` — the doc's −0.115. King Wen's "maximum" here is a universal tie across the whole C5 family, not a property of King Wen, which is exactly what this section's own remark ("no individual line is extremal … visible only in the mean") predicts.

**The remaining extremal feature, and the C5 identity it was long paired with:**

1. **Complement distance: 12.125, low within the differential sample** — orderings satisfying Rules 1, 2, 5, 6 = C1+C2+C4+C5, with Rule 3 not applied. *(**Flagged 2026-08-01, lens sweep** — the differential analysis originally reported this as the 3.9th percentile. That figure is **withdrawn from citation**: it is not supported by the population it is labelled with, the ledger gives ≈12%, and it should not be cited. See the flag block in §Rule 3.)* King Wen keeps complements close *relative to that all-other-rules reference population*, and the effect is **≈12%: 12.1% by the ledger and 12.09% [12.03%, 12.16%] by direct estimate** (attested; see the flag block in §Rule 3) *(corrected 2026-10-02: this read "unresolved … unconfirmed by direct measurement")*. Among the Rule 7a subset (solutions with comp dist ≤ 12.125), King Wen is the maximum — but this is by definition of the filter (KW's own value defines the ceiling). **Within the full C1–C5 canonical (3.43B records at 100T d3), KW sits at the C3 CEILING, not the floor** — 340M orderings tie with KW at exactly 776; minimum is 424. See [SOLVE_SUMMARY.md §Rule 3](SOLVE_SUMMARY.md) for the C1–C5-scoped framing.

2. **Mean line autocorrelation: -0.115 — NOT a King Wen property.** Every one of the 13,296 orderings shares this value, because it is the algebraic identity `−44/384` forced by C5 (proof above). The "confirmed across all 13,296 orderings" observation is the tie, not an extremum.

No individual line autocorrelation is extremal — the `t_l` split across the 6 lines is free; only their sum is pinned.

### Interpretation

*(**Flagged 2026-08-01, lens sweep** — see the flag block in §Rule 3: the long-published 3.9th-percentile figure is not supported by the population it is labelled with, and it should not be cited.)* The honest statement of the complement distance finding at this scope is that King Wen's complement distance of 12.125 sits in a **low percentile, ≈12%,** of orderings satisfying the other rules (Rules 1, 2, 5, 6 — without C3 yet applied): **12.1% by the ledger and 12.09% [12.03%, 12.16%] by direct estimate** (attested) *(corrected 2026-10-02: this read "currently unresolved … unconfirmed by direct measurement")*. Most orderings in the differential sample have complement distances of 12-14.5. The "actively minimizes" framing — in the loose sense of sitting low in the distribution, not of attaining the minimum — is at most defensible against this reference population (Rules 1, 2, 5, 6 / **C1+C2+C4+C5** in the formal naming; the mapping is Rule 5↔C4, Rule 6↔C5 — an earlier version of this sentence mislabeled it "C1+C2+C5"). **It is not appropriate against the C1–C5 canonical**: once C3 ≤ 776 is applied (using KW's exact value as the ceiling), KW sits at the maximum allowed cd, not the minimum. ~10% of the 3.43B C1–C5 canonical orderings tie with KW at 776; the minimum is 424. The "low percentile" claim (≈12%) and the "ceiling cohort" claim are about different scopes — see [SOLVE_SUMMARY.md §Rule 3](SOLVE_SUMMARY.md). Either framing represents a research design choice on what reference population to compare against; the threshold value 12.125 itself is reverse-engineered from KW (no first-principles derivation).

The line autocorrelation "finding" says nothing about King Wen: the mean is pinned at −44/384 for every ordering satisfying C5, so every solution in the differential set has exactly the same "weakest tendency to alternate". Only the split of the 211 changes across the 6 individual lines varies, and no individual line is extremal.

Only the complement-distance feature is a candidate for a 7th rule that could further narrow the solution space toward King Wen; the autocorrelation feature is not a candidate at all, being a C5 identity. *(Qualified 2026-08-01: "uniquely" removed. No rule of this kind reaches uniqueness in the full space — the spec's own C6/C7 adjacency pins cut the C1–C5 space by ×2.55×10⁶ and still leave ≈5.21×10³¹ orderings, [TR-4](../reports/TR4_SIZE_OF_THE_SPACE.md) §4.)*

### Rule 7 test (`--rule7`)

Adding the two extremal features as strict constraints:
- **Rule 7a** (complement distance = 12.125 exactly): cuts solutions from ~1,938 to ~974 unique orderings
- **Rule 7b** (line autocorrelation mean = -0.115): adds nothing — every Rule 7a solution already satisfies 7b, and so does every C1–C5 ordering whatsoever. Mean line autocorrelation is an **algebraic consequence of C5**, as XOR is of C1 — not, as this line previously said, redundant *with complement distance*.

Among the ~974 Rule 7a survivors, King Wen has **no further extremal features**. Every scalar feature tested (total runs, trigram transitions, boundary alternations, smoothness, individual line autocorrelations) places King Wen in the middle of the distribution. Simple single-feature rules are exhausted.

The remaining ~974 solutions share 26-32 of 32 pair positions with King Wen — they are structurally very similar. What distinguishes King Wen from these near-identical orderings is likely:
- A multi-feature combination (no single feature, but a specific combination)
- A non-scalar property (e.g., specific pair adjacency relationships)
- A principle outside the mathematical features tested (cosmological, philosophical, or aesthetic)

### Fingerprint analysis (`--fingerprint`)

The fingerprint analysis reveals the precise structure of the remaining freedom:

**Note: the fingerprint analysis below was based on a partial sample of 438 solutions from a single branch of the search tree. Current canonical enumerations (d3 10T: 706M, d2 10T: 286M) fundamentally revise these findings — scopes and percentiles in this section are historical.** *(2026-09-25, V3A-135#1: `--fingerprint` now reports whether its Rule 7a search completed or hit its budget, and scopes its closing minimum-constraint line to the sample; until this date it printed the uniqueness framing CX-02 retracted after any search, complete or not.)*

**Only 1 of 32 pair positions is universally locked** (Position 1: pair 0, `63→0`). Measured at the d3 100T canonical (3,432,399,297 records; `runs/20260419_100T_d3_d128westus3/analyze_output.log.gz` §[2], distinct pairs per position): position 2 admits 28 pairs, positions 3 and 4 admit 31 each, positions 5–20 admit 4–6 each, position 21 admits 8, positions 22–31 admit 15 each and position 32 admits 7. King Wen's own pair is a minority at every one of positions 3–18 (§[21] of the same log: 2.90% and 4.32% of records at positions 3 and 4, 0.01–9.07% at positions 5–18, and never the most common pair there) and holds 6.99–28.14% of records at positions 19–32. These are shares of a budgeted slice, not of the valid space. ⚠ **[CORRECTED 2026-09-24 (Q-760) — this paragraph previously gave positions 3 through 18 a fixed allowance of exactly two pairs apiece, with King Wen's pair matching in nearly all of them (a band from the high eighties to the high nineties per cent), and positions 19–32 7–16 pairs apiece at 10–22%. No tracked analyzer log supports any of those figures. The fewest distinct pairs at any one position from 3 to 18 is 3 (d2 10T) or 4 (d3 10T and d3 100T), and positions 3 and 4 admit 31 at both d3 scales. King Wen's share at positions 3, 4 and 5 is 2.10%, 0.02% and 0.07% in the d2 10T log (§[21]); in none of the three tracked logs is King Wen's pair the most common one at any position from 3 to 18. Adjudicated by Fable (Codex V3A-053#3, sibling of V3A-057#3); re-derived from the three tracked analyzer logs. Registered as RP-9c219e44.]** The earlier claim of "23 locked" was an artifact of exploring only one branch.

**Edit distance distribution (revised).** The closest non-King-Wen solutions still differ by just 2 pair positions. *(An earlier version added "always in positions 26-32"; that is retracted — no canonical dataset supports it. Distance-2 twins at positions 2/3 and 24/25 occur in all four runs. The three d3 runs also have a twin at 4/5.)* The edit-distance histogram peaks at 30 differing pair positions in each of the four published analyzer logs. ⚠ *(reworded 2026-12-18, CX-37H-U: the last sentence gave a peak at 16 differences and a second one at 29. The histogram of each of the four analyzer logs has its mode at 30. The sentence before it gave distance-2 twins at positions 4/5 "at every canonical scale"; the d2 10T log has none there. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)*

**Adjacency constraints require re-verification.** The claim that 2 adjacency constraints (C6+C7) uniquely determine King Wen was based on 438 solutions. An earlier run reported that 0.0018% of six billion C3-valid records, including orientation variants, satisfied both C6 and C7. Its command and input are undocumented. ⚠ *(reworded 2026-12-18, CX-37H-U: this sentence gave the 0.0018% as measured among the solutions "in the full enumeration". No published run is attached to the figure. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)* Whether this narrows to exactly 1 unique ordering was **settled by TR-4 §4 on 2026-07-02: it does not.** An estimated ≈5.21×10³¹ orderings survive C1–C7 (Knuth random-probe **estimate**, 95% CI [5.13, 5.29]×10³¹, 0.78%; TR-4 §4 owns the measurement). The refutation does not depend on that estimate's precision — the entire interval sits ~31 orders of magnitude above 1 — and is a headline result of this project, not an outstanding item.

See `enumeration/solve_output.txt` and `enumeration/solve_results.json` for full results from the large-scale enumeration.

### Generative recipe (partial — uniqueness REFUTED by TR-4 §4)

1. Pair structure (reverse/inverse) — C1
2. No 5-line transitions — C2
3. Complement distance ≤ 12.125 (3.9th percentile at the C1+C2+C4+C5 scope, sampled — **flagged 2026-08-01, see §Rule 3**) — C3
4. ~~XOR products within 7 values~~ (redundant — Theorem 2)
5. Starts with ䷀ #1 / ䷁ #2 — C4
6. Exact difference wave distribution {1:2, 2:20, 3:13, 4:19, 6:9} — C5
7. ~~Mean line autocorrelation = -0.115~~ (not a constraint at all — an algebraic identity of C5; see §Differential analysis)

Rules C1-C5 narrow 10^89 possibilities to a dataset-dependent count under partial enumeration. Most of that funnel is elementary rather than surprising: roughly **44 of the ~51 orders of magnitude come from C1 alone** (the pair-structure skeleton, 64! → 32!·2³²), and only about 7 from the constrained measurement (C2–C5). Canonical reference counts established 2026-04-18:

- **d3 10T partition** (158,364 sub-branches × 63M-node budget each): **706,427,594** canonical pair orderings (current canonical `b85c8871…`; see [CANONICAL_HASHES.md](CANONICAL_HASHES.md)).
- **d2 10T partition** (3,030 sub-branches × 3.3B-node budget each): **286,357,503** canonical pair orderings.

The difference is a property of partition strategy, not constraints — d3's finer partitioning spreads coverage more broadly at the same total 10T budget. Under true exhaustive enumeration both partitions would converge. XOR regularity and line autocorrelation are redundant (implied by other rules).

**Resolved at 10T scales, REVISED at 100T (2026-04-20), corrected 2026-07-04:** Exhaustive testing of all 31 singles, 465 pairs, and 4,495 triples confirms no 3-or-fewer-boundary combination suffices at any tested scale — so the **boundary-minimum is ≥ 4 universally**. The number of 4-subsets that uniquely identify KW (`analyze` §[8]) collapses with scale: **4 at d2 10T, 8 at d3 10T, 0 at d3 100T, 0 at d3 560T** *(corrected 2026-11-01: was "4 at d2/d3 10T"; the d2 10T and d3 10T bullets below give 4 and 8 working 4-subsets. Codex F12-023#11; [CORRECTIONS.md](CORRECTIONS.md) CX-36J-B.)* — so the "exactly-4-subset uniquely identifies KW" framing is scale-bounded, and at canonical depth the minimum is **5**. The greedy minimum (`analyze` §[6]) trajectory is **monotone: 4 boundaries at 10T, 5 at 100T, 5 at 560T** — with the identical set `{4, 27, 25, 21, 1}` in the identical greedy order at both canonical scales (at 560T: boundary 4 alone eliminates 99.999% of non-KW records, then 27 → 481 survivors, 25 → 14, 21 → 1, and boundary 1 kills the last impostor, rec#330177707 at 560T — the same ordering is rec#104178045 at 100T, where the ladder runs 25,669 → 230 → 7 → 1 → 0; a `rec#` is a position in one dataset's sort order, see [BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md)). *(Correction 2026-07-04: the 2026-06-11 revision of this passage reported "4 again at 560T" — a survivor-counting error that stopped at 1 remaining non-KW survivor instead of 0; see [BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md).)* Boundaries 25 and 27 are in every greedy minimum at every scale tested.

- **d2 10T**: 4 working unordered 4-subsets, structure `{25, 27} ∪ one-of-{2, 3} ∪ one-of-{21, 22}`. Greedy-ordered minimum = 4.
- **d3 10T**: 8 working unordered 4-subsets with interchangeable boundaries in `{1..6}` plus mandatory `{25, 27}`. Greedy-ordered minimum = 4.
- **d3 100T**: 0 working unordered 4-subsets; exhaustive test confirms no quadruple uniquely identifies KW jointly. Greedy-ordered minimum = 5; greedy set **{1, 4, 21, 25, 27}**.
- **d3 560T**: 0 working unordered 4-subsets; exhaustive test confirms no quadruple uniquely identifies KW jointly. Greedy-ordered minimum = **5** (set **{4, 27, 25, 21, 1}** applied in order; cumulative non-KW survivor counts: 51,404 → 481 → 14 → 1 → 0) — identical to 100T. §[7] proves no 3-tuple works (best `{4, 25, 27}` leaves 15 survivors). *(Corrected 2026-07-04: previously listed as "4".)*

**⚠️ Key scope note (revised 2026-06-11; corrected 2026-07-04):** boundaries **{25, 27} remain mandatory across all four partitions (d2 10T, d3 10T, d3 100T, d3 560T)** in their respective greedy minimums — the partition-stability of {25, 27} is robust. What is NOT scale-stable: (a) the working 4-set count (8 → 0 from 11.2T → 560T — at canonical depth 4-boundary identification stops working entirely), and (b) the greedy minimum count (monotone non-decreasing: 4 → 5 → 5 across 10T → 100T → 560T; the earlier "non-monotone 4 → 5 → 4" reading was a survivor-counting error, see [BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md)). {25, 27} are present at every scale.

The d3 greedy-optimal set (from `analyze_d3.log` section [6]). *The record counts in this list were computed on the **deprecated** d3 10T canonical `f7b8c4fb…` (706,422,987 records; 706,422,986 non-KW) and have not been re-derived on the current `b85c8871…` (706,427,594); the greedy set and its ordering are unaffected:*

1. **Boundary 4** (positions 4-5) — eliminates 706,418,596 of 706,422,986 non-KW (99.999%)
2. **Boundary 27** (positions 27-28) — eliminates 4,352 of remaining 4,390
3. **Boundary 25** (positions 25-26) — eliminates 37 of remaining 38
4. **Boundary 1** (positions 1-2) — eliminates the final 1 ⚠ **[CORRECTED 2026-09-25 (Q-758, Codex V3A-053#5) — steps 1 and 4 were swapped: this list opened "**Boundary 1** (positions 1-2) — eliminates 706,418,596" and ended "**Boundary 4** (positions 4-5) — eliminates the final 1".** The tracked analyzer log `runs/20260418_10T_d3_fresh/analyze_output.log.gz` §[6] prints `Step 1: Boundary 4 eliminates 706418596, 4390 remain` … `Step 4: Boundary 1 eliminates 1, 0 remain`, and §[15]'s orient-collapsed rerun prints the same order. The set {1, 4, 25, 27} and the counts are unchanged.]**

For comparison, the d2 greedy-optimal set is {2, 21, 25, 27}. The four boundaries differ — same total (4), same mandatory pair {25, 27}, different interchangeable slots.

### Search-order provenance (why the result isn't greedy-biased)

The minimum-boundary structure was discovered and verified in a specific pipeline, in this order, within the [`--analyze`](SOLVE_C_CLI.md#--analyze) code path:

1. **Greedy minimum-boundary search** (`analyze.log` section [6]): picks one boundary at a time, each choice maximizing elimination of non-KW survivors. Terminates when only KW remains or after eight boundaries, whichever comes first *(corrected 2026-11-06: this read "Terminates when only KW remains"; the loop in `solve.c` §[6] is capped at eight picks — see [PARTITION_STABILITY_BOUNDARIES.md](PARTITION_STABILITY_BOUNDARIES.md) §Method and [CORRECTIONS.md](CORRECTIONS.md) CX-36V-D)*. Produces ONE working 4-subset as a fast heuristic.
2. **Exhaustive 3-subset disproof** (`analyze.log` section [7]): tests all C(31,3) = 4,495 triples of boundaries. Confirms no triple suffices (best triple leaves ≥2 survivors at d3, ≥7 at d2). Proves the 4-minimum is tight.
3. **Exhaustive 4-subset enumeration** (`analyze.log` section [8]): tests all C(31,4) = 31,465 quadruples. Lists every working 4-subset that uniquely identifies KW. Produces the complete family (4 sets at d2, 8 at d3).

Step 3 is the critical one: every 4-subset is scored on **equal footing** against the full canonical dataset. The structural claims about `{25, 27}` mandatory status and the partition-dependent interchangeable slots come from step 3, not step 1. **Even if the greedy search had picked a different starting 4-subset, the exhaustive pass would produce the same full family** — the result is not sensitive to greedy bias. Step 1 serves as a quick sanity check and provides a human-readable "chosen representative" 4-subset; step 3 is the rigorous characterization.

### Why 4 boundaries — not fewer?

Exhaustive testing confirms that no combination of 3 or fewer uniquely determines King Wen in either dataset. Four is the empirical minimum **at the 10T budget** — at d2 10T and at d3 10T (8 working unordered 4-subsets). ⚠ **[SCOPE CORRECTED 2026-08-28 — this read "the empirical minimum at d2 and d3", which scopes to a dataset FAMILY when the result is budget-dependent *within* d3: at d3 100T no 4-subset suffices, and at d3 560T the working-4-subset count is 0 with a greedy minimum of five, `{4, 27, 25, 21, 1}`. Unscoped, this section's heading question "Why 4 boundaries" is answered only for the shallowest budget published. See [BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md) and [CRITIQUE.md](CRITIQUE.md) §"Boundary constraint claims must be scoped".]** **At the deeper published budgets the minimum is five, not four.**

Several simpler alternatives were tested and ruled out. *(Scope caveat added 2026-08-30: the raw counts in the bullets below are legacy figures from an unlabelled early dataset — no sha, run directory, or command is attached to them and none could be recovered. Treat them as order-of-magnitude illustrations of "no scalar property suffices", not as figures citable at any canonical scale; the qualitative conclusions are corroborated by the exhaustive boundary analysis above.)*

- **No single position-pair constraint is unique to KW.** Every pair that KW places at a given position is also placed there by other valid orderings.
- **No pair of position constraints is unique.** The most selective pair (positions 2 and 26) still allows 25,857 solutions.
- **KW's complement distance (776) is not unique — it is the C3 ceiling, and a large cohort ties with KW there.** The scoped, artifact-backed statement is [SPECIFICATION.md](SPECIFICATION.md) §C3: about **1 in 10** canonical orderings tie at cd = 776 — ~9.91% over the 3.43B-ordering 100T canonical, ~10.11% over the 10.5B-ordering 560T canonical. *(Corrected 2026-08-30: this bullet asserted a specific tie-count in the hundreds of thousands — an unscoped legacy figure with no dataset label, sha, or command anywhere in either repo, and 2-3 orders of magnitude below the ~10% cohort share at every current scale. Its earlier 2026-08-01 notation correction — from **388** to **776**, the all-64-hexagram `Σ` convention used everywhere else here and in [METHODS.md](../reports/METHODS.md) §C3 — stands and is unaffected.)*
- **No valid ordering differs from KW by exactly 1 position.** The nearest neighbors are all at edit distance 2 — there is a "gap" around King Wen in solution space.
- **The maximum boundaries matched by any non-KW solution is 28 out of 31.** Close, but not enough for uniqueness.

King Wen's uniqueness is irreducibly combinatorial: **within this section's 10T dataset** it requires specifying 4 specific adjacency relationships. No scalar property or simpler structural criterion suffices. *(Scope added 2026-08-01: 4 is the 10T figure. At canonical depth the greedy-ordered minimum is **5** — set {4, 27, 25, 21, 1}, identical in membership and order at both 100T and 560T — see the corrected status below and [BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md). And note this is uniqueness **within an enumerated budgeted slice**, not in the full C1–C5 space, where ≈5.21×10³¹ orderings satisfy even C1–C7.)*

Exhaustive testing of all 31,465 boundary quadruples produces **dataset-dependent working 4-sets**. The count and composition differ between d2 and d3:

**d2 10T dataset** — 4 working 4-sets (`analyze_d2.log` section [8]):

- {2, 21, 25, 27}, {2, 22, 25, 27}, {3, 21, 25, 27}, {3, 22, 25, 27}

Structure: `{25, 27} ∪ one-of-{2, 3} ∪ one-of-{21, 22}` → 2 × 2 = 4 combos.

**d3 10T dataset** — 8 working 4-sets (`analyze_d3.log` section [8]):

- {1, 3, 25, 27}, {1, 4, 25, 27}, {2, 3, 25, 27}, {2, 4, 25, 27}, {2, 5, 25, 27}, {3, 4, 25, 27}, {3, 5, 25, 27}, {3, 6, 25, 27}

Structure: `{25, 27}` plus two-of-`{1..6}` chosen in varied combinations. Boundary frequency: `25`=100%, `27`=100%, `3`=62.5%, `2`=37.5%, `4`=37.5%, others 12.5%-25%.

**What is partition-stable:** boundaries **{25, 27}** appear in every working 4-set at BOTH scales. Their mandatory status is robust across partition depth.

**What is NOT partition-stable:** the remaining 2 boundaries in the 4-set. At d2 they're `{2,3} × {21,22}`; at d3 they're combinations in `{1..6}`. The deeper d3 enumeration exposes more "near-miss" solutions in the early zone (positions 1-6) that require early-boundary distinctions, while d2's coarser partition samples fewer of those.

**Scientific interpretation:** in both 10T analyses, every working four-set includes boundaries 25 and 27. The broader phrasing "{25,27} ∪ one-of-{2,3} ∪ one-of-{21,22}" is a d2-specific statement, not a general property of C1-C5 orderings. See CRITIQUE.md for the scope-aware framing and the null-model caveat.

Per-boundary conditional entropy at d3 (`analyze_d3.log` section [18], baseline 73.17 bits): boundary 4 contributes 46.8 bits, boundary 5 contributes 42.7 bits — highest info gain. Boundaries 25 and 27 reduce the sum of marginal entropies by 9.96 and 10.64 bits respectively. The exhaustive four-set searches show that both are in every working four-set at 10T. The entropy measurements do not explain that. ⚠ **[SCOPE CORRECTED 2026-09-02 (prose lane, `RP-9d2dfa92`; sibling of `RP-212288d7`) — the parenthetical here stated, as a universal over all boundary combinations, that nothing else eliminates what 25 and 27 eliminate. As a universal that is false by the definition at the top of this section: boundary N pins pairs N and N+1, so {24, 26} entails 25 and {26, 28} entails 27, and {1, 4, 21, 24, 26, 28} isolates King Wen at 560T with neither keystone present. What the measurement supports is the 4-boundary statement of the mandatory-{25,27} finding below and the exact single-boundary fact that only 25 pins {25, 26} and only 27 pins {27, 28}; the cardinality-5 case is open.]** ⚠ *(reworded 2026-12-18, CX-37H-U: the paragraph above called the result for the two boundaries a stable finding without naming the two 10T analyses, and this one gave 10.63 bits for boundary 27, where the log has 10.6354, and gave structural independence as the cause. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)*

### What "boundary 25" and "boundary 27" concretely specify

A boundary constraint is a **pair-adjacency constraint**: boundary $N$ specifies that the pair at position $N$ matches KW's pair at position $N$ AND the pair at position $N+1$ matches KW's pair at position $N+1$. It locks a 4-hexagram window (two consecutive pairs).

Concretely, KW's pair content at boundaries 25 and 27, which are in every working 4-set in both 10T analyses (d2 `a09280fb…` and d3 `f7b8c4fb…`) (1-indexed positions; hexagrams given by number, pinyin and Chinese):

**Boundary 25 (between pair 25 and pair 26):**
- Pair 25 = ䷰ Ge (hexagram 49, 革) / ䷱ Ding (hexagram 50, 鼎) — a reverse pair
- Pair 26 = ䷲ Zhen (hexagram 51, Thunder, 震) / ䷳ Gen (hexagram 52, Mountain, 艮) — a reverse pair

Enforcing boundary 25 means: any candidate ordering must place King Wen's pair {49, 50} in positions 49-50 AND the pair {51, 52} in positions 51-52 — as King Wen does. A boundary fixes which pair sits in a slot, not its orientation ⚠ *(corrected 2026-09-25: this read "hexagram 49→50"; reversing pairs 7 and 25 of King Wen keeps C1–C5 at C3 = 776 and every pair-position boundary while putting 50 before 49 — `sat.verify_seq` returns `(True, 776, (2, 2, 2))`. Codex v3 review, V3A-053#4)*. This locks a 4-hexagram window in the sequence's second half.

**Boundary 27 (between pair 27 and pair 28):**
- Pair 27 = ䷴ Jian (hexagram 53, 漸) / ䷵ Gui Mei (hexagram 54, 歸妹) — a reverse pair
- Pair 28 = ䷶ Feng (hexagram 55, 豐) / ䷷ Lu (hexagram 56, 旅) — a reverse pair

Enforcing boundary 27 means: the pair {Jian, Gui Mei} (hexagrams 53-54, 漸/歸妹) in positions 53-54 AND the pair {Feng, Lu} (hexagrams 55-56, 豐/旅) in positions 55-56 — the pairs King Wen places there; the masks pin the pair, not its orientation. Locks a second 4-hexagram window two positions later.

**Together**, enforcing boundaries {25, 27} locks positions 25, 26, 27, 28 (= pairs 25-28 = the 8-hexagram sub-sequence hexagrams 49-56

The mandatory-{25,27} finding says: **no matter how cleverly you choose the other 2 of your 4 boundary constraints, you cannot uniquely identify King Wen without locking the Ge/Ding–Zhen/Gen window (hexagrams 49-52, 革/鼎–震/艮; boundary 25) and the Jian/Gui Mei–Feng/Lu window (hexagrams 53-56, 漸/歸妹–豐/旅; boundary 27)** (pairs pinned, orientation free) — in both 10T analyses (d2 `a09280fb…` and d3 `f7b8c4fb…`). At 100T and 560T no set of four boundaries identifies King Wen, and {25, 27} are shown there only to be in the one greedy minimum found ([PARTITION_STABILITY_BOUNDARIES.md](PARTITION_STABILITY_BOUNDARIES.md)). ⚠ *(reworded 2026-12-18, CX-37H-U: this sentence gave its scope as both partition depths, and its closing question called the two adjacencies irreplaceable. The line that introduces the two boundaries, above, called them "the mandatory boundaries" with no scope. That the two are in every working 4-set is shown in the two 10T analyses. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)* Why those two windows specifically? Currently unknown. Open Question: why do all the working four-boundary sets in the two 10T analyses include those windows?

### What the survivors after the mandatory {25, 27} boundaries look like

Applying only the mandatory boundaries {25, 27} to the 10T datasets. *The d3 row below is computed on the **deprecated** d3 10T canonical `f7b8c4fb…`, not the current `b85c8871…`:*

- **d3 10T**: 43,236 total survivors (43,235 non-KW). Positions 1, 25, 26, 27, 28 are locked (5 of 32 positions forced by C4 + {25, 27}). Positions 5-22 show a strong "shift cascade" local structure (pos p is almost always pair p−1, p−2, p−3, or p−4). See `runs/20260418_10T_d3_fresh/analyze_output.log.gz` section [23] (deprecated canonical `f7b8c4fb…`).
- **d2 10T**: 13,595 total survivors (13,594 non-KW). Same 5 positions locked. See `runs/20260418_10T_d2_fresh/analyze_output.log.gz` section [23].

The ~3.2× ratio between d3 and d2 survivors reflects the dataset size ratio (706M/286M ≈ 2.47×) plus some additional near-miss solutions that d3's deeper partitioning exposes.

### The shift pattern — scope-sensitive

The "shift pattern" (positions 3-19 must be pair p−1 or p−2) was originally stated as universal. It is not. Corrected scope at each scale:

- **d2 10T**: 2.69% of solutions fully shift-conforming (97.31% violate at ≥1 position)
- **d3 10T**: **0.062%** of solutions fully shift-conforming (99.94% violate)
- **d3 100T**: **0.077%** (2,635,756 of 3.43B) — slightly higher than 10T, suggesting some rare shift-conforming orderings only surface at deeper budget. Absolute count went up ~6× vs 10T but remains a tiny fraction overall.

The dramatic reduction from d2 to d3 (~43× rarer) indicates the pattern becomes even more restrictive as the partitioning spreads to more of the solution space. Under exhaustive enumeration it would likely be rarer still. The pattern is a local property satisfied by a small, shrinking fraction of the broader space.

The `--prove-cascade` formal proof remains correct but is scoped to the shift-pattern subspace only — it proves that within solutions obeying the binary shift constraint, position 2 determines positions 3-19. It does not constrain the 97% of solutions that violate the shift pattern.

Per-first-level-branch direct count on the current canonical d2 dataset (`analyze_d2.log` section [11]) shows every branch admits 2-29 distinct configurations at positions 3-19, with no branch having exactly 1. The "position 2 fully determines positions 3-19" claim was an artifact of an earlier bug and does not hold.

### Structure of the best-triple survivors (dataset-scoped)

The best 3-subset minimum survivor count differs between datasets:

- **d3 10T** (`analyze_d3.log` section [7]): best triple `{4, 25, 27}` leaves **2 survivors** (1 KW + 1 non-KW). Adding boundary 1, 2 or 3 completes uniqueness. ⚠ **[CORRECTED 2026-09-25 (Q-758, Codex V3A-053#6) — this read "Adding any 4th boundary completes uniqueness."** §[8] of the same log lists all eight 4-sets that reach ≤ 1 survivor, and exactly three of them contain {4, 25, 27}: {1, 4, 25, 27}, {2, 4, 25, 27} and {3, 4, 25, 27}. The other 25 candidate fourth boundaries leave the non-KW survivor in place.]**
- **d2 10T** (`analyze_d2.log` section [7]): best triple `{3, 25, 27}` leaves **7 survivors** (1 KW + 6 non-KW). *(Note 2026-09-26: the binary that wrote this log named, among triples tied at the minimum, whichever its threads reached first, so another tied triple may print on a rerun; the count does not change. Two archived 742M logs show it: one 742,043,303-record file printed `{2, 25, 27}` in `enumeration/analyze_c_742M.txt` and `{3, 25, 27}` in `enumeration/analyze_sec25fix_742M.txt`, both at 24. A current binary prints the lexicographically smallest tied triple.)* The 6 non-KW records at d2 are permutations of {20, 21, 22, 23} at positions 21-24:

| Permutation at pos 21-24 | Type |
|:---:|:---|
| `20 22 21 23` (KW: `20 21 22 23`) | swap 21<->22 at pos 22, 23 |
| `20 22 23 21` | 3-cycle of pairs 21, 22, 23 |
| `20 23 22 21` | reverse of pairs 21, 22, 23 |
| `21 20 22 23` | swap 20<->21 at pos 21, 22 |
| `21 22 20 23` | displace pair 20 to pos 23 |
| `21 22 23 20` | displace pair 20 to pos 24 |

The 4! = 24 permutations of {20, 21, 22, 23} at positions 21-24 include KW itself. Of the 23 non-identity permutations, 6 occur as records in the d2 10T slice. That is a property of the budgeted slice, not of C1–C5: at least three permutations that are absent from it are C1–C5-valid. ⚠ **[CORRECTED 2026-09-25 (Q-758, Codex V3A-053#7) — this read "only 6 survive the C1-C5 constraints imposed by the surrounding sequence at d2 scale — the other 17 are eliminated elsewhere in the ordering".** Measured 2026-09-25: hold every other pair of King Wen at its own slot and orientation, place pairs 20–23 at slots 20–23 in each of the 23 non-identity orders, and try all 16 orientations of those four. Seven orders then give a sequence satisfying C1, C2, C4, C5 and C3 ≤ 776. Four of them are in the table above (`20 23 22 21`, `21 20 22 23`, `21 22 20 23`, `21 22 23 20`). Three are not: `23 20 22 21`, `23 22 20 21` and `23 22 21 20`. For example, `23 20 22 21` with pair 23 reversed has C3 = 776. The other two table rows (`20 22 21 23`, `20 22 23 21`) need orientation changes outside slots 20–23, which this check holds fixed. So the 17 absent orders were not shown to be eliminated by C1–C5. They are absent from a node-budgeted slice, and an absence inside a slice is not an absence in C1–C5.]** Adding the 4th boundary (position 21 or 22) fixes the KW adjacency at that position and kills all 6 survivors.

**At d3 scale** the survivor structure is different: the best-triple `{4, 25, 27}` leaves only 1 non-KW survivor (a permutation with swapped early positions). The shift from "6 survivors clustered around positions 21-24" (d2) to "1 survivor elsewhere" (d3) reflects the partition-dependence of the 4-boundary structure — d3's finer partitioning captures different near-miss solutions.

### Self-complementary branches are always live (constructive proof)

A pair is self-complementary when its two hexagrams are bitwise complements (XOR = 111111). Of the 8 self-complementary pairs, 7 can appear at position 2 (pair 0 is already at position 1). All 7 produce valid orderings — verified by extracting concrete solutions from the enumeration data and checking all 5 constraints.

The budget analysis explains why: self-complementary pairs consume from the distance-6 budget (9 slots), which is the least constrained. After position 1 uses one slot, 8 remain for the 7 other self-complementary pairs — always satisfiable. Non-self-complementary pairs consume from the tighter distance-2 or distance-4 budgets, where some combinations leave the downstream budget infeasible.

However, the budget alone does not explain dead branches: all 56 branches pass the within-pair budget feasibility check. Dead branches are killed by the complement distance constraint (C3), not by budget exhaustion. The exact mechanism — how certain position-2 choices propagate complement distances through the sequence to make C3 impossible — remains unproven and is an open theoretical question.

### Dead branch characterization

⚠ **[CORRECTED 2026-09-25 (Q-758, Codex V3A-053#2) — this subsection and the paragraph above it describe "dead branches" that the tracked 10T canonicals do not have.** The next sentence read "Of 56 branches, 24 (12 pairs × 2 orientations) produced zero valid orderings in the 10T-node enumeration". The d2 10T analyzer log (`runs/20260418_10T_d2_fresh/analyze_output.log.gz` §[26]) prints `Live first-level branches: 56 of 64 possible (p1, o1) combos`, and all 56 rows of its per-(p1, o1) table have a non-zero count (28 pairs × 2 orientations; smallest 956, at pair 29 orientation 1). The d3 10T log prints the same 56 of 64. The 8 of 64 that are absent are the start pair's own two combinations and the three pairs pruned at depth 1 (LARGE_SCALE_CAMPAIGNS.md §7), not 24 branches that the walk failed to populate. The 24-branch figure, its XOR breakdown and the "killed by C3" mechanism above belong to an earlier, shorter enumeration whose log is not tracked, so they cannot be re-derived from the tree. Read them as history, not as a property of any published canonical.]** Of 56 branches, 24 (12 pairs × 2 orientations) produced zero valid orderings in the 10T-node enumeration. Key observations:

- **XOR = 111111 (self-complementary): 0 dead, 7 live.** Guaranteed live.
- **XOR = 100001: 3 dead, 0 live.** Always dead in the enumeration.
- **Other XOR values: mixed.** The dead/live split varies.
- **4 pairs (13, 16, 21, 26) were classified as dead in the 1-hour run but live in the 10T run.** They have deep, hard-to-find solutions. "Estimated dead" is the correct label — longer runs can revive branches.

These are empirical observations from a partial enumeration, not proven results.

### Are there deeper rules behind the 2 adjacencies?

Analysis of the two critical boundaries reveals no underlying pattern:

- **Boundary 25** (䷰ #49 / ䷱ #50 → ䷲ #51 / ䷳ #52): Hamming distance 4, no shared trigrams. ☲Li/☴Xun → ☳Zhen/☳Zhen.
- **Boundary 27** (䷴ #53 / ䷵ #54 → ䷶ #55 / ䷷ #56): Hamming distance 2, shared upper trigram (☳Zhen). ☳Zhen/☱Dui → ☳Zhen/☲Li.

The two boundaries don't share a common trigram property. No sorting principle (by XOR, sum, within-pair distance, or trigram type) governs the free region (positions 24-32). The free pairs are not arranged by any measured scalar property.

The 2 adjacency constraints appear to be **irreducible** — features of the arrangement not explained by any deeper mathematical principle tested here, whether they were deliberate decisions or accidents of history.

### Pair swap analysis

Five pair orders in the 438-solution sample differ from King Wen by a single transposition. This comparison ignores orientations within pairs. Analyzing what swaps:

| Positions | Same distance? | Same XOR? | Pattern |
|-----------|---------------|-----------|---------|
| 28 ↔ 30 | Yes (2) | Yes (100001) | Structural equivalents |
| 27 ↔ 32 | Yes (6) | Yes (111111) | Structural equivalents |
| 26 ↔ 29 | Yes (4) | Yes (101101) | Structural equivalents |
| 26 ↔ 28 | No (4 vs 2) | No | Cross-type swap |
| 24 ↔ 25 | No (2 vs 4) | No | Cross-type swap |

Three of the five swaps preserve the within-pair distance and XOR product. The boundary distances can change, and valid orientations must still be found: with every pair kept in its King Wen orientation, each of the five swaps breaks C5. The other two swaps exchange pairs with different within-pair distances.

In the sample, position 31 (䷼ #61 / ䷽ #62) takes part in none of these five swaps. C1–C5 do not force that: King Wen with the pairs at positions 6 and 31 exchanged satisfies C1–C5. ⚠ *(reworded 2026-12-18, CX-37H-U: this paragraph said that position 31 never takes part in a swap and called it the most constrained position of the free region. The first line of this subsection gave the five swaps without naming the 438-solution sample, and the paragraph above called three of the swaps exchanges of interchangeable parts. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)*

### Locked vs free region comparison

In the 438-solution sample, the locked region (pairs 1-23) and free region (pairs 24-32) have different structural characters. Every ordering of the sample has King Wen's pairs at positions 1-23, and therefore the same nine pairs at positions 24-32; that is why the rows marked 100% hold throughout the sample. C1–C5 do not force them (see below the table):

| Property | Locked (1-23) | Free (24-32) | Same in every ordering of the sample? |
|----------|--------------|--------------|---------|
| Within-pair distance distribution | 9/9/5 (dist 2/4/6) | 3/3/3 (perfectly uniform) | Yes (100%) |
| Mean boundary distance | 3.09 | 2.50 (smoother) | No (86% ≤ KW) |
| Trigram links at boundaries | 41% | 38% | Similar |
| Unique trigrams used | 8/8 | 6/8 | Yes (100%) |
| Missing trigrams | None | ☰ Qian, ☷ Kun | Yes (100%) |

In King Wen, and so in every ordering of the sample, the free region excludes the two pure trigrams (all-yang ☰ Qian/Heaven, all-yin ☷ Kun/Earth) entirely: every hexagram containing a pure Heaven or Earth trigram sits in the locked region, and the free region deals exclusively with "mixed" trigrams. C1–C5 do not force this. King Wen with the pairs at positions 12 and 27 exchanged satisfies C1–C5 and has hexagrams 23 and 24, each containing ☷ Kun, at position 27.

The 3/3/3 within-pair distance distribution follows from the nine pairs occupying the free region. The global difference distribution constraint (Rule 6) does not force it: in the exchanged ordering above, positions 24-32 have 4/3/2.

**Conclusion:** The locked and free regions are not governed by different rules. The shared pair sets explain the three rows marked 100%. Boundary distances and trigram links also depend on pair order and orientation. ⚠ *(reworded 2026-12-18, CX-37H-U: the sentence above the table said that most of the differences are forced by the rules, the last column of the table was headed "Forced?", and the two paragraphs under the table called the absence of the pure trigrams and the 3/3/3 distribution forced, the first of them in every valid ordering. Both hold in the sample because of the pairs that its orderings share, and the exchange of positions 12 and 27 shows that C1–C5 do not force them. This conclusion gave the remaining hexagrams as the cause of every difference in the table. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)*

### Super-pair structure

Complementation maps King Wen pairs to King Wen pairs (reverse and complement commute), creating 20 "super-pairs" — pairs of pairs linked by complementation. C3 bounds the total complement distance. Wider separation of one complement couple can be offset by closer placement of others.

The 9 free-region pairs contain:
- **5 complete super-pairs** (both members in the free region, including 3 self-complementary)
- **2 "anchored" pairs** whose complement partners are locked in the first 23 positions

In King Wen the two anchored pairs occupy positions 24 and 25. Among the nine free positions, positions 24 and 25 have the two highest King Wen match rates in the sample (74% and 43%, respectively). Their complement partners occupy positions 11 and 2 respectively. The shared prefix and C3 restrict how far the anchored pairs can move. The analysis did not establish why the match rates differ.

**Self-complementary pairs:** 8 of the 32 pairs are self-complementary — their complement is their own partner (4 inverse pairs + 4 reverse pairs where complement equals reverse). Five are in the locked region, three in the free region (pairs 27, 31, 32). Self-complementary pairs have complement distance 1 wherever they are placed, because the two hexagrams are each other's complement and C1 keeps them adjacent. Such a pair therefore adds the same amount to C3 at every position, and one of the sample's five swaps (27 ↔ 32) exchanges two of them. In the sample, Pair 31 takes part in none of the five swaps; C1–C5 do not force that (§Pair swap analysis above).

**Adjacency constraints and split super-pairs:** One of the 2 adjacency constraints (C7, boundary 25) directly constrains a split super-pair member (Pair 25, anchored to locked Pair 2). With King Wen's first 23 pairs fixed, C3 and C7 together require pair 24 to occupy position 24. The connection between split super-pairs and adjacency constraints is suggestive but not a clean 1:1 correspondence — C6 (boundary 27) constrains Pair 27, which is a self-complementary pair, not a split super-pair member. ⚠ *(reworded 2026-12-18, CX-37H-U: this subsection called the complement distance constraint a rule that the two members of each super-pair be near each other, gave the match rates and the locked complement partners without naming the sample and its explanation of them as a fact, called the self-complementary pairs more rigid than any other pair of the free region and gave that as the reason why Pair 31 takes part in no swap, and said here that C7 constrains Pair 24 through the budget. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)*

### Optimization framing

Testing 17 objective functions over the free region, 3 are extremal for King Wen (maximum among the 438 solutions of the sample): boundary distance variance, free-region complement mean distance, and max boundary distance. Combined, they narrow 438 solutions to 146. Better than single features but still not unique.

The best greedy reconstruction heuristic (`max_boundary_variance`) reproduces 5 of 9 free-region pairs correctly. None of the heuristics tested in that analysis reproduced King Wen's exact pair order. ⚠ *(reworded 2026-12-18, CX-37H-U: the maximum was said to be among all solutions; it is among the 438 solutions of the sample. The last sentence spoke of every single heuristic. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)*

### Boundary distance bigrams

King Wen lacks three boundary-distance bigrams that occur elsewhere in the sample: 1→1, 1→4 and 2→1. King Wen never follows a distance-1 boundary with another 1 or a 4, and never follows a distance-2 with a 1. Adding these as constraints narrows 438 → 171 solutions.

7 additional bigrams occur in none of the 438 solutions of the sample: all transitions involving distance 6 except 6→3 and 2→6. Of those seven absences, only the absence of 6→6 follows from the rules: C1 fixes eight pairs whose two hexagrams differ in all six lines and C5 fixes nine 6-line transitions in all, so exactly one of the 31 boundaries between pairs has distance 6 (machine-checked for every ordering that satisfies C1 and C5: `boundary_budget_general` in `lean/TrigramTheorems.lean`). The other six (1→6, 3→6, 4→6, 6→1, 6→2, 6→4) each occur in an ordering that satisfies C1–C5. King Wen with only the pair at position 18 reversed, every pair at its King Wen position, has 4→6. ⚠ *(reworded 2026-12-18, CX-37H-U: this sentence said that the seven bigrams are forbidden in all solutions and forced by the rules; six of the seven occur in orderings that satisfy C1–C5. The paragraph above called its three bigrams forbidden only in King Wen. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)*

### Graph centrality

Treating each pair order of the sample as a node in a graph (connected at edit distance ≤ 2), King Wen is tied for 28th of 438 by mean pair-position edit distance. A pair order with the smallest mean differs from King Wen at three positions.

Counting tied modes as matches, King Wen's pair is among the most frequent at five of the nine free positions. No sampled order matches all nine modes.

The original analysis reported the 55th percentile for betweenness centrality (how many shortest paths pass through a node). Its shortest-path counting convention was not recorded.

Edit distance distribution from King Wen, counted in differing pair positions: most solutions of the sample differ at 5-7 pair positions, with a bell-shaped distribution peaking at 6. The closest alternatives differ at two pair positions — a single transposition each (5 solutions); the farthest differ at 9 (20 solutions). ⚠ *(reworded 2026-12-18, CX-37H-U: the four paragraphs of this subsection now name the sample. The first spoke of each valid ordering, of the center of the solution space and of the top 6%, without the tie. The second also said that the most common pairs of the nine positions do not form a valid ordering together, which is not shown and is taken out. The third called King Wen central in terms of closeness. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)*

### Nuclear hexagrams and complement ordering

Nuclear hexagram sharing at boundaries is unremarkable (88th percentile, 1/31 boundaries). Complement pair relative ordering (lighter-first vs heavier-first) shows no consistent pattern (38% vs 31%, 80th percentile). The two percentiles are those the original analysis reported; their population and ranking convention were not recorded. These measurements did not reveal a consistent ordering rule. ⚠ *(reworded 2026-12-18, CX-37H-U: the last sentence said that neither measurement reveals a hidden rule, and the two percentiles stood without a statement that their population is not recorded. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)*

### Multi-feature combination search

No single feature or combination of features uniquely identifies King Wen among the ~974 Rule 7a survivors in the enumerated slice. Tested: 26 features individually, 153 pairwise combinations (top/bottom 10% corners), and 10 triple combinations (top/bottom 20% corners). The best triple narrows to 33 solutions — far from unique. The 2 adjacency constraints encode information that none of the aggregate properties tested here replicates (scoped 2026-10-17, CX-35T-L, to the 26 features and their combinations tested; [SPECIFICATION.md](SPECIFICATION.md) retracts the unrestricted reading).

### Additional findings

- **Ending pair is a choice.** Four different pairs end orderings in the 438-solution sample. King Wen's ending pair (䷾ #63 / ䷿ #64) is the most frequent there (35%). ⚠ *(reworded 2026-12-18, CX-37H-U: this said that four different pairs can end the sequence validly and gave the 35% as a share of solutions. Both figures are those of the 438-solution sample. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)* The starting orientation (䷀ #1 before ䷁ #2) is part of C4's **definition** — enforced by the enumerator, this project's own convention rather than a classical inheritance, and NOT forced by the other constraints (see §Theorem 6 — RETRACTED below). ⚠ **[CORRECTED 2026-09-01 — this line previously offered the *Xugua* as attesting the orientation as well. It does not: its opening sequences *the pair* before the myriad things, and 天地 is a compound, not an ordering of Heaven over Earth. C4's *pair choice* is the classically attested part; the within-pair order is ours by definition. Narrowed in [METHODS.md](../reports/METHODS.md) §"Constraint set" on 2026-08-30; see §"What C4's orientation actually rests on" below.]**
- **Within-pair orientation has no rule.** Which hexagram comes first within each pair follows no consistent pattern — not yang count, not binary value, not trigram weight. *(An earlier version called it "a free choice at each pair"; that gloss is retracted.)* TR-1 §7 measured the freedom and found it **coupled, not independent**: ≈20.7 bits, not 31, with only 9 of the 31 pairs flippable individually.
- **Complement proximity detail.** 9 of 32 complement pairs sit directly adjacent in the sequence (distance 1). The farthest apart are ䷂ #3 and ䷱ #50 (distance 47). The average is 12.1, vs ~21.7 for random orderings.

### The millions of roads not taken

The hundreds of millions of alternative orderings satisfying C1–C5 (d3 canonical: 706M, d2 canonical: 286M) share strong structural similarities with King Wen, especially in the early positions. Position 1 is identical in all. The closest alternatives differ by only 2 pair positions.

- **Position 1 is fixed by C4's definition.** The hexagram 1 / hexagram 2 pair always comes first (a definitional constraint, classically attested; the within-pair orientation is likewise definitional — see §Theorem 6 — RETRACTED).
- **Positions 5–20 are tightly constrained; positions 3–4 and 22–31 are not.** At the d3 100T canonical (§[2] of its analyzer log) positions 3 and 4 admit 31 pairs each, positions 5–20 admit 4–6, position 21 admits 8, positions 22–31 admit 15 and position 32 admits 7. King Wen's own pair is a minority throughout the constrained run: §[21] gives it 0.01–9.07% of records at positions 5–18, and it is never the most common pair at any position from 3 to 18. So commentary on hexagrams 9–40 (positions 5–20) is describing a choice from a narrow menu, and King Wen's choice is a rare one within the enumerated slice — a budgeted slice, whose record shares reflect where the search spent its budget, not a measure over the valid space. ⚠ **[CORRECTED 2026-09-24 (Q-760) — these two bullets previously called positions 3–18 highly constrained, with at least 2 pairs each and King Wen's pair dominant (a match rate in the high eighties to high nineties per cent), and positions 19–32 progressively free with at least 7–16 pairs each. The tracked d2 10T analyzer log (§[21]) gives King Wen's pair 2.10%, 0.02% and 0.07% of records at positions 3, 4 and 5; positions 3–4 admit 31 pairs at both d3 scales, and positions 19–20 admit 4. Adjudicated by Fable (Codex V3A-053#3); re-derived from the three tracked analyzer logs.]**
- **Positions 21–32 are where the enumerated slice is freest** — 8 pairs at position 21, 15 at each of 22–31 and 7 at 32 (d3 100T, §[2]). Commentary explaining these later hexagrams is describing selections among genuinely available alternatives, not mathematical necessity.
- **King Wen keeps complements unusually close relative to the other rules** — at the 3.9th percentile (sampled) of orderings satisfying C1+C2+C4+C5, i.e., every constraint except C3 itself *(**Flagged 2026-08-01, lens sweep** — see the flag block in §Rule 3: this figure is not supported by the population it is labelled with, the ledger gives ≈12%, and it should not be cited.)*. It does **not** minimize complement distance: within the C1–C5 canonical, KW sits at the C3 **ceiling** (776; ~10% of enumerated orderings tie there), and the population minimum is far lower (424 at 100T, 392 at 560T). See §Rule 3's defensibility note. *(Reworded 2026-07-22: this line previously said "minimizes … as close as possible", an unscoped-minimization framing that §Rule 3 itself rules not defensible.)*

### Summary

Five constraints (C1-C5) narrow 10^89 possibilities to an estimated **≈1.33×10³⁸ *raw* valid orderings** (raw = orientation-explicit; [TR-4](../reports/TR4_SIZE_OF_THE_SPACE.md), a Knuth random-probe estimate, not a proven cardinality). The enumerated counts (d3 canonical: 706M; d2 canonical: 286M) are **budgeted slices** of that space — partition- and budget-dependent subsets of the exhaustive solution set, and lower bounds rather than its size. *(Corrected 2026-09-02: this sentence gave the slice counts as the size of the constrained space; see [CORRECTIONS.md](CORRECTIONS.md).)* Most of that funnel is elementary rather than surprising: roughly **44 of the ~51 orders of magnitude come from C1 alone** (the pair-structure skeleton, 64! → 32!·2³²), and only about 7 from the constrained measurement (C2–C5). Only Position 1 is universally locked. At the d3 100T canonical positions 5–20 admit 4–6 pairs each, while positions 3–4 admit 31 and positions 22–31 admit 15 (§[2]; corrected 2026-09-24, Q-760: this sentence previously called positions 3–18 highly constrained and 19–32 progressively free — see §"The millions of roads not taken" above). The minimum boundary set to uniquely determine KW is **4 boundaries at the 10T canonicals (5 at canonical depth — 100T/560T, by greedy construction; corrected 2026-07-04)**, with **{25, 27} mandatory at every scale tested** (at 100T/560T: present in every greedy minimum found; necessity across all minimum quintuplets is not established) (the other boundaries are partition + scale-dependent; see "Why 4 boundaries" above and [BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md)).

**Note on earlier analyses in this document:** Several analyses above (centrality, pair swap, optimization, boundary bigrams, locked/free region comparison) were conducted on a 438-solution partial sample from a single search branch. Their findings about the "free region" (positions 24-32) were specific to that branch and may not generalize to the full solution space. These analyses are retained as methodological examples but their specific numerical results should be treated with caution.

## Theoretical results

Five mathematical results proven or established:

### Theorem 1: Within-pair distance is always even

For reverse pairs, bit reversal compares symmetric pairs (0,5), (1,4), (2,3). Each mismatch contributes 2 to the Hamming distance, so d ∈ {0, 2, 4, 6}. For inverse pairs, all bits flip, so d = 6. Neither can be 5. **Proof in Rule 2 section above.**

### Theorem 2: XOR regularity is a theorem, not a constraint

The 7 unique XOR products are **not** a property of King Wen — the theorem has two halves, and only the first is universal. **(i) Containment, for ANY reverse/inverse pairing of 6-bit values:** for reverse pairs, h XOR reverse(h) is always symmetric (bit i = bit 5-i), giving 2^3 = 8 possible values; excluding 000000 (symmetric hexagrams are inverse pairs, not reverse pairs) leaves 7 values; inverse pairs contribute XOR = 111111, already among the 7. So every product of every **reverse/inverse** pairing lies in this 7-element set. **(ii) Attainment, for Rule 1's pairing in particular:** the C1 partition (reverse where the reversal differs, complement otherwise) produces all seven values (`lean/KingWen.lean` `xor_all_seven_attained`). Attainment is NOT universal: the complement-only matching is a reverse/inverse pairing whose product set is {111111}, and over all 4,096 reverse/complement perfect matchings of the 64 hexagrams only 729 (= 3⁶) attain all seven (product-set sizes 1..7 occur 1, 18, 135, 540, 1215, 1458, 729 times). **QED.** ⚠ **[CORRECTED 2026-09-21, Q-630 — this paragraph said the seven products are what ANY reverse/inverse pairing *produces*, and its closing sentence asserted that every such pairing yields all seven. That quantifier was false: it asserts attainment for all 4,096 pairings when 3,367 of them attain fewer than seven. The set, the containment argument, and King Wen's attainment of all seven were right; what was overclaimed was WHICH half is universal. Adjudicated by exhaustive enumeration of all reverse/complement perfect matchings (the census above); the machine-checked statement in `lean/KingWen.lean` was always the two-part one — `xor_universality` (containment) and `xor_all_seven_attained` (C1's attainment).]** *(Hypothesis restored 2026-08-30: the QED sentence previously dropped the "reverse/inverse" qualifier its own paragraph opens with, making the claim false as written — the perfect matching (0,1), (2,3), …, (62,63) uses every hexagram exactly once and every pair XORs to 000001, which is not among the 7. The theorem is about Rule-1 pairings only.)* *(Hypothesis restored 2026-08-30: the QED sentence previously dropped the "reverse/inverse" qualifier its own paragraph opens with, making the claim false as written — the perfect matching (0,1), (2,3), …, (62,63) uses every hexagram exactly once and every pair XORs to 000001, which is not among the 7. The theorem is about Rule-1 pairings only.)*

### ~~Theorem 3: Exactly 2 adjacency constraints are necessary and sufficient~~ (Revised)

**Status: Revised — 4 boundaries needed at d2/d3 10T, 5 at d3 100T and d3 560T (corrected 2026-07-04; an earlier revision claimed 4 at 560T — a survivor-counting error, see [BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md)).** The original claim (2 suffice) was based on 438 solutions. On all canonical datasets tested: exhaustive testing of all 4,495 triples confirms no combination of 3 or fewer boundaries gives uniqueness, and at canonical depth exhaustive 4-subset testing (§[8] = 0) proves the minimum is 5. The number of working 4-sets is scale-bounded.

- **d2 10T**: 4 working unordered 4-subsets `{25, 27} ∪ one-of-{2,3} ∪ one-of-{21,22}`. Greedy min = 4.
- **d3 10T**: 8 working unordered 4-subsets, `{25, 27}` plus pairs from `{1..6}`. Greedy min = 4.
- **d3 100T**: 0 working unordered 4-subsets (no joint 4-set works). Greedy min = 5 (`{1, 4, 21, 25, 27}`).
- **d3 560T**: 0 working unordered 4-subsets. **Greedy min = 5, identical set to 100T** (`{4, 27, 25, 21, 1}` in greedy order; corrected 2026-07-04 from "4").

**Partition-stable finding**: boundaries `{25, 27}` are mandatory in every greedy minimum at all four scales tested. **Not partition-stable**: the "working 4-set" count (8 → 0 from 11.2T → 560T), and the greedy-minimum count (monotone 4 → 5 → 5 across 10T → 100T → 560T; corrected 2026-07-04).

### ~~Result 4: Why exactly 23 positions are locked~~ (Revised)

**Status: Disproven by large-scale enumeration.** The claim that 23 positions are locked was based on a single-branch sample where all solutions shared the same pair at position 2. Across all branches, only Position 1 is universally locked. At the d3 100T canonical, positions 3 and 4 admit 31 pairs each and positions 5–20 admit 4–6 (§[2] of its analyzer log). ⚠ **[CORRECTED 2026-09-24 (Q-760) — this sentence previously gave positions 3–18 a floor of at least 2 pairs each: true, but not what the analyzer measures, and it read as the two-pair allowance withdrawn at §"Fingerprint analysis" above. The fewest at any one position from 3 to 18 is 3 (d2 10T) or 4 (d3 10T, d3 100T).]** The available boundary-distance budget depends on the preceding oriented sequence. The earlier analysis did not establish a general explanation for greater freedom at later positions, and the specific "23 locked" boundary does not hold. ⚠ *(reworded 2026-12-18, CX-37H-U: the last sentence said that the budget-slack analysis remains valid as an explanation of why later positions are freer. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)*

### Result 5: Solution count (canonical, 2026-04-18)

Current canonical reference counts under the v1 format with the corrected solver:

- **d3 10T partition**: **706,427,594** unique canonical pair orderings (sha256 in [CANONICAL_HASHES.md](CANONICAL_HASHES.md))
  - Partition: SOLVE_DEPTH=3 (158,364 sub-branches, 63M-node each)
- **d2 10T partition**: **286,357,503** unique canonical pair orderings (sha256 in [CANONICAL_HASHES.md](CANONICAL_HASHES.md))
  - Partition: SOLVE_DEPTH=2 (3,030 sub-branches, 3.3B-node each)

The difference is a partition-dependent sampling effect at the same 10T total budget, not a constraint difference. Under exhaustive enumeration both partitions would converge to the same count.

- **Withdrawn estimate of the exhaustive count (2026-08-24)**: an unbiased Monte-Carlo (Knuth random-probe) **point estimate** — never an upper bound, since an unbiased estimator falls above or below the truth — put the total C1–C5 space at ≈10³⁸ (≈3×10³⁷ distinct-canonical). ⚠ **[WITHDRAWN 2026-08-24 — the ≈3×10³⁷ distinct-canonical figure on this line exceeds its own 31! ≈ 8.2228×10³³ ceiling by ~4,013×; see [CORRECTIONS.md](CORRECTIONS.md)]**, and see [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md). *(Label corrected 2026-08-30: this bullet led with "**Upper bound** on true exhaustive count" while its own body called the figure an estimate. The 2026-08-24 withdrawal retracts the figure on ceiling grounds; it never addressed the estimator-versus-bound mislabel, which is corrected here.)* The earlier ≥ 1B lower bound remains a genuine lower bound and is unaffected.
- **Reproducibility**: **partition-invariant** under the formal theorem (see [PARTITION_INVARIANCE.md](PARTITION_INVARIANCE.md)): same partition + same solver + same node budget → byte-identical solutions.bin regardless of hardware, region, or number of shard-merge passes. Confirmed empirically across Phase B external merge, Phase C fresh re-enumeration, and today's in-memory heap-sort merge.
- **Invalidated earlier figures**: the 31.6M (filename collision bug) and 742M (hash-probe-cap bug) counts do NOT appear in any current canonical artifact. They are historical only.

### Theorem 6 — RETRACTED (2026-07-26): the "forced starting orientation" claim was false

**Retraction.** This section formerly claimed (as "Theorem 6, empirical") that in every ordering
satisfying C1–C5 the sequence must begin s₀ = 63, s₁ = 0, and that "the reversed orientation
(s₀=0, s₁=63) yields zero valid orderings." **The claim is false.** Two counterexample families,
checked by machine 2026-07-26 — the first is now a Lean theorem, the second is a count by a Python program ⚠ *(reworded 2026-11-19, CX-37G-J: this read "machine-verified", a phrase this project now keeps for proofs checked by the Lean kernel)*:

1. **Global:** complement every hexagram of King Wen (x ↦ x ⊕ 63). The result opens (0, 63) and
   satisfies C1 (the partner map commutes with complementation), C2 and C5 (complementation is a
   Hamming isometry — the transition multiset is identical to KW's), and C3 (the complement-distance
   sum is invariant: exactly 776). Only the *oriented* form of C4 excludes it. This is now a
   machine-checked theorem — see below.
2. **Conditioned on KW's own pair layout:** exact DP over orientation vectors of KW's pair sequence
   under the exact C5 boundary budget shows the slot-0-reversed side of the fiber holds **983,040**
   valid orientation vectors (vs 1,720,320 for the forward side) — nonzero, with C3 = 776 for every
   one of them (C3 depends only on the slot layout — the machine-checked
   `c3_slot_decomposition`, [lean/C3Decomposition.lean](../lean/C3Decomposition.lean)). An explicit
   fully-verified witness is King Wen with slot 0 and slots 25–29 orientation-flipped.

**Why the empirical support was vacuous (circularity disclosure).** The solver hardcodes
`seq[0] = 63; seq[1] = 0` (its comments cited this very "theorem"). "Zero reversed-orientation
orderings in the d3 10T enumeration" was therefore enforced by the instrument, not observed by it:
the enumerator excludes reversed-orientation orderings by construction, so the enumeration could
never have produced the counterexamples above. The earlier text's alternatives "(a) no such ordering
exists, or (b) budget too small" omitted "(c) the enumerator excludes them by construction" — which
was the case.

**The corrected statement (Complement Z₂ symmetry) — machine-checked.** Global complementation
comp : x ↦ x ⊕ 63 is an **exact symmetry of C1 ∩ C2 ∩ C3 ∩ C5**, and an involution; it is broken
only by the oriented form of C4 (it maps an opening 63 to an opening 0). Both orientations of the
opening {0, 63} pair are therefore valid for C1∩C2∩C3∩C5: the orientation is a **free Z₂**, not a
theorem. Machine-checked in Lean 4 (`comp_symmetry_c1_c2_c3_c5`, `c4ok_breaks_under_comp`,
`orientation_not_forced` in [lean/KingWen.lean](../lean/KingWen.lean); kernel-only trust base
`[propext, Quot.sound]`, no native_decide).

**What C4's orientation actually rests on.** Definition alone — a convention this project fixed,
not an inheritance it found. ⚠ **[CORRECTED 2026-09-01 — this subsection previously gave a two-part
answer, adding a classical attestation to the definition and reading the *Xugua*'s opening as
evidence for Qian before Kun. That reading does not hold: 有天地，然後萬物生焉 sequences *the pair* before the myriad things, and
天地 is a compound, not an ordering of Heaven over Earth within it. What the classical record does
attest is C1, the pairing rule — 孔穎達《周易正義·序卦傳疏》 gives 二二相耦，非覆即變, "they pair
two-by-two; if not inverted, then complemented" — together with C4's *pair choice*, that
{Qian 63, Kun 0} opens, which is unaffected and remains classically attested. The within-pair order
is ours by definition. The narrowing landed in [METHODS.md](../reports/METHODS.md)
§"Constraint set" on 2026-08-30; this file missed the propagation.]** A convention stated as a
convention is an honest, sufficient basis for a definitional constraint, and it needs no theorem —
but it is a convention, not a pedigree. The solver's
`seq[0] = 63; seq[1] = 0` is a **definitional commitment** implementing oriented C4, not an
optimization licensed by a proof. All published counts and shas are unaffected: they count the
system with C4 as defined (oriented), and do so correctly. [TR-9](../reports/TR9_PRICING_THE_CONSTRAINTS.md)'s
ledger already charged C4 its full 6 bits (pair + orientation), so no bit value moves there either.

**Downstream re-scoping.** The orientation-fiber population in [TR-1 §7](../reports/TR1_EIGHT_CENTURIES_MEASURED.md)
(1,720,320 vectors) is the **C4-oriented fiber**; the pair-only-C4 fiber is 2,703,360 vectors
(= 1,720,320 forward + 983,040 reversed), and the F5 battery was re-run on it 2026-07-26 — see
TR-1 §7 for which verdicts moved (notably: 30/30 on the Van den Berghe rule is attainable on the
pair-only fiber, by exactly 2 vectors, both opening (0, 63)).

### Theorem 7: Complement distance bounds

King Wen's complement distance (12.125) is NOT the maximum among the differential population (orderings satisfying Rules 1, 2, 5, 6 = C1+C2+C4+C5, with Rule 3 not applied). Valid orderings range from 11.75 to 14.5. King Wen is at the **3.9th percentile** of that sampled population — in the lowest 4%, though not at the minimum. *(**Flagged 2026-08-01, lens sweep** — this sentence carries the decisive evidence against that figure: the stated range [11.75, 14.5] cannot be the range of C1+C2+C4+C5, because the strictly smaller C1–C5 canonical contains orderings at cd = 6.625 (100T) and 6.125 (560T). The 13,296-ordering differential population is a budgeted slice, not a sample of the labelled population. See §Rule 3.)* The earlier differential analysis finding ("King Wen maximizes complement distance") was an artifact of circular filtering: defining Rule 7a as comp_dist ≤ 12.125 and then observing King Wen was the maximum within that filtered set.

### Theorem 8: Free-region budget is determined

**Note: this theorem was derived under the "23 locked" assumption, which has been disproven. The budget analysis applies to orderings that begin with King Wen's first 46 hexagrams, not universally; fixing the pair at position 2 alone does not fix that budget. The available boundary-distance budget depends on the preceding oriented sequence. The earlier analysis did not establish a general explanation for greater freedom at later positions.** ⚠ *(reworded 2026-12-18, CX-37H-U: this note said that the budget analysis applies within the branch that fixes the pair at position 2, and that the general principle, more slack at later positions, remains valid. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-U quotes the old wording.)*

King Wen's own transition histogram for pair-slots 24-32 (a property of King Wen's sequence, not of the branch — orientation changes permitted within it alter the histogram) is {1:2, 2:1, 3:5, 4:1} = 9 values for 9 boundaries — the 8 internal ones plus the incoming 23→24 boundary (King Wen's distances there: {1:2, 2:1, 3:5, 4:1} with the incoming one, {1:2, 2:1, 3:4, 4:1} without it). ⚠ *(corrected 2026-09-25: this counted 8 boundaries and derived a "slack of 1" that the count does not have. Whatever creates the multiple valid orderings here, it is not an unused value. Codex v3 review, V3A-053#8)*

### Null model: is the constraint framework special?

Applying the same methodology to 10 random pair-constrained sequences (extract diff distribution, complement distance, starting pair, and test for uniqueness), 9/10 also narrow to 0 matching solutions at 50K samples *(historical run; artifacts not preserved — no command, seed, target list, or per-target survivor count for this run exists anywhere in the project, and no `solve.py` mode reproduces the protocol. Added 2026-08-30 per the standing rule that a published figure must ship with its reproduction command. A `solve.py --extraction-null` mode now exists (landed 2026-09-04) and its **cardinality** tier has run: over 1,000 seeded random C1∩C2 targets, each counted under its own extracted transition multiset, King Wen's admissible set is unremarkable (65th percentile; [TR-9](../reports/TR9_PRICING_THE_CONSTRAINTS.md) §2 population context and Verification Guide carry the command and the raw output). The **uniqueness-rate** tier — 10 targets, 50K samples each, per-target survivor counts, i.e. the 9/10 figure itself — has still not been re-run; treat 9/10 as an unreproduced historical observation, not a measured result *(status updated 2026-09-05)*)*. **The constraint extraction approach inflates apparent specialness — it makes almost any sequence appear uniquely determined.** That qualitative conclusion is separately supported by the reasoning in the paragraph below (C1+C2 is the genuinely rare part; the extracted C3–C7 constraints are not), which does not depend on the 9/10 count. *[Note added 2026-12-15 (Q-1283; a counting argument of this kind, for C1 orderings, was made earlier in external review, Codex F03-009#2): "appear uniquely determined" above can be read two ways, and neither reading is a measured frequency. **(1) Counted exactly.** For the population and the set named here, the extraction almost never leaves a target nearly alone. Take an ordering uniformly at random from C1∩C2∩C4 (7.5706×10⁴¹ orderings, [TR-11](../reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md)) and extract its transition counts and its complement distance. Call the C1∩C2∩C4 orderings that have the same transition counts and a complement distance no larger than its own its capped set; the target is always a member. There are at most 52,360 possible sets of transition counts, and among the orderings that share one, at most N can have a capped set of N or fewer members. So at most 52,360 × N of the 7.5706×10⁴¹ orderings do: fewer than 1 in 10³¹ for N = one million, and fewer than 1 in 10⁷ for N = 10³⁰. This is an upper bound from counting, not a measurement, and it needs no run. It bounds how often a capped set is small. It does not give the size of any one target's set, and the exact frequency is still unknown. It is stated for targets drawn uniformly from C1∩C2∩C4, with the other orderings also taken from C1∩C2∩C4. For the wider population of all pair-constrained (C1) orderings, which is how the historical run describes its targets, Codex's count in F03-009#2 gives a bound of the same kind: at most 4.38×10⁻³² of the C1 orderings sit in a class of 1,000 or fewer C1 orderings that share an opening hexagram, a set of transition counts and a complement distance, and replacing the shared complement distance by a ceiling only makes the sets larger. Neither bound is stated for the cardinality tier named above. Its targets are drawn from C1∩C2 with the opening pair free while its counts pin the opening pair, so 986 of its 1,000 targets are not members of the set counted for them, and its admissible set has no complement-distance ceiling ([decoy README](../reports/evidence/decoy/README.md)). **(2) As seen by a bounded search.** The historical 9/10 was what a 50,000-sample search found, not an exact count. A search that finds no other survivor has not shown that none exists. How often a bounded search finds none depends on how it draws its samples, and the historical protocol cannot be recovered. One protocol shows how much this matters (Codex's example, from its review of this note). Draw the target uniformly from C1∩C2∩C4, then draw 50,000 distinct other orderings uniformly from the C1∩C2∩C4 orderings that share its transition counts; a drawn ordering survives when its complement distance is no larger than the target's. Where at least 50,001 orderings share them, the search finds no other survivor only if the target has the strictly smallest complement distance of the 50,001, and each of the 50,001 is equally likely to be that one, so the chance is at most 1 in 50,001. Where fewer than 50,001 share them the draw cannot be made, and every such target is counted here as finding no other survivor; those targets are at most 52,360 × 50,000 of the 7.5706×10⁴¹, a fraction under 3.46×10⁻³³. So under that protocol the chance that the search finds no other survivor is below 1 in 50,000. That protocol is an example, not a reconstruction of the historical run. The bound in (1) neither supports nor explains the 9/10, which remains unreproduced. **(3) What this note withdraws.** The sentence after the bold one says the bold conclusion is "separately supported by the reasoning in the paragraph below". That stands for the first half of the bold sentence, that the extraction inflates apparent specialness, in this sense: a target always satisfies the constraints read off it, so finding it among the survivors is no evidence that it is special. It does not stand for the second half, "it makes almost any sequence appear uniquely determined", and that deduction is withdrawn here. The reasoning shows membership only. It does not show that few other orderings survive, and it does not show that a bounded search finds none. Membership also does not show whether a constraint read off a target is rare or common among orderings. Read as a statement about exact counts, for targets drawn uniformly from C1∩C2∩C4 and their capped sets, "almost any" does not hold: by (1), almost none of those targets is left nearly alone. Read as a statement about bounded searches, it is a conjecture whose only support is the unreproduced historical run. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-R.]*

The critical difference is at C1+C2: King Wen's no-5-line-transition property eliminates ~96% of pair-constrained orderings, while most random sequences have no comparably rare transition constraint (0-line transitions are the only absent value, and they're absent from ALL pair-constrained orderings by construction). Only 1 of 10 random sequences had a genuinely rare absent transition (both 0 and 1 absent).

**What is genuinely special about King Wen:** the pair structure (C1) and the no-5 property (C2). These are not artifacts of the methodology — they are real structural properties that distinguish King Wen from random orderings. The subsequent constraints (C3-C7) sharply narrow the space but do **not** pinpoint King Wen uniquely — ≈5.21×10³¹ orderings satisfy C1–C7 (§refutation above and [TR-4](../reports/TR4_SIZE_OF_THE_SPACE.md) §4), and even in-dataset the identifying set needs five boundary constraints at 100T and 560T (four at 10T), of which only two are C6/C7. They are also not individually remarkable, for a reason that is deductive rather than statistical: C3–C5 are values read off King Wen, so the same extraction run on a different pair-constrained ordering returns constraints that ordering already satisfies, and whatever narrowing follows is narrowing around *it*. **The mechanism is deductive; the scale is not measured.** Nothing in this project reports, for any population of orderings, what fraction the extraction drives to near-uniqueness or how near it drives them — so the qualitative wording above (“almost any”, “apparent uniqueness”) is an inference from that mechanism plus the unreproduced historical run, not a measured frequency. *(Corrected 2026-09-02, prose batch P54, retraction `RP-33e91f43` — the retired clause stated the effect as a universal over sequences, naming no population, no scope and no measured degree. A `solve.py --extraction-null` mode is still the outstanding fix, and until it lands the frequency is simply unknown; the self-fulfilment argument needs no count and is what this paragraph asserts in its place. [GUIDE.md](GUIDE.md) retired the same sentence on 2026-09-01 as `INL-b7f79b5`, and that pass reached neither this site nor [SOLVE_SUMMARY.md](SOLVE_SUMMARY.md) §“An important caveat”, both closed here.)* *[Note added 2026-12-15 (Q-1283; a counting argument of this kind, for C1 orderings, was made earlier in external review, Codex F03-009#2): "Nothing in this project reports" describes the project as it stood before this note. The exact frequency is still unknown, and no bounded-search frequency is measured. What exists now is an upper bound on the exact-count frequency, for every threshold N: take an ordering uniformly at random from C1∩C2∩C4 and count the C1∩C2∩C4 orderings that have its transition counts and a complement distance no larger than its own; at most 52,360 × N of the 7.57×10⁴¹ orderings have a count of N or fewer, which is fewer than 1 in 10³¹ for N = one million. The same note withdraws one step of this paragraph. “Almost any” and “apparent uniqueness” are called above an inference from the mechanism plus the unreproduced historical run. The mechanism shows only that a target satisfies the constraints read off it, so it supports neither phrase; their only support is the unreproduced historical run. The self-fulfilment argument itself stands. The derivation, the scope and the withdrawal are in the dated note that closes the first paragraph of this section. [CORRECTIONS.md](CORRECTIONS.md) CX-37H-R.]*

**Structured-permutation nulls (seven families tested; exhaustive where feasible, 10^9-sample otherwise). See [CITATIONS.md](CITATIONS.md) for scope and prior literature.**

| Family | Scope | C1 | C2 (no 5-line) | C3 (≤ 776) |
|---|---|---|---|---|
| [de Bruijn B(2, 6)](CITATIONS.md#vanaardenne-debruijn1951) | Exhaustive 2^27 = 134,217,728 | **0** — also analytic | 0 — min observed 1 | 0.1841% |
| 6-bit Gray code orbit | 256 (rot × rev × compl) | **0** — analytic ∀ Gray | 100% (trivial) | 0% — range [1792, 2048] |
| 6-bit Gray codes (random) | 10^5 random Q_6 walks | **0** — analytic ∀ Gray | 100% (trivial) | **0 — min C3 = 832 > KW's 776** |
| Latin-square row × column | Exhaustive 8!×8! = 1,625,702,400 | **0** | **57.96%** (decomposed) | 6.67% — range [512, 2048] |
| Latin-square column × row | Exhaustive 8!×8! (direction-invariance check) | **0** | 57.96% (**identical**) | 6.67% (**identical**) |
| Lexicographic (6! bit-orders) | Exhaustive 720 | 0 | 0 | 0 — always 2048 |
| Historical (Fu Xi, KW, Mawangdui, [Jing Fang](CITATIONS.md#jingfang)) | 4 point-tests | KW only | **KW + Jing Fang** (corrected 2026-07-05: authentic Mawangdui has one 5-line transition) | KW only |
| Random 64-permutations | 10^9 uniform samples | **0 / 10^9** | 0.1828% | 0.002836% |
| **Pair-constrained (C1 given)** | 10^9 samples | 100% (construction) | **4.29%** cond. on C1 | **6.42%** cond. on C1 (exact: 6.4211367496%) |

Across **~2.76 billion permutations** from the six unconditional families, **zero satisfy C1** — consistent with the theoretical rate of ~10^-44 for a uniform random permutation. *(Roster: de Bruijn 134,217,728 + Gray orbit 256 + random Gray walks 100,000 + Latin row×column 1,625,702,400 + lexicographic 720 + random 64-permutations 10⁹ = **2,760,021,104**. The Latin column×row row re-traverses the same 8!×8! population as a direction-invariance check and is not double-counted; the 4 historical point-tests are excluded. Corrected 2026-08-30: the aggregate previously stated here was the roster total from when the random-permutation row was 10⁸ (1,860,021,104); it was never updated when that row went to 10⁹.)* *(Corrected 2026-11-01: the clause saying the column×row row "re-traverses the same 8!×8! population" was wrong. A row-first sequence's first eight entries share an upper trigram and a column-first sequence's share a lower trigram; no eight distinct hexagrams share both, so the two Latin families are disjoint and the column×row run tested 1,625,702,400 further permutations. All permutations tested in the unconditional families therefore number 2,760,021,104 + 1,625,702,400 = **4,385,723,504**, zero of which satisfy C1; the six-family roster above stays 2,760,021,104. Codex F12-023#12; [CORRECTIONS.md](CORRECTIONS.md) CX-36J-B.)* The C1 result is additionally **proven analytically** for de Bruijn B(2, 6) and for all 6-bit Gray codes (see CRITIQUE.md §C1 impossibility).

**C1 does most of the structural work.** The pair-constrained null measures what happens *given* C1: a 10^9-sample Monte Carlo shows C2 | C1 = 4.29% (vs. 0.18% unconditional — a **23.5× multiplier**) and C3 | C1 = 6.42% (vs. 0.003% unconditional — a **2,264× multiplier**; the C3|C1 rate is now exact — 6.4211367496%, `verify.py --check-null-g --unpinned`). The pair structure alone enormously constrains adjacency and complement geometry toward KW-like; C2 and C3 then act as relatively modest additional filters. *(Deleted 2026-08-30: this sentence continued with a clause calling the d3 10T canonical count (706,427,594) "rough order-of-magnitude consistent" with the measured joint rate applied to a C1-only population of order 10¹⁴. That reconciliation fails twice: 0.305832% of a 10¹⁴ population is ≈3.06×10¹¹, a factor of **433** away from 706,427,594; and 706,427,594 is a d3 10T **budget slice** of the C1–C5 canonical, not a fraction of any C1 population — the raw C1 count is 32!·2³² ≈ 1.13×10⁴⁵, and no published convention in [METHODS.md](../reports/METHODS.md) or [TR-9](../reports/TR9_PRICING_THE_CONSTRAINTS.md) yields a C1-only population of order 10¹⁴. The legitimate check is the one that follows: measured joint vs. independence product.)* (The independence product 4.29% × 6.42% ≈ 0.28% is what this sentence originally quoted; the joint was measured in 2026-08-28 at 0.305832% over 10⁹ trials and reproduced at 0.30478% over 10⁷ by an independent sampler — **+16.7σ above the product**, so C2 and C3 are positively correlated given C1 and the product is an estimate, never a ceiling. Reproduce: `python3 scripts/c2c3_joint_null.py`.)

**What varies across families.** C2 (no 5-line transitions) is **rare in random (0.18%), impossible in de Bruijn, trivially automatic in Gray codes, and majority-satisfied in Latin-square row×col (57.96%)**. Among the four tested comparison orderings, King Wen and Jing Fang 8 Palaces (the latter as linearized in Nielsen's printed palace order) satisfy C2 exactly; the authentic Mawangdui silk-text order has exactly one 5-line transition (at its Kan→Zhen octet seam) and Fu Xi (natural binary, a mathematical construction not traditionally divinatory) has two. *(Corrected 2026-07-05: this passage previously claimed 3 of 4 including Mawangdui and inferred a shared classical design principle — withdrawn; the Mawangdui array in use until then was erroneous. See CITATIONS.md errata.)* The conjunction C1 ∧ C2 ∧ C3 is **satisfied by King Wen alone among the six unconditional families and the four historical orderings** — Mawangdui and Jing Fang fail both C1 and C3 (they have their own pair structures and complement-distance profiles, but not KW's specific ones), and in the six unconditional families nothing satisfies C1 at all, so nothing in them reaches the conjunction. **It is not alone in the seventh, pair-constrained family**, where C1 holds by construction and ≈0.305% of draws satisfy C2 ∧ C3 as well — about 3.06 million of 10⁹ (`python3 scripts/c2c3_joint_null.py`). *(Rescoped 2026-09-02, prose batch P43: this sentence claimed the conjunction picks out King Wen across every tested family, which the pair-constrained null in the paragraph immediately above already contradicts on this same page. Census correction to Codex V2-F12 #1, which charged the [HISTORY.md](HISTORY.md) site alone: this was the second live site and the differently-emphasised one.)*

**Costas arrays of order 64 — closed.** They exist (the Golomb G₃ construction at q = 67), and no C1 sequence is one: the reversal pairs 1↔32, 13↔44, 19↔50 and 31↔62 each give a displacement vector (1, ±31), so two coincide. See [CRITIQUE.md](CRITIQUE.md) §"Missing analyses". ⚠ **[CORRECTED 2026-09-25 (Q-758, Codex V3A-015#5) — this read "**Remaining gap**: Costas arrays of order 64. Existence via Welch/Lempel–Golomb constructions is uncertain (those give adjacent orders 62 and 66, not 64), and full 64! enumeration is infeasible (~10^89). Deferred." Lempel–Golomb gives order q − 3 = 64 at q = 67, and the C1 argument needs no enumeration.]**

**Credit.** C1 (pair structure) is **classical** — see [CITATIONS.md](CITATIONS.md) for [Cook (2006)](CITATIONS.md#cook2006) and the I Ching commentarial tradition. C2 (no-5-line transitions) is attributed to **[Terence McKenna (1975)](CITATIONS.md#mckenna-mckenna1975)** in *The Invisible Landscape*. ROAE's contribution here is the **null-model testing framework** across seven families, the **analytic C1 impossibility proofs** for de Bruijn and Gray code, and the **Latin-square C2-rate decomposition** (see CRITIQUE.md §Latin-square C2-rate decomposition). C3 as a specific quantified threshold (776) is believed ROAE-original; if prior work exists, see CITATIONS.md disclaimer.

## Usage

`solve.py` is the Python exploratory prototype — useful for interactive analysis (fingerprints, differential features, reconstruction heuristics, narrowing trials). `solve.c` is the production enumerator used for the canonical 10T+ runs cited at the top of this doc. Use `solve.py` for exploration; use `solve.c` when you need a reproducible `solutions.bin` sha.

```
python3 solve.py                              # Print rules + run narrowing analysis
python3 solve.py --rules                      # Print the rule-set only (not a generative recipe — CX-02)
python3 solve.py --pairs                      # Show the 32 canonical pairs
python3 solve.py --narrow --trials 100000     # Run constraint narrowing analysis
python3 solve.py --narrow --seed 42           # Reproducible results
python3 solve.py --narrow --verbose           # Show progress during search
python3 solve.py --graph                      # Pair adjacency graph analysis
python3 solve.py --boundaries                 # Boundary feature analysis
python3 solve.py --construct                  # Sequential construction with heuristics
python3 solve.py --local                      # All three local analyses
python3 solve.py --enumerate                  # Backtracking enumeration (budget: 10M nodes, 60s)
python3 solve.py --trigram-paths              # Trigram path analysis
python3 solve.py --line-decomp                # Line-by-line decomposition
python3 solve.py --pair-neighborhoods         # Pair clustering structure
python3 solve.py --residuals                  # Compare constraint survivors vs King Wen
python3 solve.py --info                       # Information content analysis
python3 solve.py --deep                       # All six deep analyses
python3 solve.py --enumerate --max-nodes 50000000 --time-limit 300  # Longer search
python3 solve.py --differential                   # Find extremal features (key analysis)
python3 solve.py --differential --time-limit 300  # Longer search for more solutions
python3 solve.py --reconstruct                    # Step-by-step reconstruction with C1-C7
python3 solve.py --null-debruijn --trials 20000   # Null-model comparison against de Bruijn permutations (sampled)
```

### Null-model analyses in solve.c (exhaustive where marked; `--null-random` and `--null-pair-constrained` are sampled)

```
./solve --null-debruijn-exact     # All 2^27 B(2,6) Eulerian circuits — ~80 sec on a 2-core VM
./solve --null-gray               # 6-bit Gray code orbit (256 members) — <1 sec
./solve --null-latin              # Full 8! × 8! = 1.6B Latin-square row×col traversals — ~10 min
./solve --null-latin-col          # Column-first variant (direction-invariance check) — ~6 min
./solve --null-latin-explain      # Analytic decomposition of the 57.96% C2 rate — <1 sec
./solve --null-lex                # 6! = 720 lexicographic bit-order variants — <1 sec
./solve --null-historical         # Fu Xi, King Wen, Mawangdui, Jing Fang — <1 sec
./solve --null-random [N]         # N uniform random 64-permutations (default 10^9) — ~10 min
./solve --null-pair-constrained [N]  # Random pair-order + orientation (C1 baked in), conditional C2|C1, C3|C1 — ~10 min
```

### C solver (solve.c) — fast enumeration

For enumeration at scale, the C implementation is ~60x faster than the Python version. It counts the solutions satisfying C1, C2, C4, C5 and then C3 **that it reaches within its node budget**, de-duplicates by canonical pair ordering, and reports unique ordering counts. (Corrected 2026-08-28: this read "For complete enumeration of the solution space". No published enumeration is complete — every one is budgeted; see [SOLUTIONS_FORMAT.md](SOLUTIONS_FORMAT.md) and [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md).)

```
gcc -O3 -pthread -fopenmp -DGIT_HASH="\"$(git rev-parse --short HEAD)\"" -DGIT_BRANCH="\"$(git rev-parse --abbrev-ref HEAD)\"" -o solve solve.c -lm -lz    # Compile (-DGIT_HASH: sha-neutral provenance stamp; without it the run records git_hash "unknown")
SOLVE_NODE_LIMIT=10000000000000 ./solve 0          # Canonical 10T run (deterministic)
./solve 3600                                        # Exploratory 1-hour run (non-reproducible)
```

**Reproducibility rule.** For canonical runs whose `solutions.bin` sha256 should be re-verifiable by others, set `SOLVE_NODE_LIMIT` and pass `0` for the time_limit — every sub-branch runs to its per-sub-branch node budget, producing byte-identical output regardless of thread count or machine. A wall-clock time_limit (`./solve 3600`) interrupts whatever sub-branches happen to be running at the N-second mark; which ones those are depends on thread scheduling and load, so the result is not reproducible. The solver prints a startup warning if both limits are set simultaneously. See the `REPRODUCIBILITY RULE OF THUMB` block at the top of solve.c for the full explanation.

Use `solve.py` for analysis (fingerprint, differential, reconstruction, etc.) and `solve.c` for enumeration.

## Requirements

**solve.py:** Python 3.10+ with no external dependencies. Standalone — does not require `roae.py`.

**solve.c:** Linux (the fsync/`syncfs` durability path is Linux-only); C compiler (gcc, clang) plus libc, libm, zlib (`-lz`), pthreads, and OpenMP (`libgomp`, ships with gcc). Runtime dependencies: `sha256sum` (GNU coreutils) *or* `shasum -a 256` (BSD/macOS) must be on `PATH` for modes that write `solutions.sha256`, with `bash` and `gzip` for compressed-output hashing — `solve --merge`, `solve --selftest`, and normal/single-branch enumeration. The solver preflights this at startup and fails fast (exit 10) with install hints if neither binary is available, so a missing coreutils can never waste hours of enumeration before being caught. Read-only modes (`--verify`, `--validate`, `--analyze`, `--prove-*`, `--list-branches`) have no runtime dependencies beyond libc, libm and zlib. Search-phase memory is per worker — each allocating worker starts a 528 MiB hash table that grows with occupancy, so the total scales with the thread count; the merge phase scales with unique-record count (see [DEVELOPMENT.md §Gotchas](DEVELOPMENT.md#known-gotchas) and `SOLVE_MERGE_MODE=external` for memory-independent merging).

---

*Revision 2026-07-04 (primary-evidence sweep): the d3 100T record count cited in this document was corrected 3,432,399,298 → 3,432,399,297 — a 2026-05-30 doc-pass "correction" divided the file size by 32 without subtracting the 32-byte header; the sha256 anchor `915abf30…` is unaffected. See [CANONICAL_HASHES.md](CANONICAL_HASHES.md) §d3 100T.*

*Revision 2026-07-22 (C3 scope-consistency sweep): (1) the 3.9th-percentile complement-distance figure carried mutually inconsistent scope labels across the docs (C1-only, Rules 1-2/C1+C2, Rules 1-5, Rules 1-6); the measured population is **C1+C2+C4+C5** (the solve.py differential sample — every constraint except C3 itself), and all labels now state that scope. The project's own figures at the mislabeled scopes — C3|C1 = 6.42% (`--null-pair-constrained`, 10⁹ samples), 7.35% at C1+C2 (Level-2 Monte Carlo), and the exact P(C3 ≤ 776) = 8.106% at C1&C4 (`verify.py --check-null-g`) — are all roughly twice 3.9%, ruling out the C1-only and C1+C2 labels. (2) The "~21.7 pair-constrained average" in §Rule 3 was misattributed — ~21.7 is the unconstrained-random figure; the exact C1&C4-null mean cd is 16.25. (3) The summary line "King Wen minimizes complement distance … as close as possible" was reworded to comply with this page's own §Rule 3 defensibility ruling. No canonical count, sha, or theorem changed.*

*Revision 2026-08-01 (lens sweep — C3 percentile flag): the 3.9th-percentile complement-distance figure is **flagged and withdrawn from citation**. It is a statistic of the 13,296-ordering `solve.py` differential slice, whose stated range [11.75, 14.5] cannot be the range of C1+C2+C4+C5 — the strictly smaller C1–C5 canonical contains orderings at cd = 6.125 — and the suite's own ledger gives 1.3287×10³⁸ / 1.097051×10³⁹ ≈ **12%** at that scope. The 2026-07-22 scope correction above fixed the figure's *label*, not the figure. Authoritative statement of the flag, and the measurement that would settle it: §Rule 3 above. No canonical count, sha, or theorem changed.*
