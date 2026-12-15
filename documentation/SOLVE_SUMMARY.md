# How the King Wen Sequence Is Structured

> **Authority note (legacy narrative).** This page predates the 2026-07 technical-report suite and is
> retained as the project's plain-language narrative. Where this page and the
> [technical reports](../reports/README.md) (or [CRITIQUE.md](CRITIQUE.md)) disagree, **the reports
> win** — the discrepancy is a bug in this page (the same convention as
> [CLAIMS_DECIDED.md](CLAIMS_DECIDED.md)).

A plain-language introduction to what `solve.py` and `solve.c` compute. Several of the core observations (the pair structure C1, the no-5-line-transition property C2) have been noted in prior literature — see [CITATIONS.md](CITATIONS.md) for credits. ROAE's specific contribution is threefold: **budget-exact enumeration** of solutions under the conjoined constraint system (each canonical count is exact at its node budget; the space itself is far too large to exhaust at any budget — see [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md)), **partition-invariant reproducibility** of the canonical counts (the same byte-identical decompressed record stream on every tested toolchain class, [TR-3](../reports/TR3_REPRODUCIBLE_ENUMERATION.md) §"The toolchain qualifier"; the theorem behind it is about the abstract merge model, and the implementation bridges B1–B4 are assumed, [lean/README](../lean/README.md) §"Tier 3"), and a **seven-family null-model framework** testing how the King Wen structure compares to structured and unstructured permutation families.

For deeper material referenced throughout this article:

- Canonical enumeration counts and their reproducibility shas: [CLAUDE.md §Canonical shas](../CLAUDE.md) and [HISTORY.md](HISTORY.md).
- Partition invariance theorem and the cross-path validation grid: [PARTITION_INVARIANCE.md](PARTITION_INVARIANCE.md).
- Joint-observable distributional analysis (where King Wen sits in the 3.43B-ordering density): [DISTRIBUTIONAL_ANALYSIS.md](DISTRIBUTIONAL_ANALYSIS.md).
- Methodological critique, including the null-model caveat on the "N boundaries uniquely determine King Wen" finding: [CRITIQUE.md](CRITIQUE.md).
- Formal constraint definitions and theorems: [SPECIFICATION.md](SPECIFICATION.md).
- Command-line reference: [SOLVE_C_CLI.md](SOLVE_C_CLI.md) (`solve.c` subcommands, env vars, exit codes), [ROAE_PY_CLI.md](ROAE_PY_CLI.md) (`roae.py` analysis sections).

> **For HOW the enumeration actually works** — what a branch / sub-branch / node means, the difference between all-branch and single-branch enumeration, and the open research questions — see [BRANCHES_EXPLAINED.md](BRANCHES_EXPLAINED.md). It's the step-by-step companion to this summary.

## The puzzle

