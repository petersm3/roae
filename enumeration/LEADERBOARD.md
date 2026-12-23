# Enumeration Leaderboard

> Canonical sha256 hashes, record counts, and reproducibility parameters are listed in [`CANONICAL_HASHES.md`](../documentation/CANONICAL_HASHES.md). The deepest published partial enumeration is the **d3 560T canonical** (established 2026-06-08): **10,525,271,997 orderings** (`9a968fa2…`, current main lineage at git `2b01b15`). **As of 2026-06-30 the 560T canonical is CANONICAL-verified** — it was SUSPECT from 2026-06-21 (a proven eviction-resume determinism bug + 5 Spot evictions on the pre-fix solver), but a from-scratch re-run on the fixed solver reproduced `9a968fa2` byte-for-byte (identical sha and 10,525,271,997-record count, across 7 fresh evictions that all resumed cleanly), so the original run was complete and the count above stands. See [CANONICAL_HASHES.md](../documentation/CANONICAL_HASHES.md) §d3 560T. The d3 100T canonical at 3,432,399,297 orderings (`915abf30…`) is the next-deepest and remains an active reference anchor for cross-scale stability checks. The v2 100T row (3,663,580,914 orderings, `cc4a5377…`, +6.74 % over v1 100T) is frozen as historical record — see CANONICAL_HASHES.md §"Historical (frozen lineages)". The d3 10T and d2 10T canonicals remain at fully-validated reference counts and serve as drift-detection anchors at smaller scales. Older figures (742M hash-bug, 31.6M filename-collision bug) appear only as historical context. The difference between d2 and d3 counts is a partition-strategy effect, not a constraint difference. The 100T : 10T ratio of 4.86× (v1) and the **560T : 100T ratio of 3.07×** (v1, current main) both reflect diminishing returns in the search tree (linear node budget yields sublinear new-orderings) — the 3-point fit across 11.2 T → 100 T → 560 T gives an empirical power-law exponent α ≈ 0.67 (3-point log-log fit; pairwise legs 0.69 and 0.65). The 2026-06-14 three-point per-cell analysis confirms the trajectory is **strictly nested** — 11.2T ⊆ 100T ⊆ 560T with **0 monotonicity violations** under pair-identity keying (records 759,608,573 → 3,432,399,297 → 10,525,271,997; pair-identity cells yielding 9,799 → 10,062 → 10,618) — and that growth is **deepening of existing productive cells, not new regions** (cells first appearing at a larger scale contribute only ~0.2% then ~0.5% of that scale's records). Every sampled sub-branch remains **BUDGETED (none EXHAUSTED)** at 560T, so the budgeted enumeration cannot state an exact total — but an unbiased Monte-Carlo estimate (Knuth random-probe, validated <1%) puts the total at **≈10³⁸** (≈3×10³⁷ distinct-canonical), so even 560T's 10.5 B is ≈1 part in 10²⁷ of the space and exhaustion is infeasible at any budget (see [`SEARCH_SPACE_SIZE.md`](../documentation/SEARCH_SPACE_SIZE.md)). ⚠ **[TWO FIGURES WITHDRAWN 2026-08-24, both in the sentence just above. (1) The ≈3×10³⁷ distinct-canonical figure is WITHDRAWN — it exceeds its own 31! ≈ 8.2228×10³³ ceiling by ~4,013×; the ≈10³⁸ raw total is not affected. (2) The distinct-vs-distinct pairing behind "≈1 part in 10²⁷" is WITHDRAWN; stated raw-against-raw it is ≈1 part in 3.03×10²⁷. See documentation/CORRECTIONS.md]** ⚠ **[BOUND, NOT EQUALITY — 2026-09-02, prose lane, propagating TR-4 v1.24: the numerator 43,876,464,466 counts per-sub-branch canonical keys, a lower bound on raw oriented leaves (CORRECTIONS.md 2026-08-28), so the coverage is **at least** 1 part in 3.03×10²⁷, not ≈; the infeasibility conclusion is unaffected.]** Each canonical scale is a reproducible *slice* at a fixed budget. A 1120T extension would have been a discriminating test of the asymptote; it is **not planned** (2026-08-01), so **560T is the deepest canonical this project will publish**. (Orientation-specific keying shows spurious "violations" — an artifact of orientation-collapse dedup, not real non-monotonicity.)
>
> **C3 below the ceiling, from the 100T [`--c3-min`](../documentation/SOLVE_C_CLI.md#--c3-min) analysis (2026-04-20; 560T 2026-06-11):** C3 is defined as C3 ≤ 776, and 776 is King Wen's own value ([SPECIFICATION.md](../documentation/SPECIFICATION.md) §C3), so no C1–C5 record can lie above King Wen: KW's top C3 position holds by the rule's definition, not by measurement. What was measured is the spread below the ceiling. At 100T: minimum complement distance = **424** (221 records); 3,092,219,648 of the 3,432,399,297 records (90.09 %) lie strictly below 776, and 340,179,649 (9.91 %) tie KW at 776 ([`c3_min_output.log`](../runs/20260419_100T_d3_d128westus3/c3_min_output.log)). At 560T (3.07× the scale) the minimum is 392 and 10.11 % of records tie at 776 (cited from [PROJECT_OVERVIEW.md](../documentation/PROJECT_OVERVIEW.md) §"100T d3 canonical results"; the 560T `--c3-min` log is not committed). The simple axiom "minimize C3" does not derive KW: it picks the 221 records at 424, not KW at 776 — a negative result for Open Question #7 Phase A at both scales. ⚠ *(Reworded 2026-11-14, CX-37C-Z: this banner was headed "Novel finding from 100T [`--c3-min`] analysis (2026-04-20; 560T re-affirmed 2026-06-11)" and said that at 560T "KW's position at the C3 = 776 *ceiling* is reaffirmed". Both treated a position that holds by the rule's definition as a finding. The old text is quoted in full in [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-37C-Z.)*
>
> **Boundary minimum at three budgets (2026-04-20 100T baseline; updated 2026-06-11 with the 560T [`--analyze`](../documentation/SOLVE_C_CLI.md#--analyze) run; corrected 2026-07-04):** at three budgets the **greedy boundary minimum was 4, 5 and 5 (10T, 100T, 560T)**. At d2 10T and d3 10T, 4-boundary subsets uniquely identify KW. At d3 100T, NO 4-subset worked; greedy-optimal was a 5-set **{1, 4, 21, 25, 27}**. At d3 560T (current deepest), **the greedy minimum stays 5 with the identical set {4, 27, 25, 21, 1}** (boundary 4 alone eliminates 99.999% of non-KW; 27 → 481 survivors; 25 → 14; 21 → 1; boundary 1 eliminates the last impostor, rec#330177707 — KW with the position-2/3 pair blocks swapped). The working-4-subset count (§[8]) drops to **0** at 560T, vs 4 at 742M and 8 at 11.2T — at canonical depth no 4-tuple of boundaries jointly reduces survivors to ≤ 1, consistent with the greedy minimum of 5. *(Cross-era caveats, added 2026-07-04: the "8" is log-verified at d3 10T, and the 11.2T attribution awaits confirmation from the archived 11.2T analyze log; the 742M "4" was computed under the pre-format-v1 "survivors ≤ 4" convention — 4 orientation variants per ordering — vs the canonical-era "≤ 1", so the series is directionally sound but not convention-identical.)* *(The 2026-06-11 version of this note reported "drops back to 4 at 560T, non-monotone" — a survivor-counting error that stopped at 1 remaining non-KW survivor instead of 0; see [BOUNDARY_MINIMUM.md](../documentation/BOUNDARY_MINIMUM.md).)* Boundaries {25, 27} remain in the greedy minimum across every partition tested. §[9] result: `{25, 27}` is one of the ten lowest-OVERLAP boundary pairs (ratio 0.007, 560T; that analyze log is not tracked): the records that keep King Wen's pairs at boundary 25 rarely also keep them at boundary 27, so the two act as complementary filters — which is why both sit in the greedy-ordered minimum set. ⚠ **[CORRECTED 2026-09-25 — this called `{25, 27}` one of the most informationally independent boundary pairs (the original joined those two words with a hyphen) and said that explained why they keep appearing. §[9]'s ratio is joint(b1, b2) / min(single(b1), single(b2)) over the records that match King Wen at each boundary (`solve.c` §[9] "Boundary redundancy"). That is an overlap coefficient, not an independence measure: for independent events it equals the LARGER of the two single rates. The 0.007 was not re-measured; the tracked 100T log (`runs/20260419_100T_d3_d128westus3/analyze_output.log.gz`) gives `b=25, b'=27  joint=198676  min_single=23257842  ratio=0.009`, the highest of that run's ten lowest-overlap pairs. Same defect as the CRITIQUE.md line corrected by CX-131.]** §[10] top pairwise MI at 560T: pos 12 ↔ 13 = 1.3417 bits (cascade-region 11–20 dominates the top-10). §[18] boundary 4 alone yields 45.14 bits of conditional-entropy information gain against a 77.81-bit baseline that is the SUM of per-position marginal entropies. ⚠ **`77.81` is a SUM OF PER-POSITION MARGINALS — `sum_p H(pair at p)`, as `solve.c:46618-46619` states — NOT a total or joint entropy.** The joint entropy over these records is bounded by log₂(10,525,271,997) = **33.29 bits**, so 77.81 exceeds its own ceiling by 2.34× and boundary 4's 45.14 exceeds it by 1.36×. The numbers are correct; the earlier wording called it a *total*, and called boundary 4's share more than half of one — both describing a quantity this is not. Corrected 2026-09-07. See [PROJECT_OVERVIEW.md](../documentation/PROJECT_OVERVIEW.md) §"560T canonical results" + [HISTORY.md](../documentation/HISTORY.md) "June 10-11, 2026" entry for further 560T findings; the 560T run printed headings for [1] through [14] and [16] through [28], skipped [14] after it started and did not run [15]. ⚠ *(Reworded 2026-11-19, CX-37G-L: this banner was headed "Second novel finding" and said the "boundary-minimum is monotone non-decreasing in scale: 4 → 5 → 5 across 10T → 100T → 560T". Three budgets are three measurements, not a rule about scale, and no prior-art survey stood behind "novel". The numbers are unchanged; the old opening is quoted in [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-37G-L.)* ⚠ *(Added 2026-12-14, CX-37H-P: the 560T analyze log that this paragraph calls not tracked is now tracked, with three redactions, at [`runs/20260608_560T_9a968fa2/analyze_v3_560T.log`](../runs/20260608_560T_9a968fa2/analyze_v3_560T.log); its line 259 prints `ratio=0.007` for boundaries 25 and 27.)*
>
> **Single-branch deep-walk pilot (2026-04-29):** `22_0_30_1_20_0` at d3 100T per-task-cap = 40 G:
> **664,086,250 canonical orderings** in this *single* depth-3 sub-branch (sha `52c8d308257d3b75041d0743b4b02a37360fe6567fec7c1c07ed49d8d22a29b9`, 20.0 GB). Distinct from the d3 100T full-canonical (`915abf30…`, 3.43 B across all 158,364 branches) — this is *one* branch with a higher per-cell budget. The 100T canonical's per-branch budget reported `22_0_30_1_20_0` as a "yield-16 laggard"; this pilot with 100T concentrated on the single branch found ~50,000,000× more solutions, demonstrating the canonical's per-branch yield labels are scope-bounded by per-branch budget rather than branch yield. 0 of 2,380 walked (p4, o4, p5, o5) cells naturally exhausted under the 40 G per-cell cap. See HISTORY.md §April 28-29 for full details. ⚠ *(Note 2026-11-01: from this paragraph's own operands, 664,086,250 × 32 bytes is 21.25 GB (19.79 GiB) of logical record payload, and 664,086,250 / 16 is ≈4.2 × 10⁷, so "~50,000,000×" overstates the multiplier by about a fifth. Codex F07-009#21; CX-35X-I.)*
>
> **5.6T regression-test verification (2026-04-30):** the [`--double-regression-test`](../documentation/SOLVE_C_CLI.md#--double-regression-test) mode produced sha **`c34390c00a2a871d78f49dd419779c0f649ed8271387c424ac4d36e0f3910dbd`** (467,483,137 canonical orderings, 14.96 GB) across 4 verification paths: full-enum layer 1, full-enum layer 2 (deterministic re-run), `--merge-layers` of both full-enum layers, AND `--merge-layers` of 56 first-level `--branch p1 o1` reconstruction layers. All four shas match. This empirically confirms partition invariance at depth-3 with controlled per-sub-branch budget (`SOLVE_PER_SUB_BRANCH_LIMIT=35361572`, = 5.6T / 158,364 sub-branches), AND verifies layered-merge correctness via `--merge-layers`. The verification surfaced and fixed a depth-2 bug in `--branch` (commit `cdd8575`). Prior 2026-04-29 attempts were INCONCLUSIVE due to that bug. See [PARTITION_INVARIANCE.md](../documentation/PARTITION_INVARIANCE.md) §1 and [HISTORY.md](../documentation/HISTORY.md) §"April 29, 2026" for the full retrospective. *(Note: this `c34390c0…` / 467,483,137 5.6T sha was later deprecated and superseded by the modern-code re-derivation `f66920c1…` / 467,484,167 records (+1,030, likely lost to imperfect resume on pre-fix code); the values here are preserved as recorded — see [CANONICAL_HASHES.md](../documentation/CANONICAL_HASHES.md) §"d3 5.6T".)*

## What this is

Long ago — traditionally about 3,000 years, though the dating of the ordering's
fixation is debated — someone in ancient China, or successive generations of
practitioners, arranged 64 symbols called
[hexagrams](https://en.wikipedia.org/wiki/Hexagram_(I_Ching)) in a specific order —
the [King Wen sequence](https://en.wikipedia.org/wiki/King_Wen_sequence).
There are more possible arrangements than atoms in the universe (about 10^89).
But King Wen follows mathematical rules so strict that only a fraction of
arrangements satisfy them all. Most of that reduction is one elementary step:
roughly 44 of the ~51 orders of magnitude come from the pair rule (C1) alone, and
only about 7 from the constrained measurement (C2–C5) — and on our own estimate
the rules do not single King Wen out: it is one of a vast number of arrangements that pass them
([SEARCH_SPACE_SIZE.md](../documentation/SEARCH_SPACE_SIZE.md)). ⚠ *(Reworded 2026-12-12, CX-37H-K: this sentence said King Wen is not rare or difficult to find and is set apart by structure; neither claim is made now. [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-37H-K quotes the old wording and gives the reasons.)*
This project catalogs valid arrangements in reproducible, budgeted slices (the full set is far too large to enumerate)
to understand what makes the historical one special — or whether it is simply
one choice among many.

For the rules themselves, see [SOLVE_SUMMARY.md](../documentation/SOLVE_SUMMARY.md).
For formal definitions, see [SPECIFICATION.md](../documentation/SPECIFICATION.md).

---

# Part 1: What we have learned

## How constrained is each position?

The King Wen sequence arranges 32 hexagram pairs in order. Position 1 (the opening
pair) is fixed by constraint C4's definition — it is ䷀ #1 / ䷁ #2 in every valid ordering. ⚠ *(reworded 2026-12-23, CX-37K-H: this said that position 1 "is mathematically forced"; it is fixed by C4's definition, and the forced-orientation theorem was retracted (CRITIQUE.md, open item 9). [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-37K-H quotes the old wording.)*
But how free are the remaining 31 positions? The table below shows what the
enumeration has found so far.

| Position | King Wen pair | KW match % | Pairs observed | Entropy (bits) | Character |
|:--------:|---------------|:----------:|:--------------:|:--------------:|-----------|
| 1 | ䷀䷁ #1 / #2 | 100.00% | 1 | 0.0000 | Fully determined |
| 2 | ䷂䷃ #3 / #4 | 1.90% | 28 | 3.8326 | Branch-dependent (varies widely) |
| 3 | ䷄䷅ #5 / #6 | 1.71% | 31 | 4.1242 | Highest freedom |
| 4 | ䷆䷇ #7 / #8 | 0.02% | 3 | 0.2803 | Cascade region (heavily constrained) |
| 5 | ䷈䷉ #9 / #10 | 0.08% | 3 | 0.4273 | Cascade region |
| 6 | ䷊䷋ #11 / #12 | 0.12% | 3 | 0.6047 | Cascade region |
| 7 | ䷌䷍ #13 / #14 | 0.64% | 3 | 0.7175 | Cascade region |
| 8 | ䷎䷏ #15 / #16 | 0.88% | 3 | 0.9173 | Cascade region |
| 9 | ䷐䷑ #17 / #18 | 1.37% | 3 | 1.0060 | Cascade region |
| 10 | ䷒䷓ #19 / #20 | 2.24% | 3 | 1.1099 | Cascade region |
| 11 | ䷔䷕ #21 / #22 | 2.24% | 3 | 1.1320 | Cascade region |
| 12 | ䷖䷗ #23 / #24 | 2.25% | 3 | 1.1328 | Cascade region |
| 13 | ䷘䷙ #25 / #26 | 2.27% | 3 | 1.1289 | Cascade region |
| 14 | ䷚䷛ #27 / #28 | 2.27% | 4 | 1.1201 | Cascade region |
| 15 | ䷜䷝ #29 / #30 | 5.65% | 3 | 1.2385 | Cascade region |
| 16 | ䷞䷟ #31 / #32 | 9.58% | 4 | 1.3373 | Cascade region |
| 17 | ䷠䷡ #33 / #34 | 9.59% | 3 | 1.2586 | Cascade region |
| 18 | ䷢䷣ #35 / #36 | 12.61% | 3 | 1.3102 | Cascade region |
| 19 | ䷤䷥ #37 / #38 | 40.96% | 3 | 1.5392 | Cascade region |
| 20 | ䷦䷧ #39 / #40 | 41.10% | 3 | 1.3786 | Cascade region |
| 21 | ䷨䷩ #41 / #42 | 43.03% | 12 | 1.7148 | Progressively free |
| 22 | ䷪䷫ #43 / #44 | 12.97% | 14 | 3.4777 | Progressively free |
| 23 | ䷬䷭ #45 / #46 | 12.92% | 14 | 3.6132 | Progressively free |
| 24 | ䷮䷯ #47 / #48 | 10.34% | 14 | 3.6354 | Progressively free |
| 25 | ䷰䷱ #49 / #50 | 6.81% | 14 | 3.6450 | Progressively free |
| 26 | ䷲䷳ #51 / #52 | 10.07% | 14 | 3.6313 | Progressively free |
| 27 | ䷴䷵ #53 / #54 | 7.26% | 14 | 3.6099 | Progressively free |
| 28 | ䷶䷷ #55 / #56 | 9.91% | 14 | 3.5905 | Progressively free |
| 29 | ䷸䷹ #57 / #58 | 11.36% | 14 | 3.5625 | Progressively free |
| 30 | ䷺䷻ #59 / #60 | 10.30% | 14 | 3.5456 | Progressively free |
| 31 | ䷼䷽ #61 / #62 | 15.40% | 14 | 3.4863 | Progressively free |
| 32 | ䷾䷿ #63 / #64 | 21.43% | 7 | 2.6639 | Progressively free |

*KW match % = how often King Wen's pair appears at this position across ALL valid* ⚠ **[NOTE 2026-11-01 — the KW match % column is now read from §[21] of `analyze_sec25fix_742M.txt` (the starred King Wen pair at each position, two decimals); 31 of its 32 entries previously matched no row of that table and had no identified producer. Codex (gpt-6-astra) F07-009#4; [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-35X-I. The column as published before this note read, positions 1-32: 100.0, 0.2, 0.2, 0.5, 0.9, 0.9, 3.4, 3.4, 4.1, 5.2, 5.2, 5.2, 5.2, 5.2, 7.3, 11.2, 11.2, 12.9, 49.4, 51.8, 16.4, 11.0, 12.5, 10.7, 5.7, 9.4, 7.7, 8.9, 11.3, 9.6, 18.4, 21.3 (per cent; position 1 was the one entry that matched).]**
*orderings (all branches combined). Pairs observed and entropy values in this table were*
*🔴 **Corrected 2026-09-07.** The Pairs-observed and Entropy columns are now read directly from §[2] of `analyze_sec25fix_742M.txt`, the artifact this note already named as their source. They previously did not match it: **29 of 32 rows disagreed**, including position 2 at 16 pairs against the artifact's 28 and a blank entropy against 3.8326, and position 14 at 3 pairs against 4. The note disclosed the numbers as STALE; the sharper problem was that they did not come from the dataset they cited. ⚠ The **KW match %** column is NOT in §[2] and its provenance is separately unverified — it is left as recorded.*
*originally computed from the bug-era 742M dataset; they have NOT been refreshed to the*
*current canonical datasets. For up-to-date per-position entropies see the `--analyze`*
*output archived at `runs/20260419_100T_d3_d128westus3/` (primary, 3.43B records)*
*or `runs/20260418_10T_d3_fresh/` and `20260418_10T_d2_fresh/` (10T baselines),*
*or the `D2_D3_ANALYZE_FINDINGS.md` summary (outside the git repo). The gradient shape*
*(pos 1 locked; a free region; then a constrained region; then free again) holds across all three*
*datasets in SHAPE, but its BOUNDARIES MOVE and the old wording named fixed positions.*

*🔴 **Corrected 2026-09-07 by re-reading the archived logs.** The earlier wording named a fixed position range as constrained and asserted it of all three datasets. That is false in two ways. **Position 3 is not constrained in either dataset**: H = 4.1242 over 31 pairs at 742M and 4.5234 over 31 at d3 10T, against a 5.0 maximum. And the constrained region **starts at a different position in each**: at 742M position 4 is H = 0.2803 over 3 pairs, while at d3 10T the same position is **H = 4.5029 over 31 pairs** — near-maximal, not constrained. The gradient's shape is real and reproducible; the fixed position numbers were read off one dataset and asserted of all three.*
*specific numbers shift with partition depth. Max possible entropy = log2(32) = 5.0 bits.*

**Key insight:** The sequence is not uniformly constrained. Position 1 is fully
determined. Position 2 is a major branching point (28 pairs in the 742M archive; 16 in
the older run the position-2 table below was built from). Position 3 is nearly free (31
pairs, 4.12 bits). Positions 4-20 are highly constrained (3-4 pairs each, per-position
Shannon entropy 0.28-1.54 bits vs a maximum of 5.0), though not fully locked — each branch
admits 2-29 distinct configurations across positions 3-19. From position 21 the sequence
opens up — 12 pairs at position 21, 14 at each of 22-31, 7 at 32 — and King Wen's choice
is one among many. ⚠ **[CORRECTED 2026-09-24 (Q-753) — this paragraph kept the fixed
position range that the correction box above withdrew (it included position 3), an entropy
ceiling of 1.72 bits that the constrained run never reaches (its maximum is 1.5392, at
position 19; position 21, outside it, has 1.7148), a position-2 count of 16 taken from the older run, and
"up to 16" later pairs where the archive's maximum is 14. All figures now read from §[2] of
`analyze_sec25fix_742M.txt`. Adjudicated by Fable (Codex V3A-063#3).]** Whoever arranged the sequence had limited
freedom in the first half but considerable freedom in the second half.

## How close are the nearest alternatives?

The closest valid orderings differ from King Wen by just **2 pair positions** —
*(Position claim retracted — an earlier version said "always in the last third (positions 26-32)"; no canonical dataset supports it. Distance-2 twins occur at the front and middle at every canonical scale.)* The top 20 nearest
alternatives all differ at exactly 2 positions. No valid ordering differs by just 1.

The edit distance distribution (number of pair positions differing from King Wen):

| Positions different | Count | Notes |
|:-------------------:|------:|-------|
| 0 | 4 | King Wen itself (orient variants) |
| 1 | 0 | No valid ordering differs from KW at exactly one position (a single pair swap changes two) |
| 2 | 44 | Closest alternatives — each a single pair swap (two positions); 40 of the 44 sit in positions 21–32, two swap positions 2 and 3 (§[24]) |
| 3 | **50** | *(was published as 6 — that was the §[24] top-50 catalog's cutoff, not a count)* |
| 4+ | 742,043,205 | Bulk of solutions |

**Note, corrected 2026-09-07:** distances 0–3 above are now the exact counts from `analyze_sec25fix_742M.txt` **§[28]**, the full edit-distance histogram. The earlier table drew them from **§[24]**, a nearest-neighbour catalog capped at the top 50 — so its distance-3 entry was a **cutoff artifact (6), not a count (50)**. ⚠ The earlier note also said the full distribution *had not been computed at 742M scale*; it had, and it sits in the very file the table cites. §[28] gives all 31 occupied distances (0, then 2–31; **distance 1 is empty**), totalling 742,043,303, with the mode at **distance 30 — 154,591,438 records, 20.83%**. (The earlier table showing counts summing to ~5.9B was from the pre-bugfix 31.6M era and is no longer valid.)

Most valid orderings look **nothing like** King Wen. King Wen is not
"typical" among valid orderings; it sits at one extreme. ⚠ **[NOTE 2026-11-01 — this histogram measures distance *from King Wen*, so King Wen sits at zero by construction; any reference ordering would sit at the same extreme of its own histogram. The table shows that most valid orderings are far from King Wen; it does not show King Wen is atypical. Codex (gpt-6-astra) F07-009#7; CX-35X-I.]**

## Which pairs can appear at position 2?

Position 2 is the first "free" position. **16 different pairs were found to follow
hexagram 1 / hexagram 2 in this dataset at this budget** — a count of what the search
reached, not of what the space permits; see the scope qualifier below the table. King Wen's choice (䷂䷃ #3 / #4) appears in only
0.7% of the valid orderings in the table below (384,788 of 53,060,303; corrected 2026-11-01: was "0.2% of valid orderings", a figure the table does not give; CX-35X-I). Some choices at position 2 produce millions of downstream
valid orderings; others produce zero.

| Position 2 pair | Valid orderings found | Share | Notes |
|----------------|---------------------:|------:|-------|
| ䷢䷣ #35/#36 | 8,388,608 | 15.8% | Extremely dense |
| ䷰䷱ #49/#50 | 8,388,608 | 15.8% | Extremely dense |
| ䷼䷽ #61/#62 | 7,558,035 | 14.2% |  |
| ䷬䷭ #45/#46 | 7,396,872 | 13.9% |  |
| ䷚䷛ #27/#28 | 4,479,414 | 8.4% |  |
| ䷜䷝ #29/#30 | 4,450,074 | 8.4% |  |
| ䷊䷋ #11/#12 | 3,318,924 | 6.3% |  |
| ䷮䷯ #47/#48 | 2,497,384 | 4.7% |  |
| ䷠䷡ #33/#34 | 2,389,418 | 4.5% |  |
| ䷐䷑ #17/#18 | 1,352,082 | 2.5% |  |
| ䷎䷏ #15/#16 | 886,432 | 1.7% |  |
| ䷴䷵ #53/#54 | 435,124 | 0.8% |  |
| ䷆䷇ #7/#8 | 431,474 | 0.8% |  |
| ䷄䷅ #5/#6 | 392,425 | 0.7% |  |
| ䷂䷃ #3/#4 | 384,788 | 0.7% | **King Wen's choice** |
| ䷾䷿ #63/#64 | 310,641 | 0.6% |  |
| ䷒䷓ #19/#20 | 0 | — | Estimated dead |
| ䷔䷕ #21/#22 | 0 | — | Estimated dead |
| ䷖䷗ #23/#24 | 0 | — | Estimated dead |
| ䷘䷙ #25/#26 | 0 | — | Estimated dead |
| ䷞䷟ #31/#32 | 0 | — | Estimated dead |
| ䷤䷥ #37/#38 | 0 | — | Estimated dead |
| ䷦䷧ #39/#40 | 0 | — | Estimated dead |
| ䷨䷩ #41/#42 | 0 | — | Estimated dead |
| ䷲䷳ #51/#52 | 0 | — | Estimated dead |
| ䷶䷷ #55/#56 | 0 | — | Estimated dead |
| ䷸䷹ #57/#58 | 0 | — | Estimated dead |
| ䷺䷻ #59/#60 | 0 | — | Estimated dead |

*Counts are lower bounds from the pre-bugfix 10T run (which undercounted by ~23x due to the*
*sub-branch filename collision bug). The relative ordering and dead-branch classification*
*are retired (2026-11-01, CX-35X-I; this line said they "are believed correct" and that the counts should be scaled "by ~23x for the 742M dataset"): §[11] of `analyze_sec25fix_742M.txt` gives all 12 "dead" pairs positive counts, and no single factor such as ~23× reproduces §[11]'s per-pair counts or their order — read these as that older run's counts only (Codex F07-009#5).*
*"Estimated dead" means zero valid orderings were found **at position 2 in this dataset** — not proven exhaustively, and **not dead in general**.*

*🔴 **Scope qualifier added 2026-09-07, re-mapped 2026-09-24.** The label was unqualified and reads as globally dead. It is not: **all 12 pairs marked dead here carry positive record counts as first-level (position-2) branches** in §[11] of `analyze_sec25fix_742M.txt`, whose pair index is 0-based (§[21]: position 1 is `p0`, King Wen's position-2 pair #3/#4 is `p1`), so pair i is hexagrams #(2i+1)/#(2i+2). Their §[11] counts: #19/#20 (pair 9) **1,582,919**, #21/#22 (10) 17,091,148, #23/#24 (11) 14,069,410, #25/#26 (12) 9,612,043, #31/#32 (15) 7,500,582, #37/#38 (18) 2,988,554, #39/#40 (19) 3,376,702, #41/#42 (20) 9,921,059, #51/#52 (25) 599,015, #55/#56 (27) 157,945, #57/#58 (28) 963,560, #59/#60 (29) 131,478. §[11]'s zero set is **{4, 6, 21}** = **#9/#10, #13/#14, #43/#44** — exactly the three pairs the table above does not list at all — so the two slices do not disagree about any pair the table shows as live. The dead labels come from the pre-bugfix 10T run the table was built from (see its caption); the 742M archive finds every one of them at position 2. ⚠ **[CORRECTED 2026-09-24 (Q-753) — the 2026-09-07 wording of this qualifier read §[11] as if its pair index were 1-based. It therefore attached the wrong hexagrams to every pair number it cited, counted 11 rather than 12 of the dead-marked pairs as positive, placed the zero set at three different pairs, and reported a disagreement between the two slices over a pair (#7/#8, in fact pair 3 with 21,808,514 §[11] records) that does not exist. The branch table further down this page already used 0-based numbering (branch 3 = #7/#8, branch 9 = #19/#20). Adjudicated by Fable (Codex V3A-063#2); re-derived from §[11] and §[21].]***

**Key insight, rewritten 2026-09-07 to match the qualifier directly above it.**
Nearly half the position-2 choices produced **no valid ordering at this budget in
this dataset**. That is a statement about the search, not about the space: §[11]
of the 742M archive gives **all 12 of those pairs positive first-level record
counts**, and its own zero set is `{4, 6, 21}` = #9/#10, #13/#14, #43/#44 (0-based pair
index; re-mapped 2026-09-24, see the ⚠ note above). The viable choices vary enormously
in how many valid orderings they produce, from hundreds of thousands to millions. The [complement distance constraint](../documentation/SOLVE_SUMMARY.md#rule-3)
interacts very differently with different position-2 pairs.

## What remains unknown

- **The total count of valid orderings.** At the 10T node budget the canonical counts are
  **706,427,594** at d3 (sha `b85c8871…`) and **286,357,503** at d2. These are lower bounds at
  a fixed budget: every sub-branch hits its per-sub-branch node budget rather than completing
  naturally. An unbiased Monte-Carlo estimate now puts the total number of C1–C5-satisfying
  orderings at **≈10³⁸** (≈3×10³⁷ distinct-canonical) — see [`../documentation/SEARCH_SPACE_SIZE.md`](../documentation/SEARCH_SPACE_SIZE.md); no canonical scale is exhaustive. ⚠ **[WITHDRAWN 2026-08-24 — the ≈3×10³⁷ distinct-canonical figure on this line exceeds its own 31! ≈ 8.2228×10³³ ceiling by ~4,013×; see documentation/CORRECTIONS.md]**
- **~~Whether the 4-boundary uniqueness result holds at larger scale~~ — ANSWERED, and answered in
  this same file.** ⚠ *Listed as open until 2026-09-07. It does NOT hold: at three budgets the
  greedy boundary minimum was **4, 5 and 5** across 10T → 100T → 560T, and the working-4-subset
  count (§[8]) **drops to 0 at 560T** — at canonical depth no 4-tuple reduces survivors to ≤ 1. That
  is stated in this document's own boundary-minimum note near the top of this page. ⚠ (Reworded 2026-11-19, CX-37G-L: this said the boundary-minimum "is monotone non-decreasing in scale", and called that banner "this document's own second-novel-finding note", its heading until that day. Three budgets are three measurements, not a rule about scale; the numbers are unchanged.) **Which specific boundaries** remains a
  live question. At the 10T budget, four boundary constraints are the empirical minimum at both d2 and d3 —
  all 4,495 three-subsets fail at each. **What is partition-stable**: boundaries **{25, 27}**
  are in every working 4-set of both 10T analyses. **What is partition-dependent**: the
  other 2 boundaries.
  - d2 10T has **4** working 4-sets: `{2,21,25,27}`, `{2,22,25,27}`, `{3,21,25,27}`, `{3,22,25,27}` — structure `{25,27} ∪ one-of-{2,3} ∪ one-of-{21,22}`.
  - The d3 10T analysis of the now-deprecated `f7b8c4fb…` file found **8** working 4-sets, all containing {25, 27} and two of `{1,2,3,4,5,6}` (not
    {21, 22}).
  - **Implication**: the broader "one-of-{2,3} ∪ one-of-{21,22}" phrasing is d2-specific.
    Only boundaries 25 and 27 occur in every working four-set in both 10T analyses.
- **Whether the "estimated dead" branches are truly dead.** They produced zero valid ⚠ **[NOTE 2026-11-01 — answered for the 742M archive: §[11] gives every one of the 12 pairs a positive first-level count (see the qualifier under the position-2 table), and the dead-branch classification is retired. CX-35X-I.]**
  orderings in partial exploration, but exhaustive proof requires completing them. Four branches
  previously classified as dead were reclassified as live in the 10T run.
- **The structure of the cascade and back-half regions.** The earlier framing that "position 2
  determines positions 3-19" was overstated — based on the bug-undercounted 31.6M dataset and an
  analysis ([`--prove-cascade`](../documentation/SOLVE_C_CLI.md#--prove-cascade)) that operated within a shift-pattern subspace containing only 2.93%
  of the corrected 742M valid orderings. Per-position Shannon entropy on 742M shows the cascade
  region (positions 4-20) carries 0.28-1.54 bits each (1.72 until 2026-09-24; the run's maximum is 1.5392 at position 19) — heavily constrained but not deterministic;
  every reachable first-level branch admits 2-29 distinct pair sequences across positions 3-19.
  Positions 22-31 carry 3.48-3.65 bits each. ⚠ *(reworded 2026-12-23, CX-37K-H: this read "3.45-3.65 bits"; the table above gives 3.4777 as the lowest value at positions 22-31. [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-37K-H quotes the old wording.)* What patterns govern King Wen's specific choices
  across the full 32 positions remains open.

---

# Part 2: Enumeration progress

This section tracks the computational search. For context on what the search is
doing and why, see [How the search works](#how-the-search-works) below.

## How the search works

The solver (`solve.c`) uses [backtracking search](https://en.wikipedia.org/wiki/Backtracking)
with constraint pruning. It tries placing hexagram pairs at each of 32 positions, checking
the [5 mathematical constraints](../documentation/SPECIFICATION.md#constraints) as it goes. Most paths are
eliminated early ("pruned"), but the tree is still enormous — trillions of states to explore.

The search tree splits into 56 **branches** (which pair at position 2) and ~54 **sub-branches**
each (which pair at position 3), totaling ≈3,030 sub-branches (the d2 canonical decomposition has exactly 3,030). A sub-branch is **complete**
when every path in it has been explored. Completion means the solution count for that
sub-branch is exact, not a lower bound.

The search runs on cloud servers and can be interrupted and resumed. Completed sub-branches
are [checkpointed](https://en.wikipedia.org/wiki/Application_checkpointing) so their work
is never lost.

## Terminology

| Term | Meaning |
|------|---------|
| **Valid ordering** | An arrangement of all 64 hexagrams satisfying constraints [C1-C5](../documentation/SPECIFICATION.md#constraints) |
| **C3-valid solution** | A complete sequence passing all 5 constraints. "C3-valid" because C3 ([complement distance](../documentation/SOLVE_SUMMARY.md#rule-3)) is the last constraint checked. Multiple C3-valid solutions can represent the same valid ordering (different within-pair orientations) |
| **Stored** | Unique valid orderings saved to the hash table (orientation collapsed) |
| **Nodes** | Individual states explored by the search algorithm |
| **Estimated dead** | Produced zero valid orderings in partial exploration. Likely dead, but not proven until fully explored |
| **Partial** | Explored but not completed — solution count is a lower bound |
| **Overflow** | Hash table reached capacity — some valid orderings may have been lost |
| **Complete** | Fully explored — solution count is exact |

## Status

> **Note:** the 10T figures in this table are the **2026-04-18 run** (`f7b8c4fb…`), which the metric table directly below reports. ⚠ *(Note 2026-11-01: the branch and sub-branch breakdowns further down do **not** derive from this run — they come from the earlier 56-branch regime (~178.6 B nodes per branch; [HISTORY.md](../documentation/HISTORY.md) April 2026 entries), as the sentence above the branch table says; their producing command and receipt are not archived. Codex F07-008#4, F07-009#8; CX-35X-I.)* The current **active** d3 10T canonical is `b85c8871…` / **706,427,594** (a 2026-05-13 modern-code re-derivation, +4,607 records vs the 2026-04-18 undercount) — see [`../documentation/CANONICAL_HASHES.md`](../documentation/CANONICAL_HASHES.md).

| Metric | d3 10T canonical (2026-04-18) | d2 10T canonical (2026-04-18) |
|--------|---|---|
| Sub-branches enumerated | 158,364 / 158,364 (all BUDGETED) | 3,030 / 3,030 (all BUDGETED) |
| **Valid orderings found** | **706,422,987** | **286,357,503** |
| sha256 of solutions.bin | `f7b8c4fbf2980a169a203b17a6a92c3d175515b00ee74de661d80e949aa6187e` | `a09280fb8caeb63defbcf4f8fd38d023bfff441d42fe2d0132003ee41c2d64e2` |
| King Wen present | yes | yes |
| sub_*.bin files produced | 56,404 | 1,344 |
| Format | v1 (32-byte header + 32-byte records) | v1 |
| Cross-validation | Phase B external = Phase C fresh = heap-sort merge (byte-identical) | Phase D + heap-sort merge (byte-identical) |

Older figures (742M hash-table-bug, 31.6M filename-collision-bug) superseded. See [HISTORY.md](../documentation/HISTORY.md) for full forensic history.

**Branch-level table below is from an earlier enumeration era and uses `sub_P2_O2.bin` keying (d2). Per-branch counts are approximate; canonical shard counts differ slightly. It has not been refreshed at the d3 partition.** ⚠ *(reworded 2026-12-23, CX-37K-H: this ended "Pending refresh at d3 partition."; no plan for that refresh is on record. [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-37K-H quotes the old wording.)*

## Branch table

| Pair | Or | Position 2 | Nodes (B) | C3-valid | Stored | Status |
|-----:|:--:|------------|----------:|---------:|-------:|:------:|
| [1](#branch-1-0) | 0 | ䷂䷃ #3/#4 **(KW)** | 178.6 | 18.0M | 189,134 | Partial |
| [1](#branch-1-1) | 1 | ䷃䷂ #4/#3 | 178.6 | 8.8M | 195,654 | Partial |
| [2](#branch-2-0) | 0 | ䷄䷅ #5/#6 | 178.6 | 15.6M | 194,687 | Partial |
| [2](#branch-2-1) | 1 | ䷅䷄ #6/#5 | 178.6 | 16.7M | 197,738 | Partial |
| [3](#branch-3-0) | 0 | ䷆䷇ #7/#8 | 178.6 | 26.9M | 197,814 | Partial |
| [3](#branch-3-1) | 1 | ䷇䷆ #8/#7 | 178.6 | 29.6M | 233,660 | Partial |
| [5](#branch-5-0) | 0 | ䷊䷋ #11/#12 | 178.6 | 177.9M | 1,659,462 | Partial |
| [5](#branch-5-1) | 1 | ䷋䷊ #12/#11 | 178.6 | 177.9M | 1,659,462 | Partial |
| [7](#branch-7-0) | 0 | ䷎䷏ #15/#16 | 178.6 | 60.5M | 443,216 | Partial |
| [7](#branch-7-1) | 1 | ䷏䷎ #16/#15 | 178.6 | 60.5M | 443,216 | Partial |
| [8](#branch-8-0) | 0 | ䷐䷑ #17/#18 | 178.6 | 87.6M | 670,407 | Partial |
| [8](#branch-8-1) | 1 | ䷑䷐ #18/#17 | 178.6 | 92.8M | 681,675 | Partial |
| [9](#branch-9-0) | 0 | ䷒䷓ #19/#20 | 178.6 | — | — | Est. dead |
| [9](#branch-9-1) | 1 | ䷓䷒ #20/#19 | 178.6 | — | — | Est. dead |
| [10](#branch-10-0) | 0 | ䷔䷕ #21/#22 | 178.6 | — | — | Est. dead |
| [10](#branch-10-1) | 1 | ䷕䷔ #22/#21 | 178.6 | — | — | Est. dead |
| [11](#branch-11-0) | 0 | ䷖䷗ #23/#24 | 178.6 | — | — | Est. dead |
| [11](#branch-11-1) | 1 | ䷗䷖ #24/#23 | 178.6 | — | — | Est. dead |
| [12](#branch-12-0) | 0 | ䷘䷙ #25/#26 | 178.6 | — | — | Est. dead |
| [12](#branch-12-1) | 1 | ䷙䷘ #26/#25 | 178.6 | — | — | Est. dead |
| [13](#branch-13-0) | 0 | ䷚䷛ #27/#28 | 178.6 | 100.0M | 2,239,707 | Partial |
| [13](#branch-13-1) | 1 | ䷛䷚ #28/#27 | 178.6 | 100.0M | 2,239,707 | Partial |
| [14](#branch-14-0) | 0 | ䷜䷝ #29/#30 | 178.6 | 222.2M | 2,225,037 | Partial |
| [14](#branch-14-1) | 1 | ䷝䷜ #30/#29 | 178.6 | 222.2M | 2,225,037 | Partial |
| [15](#branch-15-0) | 0 | ䷞䷟ #31/#32 | 178.6 | — | — | Est. dead |
| [15](#branch-15-1) | 1 | ䷟䷞ #32/#31 | 178.6 | — | — | Est. dead |
| [16](#branch-16-0) | 0 | ䷠䷡ #33/#34 | 178.6 | 113.3M | 1,194,709 | Partial |
| [16](#branch-16-1) | 1 | ䷡䷠ #34/#33 | 178.6 | 113.3M | 1,194,709 | Partial |
| [17](#branch-17-0) | 0 | ䷢䷣ #35/#36 | 178.6 | 2593.2M | 4,194,304 | Overflow |
| [17](#branch-17-1) | 1 | ䷣䷢ #36/#35 | 178.6 | 2595.0M | 4,194,304 | Overflow |
| [18](#branch-18-0) | 0 | ䷤䷥ #37/#38 | 178.6 | — | — | Est. dead |
| [18](#branch-18-1) | 1 | ䷥䷤ #38/#37 | 178.6 | — | — | Est. dead |
| [19](#branch-19-0) | 0 | ䷦䷧ #39/#40 | 178.6 | — | — | Est. dead |
| [19](#branch-19-1) | 1 | ䷧䷦ #40/#39 | 178.6 | — | — | Est. dead |
| [20](#branch-20-0) | 0 | ䷨䷩ #41/#42 | 178.6 | — | — | Est. dead |
| [20](#branch-20-1) | 1 | ䷩䷨ #42/#41 | 178.6 | — | — | Est. dead |
| [22](#branch-22-0) | 0 | ䷬䷭ #45/#46 | 178.6 | 270.5M | 3,733,761 | Partial |
| [22](#branch-22-1) | 1 | ䷭䷬ #46/#45 | 178.6 | 279.2M | 3,663,111 | Partial |
| [23](#branch-23-0) | 0 | ䷮䷯ #47/#48 | 178.6 | 140.0M | 1,248,692 | Partial |
| [23](#branch-23-1) | 1 | ䷯䷮ #48/#47 | 178.6 | 140.0M | 1,248,692 | Partial |
| [24](#branch-24-0) | 0 | ䷰䷱ #49/#50 | 170.2 | 7172.2M | 4,194,304 | Overflow |
| [24](#branch-24-1) | 1 | ䷱䷰ #50/#49 | 178.6 | 4220.5M | 4,194,304 | Overflow |
| [25](#branch-25-0) | 0 | ䷲䷳ #51/#52 | 178.6 | — | — | Est. dead |
| [25](#branch-25-1) | 1 | ䷳䷲ #52/#51 | 178.6 | — | — | Est. dead |
| [26](#branch-26-0) | 0 | ䷴䷵ #53/#54 | 178.6 | 20.5M | 217,562 | Partial |
| [26](#branch-26-1) | 1 | ䷵䷴ #54/#53 | 178.6 | 20.5M | 217,562 | Partial |
| [27](#branch-27-0) | 0 | ䷶䷷ #55/#56 | 178.6 | — | — | Est. dead |
| [27](#branch-27-1) | 1 | ䷷䷶ #56/#55 | 178.6 | — | — | Est. dead |
| [28](#branch-28-0) | 0 | ䷸䷹ #57/#58 | 178.6 | — | — | Est. dead |
| [28](#branch-28-1) | 1 | ䷹䷸ #58/#57 | 178.6 | — | — | Est. dead |
| [29](#branch-29-0) | 0 | ䷺䷻ #59/#60 | 178.6 | — | — | Est. dead |
| [29](#branch-29-1) | 1 | ䷻䷺ #60/#59 | 178.6 | — | — | Est. dead |
| [30](#branch-30-0) | 0 | ䷼䷽ #61/#62 | 178.6 | 150.6M | 4,149,791 | Partial |
| [30](#branch-30-1) | 1 | ䷽䷼ #62/#61 | 178.6 | 272.5M | 3,408,244 | Partial |
| [31](#branch-31-0) | 0 | ䷾䷿ #63/#64 | 178.6 | 14.1M | 155,326 | Partial |
| [31](#branch-31-1) | 1 | ䷿䷾ #64/#63 | 178.6 | 13.2M | 155,315 | Partial |

## Branch details

<a id="branch-1-0"></a>
### ䷂䷃ #3 / #4 — King Wen's branch

**Pair 1, orient 0** — Partial — at least 189,134 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,312 | 17,987,320 | 189,134 | 0/54 |

This is the subtree containing the actual historical King Wen sequence.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* ⚠ *(reworded 2026-12-23, CX-37K-H: this row, and the same row in the other 55 branch blocks, read "Not yet explored in single-branch mode" with the status "Pending"; all 56 first-level branches were run in single-branch mode for the 2026-04-30 regression test (the note near the top of this page). [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-37K-H quotes the old wording.)* | — | — | — | — |

</details>

<a id="branch-1-1"></a>
### ䷃䷂ #4 / #3

**Pair 1, orient 1** — Partial — at least 195,654 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,289 | 8,814,844 | 195,654 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-2-0"></a>
### ䷄䷅ #5 / #6

**Pair 2, orient 0** — Partial — at least 194,687 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,295 | 15,620,712 | 194,687 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-2-1"></a>
### ䷅䷄ #6 / #5

**Pair 2, orient 1** — Partial — at least 197,738 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,302 | 16,662,216 | 197,738 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-3-0"></a>
### ䷆䷇ #7 / #8

**Pair 3, orient 0** — Partial — at least 197,814 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,220 | 26,897,920 | 197,814 | 0/55 *(corrected 2026-11-06: was 0/54; note (3) at the end of this page, CX-36V-B)* |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-3-1"></a>
### ䷇䷆ #8 / #7

**Pair 3, orient 1** — Partial — at least 233,660 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,317 | 29,621,664 | 233,660 | 0/55 *(corrected 2026-11-06: was 0/54; note (3) at the end of this page, CX-36V-B)* |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-5-0"></a>
### ䷊䷋ #11 / #12

**Pair 5, orient 0** — Partial — at least 1,659,462 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,326 | 177,909,348 | 1,659,462 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-5-1"></a>
### ䷋䷊ #12 / #11

**Pair 5, orient 1** — Partial — at least 1,659,462 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,326 | 177,909,348 | 1,659,462 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-7-0"></a>
### ䷎䷏ #15 / #16

**Pair 7, orient 0** — Partial — at least 443,216 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,306 | 60,474,416 | 443,216 | 0/55 *(corrected 2026-11-06: was 0/54; note (3) at the end of this page, CX-36V-B)* |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-7-1"></a>
### ䷏䷎ #16 / #15

**Pair 7, orient 1** — Partial — at least 443,216 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,306 | 60,474,416 | 443,216 | 0/55 *(corrected 2026-11-06: was 0/54; note (3) at the end of this page, CX-36V-B)* |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-8-0"></a>
### ䷐䷑ #17 / #18

**Pair 8, orient 0** — Partial — at least 670,407 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,317 | 87,637,552 | 670,407 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-8-1"></a>
### ䷑䷐ #18 / #17

**Pair 8, orient 1** — Partial — at least 681,675 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,306 | 92,811,968 | 681,675 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-9-0"></a>
### ䷒䷓ #19 / #20

**Pair 9, orient 0** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,300 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-9-1"></a>
### ䷓䷒ #20 / #19

**Pair 9, orient 1** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,300 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-10-0"></a>
### ䷔䷕ #21 / #22

**Pair 10, orient 0** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,306 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-10-1"></a>
### ䷕䷔ #22 / #21

**Pair 10, orient 1** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,306 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-11-0"></a>
### ䷖䷗ #23 / #24

**Pair 11, orient 0** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,228 | 0 | 0 | 0/55 *(corrected 2026-11-06: was 0/54; note (3) at the end of this page, CX-36V-B)* |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-11-1"></a>
### ䷗䷖ #24 / #23

**Pair 11, orient 1** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,306 | 0 | 0 | 0/55 *(corrected 2026-11-06: was 0/54; note (3) at the end of this page, CX-36V-B)* |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-12-0"></a>
### ䷘䷙ #25 / #26

**Pair 12, orient 0** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,292 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-12-1"></a>
### ䷙䷘ #26 / #25

**Pair 12, orient 1** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,295 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-13-0"></a>
### ䷚䷛ #27 / #28

**Pair 13, orient 0** — Partial — at least 2,239,707 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,291 | 99,951,452 | 2,239,707 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-13-1"></a>
### ䷛䷚ #28 / #27

**Pair 13, orient 1** — Partial — at least 2,239,707 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,291 | 99,951,452 | 2,239,707 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-14-0"></a>
### ䷜䷝ #29 / #30

**Pair 14, orient 0** — Partial — at least 2,225,037 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,296 | 222,231,696 | 2,225,037 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-14-1"></a>
### ䷝䷜ #30 / #29

**Pair 14, orient 1** — Partial — at least 2,225,037 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,296 | 222,231,696 | 2,225,037 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-15-0"></a>
### ䷞䷟ #31 / #32

**Pair 15, orient 0** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,288 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-15-1"></a>
### ䷟䷞ #32 / #31

**Pair 15, orient 1** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,311 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-16-0"></a>
### ䷠䷡ #33 / #34

**Pair 16, orient 0** — Partial — at least 1,194,709 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,305 | 113,304,168 | 1,194,709 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-16-1"></a>
### ䷡䷠ #34 / #33

**Pair 16, orient 1** — Partial — at least 1,194,709 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,305 | 113,304,168 | 1,194,709 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-17-0"></a>
### ䷢䷣ #35 / #36

**Pair 17, orient 0** — Overflow — hash table full. At least 4,194,304 unique orderings; true count higher.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,312 | 2,593,230,172 | 4,194,304 | 0/54 |

One of the densest branches — 1.45% of explored nodes produced valid solutions.
The stored count is that run's hash-table capacity (2²² = 4,194,304), a floor only. No first-level branch can be enumerated completely ([SEARCH_SPACE_SIZE.md](../documentation/SEARCH_SPACE_SIZE.md)). ⚠ *(reworded 2026-12-23, CX-37K-H: this line, and the same line in three other branch blocks, read "Needs `SOLVE_HASH_LOG2=24` for complete enumeration"; 2²⁴ is already the default initial size of tables that grow, and no first-level branch can be enumerated completely at any setting. [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-37K-H quotes the old wording.)*

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-17-1"></a>
### ䷣䷢ #36 / #35

**Pair 17, orient 1** — Overflow — hash table full. At least 4,194,304 unique orderings; true count higher.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,305 | 2,595,024,760 | 4,194,304 | 0/54 |

One of the densest branches — 1.45% of explored nodes produced valid solutions.
The stored count is that run's hash-table capacity (2²² = 4,194,304), a floor only. No first-level branch can be enumerated completely ([SEARCH_SPACE_SIZE.md](../documentation/SEARCH_SPACE_SIZE.md)).

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-18-0"></a>
### ䷤䷥ #37 / #38

**Pair 18, orient 0** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,293 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-18-1"></a>
### ䷥䷤ #38 / #37

**Pair 18, orient 1** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,291 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-19-0"></a>
### ䷦䷧ #39 / #40

**Pair 19, orient 0** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,306 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-19-1"></a>
### ䷧䷦ #40 / #39

**Pair 19, orient 1** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,321 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-20-0"></a>
### ䷨䷩ #41 / #42

**Pair 20, orient 0** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,316 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-20-1"></a>
### ䷩䷨ #42 / #41

**Pair 20, orient 1** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,299 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-22-0"></a>
### ䷬䷭ #45 / #46

**Pair 22, orient 0** — Partial — at least 3,733,761 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,315 | 270,471,092 | 3,733,761 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-22-1"></a>
### ䷭䷬ #46 / #45

**Pair 22, orient 1** — Partial — at least 3,663,111 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,293 | 279,166,948 | 3,663,111 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-23-0"></a>
### ䷮䷯ #47 / #48

**Pair 23, orient 0** — Partial — at least 1,248,692 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,321 | 139,999,392 | 1,248,692 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-23-1"></a>
### ䷯䷮ #48 / #47

**Pair 23, orient 1** — Partial — at least 1,248,692 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,321 | 139,999,392 | 1,248,692 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-24-0"></a>
### ䷰䷱ #49 / #50

**Pair 24, orient 0** — Overflow — hash table full. At least 4,194,304 unique orderings; true count higher.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 170,180,026,818 | 7,172,236,093 | 4,194,304 | 0/54 |

One of the densest branches — 4.21% of explored nodes produced valid solutions.
The stored count is that run's hash-table capacity (2²² = 4,194,304), a floor only. No first-level branch can be enumerated completely ([SEARCH_SPACE_SIZE.md](../documentation/SEARCH_SPACE_SIZE.md)).

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-24-1"></a>
### ䷱䷰ #50 / #49

**Pair 24, orient 1** — Overflow — hash table full. At least 4,194,304 unique orderings; true count higher.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,308 | 4,220,486,108 | 4,194,304 | 0/54 |

One of the densest branches — 2.36% of explored nodes produced valid solutions.
The stored count is that run's hash-table capacity (2²² = 4,194,304), a floor only. No first-level branch can be enumerated completely ([SEARCH_SPACE_SIZE.md](../documentation/SEARCH_SPACE_SIZE.md)).

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-25-0"></a>
### ䷲䷳ #51 / #52

**Pair 25, orient 0** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,272 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-25-1"></a>
### ䷳䷲ #52 / #51

**Pair 25, orient 1** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,309 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-26-0"></a>
### ䷴䷵ #53 / #54

**Pair 26, orient 0** — Partial — at least 217,562 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,299 | 20,504,652 | 217,562 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-26-1"></a>
### ䷵䷴ #54 / #53

**Pair 26, orient 1** — Partial — at least 217,562 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,299 | 20,504,652 | 217,562 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-27-0"></a>
### ䷶䷷ #55 / #56

**Pair 27, orient 0** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,321 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-27-1"></a>
### ䷷䷶ #56 / #55

**Pair 27, orient 1** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,303 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-28-0"></a>
### ䷸䷹ #57 / #58

**Pair 28, orient 0** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,308 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-28-1"></a>
### ䷹䷸ #58 / #57

**Pair 28, orient 1** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,312 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-29-0"></a>
### ䷺䷻ #59 / #60

**Pair 29, orient 0** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,309 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-29-1"></a>
### ䷻䷺ #60 / #59

**Pair 29, orient 1** — Estimated dead — no valid orderings found in partial exploration. Not proven.

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,314 | 0 | 0 | 0/54 |

Every explored path in this subtree violated the complement distance constraint.

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-30-0"></a>
### ䷼䷽ #61 / #62

**Pair 30, orient 0** — Partial — at least 4,149,791 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,287 | 150,566,788 | 4,149,791 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-30-1"></a>
### ䷽䷼ #62 / #61

**Pair 30, orient 1** — Partial — at least 3,408,244 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,317 | 272,454,548 | 3,408,244 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-31-0"></a>
### ䷾䷿ #63 / #64

**Pair 31, orient 0** — Partial — at least 155,326 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,320 | 14,057,560 | 155,326 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

<a id="branch-31-1"></a>
### ䷿䷾ #64 / #63

**Pair 31, orient 1** — Partial — at least 155,315 unique orderings found (lower bound).

| Nodes explored | C3-valid solutions | Unique orderings stored | Sub-branches complete |
|---------------:|-------------------:|------------------------:|:---------------------:|
| 178,571,429,288 | 13,185,752 | 155,315 | 0/54 |

<details><summary>Sub-branches (click to expand)</summary>

| Position 3 pair | Nodes | C3-valid | Solutions | Status |
|:---------------|------:|---------:|----------:|:------:|
| *No sub-branch breakdown is archived for this run (note (2) at the end of this page)* | — | — | — | — |

</details>

## Running the solver

```bash
gcc -O3 -pthread -fopenmp -DGIT_HASH="\"$(git rev-parse --short HEAD)\"" -o solve solve.c -lm -lz    # Compile (-lz: #169 native gzip; -lm: math; -DGIT_HASH: sha-neutral provenance stamp, else the run records git_hash "unknown")
./solve --list-branches              # Show all branches
SOLVE_NODE_LIMIT=10000000000 SOLVE_THREADS=64 ./solve --branch 24 0 0  # Run one branch. SOLVE_NODE_LIMIT is REQUIRED:
                                      # without a budget --branch prints "No time limit - running to completion" and does not return.
./solve --merge                       # Combine the sub_*.bin shards in the CURRENT directory -> ./solutions.bin + solutions.sha256 (cd to the run-dir first)
./solve --validate solutions.bin      # Verify all constraints. NOT "solutions_merged.bin" - that name was published
                                      # for months and --merge has never written it (solve.c:40534-40536).
                                      # A layered run uses ./solve --merge-layers ROOT instead, which writes ROOT/_merged_/solutions.bin.
```

See [solve.c](../solve.c) source for full documentation.

---

*Revision 2026-07-04 (primary-evidence sweep): the d3 100T record count cited in this document was corrected 3,432,399,298 → 3,432,399,297 — a 2026-05-30 doc-pass "correction" divided the file size by 32 without subtracting the 32-byte header; the sha256 anchor `915abf30…` is unaffected. See [CANONICAL_HASHES.md](../documentation/CANONICAL_HASHES.md) §d3 100T.*

---

*Dated notes 2026-11-01 (Codex, gpt-6-astra, final review; [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-35X-I).*

*(1) The boundary-minimum note near the top of this page (then headed "Second novel finding"; CX-37G-L renamed it) points to [HISTORY.md](../documentation/HISTORY.md) "for further 560T findings"; it used to read "for the full §[1]–§[28] dump". The HISTORY entry publishes selected findings only; the full 560T `--analyze` log is not tracked (the 560T run README says so). Two of the selected findings it restates — an overlap coefficient called independence, and a sum of per-position marginal entropies called total entropy — are the readings this page withdrew; HISTORY.md is append-only, so CX-35X-J records the correction there (F07-009#14, F07-009#15).* ⚠ *(Added 2026-12-14, CX-37H-P: the full 560T `--analyze` log is now tracked, with three redactions, at [`runs/20260608_560T_9a968fa2/analyze_v3_560T.log`](../runs/20260608_560T_9a968fa2/analyze_v3_560T.log); the run README describes it.)*

*(2) The per-branch "Nodes explored", "C3-valid" and "Stored" counters in the branch table and the branch details have no archived producing command, commit or receipt; they are transcribed from the earlier 56-branch regime and are not reproducible from this repository. The doc-gate allowlist entries that exempt them now say so (F07-009#8, F07-007#19, F07-014#2).*

*(3) Dated note 2026-11-06 (Codex, gpt-6-astra, F07-014#3; [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-36V-B): the "Sub-branches complete" denominator of the six branch-detail rows for pairs 3, 7 and 11 (both orientations) read 0/54. The archived 2026-04-18 d2 10T checkpoint (`runs/20260418_10T_d2_fresh/checkpoint.txt.gz`) lists **55** distinct second-level sub-branches for each of those six branches and 54 for every other one, so those six rows now read 0/55. The numerators and the other counters in these rows are unchanged; note (2) still applies to them.*
