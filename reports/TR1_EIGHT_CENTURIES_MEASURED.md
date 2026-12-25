# TR-1 — Eight Centuries of Rules, Measured: the Population Scoreboard
*Technical report — not peer-reviewed. Every MEASURED result carries a reproduction command, or says at
the claim that it has none; every proof cited as machine-checked names its certificate or Lean theorem;
claims of scope, attribution and interpretation are argued, not verified. One caveat is structural, and
it frames all the rest: the same author wrote the claims, the software that checks them, and this report
that grades the check. Verification here is independent in mechanism, never in authorship; no
independent party has yet audited or reproduced any of it (METHODS.md §"Authorship independence").*

Methods, environment pinning, statistics conventions, and artifact access: see [METHODS.md](METHODS.md).

## Executive summary

For roughly eight centuries — the span of the *testable design-rule* literature this report measures,
which begins with Zhang Xingcheng 张行成 and Zhu Xi 朱熹 (both 12th c., so the span stands; the
18:18-split credit, corrected 2026-07-30 — see [CITATIONS.md](../documentation/CITATIONS.md#hacker-moore2003)
§"Attributed candidate rules"); structural observation of the sequence itself is far older (the
*Yi Zhuan*; [Yu Fan](../documentation/CITATIONS.md#yufan), 3rd c. CE) — scholars have claimed the King
Wen sequence follows hidden design rules —
almost always by pointing at the sequence and asserting the pattern. This report does what none of that
literature could: it **measures every rule in the inventory catalogued in §2 against the space of orderings** that satisfy
the sequence's core constraints — by unbiased weighted sampling of that space (2×10¹⁰ probes), not by
enumerating it. The result sorts the claims into three kinds. Eight celebrated "design
choices" are **forced** *(qualified 2026-11-06, CX-36X-D: seven of the eight are asserted in the literature; s1 is this project's rule, an algebraic consequence of Schöter's definitions that his paper does not apply to the King Wen ordering. The count stays eight. [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-36X-D.)* — and as of 2026-07-21 all eight are **theorems**, not sampling results (two of the eight, r3 (Radisic 2026) and p1c4 (Schulz 1982, citing Lai Zhide 1599), formalize to extensionally the **same** function of the ordering, so the eight literature rules state **seven distinct** ordering facts — one fact under two separately-published citations; both attributions stand. See TR-1 §3(2)): each is
proven constant on the entire C1 space (every pair-respecting ordering, a superset of the measured
population, so every C1–C5 ordering inherits it), equal to King Wen's value — machine-checked in Lean 4
([lean/C1RuleConstants.lean](../lean/C1RuleConstants.lean)) *(qualified 2026-10-02, Q-943: Lean proves constancy of the `countP` forms defined in that file; identifying them with the registry rules as implemented — `reg_*` in solve.py, `score_registry` in solve.c — is a non-Lean transcription step, so the eight are Lean-proven **modulo a transcription step whose numerical check is `python3 solve.py --c1-constants-check`** *(updated 2026-10-02, Q-944: this read "whose check is attested only"; the command replays the check over 5,455 C1 orderings with 0 deviations)*; see [lean/README.md](../lean/README.md))*. For r4 Lean states the histogram {2:12, 4:12, 6:8} (`c2_hist_const`), not the sum 120; the sum is one line of arithmetic outside Lean. The twenty billion weighted probes that found
no violating ordering are now a consistency check of the predicate code, not the basis of the claim and not a validation of the sampler (§3(2)). (A separate,
additional analytic theorem — the no-5 rule's implication chain, behind McKenna's 3:1 even:odd transition
ratio — was proven earlier and stands; it is not one of the eight.) Forced-ness means they reveal nothing
about the arranger. Others are **typical** — common enough to be unremarkable. A few are **extremely rare as
stated** (down
to roughly one in fifty million — an order-of-magnitude figure at that sampling depth, with the most
specific configurations rare largely by specification rather than principle; see §3's data-like caveat), and King Wen has them. The report culminates in the conflict theorem: the
literature's four strongest rules (the four named-author rules of [TR-2](TR2_THE_RULES_CONFLICT.md), two by Moore and two traced through Schulz; "strongest" is not a scoreboard ranking, on which `ccn8`'s ×3.8M cut outranks Moore parity's ×1,362) **cannot all be satisfied by any C1∩C2∩C4∩C5-valid ordering**, and King Wen sits
exactly where that conflict forces a choice. A follow-up battery (§7) turns the same measurement on the
sequence's most-ignored layer — which member of each pair comes first — where the one literature orientation rule that is neither null nor forced
([Van den Berghe's](../documentation/CITATIONS.md#vandenberghe1999) hand-derived nuclear
rule, c. 1999–2002; Cook's orientation stage and six other rules are null, three McKenna statistics forced, §7) places King Wen at the maximum of King Wen's C4-oriented orientation fiber (29 of 30; freeing the opening orientation admits 30). But that rule is a **fitted
description read off King Wen**, so its perfect score is not independent confirmation of design — the
mechanics and this scoping are in §7. Every number
here can be recomputed except those flagged at the claim as not reproducible from this tree (the ~1-in-25-million joint-profile figure, the 0.03% consistency check's own total, the population fractions' exact digits, the 17-of-19 audit count), and the impossibility results carry machine-checkable certificates.

## Abstract
Structural rules asserted for the King Wen sequence across eight centuries of literature — from
Zhang Xingcheng 张行成 and Zhu Xi 朱熹 (12th c.) and Zhu Yuansheng (13th c.) through [Lai Zhide](../documentation/CITATIONS.md#laizhide) (1525–1604) to Moore, Schulz, [Cook](../documentation/CITATIONS.md#cook2006), [McKenna & Mair](../documentation/CITATIONS.md#mckenna-mair1979),
[Drasny](../documentation/CITATIONS.md#drasny2007), and [Schöter](../documentation/CITATIONS.md#schoter1998) — none of the structural observations are ROAE's (d7's positional form and c2's proxy statistic are this suite's formalisations, §3) — were formalized in the C1–C5 pair representation and
measured against the *entire* constraint-satisfying population (≈1.33×10³⁸ orderings) by unbiased
weighted-Knuth estimation (2×10¹⁰ probes; the instrument reproduced the previously-published total
space size estimate to 0.03% — a consistency check within the same estimator family, since that figure
is itself a Knuth estimate (METHODS §"Canonical quantities", status **estimate**); the absolute validation of
the estimator is TR-11's exact anchors). This converts decades of by-inspection claims into
measured population statistics — to our knowledge for the first time; corrections welcome. The literature's design inventory splits three ways:
**proven forced** (eight literature rules (c2 via the registry proxy for Chan's statistic — §3) stating seven distinct ordering facts — r3 and p1c4 are one predicate under two citations, §3(2) — each now a theorem: constant on the entire C1 space — a superset of the
measured population — equal to King Wen's value, machine-checked in Lean 4 modulo a non-Lean transcription step (§3(2)); their measured 1.0 of
canonical mass in 2×10¹⁰ weighted probes now reads as a consistency check of the predicate code, not a validation of the sampler (§3(2)) — asserted in the literature
as design features) *(qualified 2026-11-06, CX-36X-D: seven of the eight are asserted in the literature; s1 is this project's rule, an algebraic consequence of Schöter's definitions that his paper does not apply to the King Wen ordering. The count stays eight. [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-36X-D.)*, **typical** (e.g., the classical 18:18 split holds in 36.4% of all valid orderings), and
**discriminating as stated** (down to 2×10⁻⁸ for [Schulz's](../documentation/CITATIONS.md#schulz2011) S25–28 trigram configuration — a data-like rule whose rarity is partly specification, not principle; §3). A SAT layer adds
exact decisions: Moore's conjectured "uncorrupted precursor" exists, its minimal repair from King Wen is
exactly 3 slot-edits, and one ordering — the grand unified precursor — perfects Moore's two rules and
Schulz's gender rule simultaneously, a single compatible 3-edit repair of King Wen centered on the literature's own
anomaly loci (a minimum distance, not evidence that any historical deviation was a 3-edit event; §4). And then the ceiling: **the four strongest rules are jointly unsatisfiable** (the conflict
theorem, drat-trim-verified). Perfection was never available; King Wen's profile reads as a trade-off
position — exact on one strong rule, missing the other three by 2 each (measured margins; no
extremal check exists). (All four rules are
KW-descriptive, so scoring well on all four at once is expected rather than an efficiency
result — see §5.)

## Sections
1. **The question and the instrument.** The literature's rules were, with few exceptions (McKenna & Mair's constructed alternatives, §6; [Chan 2026](../documentation/CITATIONS.md#chan2026)'s 100,000 random permutations; scoped 2026-11-11, CX-37C-C), established by inspection of one
   object; population measurement asks how much of the C1–C5-satisfying space (≈1.33×10³⁸ orderings —
   [SEARCH_SPACE_SIZE.md](../documentation/SEARCH_SPACE_SIZE.md)) shares each property. Method: weighted Knuth random probes
   (`SOLVE_KNUTH_SCORE=1`, 2×10¹⁰ probes) — each probe descends by a uniform random child choice and
   stops at a dead end or a leaf (≈0.18 % reach a C1–C5 leaf), weighting a surviving leaf by the product of branching factors; per-leaf rule predicates accumulate weighted
   mass; fractions are ratios of canonical-leaf masses. Consistency check: the instrument reproduced the
   previously-published total space size estimate to 0.03% (agreement within the same estimator family,
   since that figure is itself a Knuth estimate — the
   absolute validation of the estimator is TR-11's exact anchors; that run's own total is not archived, see the Verification Guide). Every formalization was verified to reproduce its registry King Wen value exactly before measurement
   — a source-stated value for 26 of the 31, a KW-derived one for the other five (headline 3) — (Moore's 16/18 with violations at pair
   positions 22–23; rhythm breaks at (7,8) and (22,23)); rule predicates are two-language verified
   (independent C and Python implementations). Caveats stated up front:
   **(a) the KW-value gate constrains each formalization at one point.** Reproducing its registry King Wen value (source-stated for 26, KW-derived for five)
   is the credential every rule here carries, but the measurements live at the other
   ≈10³⁸ orderings, where an off-by-one window, a tie convention or a wrap-vs-linear reading would pass
   every published gate and still produce wrong masses. Two-language agreement does not close this — both
   implementations derive from the same reading of the source — so rule faithfulness sits on rung 2 of
   METHODS' independence ladder ("only the encoder"), and the class has fired once already
   ([CRITIQUE.md](../documentation/CRITIQUE.md) records the widely-quoted 14:2 odd-transition figure as
   the *circular* reading presented as linear, caught by recomputation, not by a KW gate).
   **(b) the reported fractions are fiber-weighted, not uniform over pair orderings.** Fractions are over
   raw orientation-resolved sequences. A rule's *value* is orientation-invariant when it depends only on
   the pair ordering, but its reported *fraction* is not: it is Σ_{P: R(P)} fiber(P) / Σ_P fiber(P), a
   fiber-size-weighted fraction, and fiber size is a function of the pair ordering's transition geometry —
   the same geometry most literature rules score. Fiber size is far from constant: it is 0 for every pair
   ordering admitting no valid orientation and at least 1,720,320 for King Wen's, against a mean of
   ≈1.3×10⁵ over all 31! pair orderings at the C1∩C2∩C4∩C5 layer (|C1∩C2∩C4∩C5| / 31!; at the C1–C5 layer these fractions are taken over, the mean is ≈1.6×10⁴, ≈1.3287×10³⁸ / 31!). These figures should therefore be read as
   weighted-population fractions, and the weighting is not known to be independent of the rules. *(Corrected 2026-08-01: this caveat previously said
   "orientation-invariant rules unaffected", which is true of the predicate's value and false of the
   fraction.)* [Moore's 1989](../documentation/CITATIONS.md#moore1989) rising/falling
   rule is orientation-sensitive by design. **(c) the C1–C5 denominator is itself partly KW-fitted.**
   C2 and C5 are regularities read off the received order and C3's ceiling is King Wen's own value 776
   ([METHODS.md](METHODS.md)), so the reference population against which King Wen is scored is not an
   undisputed null — [TR-8](TR8_REORDERING_REVISITED.md) §2 once called it conservative and since 2026-09-25 records that this is not argued and that the one rule measured under both nulls (gender ≤ 2: 8.80×10⁻⁵ of C1–C5 mass, 1.054×10⁻⁴ of the pair-only null) makes King Wen look rarer against it, not less rare;
   and the same firewall METHODS builds for constraints-as-evidence is not applied to
   constraints-as-denominator. **(d)** strict-form masses near 10⁻⁶ carry ~±10-15% relative sampling
   error at this probe count. ⚠ *(Labelled 2026-09-25, Codex v3 review, V3B-04#7: ±10–15% is an estimate, not a printed error. The run predates the estimator's `se=` field and none of its output is archived, so no per-row error or hit count is on record. Cross-reference added 2026-11-12, CX-37C-I: the archived [`evidence/f11/f11_runA.out`](evidence/f11/f11_runA.out), a 2026-07-04 run at the same 2×10¹⁰ probes, prints every first-wave fraction of §2 to the digits shown (Verification Guide, CX-37C-C); it is not recorded as this run, and its rule lines carry no error or hit count either.)*
2. **The first-wave scoreboard (2026-07-02).**

   | Rule (source) | Fraction of C1–C5 mass | Cut factor | King Wen |
   |---|---|---|---|
   | Pair-positioning parity, strict 18/18 ([Moore 2005](../documentation/CITATIONS.md#moore2005)) | 5×10⁻⁶ | ×200,000 | **fails** (16/18) |
   | Both Moore rules at KW's level (joint) | 1.85×10⁻⁵ | ×54,000 | satisfies |
   | Pair-positioning parity ≥16/18 (Moore 2005) | 7.3×10⁻⁴ | ×1,362 | satisfies (exactly 16/18) |
   | Rising/falling alternation, 0 breaks (Moore 1989) | 6.3×10⁻⁴ | ×1,598 | **fails** (2 breaks) |
   | Rising/falling alternation ≤2 breaks (Moore 1989) | 3.85% | ×26 | satisfies |
   | Final-pair anchor: alternating pair last (Cook 2006) | 7.84% | ×12.8 | satisfies |
   | First 7 pairs cover all 7 levels (Cook 2006) | 12.03% | ×8.3 | satisfies |
   | 18:18 two-part class split (Zhang Xingcheng + Zhu Xi, 12th c.; Hu Yigui 1247; [Hacker & Moore 2003](../documentation/CITATIONS.md#hacker-moore2003); Cook 2006) | 36.4% | ×2.7 | satisfies |

   What this wave establishes: (a) Moore's pair-positioning rule was the strongest first-wave
   discriminator — KW's 16-of-18 compliance is shared by ~1 in 1,362 valid orderings, its joint Moore
   profile by ~1 in 54,000; (b) the two Moore rules are **negatively correlated** (joint mass = 0.66× the
   independence prediction) — parity and rhythm compete, a structure not, to our knowledge, previously observed. *(Interval
   caveat, added 2026-08-01: 0.66 is a ratio of three separately-estimated weighted masses and no
   uncertainty is published for it. Per the §1 caveat, masses near 10⁻⁶ carry ~±10-15% relative sampling
   error at this probe count, so read the direction — joint mass below the independence product — rather
   than the two-figure value, until a per-quantity relerr is published for the ratio.)*
   (c) KW is near-optimal but strictly suboptimal on both Moore rules, and fully-compliant orderings exist
   on each (Moore's "uncorrupted" conjecture confirmed per rule) — so both readings of the pairs-22/23
   anomaly remain live: deliberate/corrupted deviation from a compliant precursor (Moore), or strong
   tendencies rather than exact laws; (d) Cook's final-pair anchor is real but **mostly class structure** —
   the measured 7.84% looks like a ×2.4 enrichment against the naive 1/31 ≈ 3.2258%, but 1/31 is the wrong
   reference: the wrap-parity theorem makes 15 of the 31 non-initial pairs ineligible to close (all 16 even
   pairs are barred from the final slot, and the pure pair, itself even, is already fixed at the opening by
   C4), so the counting baseline is 1/16 = 6.25% — a **reference, not a null**, because reading that
   16-element eligibility *support* as a probability of 1/16 assumes an exchangeability across the 16
   eligible pairs that [TR-7](TR7_CIRCULAR_READING.md) §"The anchors on the circle" does not prove and
   that its own measured wrap-class masses (65.2 / 17.5 / 17.4% for d = 3 / 1 / 5, against the counting
   62.5 / 18.75 / 18.75%) already contradict. Priced against the **measured** 6.52% average of the ten
   d = 3 closers (65.2% / 10), **×2.02 of the apparent enrichment tracks class structure** (6.52 / 3.2258)
   and only **×1.20 is the A₂-specific residual** (7.84 / 6.52); the two compose to 7.84 / 3.2258 = ×2.43,
   the ×2.4 observed. *(Corrected 2026-08-01: this entry priced the anchor against the 1/31 uniform-slot
   null and attributed it to "C5's transition budget favouring a distance-6 closer" — both superseded. Per
   [LITERATURE_RULES_POPULATION_TESTS.md](../documentation/LITERATURE_RULES_POPULATION_TESTS.md), only 4
   of the 16 eligible closers are distance-6-within pairs, so that mechanism cannot carry the main effect;
   it is demoted to at most a candidate mechanism for the residual — ×1.25 as then priced, ×1.20 now.)*
   *(Corrected 2026-09-02: from v1.21 through v1.31 this entry split the ×2.4 as "×1.9 of the apparent
   enrichment is parity-forced (it holds for every C4+C5 ordering) and only ×1.25 is the contingent
   residual", off the counting baseline 1/16 as though it were a null — the split TR-7 v2.3 withdrew
   earlier the same day for converting an eligibility support into a probability — and it said "16 of the
   31 non-initial pairs ineligible", whose own arithmetic gives 1/15, the miscount
   LITERATURE_RULES_POPULATION_TESTS.md corrected on 2026-09-01 without reaching this copy. What the
   theorem forces for every C4+C5 ordering is the 16-pair support, not a ×1.9. Nothing was re-measured:
   7.84%, the 65.2% d = 3 wrap mass and the ten-closer class are figures TR-7 already prints.)*
   (e) the classical 18:18 split is weak as a discriminator (36%) — its significance is historical
   attestation, not statistical rarity.
3. **The extended scoreboard: 31 further rules (2026-07-03 batch, 2×10¹⁰ probes).** The full candidate
   inventory from the Schulz corpus (1990/2011/2016/2018 + the 1982 dissertation's Lai Zhide rules),
   McKenna & Mair 1979, Drasny, and Schöter — 31 rules formalized (two-language verified, **26 of the 31** reproducing its source's stated KW values; the other **five** are KW-derived — MM-T3, MM-T6, C1 and the C2 histogram are **KW-measured anchors**, because
   the registry states only qualitative or percentile expectations for those, and d7's registry value 8 is read off King Wen's own xiaoxi positions, so 8/8 holds by construction
   ([CLAIM_TO_ARTIFACT.md](../documentation/CLAIM_TO_ARTIFACT.md) row 16, 2026-09-07)), measured in one run. ⚠ **[CORRECTED 2026-10-16 — this read "27 of the 31" and
   "four"; the 2026-09-02 note that follows counted the anchors only (Codex gpt-6-astra, final review, F11-008#3, F07-006#5, CAL-011; fast-track batch FT2a, CX-381).]** ⚠ **[CORRECTED 2026-09-02 — this clause claimed the
   provenance for *each* of the 31. `solve.py`'s own comment directly above `REGISTRY_KW_EXPECTED`
   (`solve.py:8096-8100`) says otherwise for four of them, and the 31-entry list below it is what
   `--registry-verify` checks: 31 entries, 4 anchors, so 27. The same wording was corrected in
   [LITERATURE_RULES_POPULATION_TESTS.md](../documentation/LITERATURE_RULES_POPULATION_TESTS.md) on
   2026-08-28; this report was the site that correction did not reach, because here the clause spans a
   line break and is spelled `KW` rather than `King Wen`. No rule, measurement, mass or verdict
   changes — the registry ran and passed on all 31 either way; what changes is what the 31 checks are
   compared *against*. See CORRECTIONS.md]** Three headline findings. **(1) A new strongest
   discriminator — with the data-likeness caveat stated plainly:** Schulz's S25–28 trigram configuration
   — the scoreboard row `ccn4`, id named here since 2026-08-02 so this verdict is findable by the row's
   identifier and not only by its description
   (2011/2016: four consecutive stations sharing the dui top trigram, bottoms = the four "right" trigrams
   in order; stated earlier by [Li Shangxin 2000](../documentation/CITATIONS.md#lishangxin2000), p. 53, who credits Gu Boxu 顾伯叙, 1997 — §6) holds in 2×10⁻⁸ of the population (×5×10⁷) — 2.4 orders beyond the previous champion (×5×10⁷ vs ×2×10⁵ = ×250; corrected 2026-08-01 from "three orders"). Like
   Cook's exact level-3 positions, this is a highly *specific* configuration: its registry classification
   is data-like rather than principled, and it is reported as a measured property, not promoted. The
   exception-co-location meta-rule `ccn8` (both Schulz rules' violation sets sharing the locus S25/26) ⚠ **[CORRECTED 2026-08-28 — "confined" overstates the code, which requires only that the two violation sets SHARE the locus. Measured on King Wen: CC-A2 = {25,26} (confined), but R-S2 = {11,13,14,25,26,32} (not confined). `reg_ccn8`'s predicate is `set(v_a2)=={25,26}` and `{25,26} <= v_s2`, and its docstring already says "share the locus". The 2.6×10⁻⁷ population figure comes from the correct predicate and is UNAFFECTED. See CORRECTIONS.md]** measures 2.6×10⁻⁷
   (×3.8M) — the anomaly locus itself is population-rare. **`ccn8` carries no data-like/principled
   verdict**, here or anywhere in the suite; nor do the remaining sampled rows of the §3 table. That is
   stated rather than left implied: `d7` (2026-08-01) and `ccn4` were each classified only after being
   named individually, so an unclassified row is the default state of this scoreboard, not a residue. **(2) Eight literature rules are consequences of
   the constraint system — proven, not sampled (upgraded 2026-07-21)** *(qualified 2026-11-06, CX-36X-D: seven of the eight are asserted in the literature; s1 is this project's rule, an algebraic consequence of Schöter's definitions that his paper does not apply to the King Wen ordering. The count stays eight. [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-36X-D.)*: all eight rules that measure at
   1.0 of canonical mass (mmt4, p1c4, s1, s6, r3, r4, r5, c2 — including three consequences of
   [Radisic's](../documentation/CITATIONS.md#radisic2026) optimality structure) are now **theorems**. Each
   depends only on the unordered pair-partition, which C1 fixes, so each is constant on the *entire C1
   space* — a superset of the C1–C5 population, hence a fortiori equal to King Wen's value on every C1–C5
   ordering. Machine-checked in Lean 4 ([lean/C1RuleConstants.lean](../lean/C1RuleConstants.lean)) *(qualified 2026-10-02, Q-943: Lean proves constancy of the `countP` forms defined in that file; identifying them with the registry rules as implemented — `reg_*` in solve.py, `score_registry` in solve.c — is a non-Lean transcription step, so the eight are Lean-proven **modulo a transcription step whose numerical check is `python3 solve.py --c1-constants-check`** *(updated 2026-10-02, Q-944: this read "whose check is attested only"; the command replays the check over 5,455 C1 orderings with 0 deviations)*; see [lean/README.md](../lean/README.md))*; the
   r4/r5 threshold forms hold because the C1-fixed within-pair HD histogram {2:12, 4:12, 6:8} (which is
   c2) sums to a total pairing cost of exactly 120 (= r4's ≤120 threshold, met with equality). Their
   zero-violation 2×10¹⁰-probe readings — previously reported only as "empirically forced to the
   estimator's precision", since sampling cannot distinguish mass 1 from mass 1−ε — are a consistency check of the predicate code, not a validation of the
   instrument: a predicate constant on every leaf reads 1.0 under any weighting, so these readings test neither the sampler's coverage nor its weights (the estimator's calibration against exact counts is [TR-4](TR4_SIZE_OF_THE_SPACE.md) §"Estimator calibration against exact ground truth"; "now validate the instrument end-to-end" until 2026-11-11, CX-37C-C). They do not carry the claim. A separate, additional analytic theorem — the no-5
   rule's implication chain, behind [McKenna's](../documentation/CITATIONS.md#mckenna-mckenna1975) 3:1
   even:odd transition ratio, the first literature rule proven forced — is distinct from these eight and
   stands unchanged. Several more rules are near-forced (0.95–0.9998); those remain sampling results. **(3) The xiaoxi-placement row `d7` is DATA-LIKE, and its "maximality" is
   an artefact of its own specification (classified 2026-08-02; this replaces the earlier reading, which
   called KW's 8/8 "a genuine extremal property").** `d7` counts how many of the 12 xiaoxi (waxing-waning)
   hexagrams occupy eight *hard-coded slots* — 0-based 18, 19, 22, 23, 32, 33, 42, 43. Those eight are
   verifiably eight of King Wen's own twelve xiaoxi slots (KW's full set is 0, 1, 10, 11, 18, 19, 22, 23,
   32, 33, 42, 43; the four omitted are pairs #1-2 and #11-12). So the statement carries **eight borrowed
   degrees of freedom**, KW's 8/8 is guaranteed by construction rather than discovered, and 8 is the
   functional's range ceiling — a count over eight slots — not an empirically located population maximum.
   Slide the same eight-slot window by 1–5 positions and KW scores 4, 0, 1, 2, 1: the slot choice is doing
   all of the work. Under [METHODS](METHODS.md) §"Data-like vs principled" (≥1 borrowed dof → data-like)
   the row is data-like, and the 1.7×10⁻⁴ mass is priced as specification, not as evidence of design.
   **Attribution is also split, and narrowed.** What [Drasny](../documentation/CITATIONS.md#drasny2007)
   and [Schulz & Cunningham](../documentation/CITATIONS.md#schulz-cunningham1990) state is the *identification*
   of the xiaoxi — which hexagrams they are, by monotone yang-line accumulation. That is a claim about
   bit-patterns, true of every ordering, so it is not an ordering constraint and has no rarity. The
   positional predicate measured here is **this suite's own formalization**, and is classified as ours;
   Drasny's group B is defined by hexagram structure, not by King Wen slot indices. (Schulz's separate
   xiaoxi *placement* rule — the 1/13/25 trisection, which [CITATIONS.md](../documentation/CITATIONS.md#li2008) credits to Li Shangxin alongside Schulz — is a distinct row, `rs1`, and is **not** classified
   by this entry; it needs its own dof count.) `d7` is
   retained as a measured row, not promoted, and no design inference rests on it. Full table (fraction of canonical mass; KW satisfies each at its
   measured level by construction of the threshold forms; the eight **1.0 (theorem)** entries are the
   proven C1 constants of (2) — exact by theorem, not estimates): rs1 6.6×10⁻⁴ · rs2 3.0×10⁻³ (max seen 26/26 vs
   KW 20) · ccn1 3.4×10⁻⁵ · ccn2 1.5×10⁻³ · ccn3 6.6×10⁻⁶ · **ccn4 2×10⁻⁸** (*data-like* — see headline 1) · ccn6 0.427 · ccn7 1.1×10⁻³
   · **ccn8 2.6×10⁻⁷** · c2011n1 0 hits in 2×10¹⁰ probes (starvation — no bound, METHODS §Statistics conventions) · c2011n2 5.9×10⁻⁵ · c2011n4 1.1×10⁻² · mmt3 0.953 (min
   Gray-transitions seen 0 vs KW 4) · mmt4 **1.0 (theorem)** · mmt5 0.9998 · mmt6 0.993 ·
   p1c4 **1.0 (theorem)** · p2c3 6.7×10⁻² · p2c4 1.0×10⁻³ · p2c5 2.3×10⁻³ · p2c6 4.1×10⁻⁴ · d4 5.7×10⁻⁴
   · d7 1.7×10⁻⁴ (KW 8/8 — *data-like*: 8 borrowed dof, 8 is the range ceiling; see headline 3) · s1 **1.0 (theorem)** · s6 **1.0 (theorem)** · m2 8.0×10⁻² ·
   r3 **1.0 (theorem)** · r4 **1.0 (theorem)** · r5 **1.0 (theorem)** · c1 6.6×10⁻² (min deviation seen
   4 vs KW 24) · c2 **1.0 (theorem)**. Wrap-distance finals: d1 = 17.5%, d3 = 65.2%, d5 = 17.4% of
   the full space (the 560T slice contains zero d5 records in 10.5B — see [TR-7](TR7_CIRCULAR_READING.md) / [CIRCULAR_KING_WEN.md](../documentation/CIRCULAR_KING_WEN.md)).
   **Deep-tail caveat (travels with the smallest figures; details in [METHODS.md](METHODS.md)):** below
   ~10⁻⁷ per-probe hit rates the estimator's CIs degrade (low effective sample size, right-skewed
   weights). ccn4 (2×10⁻⁸) and ccn8 (2.6×10⁻⁷) are weighted fractions of mass, not per-probe hit rates, so that threshold does not apply to them directly, and no hit count or CI is on record for either; read them as order-of-magnitude figures, not point
   estimates (until 2026-11-12, CX-37C-I this read them against the per-probe threshold: "— read ccn4 (2×10⁻⁸) and ccn8 (2.6×10⁻⁷) as order-of-magnitude figures"), and c2011n1's "<10⁻⁹ (0 hits)" as sampling starvation, not a bound.
4. **SAT-decided exactness: the precursors and the 3-edit repairs.** Population fractions are statistical; a
   SAT layer (`sat.py`, encoding derived from solve.py's constraint definitions, external kissat solver,
   DRAT certificates) adds *exact* decisions. (a) **Moore's conjectured fully-compliant ordering exists —
   here is one:** an explicit C1–C5-valid sequence satisfying his 2005 parity rule 18/18 AND his 1989
   rhythm rule with 0 breaks, differing from King Wen only by swapping the pairs in slots 22 and 23 (his anomaly; slots counted from 1) and then
   reversing the within-pair order of the pairs that end in slots 8 and 23 — King Wen's pairs 8 and 22 ("flipping two within-pair orientations (pairs 8 and 23)" until 2026-11-11, CX-37C-C; read as King Wen's pair 23, the recipe breaks C2 and C5), complement-distance sum 776 — C3 at the same
   ceiling as KW. Moore (1989) judged the bare 22/23 swap "too simplistic" because it leaves the rhythm
   broken; the two orientation flips complete the repair. (b) **The minimal repair is exactly 3
   slot-edits** — SAT-decided: no ordering within 2 slot-edits of KW achieves joint compliance (UNSAT, a
   fortiori under C3), and 3 suffices. (c) **Schulz's gender rule** ([Schulz 1990](../documentation/CITATIONS.md#schulz1990-motifs); exception first noticed
   by Zhu Yuansheng, 13th c.; strict form had 0 hits in 36M samples — *flagged 2026-08-01 as unsourced:
   no null, sampler or source run was ever recorded with that figure, and it is not consistent with the
   suite's later measurement of the strict gender rule at ≈10⁻⁶ of canonical mass
   (`reports/evidence/f11/RESULTS.md`, RUN C2) — if those 36M draws were canonical, that mass predicts
   ≈36 hits, not 0; treat the strict form as population-rare at order 10⁻⁶ and the 36M figure as
   withdrawn pending a stated null*) is perfectly satisfiable, and its
   minimal repair is ALSO exactly 3 edits — a swap of the adjacent pairs at slots 21/22 (= class positions
   25/26, precisely the Zhu Yuansheng/Schulz exception locus) plus one orientation flip. (d) **The grand
   unified precursor exists:** one ordering satisfies ALL THREE literature rules perfectly — Moore's 2005
   parity (18/18), Moore's 1989 rhythm (0 breaks), and Schulz's 1990 gender rule (0 violations) — again
   C1–C5-valid at C3 = 776. (e) **The grand minimal repair is exactly 3 slot-edits** (a fortiori ≥3; 3
   achieved): an orientation flip at slot 7, an adjacent-pair swap at slots 21/22, and the orientation
   reversal of the pair that swap moves into slot 22 (binary (31,62) → (62,31); 0-based slots). ⚠
   **[RECIPE CORRECTED 2026-09-24 (v1.34; Codex V3A-087#3, Q-742) — this read "an orientation flip at
   slot 7 and an adjacent-pair swap at slots 21/22", which leaves one rhythm break: executed with the
   archived scorers (`reports/evidence/f11/f11_events.py`), that recipe scores (parity, rhythm, gender) =
   (0, 1, 0) whether "slot 7" is read 0- or 1-based, and adding the slot-22 reversal gives (0, 0, 0),
   C1–C5-valid at C3 ≤ 776 — the archived k = 3 hits in `f11_events.json` (swap 21, flips {6, 22} or
   {7, 22}). The edit count is unchanged: the reversal falls on a slot the swap already touched, so
   it is still 3 slot-edits.]** The three rules'
   minimal repairs are not merely equal-sized — they are *compatible*: a single 3-edit witness completes all
   three at once. If any corruption/precursor reading of the literature is right, the deviation could have been
   as small as 3 edits — the SAT results establish the minimum, not the event — and every independently-observed anomaly (Moore's pairs 22–23, Zhu Yuansheng/Schulz's
   stations 25–26) is a shadow of it. Standard caveat: witnesses produced by a solver seeded with King
   Wen's variable order are biased toward KW-like repairs; minimality (3) is exact, the specific repair
   need not be unique. Also SAT-verified: the parity-alternation theorem over the full space (a mechanized
   *corroboration* of the counting step, **not** a third independent verification — the prose proof and the
   Lean-checked lemmas are the two independent legs; "≤14" and "≥16" both
   UNSAT under C1+C2+C4+C5) ⚠ **[CORRECTED 2026-09-02, prose batch P37 — this ranked the SAT check as a third
   verification independent of the prose proof and the Lean-checked lemmas (the retired wording is
   registered in RETRACTED_PHRASES.tsv; it is not restated here, so GATE 3 binds this site too). The 2026-08-29 retraction carried at
   [TR-6](TR6_PARITY_SKELETON.md) §Abstract established that the SAT leg is NOT independent of the prose
   leg: `BETWEEN_MULTISET` forces 2(d=1)+13(d=3)=15 odd-distance slots, so both targets are refuted by
   C5's cardinality clauses alone, and the encoding assumes the alternation-to-odd-distance bridge that
   the Lean leg proves. The retraction reached README.md, CLAIMS_DECIDED.md, CLAIM_TO_ARTIFACT.md and
   LITERATURE_RULES_POPULATION_TESTS.md but not this site, which spans a line wrap and was invisible to
   every line-based grep for it. The THEOREM, the DRAT certificates and every figure here are
   UNAFFECTED. See CORRECTIONS.md]**; joint-strict population size (pinned-walk estimate) ≈1.13×10²⁹ orientation-explicit (raw) orderings (95% CI [1.09, 1.17]×10²⁹; relerr 1.66%) ⚠ **[CORRECTED 2026-08-28 — the ±4.7% was a PREREGISTERED ANCHOR TOLERANCE BAND, not an error bar: `reports/evidence/f11/compute_f11_bf.py:85` names its check "Moore-joint size outside the +/-4.7% anchor band". The published 1.13×10²⁹ comes from `reports/evidence/r11/r11_moore_strict.out` (`est=1.131036e+29`, 95%CI [1.0942e+29, 1.1679e+29], relerr 1.66%), NOT from `f11_runB.out`, which reports 1.16583e29. See CORRECTIONS.md]**. The encoder round-trip validation's first solver model, pleasingly, is King Wen
   itself.
5. **The conflict theorem (2026-07-04, SAT-decided, drat-trim verified): perfection was never available.**
   The literature's four strongest rules are **jointly unsatisfiable**: no C1∩C2∩C4∩C5-valid ordering achieves
   Moore's 2005 parity (18/18), Moore's 1989 rhythm (0 breaks), the Schulz gender rule (0 violations), and
   the Schulz S25–28 trigram configuration simultaneously (UNSAT under C1+C2+C4+C5, hence a fortiori with
   C3; certificate checked by drat-trim). ⚠ *(reworded 2026-11-14, CX-37C-Y: this read "independently verified".)* The pieces fit together sharply: King Wen satisfies the
   trigram configuration **exactly**, and misses the other three by (16/18,
   2 breaks, 2 violations) ⚠ **[CORRECTED 2026-08-28 — "minimal" is UNSUPPORTED: `reports/evidence/f11/f11_runA.out` carries `f11_hist 1 1 0` and `f11_hist 2 1 1`, both componentwise better than KW's `2 2 2` with nonzero mass, and the histogram is not CC-N4-conditioned so no extremal check exists. See CORRECTIONS.md]**; the 3-edit grand precursor satisfies those three **perfectly** — and breaks
   the trigram configuration. Both cannot be had: **the rules compete**, and any ordering must choose
   which to satisfy. Consequence for the corruption hypothesis: an "uncorrupted precursor" perfect under
   the **strict, zero-exception forms** of the literature's full rule inventory **never existed** (scope: the SCOPED note at the end of this paragraph — no claim is made for the gender rule's source-stated exception form) — the corruption reading survives only in the
   restricted sense (perfect under Moore's two rules alone, breaking the trigram structure KW keeps). King
   Wen's profile now reads naturally as a **trade-off position**: exact on one strong rule, missing the
   other three by 2 each — a measured margin, with no extremal check (see the correction marker
   earlier in this paragraph; "minimally imperfect" asserted the same unsupported extremal property and is withdrawn here
   too). All four rules are KW-derived — selected because King Wen exhibits them, even
   where their form is general — so King Wen
   scoring well on all four at once is expected rather than an efficiency result (nearness to their joint Pareto frontier is unverified: no extremal check exists); the
   ~1-in-25-million figure (unreproduced — see the sourcing flag that follows; qualified 2026-11-11, CX-37C-C) **describes** how population-atypical that joint profile is under KW-fitted
   rules, and is not a measure of design efficiency (no arbitrary-rule-bundle baseline exists to read it
   against). *(Sourcing flag, added 2026-08-01: the ~1-in-25-million figure (≈4×10⁻⁸) is carried from the
   v1.14 pass with **no derivation, probe count, CI or verification command anywhere in the repo**, and it
   is not reconstructible from the published masses. No probe or hit count is recorded for it, and a weighted fraction is not a per-probe hit rate, so
   §3's deep-tail caveat (stated in per-probe hit rates) cannot be applied to it either way ("it also sits below the ~10⁻⁷ per-probe hit rate at which §3's deep-tail caveat says to read figures as order-of-magnitude only" until 2026-11-11, CX-37C-C); with no CI on record, the two significant
   figures are unearned. Treat it as an unreproduced figure until a regeneration command is published;
   what would settle it is a stated joint-profile predicate plus a run of
   `SOLVE_KNUTH_SCORE=1 ./solve --estimate-knuth <probes>` reporting its mass with a CI.)* The usual caveat travels with this: the trigram configuration is a
   data-like rule (highly specific); the theorem is about the **strict, zero-exception forms** of the
   literature's rules as implemented (`sat.py`'s `moore-strict` and `rc4-strict` encodings). ⚠
   **[SCOPED 2026-09-24 (v1.34; Codex V3A-087#7, Q-742) — this sentence said the theorem covers the
   rules in their authors' own formulations (registered as RP-6086b15a). The sources state the gender rule with one
   admitted exception pair at adjacent class positions (the convention-stability note in
   [LITERATURE_RULES_POPULATION_TESTS.md](../documentation/LITERATURE_RULES_POPULATION_TESTS.md)); the certified conflict is of the strict forms, and no claim is made
   here for the source-stated exception form.]** Certificate chain: all four UNSAT proofs (alt-le-14, alt-ge-16, moore-strict-near-2,
   rc4-strict-near-2) plus the conflict-theorem CNF check `s VERIFIED` under drat-trim against regenerated
   CNFs (2026-07-03); the conflict encoding is two-way validated (ccn4-kwtest SAT, rc4-kwtest UNSAT).
6. **Attribution, lineage, and what is claimed.** Every rule is credited to its source, with lineage where
   it runs deep: the pair structure itself is attested to **[Yu Fan](../documentation/CITATIONS.md#yufan) (164–233 AD)** (pangtong/fandui, via Li
   Dingzuo); the 36-unit consolidation to the 张行成/朱熹/胡一桂 → 來知德 lineage ending with **Lai Zhide (1525–1604)** (via [Schulz 1982](../documentation/CITATIONS.md#schulz1982); the earlier statement of the 8+28=36 *count* — not the consolidation — by Shao Yong (11th c.) is **confirmed first-hand as of 2026-08-27** and applied 2026-08-29 in [CITATIONS.md](../documentation/CITATIONS.md#shaoyong), superseding the "second-hand, unconfirmed" hedge recorded here 2026-08-21; Lai Zhide's place as that lineage's terminus is unchanged, [LITERATURE_RULES_POPULATION_TESTS.md](../documentation/LITERATURE_RULES_POPULATION_TESTS.md) §Attribution); the 18:18 split to
   **Zhang Xingcheng 张行成 and Zhu Xi 朱熹 (Song, 12th c.)** and **Hu Yigui (b. 1247)** — attribution
   corrected 2026-07-30 per the [Li Shangxin 2008](../documentation/CITATIONS.md#li2008) first-hand
   pass (the prior credit was unsupported by Li's treatment; see CITATIONS.md §Classical sources) —
   modern treatment **[Hacker & Moore 2003](../documentation/CITATIONS.md#hacker-moore2003)**; the
   pair-positioning parity rule and rhythm rule to **Moore ([2005](../documentation/CITATIONS.md#moore2005), [1989](../documentation/CITATIONS.md#moore1989))**, building on the *Dazhuan*
   odd=Heaven/yang attribution; the gender/position-parity rule (measured at ×11,364 — under this project's "≤2 violations anywhere" relaxation, [TR-9](TR9_PRICING_THE_CONSTRAINTS.md) §2 fn⁸ — in the companion
   registry) originates with **Schulz 1990** — attribution corrected 2026-07-03 upon first-hand reading
   (Cook had been credited as primary) — elaborated by **Cook 2006**, its single exception first
   recognized by **Zhu Yuansheng (13th c.)** per [Schulz 2018](../documentation/CITATIONS.md#schulz2018) fn. 42; the trigram configuration to
   **Schulz 2011/2016**, stated earlier by [Li Shangxin 2000](../documentation/CITATIONS.md#lishangxin2000) (p. 53), who credits the core observation to Gu Boxu 顾伯叙 (1997); further rules to **McKenna & Mair 1979**, **Drasny**, and **Schöter**. McKenna &
   Mair 1979 are also an early case of the idea driving this methodology: evaluating King Wen against an
   explicitly constructed alternative rather than by inspection alone (McKenna & McKenna 1975 report an earlier comparison with random pair-constrained sequences). ROAE's contribution is
   formalization + measurement (+ the SAT decisions), to our knowledge the first population-scale
   measurement of this inventory — corrections welcome via CITATIONS.md. Honest closing caveats: rule
   classes differ in kind — forced rules explain nothing beyond C1–C5; data-like rules (exact
   positions/configurations, e.g. ccn4, Cook's level-3 positions, and d7 — classified 2026-08-02, §3
   headline 3) carry rarity that is partly specification, not principle; no single rule approaches uniqueness, and neither does any joint measurement made — Moore's two strict rules (§4's joint-strict population, `SOLVE_KNUTH_MOORE_STRICT`, still holds ≈1.13×10²⁹ orientation-explicit (raw) orderings), both Moore rules at King Wen's level (§2, 1.85×10⁻⁵ of C1–C5 mass) and TR-2's triple-strict population
   (≈4.5×10²⁵); for scale, the full C1–C7 space holds ≈5.2×10³¹ orderings; no joint measurement over the whole inventory exists. Accordingly **none is promoted into the formal constraint
   system**; they are measured properties of King Wen's position in the population, with
   attestation recorded for each; of these rules only the Schulz gender rule has a description-length entry, in [TR-9](TR9_PRICING_THE_CONSTRAINTS.md) §2, whose statement cost TR-9 labels underived (fn⁹) ("with description-length and attestation recorded for each" until 2026-11-11, CX-37C-C).
7. **The orientation layer, measured (2026-07-05; re-scoped + pair-only re-check 2026-07-26).**
   Everything above concerns which pair goes where — the population fractions range over both orientations of every placed pair (§1(b)), while King Wen's own rule values are read at its received orientations, on which the Moore rhythm and CC-N4 scores do depend. A
   final pre-registered battery measures the layer the literature has almost entirely ignored — **which
   member of each pair comes first**. Of the 32 within-pair orientation choices, slot 0 is fixed by
   **C4's definition** *(re-scoped 2026-07-26: the earlier text said "forced (Theorem 6)" — that
   theorem is retracted as false; C4's orientation is definitional — this project's convention, not a
   classical attestation, since the Xugua attests that the {Heaven, Earth} pair opens and not the
   order within it (narrowed 2026-09-01); and complementation is an exact symmetry of C1∩C2∩C3∩C5 — see [lean/KingWen.lean](../lean/KingWen.lean)
   and CLAIMS_DECIDED's corrections ledger)*, leaving 31 binary choices; conditioning on King Wen's
   pair sequence, exact enumeration shows the constraints leave a valid orientation **fiber of exactly
   1,720,320 vectors** — the **C4-oriented fiber**, the battery's frozen dispositive null
   (= 3·5·7·2¹⁴ ≈ 2^20.7 — far below the naive 2³¹; 30 of the 31 bits vary somewhere in the fiber, and
   slot 30, hexagrams 61/62, is the only additionally forced bit). Under the **pair-only reading of
   C4** (opening pair {0, 63}, orientation free) the fiber is exactly **2,703,360 vectors**
   (1,720,320 opening (63, 0) + 983,040 opening (0, 63)); the full battery was re-run on that larger
   fiber on 2026-07-26 — the seven null verdicts and two of the three forced rows survive unchanged,
   and the changes are confined to rows 8 and 11 (detailed below). This already corrects our own earlier
   gloss that orientation "appears to be a free choice at each pair": the freedom is real but coupled and
   ~20.7 bits, not 31. Eleven functionals were frozen before measurement (operator-attested: the protocol is private, and its 2026-09-04 escrow in [PREREGISTRATION_ESCROW.md](../documentation/PREREGISTRATION_ESCROW.md) fixes its bytes at the freeze commit, not its timing; qualified 2026-11-11, CX-37C-C) ([Bonferroni](../documentation/CITATIONS.md#bonferroni1936) N = 11; two-sided
   atom-inclusive p; the exact fiber is the dispositive null; all results published regardless of
   outcome), each anchored to a named author's idea:

   | # | Functional (source) | KW | Exact fiber p (two-sided) | Verdict |
   |---|---|---|---|---|
   | 1 | Correct-line lead — Cook 2006's `sO` orientation stage | 15/32 | 9.499×10⁻² | null |
   | 2 | Rising count — Moore 1989 (reproduces his own 10R/8F) | 10/18 | 0.8144 | null |
   | 3 | Rising/falling alternation — Moore 1989 rule K-8, **as adapted** in `f5_ground_truth.py` (see note below the table) | 10/17 | 0.6972 | null |
   | 4 | Yang-heavier member leads — the *Dazhuan*/Xici yang-precedence reading, via Cook 2006 (Schulz 1990 quotes the Xici passage but his own placement statement runs the opposite polarity — the negative-balance unit leads; at 2/4 the functional is polarity-symmetric, so the verdict is identical under either reading) | 2/4 | 0.6667 | null |
   | 5 | Order-true mirror links — [Davis 2012](../documentation/CITATIONS.md#davis2012) | 7/12 | 0.8214 | null |
   | 6 | Binary-larger member leads — the [Shao Yong](../documentation/CITATIONS.md#shaoyong) / [Leibniz 1703](../documentation/CITATIONS.md#leibniz1703) axis | 17/32 | 1.0 | null |
   | 7 | Orientation-string alternation — [Chan 2026](../documentation/CITATIONS.md#chan2026)'s anti-habituation axis, transported | 13/31 | 0.3732 | null |
   | 8 | Greedy smooth entry — McKenna & McKenna 1975 | 23/31 | constant on fiber | **forced** |
   | 9 | Placement of the unique between-pair 6 — McKenna & McKenna 1975 | 18 | constant on fiber | **forced** |
   | 10 | Span of the two between-pair 1s — McKenna & McKenna 1975 | 4 | constant on fiber | **forced** |
   | 11 | **Nuclear orientation rule — Van den Berghe c. 1999–2002** | **29/30** | **1.3951×10⁻⁵**† | **fiber maximum (fitted description)** |

   ⚠ **[ROW 3 ADAPTATION STATED 2026-09-24 (v1.34; Codex V3A-087#2, Q-742) — two scorers for Moore's
   1989 rhythm rule ship in this repository and they differ. Row 3 is `rf_alt` in
   `reports/evidence/f5/f5_ground_truth.py`: it drops complement and non-directional pairs and counts
   alternations between consecutive *surviving* directional symbols, so an exempt pair is skipped over.
   The scorer behind TR-2's (2, 2, 2) is `rhythm_breaks` in `reports/evidence/f11/f11_events.py`, which
   treats an exempt pair as an interruption and resets the comparison there. Row 3's p = 0.6972 is for
   the first form only. It has not been re-enumerated under the second here, so this row is not a
   measurement of "Moore's rule" as distinct from this adaptation of it.]**

   † The row-11 p-values are **descriptive, not graded** against the family or global observable bars:
   Van den Berghe's functional was fitted to King Wen, so a p-value on the object it was fitted to carries
   no design inference — the same discipline applied to the D-B1 fitted template in [TR-10](TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md) §3b.
   The numbers are recorded for completeness; see the scoping paragraph below.

   *Scope of the table (re-scoped 2026-07-26):* all tabulated p-values are exact over the
   **C4-oriented fiber** (N = 1,720,320) — the battery's frozen null. On the pair-only-C4 fiber
   (N = 2,703,360) the 2026-07-26 re-run leaves every null verdict null (the smallest p, row 1,
   two-sided 9.499×10⁻² → 9.171×10⁻²; the largest shift is row 4's, 0.667 → 0.982, and row 7 moves to 0.347 — all far from
   any gate), rows 9–10 stay forced, row 8 becomes slot-0-determined (below), and row 11's
   descriptive values become P(X ≥ 29) = 30/2,703,360 = 1.1097×10⁻⁵ one-sided / 2.2195×10⁻⁵
   two-sided, with the fiber maximum rising to 30 (below).

   Rows 9–10 join the forced class of §3: two of McKenna's difference-wave statistics turn out to be
   **constant across the entire pair-only fiber** (all 2,703,360 valid orientation vectors, both
   opening orientations — re-checked 2026-07-26) — given the pair sequence they measure constraint
   geometry, not an arranger's orientation choice. Row 8 (greedy smooth entry) is constant at 23 on
   the C4-oriented fiber but takes exactly the value 24 on every reversed-opening vector: it is a
   deterministic function of the single C4-orientation bit — still no orientation freedom expressed
   anywhere in the fiber, but "forced" only relative to the defined opening *(re-scoped 2026-07-26;
   the earlier text grouped it with rows 9–10 as fiber-constant, which was true only of the
   C4-oriented fiber)*. Rows 1–7: seven literature-anchored orientation ideas,
   from Cook's correct-line stage (the one explicit within-pair orientation rule in the modern academic
   literature) through Moore's rising/falling system (our count reproduces his published 10R/8F exactly)
   to the classical yang-precedence reading, are all **null** — typical of the choices actually (two-sided exact-fiber p ≥ 0.09 on both fibers, table above; ⚠ 2026-09-25, Codex v3 review, V3B-04#28: this read "dead-typical", which was not defined)
   available. The orientation layer is not decorated with weak echoes of the ordering rules; it is silent
   on every tested axis but one: of the eleven frozen functionals, seven are null, three forced (constant on the C4-oriented fiber), and one, Van den Berghe's fitted nuclear rule, sits at that fiber's maximum ("on every axis but one" until 2026-11-11, CX-37C-C).

   **The one non-null axis: a fitted description at the fiber ceiling — Van den Berghe's nuclear rule.**
   Around the turn of the millennium, D.H. Van den Berghe — working independently and
   publishing on the open web (c. 1999–2002) — proposed a nuclear-hexagram decision procedure predicting
   which member of each pair comes first, and reported that King Wen follows it in 29 of the 30 pairs it
   addresses, with one declared exception (hexagram pair 3/4). Both halves of his claim verify exactly —
   and exact enumeration sharpens both in his favor, **on the C4-oriented fiber** *(scope made explicit
   2026-07-26)*. King Wen's agreement count of 29 is the **maximum
   attained anywhere on the C4-oriented fiber**: exactly **12 of 1,720,320** vectors reach 29 (King Wen
   among them; exact P(X ≥ 29) = 6.9754×10⁻⁶ one-sided), and **none reaches 30** — given the received
   opening orientation, which C4 fixes by definition, perfect agreement is
   unattainable, so an exception is **forced** — though not his particular one ⚠ *(corrected 2026-09-25: with pairs 3/4 and 5/6 both orientation-reversed the ordering stays C1–C5-valid at C3 = 776 and still scores 29, the miss moved off 3/4; `sat.verify_seq` and `solve.vdb_nucorient`; CITATIONS.md's Van den Berghe entry was corrected the same way on 2026-09-07. Codex v3 review, V3B-04#29)*:
   no valid orientation of King Wen's pair sequence *keeping the (63, 0) opening* satisfies all 30
   predictions. The 2026-07-26 pair-only re-check locates where the impossibility lives: on the
   **pair-only-C4 fiber** (2,703,360 vectors, both opening orientations) exactly **2 vectors attain
   30/30** — both open (0, 63), and the minimal one is King Wen with precisely the opening pair and
   pair 3/4 (**his own declared exception**) orientation-reversed (the second additionally reverses the
   final pair); fiber-wide P(X ≥ 29) = 30/2,703,360 = 1.1097×10⁻⁵ one-sided. The exception is therefore
   forced **within King Wen's pair order by the received Heaven-first opening**, not by the pair geometry alone — another pair order under the same (63, 0) opening scores 30/30 (King Wen's second and third pairs exchanged, the second reversed in its new slot: C1–C5-valid, C3 = 776; "forced **by the received Heaven-first opening**" until 2026-11-11, CX-37C-C) — the received
   text's one deviation from his rule is exactly what C4's definitional orientation makes unavoidable *for King Wen's pair sequence*.
   That clarifies the
   rule's standing — under the received opening it is not "almost perfect"; it is **perfect up to
   impossibility**. The unconditional
   population is silent rather than corroborating (zero hits is sampling starvation, not a bound — METHODS; ⚠ corrected 2026-09-25, this read "concurs"): zero mass at ≥ 29 in ≈3.6×10⁶ weighted **canonical** (C1–C5) leaves
   (2×10⁹-probe run, `leaves_canonical_C1C5` hit rate 0.0018 in `reports/evidence/f5/f5_tier1.out`).
   *(Corrected 2026-08-01: this read "≈2.9×10⁷ weighted valid-sequence leaves", which is the C3-free
   `leaves_C1C2C4C5` count — an 8× overstatement of the sample the F5 scorer actually saw. `score_f5`
   runs inside the C3 gate and its masses are normalised by canonical mass, so the canonical count is the
   right depth. Note also that a raw leaf count is not the effective sample size for a weighted estimator:
   METHODS defines n_eff,rel = 1/relerr², which is far smaller.)*
   Credit where it is due: Van den Berghe **found** this regularity, a quarter-century ago and without
   any of this machinery; ROAE's contribution is to operationalize it, enumerate its null exactly, and
   locate it in the population — the finding is his, the measurement is ours. It is of a piece with his
   work overall: our audit of his web-published reconstruction verified 17 of 19 checkable claim-groups
   exactly, with his two self-declared exceptions falling precisely where computation finds the misfits. ⚠ *(2026-09-25, Codex v3 review, V3B-04#31: that audit is a private working record. Its 19 claim-groups are not listed in this repository, so the 17-of-19 count cannot be checked from the tree.)*

   The honest scoping travels with the result — and it is decisive about how the number may be read.
   Van den Berghe derived the rule *from* King Wen, so King Wen's placement on the rule's own scale is a
   **fitted-description property, not an evidential test**: a p-value on the object a statistic was fitted
   to is descriptive, and per the standing extraction-circularity policy (the same discipline applied to
   the D-B1 fitted template in [TR-10](TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md) §3b) **no family- or
   global-ledger p-grading is attached to it.** What the exact fiber establishes descriptively is sharp:
   King Wen's agreement count of 29 is the **maximum attained anywhere on its 1,720,320-vector
   C4-oriented orientation
   fiber** (exactly 12 vectors reach 29, none reaches 30), so the described configuration sits at that
   fiber's
   ceiling and carries ≈17.1 bits of atypicality (≥ ~14 after discounting the rule's ~2–3 fitted degrees
   of freedom) out of the layer's ≈20.7-bit budget. ⚠ *(Withdrawn 2026-11-06, CX-36X-A: the lower bound "≥ ~14 after discounting the rule's ~2–3 fitted degrees of freedom" does not survive the caveat that follows. Pricing the fitted window's two endpoints leaves about 8.2 bits (17.13 − 8.95, endpoints among the 32 pair slots) or 6.2 bits (17.13 − 10.98, among the 64 positions), well under 14. The ≈17.1-bit undiscounted figure stands; the discounted residual depends on the code chosen for the window and is not a lower bound. Codex F11-006#2, F03-H02#10, F08-007#21, F03-H05#22, F03-004#6; [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-36X-A.)* *(Discount caveat, added 2026-08-01: that residual
   discounts a fitted dof at exactly **1 bit each**, which is asserted, not derived, and holds only when
   the fitted choice is binary. The dof in question is a window over pair slots (`solve.py`: the
   64-generator leads iff the pair lies within positions 17..54), and naming its two endpoints under a
   uniform code costs ≈9.0 bits if they are chosen among the 32 pair slots (log₂ C(32,2) = 8.95) or
   ≈11.0 bits among the 64 hexagram positions (log₂ C(64,2) = 10.98) — so an MDL-consistent discount
   would leave materially less than ~14 bits. The counter-argument, that the window edges coincide with the two
   anti-symmetric special pairs and so cost less to name, is available but is nowhere made here. The
   ≈17.1-bit **undiscounted** figure is the exactly-enumerated one; the discounted residual should be read
   as a rough upper bound, not a measurement.)* On the pair-only-C4 fiber (2,703,360 vectors,
   re-checked 2026-07-26) King Wen sits one below the ceiling of 30 (attained only by the 2
   reversed-opening vectors described above; 30 of 2,703,360 vectors reach ≥ 29, ≈16.5 bits).
   That extremal placement is a real, exactly-enumerated
   fact about where the fitted description puts King Wen; it is **not** independent confirmation of a
   design rule, and no out-of-sample test is possible from the same document the rule was read off of.
   (For readers who want the raw statistic: the frozen two-sided C4-oriented-fiber value is 1.3951×10⁻⁵
   and the
   one-sided is 6.9754×10⁻⁶; on the pair-only fiber, 2.2195×10⁻⁵ and 1.1097×10⁻⁵ respectively; these
   are recorded for completeness but are **not** graded against the family
   or global bars, because the functional was fitted to the sequence being scored. The gauge-control
   flag — the statistic inverts, ~50× attenuated, under direction-reversing relabelings — ⚠ *(sourced 2026-09-25, Codex v3 review, V3B-04#33: the upside-down relabeling scores 4 and back-to-front scores 5 ([evidence/f5/f5_corpus_gate.out](evidence/f5/f5_corpus_gate.out)). Read against King Wen's own fiber histogram, `awk '$1=="modec_hist" && $2=="vdb_nuc" && $3<=4 {s+=$4} END {print s, s/12}' reports/evidence/f5/f5_modec_fiber.out` prints `598 49.8333`: 598 vectors score 4 or less against 12 at 29, which reproduces ~50×. Back-to-front's 5 gives 2,264 vectors, ×189. Neither relabeled sequence's own fiber is enumerated, so this is a reading of the histogram, not a p-value)* is likewise
   reported as frozen, not adjudicated.) The corpus gate runs clean but carries little weight:
   Mawangdui scores 1 — below the whole 2×10⁹-probe sampled range [2, 28] of `vdb_nuc` over C1–C5-valid
   leaves — and [Jing Fang](../documentation/CITATIONS.md#jingfang) scores 6, near that range's bottom;
   both are far below King Wen's 29.
   *(Scope corrections, 2026-08-01. **(i)** Neither control is a member of that population — SOLVE.md
   records that Mawangdui and Jing Fang **fail both C1 and C3**, and v1.8 below notes Mawangdui also
   fails C2 — so "below the entire sampled range" and "population-extreme depth" are not probability
   statements about them; their low scores are observations about these two orderings — failing C1 does not by
   itself force a low score on a pair-defined rule (Mawangdui, for instance, scores 0 on `bpd_six_pos`, a functional that is constant
   at 18 across every vector of King Wen's fiber — row 9 above). **(ii)** The earlier wording read the gate as ruling out a "classical-norm explanation".
   For a functional derived from King Wen that inference is weak: a decision procedure read off one
   sequence is expected to score low on any other, under a design hypothesis and an accident hypothesis
   alike, so the gate has little discriminating power — the same reason
   [TR-10](TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md) §3b attaches neither a p-value nor a design inference to
   the KW-fitted D-B1 template, reading its population extremity as "diagnostic of the same thing:
   extraction, not design". The gate is retained as a sanity check that the statistic is not trivially satisfied by any
   received ordering; it is not independent support.)* *(Corrected 2026-07-05: the Mawangdui control was
   originally reported as 14, "dead central, p ≈ 0.97" — computed on an erroneous Mawangdui array;
   the corrected array ([Shaughnessy 2022](../documentation/CITATIONS.md#shaughnessy2022), Table 11.2) makes the gate verdict stronger, not weaker.
   All 11 F5 functionals on the corrected Mawangdui: 15, 19, 11, 0, 4, 7, 8, 12, 0, 1, 1 in f5_names
   order, two-language verified.)* Per the frozen
   pre-commitment, nothing here promotes into the constraint system; it is a measured property of King
   Wen. Raw outputs, the exact-fiber script, and exercised reproduction commands (the fiber analysis
   reruns in ~11 s and matches the archived output except its three hand-added `#` annotation lines, 199–201): [evidence/f5/](evidence/f5/README.md). The 2026-07-26 pair-only
   re-check reuses that bundle's exact enumeration + scoring machinery seeded at **both** slot-0
   orientations (validity + scoring gated on 400 samples against the bundle's independent
   ground-truth scorer, including 200 reversed-opening samples; the two 30/30 vectors additionally
   verified by direct `vdb_nucorient` scoring); its instrument and raw output **now ship** as
   `reports/evidence/f5/f5_pair_only_fiber.py` / `.out` and
   `reports/evidence/f5/f5_pair_only_verify30.py` / `.out` (landed 2026-09-04, v1.33 — the
   follow-up commit this sentence promised on 2026-07-26 and which read as an open promise for
   the six weeks between; the published copies rerun byte-identically to the archived outputs,
   ~21 s and ~56 s, and the reproduction commands are in
   [evidence/f5/README.md](evidence/f5/README.md)).

## Figure

![Four-row comparison table of the four conflicting rules, with a King Wen column and a precursor column: King Wen has 2 misses (16/18) on Moore's 2005 parity rule, 2 breaks of Moore's 1989 rhythm rule and 2 violations of Schulz's 1990 gender rule, and satisfies Schulz's trigram configuration of stations 25–28 exactly; the grand unified precursor, 3 slot-edits from King Wen, has 0 on the first three and violates the trigram configuration — no C1∩C2∩C4∩C5-valid ordering achieves zero on all four. A note defines a station as one of Lai Zhide's 36 consolidated units.](figures/fig_tr1_rules_tradeoff.png)

*The conflict theorem's trade-off (§5), as a four-row table with one column per ordering. King Wen misses the three graded rules by 2 each ⚠ **[CORRECTED 2026-09-01 — this caption read "by the minimal measured margins (2 each)"; "minimal" is UNSUPPORTED on the same grounds §5 gave on 2026-08-28: `reports/evidence/f11/f11_runA.out` carries `f11_hist 1 1 0` and `f11_hist 2 1 1`, both componentwise better than KW's `2 2 2` and with nonzero mass, and that histogram is not CC-N4-conditioned, so no extremal check exists. The rendered image above carried the old wording until 2026-09-02, when `viz/report_figures.py`'s drawn string was fixed and the PNG/SVG were regenerated (prose batch P73); image and caption now agree.]** and keeps the trigram configuration of stations 25–28 (Lai Zhide's 36 consolidated units, as Schulz numbers them) exactly; the grand unified
precursor (3 slot-edits from KW) perfects all three graded rules and breaks the trigram
configuration — which, being a specific binary configuration, has no graded miss count. The jointly
UNSAT result (drat-trim-verified) says no C1∩C2∩C4∩C5-valid ordering can reach zero on all four axes at once.
All values are the reports' stated numbers; generated by
[`viz/report_figures.py`](../viz/report_figures.py); [SVG](figures/fig_tr1_rules_tradeoff.svg).*

## Verification Guide

⚠ **Every `--estimate-knuth` command in this document requires a stack limit of at least 16 MB** — `ulimit -s 16384` suffices, and `ulimit -s unlimited` is one way to satisfy it, not the requirement itself. Under the default 8 MB stack the estimator does not start: `main` allocates a ~7.24 MiB frame and `estimate_tree_knuth` a further ~1.48 MiB (since 2026-08-21 the binary refuses with an actionable message; previously a bare SIGSEGV). *(Added 2026-08-21, an execution-lane finding — `scripts/exec_lane.sh` executes every command it classifies as runnable on a default environment; the same-day warning propagation (`1e4bd04a`) covered the four estimator guides but missed this file.)* *(Narrowed 2026-09-02, Codex V2-F08 #4, prose batch P37: `ulimit -s unlimited` is a **sufficient** setting that had been published as a **necessary** one — and one that a host or container with a hard stack cap cannot even apply, so the published requirement was a false blocker there. `solve.c`'s `--estimate-knuth` preflight tests `rlim_cur != RLIM_INFINITY && rlim_cur < 16UL*1024*1024` and its message names ">= 16 MB". EXECUTED under TR-9 v1.24 on a locally built binary: `ulimit -s 8192` refuses and exits 1, `ulimit -s 16384` runs the estimator to completion. `solve.c`'s own remedy line still prescribes only `unlimited` and is queued to offer both. This is the sibling propagation of the narrowing TR-9 made on 2026-09-02 and reported but did not sweep.)* ⚠ *(Frame sizes corrected 2026-09-25, Q-826: this note gave `main` as ~7.23 MB and the estimator as about one megabyte (1.02), figures from an earlier tree. `gcc -O3 -pthread -fopenmp -fstack-usage -c solve.c` writes each function's frame size to `solve.su`; on this tree, with gcc 13.3.0, it reports `main` at 7,590,976 bytes (≈7.24 MiB) and `estimate_tree_knuth` at 1,553,296 bytes (≈1.48 MiB). The sum, ≈8.72 MiB, still exceeds 8 MiB and fits in 16 MB, so the requirement stands.)*

- Population fractions, both waves: `SOLVE_KNUTH_SCORE=1 SOLVE_KNUTH_SCORE_REG=1 ./solve --estimate-knuth 20000000000`
  ⚠ **[COMMAND CORRECTED 2026-09-24 (v1.34; Codex V3A-087#5, Q-742) — this command lacked the second flag. The 31-rule registry scorer is a separate flag (`SOLVE_KNUTH_SCORE_REG`,
  `solve.c` `knuth_score_reg`, default 0), so the command as printed produced none of the registry rows,
  ccn4 included. **Thread count not recorded (Codex V3B-14#13):** a sampled draw reproduces only at the
  same (probes, threads), and no archived output or record in this repository names the run behind these
  fractions or its thread count. No `SOLVE_THREADS` value is added, because one would be a guess. Any
  thread count gives an estimate of the same quantity; none is claimed to reproduce the published digits.]** *(Cross-check added 2026-11-11, CX-37C-C: the archived [`evidence/f11/f11_runA.out`](evidence/f11/f11_runA.out), 20×10⁹ probes at 32 threads, prints each first-wave fraction of §2 to the digits shown there, and its `R-C4 gender/valence <=2 viol` mass, 0.000088, is the one behind the ×11,364 gender factor (1/0.000088 ≈ 11,364). It is not recorded as the run behind these fractions, so it corroborates them without naming their source.)*
  (consistency check vs the total-space size *estimate* in documentation/SEARCH_SPACE_SIZE.md, agreement
  0.03% — same estimator family, so this is consistency, not independent validation; cf. v1.18) ⚠ **[2026-09-25, Codex v3 review, V3B-04#4: the run's own total estimate is not printed in this report or archived, so this 0.03% cannot be recomputed from the tree. It is the figure as recorded at the time.]**
- Per-rule registry, formalizations, attributions, KW-value reproduction: `python3 solve.py --registry-verify` (`solve.py` is not executable, so the bare name printed here until 2026-11-11, CX-37C-C exits 127);
  [documentation/LITERATURE_RULES_POPULATION_TESTS.md](../documentation/LITERATURE_RULES_POPULATION_TESTS.md); documentation/CITATIONS.md §Attributed candidate
  rules
- Moore joint witness: `python3 sat.py --witness moore-strict` (explicit sequence in
  LITERATURE_RULES_POPULATION_TESTS.md §SAT-decided, C3 = 776)
- Grand precursor witness: `python3 sat.py --witness grand-strict`
- Joint-strict population size (§4, ≈1.13×10²⁹, 95% CI [1.09, 1.17]×10²⁹) ⚠ **[CORRECTED 2026-08-28 — the ±4.7% was a PREREGISTERED ANCHOR TOLERANCE BAND, not an error bar: `reports/evidence/f11/compute_f11_bf.py:85` names its check "Moore-joint size outside the +/-4.7% anchor band". The published 1.13×10²⁹ comes from `reports/evidence/r11/r11_moore_strict.out` (`est=1.131036e+29`, 95%CI [1.0942e+29, 1.1679e+29], relerr 1.66%), NOT from `f11_runB.out`, which reports 1.16583e29. See CORRECTIONS.md]**: `SOLVE_KNUTH_SCORE=1 SOLVE_KNUTH_R11_HIST=1
  SOLVE_KNUTH_MOORE_STRICT=1 SOLVE_THREADS=64 ./solve --estimate-knuth 20000000000` (pinned
  strict-Moore walk; flags documented in [SOLVE_C_CLI.md](../documentation/SOLVE_C_CLI.md) §ENVIRONMENT;
  archived instance: reports/evidence/r11/r11_moore_strict.out — the run the published figure comes
  from, and its own first four lines record the invocation: `STRICT-MOORE walk ACTIVE`, `R11 8-axis
  joint violation histogram ACTIVE`, `attributed-rule scoring ACTIVE`, `20000000000 probes, 64
  threads`. Probe **and** thread count are both load-bearing: PRNG seeds are fixed constants, so a
  re-run reproduces this output identically only at the same (probes, threads) —
  [METHODS.md](METHODS.md) §"Reproducibility rule for estimator output". The `SCORE`/`R11_HIST` flags are report-only additions carried by the
  archived run.)
- Minimal-repair UNSAT certificates (moore-strict-near-2, rc4-strict-near-2) + alternation-theorem
  certificates (alt-le-14, alt-ge-16): regenerate CNFs via `python3 sat.py --emit-cnf <name> f.cnf &&
  kissat f.cnf`; check archived DRAT certificates with drat-trim → `s VERIFIED` (all four, 2026-07-03)
- The conflict theorem: `python3 sat.py --emit-cnf grand-ccn4 f.cnf && kissat f.cnf` → UNSAT; encoding
  validation: ccn4-kwtest SAT, rc4-kwtest UNSAT
- Wrap-distance finals cross-reference: documentation/CIRCULAR_KING_WEN.md (TR-7)
- Orientation battery (§7), KW ground-truth gates: `./solve --f5-verify` (11/11) and `python3 solve.py
  --vdb-verify` (Van den Berghe rule, KW = 29)
- Orientation battery, exact fiber (dispositive): `cd reports/evidence/f5 && python3 f5_modec_fiber.py`
  (~11 s, NumPy 2; rerun exercised 2026-07-05, identical to the archived reports/evidence/f5/f5_modec_fiber.out except its three hand-added `#` annotation lines 199–201, evidence/f5/README.md)
- Orientation battery, the **two-opening** (pair-only-C4, 2,703,360-vector) re-check:
  `cd reports/evidence/f5 && python3 f5_pair_only_fiber.py` (~21 s; rerun exercised 2026-09-04,
  byte-identical to the archived reports/evidence/f5/f5_pair_only_fiber.out) and
  `python3 f5_pair_only_verify30.py` (~56 s; direct `vdb_nucorient` re-scoring of the two X=30
  vectors, byte-identical to reports/evidence/f5/f5_pair_only_verify30.out)
- Orientation battery, population run: `SOLVE_KNUTH_SCORE_F5=1 SOLVE_KNUTH_F5_HIST=1 SOLVE_THREADS=64 ./solve
  --estimate-knuth 2000000000` (archived instance: reports/evidence/f5/f5_tier1.out; flags documented in
  SOLVE_C_CLI.md §ENVIRONMENT) ⚠ **[THREAD PIN ADDED 2026-09-25 (v1.35; Codex V3B-04, F1 thread-pin
  class, Q-758) — the command carried no `SOLVE_THREADS`. The archived output names the count: the first
  line of reports/evidence/f5/f5_tier1.out reads `KNUTH-ESTIMATE probes=2000000000 threads=64`. Knuth
  seeds are per-thread, so only (2×10⁹, 64) reproduces that file's digits.]**

## Revision history
| Version | Date | Changes |
|---|---|---|
| v1.0 | 2026-07-04 | First public release |
| v1.1 | 2026-07-04 | Plain-language executive summary added; internal drafting TODOs resolved (figures kept as planned improvements) |
| v1.2 | 2026-07-04 | Figures added |
| v1.5 | 2026-07-04 | Adversarial round 2 correction: conflict-theorem claims scoped to pairing-preserving orderings |
| v1.6 | 2026-07-04 | Reproducibility completion: joint-strict population estimate (§4, ≈1.13×10²⁹) given an explicit rerun line in the Verification Guide; its `SOLVE_KNUTH_MOORE_STRICT` flag documented in SOLVE_C_CLI.md; archived instance cross-referenced (reports/evidence/f11/f11_runB.out) |
| v1.7 | 2026-07-05 | New §7 "The orientation layer, measured": pre-registered 11-functional battery over the exact 1,720,320-vector orientation fiber (+ 2×10⁹-probe population run). Van den Berghe's nuclear rule (c. 1999–2002) shown to be the fiber maximum (12/1,720,320; his declared exception proven forced); three McKenna statistics forced; seven other literature axes null. Evidence bundle reports/evidence/f5/ with exercised reproduction |
| v1.8 | 2026-07-05 | **Erratum (Mawangdui corpus control):** the Mawangdui array used project-wide since 2026-04-06 was wrong (right octet membership; wrong octet order and within-octet order). §7's corpus-gate row recomputed on the corrected array (authority: Shaughnessy 2022, Brill, p. 50 + Table 11.2; discovered by the literature-audit cross-check): vdb_nuc 14 → 1, moving Mawangdui from "dead central" to the opposite-tail extreme — the KW-specificity verdict stands, strengthened. Note the authentic Mawangdui order *fails C2* (one 5-line transition at its Kan→Zhen octet seam). No §7 verdict flips |
| v1.9 | 2026-07-11 | Wording precision (no numeric change): the eight sampled-1.0 rules are now stated as "empirically forced" — 1.0 to the estimator's precision, no violating ordering in 2×10¹⁰ weighted probes — with only the analytically proven case called a theorem; "are THEOREMS"/"exactly 1.0" phrasing retired (sampling cannot distinguish mass 1 from mass 1−ε). Certified/proven results (conflict theorem, parity alternation, fiber-exact rows) unchanged |
| v1.10 | 2026-07-11 | §7 framing scope-down (no numeric change): the Van den Berghe result retitled from "The headline" to "The one non-null axis", led with its own fitted-description-at-the-fiber-ceiling scoping (imported from CLAIMS_DECIDED); the frozen-threshold miss, gauge-tie flag, and every number unchanged |
| v1.11 | 2026-07-11 | Global-ledger qualifier added to §7's notable verdict (clears the 91-observable global bar as well as the family correction; see METHODS §"Global observable ledger") — part of the suite-wide global multiple-comparisons accounting pass. **Superseded — annotated 2026-08-01:** §7 no longer contains a "notable verdict" and now states the opposite in three places, attaching *no* family- or global-ledger p-grading to row 11 because the Van den Berghe functional was fitted to King Wen. The ungrading happened between v1.11 and v1.20 (the v1.10 fitted-description scoping is its likely origin) but **no revision entry recorded it**, so this row misdescribed the report's own grading posture for three weeks. Recorded here rather than silently deleted |
| v1.12 | 2026-07-11 | Deep-tail caveat attached to the smallest quoted masses in §3's table (ccn4, ccn8 order-of-magnitude; c2011n1 starvation-not-bound) and hedged in the executive summary — the METHODS CI-degradation caveat now travels with the figures. No values change |
| v1.13 | 2026-07-11 | Styling: "THE CONFLICT THEOREM" sentence-cased throughout (here, LITERATURE_RULES_POPULATION_TESTS, certificates/README) — content, statement, and certificates unchanged |
| v1.14 | 2026-07-20 | **Baseline-calibration pass (adversarial-review F-45, F-30).** §5's "trade-off **optimum** … ~1-in-25-million efficient" restated as a trade-off **position**: all four rules are KW-descriptive, so King Wen sitting near their joint Pareto frontier is expected rather than an efficiency result, and the 1-in-25-million figure describes how population-atypical the joint profile is under KW-fitted rules rather than measuring design efficiency (no arbitrary-rule-bundle baseline exists to read it against). Executive summary's "forced" finding marked as **sampled** for seven of the eight claims, with the one proven case named — twenty billion weighted probes is evidence, not proof. No measurement changed |
| v1.15 | 2026-07-21 | **The eight forced rules are now theorems (sampled → proven).** All eight registry rules measuring at 1.0 (mmt4, p1c4, s1, s6, r3, r4, r5, c2) proven constant on the entire C1 space — a superset of the measured population, so every C1–C5 ordering inherits King Wen's value — machine-checked in Lean 4 ([lean/C1RuleConstants.lean](../lean/C1RuleConstants.lean); proof by Claude (Fable 5), independent recompile/re-verification by Claude (Opus 4.8)). Executive summary, abstract, and §3(2) reworded from "empirically forced (sampled)" to "proven forced (theorem)"; the eight 1.0 table entries marked "(theorem)"; the 2×10¹⁰-probe zero-violation readings reclassified as end-to-end instrument validation. Also fixes an accounting tangle: the batch's forced class is all **eight** listed ids (the prior text said "seven more" while listing eight), and the previously-proven case — the no-5 rule's implication chain behind McKenna's 3:1 even:odd ratio — is a **separate, additional** analytic theorem, not one of the eight. No measurement changed |
| v1.16 | 2026-07-26 | **§7 re-scope + pair-only fiber re-check (the "Theorem 6" retraction).** The forced-orientation "Theorem 6" is retracted repo-wide as FALSE (complementation is an exact symmetry of C1∩C2∩C3∩C5, machine-checked in [lean/KingWen.lean](../lean/KingWen.lean); C4's orientation is definitional, classically attested — see SPECIFICATION.md and CLAIMS_DECIDED's corrections ledger). §7 accordingly re-scoped: the 1,720,320-vector population is named the **C4-oriented fiber**; the pair-only-C4 fiber is 2,703,360 vectors (+983,040 reversed-opening), and the full 11-functional battery was re-run on it. Verdict deltas: rows 1–7 stay null; rows 9–10 stay fiber-constant on the larger fiber; row 8 (greedy_entry, 23) is constant per opening orientation (24 on every reversed-opening vector); row 11 (vdb_nuc): 29 remains the C4-oriented-fiber maximum, but **30/30 is attainable on the pair-only fiber — exactly 2 of 2,703,360 vectors, both opening (0, 63)**, the minimal one being KW with the opening pair and pair 3/4 (Van den Berghe's own declared exception) reversed; his exception is forced by the classical opening orientation, not by pair geometry alone. Descriptive p re-computed: P(X ≥ 29) = 1.1097×10⁻⁵ one-sided / 2.2195×10⁻⁵ two-sided on the pair-only fiber (C4-oriented frozen values unchanged). All frozen 2026-07-05 numbers stand within their (now explicit) C4-oriented scope |
| v1.17 | 2026-07-26 | **Headline-adjective + lineage-framing precision (round-2 audit, loops 4b F-5 and 4d F-C3).** Executive summary: "genuinely rare" → "extremely rare as stated", and abstract: "genuinely discriminating" → "discriminating as stated", with the data-like caveat (§3: the champion ccn4 figure is "partly specification, not principle") now carried in the headline sentences rather than only in the body; "eight centuries" scoped in the opening to the *testable design-rule* literature (Zheng Qiao ~1150) with the far older structural tradition (*Yi Zhuan*; Yu Fan, 3rd c. CE) acknowledged — TR-1 itself already attested both, the opening now says so. No number, verdict, or certificate changed |
| v1.18 | 2026-08-01 | **Estimator-language precision (Pass-2 fresh-eyes review, finding F10).** The executive summary / §1 phrase "self-validating the method" is corrected to "a consistency check within the same estimator family" — cross-run agreement of the Knuth estimator with itself is consistency, not independent validation; the *absolute* validation of the estimator is TR-11's exact full-scale anchors. No number, verdict, or certificate changed |
| v1.19 | 2026-08-01 | **Conflict-theorem scope retraction propagated (2026-08-01 cross-model calibration review).** TR-2 v1.18 (2026-07-30) retracted the theorem's pairing-preserving (C1-only) scope as **unearned** — the DRAT certificate establishes it at **C1∩C2∩C4∩C5** scope, because the shared CNF base fixes C2, C4 and King Wen's C5 transition multiset. TR-1's executive summary and the §5 figure alt-text still carried the retracted broader wording; both now read "C1∩C2∩C4∩C5-valid", matching TR-2 §4 and the identical figure's alt-text in TR-2 §5. **Correction to the record:** TR-2 v1.18's entry stated that "TR-1 and LITERATURE_RULES already carried the correct 'C1–C5-valid' wording" — for TR-1 that was not the case, so v1.18 recorded a propagation that had not happened. No certificate, measurement, or verdict changed; the theorem is stated at the scope its certificate proves |
| v1.20 | 2026-08-01 | **Order-of-magnitude correction (2026-08-01 cross-model calibration review).** §3 said ccn4's rarity is "three orders beyond the previous champion"; ×5×10⁷ against the previous strongest discriminator's ×2×10⁵ is a factor of **250 ≈ 2.4 orders**, not three. Corrected in place. No measurement or verdict changed |
| v1.21 | 2026-08-01 | **Statistical + ACH lens adjudication (lens sweep unit q-tr1-tr2-tr8-tr10).** Eleven verified defects corrected or flagged in place. **Numbers/inferences:** §2(d) Cook's final-pair anchor was priced against the 1/31 uniform-slot null and a mechanism the suite had already demoted — restated at the parity-forced 1/16 = 6.25% baseline with the contingent residual **×1.25** (TR-7 §"The anchors on the circle"; LITERATURE_RULES). §7's population concurrence quoted **≈2.9×10⁷** leaves — the C3-free `leaves_C1C2C4C5` count — where the F5 scorer runs inside the C3 gate and normalises by canonical mass; corrected to **≈3.6×10⁶** canonical leaves (8× overstatement), with a note that a raw leaf count is not n_eff. **Retracted wording still live:** the Abstract still read "trade-off **optimum**" twelve days after v1.14 restated it to "position" — it had survived every grep because the phrase spanned a line break; fixed, and the string is now registered in `documentation/RETRACTED_PHRASES.tsv` so gate 3 catches any recurrence. "Independently-established total space size" (abstract and §1) is the adjective v1.18's correction was about — the quantity is itself a Knuth estimate (METHODS status **estimate**, source TR-4 §3, the same estimator); now "previously-published … estimate". The Verification Guide still called the same comparison "self-validation", the exact word v1.18 replaced; now "consistency check". The identical construction in [TR-10](TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md) §1 was corrected in the same pass; the one in LITERATURE_RULES_POPULATION_TESTS.md was left for a serialized cross-file pass and is **still outstanding**. **Caveats that were missing or false:** §1's "orientation-invariant rules unaffected" is true of a predicate's value and **false of the reported fraction**, which is fiber-size-weighted; corrected. §1 now also states that the KW-value gate constrains a formalization at one point only (rung 2, and the class has fired once — CRITIQUE's 14:2 correction), and that C2/C5/C3's ceiling make the C1–C5 **denominator** itself partly KW-fitted (stated in TR-8 §2, previously silent here). §7's corpus gate is rescoped: neither historical control is in the population (both fail C1 and C3), so "below the entire sampled range" is not a probability statement, and for a KW-fitted functional the gate has little discriminating power — no "classical-norm explanation" inference is drawn from it now (matching TR-10 §3b's treatment of D-B1). **Flagged, not guessed:** §5's ~1-in-25-million figure has no derivation, probe count or CI anywhere in the repo and sits below the deep-tail threshold it is quoted past — flagged unreproduced with the measurement that would settle it. §4's "0 hits in 36M samples" names no null or sampler and conflicts with the later ≈10⁻⁶-of-canonical measurement (evidence/f11 RUN C2) — flagged withdrawn. §7's 1-bit-per-fitted-dof discount is an assertion, not a derivation (the window's two endpoints among 32 pair slots cost ≈8.6 bits) — the undiscounted ≈17.1 bits is the enumerated figure. §2(b)'s 0.66× correlation ratio is published without an interval — direction retained, two-figure value hedged. **Revision-history integrity:** the v1.11 row claimed a global-ledger grading for §7 row 11 that the current text refuses in three places, with no entry recording the withdrawal; annotated rather than deleted. No measurement, certificate or theorem changed; two published numbers changed (the §7 leaf depth, the Cook baseline) and both are recomputations from archived evidence already in the repo |
| v1.22 | 2026-08-02 | **`d7` classified DATA-LIKE; the "genuine extremal property" reading retracted.** [METHODS](METHODS.md) §"Data-like vs principled" makes classification mandatory for a load-bearing constraint, and §3 headline 3 carried none — it called King Wen's 8/8 on xiaoxi placement "a genuine extremal property, one of very few axes where KW attains the boundary". Measured: `reg_d7`'s eight hard-coded slots (0-based 18, 19, 22, 23, 32, 33, 42, 43) are a **subset of King Wen's own twelve xiaoxi slots** (0, 1, 10, 11, 18, 19, 22, 23, 32, 33, 42, 43), so the statement borrows **eight** degrees of freedom, KW's 8 is forced by construction, and 8 is the functional's **range ceiling** — a count over eight slots — not a located population maximum; sliding the same window by 1–5 gives KW 4, 0, 1, 2, 1. Headline 3 rewritten to the data-like verdict, the table row annotated, and `d7` added to §7's data-like examples. **Attribution narrowed**: Drasny and Schulz & Cunningham are credited for the *identification* of the xiaoxi (a bit-pattern claim, constant on every ordering, hence not an ordering constraint); the positional predicate is this suite's own formalization. This is consistent with the suite's own private R11 axis design, which had already placed the same axis (`g8`) in its **data-like** tier while this report called it extremal. The 1.7×10⁻⁴ mass is unchanged and `d7` is retained as a measured row; it was never promoted, and no verdict elsewhere rested on it. `solve.py`'s `reg_d7` docstring records the classification and the split attribution — **behaviour unchanged**: `--registry-verify` still reports `reg_d7: 8 OK`, 31/31. **Revision-history integrity (2026-08-02):** this row was first published as a SECOND `v1.21`, inserted above the existing v1.21 and dated a day later, leaving two rows with the same number and the `*(current)*` marker on the older one. Renumbered to v1.22 and moved below v1.21 so the history ascends; the 2026-08-01 row keeps v1.21, so every external citation of "TR-1 v1.21" still resolves to the row it was written about |
| v1.23 | 2026-08-02 | **The `ccn4` data-like verdict was findable only by description, not by its row id (hardening item C1).** §3 headline 1 has classified Schulz's S25–28 configuration as data-like since 2026-07-03, but never wrote the scoreboard id `ccn4` next to it — so the 2026-08-01 sweep that concluded `d7` was "the last unclassified load-bearing row" worked by matching id tokens and could not see it. The most-cited row on the board (2×10⁻⁸, the strongest discriminator) was carried as unclassified by that sweep's own instrument. The id is now named at the verdict, in this report and in [LITERATURE_RULES_POPULATION_TESTS.md](../documentation/LITERATURE_RULES_POPULATION_TESTS.md), and the §3 mass listing carries the verdict inline as `d7`'s already does. **No classification changed and none was added**: `ccn8` and the remaining sampled rows carry no data-like/principled verdict, which §3 now states outright instead of leaving it to be inferred from silence. No figure, mass, theorem or scope changed |
| v1.24 | 2026-08-06 | **18:18-split attribution correction propagated (fix-landing pass, task #157).** The 2026-07-30 correction (CITATIONS.md: the classical 18:18 hexagram-split credit is Zhang Xingcheng 张行成 + Zhu Xi 朱熹 per the Li Shangxin 2008 first-hand pass, in which the previously-credited Zheng Qiao does not appear — attribution corrected 2026-07-30) had reached the bibliography but not this report's live text. Four sites updated: the executive summary's "begins with" clause, the abstract's lineage opening, the §2 rule-table row, and §6's bolded credit line (which now carries the dated correction note in the same style as the Schulz 2026-07-03 correction). Both replacement names are 12th-century, so the "eight centuries" framing in the title, executive summary, and abstract is unchanged by the correction. The v1.17 revision row retains the superseded name as an append-only historical record. No number, verdict, measurement, or certificate changed |
| v1.25 | 2026-08-21 | **Shao Yong candidate-cession hedge added to the 36-unit attribution (pre-review self-hardening pass; attribution unchanged).** §6's "36-unit consolidation to Lai Zhide (1525–1604)" now notes that a candidate earlier statement of the 8+28=36 *count* — not the consolidation — by Shao Yong (11th c.) is recorded, second-hand and unconfirmed, in CITATIONS.md (⚠ CANDIDATE EARLIER CESSION, 2026-08-21). The Lai Zhide attribution stands until the 皇極經世 locus is read first-hand. No measurement, verdict, or certificate changed |
| v1.26 | 2026-08-29 | **Shao Yong candidate-cession hedge discharged (attribution of the 36-*count* moves; consolidation attribution unchanged).** The v1.25 hedge ("second-hand and unconfirmed") is superseded: the 皇極經世/觀物外篇 locus was read first-hand from the 四庫 woodblock scan (twice, 2026-08-26/27), the 8+28=36 count confirmed in 邵雍's own wording, and the applied cession published in CITATIONS.md 2026-08-29 (see CORRECTIONS.md). §6's lineage clause now points to the confirmed entry instead of the candidate paragraph. The 36-unit *consolidation* remains credited to Lai Zhide; no measurement, verdict, or certificate changed |
| v1.27 | 2026-09-01 | **The 2026-08-28 "minimal" retraction completed at the three sites its own gate could not see, and the §4 joint-strict rerun line finished.** (i) The 2026-08-28 correction withdrew "minimal" from §5's margin claim, but three phrase-variants survived in this report because they span line breaks or use a different spelling: the executive summary and §5 both re-asserted "minimally imperfect" (§5's within five lines of the marker retracting it), and the figure caption read "the minimal measured margins (2 each)". All three now state the measured margin (2 each) with the absence of an extremal check said explicitly. The rendered PNG/SVG and their generator `viz/report_figures.py` still carry the old wording and are flagged in the caption; regenerating them is outside this pass's file scope. Surviving out-of-scope siblings: `documentation/LITERATURE_RULES_POPULATION_TESTS.md` (2 sites) and the generator. (ii) §4's joint-strict Verification Guide bullet still gave the pre-correction recipe (`--estimate-knuth 5000000000`, archived instance `f11_runB.out`) beside the marker saying the published 1.13×10²⁹ is **not** from that file; the command and instance now match the marker — `reports/evidence/r11/r11_moore_strict.out`, 2×10¹⁰ probes / 64 threads, as that file's own header lines record — with the (probes, threads) reproduction condition stated. No theorem, certificate, count or verdict changed |
| v1.28 | 2026-09-01 | **C4's orientation narrowed from attested to definitional at four §7 sites (the 2026-08-30 correction propagated).** [METHODS.md](METHODS.md) §"Constraint set" established on 2026-08-30 that the *Xugua* attests only that the {Heaven, Earth} pair opens, and not the order of Heaven over Earth within it — 天地 is a compound, not an ordering — so what the classical record carries is C1's pairing rule (孔穎達《周易正義·序卦傳疏》, 二二相耦，非覆即變), verified from the primary text, and C4's *pair choice*, which is unaffected. Four sites in this report still gave C4's orientation the wider classical epithet: §7's re-scope parenthetical, the Van den Berghe fiber-ceiling sentence, and the two clauses of the 2026-07-26 pair-only re-check that credited a *classical* rather than a *received* opening with forcing his declared exception. All four now say **definitional — this project's convention**, and where the point is about the received text they say **received**. **No number, count, fiber size, p-value, verdict or certificate changed**: the 12-of-1,720,320 C4-oriented result, the 2-of-2,703,360 pair-only result, both P(X ≥ 29) figures and every frozen 2026-07-05 value stand exactly as published — the orientation is fixed by C4 either way, so the fibers are the same fibers and only the epithet on their defining bit moved. The v1.16 row above retains the superseded epithet as an append-only historical record, per the v1.24 precedent |
| v1.29 | 2026-09-02 | **The 2026-08-29 SAT-independence retraction reaches its last dependent, and the stack requirement is narrowed (prose batch P37, Codex V2-F08 #3–#4).** (1) §4 called the SAT decision of the parity-alternation theorem the theorem's third verification independent of the prose proof and the Lean-checked lemmas. That independence was retracted at [TR-6](TR6_PARITY_SKELETON.md) on 2026-08-29 — `sat.py`'s `BETWEEN_MULTISET` fixes 2 between-pair slots at d=1 and 13 at d=3 and the encoding defines `odd[s]` as `T[s,1] ∨ T[s,3]`, so \|odd\| = 15 identically and both `alt-le-14` and `alt-ge-16` are refuted by C5's cardinality clauses before any ordering variable is consulted, while the alternation-to-odd-distance bridge that carries the content is ASSUMED by the encoding and PROVEN by the Lean leg. The retraction had reached README.md, CLAIMS_DECIDED.md, CLAIM_TO_ARTIFACT.md and LITERATURE_RULES_POPULATION_TESTS.md; **this site was missed because the phrase spans a hard line wrap** and no line-based grep could see it. Found by flattening the corpus before matching, the check GATE 3 performs. Three needles are now registered, where none existed before. **The theorem, the DRAT certificates and every figure in this report are unaffected.** (2) **Stack requirement narrowed to what the binary enforces (prose batch P37, Codex V2-F08 #4; wording only).** The `--estimate-knuth` warning published `ulimit -s unlimited` as REQUIRED. It is a **sufficient** setting, not a necessary one, and on a host or container whose hard limit forbids `unlimited` the published requirement was a false blocker. `solve.c`'s preflight tests `rlim_cur != RLIM_INFINITY && rlim_cur < 16UL*1024*1024` and its message names ">= 16 MB"; executed under TR-9 v1.24, `ulimit -s 8192` refuses and exits 1 while `ulimit -s 16384` runs the estimator to completion. The banner now states "at least 16 MB (`ulimit -s 16384` suffices)" with `unlimited` named as one sufficient setting. This is the sibling sweep TR-9 v1.24 reported but did not perform. No figure, count, command, claim or scope changes |
| v1.30 | 2026-09-02 | **The §5 figure's own pixels stopped carrying the retracted margin superlative (prose review, batch P73; Codex V2-F04 #8, adjudication batch 6).** v1.27 corrected this caption and recorded, in the marker itself, that the rendered image still carried the withdrawn wording because its generator was outside that pass's scope. That is now closed: `viz/report_figures.py`'s drawn string was corrected and the PNG/SVG regenerated, after verifying the generator reproduces the committed PNG byte-for-byte so the only change in the image is the sentence. The evidence was re-derived rather than taken from the marker: `reports/evidence/f11/f11_runA.out:112` is `f11_hist 1 1 0` at 4.1291082539e-09 and `:320` is `f11_hist 2 1 1` at 2.9255247935e-08, both nonzero and componentwise no worse than King Wen's `2 2 2`, and that histogram is not CC-N4-conditioned. The caption's marker is updated to say the image and caption now agree. This report is edited only for that marker; the batch's other charges are TR-2's. No theorem, certificate, count or verdict changed |
| v1.31 | 2026-09-02 | **A source-provenance claim corrected at the one site the 2026-08-28 correction did not reach (prose review, batch P65; Codex V2-F63 #6, adjudication row 26).** §“The extended scoreboard” said the 31 formalized literature rules were “two-language verified, each reproducing its source's stated KW values”. That is true of **27**. `solve.py`'s own comment directly above `REGISTRY_KW_EXPECTED` (`solve.py:7343-7347`) names four exceptions — MM-T3, MM-T6, C1 and the C2 histogram are **KW-measured anchors**, because the registry states only qualitative or percentile expectations for those — and the list it introduces holds 31 entries, so 31 entries minus 4 anchors = 27. `documentation/LITERATURE_RULES_POPULATION_TESTS.md` was corrected to 27 on 2026-08-28 and `documentation/CORRECTIONS.md` records that correction; this report kept the unqualified wording for the five days between (2026-08-28 to 2026-09-02). **Why it survived the sweep, and this is the transferable part:** here the clause spans a hard line wrap *and* is spelled `KW` where the corrected site spells it `King Wen`, so neither a line-oriented grep nor a long-spelling grep could see it — found only by flattening every tracked file before matching. The abbreviated spelling is now registered in `RETRACTED_PHRASES.tsv` (`RP-502d8730`), which GATE 3 matches on the flattened text. `tests.py` checks only the registry’s numeric PASS banner and exit code, so provenance was invisible to it and still is. **No rule, count, mass, p-value, theorem, certificate or verdict changes**: `--registry-verify` ran and passed on all 31 before and after — what moves is the stated origin of four of the expected values it checks against |
| v1.32 | 2026-09-02 | **§2(d)'s Cook-anchor split re-priced against the measured class average — the un-swept sibling of TR-7 v2.3 (prose lane, backlog item 104; GATE 59's first live run).** From v1.21 this entry split the anchor's apparent ×2.4 as "×1.9 parity-forced · ×1.25 contingent residual" off the counting baseline 1/16 = 6.25%, and said "16 of the 31 non-initial pairs ineligible" — whose own arithmetic gives 1/15. [TR-7](TR7_CIRCULAR_READING.md) v2.3 withdrew the split on 2026-09-02 (the 16-element eligibility *support* is a theorem; 1/16 as a *probability* assumes an exchangeability the report does not prove and that its measured class masses 65.2 / 17.5 / 17.4% against the counting 62.5 / 18.75 / 18.75% contradict) and named this entry as still outstanding; [LITERATURE_RULES_POPULATION_TESTS.md](../documentation/LITERATURE_RULES_POPULATION_TESTS.md) corrected the 16 → 15 miscount on 2026-09-01 without reaching this copy. Both are fixed here: 15 of 31 ineligible, 1/16 a reference not a null, and the split re-derived from figures TR-7 prints — the class average 6.52% is the 65.2% d = 3 wrap mass spread over its ten closers, 6.52 / 3.2258 = ×2.02 tracks class structure, 7.84 / 6.52 = ×1.20 is the A₂-specific residual, and they compose to 7.84 / 3.2258 = ×2.43. The "holds for every C4+C5 ordering" clause was true of the support, not of the ×1.9, and is dropped; "mostly forced" becomes "mostly class structure". The v1.21 row above retains the superseded split as an append-only historical record, per the v1.24 precedent. GATE 59's adjudicated-open row for this site is deleted in the same change, and TR-7's marker naming the two siblings outstanding is updated at TR-7 v2.5. **No measurement, count, p-value, theorem, certificate or verdict changed**: 7.84% and every scoreboard entry stand; two derived ratios move |
| v1.33 | 2026-09-04 | **The 2026-07-26 two-opening instrument and its raw output are published; §7's follow-up commit promise is discharged after six weeks.** §7's pair-only-C4 re-check sentence has said since v1.16 that *"its instrument and raw output join evidence/f5 in a follow-up commit after operator review of this retraction"* — a promise [CLAIMS_DECIDED.md](../documentation/CLAIMS_DECIDED.md) then propagated as *"the two-opening instrument and its raw output are not in this repository"*, so a reader was pointed at an absence twice. Four files now ship in [evidence/f5/](evidence/f5/README.md): `f5_pair_only_fiber.py` / `.out` (the enlarged-fiber scan — both slot-0 orientations, 1,720,320 + 983,040 = 2,703,360 vectors, all 11 frozen functionals scored exactly, carrying the 400-sample cross-implementation + C5 + C3 = 776 gate of which 200 are slot-0-reversed) and `f5_pair_only_verify30.py` / `.out` (the two X = 30 vectors re-scored by reconstructing each full 64-hexagram sequence and calling `solve.py` `vdb_nucorient` on it directly, rather than through the per-slot decomposition the scan uses). Both published copies were **rerun from the public tree before publication and reproduce their archived outputs byte-for-byte** (~21 s and ~56 s; commands in that directory's README). Provenance is stated rather than implied: the sole executable change from the private originals is the machine-absolute `solve.py` import path becoming relative to the bundle directory, exactly the edit the July f5 files carry; the comment-only changes (an added module docstring, and the removal of a "not a repo file" line that publication would have made false) are itemised in the README. **No number, fiber size, p-value, verdict or certificate changes** — every figure these files carry was already published in §7 and in CLAIMS_DECIDED; what changes is that a reader can now regenerate them |
| v1.34 | 2026-09-24 | **Four corrections from the Codex v3 E3 batch-2 adjudication (Q-742).** **(i) The grand-precursor recipe (§5(e)) was one edit short of what it claims (V3A-087#3, executed).** "An orientation flip at slot 7 and an adjacent-pair swap at slots 21/22" scores (0, 1, 0) under the archived scorers. The archived k = 3 hits also reverse the pair the swap moves into slot 22, which gives (0, 0, 0). That reversal is now in the recipe. Minimality (3 slot-edits) is unchanged, and [LITERATURE_RULES_POPULATION_TESTS.md](../documentation/LITERATURE_RULES_POPULATION_TESTS.md) result 7 already carried the full recipe. **(ii) The theorem's scope (V3A-087#7).** "the literature's rules exactly as its authors stated them" is now "the strict, zero-exception forms as implemented". LITERATURE_RULES_POPULATION_TESTS.md made the same scoping on 2026-09-01, and this sibling was missed. **(iii) F5 row 3 (V3A-087#2).** It scores `f5_ground_truth.py`'s adaptation of Moore's rhythm rule, which differs from the `f11_events.py` scorer behind TR-2. The adaptation is now stated under the table. **(iv) The "both waves" command (V3A-087#5, V3B-14#13)** lacked `SOLVE_KNUTH_SCORE_REG=1`, so it printed no registry rows; the flag is added. Its thread count is recorded nowhere in the repository, so the command carries a scoping note instead of an invented pin. No measurement, theorem, certificate or verdict changed. V3A-087#4 (the forced exception) stays with Q-438 CD-A2 |
| v1.35 | 2026-09-25 | **The orientation-battery population run gets its thread pin (Q-758; Codex v3 E3 batch 5, the F1 thread-pin class).** The Verification Guide's `SOLVE_KNUTH_SCORE_F5=1 … --estimate-knuth 2000000000` command now carries `SOLVE_THREADS=64`, read from the first line of the archived reports/evidence/f5/f5_tier1.out. No figure changes. |
| v1.36 | 2026-09-25 | **Wording sweep from the Codex v3 E3 batch-5 adjudication, and five figures sourced or labelled (Q-759; Codex V3B-04).** (i) "The four strongest rules" is defined at first use: the four named-author rules of TR-2, not a scoreboard ranking (#18). (ii) "Near their joint Pareto frontier" becomes "scoring well on all four at once", with the frontier stated as unverified (#19). (iii) The Schulz gender rule's ×11,364 carries the "≤2 violations anywhere" relaxation (#22). (iv) The closing caveat's scale note cites §4's joint-strict population, not only the C1–C7 count (#23). (v) Van den Berghe: an exception is forced, but not his particular one. With pairs 3/4 and 5/6 both reversed the ordering stays C1–C5-valid at C3 = 776 and still scores 29, with the miss moved (#29, executed with `sat.verify_seq` and `solve.vdb_nucorient`). (vi) Zero population hits at X ≥ 29 are called silent, not corroborating (#30). (vii) Figures without a runnable source are labelled: the 0.03% (the run's own total is not archived, #4), the ±10–15% (an estimate; no `se=` is on record, #7), and the 17 of 19 (a private audit, #31). "Dead-typical" becomes "typical", with the exact-fiber p-values (#28). The ~50× gauge attenuation is sourced to the archived fiber histogram, with the awk line that gives ×49.8 and the caveat that it is not a p-value (#33). ⚠ notes in place. (viii) Also, the stack-frame sizes in the `--estimate-knuth` stack note are re-measured with `gcc -fstack-usage` (`main` ≈7.24 MiB, `estimate_tree_knuth` ≈1.48 MiB; the note had ~7.23 MB and about one megabyte), with a ⚠ note in place; the 16 MB requirement stands (Q-826). No other figure changes. **The effective-sample-size symbol is subscripted to match METHODS (Q-713).** §7's note on the F5 sample size cites METHODS' n_eff = 1/relerr². METHODS now writes that quantity as n_eff,rel, because TR-12 uses the bare symbol for a different one, the Kish n_eff,Kish = (Σw)²/Σw². The note is updated to the subscripted name. No number changes |
| v1.37 | 2026-09-28 | **The trade-off figure is a four-row table (Q-900; Codex VIZ H2-01, H2-02; figure and wording only — no count changed).** The bar chart told King Wen from the precursor by red against green alone, every precursor bar had zero length, and the green value labels measured 4.12:1 on white. The figure is now a table with a King Wen column and a precursor column, each cell giving its count in its own unit (2 misses (16/18) … satisfied / violated); the trigram row names stations 25–28 and a note defines a station as one of Lai Zhide's 36 consolidated units. §Figure's alt-text and caption describe the table. |
| v1.38 | 2026-09-29 | **The 3-edit result is a minimum, not an event (an adversarial review by Codex (gpt-6-astra) of the Lean, SAT and DRAT surface, triaged by Fable; CX-232).** §4 said the deviation from a compliant precursor was one small 3-edit event, and the executive summary and §4's heading called the grand precursor's repair a 3-edit "event". The SAT results establish the minimum distance; compliant orderings at 4 edits exist too (the grand-strict witness with slot 5 reversed). Wording only. |
| v1.39 | 2026-10-01 | **The cover's reproduction promise is rescoped (Codex v3 review, finding V3B-08 #22 against TR-5, triaged by Fable; backlog Q-759).** The banner said every MEASURED result carries a reproduction command, while the reports themselves flag results that have none. It now says each one carries a command or says at the claim that it has none, which is what the reports index already said. GATE 9 holds the banner byte-identical across all twelve reports, so the same edit is made in each. Wording only; no figure, count or theorem changed. |
| v1.40 | 2026-10-16 | **Seven sites corrected from Codex's final review (gpt-6-astra; findings F11-006#1/#3/#10/#17, CAL-006, F11-008#3, F07-006#5, CAL-011; triaged by Fable; fast-track batch FT2a).** (i) The "uncorrupted precursor never existed" sentence now carries the strict, zero-exception scope that the SCOPED note at the end of its paragraph states. (ii) The method sentence describes the probe as it runs: a uniform random descent that stops at a dead end or a leaf, ≈0.18 % reaching a C1–C5 leaf. (iii) The joint-strict population ≈1.13×10²⁹ is orientation-explicit (raw), not canonical. (iv) c2011n1's zero-hit cell is reported as starvation, not as the bound <10⁻⁹. (v) §3 and the method sentence give the registry split as 26 source-stated and five KW-derived — the four KW-measured anchors plus d7, whose registry value is read off King Wen's own xiaoxi positions (CLAIM_TO_ARTIFACT.md row 16, 2026-09-07); they read 27 and four, and each site carries a dated note. No figure, verdict or certificate changes. See CORRECTIONS.md (fast-track batch FT2a). |
| v1.41 | 2026-10-17 | **Fourteen sites put back to their sources (Codex's final review, gpt-6-astra; F11-006#2/#4/#5/#7/#8/#11/#14/#15/#16, F02-003#9, F02-006#6, CAL-006#162/#166/#175/#177/#178; triaged by Fable; fast-track batch FT2b-2).** The reproduction promise names its flagged exceptions; the abstract's Lean claim carries the transcription step; caveat (a) says 26 source-stated and five KW-derived values; the mean fiber names its layer; TR-8's "conservative" is reported as TR-8 now reports it; the orientation sentence names the one non-null, non-forced rule and its fiber; the 36-unit consolidation credits the 张行成/朱熹/胡一桂 → 來知德 lineage, `rs1` Li Shangxin alongside Schulz, and the S25–28 configuration Li Shangxin 2000's earlier statement; "singly or jointly" is limited to the one joint measurement made; the pair-only re-check names row 4's 0.667 → 0.982 as the largest shift; C1 failure no longer "guarantees" a low score; the fiber rerun matches the archive except its three annotation lines. The execution-lane note says `scripts/exec_lane.sh` executes every command it classifies as runnable, not every documented command (the lane never runs its OPS, placeholder or fragment classes; Codex's final review, gpt-6-astra, CAL-009#62, CAL-010#97; triaged by Fable; fast-track batch FT2b-2). No figure changes. See CORRECTIONS.md (fast-track batches FT2b-2..4). |
| v1.42 | 2026-10-17 | **The abstract names the suite's own formalisations, c2's proxy status, and the orientation the pair-order layer holds fixed (Codex's final review, gpt-6-astra; triaged by Fable; push group G4; F03-003#2/#4, F03-004#4/#5/#7, F04-007#8, F03-008#10, F03-H02#9, F03-H05#21).** The abstract's "none of them ROAE discoveries" now says the structural observations are not ROAE's while d7's positional form and c2's proxy statistic are this suite's formalisations; the proven-forced list marks c2 as the registry proxy for Chan's statistic; §7's "Everything above concerns which pair goes where" adds that every within-pair orientation is held at King Wen's. No figure changes. See CORRECTIONS.md CX-35T-B. |
| v1.43 | 2026-10-22 | **Two sentences put back to their sources (Codex's fix-verification pass, gpt-6-astra; triaged by Fable; push group FV1; FV-FT2A-C2#3, FV-G23-C3#3).** §7's opening no longer says every within-pair orientation is held at King Wen's: the population fractions range over both orientations of every placed pair (§1(b)), and only King Wen's own rule values are read at its received orientations. §6's closing caveat names the joint measurements made — Moore's two strict rules, both Moore rules at King Wen's level, TR-2's triple-strict population — where it said "the one joint measurement made". No figure changes. See CORRECTIONS.md CX-35Y-B. |
| v1.44 | 2026-10-28 | **Three attributions put back to their sources (Codex's final review, gpt-6-astra; triaged by Fable; push group G7; AIF-001#1, F03-004#1, F03-H02#1/#4/#6).** §3's `ccn4` headline credits Li Shangxin 2000 (p. 53, crediting Gu Boxu 1997) beside Schulz, as §6 already did; the Schulz & Cunningham link reaches the joint paper's anchor; Hu Yigui is dated by his birth year as such ("b. 1247"). The v1.28 row above says the 孔穎達 rule was "verified from the primary text"; CITATIONS.md holds it at attribution level, with the verbatim wording pending, and that is the standing statement (the row is history and is not edited). CORRECTIONS.md CX-36B-B |
| v1.45 | 2026-11-06 | **§7's "≥ ~14 bits after discounting" withdrawn; "eight literature rules" scoped (batch Q1037b, CX-36X-A, CX-36X-D; Codex gpt-6-astra, fix-verification round; triaged by Fable).** The caveat beside it leaves 8.2 or 6.2 bits; ≈17.1 undiscounted stands. Seven of the eight rules are asserted in the literature, s1 is this project's; the count stays eight. |
| v1.46 | 2026-11-11 | **Eleven sentences put back to their sources (Codex's final review, gpt-6-astra; adjudicated by Fable, FV2 slice 1; push group Q1049R3, CX-37C-C; F11-006#1/#3/#5/#6/#7/#8/#9/#10/#11, F03-H03#12, F08-007#16/#19, F03-H02#8, F08-012#8).** The literature's rules were established by inspection with few exceptions, McKenna & Mair's and Chan's; the C1 constants' 1.0 readings are a consistency check of the predicate code, not a validation of the instrument; the Moore repair recipe names the slots its flips land in; the ~1-in-25-million figure is marked unreproduced where it is stated, and §3's per-probe caveat is no longer applied to a weighted fraction; only the gender rule has a TR-9 description-length entry; the F5 freeze is operator-attested; the orientation layer is silent on every *tested* axis but one; the Van den Berghe exception is forced within King Wen's pair order (another pair order scores 30/30 under the same opening); `f11_runA.out` is named as a cross-check of the first-wave fractions and the ×11,364 factor; the registry command is `python3 solve.py --registry-verify`. Old wordings are quoted in dated notes at their sites. No figure, verdict or certificate changes. See CORRECTIONS.md (CX-37C-C). |
| v1.47 | 2026-11-12 | **Two wording siblings of batch Q1049R3 (backlog Q-1118, CX-37C-I; found by Fable and the Opus lane during that batch).** §1(d)'s note that none of the first-wave run's output is archived now names `evidence/f11/f11_runA.out`, a 2026-07-04 run at the same probe count that prints every first-wave fraction to the digits shown, is not recorded as that run, and carries no per-row error or hit count either. §3's deep-tail caveat no longer reads ccn4 and ccn8 against the per-probe hit-rate threshold: they are weighted fractions with no hit count or CI on record, and stay order-of-magnitude figures on that ground. Both edits keep their line count, with the old wording in a dated note. No figure, verdict or certificate changes. See CORRECTIONS.md (CX-37C-I). |
| v1.48 *(current)* | 2026-11-14 | **One banned phrase reworded (backlog Q-1140, the wording audit's B5; CX-37C-Y).** §Sections item 5 said the conflict theorem's certificate was "independently verified"; it now says the certificate was checked by drat-trim, a checker this project did not write. The old wording is quoted in a dated note. Line-neutral; no result changes. |