Long ago — traditionally about 3,000 years, though modern scholarship debates when the ordering was fixed — someone in ancient China, or successive generations of practitioners, arranged 64 symbols (called [hexagrams](https://en.wikipedia.org/wiki/Hexagram_(I_Ching))) in a specific order. This ordering is called the [King Wen sequence](https://en.wikipedia.org/wiki/King_Wen_sequence). There are more possible arrangements of 64 things than there are atoms in the universe — roughly 10^89 of them (a 1 followed by 89 zeros; the observable universe holds about 10^80 atoms). Most of the reduction that follows is one elementary step: roughly 44 of the ~51 orders of magnitude come from the pair rule (Rule 1) alone, and only about 7 from the four constraints measured on top of it. But somehow, whoever arranged them picked one specific arrangement:

䷀䷁ ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿

We wanted to know: **what rules did they follow?** And can we figure out those rules just by studying the result?

## What a hexagram is

Each hexagram is a stack of 6 lines. Each line is either solid (⚊ [yang](https://en.wikipedia.org/wiki/Yin_and_yang)) or broken (⚋ [yin](https://en.wikipedia.org/wiki/Yin_and_yang)) — like a 6-digit binary number with only 1s and 0s. With 6 positions and 2 choices each, there are exactly 2^6 = 64 possible hexagrams. The King Wen sequence puts all 64 in a specific order.

| | ䷀ #1 | ䷄ #5 | ䷁ #2 |
|---|:---:|:---:|:---:|
| Line 6 (top) | ⚊ **1** | ⚋ **0** | ⚋ **0** |
| Line 5 | ⚊ **1** | ⚊ **1** | ⚋ **0** |
| Line 4 | ⚊ **1** | ⚋ **0** | ⚋ **0** |
| Line 3 | ⚊ **1** | ⚊ **1** | ⚋ **0** |
| Line 2 | ⚊ **1** | ⚊ **1** | ⚋ **0** |
| Line 1 (bottom) | ⚊ **1** | ⚊ **1** | ⚋ **0** |
| Binary | **111111** | **010111** | **000000** |

To get the binary code, read the 1s and 0s from the top of the table downward. For example, ䷀ #1 is all solid lines: 111111. ䷁ #2 is all broken lines: 000000. ䷄ #5 reads 0, 1, 0, 1, 1, 1 from top to bottom, giving 010111 — a mix of solid and broken.

## The rules we found

We found five rules (C1–C5 in [SPECIFICATION.md](SPECIFICATION.md); four are formally independent — C2 is implied by C5), each one eliminating more of the possible arrangements. Rules 1 and 2 are known in prior literature (Rule 1 from I Ching scholarship / [Cook 2006](CITATIONS.md#cook2006); Rule 2 from [Terence & Dennis McKenna](CITATIONS.md#mckenna-mckenna1975)'s *The Invisible Landscape*, 1975); Rules 3–5 are formalized and quantified here. See [CITATIONS.md](CITATIONS.md).

(A sixth "XOR rule" was identified during discovery but later proven mathematically redundant — it follows automatically from Rule 1; see [SOLVE.md](SOLVE.md) Theorem 2. It is therefore not listed below.)

### Rule 1: Every hexagram has a partner

The 64 hexagrams are grouped into 32 consecutive pairs. Each hexagram is paired with the one you get by flipping it upside down. (For the **8** symmetric hexagrams that look the same upside down, the partner is the one with every line toggled instead — they form the four pairs ䷀䷁ ䷚䷛ ䷜䷝ ䷼䷽.)

**What this does:** Cuts the possibilities from 10^89 down to about 10^45. Still enormous, but 44 zeros gone in one step.

Flip (28 pairs, partner highlighted):<br>
䷀䷁ ䷂<mark>**䷃**</mark> ䷄<mark>**䷅**</mark> ䷆<mark>**䷇**</mark> ䷈<mark>**䷉**</mark> ䷊<mark>**䷋**</mark> ䷌<mark>**䷍**</mark> ䷎<mark>**䷏**</mark> ䷐<mark>**䷑**</mark> ䷒<mark>**䷓**</mark> ䷔<mark>**䷕**</mark> ䷖<mark>**䷗**</mark> ䷘<mark>**䷙**</mark> ䷚䷛ ䷜䷝ ䷞<mark>**䷟**</mark> ䷠<mark>**䷡**</mark> ䷢<mark>**䷣**</mark> ䷤<mark>**䷥**</mark> ䷦<mark>**䷧**</mark> ䷨<mark>**䷩**</mark> ䷪<mark>**䷫**</mark> ䷬<mark>**䷭**</mark> ䷮<mark>**䷯**</mark> ䷰<mark>**䷱**</mark> ䷲<mark>**䷳**</mark> ䷴<mark>**䷵**</mark> ䷶<mark>**䷷**</mark> ䷸<mark>**䷹**</mark> ䷺<mark>**䷻**</mark> ䷼䷽ ䷾<mark>**䷿**</mark><br>
Pairs: 3↔4, 5↔6, 7↔8, 9↔10, 11↔12, 13↔14, 15↔16, 17↔18, 19↔20, 21↔22, 23↔24, 25↔26, 31↔32, 33↔34, 35↔36, 37↔38, 39↔40, 41↔42, 43↔44, 45↔46, 47↔48, 49↔50, 51↔52, 53↔54, 55↔56, 57↔58, 59↔60, 63↔64

Inverse (4 pairs, partner highlighted):<br>
䷀<mark>**䷁**</mark> ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚<mark>**䷛**</mark> ䷜<mark>**䷝**</mark> ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼<mark>**䷽**</mark> ䷾䷿<br>
Pairs: 1↔2, 27↔28, 29↔30, 61↔62

### Rule 2: No 5-line jumps

When you move from one hexagram to the next, some number of lines change (1 through 6). This is called the [Hamming distance](https://en.wikipedia.org/wiki/Hamming_distance). In the King Wen sequence, the number 5 never appears — no two consecutive hexagrams differ by exactly 5 lines.

Examples from the King Wen sequence:

| Lines changed | Transition | Example |
|:---:|---|---|
| 1 | ䷳ #52 → ䷴ #53 | `100100` → `110100` |
| 2 | ䷁ #2 → ䷂ #3 | `000000` → `010001` |
| 3 | ䷅ #6 → ䷆ #7 | `111010` → `000010` |
| 4 | ䷂ #3 → ䷃ #4 | `010001` → `100010` |
| **5** | **(never occurs in King Wen)** | |
| 6 | ䷀ #1 → ䷁ #2 | `111111` → `000000` |

The difference wave — each character represents one transition, height proportional to lines changed (1-6):

`█▂▅▅▅▃▂▅▂▅█▂▂▅▂▂█▃▅▃▂▂▂▃▅▂█▂█▃▂▃▅▅▅▂▅█▅▃▂▅▂▃▅▃▂▃▅▅▅▁█▂▂▃▅▃▂▁█▃█`

The tallest blocks (█) are distance 6. The shortest (▁) are distance 1. ▅ is distance 4. The distance-5 block (▆) never appears — that transition never occurs. See [all 63 transitions](#appendix-all-63-transitions) in the appendix.

**What this does:** Eliminates about 96% of the remaining arrangements.

<a id="rule-3"></a>
### Rule 3: Complements stay close — a ceiling, not a target

Every hexagram has a **complement** (its "opposite") — the one where every line is flipped, solid↔broken. In King
Wen, complements sit strikingly near each other: 9 of the 32 complement pairs are directly adjacent, and the
average separation is only 12.1 positions (random arrangements average about 22). Summed over all 64
hexagrams, King Wen's total complement-distance is exactly **776**.

One honest subtlety, learned from the large enumerations: 776 is a **ceiling King Wen sits at, not a
minimum it achieves**. Among the billions of valid orderings, many have their complements even closer —
the minimum seen is 424 at the 100T canonical and 392 at the deeper 560T canonical — and roughly one
in ten (10.11% at the 560T canonical, 1,063,580,364 of 10,525,271,997 records;
9.91% at 100T) ties King Wen at exactly 776.
So the rule we can actually state is "total complement-distance stays at or below 776" —
a bound taken from King Wen's
own value.

*A reference baseline for the "one in ten" figure (exact):* under the bare pair-slot
null — all pair orderings with the pair-0 start, with no other constraint applied and no
enumeration budget — the exact distribution (`verify.py --check-null-g`) gives P(total ≤ 776) = 8.106231%
and a ceiling-tie share P(total = 776 | total ≤ 776) = 7.86%. That null population is not like-for-like
with the enumerated canonical sets (which also enforce the no-5 and difference-wave rules and are
budget-truncated), so the baseline neither confirms nor refutes the ~10% figure. What it shows is that a
null with no transition structure at all already produces a ceiling-tie share close to the observed ~10% —
so the tie fraction should be read as largely generic to the pair-slot geometry, not as King-Wen-specific
structure.

**What this does:** Eliminates orderings whose complements drift farther apart than King Wen's — but leaves
an enormous family, King Wen among them.

Closest complements highlighted (distance 1 — adjacent in the sequence):<br>
<mark>**䷀䷁**</mark> ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ <mark>**䷊䷋**</mark> ䷌䷍ ䷎䷏ <mark>**䷐䷑**</mark> ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ <mark>**䷚䷛**</mark> <mark>**䷜䷝**</mark> ䷞䷟ ䷠䷡ ䷢䷣ ䷤<mark>**䷥**</mark> <mark>**䷦**</mark>䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ <mark>**䷴䷵**</mark> ䷶䷷ ䷸䷹ ䷺䷻ <mark>**䷼䷽**</mark> <mark>**䷾䷿**</mark><br>
Pairs: 1↔2, 11↔12, 17↔18, 27↔28, 29↔30, 38↔39, 53↔54, 61↔62, 63↔64

9 of 32 complement pairs sit directly next to each other. The farthest apart are ䷂ #3 and ䷱ #50 (distance 47) — but the average is only 12.1. See [all 32 complement pairs](#appendix-all-32-complement-pairs-by-distance) in the appendix.

Farthest complements highlighted (䷂ #3 and ䷱ #50, 47 positions apart):<br>
䷀䷁ <mark>**䷂**</mark>䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰<mark>**䷱**</mark> ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pair: 3↔50

### Rule 4: It starts with Heaven and Earth

The sequence begins with the two most extreme hexagrams: all solid lines ䷀ Qian #1, representing Heaven, followed by all broken lines ䷁ Kun #2, representing Earth.

**What this does:** Eliminates another 98%.

<mark>**䷀䷁**</mark> ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿

Pair: 1↔2

### Rule 5: Specific transition counts

The "jumps" between consecutive hexagrams follow a specific recipe — called the [difference wave](https://en.wikipedia.org/wiki/Terence_McKenna#Novelty_theory_and_Timewave_Zero): exactly 2 jumps of size 1, 20 jumps of size 2, 13 jumps of size 3, 19 jumps of size 4, and 9 jumps of size 6. No jumps of size 0 or 5.

**What this does:** After all previous rules, a backtracking enumeration (`solve.c`, 10 trillion nodes partitioned across parallel threads) finds hundreds of millions of valid orderings — an enormous reduction from 10^89, but far more than the "near-unique" result suggested by earlier [Monte Carlo](https://en.wikipedia.org/wiki/Monte_Carlo_method) sampling. Canonical counts (see [CANONICAL_HASHES.md](CANONICAL_HASHES.md)): **706,427,594** at the depth-3 partition, **286,357,503** at depth-2. The count depends on which partition strategy samples the search space; under true exhaustive enumeration both would converge.

### Why there is no Rule 6 or Rule 7

Two further constraints run through [SPECIFICATION.md](SPECIFICATION.md) and the technical reports —
**C6** and **C7** — and they are deliberately not numbered as rules on this page.

They are **boundary constraints**. C6 pins the pairs at pair slots 27 and 28 (hexagram positions
53–56) to King Wen's pairs; C7 does the same at pair slots 25 and 26 (hexagram positions 49–52).
Each locks a four-hexagram window. Crucially, they
were not *discovered* as properties of the sequence the way Rules 1 and 2 were — they were **selected
by search**, as the two boundaries whose pins removed the most non-King-Wen orderings from the
enumerated set. `solve.c` still calls them "legacy adjacency constraints" for that reason.

The sharpest way to see the difference is to ask what each constraint costs to state versus what it
buys. [DESCRIPTION_LENGTH.md](DESCRIPTION_LENGTH.md) prices the whole set in bits: C6 and C7 together
eliminate 21.3 bits' worth of orderings, and cost about 20.6 bits to state (a figure DESCRIPTION_LENGTH.md labels underived — no computation producing it is recorded), since four
pair slots have to be named. **Net: approximately zero.** They are *data-like* — a compressed way of
restating part of the answer, not a rule that explains it. Rule 1 buys far more than it costs, which
is exactly why this page calls it the real finding and does not say the same of these two.

They are nonetheless **logically independent** of Rules 1–5, not implied by them: adding C6 and C7
cuts the Rule 1–5 space by a factor of 2.55×10⁶. (Contrast Rule 2, which genuinely *is* implied — by
Rule 5's histogram — and survives in the solver only as a fast pre-filter.) Independent, then, but
reverse-engineered from King Wen rather than derived from first principles.

The same standard has already been applied to reject a candidate rule. McKenna's "minimize size-1
jumps" observation is a real regularity in the positional form this project measures — every C5-valid ordering has exactly two size-1 jumps, so the count is not the regularity; where they sit is (MCKENNA.md §"McKenna's Rule 2") — and 80.03% of enumerated orderings violate that form, so King Wen sits
in a genuine minority — and it was still **not** promoted, because promoting it would have added a
fourth constraint read off King Wen's own placements. See [MCKENNA.md](MCKENNA.md). C6 and C7 predate
that standard and are kept because the enumeration tooling and the reports depend on them; naming
them here without numbering them is the honest treatment.

### What the rules determine — and what remains open

Canonical enumerations using `solve.c` at the 10T node budget find hundreds of millions of unique orderings satisfying Rules 1-5. At the depth-3 partition (158,364 sub-branches): **706,427,594**. At depth-2 (3,030 sub-branches): **286,357,503**. Both enumerations are partial in the sense that each sub-branch hits its per-sub-branch node budget rather than completing naturally — so the true count under exhaustive enumeration is unknown and likely larger; an unbiased Monte-Carlo estimate (Knuth random-probe) puts the total at ≈1.33×10³⁸ raw (orientation-explicit) orderings; the distinct canonical count, which is what the records count, has no point estimate and lies between 560T's 1.0525×10¹⁰ and 31! ≈ 8.2228×10³³ — see [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md). Only Position 1 (pair 0) is universally locked — the same pair appears in every valid ordering. The remaining 31 positions, as measured in the three tracked analyzer logs of canonical slices (d2 10T, d3 10T, d3 100T), look like this:

| Positions | Distinct pairs observed (d2 10T / d3 10T / d3 100T) | King Wen's pair, share of records (d2 10T / d3 10T / d3 100T) | In these slices |
|-----------|---------------|-------------------|-----------|
| 1 | 1 / 1 / 1 | 100% / 100% / 100% | Fixed by C4's definition |
| 2 | 28 / 28 / 28 | 2.74% / 3.01% / 3.04% | Branch-dependent |
| 3–4 | 31 and 3 / 31 / 31 | 2.10% and 0.02% / 2.85–4.45% / 2.90–4.32% | Open at both d3 scales; King Wen's pair a minority |
| 5–18 | 3–4 / 4–6 / 4–6 | 0.07–11.41% / 0.01–9.14% / 0.01–9.07% | A narrow menu, but King Wen's pair is never the most common one |
| 19–20 | 3 / 4 / 4 | 39.43–39.56% / 21.58–21.97% / 25.43–25.80% | A narrow menu |
| 21 | 12 / 4 / 8 | 41.93% / 23.45% / 28.14% | Moves with partition and budget |
| 22–31 | 14 / 12–14 / 15 | 6.63–15.43% / 7.27–25.60% / 6.99–24.84% | Freest part of the slice |
| 32 | 7 / 7 / 7 | 21.15% / 20.92% / 20.24% | |

**Caveats on these rates:** The shares are computed from a partial, non-uniform sample: budgeted slices, not the valid space. The distinct-pair counts are §[2] and the shares are §[21] of `runs/20260418_10T_d2_fresh/analyze_output.log.gz` (286,357,503 records), `runs/20260418_10T_d3_fresh/analyze_output.log.gz` and `runs/20260419_100T_d3_d128westus3/analyze_output.log.gz` (3,432,399,297 records). A share is the fraction of one slice's records that carry King Wen's pair at that position, so it reflects where that search spent its node budget; it is not a probability over valid orderings. Each search branch was explored to an unknown depth (none completed), so shallower solutions are overrepresented, and a pair count is what the slice reached — a complete enumeration can only add pairs. The rates should be treated as indicative, not definitive. At positions 3–18 King Wen's pair is not the most common pair in any of the three logs; at positions 19–32 it is the most common at a few positions in some logs (for example positions 23, 29 and 31 in all three). The d3 10T column is not measured on the d3 10T canonical this document quotes: `runs/20260418_10T_d3_fresh/analyze_output.log.gz` reads **706,422,987** records, because it analyzes the **deprecated** `f7b8c4fb…` artifact, a pre-resume-fix undercount. The current d3 10T canonical `b85c8871…` holds **706,427,594** (4,607 more), the figure given above and in the numbers-at-a-glance table below. The d3 10T shares and pair counts in the table have not been re-derived on `b85c8871…`; see [CANONICAL_HASHES.md](CANONICAL_HASHES.md) §Deprecated.

Earlier analysis based on a partial sample (438 solutions from a single search branch) claimed 23 of 32 positions were locked and that two adjacency constraints sufficed for uniqueness. The larger enumeration reveals this was an artifact of undersampling. The constraint gradient is real but much more nuanced.

Among 6 billion C3-valid solutions (including orientation variants), only 0.0018% satisfy both legacy adjacency constraints (C6+C7) (attested: the run behind this figure is not named and no command for it is published). Note: this rate mixes orientation variants (~297 per unique ordering) with unique orderings, so the per-ordering rate would differ. These constraints significantly narrow the space, but their sufficiency for uniqueness is **refuted, not open**: TR-4 §4 measured it on 2026-07-02 and found ≈5.21×10³¹ orderings surviving C1–C7. That refutation is a headline result of this project, not an outstanding item.

**What makes King Wen unique among the astronomically many valid orderings is an open question.** The C1–C5 space is estimated at ≈10³⁸ (Knuth random-probe estimate, see [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md)), so King Wen is one of astronomically many valid orderings — and its early appearance during enumeration is a search-setup artifact, not evidence of scarcity (the findings are order-invariant where they are read off King Wen itself; comparisons against an enumerated dataset are traversal-conditioned — [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md) §"Is finding King Wen early … an artifact of our setup?"). It is equally possible that additional mathematical rules exist to be discovered, or that King Wen is simply one choice among many with no further mathematical distinction.

### The millions of roads not taken

The millions of alternative arrangements satisfying Rules 1-5 are not random — they share strong structural similarities with King Wen. The closest non-King-Wen solutions differ by only 2 pair positions — and those distance-2 twins occur at the front (positions 2/3 and 4/5) and middle (positions 22-25) of the sequence as well as the back, at every canonical scale checked (d3 10T, 100T, 560T §[24]). One front twin — KW with the position-2/3 pair blocks interchanged, rec#330177707 — is exactly the 560T record that survives four of the five greedy minimum boundaries (see [BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md)). This means:

- **Position 1 is fixed by C4's definition.** The hexagram 1 / hexagram 2 pair always comes first (the pair choice is classically attested centuries before any enumeration; see the orientation bullet below for what is and is not forced).
- **Position 2 partially constrains positions 3-19, but not deterministically.** Earlier docs claimed "for 16 of 31 branches, positions 3-19 are fully locked" (based on `--prove-cascade`). That result is correct *only within the shift-pattern subspace* (where every position is restricted to KW's pair or the previous pair) — and the canonical analyses show this subspace is a shrinking minority of valid orderings: **2.69% at d2, 0.062% at d3**. In the full canonical datasets, every reachable first-level branch admits multiple distinct pair sequences at positions 3-19; none are uniquely determined. The cascade region is heavily constrained (positions 5-20 carry 0.48-1.85 bits each at d3 10T, well below the 5-bit maximum; positions 3-4 carry 4.5 bits each; §[2] of `runs/20260418_10T_d3_fresh/analyze_output.log.gz`) but not deterministic.
- **Freedom is concentrated in the back half but spread across the cascade too.** The canonical analyses show position 3 has the highest freedom (d3: 4.52 bits, d2: 4.05 bits, 28-31 distinct pairs observed), positions 24-31 carry 3.41-3.54 bits each at d3 (14 distinct pairs; positions 22-23 sit lower, at 1.74 and 3.15 bits), and the "cascade region" (5-20) carries 0.48-1.85 bits each at d3 — heavily constrained but not zero. The traditional [Xugua](https://en.wikipedia.org/wiki/Ten_Wings) commentary explaining why specific hexagrams follow each other in the back half retrospectively rationalizes steps that the enumeration shows were genuine selections among available alternatives, not mathematical necessity.
- **King Wen's complement distance is 776 (mean 12.1)** — small vs random permutations (~22), and low among orderings satisfying every other constraint (C1+C2+C4+C5) — the ledger puts that at ≈12%, and under the bare C1&C4 null the exact tail is 8.1% (`verify.py --check-null-g`). But within the full C1–C5 canonical set, **KW is at the ceiling, not the minimum** — at the 560T canonical (10.5B orderings) **1,063,580,364 (10.11%)** tie with KW at 776 and all are ≤776 (the ceiling); at 100T it is 340M (9.91%). Rule 3 is a ceiling constraint, not a minimization. See §Rule 3.
- **The starting orientation is definitional, not forced.** ䷀ #1 comes before ䷁ #2 **by C4's definition** — our convention, not a classical attestation: the *Xugua* attests that the {Heaven, Earth} pair opens, not the order within it ([SPECIFICATION.md](SPECIFICATION.md) §Constraints). The other constraints do not force it: complementing every hexagram maps any valid arrangement to one opening (0, 63) that still satisfies C1, C2, C3 (unchanged; = 776 only for King Wen's own arrangement), and C5 — machine-checked in [lean/KingWen.lean](../lean/KingWen.lean).
- **Within-pair orientation follows no simple rule, but it is not free.** Which hexagram comes first within each pair follows no consistent single pattern — not yang count, not binary value, not trigram weight. But TR-1 §7 measured the freedom and found it **coupled, not independent**: ≈20.7 bits, not 31, with only 9 of the 31 pairs flippable individually.

## What this means

Five constraints, discoverable through analysis, narrow 10^89 possible arrangements to an estimated **≈1.33×10³⁸ *raw* valid orderings** (raw = orientation-explicit; [TR-4](../reports/TR4_SIZE_OF_THE_SPACE.md), a Knuth random-probe estimate, not a proven cardinality). The enumerated canonical counts (d3: 706M; d2: 286M at the 10T budget) are **budget slices** of that space in a different counting unit, not its size — the same distinction the table at the end of this document already draws. Most of that funnel is elementary rather than surprising: roughly **44 of the ~51 orders of magnitude come from C1 alone** (the pair-structure skeleton, 64! → 32!·2³²), and only about 7 from the constrained measurement (C2–C5). Position 1 is fully determined. The cascade region is heavily constrained (positions 5-20 carry 0.48-1.85 bits each at d3 10T — far below the 5-bit maximum; positions 3-4 carry 4.5 bits each) but not deterministic: every first-level branch admits multiple distinct pair sequences across positions 3-19. Positions 24-31 have substantially more freedom (entropy 3.4-3.5 bits at d3; positions 22-23 are transitional at 1.7 and 3.1 bits). The rules were extracted from King Wen (confirmatory analysis, not independent prediction), but the constraint structure they reveal is genuine.

Someone — or successive generations of practitioners — in ancient China (traditionally [~3,000 years ago](https://en.wikipedia.org/wiki/King_Wen_of_Zhou); the dating of the ordering's fixation is debated) arranged 64 symbols into an ordering that satisfies a set of interlocking mathematical constraints admitting an estimated **≈1.33×10³⁸ valid arrangements** (raw, orientation-explicit) of the 10^89 possible ([SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md)) — a reduction of more than 50 orders of magnitude. That reduction is mostly one elementary step, and it is not in itself evidence of design: roughly **44 of the ~51 orders of magnitude come from C1 alone** (the pair-structure skeleton, 64! → 32!·2³²), and only about 7 from the constrained measurement (C2–C5). On our own estimate the five rules do **not single King Wen out** — it is one member, by construction, of an astronomically large valid set ([SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md)). Within every enumerated dataset, **a handful of boundary constraints** (specifying which pairs must be adjacent at specific positions) then single out King Wen exactly: 4 boundaries at the 10T datasets, **5 boundaries at canonical depth** (100T and 560T — the identical set `{1, 4, 21, 25, 27}` at both, isolating KW among 10.5 billion orderings; see [BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md)); over the full space it does not hold — the identifying minimum there is at least 7, a lower bound from seven witnesses ([BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md) §Limits), and the ~13–20 extrapolation is withdrawn ([TR-4](../reports/TR4_SIZE_OF_THE_SPACE.md) v1.35). **The minimums are proven within the enumerated datasets** — exhaustive 3-subset testing confirms no triple suffices anywhere, and exhaustive 4-subset testing confirms no 4-set suffices at 100T/560T.

**A key partition-scope finding** (2026-04-19): the *specific* boundaries that work are **partition-dependent**. What IS stable across d2 and d3: boundaries **{25, 27}** are mandatory in every working 4-set. What is NOT stable: the other 2 boundaries.

- **d2 10T** (286M): 4 working 4-subsets — `{25, 27} ∪ one-of-{2, 3} ∪ one-of-{21, 22}`.
- **d3 10T** (706M): 8 working 4-subsets — `{25, 27}` plus pairs drawn from `{1..6}` (specifically {1,3}, {1,4}, {2,3}, {2,4}, {2,5}, {3,4}, {3,5}, {3,6}).

**Only {25, 27} can be cited as the stable "mandatory boundaries" result.** The broader phrasing about "one-of-{2,3} ∪ one-of-{21,22}" is a d2-specific statement — at deeper partition sampling, different early-zone boundaries become interchangeable. This is exactly the kind of partition-depth sensitivity the null-model caveat (see [CRITIQUE.md](CRITIQUE.md)) anticipates: structural claims that look specific at one partition may look different at another.

## The numbers at a glance

| Step | Rule | Arrangements remaining |
|------|------|----------------------|
| 0 | All possible orderings | 10^89 |
| 1 | Pair structure | 10^45 |
| 2 | No 5-line jumps | ~4% of step 1 |
| 3 | Complements ceiling (total distance ≤776) | ~0.3% of step 1 |
| 4 | Start with Heaven/Earth | ~0.006% of step 1 (0.00609% [0.00596%, 0.00623%] from 2×10⁶ draws with `solve.py`'s own predicates, seed 20261106; `tests.py` `TestBatchQ1037.test_cx36v_a_step4_rate` repeats the draw at 2×10⁵) |
| 5 | Specific transition counts | **706,427,594** (d3 10T canonical); **286,357,503** (d2 10T canonical) — budgeted 10T slices, not the layer size; the true C1–C5 layer is estimated ≈1.3×10³⁸, see [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md) |
| 6 | 4 boundary constraints (5 at canonical depth) | **1 (King Wen)** — within the enumerated slice; see [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md) |

*Counting units in this table are mixed by construction (legacy presentation; the
numbers themselves are correct). Steps 0–1 count raw orientation-explicit arrangements
(steps 2–4 are fractions of step 1). Step 5's budgeted counts are **orientation-deduplicated canonical
records** — one record per canonical pair-sequence, orientation variants collapsed
([SOLUTIONS_FORMAT.md](SOLUTIONS_FORMAT.md) §Deduplication) — while its ≈1.3×10³⁸ layer estimate is
**raw** (orientation-explicit; the distinct canonical count has no point estimate and lies between
1.0525×10¹⁰ and 31! ≈ 8.2228×10³³ — [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md)), so the two conventions sit in one cell and should not be
divided into each other without converting ([VERIFY.md](VERIFY.md) `--fiber-sweep` is the exact
converter). Note also how the funnel splits across the rows: roughly 44 of the ~51 orders of magnitude
are gone at step 1 (C1 alone), and only about 7 more come from steps 2–5, the constrained measurement.*

## The story continued: what deeper tools found (2026)

The rules above were only the beginning. Three further instruments — a machine-checked theorem prover, a
logic solver that can settle "does any ordering with property X exist?" questions definitively, and a
measurement technique that samples the full space of valid orderings without enumerating it — produced a
second wave of results, each with a full [technical report](../reports/README.md):

- **Every valid ordering has 23 mathematical "twins"** (counted at the record level) — relabelings that the rules cannot tell apart.
  King Wen is not special in this respect: the twins are a property of the rules themselves.
  [[TR-5](../reports/TR5_SYMMETRY.md)]
- **Some "design choices" turn out to be forced.** Eight rules — stating **seven** distinct regularities, since r3 and p1c4 turn out to be the same fact under two scholars' names (TR-1 §3(2)) — that scholars across eight
  centuries attributed to the arranger's intent are mathematical *consequences* of the rules — any
  valid ordering has them, chosen or not. Seven of the eight are asserted in the literature; s1 is this project's rule, an algebraic consequence of Schöter's definitions that his paper does not apply to the King Wen ordering. And every valid ordering has exactly 15 alternations between
  even-balanced and odd-balanced pairs — provably, always.
  [[TR-1](../reports/TR1_EIGHT_CENTURIES_MEASURED.md), [TR-6](../reports/TR6_PARITY_SKELETON.md)]
- **The classical rules contradict each other.** A central result: the four strongest design
  rules proposed in the literature — two by [Steve Moore](CITATIONS.md#moore1989), two traceable through [Larry Schulz](CITATIONS.md#schulz1990-motifs) back to a
  13th-century commentator — **cannot all be satisfied by any C1∩C2∩C4∩C5-valid ordering**. King Wen keeps one of
  them perfectly and misses the other three by two each. That two each is the smallest possible margin is unsupported: TR-2's own evidence file `reports/evidence/f11/f11_runA.out` contains `f11_hist 1 1 0` and `f11_hist 2 1 1`, both componentwise better than King Wen's `2 2 2` with nonzero measured mass. That histogram is not CC-N4-conditioned, so whether any such ordering also satisfies the fourth rule has never been checked. Its famous "irregularities,"
  puzzled over for centuries, are **consistent with** a forced trade-off, and **cannot** be damage to a
  once-perfect-under-all-four original (none could exist). (Whether they instead
  reflect damage to the *three*-rule-perfect precursor that does exist is a separate, open question —
  TR-2's pre-registered two-model comparison initially favored that corruption reading over a
  soft-preference arranger — but those figures are **not calibrated in the pooled
  sense**: the M_tend self-recovery arm FAILED at 68/100 against a frozen bar of 70, so the
  calibration gate vetoed, and the Bayes factor and posterior are **withdrawn as
  claimed results** — retained as the as-computed record only. The question is weighed, not settled,
  and no verdict is asserted. See CORRECTIONS CX-25 and CX-26.)
  [[TR-2](../reports/TR2_THE_RULES_CONFLICT.md)]
- **In information terms, half the sequence is explained** — nearly all of it by the pairing rule, which
  turns out to be mathematically *optimal* among pairing rules of its kind (complement/reversal
  matchings; [Radisic 2026](CITATIONS.md#radisic2026)). The other half is explained by none of the C1–C7 layers; known rules outside them restrict it further
  but are not conditioned on. [[TR-9](../reports/TR9_PRICING_THE_CONSTRAINTS.md)]

Each of these is reported in full: every MEASURED result carries a reproduction command or says at the claim that it has none, and every proof
cited as machine-checked names its certificate or Lean theorem. That is not the same as saying all four
are machine-verifiable, and one of them is not. The bit-ledger above is the suite's most
judgment-dependent result — its accounting conventions are chosen, not derived, which is why TR-9 states
a *range* (about 105–139 bits unexplained) rather than a number and publishes its conventions so a
skeptic can re-price everything under their own. What a machine checks there is the arithmetic under a
stated convention, never the convention.

## An important caveat

Applying the same methodology to random pair-constrained sequences — extract their diff distribution, complement distance, and starting pair, then test for uniqueness — also produces apparent uniqueness in 9 out of 10 cases *(**historical run; artifacts not preserved** — the extraction guarantees target membership; how many other orderings survived is the unrecoverable part — no command, seed, target list or per-target survivor count for it exists anywhere in the project, and no `solve.py` mode reproduces the protocol. Treat the 9-out-of-10 figure as an **unreproduced historical observation, not a measured result**. `solve.py --extraction-null` exists and its **cardinality** tier has run: over 1,000 random C1∩C2 targets, each counted under its own extracted transition multiset, King Wen's admissible set is unremarkable (65th percentile; [TR-9](../reports/TR9_PRICING_THE_CONSTRAINTS.md) §2 population context and Verification Guide carry the command and the raw output). The **uniqueness-rate** tier — the 9-in-10 figure itself — has not been re-run, and 9/10 remains an unreproduced historical observation. Full disclosure and provenance: [SOLVE.md](SOLVE.md) §"is the constraint framework special".)*. **The constraint extraction approach makes almost any sequence appear uniquely determined** — a qualitative conclusion that rests on the reasoning in the next paragraph (Rules 1 and 2 are the genuinely rare part; the extracted properties are not) and does not depend on the 9-out-of-10 count. This means the three properties that test extracts — complement distance, starting pair and transition counts (Rules 3, 4 and 5 above) — are not individually remarkable, for a reason that is deductive rather than statistical: those values are read off the target sequence, so the same extraction applied to a different pair-constrained ordering returns constraints that ordering already satisfies, and the search then narrows around *it* instead. **The mechanism is deductive; the scale is not measured.** Nothing in this project reports, for any population of orderings, what fraction the extraction drives to near-uniqueness, so “almost any” above is an inference from that mechanism plus the unreproduced historical run, not a measured frequency. *(Corrected 2026-09-02, prose batch P54, retraction `RP-944b9b41` — the retired clause stated the effect as a universal over sequences, naming no population, no scope and no measured degree. The `solve.py --extraction-null` mode disclosed at the head of this section is still the outstanding fix; until it lands the frequency is unknown. ⚠ **[Status updated 2026-09-05: the mode landed 2026-09-04 and its cardinality tier has run — see the head of this section; the uniqueness-rate tier that would measure this frequency has not run, so the frequency is still unknown.]** [GUIDE.md](GUIDE.md) retired the same sentence on 2026-09-01 as `INL-b7f79b5`, and that pass reached neither this site nor [SOLVE.md](SOLVE.md) §“is the constraint framework special”, both closed here.)* One part of this can be bounded without any run. Take an ordering uniformly at random from the 7.57×10⁴¹ that satisfy Rules 1, 2 and 4, read off its transition counts and its complement distance, and count the orderings satisfying Rules 1, 2 and 4 that have the same transition counts and a complement distance no larger. There are at most 52,360 possible sets of transition counts, and among the orderings that share one, at most N can have a count of N or fewer. So at most 52,360 × N of the orderings do: fewer than 1 in 10³¹ for N = one million, and fewer than 1 in 10⁷ for N = 10³⁰. Counted exactly, then, the extraction almost never leaves such a target nearly alone. This is an upper bound from counting, not a measurement: the exact frequency is still unknown, and the bound does not give the count for any one target. The bound alone also cannot determine how often the historical 50,000-sample search finds no other survivor, which is what that run reported. That depends on how the search draws its samples, and that protocol cannot be recovered. A search that finds no other survivor has not shown that none exists. So “appear uniquely determined” in this section means appear so to a bounded search. The reasoning in this section shows only that a target satisfies the properties read off it. It does not show that few other orderings do, or that a bounded search finds none. So “almost any” does not rest on that reasoning, as the sentences above say it does, and that step is withdrawn. Its only support is the unreproduced historical run. What stands is that a target always satisfies the properties read off it, so finding it among the survivors is no evidence that it is special. That alone does not show whether a property read off a target is rare or common among orderings. The derivation and its scope are in [SOLVE.md](SOLVE.md) §“is the constraint framework special”.

What IS genuinely special about King Wen is **Rules 1 and 2**: the perfect pair structure and the no-5-line-transition property. Only ~4% of pair-constrained orderings avoid 5-line transitions (ROAE's 10^9-sample pair-constrained null gives 4.29% precisely). The pair structure itself is vanishingly unlikely by chance — a random 64-permutation has probability ~10^-44 of satisfying it. Both observations are **prior knowledge** — Rule 1 is classical (*Yi Zhuan* commentary, Cook 2006) and Rule 2 is from McKenna & McKenna 1975 (*The Invisible Landscape*). ROAE's contribution is **independent computational verification** at scale, plus **null-model testing** across seven structured permutation families. Across the six **unconditional** families (2,760,021,104 permutations tested) no member satisfies even C1, so none reaches C1+C2+C3; under the seventh, **pair-constrained** family C1 holds by construction and the measured joint rate is ≈**0.305%**, so King Wen is *not* unique there. The joint rate given C1 is **0.305832%** over 10⁹ draws (about 3.06 million of 10⁹ pair-constrained orderings satisfy all three), reproduced at **0.30478%** over 10⁷ by an independently written sampler (`python3 scripts/c2c3_joint_null.py` → `P(C2^C3|C1) = 0.30478%`, +16.7σ over the 0.27569% independence product). See [CITATIONS.md](CITATIONS.md) and [CRITIQUE.md](CRITIQUE.md) §Missing analyses.

## What we can and cannot say

The analysis shows the King Wen sequence satisfies a set of interlocking mathematical constraints. It cannot show whether whoever arranged it understood those constraints explicitly or arrived at them through centuries of refinement. A simple practice — "pair each hexagram with its mirror, keep complements nearby, avoid jarring transitions" — applied consistently over generations could produce the same result as deliberate mathematical design. The sequence is the same either way; only the history differs, and the history is outside the reach of computation.

## Impact and scientific implications

ROAE's contribution to the study of the King Wen sequence — distinct from what was previously known — is primarily about **quantifying** how specific and KW-distinctive the combined constraint system is, and about **reproducibility** of that quantification.

**What was already known** ([CITATIONS.md](CITATIONS.md)):

- The pair structure (Rule 1) is ancient, discussed in *Yi Zhuan* commentary (traditionally dated 5th–3rd c. BCE, though modern dating is later), formalized in modern combinatorial terms in **[Cook 2006](CITATIONS.md#cook2006)** (*Classical Chinese Combinatorics*).
- The no-5-line-transition property (our Rule 2 = C2) is documented in **[McKenna & McKenna 1975](CITATIONS.md#mckenna-mckenna1975)** (*The Invisible Landscape*, Chapter 9 "Order in the I Ching and Order in the World"). In the same chapter McKenna also identifies two additional design rules: a secondary "minimize transitions of value 1 except where doing so would force a value 5" rule and a "three to one ratio of even to odd transitions" rule. The 3:1 ratio is exact only on the **circular** reading — 48 even to 16 odd over 64 transitions, counting the wrap-around KW#64 → KW#1 — and there it follows from C4+C5 by the Theorem in [SPECIFICATION.md](SPECIFICATION.md), so it is not a separate constraint. Over the 63 linear transitions this page charts it is 48 : 15. "Follows from" is relative to C5, which is King Wen's own difference multiset ([CIRCULAR_KING_WEN.md](CIRCULAR_KING_WEN.md)). The value-1 rule was empirically measured (`solve --verify-rule2`) and found to be a real KW-specific regularity: **80.03% of C1–C5 records violate it** at the d3 560T canonical (2026-06-15, `9a968fa2…`, 10,525,271,997 records — KW is in the 19.97% minority that obeys it). It was NOT promoted to a formal C-rule, because it would be reverse-engineered from KW's specific value-1 placements; see [MCKENNA.md](MCKENNA.md) for the full peer-review-defensibility analysis.
- **Statistical properties of King Wen vs random permutations** are documented in **[Chan 2026](CITATIONS.md#chan2026)** (arXiv:2604.09234) — Monte Carlo permutation analysis against 100,000 random baselines, reporting KW's higher-than-random mean Hamming distance (3.35 at 98.2nd percentile), negative lag-1 autocorrelation of Hamming distances (3.7th percentile), within-pair vs between-pair distance asymmetry (99.2nd percentile), yang-balanced groups of four (99.8th percentile), and surprise-distribution variance. Chan's research predates ROAE; where ROAE's findings overlap with Chan's (specifically: the mean-Hamming, lag-1 autocorrelation, and within/between-pair asymmetry observations) Chan's prior art is acknowledged.

**What ROAE adds:**

1. **Enumeration at scale, exact at its budget.** Under the conjoined **C1–C5** constraint system, ROAE's deepest published canonical counts **10,525,271,997** distinct orderings at a 560 trillion-node partial enumeration (d3 560T; sha `9a968fa2…` — see [CANONICAL_HASHES.md](CANONICAL_HASHES.md)); the 10T d3 canonical (**706,427,594**, `b85c8871…`) remains a smaller-scale reference anchor. Each count is exact at its budget and reproducible byte-identically within the tested toolchain class (the region variation is the 10T campaign's; both 560T derivations ran in one region, TR-3 §"What is demonstrated") — and, to our knowledge, enumeration at this scale had not previously been carried out, only estimated or approximated; corrections welcome.

2. **Seven-family null-model framework.** Measures how other structured permutation families compare to KW's structural properties. Main finding: zero of 2,760,021,104 permutations across six unconditional families satisfy C1 (consistent with the theoretical rate of ~10⁻⁴⁴ for random permutations). For the de Bruijn and Gray code families, 0% is also proved analytically, not just observed. To our knowledge this is the first systematic null-model test of this scope for the KW structural constraints; corrections welcome.

3. **C1 does most of the structural work.** A 10⁹-sample pair-constrained null (C1 guaranteed by construction) shows that given C1, the conditional C2 hit rate jumps from 0.18% (random) to 4.29% (a ~24× multiplier; the precise ratio is computed from the unrounded bases, 23.5×, and does not reproduce from the two rounded figures shown), and C3 from 0.003% to 6.42% (a ~2,100–2,300× multiplier; the precise 2,264× is computed from the unrounded bases and does not reproduce from the rounded figures shown; the C3|C1 rate is exact — 6.4211367496%, `verify.py --check-null-g --unpinned`, MC-consistent). This quantifies what was previously intuitive: the pair structure is doing the heavy lifting; C2 and C3 are relatively modest additional filters.

4. **C3 (complement-distance ceiling of 776) as a specifically quantified constraint.** Believed ROAE-original; if prior work exists, please see [CITATIONS.md](CITATIONS.md).

5. **Mawangdui and [Jing Fang](CITATIONS.md#jingfang) 8 Palaces comparison.** Of four tested comparison orderings (Fu Xi, King Wen, Mawangdui, Jing Fang), **King Wen and Jing Fang's 8 Palaces (arrangement traditionally attributed to Jing Fang, 77–37 BCE; scored as linearized in [Nielsen 2003](CITATIONS.md#nielsen2003)'s printed palace order) satisfy C2** (zero 5-line transitions) despite Jing Fang failing C1 and C3. The authentic **Mawangdui silk-text ordering (168 BCE) does not**: it has exactly one 5-line transition, at the octet seam where its trigram-block construction resets (#48 Jing → #51 Zhen). The Mawangdui array follows [Shaughnessy 2022](CITATIONS.md#shaughnessy2022), Table 11.2.

6. **Latin-square C2-rate decomposition.** The 8! × 8! Latin-square row × column traversal family has a surprisingly high C2 rate (57.96%). ROAE provides an analytic decomposition that reproduces this rate exactly from first principles: only 7 of 63 transitions in a Latin-square traversal can be 5-line, and the rate is controlled by the row-permutation's Hamming profile (Hamiltonian path in the 3-cube) combined with the column-permutation's first-last XOR. See [CRITIQUE.md §Latin-square C2-rate decomposition](CRITIQUE.md).

7. **Partition Invariance theorem.** A formal guarantee ([PARTITION_INVARIANCE.md](PARTITION_INVARIANCE.md)) (abstract merge model; the implementation bridges B1–B4 are assumed, [lean/README](../lean/README.md) §"Tier 3") that the canonical solutions.bin sha256 is byte-identical across any choice of hardware, thread count, region, merge algorithm, or enumeration path — for fixed solver + input parameters. Cross-validated across the "4 corners": {Zen 4 64-core in one region, Zen 5 128-core in a second region} × {external merge, in-memory heap-sort}.

**Open questions this work surfaces:** see [CRITIQUE.md §Open questions](CRITIQUE.md). In brief: Costas arrays at order 64 are closed, negatively — they exist (Golomb G₃ at q = 67), and C1 excludes every one of them in two lines (see [CRITIQUE.md](CRITIQUE.md) §"Missing analyses"), so no published order-64 Costas array can satisfy C1+C2+C3; Latin-square's 57.96% C2 rate invites parallel analysis of whether KW's own adjacency geometry has an analogous within/between decomposition.

For full technical details, methodology, and reproducible commands, see [SOLVE.md](SOLVE.md) and [CITATIONS.md](CITATIONS.md).

<a id="appendix-all-32-complement-pairs-by-distance"></a>
## Appendix: All 32 complement pairs by distance

Visualization of [Rule 3 (Complements stay close)](#rule-3). Each line shows the King Wen sequence with one complement pair highlighted. Sorted from closest (distance 1 — adjacent) to farthest (distance 47). The mean across all 32 pairs is 12.1.

Close complement pairs (distance 1-7) are always in the same half of the sequence. Far complement pairs (distance 19+) always cross the midpoint. No exceptions. (Note: some distance groups show highlights on both sides — e.g., distance 6 has four pairs, two in the first half and two in the second. Each individual pair stays in its own half.)

Complementation maps King Wen pairs to King Wen pairs: if A and reverse(A) form a pair, then complement(A) and complement(reverse(A)) also form a pair. Eight of the 32 pairs are their own complement pair (distance 1). The other 24 fall into 12 couples. In 7 couples the complement pair sits in the same order, so both members point at the same distance, which gives the groups of two (e.g., 5↔35 AND 6↔36). In 5 couples it sits in reverse order, so the two members point at distances one apart on either side of the pair's spacing (e.g., 3↔50 at 47 and 4↔49 at 45). One of those, 38↔39, lands at distance 1, which is why distance 1 holds nine pairs.

Distance 1 (9 pairs):<br>
<mark>**䷀䷁**</mark> ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ <mark>**䷊䷋**</mark> ䷌䷍ ䷎䷏ <mark>**䷐䷑**</mark> ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ <mark>**䷚䷛**</mark> <mark>**䷜䷝**</mark> ䷞䷟ ䷠䷡ ䷢䷣ ䷤<mark>**䷥**</mark> <mark>**䷦**</mark>䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ <mark>**䷴䷵**</mark> ䷶䷷ ䷸䷹ ䷺䷻ <mark>**䷼䷽**</mark> <mark>**䷾䷿**</mark><br>
Pairs: 1↔2, 11↔12, 17↔18, 27↔28, 29↔30, 38↔39, 53↔54, 61↔62, 63↔64

Distance 3 (1 pair):<br>
䷀䷁ ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ <mark>**䷤**</mark>䷥ ䷦<mark>**䷧**</mark> ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pair: 37↔40

Distance 4 (2 pairs):<br>
䷀䷁ ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ <mark>**䷶䷷**</mark> ䷸䷹ <mark>**䷺䷻**</mark> ䷼䷽ ䷾䷿<br>
Pairs: 55↔59, 56↔60

Distance 5 (1 pair):<br>
䷀䷁ ䷂䷃ ䷄䷅ ䷆䷇ ䷈<mark>**䷉**</mark> ䷊䷋ ䷌䷍ <mark>**䷎**</mark>䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pair: 10↔15

Distance 6 (4 pairs):<br>
䷀䷁ ䷂䷃ ䷄䷅ <mark>**䷆䷇**</mark> ䷈䷉ ䷊䷋ <mark>**䷌䷍**</mark> ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ <mark>**䷲䷳**</mark> ䷴䷵ ䷶䷷ <mark>**䷸䷹**</mark> ䷺䷻ ䷼䷽ ䷾䷿<br>
Pairs: 7↔13, 8↔14, 51↔57, 52↔58

Distance 7 (1 pair):<br>
䷀䷁ ䷂䷃ ䷄䷅ ䷆䷇ <mark>**䷈**</mark>䷉ ䷊䷋ ䷌䷍ ䷎<mark>**䷏**</mark> ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pair: 9↔16

Distance 10 (2 pairs):<br>
䷀䷁ ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ <mark>**䷞䷟**</mark> ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ <mark>**䷨䷩**</mark> ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pairs: 31↔41, 32↔42

Distance 14 (2 pairs):<br>
䷀䷁ ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ <mark>**䷒䷓**</mark> ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ <mark>**䷠䷡**</mark> ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pairs: 19↔33, 20↔34

Distance 19 (1 pair):<br>
䷀䷁ ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘<mark>**䷙**</mark> ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ <mark>**䷬**</mark>䷭ ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pair: 26↔45

Distance 20 (2 pairs):<br>
䷀䷁ ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ <mark>**䷖䷗**</mark> ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ <mark>**䷪䷫**</mark> ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pairs: 23↔43, 24↔44

Distance 21 (1 pair):<br>
䷀䷁ ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ <mark>**䷘**</mark>䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬<mark>**䷭**</mark> ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pair: 25↔46

Distance 25 (1 pair):<br>
䷀䷁ ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔<mark>**䷕**</mark> ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ <mark>**䷮**</mark>䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pair: 22↔47

Distance 27 (1 pair):<br>
䷀䷁ ䷂䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ <mark>**䷔**</mark>䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮<mark>**䷯**</mark> ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pair: 21↔48

Distance 30 (2 pairs):<br>
䷀䷁ ䷂䷃ <mark>**䷄䷅**</mark> ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ <mark>**䷢䷣**</mark> ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pairs: 5↔35, 6↔36

Distance 45 (1 pair):<br>
䷀䷁ ䷂<mark>**䷃**</mark> ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ <mark>**䷰**</mark>䷱ ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pair: 4↔49

Distance 47 (1 pair):<br>
䷀䷁ <mark>**䷂**</mark>䷃ ䷄䷅ ䷆䷇ ䷈䷉ ䷊䷋ ䷌䷍ ䷎䷏ ䷐䷑ ䷒䷓ ䷔䷕ ䷖䷗ ䷘䷙ ䷚䷛ ䷜䷝ ䷞䷟ ䷠䷡ ䷢䷣ ䷤䷥ ䷦䷧ ䷨䷩ ䷪䷫ ䷬䷭ ䷮䷯ ䷰<mark>**䷱**</mark> ䷲䷳ ䷴䷵ ䷶䷷ ䷸䷹ ䷺䷻ ䷼䷽ ䷾䷿<br>
Pair: 3↔50

<a id="appendix-all-63-transitions"></a>
## Appendix: All 63 transitions in the King Wen sequence

Every consecutive hexagram transition, showing the number of lines that change
([Hamming distance](https://en.wikipedia.org/wiki/Hamming_distance)).
A distance of 5 never occurs — this is [Rule 2](#rule-2-no-5-line-jumps).

The difference wave as a sparkline (each character = one transition, height = lines changed):

`█▂▅▅▅▃▂▅▂▅█▂▂▅▂▂█▃▅▃▂▂▂▃▅▂█▂█▃▂▃▅▅▅▂▅█▅▃▂▅▂▃▅▃▂▃▅▅▅▁█▂▂▃▅▃▂▁█▃█`

**The difference wave** — the sequence of Hamming distances read left to right:

`6 2 4 4 4 3 2 4 2 4 6 2 2 4 2 2 6 3 4 3 2 2 2 3 4 2 6 2 6 3 2 3 4 4 4 2 4 6 4 3 2 4 2 3 4 3 2 3 4 4 4 1 6 2 2 3 4 3 2 1 6 3 6`

**Transition counts:** 1: 2, 2: 20, 3: 13, 4: 19, **5: 0 (never)**, 6: 9

| # | From | To | Distance |
|--:|------|-----|:--------:|
| 1 | ䷀ #1 | ䷁ #2 | 6 |
| 2 | ䷁ #2 | ䷂ #3 | 2 |
| 3 | ䷂ #3 | ䷃ #4 | 4 |
| 4 | ䷃ #4 | ䷄ #5 | 4 |
| 5 | ䷄ #5 | ䷅ #6 | 4 |
| 6 | ䷅ #6 | ䷆ #7 | 3 |
| 7 | ䷆ #7 | ䷇ #8 | 2 |
| 8 | ䷇ #8 | ䷈ #9 | 4 |
| 9 | ䷈ #9 | ䷉ #10 | 2 |
| 10 | ䷉ #10 | ䷊ #11 | 4 |
| 11 | ䷊ #11 | ䷋ #12 | 6 |
| 12 | ䷋ #12 | ䷌ #13 | 2 |
| 13 | ䷌ #13 | ䷍ #14 | 2 |
| 14 | ䷍ #14 | ䷎ #15 | 4 |
| 15 | ䷎ #15 | ䷏ #16 | 2 |
| 16 | ䷏ #16 | ䷐ #17 | 2 |
| 17 | ䷐ #17 | ䷑ #18 | 6 |
| 18 | ䷑ #18 | ䷒ #19 | 3 |
| 19 | ䷒ #19 | ䷓ #20 | 4 |
| 20 | ䷓ #20 | ䷔ #21 | 3 |
| 21 | ䷔ #21 | ䷕ #22 | 2 |
| 22 | ䷕ #22 | ䷖ #23 | 2 |
| 23 | ䷖ #23 | ䷗ #24 | 2 |
| 24 | ䷗ #24 | ䷘ #25 | 3 |
| 25 | ䷘ #25 | ䷙ #26 | 4 |
| 26 | ䷙ #26 | ䷚ #27 | 2 |
| 27 | ䷚ #27 | ䷛ #28 | 6 |
| 28 | ䷛ #28 | ䷜ #29 | 2 |
| 29 | ䷜ #29 | ䷝ #30 | 6 |
| 30 | ䷝ #30 | ䷞ #31 | 3 |
| 31 | ䷞ #31 | ䷟ #32 | 2 |
| 32 | ䷟ #32 | ䷠ #33 | 3 |
| 33 | ䷠ #33 | ䷡ #34 | 4 |
| 34 | ䷡ #34 | ䷢ #35 | 4 |
| 35 | ䷢ #35 | ䷣ #36 | 4 |
| 36 | ䷣ #36 | ䷤ #37 | 2 |
| 37 | ䷤ #37 | ䷥ #38 | 4 |
| 38 | ䷥ #38 | ䷦ #39 | 6 |
| 39 | ䷦ #39 | ䷧ #40 | 4 |
| 40 | ䷧ #40 | ䷨ #41 | 3 |
| 41 | ䷨ #41 | ䷩ #42 | 2 |
| 42 | ䷩ #42 | ䷪ #43 | 4 |
| 43 | ䷪ #43 | ䷫ #44 | 2 |
| 44 | ䷫ #44 | ䷬ #45 | 3 |
| 45 | ䷬ #45 | ䷭ #46 | 4 |
| 46 | ䷭ #46 | ䷮ #47 | 3 |
| 47 | ䷮ #47 | ䷯ #48 | 2 |
| 48 | ䷯ #48 | ䷰ #49 | 3 |
| 49 | ䷰ #49 | ䷱ #50 | 4 |
| 50 | ䷱ #50 | ䷲ #51 | 4 |
| 51 | ䷲ #51 | ䷳ #52 | 4 |
| 52 | ䷳ #52 | ䷴ #53 | 1 |
| 53 | ䷴ #53 | ䷵ #54 | 6 |
| 54 | ䷵ #54 | ䷶ #55 | 2 |
| 55 | ䷶ #55 | ䷷ #56 | 2 |
| 56 | ䷷ #56 | ䷸ #57 | 3 |
| 57 | ䷸ #57 | ䷹ #58 | 4 |
| 58 | ䷹ #58 | ䷺ #59 | 3 |
| 59 | ䷺ #59 | ䷻ #60 | 2 |
| 60 | ䷻ #60 | ䷼ #61 | 1 |
| 61 | ䷼ #61 | ䷽ #62 | 6 |
| 62 | ䷽ #62 | ䷾ #63 | 3 |
| 63 | ䷾ #63 | ䷿ #64 | 6 |

---

*Corrections to this page are recorded in [CORRECTIONS.md](CORRECTIONS.md); entries CX-37H-I and CX-37H-K list them site by site. The page's edit history is the git log of this file.* *Entry CX-37H-R records the sentences added at the end of §“An important caveat”.*
