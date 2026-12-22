# TR-5 — Symmetry: The Automorphism Group, Free Action, and the Twins Demonstration
*Technical report — not peer-reviewed. Every MEASURED result carries a reproduction command, or says at
the claim that it has none; every proof cited as machine-checked names its certificate or Lean theorem;
claims of scope, attribution and interpretation are argued, not verified. One caveat is structural, and
it frames all the rest: the same author wrote the claims, the software that checks them, and this report
that grades the check. Verification here is independent in mechanism, never in authorship; no
independent party has yet audited or reproduced any of it (METHODS.md §"Authorship independence").*

Methods, environment pinning, statistics conventions, and artifact access: see [METHODS.md](METHODS.md).

## Executive summary

Some transformations — relabeling every hexagram by the same line-permutation (flipping all of them is excluded by the oriented C4 — §1) —
turn one valid ordering into another. This report works out the complete set of such *relabeling*
symmetries (a group of 48 — complete over all 64! hexagram relabelings, §1) and proves the striking
consequence: **every valid ordering, King Wen included, has exactly 23 record-level "twins" that no criterion invariant
under hexagram relabeling can distinguish**. Whether some hexagram relabeling outside G preserves the solution set as a
whole without preserving each predicate separately is open
(per-predicate completeness is proved; §1 scope note).
None of King Wen's twins appear in the
10.5-billion-record enumeration. That is expected of a traversal seeded from King Wen, and it is
equally expected of a uniform sample this sparse, so the absence alone does not show the slice is
biased. The reason to treat the slice as a biased window is how it was generated, not this absence.
⚠ **[CORRECTED 2026-09-24 (v2.17; Codex V3A-091#1, Q-742) — this sentence called the absence
direct evidence of a biased window (registered as RP-29857816). Under uniform sampling of m
records from N valid orderings, the chance that any of the 23 twins appears alongside King Wen is at
most 23·(m−1)/(N−1). With m ≈ 1.05×10¹⁰, and N taken as small as 31! ≈ 8.2×10³³ (far below the ≈1.3×10³⁸
C1–C5 estimate), that is ≈ 3×10⁻²³. So the absence cannot tell a biased window from a uniform one.]** ⚠ *(2026-10-17, CX-35T-C; Codex gpt-6-astra, final review, CRZ-011#5: the ≈3×10⁻²³ figure is withdrawn. 31! is a ceiling on the number of records, not a floor, so "N taken as small as 31!" puts the bound in the wrong direction. The conclusion does not rest on the figure: with m ≈ 1.05×10¹⁰ records against a record population many orders larger, the bound's form 23·(m−1)/(N−1) is still small, and no value of it is published here.)* The report also corrects a previously published negative
result of ours (an earlier search had missed the symmetry), and keeps that correction prominent: the
mistake and its fix are part of the record.

## Abstract
The C1–C5 constraint system admits an exact symmetry group: the **48 bit-position permutations commuting
with bit-reversal** (the centralizer of `rev` in S₆, isomorphic to **B₃ ≅ Z₂ ≀ S₃**, the octahedral group)
— proven, not sampled, and (v2.0) **complete over ALL 64! hexagram relabelings**: no permutation of the
hexagram set outside these 48 preserves the C1–C5 predicate family, with C1+C2+C4 alone forcing
membership (previously the classification stopped at the hyperoctahedral group Aut(Q₆), order 46,080). At the
canonical-record level the effective group is **B₃/{±I} ≅ S₄ (order 24)**, the action is **free** (proven
2026-07-03), so every valid ordering — not just King Wen — has exactly 23 record-level "twins" and the
**record-level** orbit count is exactly N/24 (at the orientation-explicit *sequence* level the divisor is
48 — level precision stated in §4). The result *overturns a previously published negative*: an earlier version of
the project's own symmetry document (2026-04-25, "reaffirmed" 2026-06-11) concluded the constraint set was
rigid; its data was correct but measured budget/dedup artifacts, not solution-set asymmetry. Direct
bisection of the 560T canonical then delivered the concrete demonstration: King Wen is present, **all 23
of its twins are absent** — their membership in the full solution set is proved by the theorem; their absence here is consistent with budgeted presence reflecting
the search's frame of reference. The methodological lesson is the report's spine: budgeted-slice
statistics cannot decide set-level properties by extrapolation — a verified subset still yields lower bounds and counterexamples.

*Novelty status: we are not aware of a prior statement of this symmetry group for the King Wen constraint
system; prior-art corrections are welcomed via CITATIONS.md. This scoping is informed, not ignorant, of
the hexagram-level algebraic prior art, which is **distinct**: [Ouyang Weicheng
1992](../documentation/CITATIONS.md#ouyang1992) proved the (Z/2)⁶ group structure on the 64 hexagrams
(with subgroup/coset machinery), and [Zhang Qingyu 1998](../documentation/CITATIONS.md#zhang1994)
published the complement/reversal (Klein-4) orbit on the hexagram set. That hexagram-level lineage runs
much deeper than the modern literature: [Wu Cheng 吳澄 (c. 1300)](../documentation/CITATIONS.md#wucheng)
already gives the **complete ⟨complement, reversal⟩ orbit decomposition of all 64** — 「二十對」, 12 of
size 4 and 8 of size 2 — with [Lai Zhide (c. 1600)](../documentation/CITATIONS.md#laizhide),
[Jiao Xun (c. 1813)](../documentation/CITATIONS.md#jiaoxun) and
[Cui Shu (c. 1800)](../documentation/CITATIONS.md#cuishu) reaching parts of it, apparently independently ([CITATIONS.md](../documentation/CITATIONS.md): access cannot be excluded).
**None of that is claimed here.** All are groups acting on
**hexagrams**; this report's group is the automorphism group of the C1–C5 **constraint-predicate
family** acting on bit positions, inducing an action on whole orderings — a different group on a
different object (see CITATIONS.md §"(Z/2)⁶ hexagram algebra … priority ceded"). (Related but distinct formal work: [Radisic
2026](../documentation/CITATIONS.md#radisic2026), arXiv:2601.07175, formalizes King Wen pairing optimality in Lean 4 + Mathlib — a different object.)*

## Sections
1. **Theorem and proof.** For every σ in G = C_{S₆}(rev), acting linearly on GF(2)⁶: S satisfies C1–C5 ⟺
   σ(S) does. Proof by constraint: σ is a Hamming isometry (C2, C5 — difference-wave multiset unchanged);
   coordinate permutations fix 0 and 63 (C4); linearity with σ(63) = 63 gives σ(h ⊕ 63) = σ(h) ⊕ 63, so
   complement pairs map to complement pairs at unchanged positions (C3); σ∘rev = rev∘σ gives
   σ(partner(h)) = partner(σ(h)) (C1). Maximality: any Aut(Q₆) element with a nontrivial flip moves 0 or 63
   (violates C4); each of the 672 bit permutations outside G maps King Wen to a C1-violating sequence
   (exhaustively verified 2026-07-02). Structure: rev = (0 5)(1 4)(2 3); its centralizer is Z₂ ≀ S₃ ≅ B₃,
   order 48, element orders {1:1, 2:19, 3:8, 4:12, 6:8} (⚠ *2026-09-25, Codex v3 review, V3B-08#3: `python3 -c "from itertools import permutations as P;from collections import Counter;r=(5,4,3,2,1,0);I=tuple(range(6));G=[p for p in P(I) if all(p[r[i]]==r[p[i]] for i in I)];pw=lambda p,k:I if k==0 else tuple(p[i] for i in pw(p,k-1));print(len(G),dict(sorted(Counter(min(k for k in range(1,7) if pw(p,k)==I) for p in G).items())))"` prints `48 {1: 1, 2: 19, 3: 8, 4: 12, 6: 8}`*); rev is the central −I and fixes every
   pair-sequence, giving the record-level group S₄ (order 24).
   **Completeness (v2.0, 2026-07-18): the classification extends from Aut(Q₆) to all of Sym(H).**
   Any σ among the 64! hexagram relabelings preserving C1, C2 and C4 (as predicates over all
   sequences) lies in G. Funnel: C4 forces σ(63)=63, σ(0)=0; C2 forces σ into the automorphism
   group of the distance-5 graph G₅ (via a 1,824-sequence witness family), which is isomorphic to
   Q₆ by the parity-complement map ψ and has order exactly 46,080 (two-common-neighbor rigidity);
   fixing 0 kills the translation part and ψ-conjugation collapses to the 720 bit-position
   permutations; commuting with partner (C1) cuts those to exactly the 48 of C_{S₆}(rev). Every
   finite step is verified exhaustively by `solve.py --symmetry-completeness` (gates SC-1…SC-8);
   the rigidity kernel is additionally emitted as a self-validated CNF (`sat.py --rigidity-cnf`)
   and **decided UNSAT with an archived, drat-trim-verified certificate**
   ([certificates/rigidity_sc4_unsat.drat.gz](certificates/rigidity_sc4_unsat.drat.gz), 4,096 vars /
   282,760 clauses, `s VERIFIED`, covered by `verify_all.sh`) — so no verification leg of this funnel
   remains unproduced (replay certifies the regenerated CNF, never that the CNF means what the prose says — [certificates/README.md](certificates/README.md)). Scope: per-predicate
   preservation; the solution-set automorphism group is bounded below by G and not decided above.
   Full proof: [SYMMETRY_SEARCH.md §Completeness](../documentation/SYMMETRY_SEARCH.md).
2. **A published negative, overturned — kept in its honest framing.** The original document concluded "All
   47 falsified… the constraint set is rigid against bit-position permutations. No factor-of-2-to-48
   enumeration cost reduction is available." That conclusion was **wrong**, and the correction (2026-07-02)
   supersedes it while preserving the original data, which was and remains correct as *budgeted-yield*
   data: per-cell yields from the budget-truncated 100T log differ hugely between σ-related cells (max
   >1.5M records; ≥21,000 mismatched cell pairs per σ; ⚠ *2026-09-25, Codex v3 review, V3B-08#6: a mismatch is a cell whose σ-image cell is in the log with a different yield, >1.5M is the largest such difference over all σ (1,734,295), ≥21,000 is the fewest mismatches for any σ (21,010), and the 43% below is 26,158 matches over all 60,533 parsed cells. Re-run on the tracked 100T log with `zcat runs/20260419_100T_d3_d128westus3/enum_output.log.gz | ./solve --symmetry-search --validate-counts`; output and definitions in [evidence/symmetry_search_100T/](evidence/symmetry_search_100T/)*). Two mechanisms, neither about the solution set:
   (a) *frontier ordering* — σ permutes hexagram values hence DFS child order, so a fixed per-cell budget
   explores a different region of the isomorphic tree (equal totals, different budgeted slices); (b)
   *dedup convention* — the lex-smallest-orientation representative is not σ-equivariant, so records
   migrate between orbit-mate cells (⚠ *2026-09-25, Codex v3 review, V3B-08#7: no worked example of a migrating record is published, so mechanism (b) is stated, not demonstrated; mechanism (a) does not depend on it*). Diagnostic confirmation: the old test's closest "near-miss" was
   σ = [5,4,3,2,1,0] (bit reversal, 43% match) — precisely the central element acting trivially on
   pair-sequences, leaving only the artifacts. The lesson is recorded in [CRITIQUE.md](../documentation/CRITIQUE.md).
3. **Empirical corroboration at three independent levels.** (i) Exhaustive σ(KW) test over all 720 bit
   permutations: exactly the 48 σ ∈ G yield valid C1–C5 sequences (the other 672 fail C1); the 48 raw
   sequences are distinct and collapse to 24 distinct canonical pair-orderings (KW + 23 twins), each with
   complement-distance sum C3 = 776 exactly. (ii) Exact tree isomorphism: for a KW-following 23-pair prefix (counting C4's pinned opening pair; TR-4 and SEARCH_SPACE_SIZE call the same object a "22-pair prefix", counting only the 22 *free* pairs after it — convention stated 2026-08-01, the object is identical: tree_nodes 9,422,793 / 16,504 oriented C1–C5 leaves)
   and three random σ ∈ G, exact deterministic subtree counts are identical to the integer — tree_nodes =
   9,422,793 and 16,504 **oriented** C1–C5 leaves (= 899 distinct pair orderings) for all four σ-related
   prefixes. *Reproduction status: the Verification Guide below publishes runnable commands for two of
   these four prefixes — the KW-following one and one σ-related one, which is also the pair encoded in
   `verify.py --recount-subtree`. The other two σ were drawn from the same 48-element G and their
   individual invocations are not published one by one. **The exhaustive replacement SHIPPED and
   supersedes the sample: `python3 verify.py --sigma-isomorphism-all48`** (`verify.py:4824`) walks the
   exact C1–C5 tree below **every one of the 48** σ image prefixes and gates each against
   9,422,793 / 16,504, printing `SIGMA_ISOMORPHISM_ALL48=PASS` only after all 48 match. ~27 s per σ,
   ~21.5 min for all 48 (measured 2026-09-02); deliberately not folded into `--recount-subtree`,
   whose published runtime is ~1–2 min.
   ⚠ **[CORRECTED 2026-09-06: this passage said the all-48 replacement "is queued to the code lane".
   It had already shipped — its own help text names TR-5 §3(ii) — and this sentence was never swept.
   Fourth stale absence-claim found in this report by one external reader.]**
   (iii) Productive-cells orbit test: the
   65,281 productive 560T cells meet 4,183 of the 4,382 ambient G-orbits of the 158,364-cell depth-3
   space (⚠ *2026-09-25, Codex v3 review, V3B-08#12: the census is the pure-Python block in [SYMMETRY_SEARCH.md](../documentation/SYMMETRY_SEARCH.md) §"Ambient G-orbits of the depth-3 cell space"; re-run from the repository root it prints `158364 depth-3 cells; 4382 ambient G-orbits, sizes {6: 14, 12: 270, 24: 1736, 48: 2362}` in about a second*) — intersections with ambient orbits, not complete orbits, since the productive subset is not
   G-closed; within-orbit CV of per-cell Knuth size
   estimates (10⁵ probes/cell) is 0.112 (median) — indistinguishable from the estimator's noise floor
   and 6× below the population CV (0.72).
*Reproduction status: the two inputs — the productive-cell list and
   the per-cell estimate table — **are now public** (`reports/evidence/knuth195_percell_100000.csv.gz`,
   landed `ad59ac0f` 2026-09-04T06:46Z), and the aggregation ships as `verify.py --orbit-cv`, so these
   statistics **can** be re-derived from this repository:
   `python3 verify.py --orbit-cv reports/evidence/knuth195_percell_100000.csv.gz` →
   `ORBIT_CLASSES_MET=4183`, `ORBIT_LEAVES_CANONICAL_WITHIN_CV_MEDIAN=0.1118`,
   `ORBIT_LEAVES_CANONICAL_POP_CV=0.7202`, `ORBIT_CV=PASS` — the full token names, so that
   `grep -qx` finds them.
   ⚠ **[CORRECTED 2026-09-06.** This passage said the inputs were private working data and the
   statistics could not be re-derived. Both became false on 2026-09-04 when the table shipped —
   **six hours after this report's last edit** (`3515441c`, 00:42Z), so it could not have known.
   Found by an external two-lens review that read the report as a reader would. **Understating what
   you can prove is the same defect as overstating it**, and until this was caught nothing in the
   project watched that direction.]** They are not, however,
   unreproduced: the table is archived under its own sha, the productive-cell list is its first six
   columns, and a ~45-line aggregation over it recomputes 4,183 orbit classes, a 0.1118 median
   within-orbit CV and a 0.7202 population CV in about six seconds — reproducing all three published
   figures.* ⚠ *(2026-10-17, CX-35T-C: two stale sentences removed here — "prose-specified only, pending a publication decision. No aggregation script ships" and "What is missing is the publication of a 1.1 MB
   table … until that lands"; the table and `--orbit-cv` both shipped on 2026-09-04.)* ⚠ **[NOISE
   FLOOR WITHDRAWN AS A PUBLISHED FIGURE — 2026-09-03. This sentence read "indistinguishable from the
   estimator's noise floor (median relerr 0.130)". That 0.130 has no derivation on file, and it does not
   recompute: the archived per-cell table's own median relerr is **0.1192**. Its referent is also
   unstated — measured against the table, `relerr` tracks the leaf estimate (within-orbit CV 0.1118 vs
   median relerr 0.1192). The tree-node column's 0.0072 is a different statistic, the median within-orbit CV of `tree_nodes` (equal tree sizes within an orbit, the theorem's own claim), not a noise floor ⚠ *(corrected 2026-09-25: this called 0.0072 "the tree-node estimate … which is the comparison the sentence needs"; `verify.py --orbit-cv` prints `ORBIT_TREE_NODES_WITHIN_CV_MEDIAN=0.0072`. Codex v3 review, V3B-08#14)*
   — but which quantity 0.130 was computed over is not recorded anywhere, so it is withdrawn rather
   than corrected to 0.1192. **The inference is unaffected** — 0.112 sits below the noise floor under
   either value. The claim that survives is the ordering, not the second figure.]** The finite component (48-of-720,
   24 record-twins) is additionally machine-checked in Lean 4 (`sigma_kw_valid_48`,
   `valid_iff_centralizes_rev`, `twins_24_records`; lean/KingWen.lean — **kernel-only** (proved by
   kernel `decide`/`decide +kernel`; `#print axioms` reports only `[propext]` / `[propext, Quot.sound]`,
   no `native_decide`, verified on a clean 2026-07-31 build). The sequence-level symmetry layer,
   Automorphism.lean, is likewise **kernel-only** — including `applyPerm_pcomp` (the group-action
   composition law) and the four `twenty_four_dvd_*` divisibility theorems (record level; the DIV-24 gate on the published sequence counts rests on the paper-proved order-48 action).
   The one obligation whose *direct* kernel `decide` is memory-infeasible (the 48·48·64
   `applyPerm_pcomp_bool`, OOMs >29 GB) is proved **structurally** rather than by enumeration over
   permutation pairs (§3a of Automorphism.lean): the composition law reduces to a single 48·64·6
   bit-relocation check (`applyPerm_bit`, kernel `decide`, ~2.8 GB) plus list/permutation reasoning,
   so `#print axioms` reports `[propext, Classical.choice, Quot.sound]` — no `native_decide`
   anywhere in the file (verified on the same 2026-07-31 build).
   **Scope of the Lean coverage (F-51):** the machine-checked component is the *finite kernel* — the
   48-of-720 classification, the record-twin count, and the supporting finite lemmas. The lift from those
   finite facts to the statement over all 64! relabelings is a **classical prose argument** (the funnel of
   §1 above), supported by the exhaustive `--symmetry-completeness` gate and the SC-4 rigidity DRAT, not
   by a Lean proof of the universally-quantified claim. Nothing here is machine-checked end to end from
   64! to the group; readers should treat the completeness theorem as prose-proven with machine-checked
   finite parts.
4. **The free-action corollary (2026-07-03): every solution has exactly 23 twins.** The S₄ record-action
   has no fixed points off the identity: every canonical record uses all 32 pairs of the fixed C1 pairing
   position-wise; a record equals its σ-image only if σ stabilizes each pair as a set at its slot; an
   effective σ ≠ id moves at least one pair. Consequences: every **record-level** orbit has size exactly
   24; for a symmetry-closed count N of canonical **records** the orbit count is exactly N/24; King Wen's
   23 twins are not a special property.
   **Level precision (added 2026-08-01, from [TR-11](TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md) §2's
   2026-07-30 note).** The S₄ action and its freeness live at the *record* (canonical pair-ordering)
   level. Where N counts **orientation-explicit sequences** — which is the convention of the exact full-space counts this suite publishes (TR-4's 899 distinct pair orderings, beside its 16,504 oriented completions, is a
   record-level exact count; corrected 2026-10-17, CX-35T-C) ([METHODS](METHODS.md) §Canonical quantities) — the acting group is the order-48
   lift, whose central element `rev` flips within-pair orientation and so fixes no orientation-explicit
   sequence; sequence-level orbits therefore have size **48**, `48 | N`, and N/24 is **2× the number of
   sequence-level orbits**, not the sequence-orbit count itself. Nothing numerical changes — only the
   level the divisor is attributed to — but it means the mod-24 gate below is a strictly weaker check
   than the space affords. The Burnside census the project had
   queued as a measurement is settled analytically at zero compute: all non-identity fixed-point counts are
   zero. (To our knowledge first stated here; corrections welcome via CITATIONS.md.)
5. **The twins-absent-from-560T demonstration.** Measured 2026-07-02 by direct bisection of the 560T
   canonical: **King Wen is present; all 23 twins are absent.** Their membership in the full solution set
   is proven — their absence from the budgeted set is consistent with a search-orientation effect (King Wen's half shown, the twins' half inferred — note below): the enumeration's
   variable order is derived from King Wen, so KW lies on the early DFS path of its cell while each relabeled twin lies in a different
   depth-3 cell, at a rank inside that cell that is not measured (the note below). ⚠ *2026-09-25, Codex v3 review, V3B-08#16: King Wen's half is shown ([TR-4](TR4_SIZE_OF_THE_SPACE.md) §6: it is the first C3-valid leaf of its cell). The twins' half is inferred, not measured: `python3 -c "import verify as v;k=v._sigma_record_keys();print(len(k),sum(s==sorted(s) for _,s in k.values()),max(next(i for i in range(32) if s[i]!=i) for _,s in k.values() if s!=sorted(s)))"` prints `24 1 2`, i.e. King Wen's is the only ascending pair order of the 24 and every twin leaves ascending order within its first two free slots: every twin lies in a different depth-3 cell from King Wen (first divergence at index ≤ 2); its rank inside its own cell is not measured. (Corrected 2026-10-17, CX-35T-C: this said "so no twin is the first leaf of its cell", which a first divergence at index ≤ 2 does not show.)* Presence in a budgeted canonical therefore reflects the
   search's frame of reference, not a mathematical property of the ordering — the strongest concrete
   illustration yet of [SEARCH_SPACE_SIZE.md](../documentation/SEARCH_SPACE_SIZE.md) §"Is finding King Wen early … an artifact of our setup?".
6. **Methodological lesson and consequences.** Budgeted-slice statistics cannot decide set-level
   properties by extrapolation (a verified subset still yields lower bounds and counterexamples): the 2026-04-25 negative was a category error (budget/dedup artifacts read as solution-set
   asymmetry), and the twins demonstration is the same error's mirror image made vivid. Corrected
   takeaways: (a) an orbit-reduction of enumeration cost (÷ up to 48 raw / 24 effective) is available in
   principle — the design (enumerate representatives, relabel + re-canonicalize) is specified but not
   implemented, and adopting it would change the canonical convention, an explicitly gated decision; (b)
   KW-structural claims should be checked for relabeling invariance — any statistic not invariant under S₄
   record-relabeling is measuring the labeling; (c) the orbit structure **at the ordering level** is a
   new object of study (hexagram-level orbit structure is prior art — [Zhang Qingyu
   1998](../documentation/CITATIONS.md#zhang1994) published the complement/reversal Klein-4 orbit on
   the hexagram set; the ordering-level S₄ orbits of whole valid sequences are the new object). Scope
   limit: flips are excluded by C4 specifically (they move 0/63); a C4-free system would admit a larger
   flip-extended analysis — not pursued.

## Verification Guide
- Theorem, proof, correction notice, all tables: [documentation/SYMMETRY_SEARCH.md](../documentation/SYMMETRY_SEARCH.md); full working notes:
  roae-private/THEOREM_C15_SYMMETRY_GROUP_2026_07.md (a private repository, not publicly
  accessible — provenance only; everything needed to verify is in the public document and
  the commands below, and this report rests no claim on the private notes)
- σ(KW) validity over all 720 bit permutations + orbit counts: runnable ~15-line python snippet
  published in documentation/SYMMETRY_SEARCH.md §Reproducibility (<1 s; prints
  `48 of 720 valid -> 24 distinct canonical records (KW + 23 twins)`)
⚠ **Every `--estimate-knuth` command below requires a stack limit of at least 16 MB** — `ulimit -s 16384` suffices, and `ulimit -s unlimited` is one way to satisfy it, not the requirement itself. Under the default 8 MB stack the estimator does not start: `main` allocates a ~7.23 MB frame and `estimate_tree_knuth` a further ~1.02 MB, so the 8 MB limit is exceeded the moment the estimator would be entered (since 2026-08-21 the binary preflights `RLIMIT_STACK`, refuses to start with an actionable message naming the >= 16 MB it needs, and exits 1; previously a bare SIGSEGV). This is environmental, not a logic fault — with the limit raised the published figures reproduce. *(Added 2026-08-21: found by a cold external-reviewer pass and independently reproduced; the requirement had been documented only in CANONICAL_HASHES.md's large-scale-enumeration recipe, while these guides state the estimator needs no data disk and little compute.)* *(Corrected 2026-09-01: the failure mode was previously described as a segfault before any output, telling an operator to expect exit 139 from a binary that has exited 1 with a diagnostic since 2026-08-21. `solve.c`'s `--estimate-knuth` parse block preflights `RLIMIT_STACK` and, below 16 MB, prints "solve: stack limit is %lu MB, but --estimate-knuth needs >= 16 MB ... Re-run with: ulimit -s unlimited" and returns 1; its own comment records "previously a bare SIGSEGV after the banner". That pass corrected the failure MODE only; the requirement itself is narrowed in the note below.)* *(Narrowed 2026-09-02, Codex V2-F08 #4, prose batch P37: `ulimit -s unlimited` is a **sufficient** setting that had been published as a **necessary** one — and one that a host or container with a hard stack cap cannot even apply, so the published requirement was a false blocker there. `solve.c`'s `--estimate-knuth` preflight tests `rlim_cur != RLIM_INFINITY && rlim_cur < 16UL*1024*1024` and its message names ">= 16 MB". EXECUTED under TR-9 v1.24 on a locally built binary: `ulimit -s 8192` refuses and exits 1, `ulimit -s 16384` runs the estimator to completion. `solve.c`'s own remedy line still prescribes only `unlimited` and is queued to offer both. This is the sibling propagation of the narrowing TR-9 made on 2026-09-02 and reported but did not sweep.)* *(Frame sizes re-measured 2026-09-25, Codex v3 review, V3B-09#12: `gcc -O3 -pthread -fopenmp -fstack-usage -c solve.c` writes each function's frame size to `solve.su`. On this tree, with gcc 13.3.0, it reports `main` at 7,590,976 bytes (≈7.24 MiB; 7,590,960 before the same day's Q-825 fix added one call to `main`) and `estimate_tree_knuth` at 1,553,296 bytes (≈1.48 MiB). The ~1.02 MB figure above is from an earlier tree and is stale. The sum, ≈8.72 MiB, still exceeds 8 MiB and fits in 16 MB, so the requirement stands.)*
- Exact tree-isomorphism check (identical 9,422,793 / 16,504 for σ-related prefixes):
  `./solve --estimate-knuth 0 1 0 2 0 3 0 4 0 5 0 6 0 7 0 8 0 9 0 10 0 11 0 12 0 13 0 14 0 15 0 16 0 17 0 18 0 19 0 20 0 21 0 22 0` vs
  `./solve --estimate-knuth 0 22 1 28 0 3 1 21 1 26 0 6 1 11 0 5 0 19 0 27 0 7 1 16 1 30 1 14 0 20 0 18 1 25 0 24 1 1 1 15 0 4 0 9 0`
  (both commands also spelled out in documentation/SYMMETRY_SEARCH.md §Reproducibility)
- Lean finite component: `cd lean && lean KingWen.lean` (success prints only the module's 47 `#print axioms` reports and exits 0 (46 until 2026-11-12, when `circular_ratio_3_to_1` gained its directive, CX-37C-G), [lean/README](../lean/README.md) §"Verify yourself"; "silence = all theorems check" until 2026-10-17, CX-35T-J; Lean 4, tested 4.31.0 — run from inside `lean/`, which is what makes elan honour `lean/lean-toolchain`; from the repo root elan uses its default toolchain instead, measured 2026-09-03)
- Original 2026-04-25 budgeted-yield phases: `./solve --symmetry-search [--validate-counts]` (output
  correct as budgeted-yield data)
- Free-action corollary + Burnside closure: SYMMETRY_SEARCH.md §Corollary; [HISTORY.md](../documentation/HISTORY.md) 2026-07-03
- Within-orbit CV of per-cell Knuth estimates (§3(iii)): **`python3 verify.py --orbit-cv reports/evidence/knuth195_percell_100000.csv.gz`** → `ORBIT_CV=PASS`. ⚠ **[CORRECTED 2026-09-06: this bullet said "no shipped command, and the per-cell table is not public". Both are false since 2026-09-04.]** Superseded text follows for the record: **no shipped command, and the per-cell table
  is not public** — specified in prose only (SYMMETRY_SEARCH.md §Reproducibility), so not reproducible
  from this repository as published. ⚠ **[CORRECTED 2026-09-03 — this bullet said "no archived per-cell
  data", which is false and understated the evidence: the 65,281-row 10⁵-probe table is archived under
  its own sha in the project's private working data, its first six columns ARE the productive-cell list,
  and an aggregation over it recomputes 4,183 orbit classes, a 0.1118 median within-orbit CV and a
  0.7202 population CV — all three published figures — in about six seconds. Publishing the 1.1 MB table
  and folding the aggregation into `verify.py` are the open items; both are decisions, not
  measurements. The §3(iii) noise-floor figure is a separate matter and is withdrawn there.]**
- Twins-absent bisection: SYMMETRY_SEARCH.md §Limits and scope (2026-07-02 measurement) — a shipped command (below) whose limit is
  the undistributed input *(corrected 2026-10-17, CX-35T-C: this read "a prose recipe, not a shipped command")*: the 24 record keys follow in under a second from the snippet at
  SYMMETRY_SEARCH.md §Reproducibility and the key specified in
  [SOLUTIONS_FORMAT.md](../documentation/SOLUTIONS_FORMAT.md) §Sort order. **`verify.py --twins-bisect
  SOLUTIONS_BIN` ships** (`verify.py:4366`) and performs exactly this: it derives the 24 record keys
  from the 48 valid σ and reports each PRESENT/ABSENT, bisecting a raw file on the primary sort key
  (~35 reads per key on the 560T canonical) or scanning a gzip-framed one. **No result artifact is
  archived** — that half of the limitation stands, and running the flag needs a `solutions.bin` this
  repository does not distribute.
  ⚠ **[CORRECTED 2026-09-06: this passage said "no `verify.py` flag performs the bisection" and that
  the flag "is queued to the code lane". The flag shipped before this report's last edit and the
  sentence was never swept. Found by an external reader who went looking for the command and was
  told it did not exist.]**

## Figure: the symmetry collapse

![Diagram of B₃, order 48, quotienting by {±I} to a free S₄ action of order 24 on canonical pair-order records. A ring shows King Wen's record and 23 other records in its orbit. The quotient step explains that −I turns each hexagram upside down, mapping every pair onto itself, so it moves no record; the theorem step states R/24 for an S₄-closed set of R records.](figures/fig_tr5_orbit_collapse.png)

*Left: the order-48 group B₃ of C1–C5-preserving signed line-permutations collapses to a faithful
S₄ (order 24) on solution records — {±I} acts trivially: −I (the reversal `rev`, §1) turns every hexagram upside down, which maps each C1 pair onto itself, and a record forgets the order within a pair. Right: the free-action theorem means every
valid canonical pair-order record, King Wen's included, has an orbit of 24 records, indistinguishable by any criterion invariant under S₄;
for the full, S₄-closed set of valid records the record count R is divisible by 24 and the record-orbit count is R/24, exactly (a budgeted slice is not closed: 10,525,271,997 ≡ 21 mod 24). The figure is drawn by `viz/report_figures.py`, which computes the 48 permutations, their centre {±I} and King Wen's orbit (48 oriented sequences, 24 records) from the sequence before drawing it. [SVG](figures/fig_tr5_orbit_collapse.svg).* ⚠ **[CORRECTED 2026-09-26 (Codex VIZ1 F14): this read "every valid ordering … sits in an orbit of exactly 24 mutually indistinguishable orderings". The 24 are records, not orientation-explicit orderings (at that level the orbit has 48), and they are indistinguishable only by S₄-invariant criteria; a criterion that is not invariant, such as slot-by-slot agreement with King Wen's record, tells them apart. See [CORRECTIONS.md](../documentation/CORRECTIONS.md).]**

## Numerical instantiation (v1.6): the theorem checked against an exact count

The free-action prediction is now verified against exact arithmetic at full scale: the exact count of
pairing-preserving, no-5, Qian-Kun-anchored orderings (|C1∩C2∩C4| = 7.5706×10⁴¹, computed 2026-07-04 by
a symmetry-quotient dynamic program that itself uses this report's group) is **exactly divisible by
24** — remainder zero on a 42-digit integer. A pleasing closure: the theorem
made the computation feasible (the quotient is the reason the DP fits in memory), and the computation
then confirmed the theorem's arithmetic signature.

*Level note (2026-08-01): |C1∩C2∩C4| is an **orientation-explicit sequence** count, so the divisor the
free-action theorem actually affords here is **48**, not 24 (see the level precision under §4 above and
[TR-11](TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md) §2). The count does satisfy the stronger check —
757,058,601,340,255,440,651,419,713,405,330,315,358,208 ≡ 0 (mod 48), as does
|C1∩C2∩C4∩C5| = 1,097,051,278,789,181,790,036,112,071,176,579,186,688 — so the arithmetic signature
holds a fortiori and no published figure moves; the mod-24 statement was simply attributed to the
sequence level when the theorem proves freeness at the record level.*

## Revision history
| Version | Date | Changes |
|---|---|---|
| v1.0 | 2026-07-04 | First public release |
| v1.1 | 2026-07-04 | Plain-language executive summary added; internal drafting TODOs resolved (figures kept as planned improvements) |
| v1.6 | 2026-07-04 | Numerical instantiation added: the free-action prediction checked against the exact count \|C1∩C2∩C4\| = 7.5706×10⁴¹ (symmetry-quotient DP), divisible by 24 exactly |
| v1.7 | 2026-07-04 | Reproducibility completion: Verification Guide's tree-isomorphism command spelled out in full (ellipsis removed); 720-permutation σ(KW) test published as a runnable snippet in SYMMETRY_SEARCH.md §Reproducibility; orbit-CV test given an explicit public rerun spec |
| v1.8 | 2026-07-11 | Trust-base wording precision: the Lean finite component is `native_decide`-checked (extended trust base — Lean's compiler), not "kernel-checked"; phrasing corrected per lean/README.md's trust-base note. No result changes |
| v2.0 | 2026-07-18 | **Symmetry completeness**: the group's maximality extended from the hyperoctahedral group Aut(Q₆) to ALL 64! hexagram relabelings — no permutation of the hexagram set outside the 48 preserves the C1–C5 predicate family, and C1+C2+C4 alone force membership. New exhaustive machine gate `solve.py --symmetry-completeness` (SC-1…SC-8: ψ-isomorphism to Q₆, hypercube two-common-neighbor rigidity, the explicit 46,080-element Aut(G₅), the fix-0 and partner-commuting filters, the 1,824-sequence C2 witness family); rigidity kernel additionally encoded as a self-validated CNF (`sat.py --rigidity-cnf`, expected UNSAT; DRAT artifact pending a solver-equipped worker). Scope stated: per-predicate preservation; solution-set automorphism group bounded below by G, not decided above. Proof: SYMMETRY_SEARCH.md §Completeness |
| v2.1 | 2026-07-20 | **Rigidity DRAT produced (adversarial-review item F-5).** The v2.0 completeness funnel advertised a rigidity CNF whose DRAT artifact was "pending a solver-equipped worker" — an advertised verification leg that did not exist. It now does: kissat 4.0.4 decides the kernel UNSAT and drat-trim reports `s VERIFIED` against the regenerated encoding; the certificate is archived as `certificates/rigidity_sc4_unsat.drat.gz` and checked by `verify_all.sh` (inventory 19 → 20). Honest note recorded in certificates/README.md: the instance falls to unit propagation alone, so the certificate's value is that the step is machine-checked rather than that it was hard. No theorem, scope statement, or numerical result changed |
| v2.2 | 2026-07-20 | **Lean scope stated explicitly (adversarial-review F-51).** §3 now says what the Lean coverage does and does not include: the machine-checked component is the *finite kernel* (the 48-of-720 classification, the record-twin count, the supporting finite lemmas), while the lift from those finite facts to the statement over all 64! relabelings is a classical prose argument supported by the exhaustive `--symmetry-completeness` gate and the SC-4 rigidity DRAT — not a Lean proof of the universally-quantified claim. Nothing is machine-checked end to end from 64! to the group, and readers should treat the completeness theorem as prose-proven with machine-checked finite parts. No theorem or scope claim changed — this makes the existing scope legible |
| v2.3 | 2026-07-30 | **Novelty-scoping precision (novelty-gate audits #5/#19).** (1) The novelty-status note now names the distinct hexagram-level prior art explicitly (Ouyang 1992's (Z/2)⁶ group on hexagrams; Zhang 1998's Klein-4 complement/reversal orbit) so the "not aware of a prior statement" hedge is visibly informed — this report's group acts on the constraint-predicate family/orderings, a different object. (2) §6(c) scoped: the orbit structure is a new object of study **at the ordering level**. No theorem, count, or scope of any result changed. *(The trust-base "kernel-only" update to §3, withheld here 2026-07-31 pending an authoritative `#print axioms` pass, landed in v2.4.)* |
| v2.4 | 2026-07-31 | **Kernel-only trust base restored (post-merge, authoritative `#print axioms`).** The `wip-h2c3` kernel migration landed on main; a clean 2026-07-31 build confirms lean/KingWen.lean's finite lemmas (`sigma_kw_valid_48`, `twins_24_records`, `valid_iff_centralizes_rev`, etc.) are **kernel-only** (`[propext]`/`[propext, Quot.sound]`, no `native_decide`), and Automorphism.lean is kernel-only except `applyPerm_pcomp_bool` (kernel `decide` OOMs >29 GB → kept at `native_decide`; its bridge + the four `twenty_four_dvd_*` divisibility theorems inherit compiler-trust, disclosed). §3 updated from the v2.2 `native_decide` wording. No theorem, count, or scope changed |
| v2.5 | 2026-07-31 | **Last `native_decide` eliminated — Automorphism.lean now fully kernel-only.** The one obligation v2.4 kept at `native_decide` (`applyPerm_pcomp_bool`, whose *direct* 48·48·64 kernel `decide` OOMs >29 GB) is replaced by a **structural** proof (§3a of Automorphism.lean): `applyPerm` is shown to be a group action along `pcomp` with no enumeration over permutation pairs — the only finite check is the 48·64·6 bit-relocation fact `applyPerm_bit` (kernel `decide`, ~2.8 GB), the rest list/permutation reasoning (`map_getD_range`, `sum_perm`). A clean 2026-07-31 build ([cloud detail redacted], ~26 s / 2.8 GB) confirms `applyPerm_pcomp`, `applyPerm_pcomp_bool`, and all four `twenty_four_dvd_*` divisibility theorems now report `#print axioms ⊆ [propext, Classical.choice, Quot.sound]` — **zero `native_decide` anywhere in the file**. The DIV-24 gate and equivariance ceiling are thus kernel-only end to end. §3's "except" clause removed. No theorem, count, or scope changed — this strengthens the trust base only |
| v2.6 | 2026-08-01 | **Build-time figure in v2.5 corrected (cross-model calibration review).** v2.5 reported "a clean 2026-07-31 build ([cloud detail redacted], ~26 s / 2.8 GB)" as confirming `applyPerm_pcomp`, `applyPerm_pcomp_bool` and the four `twenty_four_dvd_*`. That 25.8 s / 2.7 GB measurement was of the **standalone §3a fragment** (the structural-proof file compiled on its own), not of `Automorphism.lean` as a whole: the file's own header records its five heavy `decide +kernel` obligations at **41–72 s each** plus ~24 s for `applyPerm_bit`, so a full-file build is **several minutes**. The axiom result v2.5 reports is unaffected — `#print axioms` was taken from a full-file build (RC=0) and the kernel-only conclusion stands; only the timing figure was mis-attributed. lean/README's "two exceptions to seconds" list is corrected to three in the same pass. No theorem, count, trust base, or scope changed |
| v2.7 | 2026-08-01 | **Prefix convention stated (2026-08-01 calibration review).** §3(ii) calls the exact-tree-isomorphism object a "23-pair prefix" while TR-4 §4 and SEARCH_SPACE_SIZE call the identical object (tree_nodes 9,422,793 / 16,504 oriented C1–C5 leaves — the label carried at the time was corrected in v2.12) a "22-pair prefix". Both are correct under different conventions — with or without C4's pinned opening pair — but the convention was nowhere stated, so the two reports read as disagreeing. §3(ii) now says which convention it uses and names the other. No count or claim changed |
| v2.8 | 2026-08-01 | **Orbit-count level attribution corrected (lens-sweep item T3-3).** §4's free-action corollary said "the orbit count is exactly N/24" without naming the level, and §"Numerical instantiation" then applied it to \|C1∩C2∩C4\| = 7.5706×10⁴¹ — an **orientation-explicit sequence** count — saying the divisibility held "as the theorem requires". The theorem proves freeness at the **record** (pair-ordering) level; at the sequence level the acting group is the order-48 lift, orbits have size 48, 48 divides N, and N/24 is 2× the sequence-orbit count. This is [TR-11](TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md) §2's 2026-07-30 precision note, which had not propagated here. Both §4 and the numerical instantiation now state the level; the stronger mod-48 check is recorded as satisfied by both landed exact counts (independently recomputed for this entry). **Nothing numerical changed** — only the level the divisor is attributed to, and the note that the mod-24 runtime gate is weaker than the space affords |
| v2.9 | 2026-08-02 | **Dead cross-reference repaired (doc-integrity item B1).** §4 pointed at a CITATIONS.md section titled "(Z/2)⁶ framing — priority ceded"; no section of that name has ever existed. The section is [CITATIONS.md](../documentation/CITATIONS.md) §"The (Z/2)⁶ hexagram algebra and hexagram-level group actions — priority ceded", and the reference now names it. Surfaced by GATE 4b, which resolves plain-text § references against real headings. No claim, count, theorem, or attribution changed — the priority cession this points at is unaltered |
| v2.10 | 2026-08-21 | **Access boundary stated at the private-material citation (Q28 access-boundary pass; wording only).** The Verification Guide cited the roae-private working-notes file for the C15 symmetry-group theorem without saying the repository is not publicly accessible; the citation now states the boundary and that everything needed to verify is in the public document and commands (provenance only; this report rests no claim on the private notes). Follows the precedent of VERIFY.md `e4f3d1c7`. No claim, count, theorem, or attribution changed |
| v2.11 | 2026-09-01 | **Stale `--estimate-knuth` stack-failure mode corrected (prose batch P48; wording only).** The stack warning preceding the reproduction commands described the default-8 MB-stack failure as a segfault before any output. That has been false since 2026-08-21: `solve.c`'s `--estimate-knuth` parse block preflights `RLIMIT_STACK` and, below 16 MB, prints the required stack size with a `ulimit -s unlimited` remedy and returns 1. An operator told to expect a segfault would read the clean exit 1 as a different fault entirely. The clause now matches the nine sibling documents that already carried the corrected wording, and keeps the segfault as dated past behaviour rather than deleting it. The `ulimit -s unlimited` requirement and the >= 16 MB figure are unchanged and remain mandatory; no claim, figure, count, date or scope altered |
| v2.12 | 2026-09-02 | **Two label/scope defects corrected in §3's empirical funnel (prose batch P33; wording and scope only, no figure changed).** (a) §3(ii)'s 16,504 was published as "canonical leaves" at both of its sites. The object is the binary's `leaves_canonical_C1C5`, which `solve.c`'s `exact_count` increments once per **oriented** C3-passing completion — the enumerator walks both orientations of every pair — so it is an ORIENTED leaf count, not the orientation-deduped record this repository elsewhere calls canonical; README.md and CORRECTIONS.md already publish it as oriented, representing **899** distinct pair orderings. Recomputed 2026-09-02 by a clean-room walk with a pair-ordering dedup (independent of both shipped instruments): KW-following and σ-related 9-free prefixes each give 9,422,793 / 690,176 / 16,504 oriented / 899 orderings, so the isomorphism holds at the pair-ordering level too. (b) §3(iii) called the orbit test "All-cells" and said the productive cells *partition into* 4,183 G-orbits. They do not: the depth-3 C2/C5-feasible space has **158,364** cells in **4,382** ambient G-orbits (recomputed 2026-09-02; all 48 σ map every feasible cell to a feasible cell, orbit sizes {6:14, 12:270, 24:1736, 48:2362}), and the 65,281 productive cells are the 41.2% subset that meets 4,183 of those orbits — the measured classes are intersections, not orbits. SEARCH_SPACE_SIZE.md already published both the 158,364 and the ~93K unproductive remainder. No count, theorem, estimate or scope of any result changed — the labels now name the objects the numbers count. Full correction and registry keys: documentation/CORRECTIONS.md |
| v2.13 | 2026-09-02 | **Stack requirement narrowed to what the binary enforces (prose batch P37, Codex V2-F08 #4; wording only).** The `--estimate-knuth` warning published `ulimit -s unlimited` as REQUIRED. It is a **sufficient** setting, not a necessary one, and on a host or container whose hard limit forbids `unlimited` the published requirement was a false blocker. `solve.c`'s preflight tests `rlim_cur != RLIM_INFINITY && rlim_cur < 16UL*1024*1024` and its message names ">= 16 MB"; executed under TR-9 v1.24, `ulimit -s 8192` refuses and exits 1 while `ulimit -s 16384` runs the estimator to completion. The banner now states "at least 16 MB (`ulimit -s 16384` suffices)" with `unlimited` named as one sufficient setting. This is the sibling sweep TR-9 v1.24 reported but did not perform. No figure, count, command, claim or scope changes; the 2026-09-01 tail asserting the requirement "is unchanged and remains mandatory" was true of the failure-MODE correction it belonged to and false of this one, and is rescoped rather than deleted |
| v2.14 | 2026-09-02 | **Executive-summary scope restored, three reproduction gaps flagged, and one residual leaf mislabel cleaned (prose batch P38, Codex V2-F07 #1–#3; wording and scope only, no figure, count or theorem changed).** (a) `RP-d11cce62` / `RP-376ec746`: the summary announced the group as the complete set of *symmetries* and the twins as indistinguishable to the rules — the solution-set-automorphism reading, which is precisely what §1 leaves open ("bounded below by G and not decided above"). The body states the scope correctly at three sites and the summary dropped it at two; the summary now says **relabeling** symmetries, complete over all 64! hexagram relabelings, and names the open question explicitly. Nothing proved changes: the completeness result is stronger than a 48-element-subgroup claim, and §1's per-predicate scope is unchanged. (b) The banner's promise that every MEASURED result carries a reproduction command is not met by three of this report's results. The banner itself is **not** edited here — `scripts/doc_gates.sh` GATE 9 requires it byte-identical across every `reports/TR*.md`, so softening it is a corpus-wide change that needs all eleven reports audited first, and that sweep is queued rather than performed. Instead each gap is now flagged where the result is stated: §3(ii) publishes commands for two of its four σ-related prefixes, §3(iii)'s orbit/CV statistics are prose-specified with no script and no archived per-cell table, and §5's twins-absent bisection is a prose recipe with no shipped flag. The Verification Guide gains a row for the CV test, which it had never listed at all. (c) §3(ii)'s 16,504 was relabelled oriented in v2.12 at both body sites, but the v2.7 row 70 lines below still described the object with the retired label; it now matches the body. The bare label remains live and deliberately deferred at the ten sites documentation/CORRECTIONS.md names, pending the `solve.c` field rename |
| v2.15 | 2026-09-03 | **§3(iii) corrected against the archived data it said did not exist, and its noise floor withdrawn (wave-4 lane B2; no published statistic recomputed differently).** v2.14 flagged §3(iii) as prose-specified and said *"no per-cell estimate table is archived"* — the Verification Guide row said the same. That is false: the 65,281-row 10⁵-probe per-cell table is archived under its own sha in the project's private working data, its first six columns are the productive-cell list the same sentence calls a second missing input, and a ~45-line aggregation over it reproduces **4,183** orbit classes, a **0.1118** median within-orbit CV and a **0.7202** population CV in about six seconds — i.e. all three published figures, exactly. The gap is the publication of a 1.1 MB table and a `verify.py` home for the aggregation, both approvals rather than measurements, and both sites now say so. 🔴 The recompute also settled a doubt recorded privately on 2026-08-13, and settled it the other way: the table was under suspicion because its median `relerr` is 0.1192 while the report published a **0.130** noise floor. Three figures reproducing exactly identify the table; what has no derivation on file is the 0.130, which is therefore **withdrawn as a published figure** rather than corrected to 0.1192 — the quantity it was computed over is not recorded, and substituting a differently-derived number would repeat the defect. ⚠ **No inference changes:** 0.112 lies below the noise floor at either value, and the claim §3(iii) makes is the ordering. No count, theorem, certificate or scope moves |
| v2.16 | 2026-09-06 | **Four stale absence-claims corrected — this report told readers that four shipped things did not exist.** `--sigma-isomorphism-all48`, `--twins-bisect`, `--orbit-cv` and the per-cell table (`reports/evidence/knuth195_percell_100000.csv.gz`, landed `ad59ac0f` 2026-09-04T06:46Z, **six hours after this report's previous edit** `3515441c` 00:42Z) were described as *queued*, *no shipped command*, *published nowhere* and *private working data*. All four are public. Found by an external two-lens review reading as a reader would. **Understating what you can prove is the same defect as overstating it**, and nothing in this project watched that direction. |
| v2.17 | 2026-09-24 | **An executive-summary inference withdrawn (Codex V3A-091#1, Q-742; wording only).** The summary called the absence of King Wen's 23 twins from the 10.5-billion-record enumeration "direct evidence" that the slice is a biased window. Under uniform sampling at that density the chance of seeing any twin is at most 23·(m−1)/(N−1), which is negligible, so the absence is expected either way and cannot distinguish bias from sparsity. The bias follows from the King Wen-seeded traversal, and the summary now says so, with a ⚠ note in place. No count, theorem or group result changed |
| v2.18 | 2026-09-25 | **The noise-floor note's middle sentence corrected (Q-759; Codex V3B-08#14).** The 2026-09-03 note called 0.0072 "the tree-node estimate … the comparison the sentence needs". `verify.py --orbit-cv` prints it as `ORBIT_TREE_NODES_WITHIN_CV_MEDIAN=0.0072`: the median within-orbit CV of tree sizes. That is the theorem's own claim, not a noise floor. The note now says so, with a ⚠ note. No statistic changes. The same day's recipe pass (Codex V3B-08 #3, #6, #7, #12, #16; V3B-09#12), each with a dated ⚠ note: the centralizer's element-order histogram gets a one-line command (#3); the 2026-04-25 test's "mismatch", ">1.5M", "≥21,000" and "43%" are defined from a re-run of `--symmetry-search --validate-counts` on the tracked 100T log, archived in `evidence/symmetry_search_100T/` (#6); the dedup-migration mechanism is marked stated, not demonstrated (#7); the cell and orbit census cites the SYMMETRY_SEARCH.md block that prints it (#12); "each twin lies late in its cell" is split into King Wen's shown half and the twins' inferred half, with a check that no twin is its cell's first leaf (#16); the stack note's `estimate_tree_knuth` frame is re-measured at ≈1.48 MiB, so the ~1.02 MB figure is stale and the 16 MB requirement stands (V3B-09#12). |
| v2.19 | 2026-09-26 | **The figure's caption and alt-text are corrected (Codex VIZ1 F14, F16; wording only).** The caption said every valid ordering sits in an orbit of "24 mutually indistinguishable orderings". The 24 are canonical pair-order records, and they are indistinguishable only by criteria invariant under S₄. The caption now says so and gives the record-orbit count as R/24, with a ⚠ note. The alt-text, which only named the picture, now describes the B₃ → S₄ quotient and the 24-record ring. No theorem, count or group result changes. |
| v2.20 | 2026-09-27 | **The figure is redrawn by a committed renderer (Q-858; closes Codex VIZ1 F15 for this figure, and carries F14's wording into the drawing).** Since 2026-07-04 the figure was finished artwork that nothing in the repository could redraw, and its smallest text was 11.1 px at a 900-px display, below the 12-px floor the other figures meet. `viz/report_figures.py` now draws it: `fig_tr5_orbit_collapse` computes the 48 bit permutations that commute with reversal, their centre {I, reversal} = {±I}, the quotient's S₄ element orders, and King Wen's orbit (48 oriented sequences, 24 canonical pair-order records) from `solve.py`, and asserts each before drawing. The drawing now says what the caption already said: the ring is 24 canonical pair-order records, alike under every S₄-invariant criterion, and the orbit count is R/24 with R the number of records (it read "24 indistinguishable orderings" and "count = N / 24"). The caption gains one sentence naming the renderer. No theorem, count or group result changes. |
| v2.21 | 2026-09-28 | **The figure's two step notes are completed (Q-900; Codex VIZ H2-07, H2-08; figure and wording only).** The quotient note now says what −I is — it turns each hexagram upside down, mapping every pair onto itself — and why a record cannot see it; the theorem note states R/24 for an S₄-closed set of R records and adds that a budgeted slice need not be closed (the caption has carried that premise since v2.19). The caption and alt-text say the same. |
| v2.22 | 2026-09-29 | **The opening sentence no longer lists complementing every hexagram as a symmetry, and the DIV-24 gate is no longer attributed to the record-level Lean theorems (an adversarial review by Codex (gpt-6-astra) of the Lean, SAT and DRAT surface, triaged by Fable; CX-232).** The oriented C4 excludes it, as §1 and `c4ok_breaks_under_comp` already say. §3's trust note named the four `twenty_four_dvd_*` theorems as the ones behind the DIV-24 gate; they prove the record-level statement, and the gate on the published sequence counts rests on this report's paper-proved free order-48 action. Wording only. |
| v2.23 | 2026-10-01 | **The cover's reproduction promise is rescoped (Codex v3 review, finding V3B-08 #22 against TR-5, triaged by Fable; backlog Q-759).** The banner said every MEASURED result carries a reproduction command, while the reports themselves flag results that have none. It now says each one carries a command or says at the claim that it has none, which is what the reports index already said. GATE 9 holds the banner byte-identical across all twelve reports, so the same edit is made in each. Wording only; no figure, count or theorem changed. This performs the suite-wide sweep that v2.14 (b) queued instead of editing the banner in this report alone. |
| v2.24 | 2026-10-17 | **Stale absence claims removed and four scopes restored (Codex's final review, gpt-6-astra; triaged by Fable; push group G4; F01-003#2/#3/#4/#8, CAL-008, CAL-025, OPN-001, CRZ-011#5, F11-012#6/#8).** §3(iii) no longer says the orbit-CV aggregation is prose-only or that a 1.1 MB table awaits publication; the executive summary's open question is the one SYMMETRY_SEARCH states (a relabeling outside G preserving the solution set as a whole) and the 23 twins are record-level; §5 says a twin lies in a different depth-3 cell, not that it is never its cell's first leaf; the ≈3×10⁻²³ bound is withdrawn (31! is a record ceiling, not a floor); the funnel carries the CNF-versus-meaning clause; the twins-bisect bullet names its shipped command; §4's level note names a record-level exact count; the Lean expectation is the module's `#print axioms` reports, not silence. No theorem or count changes. See CORRECTIONS.md CX-35T-C. |
| v2.25 | 2026-10-22 | **One sentence put back to its own note (Codex's fix-verification pass, gpt-6-astra; triaged by Fable; push group FV1; FV-G4-C2#4).** §5 no longer calls each relabeled twin "a late leaf of its own cell": it lies in a different depth-3 cell, at a rank inside that cell that is not measured, as the note beside it says. No figure changes. See CORRECTIONS.md CX-35Y-H. |
| v2.26 | 2026-10-29 | **Four scopes stated (Codex's final review, gpt-6-astra; triaged by Fable; push group FV2-A, CX-36C-F; F11-012#1/#2/#3, F08-011#12).** The 23 twins are indistinguishable by every criterion invariant under hexagram relabeling (slot agreement with King Wen does tell them apart); their absence from the 560T slice is consistent with a search-orientation effect (King Wen's half shown, the twins' half inferred); budgeted-slice statistics cannot decide set-level properties by extrapolation, though a verified subset still gives lower bounds and counterexamples; and Lai Zhide, Jiao Xun and Cui Shu reached the orbit decomposition apparently independently (access cannot be excluded). No count, theorem or verdict changed |
| v2.27 | 2026-11-12 | **The Verification Guide's `#print axioms` count is 47 (backlog Q-1113, push group Q1113, CX-37C-G; built in the Fable lane).** `lean/KingWen.lean` now carries a directive for `circular_ratio_3_to_1` (in the file since 2026-07-31; kernel-only axioms), so a successful run prints 47 reports, not 46; the old count is kept in a dated note. Line-neutral; no result changes. |
| v2.28 | 2026-11-14 | **One phrase is reworded (backlog Q-1140, cloud-sweep batch B7; the wording follows the CX-36B-C precedent from Codex findings F10-001#3, F10-002#4 and F10-003#3, gpt-6-astra).** The stack-limit note says the guides describe the estimator as needing little compute. The v2.5 and v2.6 rows carry a `[cloud detail redacted]` marker in place of a machine size name; every other character of those rows is unchanged. Line-neutral; no theorem, count or result changes. |
| v2.29 *(current)* | 2026-11-24 | **The v2.7 row is joined onto one line (backlog Q-1169, CX-37G-Z).** It was written across two lines, so the rendered row stopped at the line break and its last words showed as a stray row below it. Every character of the row is unchanged; only the line break between "carried at" and "the time" is now a space. The rows below it each move up one line. No theorem, count or result changes. |
