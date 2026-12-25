# TR-2 — The Rules Conflict: Moore's Precursor, Schulz's Exceptions, and a Joint Impossibility Theorem for the King Wen Sequence
*Technical report — not peer-reviewed. Every MEASURED result carries a reproduction command, or says at
the claim that it has none; every proof cited as machine-checked names its certificate or Lean theorem;
claims of scope, attribution and interpretation are argued, not verified. One caveat is structural, and
it frames all the rest: the same author wrote the claims, the software that checks them, and this report
that grades the check. Verification here is independent in mechanism, never in authorship; no
independent party has yet audited or reproduced any of it (METHODS.md §"Authorship independence").*

Methods, environment pinning, statistics conventions, and artifact access: see [METHODS.md](METHODS.md).

## Executive summary

The King Wen sequence has famous "irregularities" — places where its otherwise elegant patterns break.
They have been read as damage: Moore ([1989](../documentation/CITATIONS.md#moore1989), [2005](../documentation/CITATIONS.md#moore2005)) conjectured a once-compliant order later altered (Abstract; §"A Bayesian comparison"). This report proves a different
explanation: the four strongest design rules proposed for the sequence ("strongest" names these four named-author rules, not a scoreboard ranking, on which the meta-rule `ccn8` outranks Moore's parity rule; two by Steve Moore, two
from Larry Schulz — the gender rule, whose exception is traced to a 13th-century commentator, and the S25–28 configuration, stated earlier by Li Shangxin (2000), who credits Gu Boxu (1997)) are **mutually contradictory — no
C1∩C2∩C4∩C5-valid arrangement (the pairing-preserving space with the base constraints the encoding
fixes; §2) can satisfy all of them**, a fact established by an exhaustive logic
search with an independently checkable certificate. King Wen keeps one rule perfectly and misses the other three by two each — **not, as this previously claimed, by the smallest possible margins** ⚠ **[CORRECTED 2026-08-28 — the superlative is UNSUPPORTED. TR-2's own evidence file `reports/evidence/f11/f11_runA.out` contains `f11_hist 1 1 0` and `f11_hist 2 1 1`, both componentwise better than King Wen's `2 2 2` with nonzero measured mass. That histogram is not CC-N4-conditioned, so whether any such ordering also satisfies the fourth rule has never been checked — which makes the claim unsupported rather than simply false. See CORRECTIONS.md]** Its irregularities are **consistent with** a forced trade-off,
and **cannot** be damage to a once-perfect-under-all-four original — none could exist. **How far that may be read is
calibrated in §5:** all four rules are KW-derived, so King Wen scoring well on all four at once (nearness to their joint Pareto frontier is unverified: no extremal check exists) is
*expected* rather than an efficiency result, and UNSAT means every C1∩C2∩C4∩C5-valid ordering sits at some
such forced choice — the KW-specific residue is the measured margin of 2 and exact satisfaction of the
one rule this report itself calls the most data-like of the four. **These two framings — "not damage" here and the corruption Bayes factor below — are not in
tension: the impossibility theorem rules out an original perfect under all *four* rules, while the
Bayesian comparison concerns only the *three graded* rules, whose joint perfection is achievable.** A
corollary: an "uncorrupted original" perfect under the full four-rule inventory never existed — though
this does not touch Moore's narrower conjecture, whose rule-compliant precursor (§3) does exist and sits
three edits away.
**Withdrawn as a claimed result (v1.27, CX-26) — the paragraph that follows is the as-computed record.** New in v1.7: within the three graded rules — where perfection **is** achievable — a pre-registered
Bayesian comparison finds the received order far better explained as a corrupted rule-perfect ordering
than as the work of an arranger holding the rules as soft preferences (Bayes factor ≈ 6.6×10³–7.9×10³,
"strong" on the Jeffreys scale — [Jeffreys 1961](../documentation/CITATIONS.md#jeffreys1961), with the
band-provenance caveat at §"Pre-registration discipline"); a two-model comparison conditioned on the literature's rules, not proof
of corruption in any absolute sense. A wider four-class comparison (adding a greedy-builder and a
global-design class plus a uniform-valid null) has since been pre-registered under the same discipline;
its calibration **has since run and the verdict was VETOED** (v1.14, 2026-07-20): the frozen design placed a
synthetic-draw confusability gate before any verdict, that gate failed, and §6.3 accordingly forbids
publishing any four-class Bayes factor, posterior or verdict — here or elsewhere. No result is stated in
this report and none will be. Because that comparison is permanently withheld rather than merely
outstanding, the Bayes factor above excludes only the soft-preference arranger: it does not exclude a
greedy/local builder, nor the possibility that the three rules are post-hoc regularities of an otherwise
unremarkable ordering. *(Corrected 2026-08-01: this paragraph still said "measurement is pending" twelve
days after the veto landed in the same report.)*
**Update (v1.12, 2026-07-13): the pre-registered N_gs stop-flag fired, was investigated, and is
RESOLVED — the verdict is re-affirmed on a stronger, directly-measured footing with a slightly smaller
headline (BF ≈ 5.2×10³–6.3×10³, still an order of magnitude above the "strong" band in all 24
configurations, declared at computation time ("pre-committed" until 2026-11-11, CX-37C-B), and conditional on the three graded rules).** The full derivation — why
the derived "bracket" was never a confidence interval, the four-seed re-measurement to
N_gs = 4.50×10²⁵ (±6%), and the three convergence gates — is in the stop-flag resolution within the
Bayesian section.
**Update (v1.27, 2026-08-07): the Bayes factor and posterior are WITHDRAWN as claimed results
([CORRECTIONS](../documentation/CORRECTIONS.md) CX-26).** After the CX-25 confusability veto (M_tend
self-recovery 68/100 against a bar frozen at 70), this report continued to present the BF and the
≈0.9998 posterior as standing results with only their *calibration support* withdrawn. Under this
suite's own standard that split is not defended: the vetoed gate is the instrument that was to
establish that the two models are distinguishable enough for the number to mean what it is quoted as
meaning. The figures above and throughout the Bayesian section are therefore retained as the
**as-computed record** — the computation is undisputed and its evidence bundle unchanged — but they
are **recorded, not claimed**: no corruption-vs-tendency verdict is asserted on their strength. A
V-matched confusability gate is registered (§"The result") and has not run; by its own registration it cannot lift the veto or make the Bayes factor calibrated, and a pass may be reported only as "the pooled gate vetoed; a V-matched
gate did not" ([PREREGISTRATION_VMATCHED](evidence/f11halfb/PREREGISTRATION_VMATCHED.md)). *(This read "The instrument that could restore the claim" until 2026-11-11, CX-37C-B.)*

Verification model: every load-bearing existence or impossibility claim is an artifact check (witness verification or UNSAT certificate), except the two CC-N4 equivalence instances, whose UNSAT is a recorded solver decision with no archived certificate (§2). The two-class calibration that withdrew the Bayes factor is **attested, not reproducible**: its driver did not survive ([evidence/f11halfb/README.md](evidence/f11halfb/README.md)).

---

## Abstract

Steve Moore ([1989](../documentation/CITATIONS.md#moore1989), [2005](../documentation/CITATIONS.md#moore2005)) proposed two design rules for the King Wen sequence, observed that the received
order complies with one at sixteen of eighteen testable positions with both exceptions adjacent, and
conjectured an originally compliant order later altered. Larry Schulz ([1990](../documentation/CITATIONS.md#schulz1990-motifs), [2011](../documentation/CITATIONS.md#schulz2011), [2016](../documentation/CITATIONS.md#schulz2016)) independently
formalized a third rule over [Lai Zhide's](../documentation/CITATIONS.md#laizhide) thirty-six consolidated units, with its own exceptions at the
same locus — noted as early as the thirteenth century by Zhu Yuansheng — and a fourth, the trigram
configuration of stations 25–28, which the received order satisfies exactly. Using a Boolean-satisfiability
encoding of these rules over the space of orderings preserving the sequence's classical pair structure, we
decide two questions their conjectures raise — whether a compliant order exists and how far it lies from the received one; whether any alteration occurred is not decided here. (1) Moore's conjectured compliant order exists: we exhibit
an ordering perfect under both of his rules, differing from the received order by exactly three
**slot-edits** (slots whose pair-or-orientation content changed — the certified quantity behind
`sat.py`'s `-near-<k>` targets, not a count of adjacent moves) — two of the three at the very anomaly he identified — and
prove three is minimal.
(2) The same holds with Schulz's third rule added. (3) Decisively: **no C1∩C2∩C4∩C5-valid ordering satisfies all
four rules simultaneously** — the rules are jointly unsatisfiable, a fact certified by machine-checkable
proof. The exceptions that Zhu Yuansheng, Moore, and Schulz each recorded are therefore not evidence of
damage to an original perfect under the full four-rule inventory, for no such original could exist —
damage relative to the three-graded-rule precursor (which does exist) is a separate question, weighed in
the Bayesian section; they are **consistent with** a forced
trade-off among competing regularities — the trade-off half of the reading Schulz proposed on interpretive grounds in
2011 ("exceptions that prove rules"), for which we supply the exact combinatorial content; his further claim, that the exceptions are intentional, is consistent with that content and not established by it.

## Structure — section summaries (6)

**Note on this report's form (F-8; bodies added 2026-07-20):** the numbered list below is the
overview; **§2, §3 and §4 — the method and the two theorems — are written out in full beneath it.**
Items 1, 5 and 6 deliberately remain summaries: §1 is the attribution narrative and §5 the interpretive
reading, both in a humanities register where every added sentence is a further claim about what a named
scholar said. This suite has already shipped one misattribution, and the constraint results below do not
depend on that prose. Their sources are given in full in [CITATIONS.md](../documentation/CITATIONS.md).
The report's other fully-written material is the v1.6 two-rule cores extension, the v1.7 Bayesian
comparison with its v1.12 stop-flag resolution, and the v1.14 four-class veto.
1. **The rules and their authors** (fully attributed narrative: Zhu Yuansheng -> Lai Zhide -> Schulz ->
   Moore; the anomaly locus as an eight-century observation). Humanities register. **Precision (per the
   2026-07-08 first-hand "Structural Motifs" audit): make the Schulz year-split explicit — the *gender
   rule* is Schulz 1990; the *S25–28 dui-trigram configuration* (CC-N4) and *exception co-location*
   (CC-N8) are Schulz 2011/2016, and the configuration was stated earlier by [Li Shangxin 2000](../documentation/CITATIONS.md#lishangxin2000) (p. 53), who credits Gu Boxu 顾伯叙 (1997). The four conflicting rules span three Schulz publications; the 1990
   paper is internally consistent (its three motifs are compatible tendencies), so the reader must not
   infer the conflict lives inside any single paper.**
2. **Method in one page** — the pair-structure space; what a SAT solver decides; what a certificate
   is; and the two-way encoding validation (KW-forced tests), in plain language, with the
   reproduction commands stated alongside.
3. **Moore's precursor exists** (the 64-number witness is published in
   [LITERATURE_RULES_POPULATION_TESTS](../documentation/LITERATURE_RULES_POPULATION_TESTS.md)
   §"SAT-decided exact results" result 1, and regenerated by `python3 sat.py --witness grand-strict`;
   3-slot-edit minimality with certificate). ⚠ **[CORRECTED 2026-09-03 — this said "witness, printed
   in full", and no witness appears anywhere in this report (Codex V2-F04 #9). Rather than copy a
   64-number literal into a second file where the two could drift apart unchecked, the promise is
   corrected to a pointer at the one place it lives; `tests.py` pins that copy's properties.]**
4. **The conflict theorem** — statement, certificate, and what was checked by whom (kissat → DRAT →
   drat-trim), together with a plain acknowledgement of the data-like character of the trigram
   rule.
5. **Reading the received order** — consistent with a forced trade-off, and not damage to a four-rule-perfect original (none exists); whether it is damage to the three-rule precursor stays open (§"A Bayesian comparison"; "trade-off, not corruption" until 2026-11-14, CX-37C-Y); Schulz's 2011 reading (intentional exceptions) is *consistent with* the
   exact trade-off, not established by it ("vindicated in exact form" until 2026-11-11, CX-37C-B); what remains open (restricted corruption; tendencies), WITHOUT statistics beyond one
   rarity sentence per rule (cited to the population-measurement record, not developed).
6. **Coda**: the sequence emerges more, not less, coherent: it sits where its own tradition's rules
   force a choice, keeping exactly one perfectly — read with §5's baseline calibration, since *every*
   valid ordering sits at such a choice point and the rules are KW-derived.

### 2. Method in one page

The search space is not "all orderings of 64 hexagrams". It is the space of orderings that preserve the
sequence's **classical pair structure** — the 32 traditional pairs, each placed as a unit in one of two
orientations. That restriction is not an analytic convenience adopted to make the problem tractable; it
is the structure every author in this literature already assumes, and abandoning it would test a claim
none of them made. Within it, an ordering is a placement of 32 pair-units, which is what the encoding
below quantifies over. One further scope fact the reader needs (made explicit 2026-07-30): the CNF
base shared by every target in this report additionally fixes **C2** (no distance-5 boundary), **C4**
(the fixed opening pair), and King Wen's **C5** transition multiset — so every UNSAT verdict below is
a statement over the **C1∩C2∩C4∩C5-valid space**, not over all pairing-preserving (C1-only)
orderings.

**What a SAT solver decides.** Each rule is expressed as constraints over Boolean variables that encode
which pair sits at which position in which orientation. The solver answers exactly one question: does
*any* assignment satisfy all the constraints simultaneously? A "yes" comes with a **witness** — an
explicit ordering you can print and check by hand. A "no" is the stronger and more interesting answer:
it asserts that no ordering exists anywhere in the space, which is a claim about roughly **1.097×10³⁹** candidate
objects that no enumeration could establish. *(Corrected 2026-08-01 from 10³⁸ — that is the C1–C5,
C3-included figure, but §2 fixes this report's base as C1∩C2∩C4∩C5, whose size
[METHODS.md](METHODS.md) gives EXACTLY as 1,097,051,278,789,181,790,036,112,071,176,579,186,688.
Quoting the C3-included number here contradicted the very scope the v1.18 correction established.)*

**What a certificate is, and why it matters here.** An unsatisfiability answer is only as trustworthy as
the solver that produced it, and modern SAT solvers are large, heavily optimised programs. So the solver
is required to emit a **DRAT proof**: a step-by-step derivation that an independent checker (`drat-trim`)
replays mechanically, printing `s VERIFIED`. This removes **our solver** from the trust chain: the
reader regenerates the formula with the documented command, runs the standard checker on the archived
proof, and watches it verify. ⚠ **[SCOPED 2026-09-03 — this read "The reader does not have to trust
our solver, our encoding pipeline, or us" (Codex V2-F04 #2). The encoding pipeline is NOT removed by
DRAT replay, because the documented regeneration command *is* our encoder (`sat.py --emit-cnf`): the
proof certifies that the CNF is unsatisfiable, never that the CNF means what the prose says it means.
The paragraph immediately below names translation error as "the obvious failure mode", and
[METHODS](METHODS.md)'s trust ladder calls this gap out explicitly. What narrows it is the two-way
encoding validation described next, not the certificate; it does not close it (certificates/README § scope).]** Every impossibility claim in the conflict theorem and its cores ships that way; the two CC-N4 equivalence instances in §2 (`sat.py --ccn4-equiv-cnf fwd|rev`) do not — their UNSAT is a recorded solver decision ([SAT_CLI.md](../documentation/SAT_CLI.md)) with no archived certificate; the
certificates are in [certificates/](certificates/) and `verify_all.sh` checks all of them in one command.

**Two-way encoding validation, in plain language.** The obvious failure mode is not a solver bug but a
translation error: encoding a *slightly different* rule than the author stated and then proving something
true about the wrong rule. Guarding against this requires testing the encoding in both directions against
the authors' own published numbers for King Wen. Concretely: `rc4-kwtest` → **UNSAT**, confirming the
encoded gender rule genuinely fails on King Wen at class positions 25/26, exactly where Schulz says it
does; `rc4-kwexempt` → **SAT**, confirming it succeeds once those two positions are exempted, so the
encoding is not simply unsatisfiable for some unrelated reason; and `ccn4-kwtest` → **SAT**, confirming
the encoded trigram configuration is satisfied by King Wen exactly, as reported. The encodings also
reproduce each author's stated tallies before anything else was trusted — 16 of 18 for Moore's parity
rule with both exceptions at 22–23, two rhythm breaks at (7,8) and (22,23), two gender violations at
25/26, and the trigram faces 31/24/26/29. Those are the authors' numbers, not ours, and an encoding that
failed to reproduce them would have been discarded rather than published. **These counts and their exact
positions are emitted by `python3 solve.py --r11-verify` (the `violation positions` line), so a reader
reproduces both the (2,2,2) vector and the pair-slot / inversion-class loci from the shipped code — no
re-instrumentation required.**

### 3. Moore's precursor exists — and three edits is minimal

Moore observed that King Wen complies with his rules at sixteen of eighteen testable positions, with both
exceptions adjacent, and conjectured that an originally compliant ordering had been altered. That
conjecture has a decidable **existence half**, and that half is true: the ordering he hypothesised
exists, and it sits three slot-edits away. Whether the received order was in fact altered is a
historical question no theorem here can decide — §"A Bayesian comparison" weighed exactly that question, and post-CX-26 that
comparison is recorded, not claimed.

**The witness.** `python3 sat.py --witness grand-strict` returns an explicit C1–C5-valid ordering that is
**perfect** on all three graded rules simultaneously: Moore's 2005 parity rule 18/18, Moore's 1989 rhythm
rule with 0 breaks, Schulz's 1990 gender rule with 0 violations, and complement-distance sum C3 ≤ 776 — the command accepts any such model; the pinned witness, [`grand-strict.txt`](evidence/q7_witnesses/grand-strict.txt), has exactly 776, King Wen's own value ("C3 = 776" until 2026-11-11, CX-37C-B).
(`--witness moore-strict` gives the Moore-only precursor.) The sequences are published in
[LITERATURE_RULES_POPULATION_TESTS.md](../documentation/LITERATURE_RULES_POPULATION_TESTS.md) §SAT-decided,
so a reader can check the rule tallies by hand rather than trusting the solver. This settles the
existence half of Moore's conjecture affirmatively: the ordering he hypothesised is not merely plausible,
it is exhibitable.

**The distance is exactly three.** The more informative result is *how far* that precursor sits from the
received order. Two SAT calls bracket it: `moore-strict-near-2` → **UNSAT**, so no jointly compliant
ordering exists within two slot-edits of King Wen; `moore-strict-near-3` → **SAT**, so three suffice.
A three-slot footprint — the 22↔23 transposition, an orientation flip at pair 8, and an orientation flip of King Wen's pair 22 in its new slot (slot 23 counted from one; zero-based slot 22) (without that last flip the ordering keeps one rhythm break) — and two of the
three changed slots sit at the very anomaly Moore identified. ⚠ **[CORRECTED 2026-09-03 — this read
"Three adjacent-position edits" (Codex V2-F04 #7). That is neither the certified quantity nor the
witness's geometry. The `-near-<k>` target suffix (`python3 sat.py --emit-cnf moore-strict-near-3 f.cnf`,
not a flag) encodes "differs from KW in at most k SLOTS" — slots whose
(pair, orientation) content changed — not a count of adjacent moves; the sentence immediately above
already says "slot-edits". And the edits are not adjacent: re-measured against the published witness
2026-09-03, the differing slots are 7, 21 and 22 (pairs 8, 22, 23), so one of the three sits well away
from the other two.]** The UNSAT half is
the load-bearing one and carries its certificate (`moore-strict-near-2.drat.gz`; the formula is refuted by unit propagation alone, so the verdict rests on the regenerated CNF, not on the proof file's bytes); the SAT half is
self-evidencing, since it produces the ordering.

This is what the report means by making the *existence-and-distance content* of a historical conjecture
exact. "The received order looks like a slightly corrupted version of a rule-perfect original" becomes a
measured quantity: minimum edit distance three, established in both directions, machine-checkable in
seconds. What stays outside the theorem is the historical event itself — that a corruption occurred is
not decided here, and §"A Bayesian comparison"'s comparison of that reading against a tendency arranger is recorded, not
claimed (CX-26).

### 4. The conflict theorem

The decisive result is negative, and it is the reason the rest of this report exists.

**Statement.** No C1∩C2∩C4∩C5-valid ordering satisfies all four rules simultaneously.
Moore's parity rule, Moore's rhythm rule, Schulz's gender rule and the Schulz S25–28 trigram
configuration are **jointly unsatisfiable** over the C1∩C2∩C4∩C5 space — the pair-structure space
with the base constraints every encoding in this report fixes (§2). Not rare, not
computationally out of reach — impossible. *(Scope corrected 2026-07-30: earlier versions stated
this at pairing-preserving — C1-only — scope, which the certificate does not establish; the base
CNF fixes C2, C4, and King Wen's C5 multiset for every target. **Correction 2026-08-01:** an earlier
version of this parenthetical asserted that "TR-1's statement of the same theorem was already correctly
scoped." That was false — TR-1 v1.19 (2026-08-01) records that TR-1 carried the mis-scoped statement and
that "v1.18 recorded a propagation that had not happened." TR-1 has since been corrected; this sentence
had not been, so the retraction's own account of its reach was wrong in two reports at once.)*

**How it was checked, and by whom.** The chain is deliberately three-party.
`python3 sat.py --emit-cnf grand-ccn4 f.cnf` generates the formula from the same constraint definitions
the rest of the project uses. **kissat** — an independent, widely used solver we did not write — decides
it UNSAT and emits a DRAT proof. **drat-trim**, an independent checker we also did not write, replays
that proof against the regenerated formula and prints `s VERIFIED`. Our contribution is the encoding,
and that encoding is separately validated against the authors' own King Wen numbers per §2. A reader who
distrusts every piece of our software can still reproduce the formula and re-verify the certificate.

**The result is robust, not brittle.** The v1.6 extension pushed on it from several directions and it
held: the five-rule union is UNSAT; *every* leave-one-out subset of that union is still UNSAT
(`five_loo_parity`, `five_loo_rhythm`, `five_loo_gender`, `five_loo_ccn4`, `five_loo_ccn8`); the
conflict decomposes into minimal **two-rule cores** (four of them — corrected 2026-08-28, §4), so it is not an artifact of piling on
constraints; and the union admits no repair at any edit distance, because it is UNSAT outright (`grander-strict-near-2/3/4` are each
certified UNSAT; each is implied by the union's UNSAT and adds no separate evidence). That lattice does not, on its own, exclude a single fragile encoding choice — every core
but {Schulz gender, CC-N8} runs through the S25–28 encoding, and that one core is unsatisfiable *by
construction* (§Extension, below), so a wrong-but-satisfiable `ccn4` encoding could reproduce the
whole pattern with the cores still minimal. What narrows a fragile encoding — it does not exclude one: four planted mis-encodings pass its King Wen gates (2026-10-02 note below) — is the separate CC-N4
validation battery: `ccn4-kwtest` (King Wen pinned against the clauses as stated — expect **SAT**)
and `ccn4-kwfail` (the required S25/S26 and S27/S28 faces swapped, a derangement on distinct values,
so King Wen must mismatch at all four stations — expect **UNSAT**), with those faces derived at
import from `solve.reg_ccn4` / `solve._reg_stations` and cross-checked against an independent
replica on King Wen, 300 seeded random permutations and three targeted mutants
([`sat.py`](../sat.py):458-521) rather than hand-written. ⚠ *(Named 2026-09-25, Codex v3 review, V3B-05#6: these checks run when `sat.py` is imported, so `python3 -c "import sat"` exits 0 only if the replica agrees on King Wen, on all 300 permutations drawn from `random.Random(2016)`, and on the three mutants. They test the face derivation, not the clauses `sat.py` emits.)* The lattice shows the conflict is not an
artifact of piling on constraints; the battery is the evidence that the trigram clauses say what the rule
says at King Wen and on the 300 sampled permutations; it does not exercise the emitted clauses on a non-King-Wen model (a separate test has done so since 2026-09-29, `tests.py` `TestSatEmittedClausesNonKW`, on the 44 public non-King-Wen witnesses and one constructed sequence — tested, not proved). ⚠ *(2026-10-02, Q-934: of those 44 witnesses 43 violate CC-N4, so the positive side of that test was King Wen plus one — and four planted mis-encodings of the S25–28 family pass both KW-forced gates and that witness set [`tests.py` `TestSatCcn4ClausesBeyondKingWen`]. The family is now checked against an independently written encoding of the rule over EVERY C1-valid ordering with the (63, 0) opening the encoding fixes (slots 1–31 are the variables) by two SAT instances, `sat.py --ccn4-equiv-cnf fwd` and `rev`, both UNSAT [SAT_CLI.md], and against `solve.reg_ccn4` on 1,039 seeded orderings of both polarities that catch all four mis-encodings. What the theorem's UNSAT rests on, for this conjunct, is therefore that `solve.reg_ccn4` is Schulz's rule — a reading of the source, not an encoding question.)* ⚠ **[CORRECTED 2026-09-01 — this read "A single fragile encoding choice cannot produce that
pattern", attributing to the lattice an exclusion the lattice does not carry.]**

**One honest qualification about the trigram rule.** Of the four, the S25–28 trigram configuration is the
most **data-like**: it is a description of a specific local feature of the received sequence, and King
Wen satisfies it exactly, by construction of how it was stated. A rule read off the object it then
"explains" carries less evidential weight than one stated independently, and this is priced accordingly
elsewhere in the suite ([CRITIQUE.md](../documentation/CRITIQUE.md) §"Observable-selection accounting";
[TR-9](TR9_PRICING_THE_CONSTRAINTS.md)). It matters here because the conflict theorem is a statement
about the rules in the strict forms encoded here (Schulz's source form of the gender rule admits one adjacent exception pair, `solve.py rc4`, and under it the fourth core does not arise; the four-rule conflict survives through the Moore cores, whose two-rule instances do not involve the gender rule — [core_parity_ccn4_unsat.drat.gz](certificates/core_parity_ccn4_unsat.drat.gz) and [core_rhythm_ccn4_unsat.drat.gz](certificates/core_rhythm_ccn4_unsat.drat.gz); this cited TR-1 § scope until 2026-10-17, CX-35T-E, and TR-1 limits its certified claim to the strict forms), and a reader is entitled to know that one of the four is
more descriptive than explanatory. What the leave-one-out certificates establish is narrower than
this paragraph used to claim. *A* conflict among the five stated rules does survive the trigram
rule's removal — `five_loo_ccn4` is UNSAT — but the only trigram-free minimal two-rule core is
{Schulz gender, CC-N8}, which the Extension below discloses as incompatible **by construction**, so
that surviving conflict runs through the definitional core alone. The **four-rule theorem of this
section does not survive the trigram rule's removal**: dropping it leaves {Moore parity, Moore
rhythm, Schulz gender} = `grand-strict`, which is *satisfiable* — §3's grand precursor is the
explicit witness, achieving all three exactly. The four-rule theorem's weight therefore does rest on
the trigram rule, at the data-like discount priced above. ⚠ **[CORRECTED 2026-09-01 — this read
"The theorem survives its removal — that is exactly what the leave-one-out certificates establish —
so the conclusion does not rest on it." That is false for the four-rule theorem, whose satisfying
witness this same report publishes in §3, and true for the five-rule union only through the core it
itself calls a definitional triviality.]**

**What follows.** The exceptions that Zhu Yuansheng, Moore and Schulz each recorded independently are not
evidence of damage to an original perfect under the full four-rule inventory, because no such original
could exist (damage relative to the three-graded-rule precursor, which does exist, is the separate
question weighed in the Bayesian section). They are **consistent with** a
forced trade-off among competing regularities within C1∩C2∩C4∩C5 ⚠ **[CORRECTED 2026-09-25 — this sentence still called the exceptions the visible seam of that trade-off, as established fact; the 2026-09-07 narrowing to "consistent with" reached the two other sites but missed this one, split across two lines. The certificate shows only that no C1∩C2∩C4∩C5-valid ordering reaches zero on all four rules. Codex v3 review, V3B-05#8.]** King Wen keeps one rule exactly and misses the other three by two each — **not, as this previously claimed, by the smallest possible margins** ⚠ **[CORRECTED 2026-08-28 — the superlative is UNSUPPORTED. TR-2's own evidence file `reports/evidence/f11/f11_runA.out` contains `f11_hist 1 1 0` and `f11_hist 2 1 1`, both componentwise better than King Wen's `2 2 2` with nonzero measured mass. That histogram is not CC-N4-conditioned, so whether any such ordering also satisfies the fourth rule has never been checked — which makes the claim unsupported rather than simply false. See CORRECTIONS.md]**

**Baseline calibration — how far that may be read (added 2026-08-01).** It is tempting to read the
preceding sentence as saying King Wen is a *good solution* to the unsatisfiable problem, and this report
did read it that way until now. That inference does not survive its own baseline. **All four rules are
KW-derived** — each was selected because King Wen exhibits it, even where its stated form is general — so
King Wen scoring well on all four at once (nearness to their joint Pareto frontier is unverified: no extremal check exists) is **expected rather than an efficiency result**, and no
arbitrary-rule-bundle baseline exists to price it against. The same calibration is carried by
[TR-1](TR1_EIGHT_CENTURIES_MEASURED.md) §5 and
[LITERATURE_RULES_POPULATION_TESTS.md](../documentation/LITERATURE_RULES_POPULATION_TESTS.md); TR-1 v1.14
restated its own §5 headline from an *optimum* to a **trade-off position** on exactly this ground. Note also
that UNSAT is a statement about *every* C1∩C2∩C4∩C5-valid ordering: all of them sit where the rules force
a choice, so being at a trade-off point is not by itself KW-specific. What is specific to King Wen is
narrower — the miss margin of 2 (**measured**, not certified: no certificate excludes a miss of 1, see
v1.17) and exact satisfaction of `ccn4`, the most data-like of the four by this report's own §4
qualification.

## Verification Guide
- Every theorem: a command + a certificate (the two CC-N4 equivalence instances: a command and a recorded solver decision, no certificate). Encodings: validated two ways in-repo; the encodings' rule
  semantics were verified to reproduce each author's stated KW values before anything else was trusted.
- "Did you interpret the rules correctly?" -> the KW-value reproduction gates (16/18 at 22-23; 2 breaks
  at (7,8),(22,23); 2 violations at 25/26; the trigram faces 31/24/26/29) — the authors' own numbers.
- Scope honesty: theorem is about the rules in the strict forms encoded here, not Schulz's exception-admitting source form; no claim about the arranger's intent.
- AI disclosure per policy; results independent of provenance.

### Commands
All targets are in the public repo's `sat.py` (encoding derived from solve.py's constraint
definitions; [TR-1](TR1_EIGHT_CENTURIES_MEASURED.md)'s Verification Guide carries the full kit; environment/versions per METHODS.md).
Every verdict below was re-verified 2026-07-03 on a 2-core box; each command completes in seconds
(kissat on PATH required for `--witness`).
- **Grand precursor exists (abstract claims 1–2; §3):** `python3 sat.py --witness grand-strict` →
  explicit C1–C5-valid ordering with Moore 2005 parity 18/18, Moore 1989 rhythm 0 breaks, Schulz
  gender 0 violations, C3 = 776 (`python3 sat.py --witness moore-strict` for the Moore-only
  precursor; published sequences in [LITERATURE_RULES_POPULATION_TESTS.md](../documentation/LITERATURE_RULES_POPULATION_TESTS.md) §SAT-decided).
- **Three edits is minimal (§3):**
  `python3 sat.py --emit-cnf moore-strict-near-2 f.cnf && kissat f.cnf` → UNSAT (no jointly
  compliant ordering within 2 slot-edits of KW; a fortiori under C3);
  `python3 sat.py --emit-cnf moore-strict-near-3 f.cnf && kissat f.cnf` → SAT (3 suffices).
- **The conflict theorem (§4):**
  `python3 sat.py --emit-cnf grand-ccn4 f.cnf && kissat f.cnf f.drat` → UNSAT;
  `drat-trim f.cnf f.drat` → `s VERIFIED`.
- **Encoding gates (§2 — two-way validation against the authors' own KW values), each via
  `python3 sat.py --emit-cnf <target> f.cnf && kissat f.cnf`:** `rc4-kwtest` → UNSAT (KW violates
  the gender rule at class positions 25/26); `rc4-kwexempt` → SAT (KW satisfies it with positions
  25/26 exempt); `ccn4-kwtest` → SAT (KW satisfies the trigram configuration exactly).

## Figure

![Four-row comparison table of the four conflicting rules, with a King Wen column and a precursor column: King Wen has 2 misses (16/18) on Moore's 2005 parity rule, 2 breaks of Moore's 1989 rhythm rule and 2 violations of Schulz's 1990 gender rule, and satisfies Schulz's trigram configuration of stations 25–28 exactly; the grand unified precursor, 3 slot-edits from King Wen, has 0 on the first three and violates the trigram configuration — no C1∩C2∩C4∩C5-valid ordering achieves zero on all four. A note defines a station as one of Lai Zhide's 36 consolidated units.](figures/fig_tr1_rules_tradeoff.png)

*The forced trade-off (§4–5, shared with [TR-1](TR1_EIGHT_CENTURIES_MEASURED.md) §5), as a four-row table with one column per ordering. King Wen
misses the three graded rules by two each and keeps the trigram configuration of stations 25–28 (Lai Zhide's units)
exactly; ⚠ **[CORRECTED 2026-08-28 — "minimal" is UNSUPPORTED: `reports/evidence/f11/f11_runA.out` carries `f11_hist 1 1 0` and `f11_hist 2 1 1`, both componentwise better than KW's `2 2 2` with nonzero mass, and the histogram is not CC-N4-conditioned so no extremal check exists. The image itself kept the withdrawn wording until 2026-09-02, when the generator string was fixed and the PNG/SVG regenerated. See CORRECTIONS.md]** the grand unified precursor (3 slot-edits from KW) perfects those three and breaks the
trigram configuration — a binary configuration rule with no graded miss count. The joint-UNSAT
certificate says no C1∩C2∩C4∩C5-valid ordering reaches zero on all four axes: the received order's irregularities are
**consistent with** this forced choice, and **cannot** be damage to a once-perfect-under-all-four original — none could exist. Generated by
[`viz/report_figures.py`](../viz/report_figures.py); [SVG](figures/fig_tr1_rules_tradeoff.svg).*

## Extension (v1.6): the conflict's fine structure — the minimal two-rule cores

Adding a fifth discriminating rule from the population scoreboard (Schulz's exception
co-location rule, CC-N8) sharpens the theorem in two ways, both certificate-backed and re-verified on
independent hardware:

1. **The five-rule union is unconditionally unsatisfiable** — not merely "no perfect ordering": no
   C1∩C2∩C4∩C5-valid ordering satisfies the five rules at ANY repair distance (the near-2/near-3/near-4
   restrictions are certified UNSAT as well; each is implied by the union's UNSAT and adds no separate evidence).
2. **The conflict decomposes into minimal two-rule cores**: {Moore parity, Schulz S25–28},
   {Moore rhythm, Schulz S25–28}, {Schulz gender, CC-N8}, and **{Schulz gender, Schulz S25–28}**.
   ⚠ **[CORRECTED 2026-08-28 — this read "three minimal two-rule cores" and listed only the first
   three. A FOURTH minimal core exists: {Schulz gender, Schulz S25–28} is unsatisfiable while each
   of its two rules is satisfiable alone. Verified twice independently: a full census of the
   five-rule conflict lattice, and a separate re-derivation that built the CNF from scratch
   (7,035 vars / 243,175 clauses), solved it (kissat `s UNSATISFIABLE`), replayed its own proof
   (drat-trim `s VERIFIED`), and passed a SAT control ({parity, rhythm} → `s SATISFIABLE`) to show
   the check can return either answer. Certificate: `core_gender_ccn4_unsat.drat`. The theorem in
   item 1 is UNAFFECTED — a further core makes the conflict tighter, not weaker. See CORRECTIONS.md.]** Every leave-one-out four-subset of the
   five rules remains unsatisfiable, and each core is a two-rule contradiction on its own. ⚠ *(Scoped 2026-09-25, Codex v3 review, V3B-05#6 and #9: the UNSAT halves have certificates in [reports/certificates/](certificates/README.md), the four `core_*` and five `five_loo_*` files. The satisfiable-alone halves are witnessed ([grand-strict.txt](evidence/q7_witnesses/grand-strict.txt), and King Wen itself); the full census of the lattice is not archived (corrected 2026-10-17, CX-35T-E: this said the halves were not archived either). `python3 sat.py --emit-cnf five-sub-<rule>[+<rule>…] f.cnf` writes any subset's CNF for a solver, but the census was not re-run for this note.)* In
   particular, the four-rule system of the main theorem was not a MINIMAL unsatisfiable set — the
   gender rule is not needed for that instance of the conflict. The main theorem's statement is
   unaffected; its anatomy is now finer: the literature's rules do not fail jointly in one tangle,
   they fail in specific pairs. One disclosure the uniform presentation of the cores previously
   omitted (added 2026-07-30): the core **{Schulz gender, CC-N8} is incompatible by
   construction** — CC-N8 requires the gender rule's violations to sit exactly at class positions
   25/26 while the strict gender rule demands zero violations, so that core is a definitional
   triviality rather than a discovered combinatorial fact (the encoding keeps CC-N8 as stated so the
   semantic conflict is itself certificate-backed). One further core is definitional in the same
   operative sense, one evaluation step removed (ruled 2026-09-02): **{Schulz gender, Schulz S25–28}**.
   S25–28 pins the faces at stations 25 and 26 to popcounts 5 and 2, and each violates the strict
   gender rule at its own parity — either station alone contradicts it, and popcount is
   reversal-invariant, so no orientation escapes. S25–28's *statement* never mentions gender, which is
   why the pair hid from every census until 2026-08-28 — a fact about the audit history, not about
   the pair's structure. Its certificate is retained because it makes certificate-backed the weaker
   statement that Schulz's S25–28 configuration is incompatible with an exception-free gender ordering — some exception is unavoidable. That the exceptions fall at the published locus, stations 25/26, is the hand check in § Extension, not what the certificate refutes.
   The other two cores — {Moore parity,
   S25–28} and {Moore rhythm, S25–28} — are genuine discoveries: both Moore rules are aggregates over
   all 32 slots; the two cores are nonetheless decidable by hand from the four pinned faces (parity: faces 31 and 29 sit three slots apart and have popcounts 5 and 4, so strict alternation forces opposite parities; rhythm: faces 31 and 24 are adjacent applicable slots that both carry rhythm flag 0, a break). The solver certified them; it was not needed to decide them.
   Both genuine cores run through S25–28 (cf. §4's dependence statement), and
   the four-rule conflict theorem of §4 does not involve CC-N8 at all.

Certificates: fifteen DRAT proofs — the union (1), its near-2/3/4 repair ladder (3), all five
leave-one-out subsets (5), all four two-rule cores (4: `core_parity_ccn4_unsat.drat.gz`,
`core_rhythm_ccn4_unsat.drat.gz`, `core_gender_ccn8_unsat.drat.gz`, and `core_gender_ccn4_unsat.drat.gz`,
shipped 2026-09-02), and two encoding-validation gates (ccn8-kwfail, ccn8-kwchain-not) — **all archived
in [certificates/](certificates/)** alongside the original five conflict certificates (24 in the
directory today — see certificates/README; each mapped to its `sat.py --emit-cnf` regeneration command
in certificates/README.md and checked by verify_all.sh). Every one drat-trim verified; the fourteen of
v1.6 were re-verified as a set against freshly regenerated encodings on a separate machine, and the 21
certificates archived before 2026-09-02 additionally passed the formally verified checker cake_lpr on
2026-07-27 ([SAT_CLI.md](../documentation/SAT_CLI.md)).

The fourth core's certificate, `core_gender_ccn4_unsat.drat.gz`, was produced off-tree on 2026-08-28
(kissat 4.0.1, drat-trim `s VERIFIED`, both singletons SAT so the core is minimal) and shipped to
certificates/ on 2026-09-02 with its regeneration row (`five-sub-gender+ccn4`, 7,035 vars /
243,175 clauses) and its `verify_all.sh` entry. **Its checker coverage briefly lagged the other 21's, was
stated rather than blurred, and has since been brought level.** For part of 2026-09-02 it carried
drat-trim only, because the 21 earlier certificates had also gone through drat-trim → LRAT →
cake_lpr — the formally verified checker — in the batch of 2026-07-27, which this certificate
postdates. Later the same day both gaps were closed on a host carrying drat-trim: the shipped
directory replayed **22/22 with zero failures**, and the fourth core went through the full LRAT →
cake_lpr chain to `s VERIFIED UNSAT`. The cake_lpr binary was rebuilt from the same pin
`a36874a8` and its compiled sha is byte-identical to the 2026-07-27 batch binary, so the parity is
with provably the same checker, not merely one of the same name. **All 24 archived certificates rest
on the formally verified checker, measured 2026-09-19.** ⚠ **[UPDATED 2026-09-19 — this read "All 22
certificates now rest on a formally verified checker," which was true when written on 2026-09-02 and
went stale on 2026-09-03, when the two cardinality-only subset proofs `alt_le_14_noY_unsat` /
`alt_ge_16_noY_unsat` were archived carrying a drat-trim leg only. On 2026-09-19 the whole
24-certificate archive was taken through `drat-trim … -L <lrat>` → `cake_lpr` by
`reports/certificates/verify_all.sh`: **24/24 `s VERIFIED UNSAT`, zero failures**, on cake_lpr pin
`a36874a8` (`cake_lpr.S` sha256 `2f3af32d…`; the run binary is named by
`CAKE_LPR_ID=98c1649d…`). **The scope is unchanged and is §2's own:** what cake_lpr certifies is that
each archived proof refutes the CNF `sat.py --emit-cnf` regenerates — never that the CNF means what
this report's prose says it means. "24/24 verified" is a statement about the proofs, not about the
mathematics — and it counts proof *files*: `grand_ccn4_unsat` and `five_loo_ccn8_unsat` decompress to the same
DRAT under two target names (the five-rule union minus CC-N8 is the four-rule conflict set), so the archive
holds **23 distinct refutations in 24 files** (noted 2026-09-21, Q-640; `reports/certificates/README.md`
§"Files and proofs are counted separately").]** Details, including the red tests run before that pass was trusted, are in
`reports/certificates/README.md` §Checker coverage.

## A Bayesian comparison: corruption vs. tendency (v1.7)

The conflict theorem settles what cannot exist: no C1∩C2∩C4∩C5-valid ordering perfect under all four
rules. The three **graded** rules — Moore's 2005 parity, Moore's 1989 rhythm, Schulz's 1990 gender rule
(its exceptions first noted by Zhu Yuansheng in the 13th century) — are jointly satisfiable: the grand
precursor of §3 achieves all three exactly, and the received order sits exactly three slot-edits from it.
Its six rule-violations are **not** all at one locus (an earlier version of this report said they were;
corrected 2026-07-20 by direct computation against the scorers; reproduce via `python3 solve.py --r11-verify`). Exactly: the two Moore-parity breaks and
one of the two Moore-rhythm breaks fall at **pair-slots 22–23** — the anomaly Moore identified — while the
second rhythm break is at **pair-slots (7,8)** and the two Schulz-gender violations are at
**inversion-class positions 25–26** (a different coordinate system from the pair-slots). Five of the six
cluster at the flagged locus (the two gender violations at inversion-class positions 25–26 are pair-slots 22–23 in the other coordinate system, TR-1 §4(c)); one — the rhythm break at pair-slots (7,8) — does not.
**A definitional caution (F-46):** the *clustering* at 22–23 is less surprising than it first reads. Moore
and Schulz each described their rules' exceptions *with reference to* that anomaly, so parity and one
rhythm break landing there is partly a property of how the rules were stated, not solely a discovered
coincidence — and, as the positions above show, the fit is partial rather than total. The certificate-backed
content (that three edits suffice, and that all four rules cannot hold at once) does not depend on the
co-location being surprising. §5
left the reading of that residual anomaly open: restricted corruption, or tendencies? This section weighs
that question — within a two-model comparison conditioned on the literature's rules, the strongest reading
the data support and no more — by a pre-registered Bayesian comparison of the two readings the
literature itself supplies:

- **M_corr (corruption):** an originally rule-perfect ordering (under the three graded rules) was hit by
  a small physical transmission accident. The alteration conjecture is **Moore's** (1989, 2005): a
  compliant original later altered. Schulz *documented* exceptions at the same locus but read them the
  opposite way — as intentional, exceptions that stand out by design to point at the patterns they
  figure in — a reading this report finds consistent with the exact trade-off but cannot establish (structure item 5),
  so he is not a party to the corruption conjecture.
  [Rutt (1996)](../documentation/CITATIONS.md#rutt1996) — cited at second hand, via
  [Hacker & Moore (2003)](../documentation/CITATIONS.md#hacker-moore2003), which is where this project
  read him — supplies only the physical *possibility*: cord-fraying on re-strung bamboo slats. The
  event space this model integrates over — disjoint adjacent transpositions plus slat inversions,
  geometric in k, under the two adjacency-weighting variants — is **this work's operationalization** of
  that possibility, not a restriction Rutt states
  ([evidence/f11/RESULTS.md](evidence/f11/RESULTS.md) §3). This section quantifies Moore's conjecture.
  *(Corrected 2026-09-02: this bullet credited the alteration conjecture to Schulz as well as Moore,
  against his own published reading and this report's, and credited the event space's operational
  content to Rutt, whose held source supplies only the physical possibility.)*
- **M_tend (tendency):** the arranger held the three rules as soft preferences (a Gibbs strength λ),
  never exactly; the anomaly is ordinary imperfection, with no corruption event at all.

**Scope caveat, stated before the result.** This is a comparison of exactly **two** models, conditioned
on the literature's three rules being the relevant regularities. A Bayes factor between them says which
of the two the data favor — it is **not proof of corruption in any absolute sense**, and it does not
test whether the rules themselves are the right lens (e.g., against the rules being post-hoc
pattern-noise on a sequence arranged by entirely other principles — a separate question, outside this
test's scope). It also does not conflict with this report's headline: the theorem rules out an
all-four-rule original; this comparison concerns only the three graded rules, whose joint perfection is
achievable.

**Pre-registration discipline.** The model forms, the two corruption-location variants (uniform edit
location; bamboo-adjacent-biased), the 50:50 model prior, and the Jeffreys decision bands (BF > 10
substantial, BF > 100 strong) were frozen by operator sign-off on 2026-07-04, **before** the runs were
executed, with a pre-committed publish-whatever-it-says clause: the full sensitivity table would be
published regardless of direction. Nothing was altered after seeing the numbers except the numbers
themselves. One disclosed gap: the frozen document left the parameter-prior grids symbolic; they were
declared wide at computation time (λ spanning 2 orders of magnitude, p_c from 0.05 to 0.9, about 1.26; uniform weights), and the full
per-gridpoint likelihood tables are published so any reader can re-weight them.

**Band provenance (disclosure added 2026-08-06).** The decision bands above — BF > 10 "substantial",
BF > 100 "strong" — were fixed in advance in the 2026-07-04 freeze and are applied consistently
throughout this report and the F11 evidence bundle. They are a **project convention loosely following
[Jeffreys (1961)](../documentation/CITATIONS.md#jeffreys1961), not a quotation of his table**, and
they match neither published scale: Jeffreys' own "substantial" grade is ≈3.2–10 (with "strong"
beginning at 10), and the [Kass & Raftery (1995)](../documentation/CITATIONS.md#kass-raftery1995)
scale places "strong" at 20–150. Each frozen threshold sits at or above its published counterpart —
BF > 10 for "substantial" where Jeffreys starts that grade at ≈3.2, BF > 100 for "strong" where
Jeffreys' begins at 10 and Kass–Raftery's at 20 — so any verdict clearing the frozen bands also
clears both published tables; the BF (≈5.2×10³–6.3×10³ — since withdrawn as a claimed result,
CX-26) sat far inside the strongest grade of either. The band values are deliberately **not** re-fitted to either source here: re-labelling
frozen decision bands after the results are known would convert a citation gap into a
pre-registration violation. The convention is disclosed instead, with both sources cited.

**What is publicly verifiable about the freeze — and what is not (disclosure added 2026-07-26, mirroring
the standard TR-10 v1.7 set for its own pre-registrations).** The freeze-before-measurement claim above
is **operator-attested, not publicly verifiable**: the first public commit carrying the frozen design
([`reports/evidence/f11/PREREGISTRATION.md`](evidence/f11/PREREGISTRATION.md), commit `c0b0ef6`,
2026-07-04 22:10 UTC) also carries the results bundle — registration and measurement landed the same
day, and no earlier public commit contains the frozen text alone, so an external reviewer cannot
distinguish freeze-before-measure from batch-landing from the git record. Because this section reports
a **positive** result (as registered; the Bayes factor was withdrawn 2026-08-07, CX-26), that distinction is load-bearing, and readers who discount unverifiable freezes
should weight instead the features that hold regardless of freeze timing: the pre-committed
publish-whatever-it-says clause was honored; the full 24-configuration sensitivity grid is published and
its direction never flips (worst gridpoint BF = 3.3, still > 1); the symbolic-parameter-grid gap is
disclosed above with the per-gridpoint likelihood tables published for reader re-weighting; and the
subsequent stop-flag episode (v1.10–v1.12) shows the pre-registered gates were enforced against the
result's favor. (Contrast the four-class comparison below, whose design summary was publicly committed in v1.9 on 2026-07-10,
ten days before its calibration measurement; its numeric grids and confusability bar were frozen privately (§6.3) — a partly
public anchor.)

**The result.** Both models are full generative models over the orientation-explicit C1–C5 space (the shared
substrate, which cancels), evaluated at the exact received sequence. **Status (2026-08-07,
[CORRECTIONS](../documentation/CORRECTIONS.md) CX-26): every figure in this section is the
as-computed record, retained under this suite's append-only convention; the Bayes factors and the
posterior are WITHDRAWN as claimed results — see the calibration bullet below.**

- **BF(corruption/tendency) ≈ 6.6×10³** (variant U, uniform edit location) and **≈ 7.9×10³** (variant A,
  bamboo-adjacent-biased) at the primary configuration — both exceed the frozen BF > 100 "strong" band
  by well over an order of magnitude. *(These are the **as-computed v1.7** figures, retained rather than
  rewritten per this suite's append-only convention. They were **superseded by v1.12** (2026-07-13): the
  four-seed direct re-measurement N_gs = 4.50×10²⁵ (±6%) gives the live headline
  **BF ≈ 5.2×10³ (U) / 6.3×10³ (A)** — see §"Stop-flag resolution" below, and the same banner on
  [evidence/f11/RESULTS.md](evidence/f11/RESULTS.md). Direction and Jeffreys band unchanged; the
  headline is ×0.79 smaller. Pointer added 2026-08-04 — the correction previously sat 88 lines away.)*
- Under the frozen 50:50 model prior, **posterior P(corruption | data) ≈ 0.9998** (as-computed; withdrawn as a claim, CX-26).
- **Scope of these figures.** The Bayes factor and posterior are *pairwise*: corruption versus
  soft-preference arranger, and nothing else. They exclude neither a **greedy/local builder** (M_G) nor a
  **uniform-valid null** in which the three rules are post-hoc regularities rather than generative ones
  (M0). Both were pre-registered in the four-class comparison below, whose calibration gate **ran and
  vetoed**, so no four-class Bayes factor exists or will be computed (§6.3); those two rivals therefore
  remain **open — untested, not defeated** — and no figure in this section bears on either. A posterior
  of 0.9998 *within a two-model pair* is not a 0.9998 posterior that the sequence was corrupted.
- **These figures are NOT calibrated in the pooled sense** (added 2026-08-04; see
  [CORRECTIONS](../documentation/CORRECTIONS.md) CX-25). The two-class pair behind these numbers has
  now been through its own pre-registered confusability gate, bar frozen at 70/100 and seed published
  before the run. **M_corr self-recovery PASSED at 93/100; M_tend self-recovery FAILED at 68/100, so
  the gate vetoed.** (Attested, not reproducible: the Half A/B driver did not survive — [evidence/f11halfb/README.md](evidence/f11halfb/README.md).) An n=1000 extension (same seed, the original 100 draws bit-identical inside it)
  estimates the rate at **0.714, 95% CI [0.685, 0.741]** — an interval that still straddles the bar.
  The failure is concentrated in one stratum: at **V=0** the two models are provably
  confusable (**0/277**, upper bound 1.4%), because a V=0 tendency draw lands inside the grand-strict
  set, which is exactly the support of M_corr's precursor distribution (M_corr's own draws, corrupted precursors, are not confined to it — King Wen is outside it); **nine further failures sit at V=1–4** (**56/63** at V=1–2,
  **59/61** at V=3–4); at **V≥5** there are none (**599/599**).
  The received sequence has **V=6**, which falls in the **V=5–7 stratum**, where self-recovery is 51/51.
  ⚠ **[CORRECTED 2026-09-24 (v1.35; Codex V3A-088#1, Q-742) — this called the failure a step function
  limited to V=0 and gave 51/51 as V=6's own rate (registered as RP-dd3c5c35). The by-V table of record
  ([f11halfb/RESULTS.md](evidence/f11halfb/RESULTS.md) §"by V") shows 7 failures at V=1–2 and 2 at
  V=3–4, and its 51/51 is the pooled V=5–7 stratum, not V=6 alone. The 0/277, the 599/599, the veto and
  the withdrawal of the BF (CX-26) are unchanged.]** **This does not license calling the
  pair calibrated on the strength of that stratum** — the extension's pre-registration defines no bar
  at n=1000 and cannot produce a PASS, and the question the published claim actually turns on ("at
  V≈6, are these two models distinguishable?") would be a *new* instrument whose threshold must be
  frozen before it runs. *(Superseded 2026-08-07 —
  [CORRECTIONS](../documentation/CORRECTIONS.md) CX-26.)* This bullet originally closed: "The BF and
  posterior above are unchanged and not withdrawn; their *calibration support* is." That split is no
  longer defended: **the BF and posterior are withdrawn as claimed results.** The numbers stay on
  this page as the as-computed record — the computation is not in dispute — but they are recorded,
  not claimed, and assert no verdict; the V-matched gate above could not restore one ("pending the V-matched gate" until 2026-11-11, CX-37C-B).
- **Sensitivity:** across every one of the 24 configurations (the registration fixed the two corruption-location variants and that the priors would be marginalised over declared grids, and committed to publishing the full table; the numeric grids were declared at computation time (evidence/f11/RESULTS.md §0) and it did not name the 24 — "pre-committed" until 2026-10-17, CX-35T-F), the BF ranges
  **1.4×10³ – 2.7×10⁴**; the direction never flips anywhere in the sensitivity space. Even a reader free
  to concentrate all prior mass on the single most tendency-favorable gridpoint of both parameter grids
  cannot push the evidence below the substantial band except marginally at that one corner (worst
  gridpoint BF = 3.3, still above 1; 46 of 49 gridpoints give BF > 100).

Why so one-sided, in one sentence: the tendency model must pay for the enormous near-compliant
population its soft preference admits, while the corruption model concentrates its mass on sequences a
few edits from strictness — and the received order is one of very few such sequences (2 of the 7,975
possible 3-edit events land in the rule-perfect set, a fact established by exact enumeration, and the
SAT-certified minimal repair distance of 3 is reproduced by that same enumeration).

**The weakest ingredient, honestly.** The size of the triple-strict (rule-perfect) population,
N_gs, was at publication time a **derived** quantity — the single least-precise ingredient in the
computation, its two derivations disagreeing by ×3.5 (3.57×10²⁵ vs 1.03×10²⁵); per the
strictest-reading rule the larger (corruption-weakening) value was primary. It has since been
measured **directly** at N_gs = 4.50×10²⁵ (±6%, four independent seeds) — see the stop-flag
resolution below, which this paragraph's original wording triggered: the pre-registered gate on the
derived bracket fired, was investigated, and is closed. Under the measured value the headline
weakens by ×0.79 and no configuration leaves the strong band; the flip threshold is 52× away.

**Stop-flag resolution (v1.12, 2026-07-13): the pre-registered gate fired, was investigated, and
is CLOSED — verdict re-affirmed** *(historical: the verdict was withdrawn 2026-08-07, CX-26)*. The v1.10 annotation recorded that the four-class extension's
ingredient run measured N_gs **directly** for the first time (5.00×10²⁵, relative error 16.7%)
and that this fell outside the derived bracket [1.03, 3.57]×10²⁵, triggering the pre-registered
stop-and-investigate rule. The investigation ran in stages, all archived in
[evidence/r11/](evidence/r11/):

*Diagnosis.* The "bracket" was never a confidence interval. Its endpoints are two **point
estimates** of the same derived quantity — a rare conditional fraction times a population size —
and neither carried propagated uncertainty: one multiplies a three-significant-figure scoreboard
fraction whose sampling error was unknown; the other is a single sparse histogram cell with no
interval at all. ⚠ *(The two operands, named 2026-09-25, Codex v3 review, V3B-05#19: `0 viol: 0.000327` ([evidence/f11/f11_runC.out](evidence/f11/f11_runC.out):15) times that file's line-4 estimate 1.091306×10²⁹ gives 3.57×10²⁵; the cell `f11_hist 0 0 0 8.8276943829e-05` (`f11_runB.out`:19) times its line-4 estimate 1.165830×10²⁹ gives 1.03×10²⁵.)* Empirically, independent draws of that derived estimator at comparable budgets
span 1.03–3.57×10²⁵ with a higher-budget draw between them at 1.73×10²⁵ — a per-draw scatter of
roughly ×2–4. Weighted rare-event estimators of this kind are also right-skewed (typical draws land
below the mean), so a span of typical draws is predictably centered low, and a correct direct
measurement landing **above** it is the expected signature of the flaw. The stop rule itself worked
exactly as designed — it halted integration and forced this investigation; the defective part was
the reference interval it compared against.

*Re-measurement.* Four independent-seed direct runs (5.5×10¹⁰ probes each, composed in-walk
triple-strict prune) give 4.15, 4.99, 4.34, 4.53 ×10²⁵ — mutually consistent (χ²₃ = 1.4,
p ≈ 0.7) — pooling to **N_gs = 4.50×10²⁵** with a conservative propagated relative error of 6.1%
(95% CI [3.96, 5.05]×10²⁵; the empirical between-seed scatter gives 4.0%, and the larger figure is
adopted). ⚠ *(Pooling rule stated 2026-09-25, Codex v3 review, V3B-05#21: the four runs print relerr 9.47%, 13.82%, 13.91% and 10.56%. N_gs is their unweighted mean. Its SE is √(ΣSEᵢ²)/4, where SEᵢ is run i's printed 95% half-width over 1.96, and χ²₃ = Σ(Nᵢ − N̄)²/SEᵢ². Recomputed from the four archived `seed*_*.out` files in [evidence/r11/](evidence/r11/): 4.5031×10²⁵, 6.14%, χ²₃ = 1.36.)* Correctness evidence: the build's self-test sha check and the two-language
KW axis-reproduction gate pass at each start of the battery (two starts in `battery.log`; checked per start, not per run); an independent in-walk full-scan re-scorer reports zero mismatches on
every reached leaf with C3 ≤ 776 in all four runs (the re-scorer is called only inside that branch); and exact brute-force counts of three non-empty deep subtrees
are reproduced by the estimator machinery to within 0.11%. ⚠ *(Sourced 2026-09-25, Codex v3 review, V3B-05#22: each `seed*_*.out` prints `gender-strict leaf cross-check mismatches (must be 0): 0`. The three subtrees are rows 20036, 20057 and 22015 of `exact_audit.tsv`, exact counts 253,232, 75,971,424 and 1,106,032, estimated at −0.105%, −0.017% and +0.027%.)*

*The three convergence gates.* The pre-registered convergence rule required three cross-checks, and
all three now pass. (1) The four-seed χ² consistency check agrees at ~1σ. (2) A Moore-strict-only
derived re-run — now instrumented with a propagated CI, closing the gap that made the original
bracket unsound — lands 1.9σ below the direct value (consistent; that path is intrinsically noisy). ⚠ **[Scope note 2026-09-25 (v1.37; Q-713):** the 1.9σ is a Wald distance on the two printed SEs, and the derived path's 65% relerr lies outside the 5–30% range in which [METHODS](METHODS.md) §"Statistics conventions" calibrates that interval, so it reads as order-of-magnitude only; on a log scale the distance is 1.26–1.38σ, and gate 3 passes on either reading.]**
(3) A stratified-start cross-check was at first un-poolable: its estimator was found to mis-compose
the strict prunes with fixed-prefix starts, biasing the naive branch sum upward (3.35σ high). That
composition defect was repaired with an estimator-only, self-test-neutral fix (the build's self-test
sha is unchanged), and the repaired run — which correctly zeroes the 15 of 56 branches whose fixed
prefix violates a strict predicate — pools to 4.34×10²⁵, **0.12σ** from the direct value, inside its
pre-committed **2σ** gate. ⚠ **The three gates do NOT share one threshold, and this passage read as
though they did until 2026-09-07.** As pre-registered (`reports/evidence/r11/PHASE2_README.md:67–71`):
gate 1 is a **χ² p-test** (reject at p < 0.01), not a σ gate at all; gate 2 is **within 2σ**; gate 3 is
**within 2.5σ**. The 1.9σ figure is gate 3's, and its criterion is 2.5σ — so quoting it beside a "2σ
gate" understates the threshold it actually had to meet. All three still pass on their own criteria
(χ²₃ = 1.36, p ≈ 0.71; 0.12σ against 2σ; 1.9σ against 2.5σ), so the verdict is unchanged — what was
wrong is the gate each number was measured against. With all three green, the pre-registered "all
three gates pass" criterion is satisfied.

*Resolution.* Under the directly measured N_gs, the headline Bayes factors become
**≈ 5.2×10³ (variant U) / ≈ 6.3×10³ (variant A)** — modestly smaller than the v1.7 values, as
expected, since the direct count exceeds the derived value the v1.7 computation used and the
corruption likelihood scales as 1/N_gs. The direction is unchanged in **every one** of the 24
sensitivity configurations (declared at computation time; "pre-committed" until 2026-11-11, CX-37C-B), whose floor rescales to ≈ 1.1×10³ (≈ 1.0×10³ even at the
conservative CI's upper endpoint, 1145 × 4.5031 / 5.05) — an order of magnitude above the frozen "strong" band. Flipping
the primary configuration down to that band would require N_gs ≈ 52× the measured value. Notably,
the direct measurement **excludes** the smaller derived endpoint (1.03×10²⁵) — the value that most
flattered the corruption model — vindicating in direction the v1.7 strictest-reading choice of the
larger endpoint as primary. The v1.7 numbers above stand as the as-computed 2026-07-04 record; the
primary N_gs for any future computation is the pooled direct measurement, with the two derived
values retained as sensitivity rows.

*Honest residuals.* The direct estimator's CI rests on ~300 effective samples pooled, so its far
tails are not guaranteed — which is why the conservative error convention is adopted and both
conventions are reported. The re-measured value (N_gs = 4.50×10²⁵) is **0.57σ below** the Phase-1 single
run it re-checks (5.00×10²⁵ ± 16.7%) — consistent. (v1.19 dropped the σ here as "not reconstructible
from the stated errors". It is reconstructible: the convention is |Δ| ⁄ √(SE₁² + SE₂²) on the adopted
conservative SE, which reproduces all three gate figures above to the digit, and the retracted 1.4
came from dividing by the raw between-seed SD instead — see
[evidence/r11/PHASE2_README.md](evidence/r11/PHASE2_README.md) §"Honest residuals".) No value in the
plausible range moves any configuration below "strong";
the resolution changes the headline by a factor of ~0.8 and the evidential footing from a derived,
unquantified-uncertainty ingredient to a directly measured one with stated error.

**What this does NOT say.** Nothing about who altered the sequence, when, or how; no dating, no
attribution, no reconstruction of events. It licenses no claim beyond the model pair compared: conditional
on the literature's three rules being the relevant regularities, the as-computed comparison (withdrawn 2026-08-07, CX-26) found the received sequence far better
explained as a corrupted rule-perfect ordering than as the output of a soft-preference arranger — whether
the rules are the right lens remains open. In particular it does **not** exclude the two mundane rivals
that a skeptic should reach for first: a **greedy or otherwise local builder**, which was never in the
compared pair, and the **rules-epiphenomenal** case in which the three regularities are artefacts read
off an ordering produced by some unrelated process. Excluding those requires the four-class comparison
registered below; its synthetic-draw calibration ran and failed its confusability gate (§Extension STATUS), so the King Wen comparison has not been run and will not be ("which has not been run" until 2026-11-11, CX-37C-D). A reader who wants a single sentence: the comparison is recorded, not asserted, and eliminates no rival (CX-26). *(Until 2026-11-11 the sentence offered here was the as-computed record's: "this result narrows the
field by one rival, it does not establish corruption", CX-37C-B. Update 2026-08-07 — CX-26: even that
narrowing is no longer claimed. The pair failed its own confusability gate, so the comparison is
recorded, not asserted; the quoted sentence stands only as the as-computed record's own scope note.)*

**Reproduction.** The complete evidence bundle is PUBLIC at [evidence/f11/](evidence/f11/): the frozen
pre-registration, the full results document (model forms, priors grids, sensitivity table), the
closed-form integration script (`compute_f11_bf.py`), and all five raw run outputs plus the exact edit-event enumeration
(`f11_events.json`, regenerable by the bundled `f11_events.py`). The underlying population runs are
reproducible from `solve.c`'s `--estimate-knuth` estimator at the stated probe counts (2×10¹⁰, 5×10⁹,
5×10⁹, 2×10⁹) with the documented environment flags — `SOLVE_KNUTH_SCORE=1` (scoreboard, all runs),
`SOLVE_KNUTH_F11_HIST=1` (joint violation histogram, run A), `SOLVE_KNUTH_MOORE_STRICT=1`
(Moore-joint-strict walks, runs B/C), `SOLVE_KNUTH_GENDER_STRICT=1` (triple-strict prune, available
for re-derivation) — all in the public `solve.c` and documented in [SOLVE_C_CLI.md](../documentation/SOLVE_C_CLI.md) §ENVIRONMENT; the
edit-event geometry (k ≤ 6) is an exact enumeration, not sampled. ⚠ **[THREAD PINS ADDED 2026-09-25 (v1.36; Q-758, Codex V3B-05, F1 thread-pin class) — this
paragraph gave probe counts and flags but no thread counts, and a Knuth draw reproduces only at its own
(probes, threads).** Each archived output's first line names its count: run A (2×10¹⁰) and run B (5×10⁹)
`threads=32`, run C (5×10⁹) and run C2 (2×10⁹) `threads=64`
(`evidence/f11/f11_run{A,B,C,C2}.out`). Pass the matching `SOLVE_THREADS=`. The four direct N_gs runs of
§"Re-measurement" above are pinned in the same way: 5.5×10¹⁰ probes each, `SOLVE_THREADS=64`, and
`SOLVE_KNUTH_SEED` = 1001, 2003, 3011 and 4013. Their outputs are `evidence/r11/seed{1_1001,2_2003,3_3011,4_4013}.out`
(each file's `KNUTH-ESTIMATE` line reads `threads=64`, and its `RNG SEED OVERRIDE` line gives the seed in hex), and the exact invocation, flags included, is
`run_direct` in `evidence/r11/r11_phase2_battery.sh`.]**

Two commands, because two different N_gs are in play and the script must be told which. Run bare —
`cd reports/evidence/f11 && python3 compute_f11_bf.py` (~1 s, stdlib-only) — it reproduces the **v1.7
as-computed record**: BF **6625** (U) / **7901** (A), the 6.6×10³ / 7.9×10³ figures, plus the full
sensitivity grid, deriving N_gs internally from the bundled runs (3.5686×10²⁵). The **as-computed v1.12
headline** rests on the *directly measured* N_gs from [evidence/r11/](evidence/r11/) instead; add
`--ngs-measured` and the same script pools that measurement over its four published seeds
(4.5031×10²⁵) and re-emits BF **5250** (U) / **6261** (A) — the ≈5.2×10³ / ≈6.3×10³ figures quoted
above. *(Added 2026-09-02: until then the live headline had derivation prose and no single-command
path, while this paragraph promised that one script rerun regenerated all of the report's Bayes
factors — a promise the bare run does not keep. The flag is opt-in and the bare-run output is byte-identical to the frozen record.)*

## Pre-registered extension (v1.9): a four-class model comparison — calibration run, verdict VETOED (v1.14)

The v1.7 Bayesian comparison above is deliberately a **two-model** test (M_corr vs M_tend), and its own
scope note names the gap: it cannot weigh "the rules are real" against models outside that pair. A wider
**four-class** comparison has now been pre-registered — its design summary committed publicly (v1.9, 2026-07-10) before any measurement, the full design (numeric grids, priors, confusability bar) frozen privately, and the ingredient runs executed before that design's formal freeze stamp (§Extension STATUS, below; "its design frozen BEFORE any measurement" until 2026-11-11, CX-37C-B) — in the
same F4′/F11 discipline (publish-whatever-it-says; primary configuration designated before any number
exists). The four classes:

- **M0 — uniform-valid:** KW is an unremarkable member of the C1–C5 space; every rule-compliance is
  coincidence at its measured population rate.
- **M_G — greedy-builder:** a sequential softmax arranger placing pairs one slot at a time under local
  preferences, never optimizing globally — the natural generator of "near-miss on every axis" profiles,
  and the rival F11 never tested.
- **M_D — global-design:** a Gibbs arranger weighing the frozen rule bundle globally with per-axis
  strengths (generalizes M_tend).
- **M_C — corrupted-precursor:** F11's M_corr, carried unchanged, with the grand-strict population size
  N_gs measured directly this time (closing F11's weakest ingredient — the ×3.5 spread between its two
  derived estimates). *This measurement has since been run and its stop-gate episode resolved — the
  direct value is N_gs = 4.50×10²⁵ (±6%); see the stop-flag resolution in the v1.7 section above.*

The axis bundle, numeric priors and grids, the Jeffreys decision bands (as v1.7; a project convention,
not Jeffreys' published table — see the band-provenance note in §"Pre-registration discipline",
citing [Jeffreys 1961](../documentation/CITATIONS.md#jeffreys1961) and
[Kass & Raftery 1995](../documentation/CITATIONS.md#kass-raftery1995)), a synthetic-draw
calibration that runs BEFORE the KW verdict and can veto an unreliable one, and an adequacy layer
auditing every model against the full published functional battery are all fixed in the frozen design.

### Outcome (2026-07-20): the calibration vetoed the verdict — no four-class result will be published

That calibration has now run, and **it failed.** Under the frozen procedure — 100 synthetic draws per
class, each scored under all four models, the true class required to rank first in at least 70 of its
100 draws — one class falls below the bar, and it is the decisive one:

| true class | first-rank rate | verdict |
|---|---|---|
| M0 — uniform-valid | 99/100 | pass |
| **M_G — greedy-builder** | **67/100** | **FAIL (confusable)** |
| M_D — global-design | 81/100 | pass |
| M_C — corrupted-precursor | 84/100 | pass (7 draw failures counted against it) |

⚠ **[LIKELIHOOD/GENERATOR MISMATCH RECORDED 2026-09-19 (Q-661) — every figure in this table and the
sensitivity readings below are kept exactly as executed. What is corrected is the account of what they
measure, and it changes no verdict.]** The M_G likelihood divides by `P_complete`, which `solve.py` defines
as the probability that a builder run reaches slot 31 **without dead-ending** — and a run dies only when
`r11_children` returns empty, a predicate testing C2's forbidden distance-5 step and the C5 transition
budget and **nothing else; C3 is never evaluated**. But the synthetic generator beside it **rejects
C3-invalid completions**: a draw is redrawn until `c3_val(seq) <= 776`, with `draw_validity_gate` asserting
that on the accepted sequence. The normalizer therefore integrates over a strictly larger set than the
sampler can produce — the likelihood and the generator are not the same model. The frozen design is itself
split on this point: §2.2 defines `P_complete` operationally as no-dead-end, while the same passage calls
the division "the analogue of F11's frozen *conditioned on C1–C5* clause" and §6 lists C3 as part of that
C1–C5 substrate. (That design is pre-registered and operator-held; it is **cited here, not amended**.)
🔴 **This un-vetoes nothing.** Re-scored with matched denominators — replicated independently for this
note, the archived `LG`/`LG_uncond` reproducing from `r11_builder_numerator` and `pcomplete.json` to ~1
part in 10¹⁵ and the archived confusion matrices reproducing cell for cell — M_G's **primary** self-recovery
does rise above the frozen bar of 70. **No single corrected integer is published here**, because the
matched denominator needs P(C3 | complete), which is not an archived quantity: across a deliberately wide
family of estimates for it the primary lands anywhere between **77 and 93 of 100** (the estimate family and its rescoring are not published, so the range is attested, not reproducible, and no value in it is claimed; CX-37C-B). What does not move is
decisive: the `uncond` reading sets the denominator to 1 by construction, so it is **arithmetically immune**
to this defect and stays at **45/100** — below the bar — under every estimate tried. M_G still fails the
design's own declared sensitivity readings, and the §6.3 veto stands **exactly as executed: 67/100, FAIL**.
Whether to re-freeze §2.2 and re-run is an **operator decision and is not queued**. See
[CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-54. ⚠ **[M_C NORMALISER RECORDED 2026-11-10 (CX-37B-F) — the M_C likelihood divides by acceptance rates measured around ONE sequence.** `l_corr` in `r11_calibration.py` uses `vf[k]`, the valid fraction of k-edit events around the grand-strict witness (`f11_events.json`, "GRAND"). The M_C generator (`mc_draw`) keeps its drawn precursor and redraws the edit until the result is valid, so the exact normaliser is that precursor's own acceptance rate, which was not measured. Every precursor's rate lies between p_c and 1 (an edit of size 0 is always valid), and that bound is enough to settle the table: in the primary and `corrA` readings no per-precursor rates can change the M0, M_G or M_D rows, and M_C's own first-rank rate stays between 72 and 89 of 100 (84 as executed); in `histZ` nothing can change, and `uncond` has no normaliser. So the veto and every pass or fail are unaffected, and the figures are kept as executed. Codex, fix-verification round, F11-007#1; [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-37B-F.]

**M_G is exactly the rival this extension existed to test.** Its failure is not marginal and not an
artifact of one configuration: it clears 70 in none of the pre-committed sensitivity readings, scoring
67 (primary), 67 (`corrA`) and 45 (`uncond`). Its median log₁₀ Bayes factor against the best rival is
1.12 in the primary configuration and turns **negative** under `uncond` (−0.65), meaning a sequence
genuinely produced by a greedy builder typically scores *better* under a rival model than under the
truth. The misclassifications scatter into M0 (19) and M_D (14): greedy-built orderings simply look
like uniform-valid or globally-designed ones once the shared C1–C5 substrate is factored out.

*The full grid, for every class (v1.23 correction).* Until 2026-08-02 the four-variant grid was quoted
only for the class that failed, and the three passing classes were reported at their primary number
alone — a selective use of a pre-committed sensitivity set. First-rank rate out of 100, all four
classes, all four variants:

| true class | primary | corrA | uncond | histZ |
|---|---:|---:|---:|---:|
| M0 — uniform-valid | 99 | 99 | 99 | 99 |
| **M_G — greedy-builder** | **67** | **67** | **45** | **25** |
| M_D — global-design | 81 | 81 | 86 | 99 |
| M_C — corrupted-precursor | 84 | 84 | 72 | **1** |

Two qualifications belong with that table, and they cut against this report's earlier phrasing rather
than for it. **`corrA` is not an independent reading:** it re-scores M_C under the frozen A
corruption-location variant, and although the likelihoods do differ — over the 139 draws with L_C > 0,
by a median of 0.3% and a maximum of 89% — the difference changes the arg-max on
**0 of 393 draws**, reproducing the primary confusion matrix cell for cell — so four variants yield
three distinct outcomes. **The `histZ` column ranks M_D's normalizer, not the other classes:** it
substitutes M_D's histogram-only Z table (29,997 cells) for the augmented one (30,439 cells, which
supplies the rare low-violation corners) and changes no other likelihood, inflating L_D by a median
factor of 10^5.56; every draw M_G or M_C wins under the primary reading and loses under `histZ` is lost to M_D (42/42 and 83/83). M_C's
1/100 is therefore a property of that inflated M_D likelihood, not evidence against the
corrupted-precursor class — the two-model corruption result of §v1.7/v1.12 is untouched by it, since
M_D is not a party to that comparison — and by the same token M_G's 25 is confounded and is not a
fourth independent failure. What survives unchanged is the veto itself: M_G is below 70 in the primary
configuration, on which the frozen verdict is computed, and in both unconfounded variants.
Derivation and per-draw checks in [evidence/r11/README.md](evidence/r11/README.md).

**Consequence, per the frozen design's own §6.3 veto: no four-class Bayes factor, posterior, or verdict
is computed or published — here or elsewhere.** The gate was frozen before any of these numbers existed,
it fired, and we abide by it. Running the comparison against King Wen would have produced a
confident-looking number that our own pre-registered criterion says we may not believe.

**What this does and does not license.** It does *not* say the greedy-builder explanation is correct, nor
that the v1.7 corruption result is wrong (it was already withdrawn as a claimed result on 2026-08-07, CX-26, after the two-model confusability gate failed, CX-25); the v1.7 two-model comparison and its v1.12 re-affirmation are
untouched, and their scope statements above already say they exclude only the soft-preference arranger.
What it says is narrower and more useful: **at this sample size these four explanations are not reliably
distinguishable by this method**, so the honest position on the greedy-local and rules-epiphenomenal
rivals is that they remain open — not defeated, and now demonstrably not defeatable by this instrument as
specified. That is a limit of the inference, not a property of the sequence.

*Honest residuals.* M_C incurred 7 draw failures out of 100 (the class draws a rule-perfect precursor,
whose support is ~10¹² times thinner than the other classes', so its sampler dead-ends more often); those
failures are counted against M_C's own 100 rather than discarded, the conservative convention. They are
not load-bearing for the verdict: the failing class, M_G, had zero draw failures, so no attrition
question can rescue it. Sampling is sequential Monte Carlo with an exact monotone C3 lower-bound prune
(bias-free: a pruned particle would carry weight zero at completion, and at the final slot the bound
equals the true C3 value, runtime-asserted). The calibration is a statement about discriminability at
n = 100 per class under the frozen bundle; a larger n or a different functional bundle could in principle
separate M_G, and the design permits revisiting under a fresh pre-registration.

*Evidence.* Instrument, per-class draws, per-draw scores, the four variant confusion matrices, and the
veto report are in [evidence/r11/](evidence/r11/) (`r11_calibration.py`, `calibration_report.txt`,
`draws.json`, `scores.json`, `hits.json`, `pcomplete.json`, `gates.json`; master seed 20260720,
deterministic given its inputs — one input, the unconditioned histogram dump behind M_D's normalisers, is not committed and its thread count is not recorded, so M_D's likelihoods, `scores.json` and the confusion matrices do not regenerate digit for digit from this bundle: [evidence/r11/README.md](evidence/r11/README.md), CX-37C-B). Two pre-gates worth noting as independent cross-checks that the instrument was wired to
the right object: the exact 3-edit event count reproduces the published 7,975, and the greedy builder's
measured completion probability is 0.8–1.4% across the β grid (n = 32,000 per point) — how rarely the
greedy builder completes under C1, C2, C4 and C5 (`P_complete` never evaluates C3, see the 2026-09-19 note above), a probability under the builder's biased distribution, not a population fraction.
The comparison is **report-only, with no promotion path**, and it does not revise the v1.7 two-model
computation, which remains on the page as the as-computed record — **WITHDRAWN as a claimed result**
([CORRECTIONS](../documentation/CORRECTIONS.md) CX-26, 2026-08-07; see §"The result"). If the wider
comparison is ever revisited under a fresh pre-registration, this section gains a forward-pointer; it is
not rewritten.

**STATUS (v1.14, 2026-07-20): calibration RUN; verdict VETOED; nothing further will be published.**
*(This block previously read "STATUS (v1.12): ingredients collected; verdict not computed" and stated
that the synthetic-draw calibration "has **not** run". That was superseded by the veto recorded in the
Outcome subsection of this same section, and left standing for twelve days — corrected 2026-08-01.)*
The instrument wiring and the ingredient runs — including the direct N_gs measurement, whose stop-gate
firing and resolution are documented in the v1.7 section above — were executed. The synthetic-draw
calibration then **ran and FAILED its confusability gate**, which the frozen design placed before any
KW-facing verdict; §6.3 therefore forbids computing or publishing a four-class Bayes factor, posterior
or verdict, here or elsewhere. **No such result exists, and none will.** The N_gs solidity gate,
including the now-repaired stratified cross-check, had passed; the veto is a failure of the calibration
gate specifically, not of the ingredients. One ordering-of-operations deviation is disclosed now, in the F11 "honest note" style: the
ingredient runs (population measurements, blind to any KW-facing verdict) were executed before the
design's formal operator freeze stamp; the design summarized here was committed publicly (v1.9,
2026-07-10) before any of those measurements, which witnesses that the elements that summary states did not
move in response; the numeric grids and the confusability bar are not in that summary (the full design was frozen privately, [evidence/r11/README.md](evidence/r11/README.md)), so it cannot witness them. No four-class result will be computed; the calibration's own outputs are in
`reports/evidence/r11/`.

*Attribution: the modeled rules belong to their authors (Moore, Schulz, Cook; the corruption mechanism's
physical possibility to Rutt via Hacker & Moore, the corruption **event space** built on it to this
work); the greedy-builder formalization and the four-class design are ROAE,
developed with AI assistance (Claude, Anthropic). Corrections welcome via
[CITATIONS.md](../documentation/CITATIONS.md).*

## Revision history
| Version | Date | Changes |
|---|---|---|
| v1.0 | 2026-07-04 | First public release |
| v1.1 | 2026-07-04 | Plain-language executive summary added; internal drafting TODOs resolved (figures kept as planned improvements) |
| v1.2 | 2026-07-04 | Figures added |
| v1.5 | 2026-07-04 | Adversarial round 2 correction: conflict-theorem claims scoped to pairing-preserving orderings |
| v1.6 | 2026-07-04 | Extension: five-rule union unconditionally UNSAT; conflict decomposes into three two-rule minimal cores (14 new certificates, re-verified on independent hardware) |
| v1.7 | 2026-07-04 | Bayesian comparison section added: pre-registered corruption-vs-tendency Bayes factor (BF ≈ 6.6×10³ / 7.9×10³, strong; sensitivity 1.4×10³–2.7×10⁴, direction never flips); executive summary updated |
| v1.8 | 2026-07-04 | Reproducibility completion (TR-audit fixes): F11 bundle completed — `f11_events.json` + generator `f11_events.py` published, so `compute_f11_bf.py` reruns from the bundle alone (verified: reproduces BF 6.6×10³/7.9×10³); F11 instrument (`SOLVE_KNUTH_F11_HIST`, `SOLVE_KNUTH_GENDER_STRICT`) merged into public solve.c (selftest sha unchanged) and documented in SOLVE_C_CLI.md with `SOLVE_KNUTH_MOORE_STRICT`; the v1.6 "fourteen DRAT proofs" fully archived in certificates/ (19 total incl. the three two-rule cores), each mapped in certificates/README.md and covered by verify_all.sh; §Reproduction names every flag explicitly |
| v1.9 | 2026-07-10 | Pre-registered four-class model comparison (M0 uniform-valid / M_G greedy-builder / M_D global-design / M_C corrupted-precursor) added as a frozen design under F4′/F11 discipline; measurement pending — no Bayes factor, posterior, or verdict reported. Executive summary notes the registration. The v1.7 two-model result stands unchanged. |
| v1.10 | 2026-07-11 | Stop-flag annotation: the direct N_gs measurement ([evidence/r11/](evidence/r11/)) yielded 5.00×10²⁵, outside the v1.7 derived bracket [1.03, 3.57]×10²⁵ — the pre-registered stop-and-investigate gate fired. The v1.7 Bayes verdict is marked UNDER REVIEW pending investigation (neither revised nor re-affirmed). "closes that question as far as data can" tightened to the section's own conditional scope. |
| v1.11 | 2026-07-11 | Process section relocated: the dormant journal-submission checklist moved out of the public report (process content, not findings; now maintained privately). No findings changed |
| v1.12 | 2026-07-13 | Stop-flag resolution: the v1.10 UNDER REVIEW annotation is closed. Investigation ([evidence/r11/](evidence/r11/)) found the derived bracket [1.03, 3.57]×10²⁵ was never a confidence interval (two point estimates, no propagated uncertainty); a 4-seed direct re-measurement gives N_gs = 4.50×10²⁵ (±6% conservative), with all three pre-registered convergence gates passing (χ² seed-consistency ~1σ; derived-CI cross-path 2.0σ; repaired stratified cross-check 0.12σ — the stratified instrument's strict-prefix composition defect was repaired by an estimator-only, self-test-neutral fix; **the middle figure was superseded by v1.19 below — the body reported that gate at 1.9σ throughout and v1.23's stated convention reproduces it as 1.92σ. Against the pre-committed 2σ gate the retracted 2.0σ read as sitting AT the gate rather than inside it. This dated row preserves what that pass wrote; the live figure is v1.23's**; 2026-10-17, CX-35T-E: the derived-CI cross-path gate is 2.5σ, not 2σ — 2σ is the stratified comparison's gate, §"Stop-flag resolution"). Under the measured value BF ≈ 5.2×10³ (U) / 6.3×10³ (A) — direction unchanged in all 24 pre-committed configurations; verdict re-affirmed (headline ×0.79 smaller, footing stronger). Weakest-ingredient paragraph updated; four-class section status corrected (ingredients collected, verdict not computed, N_gs solidity gate passed); no theorem or certificate touched |
| v1.13 | 2026-07-20 | **Corruption-result scope + form labelling (adversarial-review items F-43, F-8).** F-43: the 0.9998 posterior and the BF figures are a *pairwise* verdict — corruption vs soft-preference arranger — but nothing adjacent to them said so. Scope statements added at all three points a reader meets the numbers (executive summary, the findings bullet list, and "What this does NOT say"), stating explicitly that they exclude neither a greedy/local builder (M_G) nor the rules-epiphenomenal uniform null (M0), both of which remain un-run, and that a 0.9998 posterior *within a model pair* is not a 0.9998 posterior that the sequence was corrupted. The four-class comparison's calibration gate is separately in progress; no verdict is claimed. F-8: "Structure (6 sections)" relabelled to note that items 1-6 are section summaries, with the report's fully-written material being the v1.6/v1.7/v1.9/v1.12 sections. No theorem, certificate, or computed value changed |
| v1.14 | 2026-07-20 | **Four-class comparison: calibration run, verdict VETOED — no result will be published.** The frozen design placed a synthetic-draw confusability gate before any KW-facing integration; it has now been executed and failed. The greedy-builder class M_G ranks itself first in 67/100 draws against a pre-registered threshold of 70 (67/67/45/25 across the four sensitivity variants; median log10 BF vs best rival 1.12 primary, negative in two variants), so M_G is not reliably separable from M0 or M_D at n=100 — and M_G is precisely the rival this extension existed to test. Per the design's §6.3 veto, no four-class Bayes factor, posterior, or verdict is computed or published, here or elsewhere; `compute_r11_bf.py` is not written and not planned. Section retitled from "measurement pending" to "calibration run, verdict VETOED" and an Outcome subsection added stating what the result does and does not license: the v1.7/v1.12 two-model corruption result is untouched, the greedy-local and rules-epiphenomenal rivals remain OPEN rather than defeated, and the finding is a limit of the inference at this sample size, not a property of the sequence. Honest residuals recorded (7 M_C draw failures counted conservatively against its own 100, not load-bearing since the failing class M_G had zero; SMC uses an exact bias-free monotone C3 lower-bound prune, runtime-asserted). Full instrument and per-draw evidence published to evidence/r11/. No theorem, certificate, or previously published number changed |
| v1.15 | 2026-07-20 | **Section bodies for §2-4 written (F-8, operator-directed).** §2 Method: the pair-structure space and why it is the literature's own assumption rather than a tractability convenience; what a SAT solver decides and why UNSAT is the stronger answer; what a DRAT certificate is and why it removes us from the trust chain; and the two-way encoding validation stated in plain language (rc4-kwtest UNSAT / rc4-kwexempt SAT / ccn4-kwtest SAT, plus reproduction of each author's own KW tallies before anything was trusted). §3 Moore's precursor: the witness with its rule tallies (parity 18/18, rhythm 0 breaks, gender 0 violations, C3=776) and the two-sided bracket establishing edit distance exactly three (near-2 UNSAT with certificate, near-3 SAT) — a historical conjecture rendered as a measured quantity. §4 The conflict theorem: the statement, the deliberately three-party verification chain (our encoding, kissat's decision, drat-trim's independent replay), the robustness evidence (five-rule union UNSAT, every leave-one-out subset still UNSAT, three minimal two-rule cores, no repair at any tested distance), and an explicit qualification that the S25-28 trigram rule is the most data-like of the four — with the note that the leave-one-out certificates show the theorem survives its removal. §1 and §5 deliberately REMAIN summaries: both are humanities-register prose where each added sentence is a further claim about what a named scholar said, this suite has already shipped one misattribution (F-15), and no constraint result depends on that prose. No theorem, certificate, number, or scope statement changed |
| v1.16 | 2026-07-20 | **Framing pass (adversarial-review F-42, F-40a, F-46).** F-42: a reconciliation clause added to the executive summary so "not damage" and the corruption Bayes factor are not read as contradictory — the impossibility theorem rules out an original perfect under all *four* rules, while the Bayesian comparison concerns only the *three graded* rules, whose joint perfection is achievable. F-40a: the v1.12 stop-flag block compressed from a mechanics-dense paragraph to one sentence, with the derivation left in the body section that already carries it. F-46 + factual correction: the report had claimed "all six violations co-located at the historically flagged locus" — **this was wrong**, found during the framing review and confirmed by direct computation against the byte-for-byte scorers (Moore parity at pair-slots 22–23, Moore rhythm at (7,8) and (22,23), Schulz gender at inversion-class positions 25–26; four of six cluster at 22–23, two do not, and gender uses a different coordinate system). The passage now states the exact positions; the F-46 definitional caution is retained but scoped to the *partial* clustering. No theorem, certificate, or count changed — g1,g2,g3 remain 2,2,2 — only the false co-location claim is corrected |
| v1.17 | 2026-07-26 | **Headline scoping + freeze-anchoring disclosure (round-2 audit, inference loop 4b F-1/F-3/F-4 + completeness loop 4e G3).** The executive summary, abstract, §5 "What follows" and the figure caption now scope "not damage" to *a once-perfect-under-all-four original* (the only damage hypothesis the conflict theorem addresses — damage relative to the three-graded-rule precursor remains the open question the Bayesian section weighs); "smallest margins possible" corrected to "smallest measured margins (2 each)" (zero-miss is certificate-excluded, but no certificate excludes a miss of 1, so the modal claim was unearned); and a public-anchoring disclosure paragraph added to the Bayesian section stating plainly that the F11 freeze-before-measurement is operator-attested, not publicly verifiable (prereg + results landed in the same public commit `c0b0ef6`), with the freeze-independent features enumerated. No number, certificate, or verdict changed |
| v1.18 | 2026-07-30 | **Conflict-theorem scope correction (novelty-gate SAT self-audit #10 — SUBSTANTIVE).** The four-rule conflict theorem (and the v1.6 five-rule union) had been stated at pairing-preserving (C1-only) scope — "no ordering preserving the classical pairing…" — but the certificate establishes it at **C1∩C2∩C4∩C5** scope: the CNF base shared by every target fixes C2, C4, and King Wen's C5 transition multiset (sat.py's base clauses), and the literature's rules do not imply C5, so the C1-only reading was unearned. All statements of the theorem (executive summary, abstract, §4 Statement, v1.6 union, figure caption/alt text) now read "no C1∩C2∩C4∩C5-valid ordering…", and §2 states explicitly what the base space fixes. TR-1 and LITERATURE_RULES already carried the correct "C1–C5-valid" wording — this closes an internal inconsistency. Also added: the disclosure that the {Schulz gender, CC-N8} two-rule core is incompatible **by construction** (CC-N8 pins the gender violations to positions 25/26; strict gender demands zero) — a definitional triviality previously presented uniformly with the two genuine cores. No certificate, count, or verdict changed |
| v1.19 | 2026-08-01 | **Three internal-consistency corrections (2026-08-01 cross-model calibration review).** (i) §Honest residuals stated the re-measured N_gs as "1.4σ **above**" the Phase-1 single run (5.00×10²⁵) — the pooled value is 4.50×10²⁵, i.e. **below** it; the direction was inverted and the 1.4σ magnitude was not reconstructible from the stated errors, so the sentence now reports the comparison without an unsupported σ figure. (ii) The convergence-gate summary quoted "1σ / **2.0σ** / 0.12σ" while the body reports the Moore-strict-only re-run at **1.9σ**; since the pre-committed gate is 2σ, the summary read as sitting *at* the gate rather than inside it — now 1.9σ, matching the body. *(2026-10-17, CX-35T-E: the gate the 1.9σ belongs to, gate 3, is **2.5σ**, not 2σ — §"Stop-flag resolution" — so the figure sits inside its gate by a wider margin than this row says; nothing moves.)* (iii) §Extension said the certificate directory holds "19 total"; it holds **21** (certificates/README; TR-5 v2.1 records the intermediate 19→20 step). No measurement, model comparison, or verdict changed |
| v1.20 | 2026-08-01 | **Three silent edits recorded, and v1.18's own propagation claim retracted (2026-08-01 cross-model sweep).** The 2026-08-01 pass made three body corrections here without a revision entry — exactly the silent-edit pattern this suite's process rules forbid. Recorded now: **(1)** the executive summary still called the four-class comparison "pending" twelve days after §Outcome recorded that its calibration RAN and was VETOED; **(2)** the §Extension STATUS block still read "STATUS (v1.12): ingredients collected; verdict not computed" and asserted the synthetic-draw calibration "has **not** run" — superseded by the veto in the same section; **(3)** §4's parenthetical asserted "TR-1's statement of the same theorem was already correctly scoped", which TR-1 v1.19 records as false in as many words ("v1.18 recorded a propagation that had not happened"). **Consequently the v1.18 row below is itself wrong** where it states "TR-1 and LITERATURE_RULES already carried the correct 'C1–C5-valid' wording": TR-1 did not (fixed 2026-08-01), and LITERATURE_RULES did not either — its §"jointly unsatisfiable" statement was still at the under-scoped C1–C5 form until 2026-08-01. Both are now at the certified C1∩C2∩C4∩C5 scope. Also this cycle: TR-1's figure alt-text and its caption six lines apart stated two DIFFERENT theorems for the same PNG — the very defect `fb565a7`/`fb356a9` were written to eliminate *(2026-11-11, CX-37C-B: only `fb356a9` (2026-08-01, the scope propagation to README, CLAIMS_DECIDED and TR-1, the TR-1 alt-text included) addressed it; `fb565a7` (2026-07-24) changed Lean trust-base wording in three documentation files)* — now both at the certified scope. No certificate, count, or verdict changed. |
| v1.21 | 2026-08-01 | **Baseline calibration imported, and the last unearned modal caption fixed (lens sweep unit q-tr1-tr2-tr8-tr10).** **(i)** This report — the primary report for the conflict theorem — carried *none* of the baseline calibration [TR-1](TR1_EIGHT_CENTURIES_MEASURED.md) §5 and LITERATURE_RULES have carried since TR-1 v1.14 (2026-07-20): a grep for `Pareto` / `KW-derived` / `KW-descriptive` / `efficiency result` over TR-2 returned zero hits. §5 "What follows" instead closed on "which is what a good solution to an unsatisfiable problem looks like" — the efficiency reading v1.14 retracted — so a reader of TR-2 alone received the retracted inference as the report's conclusion. That clause is withdrawn and replaced by an explicit calibration block: all four rules are KW-derived, so a position near their joint Pareto frontier is expected rather than an efficiency result; and UNSAT means *every* C1∩C2∩C4∩C5-valid ordering sits at a forced choice, so the KW-specific residue is only the **measured** margin of 2 (no certificate excludes a miss of 1 — v1.17) and exact satisfaction of `ccn4`, which §4 already calls the most data-like of the four. Pointers to the calibration added to the executive summary and the §6 coda. **(ii)** v1.17 recorded "the figure caption" among the locations where "smallest margins possible" was corrected to "smallest **measured** margins (2 each)"; the caption still read "the minimal margins (2 each)", while the identical PNG's caption in TR-1 read "minimal measured margins" — the same image carried two different modal strengths across two reports. Caption corrected. No theorem, certificate, count or verdict changed |
| v1.22 | 2026-08-01 | **Dangling section pointer retargeted (serialized cross-file pass, unit r70-serialize).** §4's trigram-rule qualification priced the data-like reading against "[CRITIQUE.md] Q1" — a section that does not exist in CRITIQUE.md and never has; the file half was a resolving markdown link, so GATE 4 saw nothing wrong. Now points at CRITIQUE.md §"Observable-selection accounting", the section that actually prices data-like constraints. Five instances of the same dead pointer across [TR-9](TR9_PRICING_THE_CONSTRAINTS.md) and DESCRIPTION_LENGTH.md were corrected in the same pass, and GATE 4 was extended to check plain-text section references. No theorem, certificate, count or verdict changed |
| v1.23 | 2026-08-02 | **Sensitivity grid published for every class, and the Phase-1 σ restored under a stated convention (unit d74-runs; recovered wkmoa12se items RUNS-03 / RUNS-04).** **(i)** §Outcome quoted the four pre-committed sensitivity variants only for M_G, the class that failed (67/67/45/25), and reported the three passing classes at their primary number alone. The full 4×4 grid is now published, together with two qualifications that cut against this report's earlier phrasing: `corrA` changes the arg-max on **0 of 393 draws** and so reproduces the primary confusion matrix exactly (four variants, three distinct outcomes), and the `histZ` column substitutes M_D's histogram-only Z table (29,997 cells vs the augmented 30,439) while changing no other likelihood — inflating L_D by a median factor of 10^5.56, with every draw M_G or M_C loses under it lost to M_D (42/42, 83/83). M_C's 1/100 under `histZ` is therefore a property of that inflated M_D likelihood and carries no implication for the v1.7/v1.12 two-model corruption result, to which M_D is not a party; M_G's 25 is confounded by the same factor and is not a fourth independent failure. The §6.3 veto is unchanged: M_G is below 70 in the primary configuration, on which the frozen verdict is computed, and in both unconfounded variants. **(ii)** v1.19 removed the σ from the N_gs/Phase-1 comparison as "not reconstructible from the stated errors"; it is reconstructible. The file's convention is \|Δ\| ⁄ √(SE₁²+SE₂²) on the adopted conservative CLT SE, which reproduces all three convergence-gate figures to the digit (1.06 / 0.12 / 1.92); applied here it gives **0.57σ below**, and the retracted 1.4 came from dividing by the raw between-seed SD (0.359×10²⁵) while omitting the Phase-1 run's own ±16.7%. The σ is restored with its convention named, and evidence/r11/PHASE2_README.md — which still carried the uncorrected "1.4σ above" — is fixed with it. No Bayes factor, gate verdict, count, certificate or sha changed |
| v1.24 | 2026-08-02 | **The v1.12 row kept the superseded convergence-gate figure (retracted-figure sweep, unit drain-3).** The v1.12 row (2026-07-13) summarised the three pre-registered convergence gates as "~1σ / 2.0σ / 0.12σ". **v1.19** (2026-08-01) recorded that the middle figure is **1.9σ** in the body, and **v1.23** reproduces it as 1.92σ under the convention it states — so 2.0σ has been superseded for a day, while the row carrying it sits ABOVE both corrections with no marker, exactly the reading order TR-9 v1.20 fixed in its own draft-stage note. The distance is not cosmetic: the pre-committed gate is 2σ, so the retracted figure reads as sitting *at* the gate and the live one as inside it. *(2026-11-11, CX-37C-B: the gate the figure belongs to, gate 3, the derived-CI cross-path, is **2.5σ** — `evidence/r11/PHASE2_README.md`; 2σ is the stratified gate — so both 2.0σ and 1.9σ lie inside it, and the figure replacement stands.)* Nothing is deleted — a dated row is a record — and a supersession clause is added in place. Found by GATE 3b (`scripts/doc_gates.sh retract-figures`), which is the C7 sweep made permanent; of the nine figures that registry currently carries, this is the only occurrence the sweep's quoted-span method could not have seen, because the figure is not in quotes. The registry is hand-seeded, so that is a statement about nine figures, not about every figure in the suite. No measurement, gate verdict, Bayes factor, certificate or sha changed |
| v1.25 | 2026-08-04 | **The two-model pair failed its own confusability gate — calibration support withdrawn (SUBSTANTIVE; [CORRECTIONS](../documentation/CORRECTIONS.md) CX-25).** v1.14 recorded the *four-class* extension vetoing and stated that "the v1.7/v1.12 two-model corruption result is untouched." That was accurate for that veto and is now superseded: the **two-class** pair behind the published BF has since been through the same style of pre-registered gate, bar frozen at 70/100 and master seed `20260802` published before launch. **M_corr self-recovery PASSED 93/100 (2026-08-02); M_tend self-recovery FAILED 68/100 (2026-08-03) → VETO.** A nested n=1000 extension (same seed; the original 100 draws bit-identical inside it, so no re-seeding was possible by construction) estimates 0.714, Wilson 95% CI [0.685, 0.741] — still straddling the bar. The failure is a step function confined to **V=0** (0/277, upper bound 1.4%), where a tendency draw lands inside the grand-strict set that is M_corr's own support; at **V≥5** self-recovery is 599/599, and at the received sequence's **V=6** it is 51/51. §"The result" now states that the BF and posterior are **not calibrated in the pooled sense**, and that the V-stratified pattern does *not* license the opposite conclusion — the extension's pre-registration defines no bar at n=1000 and cannot produce a PASS, and a V-matched gate would be a new instrument requiring its threshold frozen in advance. The BF (≈5.2×10³ / ≈6.3×10³, the live v1.12 figures) and the ≈0.9998 posterior are unchanged and are **not** withdrawn; their calibration support is. Also corrected in the same edit: §"Scope of these figures" still described the four-class comparison as one "whose measurement has not run; until it does…", implying a pending result twelve days after §6.3 permanently withheld it — M_G and M0 are now stated as **open, untested, not defeated**. No theorem, certificate, count or sha changed |
| v1.26 | 2026-08-06 | **Bayes-band provenance disclosed, and the Jeffreys/Kass–Raftery citations wired at point of use (citation audit, UNASKED-7).** The frozen decision bands (BF > 10 "substantial", BF > 100 "strong") were repeatedly labelled "the Jeffreys decision bands" without a citation, and the values match **neither** published table — Jeffreys' (1961, Appendix B) "substantial" is ≈3.2–10, Kass–Raftery's (1995) "strong" is 20–150. A band-provenance note is added at §"Pre-registration discipline" stating the bands are a pre-registered project convention loosely following Jeffreys, not a quotation of his table, with both sources now in [CITATIONS.md](../documentation/CITATIONS.md#jeffreys1961) and linked here (executive summary, §"Pre-registration discipline", and the four-class extension's frozen-design inventory). The note also records that each frozen threshold sits at or above its published counterpart, so every verdict clearing the frozen bands clears both published tables. **The band values themselves are deliberately unchanged** — re-fitting frozen bands to a source table after the results are known would be a pre-registration violation; disclosure, not re-labelling. Mirrored in the F11 evidence bundle (RESULTS §5 and a post-freeze annotation in the PREREGISTRATION header — the frozen text itself is untouched). No number, verdict, or band value changed |
| v1.27 | 2026-08-07 | **The Bayes factor and posterior are WITHDRAWN as claimed results (SUBSTANTIVE; [CORRECTIONS](../documentation/CORRECTIONS.md) CX-26; operator-authorized action on the 18-lens red-team review).** v1.25/CX-25 recorded the two-model confusability veto (M_tend self-recovery 68/100 against a frozen 70) but drew the line at withdrawing only the figures' *calibration support*, leaving the BF (≈5.2×10³ U / ≈6.3×10³ A) and the ≈0.9998 posterior standing as results. The red team's charge — that a project whose rule is airtight-or-shelve was, on its own definitions, defending a weak claim — is accepted. The figures are demoted from reported results to the **as-computed record: recorded, not claimed** (the register TR-9 uses for C3's marginal bits — priced as data, not claimed as explanation). Nothing about the computation is in dispute: the derivation, sensitivity grid and evidence bundle are unchanged and reproducible from [evidence/f11/](evidence/f11/); what is withdrawn is the license to cite the numbers as evidence for corruption over tendency, including the residual "narrows the field by one rival" reading. Edits: a v1.27 update block in the executive summary; a status banner and a superseding close to the CX-25 calibration bullet in §"The result"; the band-provenance note and §"What this does NOT say" annotated. Reinstatement path stated in place: a V-matched confusability gate ("at V≈6, are M_corr and M_tend distinguishable?") with its bar frozen before it runs, followed by a dated revision. *(2026-11-11, CX-37C-B: that gate's own registration forbids reporting its result as lifting the veto, so it is not a reinstatement path.)* Propagated the same day to reports/README.md's index row, the f11 / f11halfb / r11 evidence banners, SOLVE_SUMMARY.md and CRITIQUE.md. No theorem, certificate, count, measurement or sha changed |
| v1.28 | 2026-08-29 | **Author-directive residue removed (Q-352 sibling sweep).** Q-352 found TR-8 shipping instructions to its own author in published prose and recorded TR-8 as the only report still doing so. Checking the class rather than the instance showed that was not quite right: items 2 and 4 of this report's summary list carried "Method in one page:", "Verifiability box." and "One paragraph on the data-like character of the trigram rule, honestly" — planning voice addressed to the writer. Milder here than in TR-8, because v1.13's form note already tells the reader the list is an overview and that §2-§4 are written out in full beneath it; converted to description anyway, since fixing the instance and leaving the class is the recurring defect this suite keeps correcting. No claim, figure, certificate, theorem or verdict changed |
| v1.29 | 2026-09-01 | **Three §4 overclaims corrected and the fourth two-rule core's certificate gap disclosed (prose review, batch P15).** **(1)** §4's robustness paragraph read "The theorem survives its removal — that is exactly what the leave-one-out certificates establish — so the conclusion does not rest on it" of the S25–28 trigram rule. That is false for the four-rule theorem this section states: dropping the trigram rule leaves {parity, rhythm, gender} = `grand-strict`, which is **satisfiable** — §3's grand precursor is this report's own witness, achieving all three exactly. It is true of the five-rule union (`five_loo_ccn4` UNSAT), but the only trigram-free minimal two-rule core is {gender, CC-N8}, which the Extension itself calls a definitional triviality, so the surviving conflict runs through that core alone. Restated to exactly that, with the four-rule theorem's dependence on the trigram rule stated plainly. **(2)** §4's "A single fragile encoding choice cannot produce that pattern" attributed to the UNSAT lattice an exclusion the lattice does not carry: every core but {gender, CC-N8} runs through the `ccn4` encoding and that core is UNSAT by construction, so a wrong-but-satisfiable trigram encoding reproduces the whole pattern with the cores still minimal. What excludes a fragile encoding is the separate CC-N4 validation battery (`ccn4-kwtest` SAT / `ccn4-kwfail` UNSAT, faces derived from `solve.reg_ccn4` and cross-checked against an independent replica on KW, 300 seeded permutations and three targeted mutants, `sat.py:294-328`); the paragraph now names it. **(3)** The Extension's heading still read "three two-rule cores" after the 2026-08-28 correction established a fourth ({gender, S25–28}); the count is removed from the heading, and the certificate paragraph now says which three of the four cores are archived here and states that `core_gender_ccn4_unsat.drat` — cited in the 2026-08-28 correction marker — is **not** among the 21 certificates in this directory, with the 14→15 / 21→22 propagation recorded as outstanding. **Deliberately unchanged:** the sentence "The other two cores are genuine discoveries" and the certificate counts 14 and 21. Whether {gender, S25–28} is a genuine discovery or definitional-by-construction like {gender, CC-N8} was left explicitly open when the fourth core was certified, and is queued as a separate adjudication; the counts are accurate about the directory as it stands and move only when the certificate ships. The v1.8 and v1.15 rows below also say "three two-rule cores" and are left as the record of what those revisions did. No theorem, certificate, count, verdict or sha changed |
| v1.30 | 2026-09-02 | **The fourth two-rule core's certificate shipped, its classification ruled, and the counts carried through (Fable lane, queue T4(a)+(c)).** **(1)** `core_gender_ccn4_unsat.drat.gz` (produced and drat-trim-verified off-tree 2026-08-28, Q-380; `gzip -t` clean and byte-identical to the private evidence record before copying) is now in certificates/ with its `five-sub-gender+ccn4` regeneration row and its `verify_all.sh` entry; the counts move 14→15 (extension certificates) and 21→22 (directory) here, in certificates/README.md, CLAIM_TO_ARTIFACT.md rows 8 and 12, lean/README.md, SAT_CLI.md and LITERATURE_RULES_POPULATION_TESTS.md. **(2)** The classification v1.29 left open is ruled: {Schulz gender, Schulz S25–28} is **definitional-by-construction**, in the same operative class as {gender, CC-N8}, by direct evaluation — S25–28 pins the faces at stations 25 and 26 to popcounts 5 and 2, each violating strict gender at its own parity, so either station alone contradicts the rule and no solver was needed; the same criterion confirms the two Moore cores as genuine (aggregates over all 32 slots, undecidable by pointwise substitution). "The other two cores are genuine discoveries" is restated as one further definitional core plus two genuine ones. **(3)** Disclosed in place: the 22nd certificate has passed drat-trim only; the 21 archived before it also passed the formally verified cake_lpr on 2026-07-27, and the 22nd has not been run through that chain, nor has a 22/22 `verify_all.sh` replay been executed on the shipped tree. No theorem or verdict changed; two counts changed (14→15, 21→22) and one classification was decided — see [CORRECTIONS](../documentation/CORRECTIONS.md) 2026-09-02. ⚠ **[Forward pointer, 2026-09-02 (prose lane): the two gaps this row discloses in (3) closed later the same day — the shipped directory replayed 22/22 with zero failures and the fourth core passed the full LRAT → `cake_lpr` chain to `s VERIFIED UNSAT` (§"Extension (v1.6)" above, and CORRECTIONS.md's 2026-09-02 "code legs are done" entry, item (b)). The row is left as written because it records what was true when v1.30 landed.]** |
| v1.31 | 2026-09-02 | **A withdrawn result reinstated in the section CX-26's propagation list missed; the existence/history slide corrected at both its sites; the F11 reproduction promise made true by shipping the missing command; two source attributions corrected against held first-hand notes; and the retracted margin superlative removed from the figure itself (prose review, batch P73; Codex V2-F04 #4/#5/#6, V2-L09 #2, adjudication batch 6).** **(1)** The four-class §Outcome closed on an absolute present-tense sentence saying the v1.7 two-model result was unrevised and still published. CX-26 (2026-08-07) withdrew the BF and posterior as claimed results, and its own propagation row lists nine locations, none of them this one — so a reader entering at §Outcome received the inverted status. Swept: the only live occurrence; the v1.9 revision row's identical words are a dated record and are untouched. Restated with the withdrawal and its CX id ([CORRECTIONS](../documentation/CORRECTIONS.md) `RP-e7b774b8`). **(2)** §3 opened by declaring Moore's conjecture — an originally compliant ordering *had been altered* — decided and true. The SAT results decide the **existence half** (the ordering exists, three slot-edits away); the historical event is outside any theorem here, and §6's comparison of that question is recorded-not-claimed post-CX-26. The section's closing paragraph carried the same slide in softer form; both are corrected and registered separately (`RP-0df9f7d5`, `RP-6d478af9`) because one needle would have caught only one. **(3)** §"Reproduction" offered one command as regenerating all of the report's Bayes factors. Measured by execution: the bare run emits the v1.7 as-computed record (BF 6625 U / 7901 A, N_gs derived at 3.5686×10²⁵) and had no argument parsing at all, so no shipped command produced the live v1.12 headline. Fixed at the root rather than by relabelling: `compute_f11_bf.py` gains an opt-in `--ngs-measured` pooling the four published r11 seeds (4.5031×10²⁵) and re-emitting BF 5250 (U) / 6261 (A) — the live figures to the digit; bare-run output verified byte-identical before and after. Both commands are now named with what each produces (`RP-c2c5074a`; the f11 README's differently-spelled copy of the same promise, `RP-4d682627`). **(4)** The M_corr bullet credited the alteration conjecture to Schulz as well as Moore — against `SCHULZ_2011_NOTES.md` SC-25, where the S25/S26 exceptions are read as intentional, and against this report's own structure list — and credited the event space's operational content to Rutt, whose held record supplies only cord-fraying as a physical possibility. Rutt's 1996 text could not be checked (no first-hand notes held), so the fix rests on the scoped-results burden. Attribution footer split the same way; sibling site in `evidence/f11/RESULTS.md` §3 fixed in the same pass (`RP-afe960d9`, `RP-12595256`, `RP-cdff36be`). **(5)** The 2026-08-28/09-01 margin correction never reached the rendered figure: `viz/report_figures.py` still drew the withdrawn superlative and the shipped PNG/SVG carried it into both TR-1 and TR-2. Re-derived from `f11_runA.out` (`f11_hist 1 1 0` at 4.13e-09, `f11_hist 2 1 1` at 2.93e-08, both componentwise no worse than KW's `2 2 2`, histogram not CC-N4-conditioned), the drawn string now states the measured margin; PNG and SVG regenerated after verifying the generator reproduces the committed PNG byte-for-byte. **Not done:** the charge's figure-text gate needs a new `scripts/doc_gates.sh` leg (another lane's file) and could not be a registry row — the phrase has five legitimate narrations in the markdown corpus and GATE 3's corpus excludes `viz/` and `reports/figures/` entirely; a one-off sweep of all 152 registry phrases over all 9 generator/SVG targets returned 0 hits after the fix. No theorem, certificate, count, verdict or sha changed; one script gained an opt-in flag and one figure was regenerated |
| v1.32 | 2026-09-19 | **The "formally verified checker" sentence covered 22 of a 24-certificate archive, and the published claim named no binary (Q-638; Fable adjudications `CAKELPR_22_EVIDENCE_SUFFICIENT=NO`, `CAKELPR_CITATION_REQUIRED=YES`, `CAKELPR_ID_SHOULD_BE_MANDATORY=YES`).** §Extension closed on "All 22 certificates now rest on a formally verified checker" — true when written on 2026-09-02, stale from 2026-09-03, when `alt_le_14_noY_unsat` / `alt_ge_16_noY_unsat` were archived carrying a drat-trim leg only. **Closed by running the missing leg rather than by re-scoping the sentence:** on 2026-09-19 the shipped harness `reports/certificates/verify_all.sh` took all 24 through `drat-trim … -L <lrat>` → `cake_lpr`, **24/24 `s VERIFIED UNSAT`, 0 FAIL**, both `noY` proofs included. The sentence now reads 24 under a dated update marker. The second half of the defect is also closed: the published claim now **names its binary** — `cake_lpr.S` sha256 `2f3af32d…` (the compiler-independent anchor), run binary `CAKE_LPR_ID=98c1649d…`, pin `a36874a8` — with the full 64-nibble shas, the gcc-dependence of the compiled sha, the upstream `basis_ffi.c` provenance discrepancy and the theorem's scope recorded in certificates/README.md §Checker coverage. The point of naming it is measurable: a 59-byte stub printing `s VERIFIED UNSAT` satisfied every public check of the old wording and satisfies none of the new one. **Deliberately unchanged:** the dated 22/22 records of 2026-09-02 in this section and in certificates/README.md, which are true of the corpus they describe, and §2's encoding-scope note — cake_lpr certifies that each proof refutes the CNF `sat.py --emit-cnf` regenerates, never that the CNF means what the prose says, so "24/24 verified" is not "the mathematics is verified". Propagated the same day to certificates/README.md, SAT_CLI.md, METHODS.md (a cake_lpr row, which that table lacked entirely), CITATIONS.md (new `#cakelpr2021` entry — the verified checker carrying the strongest trust claim in the suite was uncited while drat-trim was cited twice), CLAIM_TO_ARTIFACT.md row 12 and LITERATURE_RULES_POPULATION_TESTS.md. No theorem, certificate, measurement, verdict or canonical sha changed; one coverage count moved 22→24 and one citation was added |
| v1.33 | 2026-09-19 | **The four-class calibration's M_G likelihood was normalized over a larger set than its own generator can produce (Q-661; account corrected, no figure withdrawn and no verdict moved).** §Outcome's confusability table and its sensitivity sentence are kept as executed. The defect is a mismatch between two halves of the same instrument: the likelihood divides by `P_complete` — defined in `solve.py` as reaching slot 31 without dead-ending, where a run can die only on C2's distance-5 step or the C5 transition budget, **C3 never being evaluated** — while the generator in `reports/evidence/r11/r11_calibration.py` redraws until `c3_val(seq) <= 776`. The normalizer therefore covers completions the sampler rejects. The pre-registered design is internally split on it (§2.2 defines `P_complete` as no-dead-end yet calls the division the "conditioned on C1–C5" clause, and §6 places C3 inside that substrate); the design is operator-held and is cited, not amended, and the frozen instrument in `evidence/r11/` is **annotated, not edited**. Verified rather than relayed: the archived per-beta completion counts are exactly `phat × 32000` = 446/450/455/434/379/266/271 from `pcomplete.json`; a from-scratch rescoring reproduces the archived `LG` and `LG_uncond` to ~1 part in 10¹⁵ and all four archived confusion matrices cell for cell; and a negative control applying the same factor to M_C instead leaves M_G at 67. **No corrected integer is published**, because P(C3 \| complete) is not archived and the recomputed primary ranges 77–93 of 100 across a wide family of estimates for it — a range, not a result. 🔴 **Nothing is un-vetoed.** The `uncond` variant sets the denominator to 1 and is arithmetically immune to the defect, staying at **45/100** below the frozen bar of 70 under every estimate tried, so M_G still fails the design's own declared sensitivity readings and the §6.3 veto stands as executed at 67/100 FAIL. Re-freezing §2.2 and re-running is an operator decision and is **not** queued. No Bayes factor, posterior, certificate, count or canonical sha changes |
| v1.34 | 2026-09-21 | **The certificate count was stated as if 24 files were 24 independent results; they are 23 (Q-640; no figure withdrawn, no verdict moved).** `grand_ccn4_unsat.drat.gz` and `five_loo_ccn8_unsat.drat.gz` decompress to byte-identical DRAT (sha256 `71855567…`) because the five-rule union (`grander-strict`) minus CC-N8 is the four-rule conflict set — the two regenerated CNFs differ only in their `c target=` comment line, measured. Both files stay so each target name remains checkable; §Checker coverage now says files and proofs are different counts, `reports/certificates/README.md` states both, and `scripts/doc_gates.sh cert-inventory` (GATE 77) gained a fourth leg that decompresses every archived proof and fails when the page's distinct-proof count disagrees with the census. Every "24/24" in this report is a file count and stands. |
| v1.35 | 2026-09-24 | **The calibration summary is brought into line with its own by-V table (Codex V3A-088#1 / V3A-152#6, Q-742).** The CX-25 bullet said the confusability-gate failure was "a step function confined to one stratum" (V=0) and that the received sequence's V=6 self-recovers 51/51. The by-V table in `reports/evidence/f11halfb/RESULTS.md` shows nine failures outside V=0 (56/63 at V=1–2, 59/61 at V=3–4) and reports 51/51 for the pooled V=5–7 stratum, not for V=6. The bullet now says so, with a ⚠ note in place; the same sentence in the evidence file's "Recommended published wording" is annotated there. No count, bar, verdict or withdrawal moved |
| v1.36 | 2026-09-25 | **Thread counts and seeds for every sampled run this report reproduces (Q-758; Codex v3 E3 batch 5, V3B-05, the F1 thread-pin class).** The f11 reproduction paragraph now names each run's `SOLVE_THREADS`: A and B at 32, C and C2 at 64. The four N_gs direct runs are pinned at 64 threads with seeds 1001, 2003, 3011 and 4013. All values are read from the archived outputs' first lines. No figure changes. |
| v1.37 | 2026-09-25 | **The last unswept site of the 2026-09-07 narrowing, three wording repairs, and five recipe gaps (Q-759; Codex V3B-05).** (i) The "What follows" paragraph still stated the forced trade-off as fact. The sentence is split across two lines, so the line-based sweep missed it. It now reads "consistent with", scoped to C1∩C2∩C4∩C5, with a ⚠ note (#8). (ii) "The four strongest" is defined at first use; "near their joint Pareto frontier" is replaced at two sites; "the next-strongest discriminating rule" becomes "a fifth discriminating rule" (#4, #12). (iii) Present-tense passages about the Bayes factor now say it was withdrawn on 2026-08-07 (CX-26) at all four cited sites (#28). (iv) Recipe gaps, each with a dated ⚠ note in place. The CC-N4 replica checks are named as import-time checks of `sat.py` (#6). The satisfiable-alone halves and the lattice census are stated to be unarchived (#6, #9). The derived bracket's two operands are named with file and line (#19). The N_gs pooling rule and per-run errors are stated and recomputed from the archived outputs (#21). The zero-mismatch line and the three audited subtrees are sourced (#22). No figure changes. **The gate-3 1.9σ is scoped to the range its interval is calibrated in (Q-713).** §"The three convergence gates" quoted the derived-path cross-check as 1.9σ with no note that its input carries a 65% relerr. The figure is reproduced from the archived inputs: DERIVED-N_gs 1.977×10²⁵ at relerr 64.99% (SE 1.285×10²⁵, `reports/evidence/r11/derived_ci.out`) against the pooled direct 4.503×10²⁵ with SE 0.277×10²⁵ gives (4.503 − 1.977) / √(1.285² + 0.277²) = 1.92. That is a Wald distance, and [METHODS](METHODS.md) calibrates the printed interval only at 5–30% relerr, so a ⚠ note in place reads it as order-of-magnitude only. On a log scale the distance is 1.26σ with each relerr taken as the SE of ln N, or 1.38σ with √ln(1 + relerr²), and gate 3 (within 2.5σ) passes either way. The same note is added to `reports/evidence/r11/PHASE2_README.md` gate 3 and pointed to from `reports/evidence/r11/README.md`. No figure, gate verdict or threshold changes |
| v1.38 | 2026-09-28 | **The shared trade-off figure is a four-row table (Q-900; Codex VIZ H2-01, H2-02; figure and wording only).** See TR-1 v1.37: named columns replace the red/green bars, and the trigram row names stations 25–28 (Lai Zhide's 36 consolidated units). §Figure's alt-text and caption describe the table. |
| v1.39 | 2026-09-29 | **Scope of five sentences, one recipe and one count (an adversarial review by Codex (gpt-6-astra) of the Lean, SAT and DRAT surface, triaged by Fable; CX-232).** (i) The two-way encoding validation narrows the encoding-fidelity gap but does not close it, and the battery is evidence at King Wen and on the 300 sampled permutations only. (ii) The conflict theorem is about the strict rule forms encoded here, not Schulz's exception-admitting source form of the gender rule. (iii) The fourth core's certificate refutes only an exception-free gender ordering under S25–28; the locus 25/26 is the hand check. (iv) The two Moore cores are decidable by hand from the four pinned faces; the solver certified them. (v) The §3 footprint names the third edit, an orientation flip of pair 22 in its new slot. (vi) The certificate directory holds 24 proofs today. No verdict or certificate changed. |
| v1.40 | 2026-10-01 | **The cover's reproduction promise is rescoped (Codex v3 review, finding V3B-08 #22 against TR-5, triaged by Fable; backlog Q-759).** The banner said every MEASURED result carries a reproduction command, while the reports themselves flag results that have none. It now says each one carries a command or says at the claim that it has none, which is what the reports index already said. GATE 9 holds the banner byte-identical across all twelve reports, so the same edit is made in each. Wording only; no figure, count or theorem changed. |
| v1.41 | 2026-10-16 | **Four sites corrected from Codex's final review (gpt-6-astra; findings F11-007#6/#7/#15/#16/#17/#19, CAL-007; and Codex V3A-088 #4 of 2026-09-24; triaged by Fable; fast-track batch FT2a).** (i) The executive summary's v1.7 Bayes-factor paragraph now opens with its v1.27 withdrawal, which had stood fifteen lines below it; the posterior bullet and the Verification Guide's "live" headline are marked as-computed. (ii) The six rule violations: five of six cluster at the flagged locus, not four — the two gender violations at inversion-class positions 25–26 are pair-slots 22–23 (TR-1 §3). (iii) The model comparison is over the orientation-explicit C1–C5 space. No figure or verdict changes. See CORRECTIONS.md (fast-track batch FT2a). |
| v1.42 | 2026-10-17 | **Nine sites put back to their sources (Codex's final review, gpt-6-astra; F11-007#1/#2/#4/#8/#9/#10/#13/#14, CAL-007#95/#98/#104/#105/#111/#117, with V3A-088 #2 and #3 of 2026-09-24; triaged by Fable; fast-track batch FT2b-2).** The CC-N4 equivalence instances are named as uncertified solver decisions over orderings with the (63, 0) opening; the two-class calibration is labelled attested, not reproducible, at the verification model and at the claim; the abstract decides two questions, not "the conjectures"; the parameter grids span 2 and about 1.26 decades; grand-strict is the precursor support; the builder's completion probability omits C3; the July summary witnesses only what it states. No figure changes. See CORRECTIONS.md (fast-track batches FT2b-2..4). |
| v1.43 | 2026-10-17 | **Four sites put back to their sources (Codex's final review, gpt-6-astra; triaged by Fable; push group G4; AIF-001#3, F01-008#5, F06-012#1, F02-012#4).** The Moore-core survival of the four-rule conflict now cites the two Moore-core certificates rather than TR-1's strict-form scope; the satisfiable-alone halves are said to be witnessed (`grand-strict.txt`, King Wen), the lattice census not archived; the v1.12 and v1.19 rows are annotated that the gate behind the 1.9σ figure is 2.5σ; the sensitivity bullet no longer calls the 24 configurations pre-committed. No figure, certificate or verdict changes. See CORRECTIONS.md CX-35T-E. |
| v1.44 | 2026-10-22 | **Two sentences put back to their sources (Codex's fix-verification pass, gpt-6-astra; triaged by Fable; push group FV1; FV-G4-C3#3, FV-G23-C3#12).** The f11 sensitivity bullet says the registration fixed the two corruption-location variants and that the priors would be marginalised over declared grids, the numeric grids being declared at computation time; the contrast with the four-class comparison says its design summary was publicly committed in v1.9, its grids and confusability bar frozen privately. No figure changes. See CORRECTIONS.md CX-35Y-E. |
| v1.45 | 2026-10-28 | **CC-N4's earlier statement credited (Codex's final review and fix-verification pass, gpt-6-astra; triaged by Fable; push group G7; F03-005#1, F03-H03#1, FV-G23-C3#10, AIF-001#10).** The abstract no longer traces both Schulz rules to a 13th-century commentator — that holds for the gender rule's exception — and the abstract and §1 credit Li Shangxin 2000 (p. 53, crediting Gu Boxu 1997) for the S25–28 configuration. The v1.31 row's `SCHULZ_2011_NOTES.md` is a note in `roae-private`, the private staging repository, not a public file; the row is history and is not edited. CORRECTIONS.md CX-36B-B |
| v1.46 | 2026-11-11 | **Fourteen findings put back to their sources (Codex's final review, gpt-6-astra; adjudicated by Fable, FV2 slice 1; push group Q1049R2; F03-005#1/#6, F03-H03#6/#18/#19/#21/#22, F01-002#3, F11-007#2/#3/#4/#7/#8/#9, F08-008#7/#11/#12/#13, AIF-001#2, F06-012#10).** The irregularities are said to have been read as damage by Moore, not "for centuries"; Schulz's intentional-exception reading is consistent with the exact trade-off, not vindicated by it (structure item 5, the M_corr bullet, the abstract); the V-matched gate is registered and cannot restore the withdrawn claim; `--witness grand-strict` guarantees C3 ≤ 776, and the pinned witness has 776; the CC-N4 battery narrows a fragile encoding and does not exclude one; the self-test and axis gates ran at each battery start, and the leaf re-scorer covers leaves with C3 ≤ 776; the 24 sensitivity configurations are not called pre-committed at two more sites; the single-sentence summary is the current one; the four-class chronology is stated; the 77–93 range and the four-class likelihoods are marked not reproducible from the bundle; the v1.20, v1.24 and v1.27 rows are annotated (`fb356a9` alone; the gate is 2.5σ; the V-matched gate is no reinstatement path). Sibling sentences in the r11, f11 and f11halfb evidence notes follow. Every edit keeps its line count. No figure, certificate or verdict changes. CORRECTIONS.md CX-37C-B. |
| v1.47 | 2026-11-11 | **One scope note put back to the §Extension STATUS block (backlog Q-1116, CX-37C-D; a sibling Fable found in batch Q1049R2).** "Excluding those requires the four-class comparison registered below, which has not been run" now says its synthetic-draw calibration ran and failed its confusability gate, so the King Wen comparison has not been run and will not be; the old wording is quoted in a dated note. The same batch corrects CRITIQUE.md's "frozen BEFORE any measurement" to the chronology CX-37C-B gave this report. No figure, verdict or certificate changes. See CORRECTIONS.md (CX-37C-D). |
| v1.48 *(current)* | 2026-11-14 | **The §5 summary line scoped (backlog Q-1140, the wording audit's I1; CX-37C-Y).** The section-summary list read "trade-off, not corruption", which reads the history as settled. It now says what the report shows: the order is consistent with a forced trade-off and is not damage to a four-rule-perfect original (none exists), while damage to the three-rule precursor stays open (§"A Bayesian comparison"). The old wording is quoted in a dated note. Line-neutral; no result changes. |
