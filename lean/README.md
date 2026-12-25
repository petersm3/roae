# Machine-checked proofs (Lean 4)

## Executive summary (plain English)

This directory contains **machine-checked mathematical proofs**. Instead of trusting a human
argument (or this project's own C and Python code), the Lean 4 proof assistant
([de Moura & Ullrich 2021](../documentation/CITATIONS.md#demoura-ullrich2021), CADE-28) re-derives each
statement from first principles and certifies the logic. Since 2026-08-07 **every proof in this
directory is checked by Lean's small kernel alone** — no proof trusts Lean's compiler (see the
trust-base note below for what that means and how it came to hold). What that buys:

- **The constraint system's basic facts are beyond dispute.** Every hexagram pair's distance
  properties, the exact set of XOR products, the parity structure, and King Wen's satisfaction of
  the constraints are proved by exhaustive computation checked by Lean — not by our software, which
  could have bugs. (See the trust-base note below: `decide` proofs are checked by Lean's small
  kernel alone. Until 2026-08-07 a disclosed subset of finite lemmas was instead proved by
  `native_decide`, which additionally trusts Lean's compiler and native code generator; that
  subset is now empty.)
- **The symmetry theorem's bit-permutation layer is fully machine-checked** (finite component + the
  sequence-level layer in
  `Automorphism.lean`): the constraint system has exactly 48 **bit-permutation** symmetries; the order-24
  quotient of the 48 symmetries acts freely on records (bit-reversal fixes every record), in 24-element
  orbits, and therefore **24 divides the length of any duplicate-free
  complete RECORD-level listing** (`twenty_four_dvd_count` / `twenty_four_dvd_solution_count`, which
  quantify over `SolRec`/pairKey listings). ⚠ **[CORRECTED 2026-08-30 — this read "24 divides every
  exact solution count. This is the theorem behind the 'divisible by 24' sanity gate applied to the
  project's exact counts; if a count ever failed that gate, the computation — not the mathematics —
  would be at fault." The unqualified spelling is **queued for**
  `documentation/RETRACTED_PHRASES.tsv` (GATE 3) — not yet entered there.]** The layers
  the old wording ran together:
  - **Lean, kernel-checked (this file):** 24 divides the length of any duplicate-free complete
    *record-level* listing of the solution set.
  - **Paper-proved, not duplicated in Lean:** the project's published exact counts — TR-11's 42- and
    39-digit integers — count **orientation-explicit sequences**, on which the acting group is the
    order-48 lift (`rev` flips within-pair orientation and so fixes no orientation-explicit sequence),
    sequence-level orbits have size 48, and **48 ∣ N**. That is the layer the DIV-24 gate on the
    published counts actually rests on, and `Automorphism.lean`'s own docstring says so — "that
    raw-sequence layer is **paper-proved in SYMMETRY_SEARCH.md and not duplicated here**"; the
    in-code gates in `solve.c` likewise cite the fixed-pairing argument (TR-5), not Lean. See
    [TR-11](../reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md) v1.13, which settled this and noted that the mod-24 gate
    is simply *weaker* than the space affords.
  - **Consequence for a gate failure:** a published count indivisible by 24 would refute the **paper**
    layer, while every named Lean theorem here would still compile unchanged. The old sentence pointed
    a reader at the machine-checked layer for a gate the machine-checked layer does not back.
  Queued as Lean backlog: an orientation-explicit `48 ∣ R.length` theorem, which would both close this
  attribution and let the gates tighten from 24 to 48.
  (Completeness over all 64! hexagram relabelings — that NO permutation of the hexagram set outside
  these 48 preserves the predicate family — is prose-proven with machine-checked finite parts,
  not machine-checked end to end: see TR-5 §3 and `SymmetryCompleteness.lean`'s header. Wording
  qualified 2026-07-26; an earlier version of this bullet said "exactly 48 relabeling symmetries …
  fully machine-checked" without the scope qualifier.)
- **The complement Z₂ symmetry is machine-checked, kernel-only** (2026-07-26, `KingWen.lean` final
  section): global complementation (x ↦ x ⊕ 63) is an exact symmetry of C1∩C2∩C3∩C5, broken only by
  the oriented form of C4 — so the opening orientation is definitional, not forced (this is the
  corrected replacement for the retracted "Theorem 6"; see CLAIMS_DECIDED's corrections ledger).
- **The merge's reproducibility mathematics is machine-checked at the model level**
  (`PartitionInvariance.lean`): the abstract merge model is proven invariant to input order,
  partition choice, invocation grouping, and one level of pre-merging (invariance under any merge hierarchy follows by iterating the one-level theorems and is not stated as one theorem). Its connection to the actual C
  enumerator runs through stated bridge facts that are NOT machine-checked — this is a model-level
  result, not a proof of the C code; see the Tier 3 section's scope note.
- **The eight "forced" literature rules are proven, not just measured** *(qualified 2026-11-06, CX-36X-D: seven of the eight are asserted in the literature; s1 is this project's rule, an algebraic consequence of Schöter's definitions that his paper does not apply to the King Wen ordering. The count stays eight. [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-36X-D.)* (they state seven distinct facts: `r3_const` and `p1c4_const` prove the same C1 content — both violation predicates are kernel-decidably false on all 64 hexagrams, `p1c4Viol_r3Viol_false`, so each reduces to `pcount l dualPair = 4`) (`C1RuleConstants.lean`): the
  eight registry rules that measure at rate 1.0 under enumeration (mmt4, p1c4, s1, s6, r3, r4, r5, c2)
  are **constants of the entire C1 space** — each depends only on the unordered pair-partition, which C1
  fixes, *(scope, 2026-08-01: Lean proves constancy of the **countP forms** defined in that file. Identifying
  those forms with the actual registry rules — `reg_*` in solve.py / `score_registry` in solve.c — is a
  NON-Lean step. Its one numerical check, a drive of the repo's own `reg_*` over 5,449 structured C1
  sequences, is **attested, not reproducible**: the script is not in the repo. *(Added 2026-10-02, Q-944: its design is now replayed by `python3 solve.py --c1-constants-check` — 5,455 C1 orderings, 0 deviations, with a non-C1 control and a cross-pair r4 mutant; the 2026-07-21 run itself stays attested.)* It is disclosed in
  `C1RuleConstants.lean`'s header. So "proven, not just measured" holds of the Lean predicates; for the
  registry rules themselves it is Lean-proven **modulo a transcription step whose numerical check is `python3 solve.py --c1-constants-check`** *(updated 2026-10-02, Q-944: this read "whose check is attested only"; the command replays the check over 5,455 C1 orderings with 0 deviations)* —
  a bridge carried outside Lean, as at the claim site for PartitionInvariance and PruneExactness, and it
  belongs here too. ⚠ **[CORRECTED 2026-09-24 — this called the transcription numerically validated, twice; the check
  behind that word is unarchived. Codex V3B-14#4 / V3B-13#12, Q-778.]**)*, so no valid ordering can violate them. This upgrades the "empirically forced (sampled)" status
  to a theorem; the zero-hit enumeration measurement is now a corollary. (Orientation-invariance of each
  per-pair predicate is `decide`d over all 64 hexagrams; the fixed range-64 counts by kernel `decide`
  since 2026-07-27 — the whole file is now kernel-only, nothing in it trusts the compiler;
  the sequence-level constancy in the landed `within_double` style.)
- **The exact C1∩C4 null law of the C3/G channel is kernel-checked, in three layers that are worth
  keeping apart** (2026-07-24, `C3Decomposition.lean`, section "the C1∩C4 null G-law") — ⚠ **[CORRECTED 2026-08-30 —
  this bullet opened "is kernel-checked **end to end**" and described the law as being over "the 31!
  equally-weighted C1∩C4 pair-orders". "End to end" overstates the inventory: the bridge from the DP
  to a permutation count is kernel-proved only at toy sizes. The retracted spelling is **queued for**
  `documentation/RETRACTED_PHRASES.tsv` (GATE 3) — not yet entered there.]**
  1. **Kernel-checked, about the DP-defined law** (`decide +kernel`, no `native_decide`): the
     31-layer DP's histogram equals an explicit 217-bin literal (`null_law`), total mass exactly 31!
     (`null_total`), support exactly [12, 228] and contiguous with closed-form endpoint counts
     19!·2¹² and (12!)²·2¹²·7! (`null_support_*`), E[G] = 128 exactly and hence E[C3] = 1040
     (`null_mean_128`, `null_c3_mean_1040`), and P(G ≤ 95) = 641983711307479/7919632354008375
     exactly (≈ 8.106231%; 95 is King Wen's own value) in lowest terms (`null_p_le_95*`).
  2. **Kernel-checked, DP ≡ brute force — at small sizes only**: `nullHist_matches_brute_2_1_5`,
     `_2_3_7` and `_3_1_7` enumerate every ordering (120 / 5040 / 5040) at at most 3 couples and
     7 slots and confirm the recurrence against it. The recurrence is validated, not assumed.
  3. **A DP-free cross-check at production size**: `sum_absdiff_31` / `null_mean_linearity` derive
     E[G] = 128 from linearity, 12·E|i−j| = 12·(9920/930), without touching the DP.
  **What is NOT kernel-proved, stated plainly:** at production size (12 couples, 31 slots) there is
  **no theorem asserting that bin g of the DP histogram counts the permutations whose G equals g.**
  The DP→permutation-count bridge is machine-checked only at (2,1,5) / (2,3,7) / (3,1,7). So the
  headline tail figure P(G ≤ 95) ≈ 8.106% is a kernel-proved fact about the DP-defined law, and its
  reading as a probability over the 31! pair-orders rests on layers 2 and 3 plus the modeling step in
  the trust note below — not on a production-size semantic theorem. That is a real constraint on any
  undetected recurrence error (it would have to preserve the total, both endpoints with their
  closed forms, and the exact mean), but it is not the same thing as a proof. `verify.py
  --check-null-g` agreeing is a re-implementation check (the same recurrence in Python), not the missing theorem. Queued as a Lean
  backlog item: a generic `nullHist = bruteHist` structural-invariant proof, which would close the
  gap at all sizes. This still upgrades the exact-null leg previously carried by `verify.py
  --check-null-g` from exact-by-computation to machine-checked — at the DP-law layer.
- **No proof gaps**: the files contain zero `sorry` placeholders; everything stated is proved, and
  each standalone file re-verifies from scratch with `lean <File>.lean` (the toolchain is pinned in
  this directory's `lean-toolchain`). Verification cost is real and is stated here honestly,
  because until 2026-08-07 this bullet claimed each file checks "in seconds **on any machine**"
  with three time exceptions and **no memory exceptions** — and that was false at every revision
  since the kernel migrations landed: kernel evaluation of the heavy finite obligations is
  memory-hungry, peaking at **~9.6 GB resident for `Automorphism.lean` and 8.04 GB for
  `KingWen.lean`**, so an 8 GB machine cannot verify `Automorphism.lean`, and verifies `KingWen.lean` only if nearly all of its memory is free (run under a memory cap with swap off, `KingWen.lean` completed under 7,300 MiB and was killed under 7,200 MiB; `Automorphism.lean` completed under 9,216 MiB and was killed under 8,500 MiB; 8 GB is 7,629 MiB; log in [reports/evidence/lean_memory/](../reports/evidence/lean_memory/README.md)) (this is the price of
  their kernel-only trust base, independent of anything else in the tree). Half the files check in
  about a second at under 0.7 GB; the expensive ones are `Automorphism.lean` (~4 min, ~9.6 GB),
  `KingWen.lean` (~2 min, ~8.0 GB), `C3Decomposition.lean` (~1¼ min, ~4.7 GB, the null-law DP),
  `PruneGInvariance.lean` (~1½ min, ~4.1 GB), and — since their 2026-08-07 kernel migration —
  `TrigramTheorems.lean` (~2 min, ~4.8 GB) and `SymmetryCompleteness.lean` (~23 s, ~2.8 GB).

  🔴 **RSS is not the only limit, and the other one is not fixed by a bigger machine (added
  2026-08-28, Q-347).** An **address-space** cap — `ulimit -v`, which containers and CI images
  commonly set — starves Lean's thread-stack reservation long before RSS approaches anything in
  the table above. It surfaces as `lean::exception: failed to create thread`, **not** as an
  allocator error. Measured on a 4 GB `-v`-capped host: all 13 modules then present failed at **~480 MB RSS**,
  i.e. at 5% of the figure this table would have you provision for. Buying a larger host does
  nothing. **Try this first — it is free:**

  ```sh
  LEAN_NUM_THREADS=1 lake env lean <file>.lean    # or: lean --threads=1 <file>.lean
  ```

  On that same capped host it kernel-verified `C1RuleConstants.lean` and `PruneSafety.lean`. The
  RSS table below governs case (a), genuine memory; this paragraph governs case (b). Check which
  one you hit before provisioning.
  ⚠ **These figures were REVISED UPWARD on 2026-08-21** after a full 13-module re-measurement on a
  128-core VM (`/usr/bin/time -v`, one module at a time on an otherwise-idle box, same
  pinned toolchain). The previous table under-stated four rows — `TrigramTheorems` by **8.9%**
  (4.4 → 4.79), `C3Decomposition` by 4.4%, `PruneGInvariance` by 5.9% (3.9 → 4.13), `KingWen` by 1.8%. Sizing a
  host from the old numbers could OOM. Provision headroom above these, not to them.
  Full measured per-file table and host guidance in §"Verify yourself" below — read it before
  running the suite on a small machine.

In short: the deepest structural claims this project relies on do not depend on trusting our software to compute them — the Lean kernel checks them — though whether each formal statement says what its prose says (the transcription and encoding steps each section discloses) is not machine-checked.


`KingWen.lean` contains machine-checked proofs of the ROAE constraint system's finite core lemmas —
**core Lean 4 only, no mathlib**; since 2026-07-27 the file is **kernel-only end to end**: every
finite claim (including the Theorem A trio over all 720 bit permutations) is proved by kernel
`decide`/`decide +kernel`, zero `native_decide` — nothing in the file trusts Lean's compiler.

**Trust-base note (what "machine-checked" means here, precisely).** Lean proofs by `decide` are
verified by Lean's small trusted kernel. Proofs by `native_decide` are NOT kernel-only: they
additionally trust Lean's compiler and native code generator (a strictly larger trusted base, which
has had real soundness bugs historically). **2026-07-27 migration (completed 2026-07-31):** the
finite facts under the suite's headline results were migrated to kernel `decide` — `KingWen.lean`
and `C1RuleConstants.lean` carry **zero** `native_decide` since 2026-07-27, and `Automorphism.lean`
since 2026-07-31 (its last obligation, the composition law `applyPerm_pcomp`, whose direct
48·48·64 kernel `decide` exceeds kernel memory, is now proved structurally in its §3a — see the
file header). So the record-level DIV-24 theorem, the equivariance
ceiling, the Theorem A trio, the TG-2 boundary-budget family, and the eight literature-rule
constants are kernel-only end to end (the DIV-24 *gate* on the published sequence counts rests on the paper layer — see the attribution note above) (`#print axioms` ⊆ `[propext, Classical.choice, Quot.sound]`
— Lean's standard axioms; the compiler-trust axiom `Lean.ofReduceBool` no longer appears in any of
these chains, and the finite facts report `[propext]` alone). ⚠ **The tell is the allowlist, not the
absence of one name (measured 2026-09-04 on the pinned 4.31.0): a `native_decide` proof surfaces under
`#print axioms` as an auxiliary axiom `<decl>._native.native_decide.ax_*`, NOT as `Lean.ofReduceBool`, so
"0 `ofReduceBool`" alone proves nothing — any token outside `[propext, Classical.choice, Quot.sound]` fails.**
After that migration,
`native_decide` remained only in: `TrigramTheorems.lean` §4a–§6 (the TG-3/TG-4/TG-5 finite
subgroup facts and the §6 sanity instances at King Wen — the TG-2 lead theorems themselves are
kernel-only) and `SymmetryCompleteness.lean` (SC1–SC4/SC7 — the T7 completeness kernels).
**2026-08-07 (second migration tranche):** `PruneGInvariance.lean` is now kernel-only end to
end — `applyPerm_isometry`, formerly the suite's one remaining *load-bearing* `native_decide`
(its direct 48×64×64 kernel enumeration was measured out of reach), is now an instantiation of
a structural general lemma (§0b `applyPerm_isometry_perm`: ANY permutation of bit positions is
an isometry of the Hamming metric — classical coding-theory content, no novelty claimed), and
its §8 sanity examples are `decide +kernel`. `PartitionInvariance.lean` likewise carries zero
`native_decide` (§12's sanity witnesses migrated to `decide +kernel`); moreover, a stronger
fact that held at every earlier revision too: all of §12's former `native_decide` uses were
anonymous `example`s, which never enter the environment — so that file's EXPORTED theorem
surface (everything `#print axioms` can be asked about) was kernel-only even before the
migration. The two files still carrying `native_decide` were deliberately NOT migrated:
kernel-decide versions were built and measured (16-core host, Lean 4.31.0) at **11.5 GB peak RSS for
`TrigramTheorems.lean` and 13.7 GB for `SymmetryCompleteness.lean`** — dominated by one
obligation each (`blockPreserving_iff_blockwise`, `psi_comm_perms`, both 720-permutation
enumerations) — and publishing a corpus that needs a ~16 GB host to verify was judged worse
than the disclosed compiler trust; they stayed on `native_decide` pending structural reproofs of
those two obligations, which landed the same week (next paragraph).
**2026-08-07 (third and final tranche — the corpus is now kernel-only).** The two pending
structural reproofs landed, with both theorem statements kept verbatim:
`SymmetryCompleteness.psi_comm_perms` is now proved pointwise — popcount preservation under bit
relocation (applyPerm p moves bit i to position p[i], so the popcount sum reindexes along p)
plus commutation of the 6-bit complement with applyPerm via `Nat.eq_of_testBit_eq` — reporting
axioms `[propext, Quot.sound]`; and `TrigramTheorems.blockPreserving_iff_blockwise` is proved by
destructuring the permutation to a closed bit-scatter form (carry bounds + `omega` on the
concretized branches forward; explicit single-bit counterexamples reverse), reporting
`[propext, Classical.choice, Quot.sound]`. Every other former `native_decide` site in those two
files migrated to `decide +kernel` (kernel-evaluated, no compiler trust). **Zero `native_decide`
now remains anywhere in the fifteen files: every theorem in this directory is checked by Lean's
kernel alone, with `#print axioms` ⊆ `[propext, Classical.choice, Quot.sound]` — Lean's standard
axioms — suite-wide.** (Thirteen files since 2026-08-15: `PruneReprFC.lean` landed kernel-only —
zero `native_decide`, its in-file `#print axioms` directives execute on every build and report
⊆ the same standard set — so the suite-wide claim is unchanged by the addition.)
The scope of that claim, stated precisely so it cannot be over-read: it
is about the *axiom base* — what a reader must trust for these proofs to be sound (Lean's
kernel plus its standard axioms, and no longer Lean's compiler) — not a claim that the
formalized statements exhaust what the prose documents assert; each file's header and scope
notes still govern what its theorems do and do not say. Measured cost of the two reproofs
(8-core host, Lean 4.31.0, 2026-08-07): ~2.8 GB / ~4.4 GB peak RSS — versus the
~13.7 / ~11.5 GB the rejected enumeration route had cost, and below
`Automorphism.lean`'s pre-existing ~9.6 GB suite ceiling, so the migration adds **zero**
hardware cost (see the hardware table below, re-measured on the shipped tree). Structural
reproofs by Claude (Fable 5, AI assistance per the repo's attribution convention), 2026-08-07,
under the standing migration policy. The structural sequence-level theorems
(`wrap_parity_general`, `alternations_15_general`, the T1–T5 merge theorems in
`PartitionInvariance.lean`, …) are ordinary structural proofs checked by the kernel.

**PROVENANCE OF THE AXIOM SETS ABOVE — added 2026-08-02 (hardening item B1), because the
obvious inference from reading this file is wrong.** The `#print axioms` results quoted in
this section were read from **dated full-file builds** (2026-07-26, 07-27 and 07-31; each
dated at its own claim site below). They were **not** produced by the in-file `#print axioms`
directives you will find in the `.lean` sources: those were added on 2026-08-01 (`d3d6772`)
with bare names for constants declared inside `namespace` blocks, so — **as of the 2026-08-07 scan,
when this directory held twelve files; `PruneReprFC.lean` landed 2026-08-15 and
`SatEncodingFidelity.lean` on 2026-08-31, so there are now **fifteen** — six of twelve files —
`TrigramTheorems`, `C3Decomposition`, `PruneExactness`, `PartitionInvariance`,
`SymmetryCompleteness`, `PruneGInvariance` — failed with "Unknown constant" and the ~89
directives **never executed**. `03c2a05` (2026-08-02) qualified every name; ~~the re-run that
would make those directives a live witness has not been performed yet.~~

🔴 **CORRECTED 2026-09-10 — the re-run HAS been performed, and this sentence had been false for
five weeks.** It was written when it was true and never revisited. Measured tonight on a fresh
elan-pinned host (`leanprover/lean4:v4.31.0`, commit `68218e87`; freshness captured BEFORE any
transfer — `elan` absent, `lean` not on PATH, a whole-filesystem search for `*.lean`/`*.olean`
returning 0):

    all 15 files: rc 0, stderr 0 bytes
    stdout is EXACTLY the 123 in-file `#print axioms` lines
    [propext] 48 · [propext, Classical.choice, Quot.sound] 32 · [propext, Quot.sound] 30
    axiom-free 13 · anything else 0

**So the directives are a live witness, not a dead one.** Independently, a module-wide census
(`Lean.collectAxioms` over every non-internal constant of all 15 modules, **1,500 constants** — not
only the directive sites) found **0** outside `[propext, Classical.choice, Quot.sound]`: `sorryAx`
**0**, `Lean.ofReduceBool` **0**, `_native.native_decide` **0**. **Reproducible from the tree since 2026-10-23:** the driver ships as `lean/AxiomCensus.lean.in` (byte-identical to the template the 2026-09-10 and 2026-09-21 runs executed; `import MODNAME`, walk the module's constants, print one `AXSCAN_OK`/`AXSCAN_HIT` line each and `AXSCAN_COMPLETE <Module> constants=<n> hits=<h>`), and `reports/certificates/verify_all.sh` leg (D) runs it per module wherever Lean is present — tokens `LEAN_AXIOM_CENSUS_<Module>=PASS constants=<n>` and `LEAN_AXIOM_CENSUS_CONSTANTS=1500` against the floor `LEAN_CENSUS_CONSTANTS_MIN` (1,500 is the sum of the fifteen per-module counts on the pinned 4.31.0: 126 + 128 + 105 + 69 + 134 + 37 + 70 + 80 + 151 + 27 + 99 + 111 + 7 + 198 + 158). Until then the driver lived only in the private evidence record, so the figure was attested, not reproducible (Codex gpt-6-astra F01-001#5 and six siblings, push group G8L).

⚠ **The detector was shown able to fire before its silence was trusted:** an appended false `rfl`
gives rc 1; an appended `sorry` gives **rc 0 with only a warning** — exit code alone is fail-open,
and the warning goes to **stdout** (stderr is 0 bytes for the `sorry`'d file too), which is why
"stdout is EXACTLY the 123 `#print axioms` lines" is the load-bearing half ⚠ **[CORRECTED
2026-09-21 — this read "which is why "stderr 0 bytes" is the load-bearing half". Measured on the
pinned 4.31.0 (roae-private `lean_orchestrator_evidence_2026_09_21/ctl_CtlSorry.{out,err}`): the
`sorry` warning is on stdout and stderr is empty either way, so the clause named the one stream
that cannot see a `sorry`. `reports/certificates/verify_all.sh` judged the exit status alone until
the same day — a shipped module with an appended `sorry` PASSED its Lean phase — and now runs each
module with `-DwarningAsError=true` and requires every stdout line to be an allowlisted `#print
axioms` report; see §"Verify yourself".]** — but `#print axioms` then reports
`[sorryAx]`; and a `native_decide` control produces `<decl>._native.native_decide.ax_1_1` with **0**
`ofReduceBool`.

Evidence: `roae-private/lean_host7_evidence_2026_09_10/` (165 files).
So: nothing in this section rests on the broken directives — a sweep of the markdown corpus
on 2026-08-02 found no published sentence that cites them as its warrant — but nothing in it
was re-confirmed by the directives either (as of 2026-08-02; the 2026-09-10 re-run above made them a live witness). The exposed claim, named rather than left for a
reader to locate, was the exhaustive negative one above — that `native_decide` remained
**only** in those files (a sentence this section carried in the present tense until the
2026-08-07 third tranche retired it). An executed audit is what would establish an *only*.
**EXECUTED 2026-08-07.** That audit has now been run, on the exact shipped tree (an x86
Azure host, Lean 4.31.0): a module-wide scan (`Lean.collectAxioms` over EVERY non-internal
constant of each compiled module, not just the doc-cited names) reports **zero**
compiler-trust axioms in `PartitionInvariance` (99 constants) and `PruneGInvariance`
(111 constants), and exactly **7** and **35** constants carrying a non-standard axiom in
`SymmetryCompleteness` (24 constants) and `TrigramTheorems` (134 constants) respectively —
precisely their documented `native_decide` sites, and nothing else. (The 2026-08-07 run reported
these as "`Lean.ofReduceBool`-bearing"; on the pinned 4.31.0 a `native_decide` proof surfaces as a
`<decl>._native.native_decide.ax_*` axiom with **0** `ofReduceBool` — measured 2026-09-04, above —
so what that scan counted at its 7 + 35 sites was the `native_decide` axiom, whatever token its
report printed. The revision it ran on is gone and the scan cannot be re-run; the figures are kept
as the historical record and are superseded by the suite-wide zero below.) The same scan on
`C3Decomposition`, `PruneExactness`, `C1RuleConstants`, `KingWen`, `PruneSafety`, and
`RecordConvention` reports zero native hits, and the (fixed, qualified) in-file directives
of `Automorphism` and `HammingOptimalMatching` executed in the same builds report only
standard axioms. So the *only* above is now observed, module-wide, suite-wide — no longer
statically inferred.
**RE-EXECUTED 2026-08-07, same day, on the tranche-2 tree** (the revision where the last two
files migrated): the identical module-wide scan, run on all twelve compiled modules of the
exact shipped tree **as of 2026-08-07** (the directory held thirteen from `PruneReprFC.lean` (2026-08-15) until `SatEncodingFidelity.lean` (2026-08-31) made fourteen
landed on 2026-08-15; the suite-wide claim above is stated at thirteen and is unchanged by the
addition, which landed kernel-only), reports **zero** `Lean.ofReduceBool`-bearing constants in every
module —
906 non-internal constants scanned suite-wide (SymmetryCompleteness 70, up from 24 at its
`native_decide` revision, and TrigramTheorems 158, up from 134 — the growth is the named
structural lemmas; PartitionInvariance and PruneGInvariance unchanged at 99 and 111), **0
native hits anywhere**. A source-level sweep agrees: every `native_decide` token remaining in
the tree sits inside a comment (the historical trust-base notes), none in proof position. The
exhaustive negative is no longer "only in those files" — it is "nowhere".

Verified statements:

| Theorem | Statement |
|---|---|
| `within_pair_even_nonzero` | Theorem 1: within-pair Hamming distance is even and nonzero for all 64 hexagrams |
| `xor_universality` + `xor_all_seven_attained` | Theorem 2: XOR products {h ⊕ partner(h)} = exactly {12, 18, 30, 33, 45, 51, 63} |
| `partner_preserves_parity`, `parity_split_32_32`, `xor_parity_identity` | The lemmas of the parity-alternation theorem ([PARITY_ALTERNATION.md](../documentation/PARITY_ALTERNATION.md)) |
| `kw_valid`, `kw_c3_exactly_776`, `kw_no_five`, `kw_alternations_15` | King Wen satisfies C1/C4/C5 (hence C2), has complement-distance sum exactly 776, and exactly 15 parity-class alternations |
| `sigma_kw_valid_48`, `valid_iff_centralizes_rev`, `twins_24_records` | The finite component of the symmetry theorem ([SYMMETRY_SEARCH.md](../documentation/SYMMETRY_SEARCH.md)): exactly 48 of the 720 bit permutations map KW to a valid sequence — **exactly** the centralizer of reversal — collapsing to 24 record-level twins |
| `comp_symmetry_c1_c2_c3_c5`, `c4ok_breaks_under_comp`, `orientation_not_forced` (+ `compSeq_involution`, `c1ok_compSeq`, `c5ok_compSeq`, `c3x64_compSeq`, `kw_valid_kernel`, `kw_c3_776_kernel`) | The complement Z₂ symmetry (2026-07-26, kernel-only — see the section below): comp is an exact symmetry of C1∩C2∩C3∩C5; only oriented C4 breaks it; comp∘KW opens (0, 63) with C3 = 776 — the corrected replacement for the retracted "Theorem 6" |

The sequence-level theorems (wrap parity, the full 15-alternation theorem over all valid orderings,
the symmetry theorem over the full solution set) follow from these lemmas by the short telescoping /
linearity arguments in the corresponding documentation — the machine-checked layer pins down every
finite computation those arguments rest on.

## Verify yourself

**Start here — one command checks everything.** `reports/certificates/verify_all.sh` runs the whole
machine-checkable suite: the enumerator selftest, the two-language gates, all 24 archived DRAT
certificates (regenerating the CNF and replaying the proofs — **no SAT solver required**), the C3
positional witnesses, and then a `lean` run over **every module in this directory** (its Lean phase
is literally `for f in lean/*.lean`, so it picks up new files automatically — nothing here has to be
listed by hand). It `cd`s to the repo root itself, so it can be invoked from anywhere. Since
2026-09-03 its Lean phase runs each module from *inside* `lean/` (which is what makes elan honour
`lean-toolchain`; from the repo root elan uses its default toolchain instead — measured with a
planted 4.30.0 default: 12 modules "passed" under the wrong kernel and two failed on `rw`
elaboration differences) and prints the kernel it used as a whole-line `LEAN_ID=<pin>/<lean --version>`
token plus `LEAN_PIN_MATCH=PASS|FAIL`; a mismatch fails every module line rather than skipping.
Since 2026-09-21 each module also runs with `-DwarningAsError=true`, and every line of its stdout
must be an in-file `#print axioms` report within `[propext, Classical.choice, Quot.sound]`, reported
as one whole line — `LEAN_MODULE_<Module>=PASS` or `LEAN_MODULE_<Module>=FAIL rc=<n>
non_allowlisted_lines=<k>`. Until then the phase judged the exit status alone, which a `sorry` (rc 0,
warning on stdout) and a `native_decide` (rc 0, an auxiliary axiom in the `#print axioms` line) both
satisfy — measured that day: a shipped module with an appended `sorry` printed `PASS`. The exit-status
leg catches `sorry`; the allowlist leg catches `native_decide` in a theorem that has a `#print axioms` directive; since 2026-09-29 a source-census leg (python3 only, so it runs on a host without Lean too) reads every module's source with comments stripped, directed or not, and fails on any `native_decide` (in either spelling, `decide +native` included), `ofReduceBool`, `trustCompiler`, `sorry`, `skipKernelTC`, `implemented_by`, `extern` or `unsafe`, or a declaration-head (modifiers allowed) `axiom`, `opaque` or `partial def`, printing the whole-line token `LEAN_SOURCE_CENSUS=PASS n=0` (or `=FAIL n=<hits>`, each hit named). The token and the hits are written to the run log, not the console: the console shows the leg only as its `PASS`/`FAIL` line, and the log's path is printed at the end of the run as `full command output: <log>` (`ROAE_VERIFY_LOG` sets it). It is a text screen, not a kernel check: an axiom reached through a term it does not name is caught only where a `#print axioms` directive reaches it. Since 2026-10-23 (push group G8L) the source census is **string-aware** — a string literal can neither open nor close a comment, and an unterminated opener at end of file or a module stripped to nothing is a hit in its own right; until then a definition whose string body was the two characters of a block-comment opener hid everything after it (measured: an appended axiom printed `PASS n=0`; Codex gpt-6-astra F01-001#1) — and a fourth leg (D) runs the module-wide `Lean.collectAxioms` census of §Trust base from the shipped driver `lean/AxiomCensus.lean.in`: one `LEAN_AXIOM_CENSUS_<Module>=PASS constants=<n>` token per module and `LEAN_AXIOM_CENSUS_CONSTANTS=<sum>` against the floor `LEAN_CENSUS_CONSTANTS_MIN` (1500). Leg (D) needs Lean (it compiles each module to an `.olean` in a scratch directory and elaborates the scan file against it) and reports `NOT_RUN` when the kernel identity does not match the pin:

```bash
bash reports/certificates/verify_all.sh
# Exit 0 requires FAIL=0 AND RESOURCE=0 AND SKIP=0 — a skipped check (missing tool) and an
# OOM- or ulimit-killed check are NOT passes, and the exit status stays nonzero for both.
```

Scope, stated precisely: "every module in this directory" is every `lean/*.lean` file on the branch
you have checked out — **fifteen** on `main` since `CompilerCorrectness.lean` arrived with the `v4-query-program` merge
(`a19682b2`, 2026-09-04; fourteen from `SatEncodingFidelity.lean`, 2026-08-31, until then). It is
**not** a claim about every Lean file in the project. ⚠ **[CORRECTED 2026-09-04 — this read
"fourteen" and said of `lean/CompilerCorrectness.lean` that "it does not exist on this branch" and
"lives only on the `v4-query-program` branch". Both became false the moment that branch merged into
`main` the same day. `git ls-files 'lean/*.lean' | wc -l` now returns 15 and the file is tracked here.]**

**Then, for one module or to debug a failure**, run files individually. This is where the per-file
timings and the memory guidance live, and it is the right path when a suite run reports a FAIL or a
RESOURCE error and you want to reproduce just that file. (The list below is a *selection* — it names
ten of the fifteen modules; `PruneExactness.lean`, `PruneGInvariance.lean`,
`RecordConvention.lean`, `SatEncodingFidelity.lean` and `CompilerCorrectness.lean` are checked by the suite above but have never been listed here. Each file is
standalone, so `lean <AnyFile>.lean` works for all fifteen.)

```bash
# install elan (Lean version manager); the pinned toolchain is in ./lean-toolchain
# (leanprover/lean4:v4.31.0). Each file is standalone; no lake project:
lean KingWen.lean            # success = only its 47 `#print axioms` reports (46 until 2026-11-12, CX-37C-G), exit 0 (Lean 4, tested with 4.31.0; ~2 min — kernel-evaluates the equivariance-ceiling witness + the complement-symmetry facts)
lean C3Decomposition.lean    # C3 slot-decomposition theorem + the exact C1∩C4 null G-law (see below; ~1¼ min — kernel-evaluates a 31-layer DP)
lean PruneSafety.lean        # v4 walk-level prune-safety lemma (isomorph-free generation soundness)
lean PruneReprFC.lean        # SOLVE_REPR_FC prune safety: repr(k) forward-check + leaf-free memo preserve the first-found leaf (2026-08-15; see below)
lean Automorphism.lean       # the sequence-level symmetry layer (see below)
lean PartitionInvariance.lean  # tier-3 model-level merge/partition-invariance theorems (see below)
lean TrigramTheorems.lean    # trigram-level structure: forced boundary budget, S3xC2 subgroup (see below; ~2 min since the 2026-08-07 kernel migration)
lean SymmetryCompleteness.lean  # TR-5 v2.0 completeness kernel: psi iso, Q6 rigidity, partner-commuters = G48 (2026-07-18; ~22 s since the 2026-08-07 kernel migration)
lean C1RuleConstants.lean    # the eight "forced-1.0" literature rules (mmt4,p1c4,s1,s6,r3,r4,r5,c2) are constants of the C1 space (2026-07-21)
lean HammingOptimalMatching.lean  # C1 is THE unique Hamming-cost-minimizing comp/rev matching (Radisic 2026, re-derived in-repo; kernel-only decide) (2026-07-26)
```

**Hardware requirements (measured, 2026-08-07).** Kernel evaluation trades compiler trust for
time and memory, and the memory is the binding constraint: **a host with ~10 GB of free RAM
verifies every file; 16 GB is comfortable; an 8 GB host cannot verify `Automorphism.lean`, and
verifies `KingWen.lean` only if nearly all of its memory is free** (measured 2026-12-24 under a memory cap with swap off: `KingWen.lean` completed under 7,300 MiB and was killed under 7,200 MiB; `Automorphism.lean` completed under 9,216 MiB and was killed under 8,500 MiB. 8 GB is 7,629 MiB, so `KingWen.lean` fits an 8 GB host only when little else holds memory, and `Automorphism.lean` does not fit. The peak-RSS column below is what a run reached on a larger host, not the least memory that works. Script and log: [reports/evidence/lean_memory/](../reports/evidence/lean_memory/README.md). The heaviest single `decide +kernel` obligation of `Automorphism.lean` exceeds an 8 GB host's
capacity — no flag changes this; the kernel allocates what the term it is checking needs).
Measured per-file cost — wall clock and peak resident set of a single `lean <File>.lean`, on a
16-core / 31 GB Azure VM, Lean 4.31.0 pinned via `./lean-toolchain` (the
`TrigramTheorems` and `SymmetryCompleteness` rows re-measured 2026-08-07 on their kernel-only
revisions, on an 8-core / 16 GB VM — same toolchain; RSS is machine-independent
to first order, and two identical single-obligation workloads re-measured on the 8-core host
reproduced their 16-core figures to within 0.03 GB):

| file | wall | peak RSS |
|---|---|---|
| `Automorphism.lean` | ~4 min | 9.6 GB |
| `KingWen.lean` | ~1 min 54 s | 8.04 GB (was 7.9; re-measured 2026-08-21 — see note below) |
| `C3Decomposition.lean` | ~1 min 13 s | 4.70 GB (was 4.5; 2026-08-21) |
| `TrigramTheorems.lean` | ~1 min 55 s | 4.79 GB (was 4.4; 2026-08-21) |
| `PruneGInvariance.lean` | ~1 min 24 s | 4.13 GB (was 3.9; 2026-08-21) |
| `SatEncodingFidelity.lean` | **0.85 s** (was "~7 s"; measured 0.85 / 0.70 / 0.80 s on three fresh hosts, 2026-09-10) | 0.55 GB |
| `SymmetryCompleteness.lean` | ~22 s | 2.8 GB |
| `C1RuleConstants.lean` | ~1 s | 0.7 GB |
| the other six: `PartitionInvariance`, `HammingOptimalMatching`, `PruneExactness`, `PruneSafety`, `RecordConvention` (<1 s, <0.6 GB each) and `CompilerCorrectness.lean` (~2.4 s, 0.76 GB = 757,468 kB, measured 2026-09-10 on a 16-core host; 4.97 s / 0.67 GB re-measured 2026-09-21 on the 2-core orchestrator — entered 2026-10-23: the table listed fourteen modules after the fifteenth joined the suite, Codex gpt-6-astra F09-H05#4) | <2.5 s each | <0.8 GB each |
| `PruneReprFC.lean` | ~1.5 s | 0.49 GB |

⚠ **[CORRECTED 2026-09-24 (Q-753) — four peak-RSS cells above still carried the figures that the
2026-08-21 revision noted near the top of this file had already replaced, so the table told a reader
to provision to numbers that same note says can OOM a host. They now carry the 2026-08-21
re-measurement (128-core VM, `/usr/bin/time -v`, one module at a time, same pinned
toolchain); the wall-clock column is still the 16-core baseline. Provision headroom above these, not to them. Adjudicated by Fable (Codex V3A-076#5).]**

(The `PruneReprFC.lean` row was measured 2026-08-15 on the 2-core
orchestrator VM, Lean 4.31.0, not the 16-core host of the other rows —
wall clock is therefore an upper bound relative to the table's baseline; peak
RSS is machine-independent to first order, same as the rest of the table.
That host caps virtual memory at 4 GB, below Lean's default thread-stack
reservation, so the measurement used `lean -j 1 --tstack=65536`; on an
unrestricted host plain `lean PruneReprFC.lean` is the normal invocation.)

**The headline guidance is unchanged by the 2026-08-07 tranche-2 migration** — this was
confirmed against measurement, not assumed: the two files that migrated peak at ~4.4 GB and
~2.8 GB, both well under `Automorphism.lean`'s ~9.6 GB, so the suite's ceiling, the ~10 GB
free-RAM requirement, and the 8 GB exclusions are exactly what they were before the migration.
(Before 2026-08-07 those two files cost ~9 s / 1.4 GB and <1 s / <0.6 GB respectively on their
`native_decide` trust base — the table rows above are the price of removing their compiler
trust, deliberately paid where it stays under the pre-existing ceiling.)

Files verify independently (no imports between them), so partial verification on a small host is
sound: skip the files your RAM cannot hold and every other file's result stands on its own. Wall
time scales with single-core speed; peak RSS is machine-independent to first order. Nothing here
is tunable — the figures are what kernel evaluation of these terms costs.

**The prune-exactness proof layer (vendored into this tree 2026-08-01).** Three Lean files
originating on the `v4-canonical` branch (they concern the v4 compiler / f1c5 layer) are now
**included here** so the artifact is self-auditable — each is standalone core Lean 4 (zero imports,
zero `sorry`/`axiom`/`admit`) and checks with `lean <file>` like the others:

- `PruneExactness.lean` — f1c5 model-level exactness. `capping_exact` (dead-state pruning is
  exact), `no_live_lumping` + `cap_never_merges_live` (the FH-1 §2 no-further-collapse
  companion), the `OrbitTransfer` section (`orbit_transfer_exact`, `orbit_stabilizer_mult`,
  `stabilizer_weighted_mass` — the orbit-DP transfer and prefix-stabilizer bookkeeping behind
  TR-11 §2/§10(vi)), and the C3 G-channel capping-soundness theorems (`g_prune_sound`,
  `g_prune_exact`).
- `PruneGInvariance.lean` — G-invariance of the prune predicate. Kernel-only since 2026-08-07:
  the Hamming-isometry leg (`applyPerm_isometry`) is an instantiation of §0b's structural proof
  that any coordinate permutation is a Hamming isometry (classical content, credited as such),
  not an enumeration; see the trust-base note above.
- `RecordConvention.lean` — record/orientation convention lemmas.

## PruneReprFC.lean (2026-08-15): SOLVE_REPR_FC prune safety — the repr(k) forward-checked DFS

Machine-checks, at the model level, the correctness comment of the `SOLVE_REPR_FC`
forward-checked repr(k) DFS (task #20 option C, public tag `v4-repr-fc-legc-20260813` =
`5f473242` — the feature is NOT on main, re-checked 2026-10-02; solve.c `orb_recanon_dfs_fc` /
`orb_fc_build` / the epoch-tagged memo table): the exact-consumption forward check
(prune A) and the leaf-free-state memoization (prune C) remove only subtrees
containing NO leaves at all — leaf = slot-np node reached through the budget edges,
valid or not — hence cannot change which valid leaf the first-found DFS returns,
hence preserve repr(k) bit-identically (SOLVE_REPR_FC=0/1 agree). Core Lean 4 only,
standalone file, zero `sorry`, kernel-only (`#print axioms` on all headline theorems
⊆ `[propext, Classical.choice, Quot.sound]`, printed on every build by the in-file
directives). Verified statements:

| Theorem | Statement |
|---|---|
| `leavesPr_eq` (strong form) + `prune_first_leaf_exact` (headline) | The general reusable lemma: for a DFS over a finitely-branching depth-indexed tree in fixed child order, a prune firing only on provably leaf-free subtrees leaves the ENTIRE ordered leaf stream unchanged — a fortiori the first leaf satisfying any predicate |
| `dfs_eq_find?` | Operational = denotational: the first-found early-exit DFS returns exactly `find?` over the ordered leaf stream |
| `fcCheck_leaf_free` | Prune A is leaf-free-SOUND: in the budgeted model, budget outside [suffix-min, suffix-max] of per-edge class-consumption bounds + the exact-consumption sum guard ⇒ the subtree has no leaf at all (feasibility would force cost = budget pointwise, the F-53-style le+eqsum⇒eq collapse); the suffix tables are DERIVED from per-edge bounds by orb_fc_build's own recurrence (`acc`, via `costs_bounded`/`costs_sum`), not assumed wholesale |
| `dfsM_spec` / `dfsM_eq_unpruned` | Prune C is sound given the above: the memo-threaded first-found DFS (probe before descend; insert only on zero-leaf subtree completion; any leaf-free-sound prune A inside) returns exactly the unpruned first valid leaf from any all-claims-true memo, preserves that invariant, and counts unpruned leaves exactly when nothing is found |
| `leaves_nil_congr` | The projection leg: leaf-freeness transfers between states with equal memo keys when the tree structure factors through the key projection — why a (slot, tail, budget) key is sound for states differing only in the placed sequence |
| `epochMemo` + `etBump_claims_empty` (and `listMemo`) | The memo contract is inhabited by an epoch-tagged bucket table under EVERY collision/placement policy (overwrite or drop — "costs time, never correctness"), and a bumped epoch claims nothing when stored tags are bounded by the old epoch — stale positives cannot resurrect (solve.c's uint32 wrap-clear restores the bound; bridge B9) |
| `fc_memo_first_leaf_exact` | THE CONCLUSION: FC-check + memo composed over the budgeted tree return exactly the unpruned search's leaf, for every key, budget, and leaf test — with RecordConvention.lean §3 (B6) this is "repr(k) preserved bit-identically" |
| `liftSpend_proj` | Witness: the path-blind spend shape (transition arithmetic reads only slot + tail, the placed sequence is payload — the solve.c shape) discharges the projection hypothesis with nothing assumed about paths |
| §5 counterexample suite | THE COMPOSITION HAZARD IS REAL (the C comment's CAUTION, machine-checked): a concrete cd-style prune is answer-sound alone (`find?`-equal, streams differ) yet NOT leaf-free-sound, and composed with the memo it poisons an entry and the search returns `none` where the unpruned answer exists — hypothesis hA is load-bearing, and "no leaf reached" must mean "leaf-free" |

**Scope — read this before citing (model-level result).** What is machine-proven is
the abstract statement about the model DFS. The connection to the shipped binary
runs through stated bridge facts B8–B11 (DFS-shape faithfulness, memo-table
contract incl. `orb_fc_pack` injectivity and the wrap clear, FC-table faithfulness
and the reachable-state budget-sum invariant, top-level call correspondence) —
explicit modeling assumptions, NOT machine-checked, carried by prose + code review
+ the runtime gates (`--orbit-selftest` against the brute-force `orb_brute_repr`, on the tag;
the two-pass SOLVE_REPR_FC=0/1 byte-identity A/B, runnable on the tag's binary; its in-process form, `c996a42b`, is on no public ref). The per-edge bound/sum facts about
orb_fc_build's tables are explicit HYPOTHESES of the theorems (`hb`, `hκ`; named in the file header), in the PruneExactness demands/remaining
discipline. The budget-sum fact is not a hypothesis: the model predicate `fcCheck` conjoins the guard `sumv budget = κ·n`, so the theorems hold for every budget;
that solve.c's check agrees with it on reachable states is carried outside Lean (bridge B10). Nothing here proves solve.c correct; the lex-min reading of the
returned leaf is RecordConvention.lean's `dfsFirst_min` (B6), composed in prose.

**Related formal work:** [Radisic 2026](../documentation/CITATIONS.md#radisic2026) (arXiv:2601.07175) independently formalized King Wen pairing
optimality in Lean 4 + Mathlib (K₄-equivariant matching; different object from the constraint-system
symmetry group verified here). His artifact was independently rebuilt and audited by this project, and
the optimality theorem is now also machine-checked in-repo — see
§"HammingOptimalMatching.lean" below and CITATIONS.md.

## Tier 2 (2026-07-03): structured sequence-level proofs
`wrap_parity_general` — the wrap-parity theorem verified for EVERY C4+C5 sequence of 6-bit values by
structural induction (telescoping transition-parity lemma + sum-parity/odd-count machinery), not by
finite enumeration. Supporting lemmas: `transitions_sum_parity`, `sum_parity_odd_count`,
`odd_count_partition`, bounded pointwise facts by kernel `decide`. This upgrades the formal core from
"finite facts checked" to "sequence-level theorem proven" for the wrap-parity result; the 15-alternation
general theorem is the next tier-2 target (ingredients present: within-pair evenness, the C5 odd-count,
the parity identity).

## Tier 2b (2026-07-03): the general 15-alternation theorem
`alternations_15_general` — every C1+C5 sequence of 64 six-bit values has EXACTLY 15 parity-class
alternations, machine-checked by structural proof (transitions-as-range-map bridge lemma; index-parity
split via a kernel-decided permutation of range 63; within-pair evenness from C1; the C5 odd-transition
count). Both sequence-level theorems of the project (wrap parity + 15 alternations) are now
kernel-verified for ALL valid sequences, completing the Lean tier-2 program.

## switches_30_general (2026-07-04)
Third sequence-level theorem: every C1+C5-valid ordering's transition-parity string switches exactly 30
times. Kernel-checked corollary of `alternations_15_general` + the within-pair-even lemma; discovered as
a pre-registered F4' population functional that measured CONSTANT before being proved ([reports/TR6](../reports/TR6_PARITY_SKELETON.md),
v1.3-v1.4).

## Automorphism.lean (2026-07-05): the sequence-level symmetry layer
Formalizes the [SYMMETRY_SEARCH.md](../documentation/SYMMETRY_SEARCH.md) theorem and its 2026-07-03
free-action corollary end-to-end — from the finite centralizer facts to the divisibility of the
solution count. Core Lean 4 only, standalone file, structural proofs over ALL orderings; since
2026-07-31 the file carries **zero** `native_decide` — the finite group facts are kernel `decide`
and the composition law is proved structurally (§3a; see the trust-base note above). Verified
statements:

| Theorem | Statement |
|---|---|
| `c1ok_mapP` … `c4ok_mapP`, `transitions_mapP`, `c3x64_mapP`, `validC15_mapP` | **Invariance**: every σ in the 48-element centralizer of bit-reversal maps every valid C1–C5 ordering (any permutation of the 64 hexagrams, not just King Wen) to a valid C1–C5 ordering; the transition list and the C3 sum are exactly preserved |
| `pairKey_mapP` | **Compatibility**: canonicalization commutes with the action — pairKey(σ·l) = σ·pairKey(l) (record-level action = relabel pair keys) |
| `act_rho_solrec`, `act_fix_id_or_rho` | **Kernel + freeness**: bit-reversal acts trivially on every solution record; any element of G₄₈ fixing ANY solution record is the identity or bit-reversal — so the record-level S₄ (order 24) acts freely ("every solution has exactly 23 twins", now for all solutions) |
| `twenty_four_dvd_count` | **Orbit partition** (generic engine): for any G-invariant constraint predicate containing C1, every duplicate-free complete listing of the record-level solution set has length divisible by 24 |
| `twenty_four_dvd_solution_count` | **The corollary**: 24 ∣ number of canonical C1–C5 solution records — the theorem behind the DIV-24 integrity gate on exact counts — at the record level; the gate on the published sequence counts rests on the paper-proved order-48 action |
| `twenty_four_dvd_c1c2c4_count`, `twenty_four_dvd_c1c2c4c5_count` | The same divisibility for the exact-count constraint systems C1∩C2∩C4 and C1∩C2∩C4∩C5 (record level; see the file's scope note on record-level vs orientation-resolved counts) |
| `kw_solution_record` | Sanity witness: King Wen's canonical record is a solution record (the count is a positive multiple of 24) |

The count statement is exact-matching by construction: `SolRec Q r` says r = pairKey(l) for some
permutation l of the 64 hexagrams with Q(l), the same record-level object (pair-sequences after
orientation dedup) counted by the enumeration pipeline and `twins_24_records`.

## Tier 3 (2026-07-11): PartitionInvariance.lean — model-level merge/partition invariance

Formalizes the mathematical core of
[PARTITION_INVARIANCE.md](../documentation/PARTITION_INVARIANCE.md): the canonical merge modeled as
`dedupKeyFirst ∘ sortLe` (sort by the two-tier comparator, keep the first record of each canonical
class) under the four `MergeOrder` hypotheses. Core Lean 4 only, standalone file, zero `sorry`;
kernel-only end to end since 2026-08-07 — the §12 sanity witnesses are `decide +kernel` (migrated
from `native_decide`) and the theorems are structural. (The migration changed less than it
appears to: §12's former `native_decide` uses were all anonymous `example`s, which never enter
the environment, so the file's exported theorem surface was kernel-only at every earlier
revision as well.) Verified
statements:

| Theorem | Statement |
|---|---|
| `merge_perm` (T1) | The merge is a function of the input multiset: shard/readdir order and choice of (correct) sort algorithm are irrelevant |
| `merge_spec` (T2) | The output is sorted, one record per canonical class, each retained record the byte-least member of its class, every input class represented — SOLUTIONS_FORMAT.md's dedup semantics as a theorem |
| `partition_invariance` (T3) + `cross_depth_invariance` | ANY two partitions of a duplicate-free solution listing into cells merge identically — including take-d prefix cells at any two depths (the cross-depth exhaustion conjecture of PARTITION_INVARIANCE.md §4, at the model level) |
| `merge_map_merge_flatten` (T4 family) | Dedup placement irrelevance: pre-merging every shard (or, by `merge_merge_append` / `merge_append_merge` / `merge_both`, either or both blocks) before the final merge leaves the output unchanged; the any-interior-node-of-any-merge-tree form follows by iterating these with `merge_append_congr` and is not stated as one theorem |
| `grouping_invariance` (T5) | The same per-cell shard family, regrouped/reordered into invocations arbitrarily, merges identically (the empirically-validated 1-invocation-vs-56-invocations headline) |
| `dedupAdjacent_eq` | Code-faithfulness bridge: the pipeline's collapse-adjacent-equal-key-runs pass equals `dedupKeyFirst` on sorted input |
| `recMergeOrder` | The real comparator/key pair (two-tier `compare_solutions` order, `& 0xFC` mask) satisfies all four `MergeOrder` hypotheses |

**Scope — read this before citing (model-level result).** What is machine-proven is the abstract
merge MODEL: order-, partition-, grouping-, and hierarchy-invariance of `dedupKeyFirst ∘ sortLe`.
The connection between that model and the actual C enumerator (`solve.c`) runs through four stated
bridge facts B1–B4 (per-cell exhaustive completeness, shard union semantics, min-selection at every
dedup site, serialization determinism) — explicit modeling assumptions, cited in the file header by
function name, that are **NOT themselves machine-checked**. Nothing here proves the C pipeline or
`solve.c` correct. The end-to-end evidence for the pipeline remains the empirical cross-hardware /
cross-mode / cross-depth sha-reproduction record (PARTITION_INVARIANCE.md §5a); this file and that
record are complements, not substitutes.

## TrigramTheorems.lean (2026-07-11): trigram-level structure

Formalizes the trigram layer of the constraint system — prose companion with the full scope and
attribution discussion in [TRIGRAM_STRUCTURE.md](../documentation/TRIGRAM_STRUCTURE.md) (**read its
scope notes before citing anything below**, in particular the distinction from
[Hershock 1991](../documentation/CITATIONS.md#hershock1991)'s hexagram-set group). Core Lean 4 only,
standalone file, zero `sorry`; every statement was verified numerically in Python before drafting
(`python3 solve.py --trigram-verify` re-runs the two-language check). **Kernel-only end to end
since 2026-08-07** — finite facts use kernel `decide`/`decide +kernel`, zero `native_decide`
anywhere in the file (see the trust-base note above and the file header for the migration
history); the TG-2 sequence-level theorems are structural proofs over EVERY valid ordering.
**TG-2 trust-base note (updated 2026-07-27; original disclosure 2026-07-26):** the finite
`pairdist_count_0..6` lemmas, the three TG-1 counts, and `selfcomp_pair_count` are now kernel
`decide` (migrated from `native_decide`), so the TG-2 leads `boundary_budget_general` /
`ninth_six_trigram` / `single_line_carry` — and `within_multiset_general` — are **kernel-only**
(`#print axioms` = `[propext, Classical.choice, Quot.sound]`, Lean's standard axioms — the
`native_decide` compiler-trust axiom is gone): all four of the suite's sequence-level theorem
families now share the kernel-only trust base. The TG-3/TG-4/TG-5 finite subgroup facts and the
§6 sanity instances (§4a–§6)
remained `native_decide` until 2026-08-07, when they migrated to `decide +kernel` and the one
obligation too heavy for enumeration (`blockPreserving_iff_blockwise`) was reproved structurally
— the whole file is now kernel-only (third-tranche note above).
Verified statements, by family:

| Family | Theorems | One-line honest scope |
|---|---|---|
| **TG-1** trigram factorization | `rev6_trigram_factor`, `comp6_trigram_componentwise`, `ham_trigram_split`, `symmetric_iff_trigram`, `pure_hexagrams_explicit`, `pure_pairs_explicit`, … | Classical facts, formalized ([Goldenberg 1975](../documentation/CITATIONS.md#goldenberg1975) ambient; pure-pair placement Lai Zhide / Wu Deng) — nothing claimed as a discovery; the contribution is the machine-checked lemma layer (the three TG-1 counts — `symmetric_count_8`, `antisymmetric_count_8`, `pure_hexagrams_explicit` — are kernel `decide` since 2026-07-27, migrated from `native_decide`; the 2026-07-26 label correction is thereby resolved in the strong direction) |
| **TG-2** forced boundary budget | `within_multiset_general`, **`boundary_budget_general`** (lead), `ninth_six_trigram`, `single_line_carry`, `c2_trigram_reading`, `pangtong_successor`, `flanking_exclusion` | The project's fourth sequence-level theorem: in EVERY C1+C5-valid ordering the 31 between-pair distances form exactly {1:2, 2:8, 3:13, 4:7, 6:1} — so the "9th six" ([McKenna & McKenna 1975](../documentation/CITATIONS.md#mckenna-mckenna1975)'s observation, credited) is forced, exactly once, in every valid ordering |
| **TG-3** trigram-compatible symmetry subgroup | `G12_length`, `G6_length`, `G12_decomposition_covers`/`_nodup`, `mirrorDouble_hom`/`_inj`, `blockPreserving_iff_blockwise`, `uChange_mapP`, `lChange_mapP`, `trigram_functional_not_orbit_invariant` | About the TR-5 **line-position** constraint-symmetry group G₄₈ ONLY (exactly 12 of 48 respect the trigram bipartition, ≅ S₃ × C₂; order 6 at record level) — a different group and object from Hershock 1991's complement/reverse/trigram-swap group on the hexagram set; see TRIGRAM_STRUCTURE.md §"What TG-3 is not" |
| **TG-4** nuclear naturality | `nuc_comm_rev`, `nuc_comm_comp`, `nuc_partner_descent`, `nuc_image_16`, `nuc_nuc_image_terminal`, `nuc_terminal_closed` | Presumably classical/implicit facts (the 64→16→4 chain is commentary-tradition), formalized to certify the nuclear-battery substrate; no discovery claimed, corrections invited |
| **TG-5** vacuity guards | `trigram_balance_invariant`, `pure_pairslot_couple`, `pure_pairslot_count` | Guards, not results: trigram balance holds in ANY permutation (so it says nothing about King Wen), and pure-hexagram adjacency is forced by C1, not a design choice |

## The C1∩C4 null G-law (2026-07-24): `C3Decomposition.lean`, section "the C1∩C4 null G-law"

The exact finite probability law of the couple slot-distance sum G = `c3slot` under the C1∩C4
null (all 31! orderings of the 31 free pair-slots, slot 0 pinned by C4; orientations are
irrelevant by `slot_orientation_free`), machine-checked by the Lean **kernel** at the DP-law layer (the bridge from the DP to a count over the 31! pair-orders is kernel-proved at toy sizes only — see the 2026-08-30 note above) —
`decide +kernel` only, **no `native_decide` anywhere in the section**, so nothing here trusts
the compiler. The 31-layer DP (the same recurrence as `verify.py --check-null-g`) is restated
over Nat-histograms and evaluated inside the kernel. Verified statements:

| Theorem | Statement |
|---|---|
| `nullHist_matches_brute_2_1_5` / `_2_3_7` / `_3_1_7` | The generic DP recurrence equals brute-force enumeration over ALL orderings of distinct pair tokens at small sizes (120 / 5040 / 5040 orderings enumerated in-kernel) — the recurrence itself is validated, not assumed |
| `null_law` | The 12-couple/7-self/31-slot histogram equals an explicit 217-bin literal: the entire law, bin by bin |
| `null_terminal_closed`, `null_total` | The DP terminates with every couple closed and total mass exactly 31! |
| `null_support_below_12`, `null_support_min`, `null_support_max`, `null_support_bins`, `null_support_contiguous` | Support exactly [12, 228], contiguous, with closed-form endpoint counts 19!·2¹² and (12!)²·2¹²·7! |
| `null_mean_128`, `null_c3_mean_1040` | E[G] = 128 exactly, hence E[C3] = 16 + 8·128 = 1040 via `c3_slot_decomposition` |
| `sum_absdiff_31`, `null_mean_linearity` | DP-free cross-check: the linearity closed form 12·E\|i−j\| = 12·(9920/930) = 128 |
| `null_mass_le_95`, `null_p_le_95`, `null_p_le_95_lowest_terms` | P(G ≤ 95) = 641983711307479/7919632354008375 exactly (≈ 8.106231%), in lowest terms, with the ≤95 mass as an exact integer — 95 is King Wen's own slot-distance sum (`kw_slot_sum_95`) |

**Scope / trust note.** What is kernel-checked is the law of the DP-defined distribution and its
agreement with brute-force enumeration at small parameters. **Two** steps sit outside the kernel,
not one — the second was omitted from this note until 2026-08-30:
(i) the **modeling** step — reading the C1∩C4 null as "uniform over the 31! free pair-orders" — is
stated in the file header and is the same reading `verify.py --check-null-g` implements
with the same recurrence (same (o, c) state, weights and G increments; not an independent phrasing); and
(ii) the **semantic** step at production size — that bin g of `NullHist` counts exactly the
pair-orders whose slot-distance sum is g. That equivalence is kernel-proved only at (2,1,5),
(2,3,7) and (3,1,7) by `nullHist_matches_brute_*`; at 12 couples / 31 slots it is carried by the
validated recurrence plus the DP-free arithmetic of the mean identity (`sum_absdiff_31` / `null_mean_linearity`; the linearity step is prose) and
the closed-form endpoint counts, not by a theorem. Every figure in the table above is therefore
exact **about the DP-defined law**; reading them as statements about the 31! orderings uses both
steps. A generic `nullHist = bruteHist` proof is queued as Lean backlog and would retire (ii). This is the C1∩C4 null ONLY — no C2, no C5, no budget truncation; it is not
comparable like-for-like to ceiling-tie shares measured over C2/C5-conditioned enumerated
populations (same scope warning `verify.py` prints).

## HammingOptimalMatching.lean (2026-07-26): C1 is THE unique optimal comp/rev matching

The first-principles optimality of the C1 pairing — previously resting on an external unrefereed
preprint ([Radisic 2026](../documentation/CITATIONS.md#radisic2026), arXiv:2601.07175) — is now
machine-checked **in-repo**. The mathematical result is Radisic's; this file is an independent
re-derivation in this repo's own encoding (core Lean 4, no mathlib, standalone file, the same
`partner` definition as `KingWen.lean` / solve.c's KW-derived pair table (`init_pairs`, solve.c:1711-1717) and inline partner check (:44283-44286)), written after his proof was read
and his artifact independently rebuilt. Verified statements:

| Theorem | Statement |
|---|---|
| `partner_is_unique_minimum` (MAIN) | Every pairing of the 64 hexagrams in which each hexagram goes to its complement or reversal (never itself) has total endpoint Hamming cost ≥ 240 (= 2 × 120 per-pair), and any pairing attaining 240 equals `partner` at every hexagram — the C1 rule is THE unique Hamming-cost-minimizing comp/rev matching |
| `partner_involution`, `partner_cost_240`, `comp_only_cost_384` | The optimum is a genuine fixed-point-free involution attaining 240; the complement-only matching costs 384 (= 2 × 192) |
| `kw_realizes_partner` | King Wen realizes exactly this matching: all 32 pairs satisfy KW[2k+1] = partner(KW[2k]), within-pair distances summing to the optimal 120 |
| `full_k4_can_do_192` | SCOPE GUARD: over the full Klein group the bound fails — an explicit involution using comp∘rev achieves 192 endpoint (= 2 × 96 < 2 × 120). The optimality claim is comp/rev-scoped, exactly as SPECIFICATION.md states it |

**Trust base: kernel-only.** Every finite fact in this file is proved by plain `decide` — **no
`native_decide` anywhere**; `#print axioms` on all five headline theorems reports `[propext]` only.
This is a strictly smaller trusted base than Radisic's own artifact (whose weight-conservation /
robustness layers use `native_decide`) and than most files in this directory.

**Independent verification record for Radisic's original artifact (2026-07-26).** Before this
adaptation was written, Radisic's Lean 4 + Mathlib source (the arXiv ancillary files of
2601.07175v3) was rebuilt from source on a clean Ubuntu 24.04 VM: pinned toolchain
`leanprover/lean4:v4.30.0-rc2`, mathlib pinned by `lake-manifest.json` (rev `5450b53e…`);
`lake build` exits 0 with zero warnings on all 13 `IChing/*` modules; zero `sorry`/`admit` and zero
axiom declarations in the source; `#print axioms` on his 13 main theorems reports the standard
`[propext, Classical.choice, Quot.sound]` plus, for the weight-conservation/robustness layers only,
the expected `native_decide` axioms (compiler-trusting). Two findings from the audit, for the
record: (i) the ancillary is missing `IChing/MultiOrthantManifold.lean`, which the root
`IChing.lean` imports — the lakefile's `.submodules` glob excludes the root module so `lake build`
is unaffected, but the root file itself does not elaborate; (ii) his repo-facing uniqueness theorem
(`reversePriority_unique`) is rule-level, with the matching-level cost-uniqueness assembled in the
paper's prose from his per-element lemmas (`priorityPartner_minimizes_distance`,
`weight_three_rev_beats_cr`, …) — `HammingOptimalMatching.lean` closes that assembly formally
(`partner_is_unique_minimum` quantifies over ALL comp/rev pairings). Neither finding affects the
correctness of his result; both are documented so the claim's provenance is exact.

## The equivariance ceiling (2026-07-26): KingWen.lean, section "THE EQUIVARIANCE CEILING"

The "agnostic generator" corollary of the symmetry theorem, machine-checked: any generator whose
scoring/decision function is built purely from G-invariant bit-structural primitives (Hamming
distance, popcount, complement, reversal, the distinguished values 0/63, slot indices, and
aggregates thereof) and whose output law is a function of that score — the theorem's hypothesis,
`mass (score r)`; a selector that breaks score ties by enumeration order is not covered (scoped
2026-10-17, CX-35T-G) — induces an output distribution taking equal values on King Wen's record and
each of its 23 record-level twins — so the best such a generator can do is spread mass uniformly
over KW's 24-element record orbit, never concentrate it on KW alone. Masses are unnormalized Nat
weights (clear denominators of any generator with rational output probabilities; irrational output
probabilities are outside the theorems as stated — `KingWen.lean` § Formalization note — and are covered only by the equal-orbit-mass argument in prose); `total` is the scaled total mass. Verified statements:

| Theorem | Statement |
|---|---|
| `mass_of_invariant_score` | Fully general (any action, any score, any mass): a mass assignment factoring through a G-invariant score is itself G-invariant — the "invariant vocabulary ⇒ equivariant generator" step; **axiom-free** |
| `mass_const_on_kwOrbit` | Under an orbit-invariant score, every record in KW's orbit receives the same mass as KW's record — equal probability on KW and each of its 23 twins |
| `kwOrbit_mass_eq` | Orbit-mass identity: the orbit's total mass is EXACTLY 24 × the mass on KW's record |
| `equivariance_ceiling` | THE CEILING: `24 * mass(KW-record) ≤ total`, i.e. P(KW-record) ≤ 1/24 — concentration on KW's singleton is impossible |
| `no_unique_kw_concentration` | Corollary: a G-invariantly-scored generator putting ALL its mass on KW's record has total mass zero |
| `kwOrbit_length`, `kwOrbit_nodup`, `kw_record_mem_kwOrbit` | The orbit has exactly 24 pairwise-distinct records (length REUSES `twins_24_records` verbatim — the ceiling is a genuine corollary of the existing free-action finite component, not a re-proof) and contains KW's own record |
| `popcount_profile_const_on_kw_images` | Inhabitation witness: a real record-level invariant-primitive score (per-slot pair-popcount profile) satisfies the invariance hypothesis exactly — kernel-checked (`decide +kernel`, no compiler trust) |

**Trust base (`#print axioms`; updated 2026-07-27, previously recorded 2026-07-26).**
`mass_of_invariant_score`: no axioms. Structural lemmas (`nodup_eraseDups`, `sum_map_const`,
`mass_const_on_kwOrbit`): `[propext, Quot.sound]` — kernel-only.
`popcount_profile_const_on_kw_images`: `[propext]` — kernel-only. Since the 2026-07-27
K-migration, `twins_24_records` and `kw_valid` are themselves kernel `decide`, so the ENTIRE
ceiling chain (`kwOrbit_length`, `kwOrbit_mass_eq`, `equivariance_ceiling`,
`no_unique_kw_concentration`, `kw_record_mem_kwOrbit`) is **kernel-only** — the compiler-trusting
finite component this chain previously inherited no longer exists.

**Scope.** This is a statement about generators whose decision functions factor through
G-invariant scores at the record level — the hypothesis `hconst` is G-invariance instantiated at
KW's orbit. It does not (and cannot) rule out generators using non-G-invariant vocabulary:
lexicographic/numeric label conventions or KW-derived constants break the ceiling by
construction, which is precisely the point — unique-KW output requires smuggled labels or
KW-specific data.

**Novelty status.** The mathematical content is the standard invariance/orbit argument — an
output law that is a function of a G-invariant score is constant on each orbit (the theorems'
hypothesis `mass (score r)`; an invariant score alone, with a tie-break by enumeration order, is
not covered — scoped 2026-10-23, Codex gpt-6-astra FV-G4-C4#4, the sibling CX-35T-G scoped above;
this read "an invariant score induces an output distribution constant on each orbit"), so no such
generator can concentrate on a single orbit element (P ≤ 1/|orbit|). This is Curie's principle (1894), worked
out explicitly in the equivariant-model symmetry-breaking literature — e.g. Smidt et al.,
*Phys. Rev. Research* 3, L012002 (2021); "Symmetry Breaking and Equivariant Neural Networks"
(arXiv:2312.09016); "Improving Equivariant Networks with Probabilistic Symmetry Breaking"
(arXiv:2503.21985) — with the Burnside/orbit machinery already cited in CITATIONS.md. No novelty
is claimed for the argument. What is possibly new, to our knowledge, is only its instantiation
for the King Wen constraint-symmetry group at the record level (the 1/24 constant riding on
`twins_24_records`) and the machine-checked formalization. Corrections welcome — see
CITATIONS.md.

## The complement Z₂ symmetry (2026-07-26): KingWen.lean final section

The corrected replacement for the retracted "Theorem 6 (forced orientation)" (see
[CLAIMS_DECIDED.md](../documentation/CLAIMS_DECIDED.md)'s corrections ledger and
[SPECIFICATION.md](../documentation/SPECIFICATION.md) §Theorems): global complementation
comp : x ↦ x ⊕ 63, applied to every hexagram of a sequence, is an **exact symmetry of
C1 ∩ C2 ∩ C3 ∩ C5**, and an involution; only the **oriented** form of C4 breaks it. In particular
comp∘KW opens (0, 63) — the reversed orientation — and satisfies C1, C5 (hence C2), and C3 with
the sum at exactly 776: the opening orientation is a free Z₂ of the pair-only system, fixed in C4
by definition — our convention, not a classical attestation: the *Xugua* attests that the
{Heaven, Earth} pair opens, not the order within it (narrowed 2026-09-01,
[SPECIFICATION.md](../documentation/SPECIFICATION.md) §Constraints) — and not by mathematics.

⚠ **[CORRECTED 2026-09-01 — the sentence above previously offered the *Xugua*'s opening as a classical
attestation of the within-pair order as well. It does not attest it: 有天地，然後萬物生焉 sequences
*the pair* before the myriad things, and 天地 is a compound, not an ordering of one over the other.
What the classical record does attest is C1, the pairing rule — 孔穎達《周易正義·序卦傳疏》,
二二相耦，非覆即變. C4's *pair choice* is unaffected and remains classically attested; only the
orientation epithet is withdrawn — no Lean statement, proof, axiom set, or trust base changes, and
`c4ok_breaks_under_comp` and `orientation_not_forced` say exactly what they said before. Narrowed in
[METHODS.md](../reports/METHODS.md) §"Constraint set" on 2026-08-30. The same wording survives in a
source comment in `KingWen.lean`'s retracted-Theorem-6 note, which is outside this pass's file scope
and is corrected on its own track.]**

Verified
statements:

| Theorem | Statement |
|---|---|
| `c1ok_compSeq` | comp preserves C1 exactly (partner commutes with complement — `partner_comp_comm63`) |
| `c5ok_compSeq` (via `transitions_compSeq`) | comp preserves the transition-distance list, hence C5 and its C2 clauses exactly (Hamming isometry) |
| `c3x64_compSeq`, `c3ok_compSeq` | comp preserves the x64 complement-distance sum exactly (each term is max/min-symmetric in its two position lookups) |
| `comp_symmetry_c1_c2_c3_c5` | THE SYMMETRY: for every 64-element 6-bit sequence, comp∘l satisfies each of C1/C5/C3 iff l does |
| `c4ok_breaks_under_comp` | The one break: any sequence opening at 63 opens at 0 after comp — oriented C4 is what excludes comp, and nothing else is |
| `compSeq_involution` | comp∘comp = id on bounded sequences: a genuine Z₂ action, exchanging the two opening orientations bijectively on the C1∩C2∩C3∩C5 solution set |
| `orientation_not_forced` | The corollary at King Wen: comp∘KW opens (0, 63), satisfies C1/C5/C3 with C3 = 776 exactly, fails oriented C4 — the retracted claim's counterexample, machine-checked |
| `kw_valid_kernel`, `kw_c3_776_kernel` | Kernel-decide re-statements of `kw_valid` / `kw_c3_exactly_776`, so the corollary is kernel-only end to end |

**Trust base (`#print axioms`, recorded 2026-07-26): kernel-only throughout — no
`native_decide`.** `comp_symmetry_c1_c2_c3_c5`, `orientation_not_forced`, `c1ok_compSeq`,
`c3x64_compSeq`, `c4ok_breaks_under_comp`: `[propext, Quot.sound]`. `c5ok_compSeq`,
`compSeq_involution`, `kw_valid_kernel`, `kw_c3_776_kernel`: `[propext]`. The finite lemmas are
plain `decide` (64- and 4096-case) and the KW instances `decide +kernel`; the sequence-level
lemmas are structural inductions. This section adds nothing to the file's trusted base.

## SuperspaceDivisibility.lean (2026-11-20): 2^21 · 3 divides the superspace counts, and 2^14 · 3 of it again by families of walks

*Added 2026-11-20 (backlog Q-1127 and Q-1150; [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-37G-G). The
hand proof that this file formalises, with its tables and reproducers, is in
[reports/evidence/q735_two_adic/README.md](../reports/evidence/q735_two_adic/README.md). The Lean file was
written by a Fable lane of this project (Claude Fable 5.2) and read by further Fable lanes, which rebuilt
it from a clean copy with their own probes. These are checks by AI model lanes of this project, not
independent examination. Developed with AI assistance (Claude, Anthropic).*

**This module and the lists above.** The executive summary, the per-file command list and the hardware
table of §"Verify yourself" were written before this module was added, and they do not name it. Where
this file says fifteen files or modules, or 1,500 census constants, the figures since 2026-11-20 are sixteen
(`git ls-files 'lean/*.lean' | wc -l` returns 16) and 2,660; the last paragraph of this section gives the
measurement. The per-file command for this module is `lean SuperspaceDivisibility.lean`: success is only
its 398 `#print axioms` reports and exit 0. It takes about 7 minutes and 4.8 GB of memory, less than
`Automorphism.lean` (9.6 GB), so the host guidance above does not change.

*(Dated note, 2026-11-24, Q-1096, CX-37G-W.)* The figures of the paragraph above and of the last paragraph of
this section were true of sixteen modules. Since 2026-11-24 there are seventeen (`git ls-files 'lean/*.lean' |
wc -l` returns 17), with 738 `#print axioms` directives and 2,984 census constants: `RungAnchors.lean` adds
144 and 324 (its section is the last of this file).

**The boundary counts (Part 1 of the file).** Take every ordering of the 64 hexagrams that satisfies C1, C4
and C5 (C2 follows from C5; C3 is **not** imposed). For a boundary k = 0..30 (the step from the second
hexagram of pair k to the first hexagram of pair k+1, where pair 0 is the opening pair 63, 0) and a Hamming
distance d, count the orderings whose boundary k has distance d. **Proved in Lean:** every such count is
divisible by 2^21 · 3 = 6,291,456 (`cellV2_dvd`), and so is the number of all such orderings
(`superCount_dvd`). The same holds for the length of any duplicate-free list whose members are exactly the
orderings in a cell (`cellV2_card_dvd`), so the result does not depend on how the file enumerates
sequences. King Wen lies in the cell k = 0, d = 2, so that cell and the total are not empty (`kw_cell_pos`,
`superCount_pos`). The orderings with one given support skeleton and one given class sequence number a
multiple of 2^20 (`fibre_dvd`).
**Scope.** The counts are the ones *defined in the Lean file*. Lean does not read the n = 31 atlas or any
solver output: that the atlas's layer-by-distance-class numbers (the ones the V2 figure draws) are these
counts rests on the solver and the knowledge compiler, as before, and is not machine-checked. The theorem
says "divides"; it does not say that 2^21 · 3 is the largest common divisor. It is stated for all natural
numbers k and d; only k = 0..30 and d ∈ {1, 2, 3, 4, 6} are cells of the table, and outside that range a
count is either empty or the total, so the wider statement adds nothing. It says nothing about C3, or about
why King Wen.

**The per-pair positional counts (Part 1, §28–§34).** The same file proves a matching fact about the
per-pair positional counts. Take the same orderings (C1, C4 and C5; C3 not imposed). An ordering is 32 pairs
in a row; the first is always the opening pair (63, 0). For k = 0..30 and one of the 32 pairs, count the
orderings whose pair k+2 in the row (counting the opening pair as the first; this is slot k+2 of the V1
figure, and slot k+1 in the Lean file, which counts from 0) is that pair, whichever of its two hexagrams
comes first. **Proved in Lean:** every such count is divisible by 2^19 = 524,288 (`cellV1_dvd`); for a pair
made of two hexagrams that are each their own reversal (the three free ones are King Wen's hexagrams 27 and
28, 29 and 30, 61 and 62) it is divisible by 2^21 = 2,097,152 (`cellV1_compl_dvd`); for the pair of
hexagrams 11 and 12 it is divisible by 2^19 · 3 = 1,572,864 (`cellV1_tai_dvd`). King Wen lies in one cell of
each kind, so none of the three statements is empty. **Scope**, as for the boundary counts: the counts are
the ones defined in the Lean file; Lean does not read the atlas, so that the atlas's positional table (the
one the V1 figure draws) holds these counts is not machine-checked; "divides", not "exactly"; nothing is
proved about a single hexagram in a single position. Hexagrams 11 and 12 are each other's complement as well
as each other's reversal; the 2^21 statement is not about that pair.

**Families of walks (Part 2 of the file, §35–§46).** *Proved in Lean:* for every support skeleton and every
class sequence with King Wen's budget, the number of ways to fill the 31 free slots is divisible by
2^(26 − t), where t counts the class-3 boundaries whose two supports differ in exactly one coordinate
(`gplus_fibre`). The proof counts families: 53 yes/no choices define the moves, at most 20 + t conditions
keep a fibre in place, and when the fibre is not empty at most 2^7 choices do nothing (`ident_bound`;
exactly 2^7, so exactly 2^46 different moves, `ident_exact` and `moves_exact`). With the six orderings of the
three line pairs this gives 2^14 · 3 = 49,152 for the number of all orderings, for every boundary count and
for every class-sequence count N(c) (`superCount_dvd_families`, `cellV2_dvd_families`,
`censusC_dvd_families`). These three say less than the 2^21 · 3 above. What they add is a second proof, by
counting families. A census (next paragraph, with its limits) finds in it none of the 29 Walsh/character
definitions of Part 1 that the census names, and nothing declared in the table sections. N(c), the number of
orderings with one given class sequence, is defined in Part 2 (`censusC`), and 2^21 · 3 divides it too, by
the route of Part 1
(`censusC_dvd`). *Not proved in Lean:* the per-fibre statement for orderings instead of slot fillings; that
the conditions on a move are needed and not only enough; that 2^(26 − t) is the largest power of two for
any fibre; the finer bound 33 − t of the hand proof.

**What the families proofs use: a census, run as a documented command.** That a proof does not use some lemma
is a fact about the proof, not a theorem, so no Lean statement can say it. It is checked by a census:
`reports/evidence/q735_two_adic/LeanClosureCensus.lean.in` walks every constant that a theorem's statement and
proof use, and prints each with the line where it is declared;
`reports/evidence/q735_two_adic/lean_closure_census.py` reads the section headings of the Lean file and
decides. It uses no list of lemma names. Result of the run recorded in
`reports/evidence/q735_two_adic/EXPECTED_TOKENS_LEAN_CLOSURE.txt`: under each of 14 theorems of Part 2 (the
three 2^14 · 3 theorems, `gplus_fibre`, `gplus_family`, `ident_exact`, `moves_exact` and seven more of Part 2)
there are 0 of 29 named definitions of characters, twisted sums, the transform and the packed table, and 0
constants declared in §3 and §9–§12 (the meaning of the transform and the 512-entry table). The 29 are not
every such definition (the pruned transform `PR` of §8 is not one of them), so the census also checks from the
other side: every definition of Part 1 that these 14 theorems use is one of 57 on a list in
`lean_closure_census.py` (hexagram-level definitions and the 3-bit coordinates, plain sums, the coordinate
model of a fibre with its 0/1 weight `W` and its count `fibreC`, the budget and selector indicators, slot
book-keeping, sequences and pairs, the coordinate permutations), and any other Part 1 definition fails the
run. Two probes show that the second check sees what the first does not: a theorem about a value of `PR`
(`pm_same`) and `PR` itself reach none of the 29 and nothing in §3, §9–§12 (`P` is printed in the probes'
brackets because Lean gives `PR` the case-split helper `P.match_1` of the transform `P`, and the list rule
files a helper under its definition. The transform `P` itself is not reached: `anchor_defs_in_closure=0`.),
and the second check rejects both. A census of constants cannot see a character that is written out inside a
statement or a proof and has no definition of its own. Nor does this census examine the definitions of Part 2
itself: its rule about definitions covers Part 1 only. Part 2 has a dot product over F_2 of its own
(`F2Count.dot`: a parity, and Part 1's characters are signs of parities), with which it writes its linear
equations. Under each of six theorems proved by the route of Part
1 (`cellV2_dvd`, `superCount_dvd`, `fibreC_dvd`, `fibreC_dvd_general`, `cellV1_dvd`, `censusC_dvd`) there are
25 of those definitions and 167 such constants, so the census can tell the two routes apart. The families
proofs do use 135 constants that Part 1 keeps in the sections of its Steps 2 to 5 (§1, §4–§8, §17–§19), among
them finite sums, slot book-keeping and the pigeonhole fact that five slots of one support cannot hold
distinct pairs. They also use Step 1 (orderings as sums of fibres) and Step 6 (the six orderings of the line
pairs). The census is not a leg of `verify_all.sh`; the recorded lines are a record of a run, not a test.

```bash
# Lean 4.31.0 (elan) and python3; run from the repository root. The first lean line compiles the module once.
D=$(mktemp -d) && cp lean/lean-toolchain lean/SuperspaceDivisibility.lean "$D"/ \
  && cp reports/evidence/q735_two_adic/LeanClosureCensus.lean.in "$D"/LeanClosureCensus.lean
(cd "$D" && lean -o SuperspaceDivisibility.olean SuperspaceDivisibility.lean > build.out \
  && LEAN_PATH="$D" lean LeanClosureCensus.lean > census.out)
python3 reports/evidence/q735_two_adic/lean_closure_census.py "$D"/SuperspaceDivisibility.lean "$D"/census.out
# last line: POS_VERDICT=PASS roots=22 families=14 controls=6 probes=2 unexpected=0 anchors_ok=True allow_ok=True errors=0 complete=True
```

**Trust base, counts and cost (measured 2026-11-17, Lean 4.31.0).** Core Lean 4 only, no imports, no
`native_decide`, no `sorry`, no `axiom`; the file restates nine definitions from `KingWen.lean` verbatim.
`lean SuperspaceDivisibility.lean` prints exactly its 398 `#print axioms` reports and exits 0: 113 for
Part 1 (25 `[propext]`, 33 `[propext, Quot.sound]`, 54 `[propext, Classical.choice, Quot.sound]`, 1 with no
axioms) and 285 for Part 2 (109, 55, 76 and 45). The module-wide census of `verify_all.sh` leg (D) covers
1,160 non-internal constants with 0 outside `[propext, Classical.choice, Quot.sound]`
(`LEAN_AXIOM_CENSUS_SuperspaceDivisibility=PASS constants=1160`). With this module the directory holds
sixteen modules (`LEAN_FILES=16`), 594 `#print axioms` directives (196 before) and 2,660 census constants
(1,500 before; `LEAN_AXIOM_CENSUS_CONSTANTS=2660`). One check of the file took 397 s of wall clock and
4.78 GB peak resident memory while two other builds ran on the same host, so it does not raise the memory
needed for this directory (`Automorphism.lean`, 9.6 GB); `verify_all.sh` checks each module twice (legs (B)
and (D)), so its Lean phase grows by about 13 minutes.

## RungAnchors.lean (2026-11-24): the small rung counts, from the constraint predicates

*Added 2026-11-24 (backlog Q-1096; [CORRECTIONS.md](../documentation/CORRECTIONS.md) CX-37G-W). The Lean file
was written by a Fable lane of this project (Claude Fable 5.2) and read blind by a second Fable lane, which
rebuilt it and wrote one of its theorems (`inner_opening_boundary_not_5`); the builder applied that read's
fixes. These are checks by AI
model lanes of this project, not independent examination. The file has the same author as the enumerator and
the encoder. Developed with AI assistance (Claude, Anthropic).*

**What it proves.** A rung is a reduced instance of the problem: the opening pair (63, 0) and the n pairs of
one row of `solve.c`'s `f1c5_unions[]`. Every count below has the same form: there is a duplicate-free list
whose members are exactly the orderings `l` of the rung's hexagrams (`l.Perm (seqHex pl)`) that pass the
test, and its length is N. "Valid" is `validSeq`: C1, C4, C2 and C5 with the rung's budget.

| theorem | instance | test | N |
|---|---|---|---|
| `rung3_card` | n = 3, pairs 3, 7, 11 | valid, budget (1,2,0,0,0) | 48 |
| `rung4_card` | n = 4, pairs 5, 8, 26, 31 | valid, budget (0,2,1,1,0) | 144 |
| `rung6_card` | n = 6, pairs 3, 7, 11, 4, 6, 21 | valid, budget (1,4,0,1,0) | 1,920 |
| `rung7_card` | n = 7, pairs 3, 7, 11, 5, 8, 26, 31 | valid, budget (1,5,0,1,0) | 38,016 |
| `rung9_card` | n = 9, pairs 3, 7, 11, 4, 6, 21, 13, 14, 30 | valid, budget (2,5,0,2,0) | 26,112 |
| `rung6_c14_card` | n = 6 | C1 and C4 only | 46,080 |
| `rung6_c142_card` | n = 6 | C1, C4 and C2 | 23,040 |
| `rung6_c14not2_card` | n = 6 | C1 and C4, C2 false | 23,040 |
| `inner_c14_card` | orbits 3.0 ∪ 3.2 (six pairs, not a rung) | C1 and C4 only | 46,080 |
| `inner_c142_card` | orbits 3.0 ∪ 3.2 | C1, C4 and C2 | 27,264 |
| `inner_c14not2_card` | orbits 3.0 ∪ 3.2 | C1 and C4, C2 false | 18,816 |
| `rung9_c142_card` | n = 9 | C1, C4 and C2 (no C5) | 63,366,144 |

`rung9_c142_cnt` is the counter's value behind `rung9_c142_card`. `inner_opening_boundary_not_5` says that on
orbits 3.0 ∪ 3.2 no ordering that satisfies C1 and C4 has distance 5 at its opening boundary, so each of the
18,816 orderings C2 removes there has its distance-5 boundary between two placed pairs. 63,366,144 is the count
TR-11 §4a gives for its validation union U1 (`3.0,3.1,3.2@0`, the same nine pairs), also `VERIFY.md` Target 2;
until this file it had been recounted by programs only.

**How "exactly N" is proved.** The kernel evaluates a counter that walks the tree of orderings with a small
state in place of the prefix; structural proofs (`cntH_eq`, `cntZ_eq`, `finW_foldl`, `bacc_c5`, `card_of_cntW`)
show that the counter's value is the length of the list, and that its state machine accepts exactly what the
predicates accept. At n = 3 and 4 the kernel also evaluates the length of a pruned candidate list, and the
two give the same numbers. The pair lists are computed in the file as orbit unions (`pl3_eq` … `pl12_eq`) and
the budgets are checked against a Lean restatement of `derive_b0`. Typed in as constants: which orbits make a
rung, the King Wen sequence, and the budgets.

**What the counts test, and what they do not.**
- At n = 3 every ordering that satisfies C1 and C4 also satisfies C2 and C5. At n = 4 it is C5 that cuts 384
  to 144, and a second budget also gives 144, so 144 does not identify the budget; at n = 6, 1,920 does
  identify it among the seventeen budgets the file lists.
- C5 implies C2, so the counts with C5 do not test C2. C2 is tested without C5: at n = 6 it cuts 46,080 to
  23,040, all at the opening boundary; on orbits 3.0 ∪ 3.2 it cuts 46,080 to 27,264, none at the opening
  boundary; at n = 9 it leaves 63,366,144.
- **`c2ok` in this file is between-pair only**, unlike `KingWen.lean`'s `c2ok`, which tests every transition.
  The two agree wherever C1 holds, because a within-pair distance is even (`KingWen.lean`, `within_even`);
  every count here that uses `c2ok` also requires C1. That agreement is not restated in this file. "C1, C2
  and C4" above has the reduced-rung meaning TR-11 §4a uses.
- The proofs do not rely on how the kernel evaluates, but the cost does: the counter is cheap because this
  kernel evaluates a repeated subterm once. Another Lean version could be slower.
- The two routes at n = 3 and 4 rest on the same definitions; they are not two parties. The counts 48, 144,
  1,920, 38,016 and 26,112 were already certified as model counts of the SAT encoding (SAT_CLI.md NOTES and
  `CLAIM_TO_ARTIFACT.md`); this file is a further route to them, with no SAT encoding involved.
- The n = 10 count is not in the file; only that rung's pair list and budget are (`pl10_eq`,
  `deriveB0_rung10`). The count already has a certificate, and the memory a Lean proof would need was
  projected at more than twice what the whole Lean phase needs.

**Trust base, counts and cost (measured 2026-11-23 and 2026-11-24, Lean 4.31.0).** Core Lean 4 only, no
imports, no `native_decide`, no `sorry`, no `axiom`. `lean RungAnchors.lean` prints exactly its 144
`#print axioms` reports and exits 0: 14 with no axioms, 69 `[propext]`, 23 `[propext, Quot.sound]` and 38
`[propext, Classical.choice, Quot.sound]`. The module-wide census of `verify_all.sh` leg (D) covers 324
non-internal constants with 0 outside `[propext, Classical.choice, Quot.sound]`
(`LEAN_AXIOM_CENSUS_RungAnchors=PASS constants=324`). One check takes about 2 minutes and 5.7 GB of
memory, less than `Automorphism.lean` (9.6 GB) and `KingWen.lean` (8.04 GB), so the host guidance above does not
change. With this module the directory holds seventeen modules (`LEAN_FILES=17`), 738 `#print axioms`
directives (594 before) and 2,984 census constants (2,660 before; `LEAN_AXIOM_CENSUS_CONSTANTS=2984`).
`CLAIM_TO_ARTIFACT.md` row 13 records the run. The per-file command is `cd lean && lean RungAnchors.lean`.

## RungEntryExit.lean.optin: entry or exit, and which counts can tell (opt-in)

In a sequence each pair is placed entry first, exit second. C2 and C5 test the distance from the exit of one
pair to the **entry** of the next (`boundaries`, `validSeq` in `RungAnchors.lean`). `RungEntryExit.lean.optin`
studies the wrong rule that reads it to the **exit** of the next pair (`boundariesX`, `validSeqX`) and proves
when a count can tell the two apart. A *reversal pair* is two different hexagrams that are each other's bit
reversal.

- **Blind on reversal pairs, for every size and every budget.** If no hexagram of a pair list is its own bit
  reversal, the two rules accept the same number of orderings. The file states this in two forms. As a
  transfer: a count N proved for one rule holds for the other (`exit_blind_card`, `entry_blind_card`).
  Outright, for a pair list whose hexagrams are distinct: a duplicate-free list of exactly the orderings the
  entry rule accepts, one of exactly those the exit rule accepts, and the two lengths are equal
  (`exit_blind_equal`). For completions from any last hexagram, under any test of the distance list, one
  direction is stated: a count proved for the entry rule holds for the exit rule (`exit_blind_completions`;
  it is a statement about completions when the hexagrams are whole pairs, and the theorem has no even-length
  hypothesis). The proof is a bijection: swap the two hexagrams of every other pair (`flipP`, `flipP_bd`). No
  ordering is enumerated and no count is evaluated; the proof rests on two finite facts about six-bit
  numbers that the kernel evaluates (`rev6_rev6`, `ham_rev6`; `exit_blind_equal` also checks by `decide` that
  63 ≠ 0 and that 63 and 0 are their own reversals). So neither number, taken on such a pair list, can show
  that the wrong rule is in use. Rungs 3, 4, 6 and 7 are
  such lists (`rung3_reversal_only` … `rung7_reversal_only`), and with their derived budgets the exit rule
  gives 48, 144, 1,920 and 38,016 there (`rung3_exit_card` … `rung7_exit_card`). At rung 6 the kernel also
  evaluates the exit-rule counter and gets 1,920 (`rung6_exit_cnt`).
- **Of the 32 King Wen pairs, the ones that are not reversal pairs are pairs 0, 13, 14 and 30.** In those four
  the first hexagram is its own reversal and the second is its complement; in every other pair the first is
  not its own reversal and the second is its reversal (`kw_pair_kinds`; `non_reversal_pairs` lists the
  four). So the blindness theorem holds for every list of pair indices below 32 without those four
  (`reversal_only_of_pairs`, `exit_blind_pairs`); the pair lists of rungs 10 and 12 are among them
  (`rung10_reversal_only`, `rung12_reversal_only`). Rung 9 holds 13, 14 and 30 (`rung9_non_reversal_hex`).
- **The rules can differ when such a pair is present. Two examples.** Pairs 1, 2, 13 with budget (0,0,0,3,0):
  exactly 8 orderings under the entry rule and exactly 4 under the exit rule (`small_entry_card`,
  `small_exit_card`), and one written-out ordering of those hexagrams that the entry rule accepts and the
  exit rule refuses (`small_witness`). Rung 9 with budget (2,3,2,1,1): exactly 200,064 under the entry rule
  and exactly 191,616 under the exit rule (`rung9_alt_card`, `rung9_alt_exit_card`).
- **And they need not. Two examples.** Rung 9 with its derived budget (2,5,0,2,0): the totals agree, the
  accepted orderings do not (`rung9_witness`); the exit rule also gives exactly 26,112 (`rung9_exit_card`),
  the number `rung9_card` proves for the entry rule.
  Pairs 13, 14 with budget (0,1,0,1,0): the accepted orderings themselves agree; the entry rule accepts
  exactly 4 (`pairs13_14_entry_card`) and on every ordering of the six hexagrams the two rules give the same
  answer (`pairs13_14_same_orderings`).
- **It is opt-in and is not one of the seventeen modules.** It imports `RungAnchors.lean`; the modules import
  nothing and `verify_all.sh` checks each one alone. Its name does not end in `.lean`, so no `lean/*.lean`
  loop reads it; the Lean phase of `verify_all.sh`, `LEAN_FILES=17` and the census totals above are
  unchanged.
- **How the counts are made.** The entry-rule counts use `cntValid` and `valid_card` of `RungAnchors.lean`.
  The exit-rule counts use a second state machine, `stepX`, under the same proved counter. `finX_foldl` says
  what its fold accepts (C1, and the boundary machine accepts the exit rule's distances); `validSeqX_open`
  and `bacc_c5` identify that with `validSeqX`; `validX_card` turns the counter's value into a cardinality.
  At rung 9 a counter that places a whole pair per step (`cntT`) is used for both rules; it is proved equal
  to the hexagram counters (`cntZ_pairsT`, `cntValid_eq_cntT`, `cntValidX_eq_cntT`; structural proofs). The
  kernel evaluates the counters by `decide +kernel`.
- **Run it with `bash scripts/entry_exit_kernel_run.sh`** from the repository root. The script checks the
  toolchain pin and the free memory, checks that `RungAnchors.lean` and `AxiomCensus.lean.in` are the texts
  the file was checked against (pinned sha256s) and compiles the first, compiles the opt-in file against it
  with warnings as errors, and compares the output with the 89 expected `#print axioms` lines. It then has
  Lean compare 108 pinned statements and definitions with the compiled ones, expression against expression,
  so a changed hypothesis, budget or rule fails even if the file still compiles. Pinned are every theorem of
  the file (89) and every definition (19: 12 by value, and the 7 made by pattern matching by their unfolding
  equations). Two expressions are equal here if they are the same up to bound-variable names once the
  auxiliary constants of each `match` are replaced by their definitions, annotations are dropped and
  beta-redexes are reduced; no other constant is unfolded. The same
  leg counts every constant of the compiled module, internal names included (214), and requires that none
  is an axiom. Last it runs `AxiomCensus.lean.in` over the file's 141 non-internal constants. The last line
  is `ENTRY_EXIT_KERNEL=PASS entry=200064 exit=191616 blind=26112 …` (exit 0), `ENTRY_EXIT_KERNEL=FAIL leg=…`
  (exit 1) or `ENTRY_EXIT_KERNEL=SKIP reason=…` (exit 2: no `lean` found, or under 8 GB available). A skip
  is not a pass. A work directory given on
  the command line must be new, empty, or one an earlier run of these scripts made, and its path must not
  hold a colon; nothing is removed from any other directory.
- **Trust base.** No `native_decide`, no `sorry`, no `axiom`. The 89 reports: 4 with no axioms, 32
  `[propext]`, 19 `[propext, Quot.sound]` and 34 `[propext, Classical.choice, Quot.sound]`. Census: 141
  non-internal constants, 0 outside the three standard axioms. Compiler-generated internal names are not
  census roots; they are covered only as dependencies of the roots. The STATEMENTS leg also counts every
  constant of the module, internal names included, and requires that none is an axiom.
- **Cost (measured 2026-12-23, Lean 4.31.0, x86-64, 32 cores, 125 GB).** The opt-in file: about 55 seconds
  and 4.6 GB resident. `RungAnchors.lean` before it: about 2 minutes and 5.7 GB. Without the pair counter the
  two rung 9 counts with budget (2,3,2,1,1) need about 16 GB each (measured earlier on an 8-core host).
- **Scope.** This is a statement about sequences and their counts, taken from the constraint predicates. It
  is not a statement about `solve.c`: nothing here proves that a build whose kernel reads the class to the
  exit computes the exit-rule count. Outside Lean, and not checked by this file:
  `solve --f1-exact-c1c2c4c5 --f1-pairs 9 --f1-b0 2,3,2,1,1` prints the total 200,064. The number 191,616
  was measured on a modified build, not shipped: `solve.c` with the two class reads of
  `f1c5_gather_entries` exchanged prints it for the same command.
  `bash scripts/q1173_entry_exit_kill_check.sh . HEAD /tmp/q1173_kill` makes that edit in a scratch copy,
  builds both programs and requires both numbers and the exit status of every run, so the measurement can
  be repeated. The counts are totals over whole sequences; the enumerator's per-state tables are not
  modelled in this directory, and `exit_blind_completions` is the nearest statement, with no symmetry
  quotient. Every count evaluated here is of the C1 ∩ C2 ∩ C4 ∩ C5 system. Some general statements are
  wider (`exit_blind_completions`: any test of the distance list; the counter bridges `finX_foldl`,
  `card_of_cntX`, `cntZ_pairsT`: any boundary machine), and no count is evaluated for any other system.
  The blindness theorem needs every pair of the list to be a reversal pair. The SCOPE section of
  `RungAnchors.lean` applies (between-pair `c2ok`; which orbits make a rung and the King Wen sequence are
  typed in); the pair lists 1, 2, 13 and 13, 14 are not orbit unions and not rungs. Same author as the
  enumerator: not an independent party. The proofs do not rely on how the kernel evaluates, but the cost
  does.

## RungAnchors10.lean.optin (2026-12-22): the n = 10 rung count, opt-in

`RungAnchors10.lean.optin` proves the n = 10 rung count with the kernel: `rung10_card` says there is a
duplicate-free list of length 123,677,568 whose members are exactly the orderings of the 22 hexagrams 63, 0
and those of pairs 3, 7, 11, 4, 6, 21, 5, 8, 26, 31 that satisfy C1, C4, C2 and C5 with budget (1,6,0,3,0).
The statement has the form of `rung9_card` in `RungAnchors.lean`.

- **It is opt-in and is not one of the seventeen modules.** It imports `RungAnchors.lean`; the modules import
  nothing and `verify_all.sh` checks each one alone. Its name does not end in `.lean`, so no `lean/*.lean`
  loop reads it; the Lean phase of `verify_all.sh`, `LEAN_FILES=17` and the census totals above are
  unchanged.
- **The statement is written with the definitions of `RungAnchors.lean` and one local constant; nothing is
  copied.** The pair list `pl10` and the predicates are that module's. The budget is the constant `b010` of
  the new file, the list [1, 6, 0, 3, 0]; `deriveB0_rung10_b010` restates `deriveB0_rung10`, so it is the
  budget the first-completion search gives. The proof uses that module's counter `cntValid` and its
  `valid_card`, which turns a value of the counter into a cardinality.
- **A second counter makes it affordable, and it is proved equal to the first.** The counter of
  `RungAnchors.lean` places one hexagram per step and needs about 31 GB at this rung. The new file defines
  `cntQ`, which places one whole pair per step in either orientation, and proves `cntZ_pairs` and
  `cntValid_eq_cntQ`: on any list of pairs with no repeated hexagram whose members are each other's
  `partner`, the two counters give the same number. These are structural proofs, not computations. The
  kernel then evaluates `cntQ` at n = 10 (`rung10_cntQ`, `decide +kernel`). `rung6_cntQ`, `rung7_cntQ` and
  `rung9_cntQ` evaluate it at the smaller rungs, with the counts of `RungAnchors.lean`.
- **Run it with `bash scripts/rung10_kernel_run.sh`** from the repository root. The script checks the
  toolchain pin and the free memory, checks that `RungAnchors.lean` and `AxiomCensus.lean.in` are the texts
  the file was checked against (pinned sha256s) and compiles the first, compiles the opt-in file against it
  with warnings as errors, and compares the output with the 22 expected `#print axioms` lines. It then has
  Lean compare 28 pinned statements and definitions with the compiled ones, expression against expression,
  so a changed budget, pair list or hypothesis fails even if the file still compiles. Pinned are every
  theorem of the file (22) and every definition (6: 4 by value, and the 2 made by pattern matching by their
  unfolding equations). Two expressions are equal here if they are the same up to bound-variable names once
  the auxiliary constants of each `match` are replaced by their definitions, annotations are dropped and
  beta-redexes are reduced; no other constant is unfolded. The
  same leg counts every constant of the compiled module, internal names included (60), and requires that
  none is an axiom. Last it runs `AxiomCensus.lean.in` over the file's 36 non-internal constants. The last
  line is `RUNG10_KERNEL=PASS count=123677568 …` (exit 0), `RUNG10_KERNEL=FAIL leg=…` (exit 1) or
  `RUNG10_KERNEL=SKIP reason=…` (exit 2: no `lean` found, or under 8 GB available). A skip is not a pass.
  A work directory given on the command line must be new, empty, or one an earlier run of these scripts
  made, and its path must not hold a colon; nothing is removed from any other directory.
- **Trust base.** No `native_decide`, no `sorry`, no `axiom`. The 22 reports: 3 with no axioms, 9
  `[propext]`, 3 `[propext, Quot.sound]` and 7 `[propext, Classical.choice, Quot.sound]`. `rung10_cntQ`, the
  kernel's evaluation, reports `[propext]`; `rung10_card` reports all three. Census: 36 non-internal
  constants, 0 outside the three standard axioms. Compiler-generated internal names are not census roots;
  they are covered only as dependencies of the roots. The STATEMENTS leg also counts every constant of the
  module, internal names included, and requires that none is an axiom.
- **Cost (measured 2026-12-22, Lean 4.31.0, x86-64, 8 cores, 62 GB).** The opt-in file: about 35 seconds and
  4.9 GB resident. `RungAnchors.lean` before it: about 2 minutes and 5.8 GB. The counter of `RungAnchors.lean`
  evaluated directly at n = 10 gives the same number in about 3 minutes and 31.2 GB on the same host.
- **Scope.** The SCOPE section of `RungAnchors.lean` applies (between-pair `c2ok`; which orbits make the rung
  and the King Wen sequence are typed in). C5 with a budget that totals n implies C2, so this count does not
  test C2 on its own. Nothing here is about `solve.c` or the SAT encoding: no theorem in this directory
  connects these predicates to either program. The CNF that `sat.py` emits for this rung already had a
  certified model count of 123,677,568 (`CLAIM_TO_ARTIFACT.md` row 20; row 18 says what the step from the
  CNF to these orderings rests on). This is a further route to the same number by the same author, with no
  SAT encoding and no symmetry quotient involved. The proofs do not rely on how the kernel evaluates, but
  the cost does.

## RungAnchors12.lean.optin (2026-12-22): the n = 12 rung count, opt-in

`RungAnchors12.lean.optin` does the same at n = 12: `rung12_card` says there is a duplicate-free list of
length 133,118,976 whose members are exactly the orderings of the 26 hexagrams 63, 0 and those of pairs
3, 7, 11, 4, 6, 21, 1, 9, 17, 19, 22, 25 that satisfy C1, C4, C2 and C5 with budget (1,8,1,2,0).

- It imports `RungAnchors10.lean.optin` and uses its pair counter: the kernel evaluates `cntQ` at n = 12
  (`rung12_cntQ`, `decide +kernel`) and `cntValid_eq_cntQ` carries the value to the counter of
  `RungAnchors.lean`. The budget is the constant `b012` of the new file, the list [1, 8, 1, 2, 0];
  `deriveB0_rung12_b012` restates `deriveB0_rung12`.
- It is opt-in for the same reason as the n = 10 file, and for memory: it needs about 21 GB.
- **Run it with `bash scripts/rung10_kernel_run.sh --n12`.** After the n = 10 legs pass and their
  `RUNG10_KERNEL=PASS` line is printed, the script checks the free memory, compiles the file, compares its
  output with the 9 expected `#print axioms` lines, has Lean compare 10 pinned statements and definitions
  (all 9 theorems and the one definition) with the compiled ones and count the module's constants (20,
  internal names included, none an axiom), and runs the census over its 10 non-internal constants. The last
  line is then
  `RUNG12_KERNEL=PASS count=133118976 …` (exit 0), `RUNG12_KERNEL=FAIL leg=…` (exit 1) or
  `RUNG12_KERNEL=SKIP reason=memory …` (exit 2, under 24 GB available). If an n = 10 leg fails or skips, the
  run ends there with the `RUNG10_KERNEL` line.
- **Trust base.** No `native_decide`, no `sorry`, no `axiom`. The 9 reports: 1 with no axioms, 6 `[propext]`
  and 2 `[propext, Classical.choice, Quot.sound]`. Census: 10 non-internal constants, 0 outside the three
  standard axioms.
- **Cost (measured 2026-12-22, same host).** About 2 minutes 10 seconds and 21.0 GB resident, after the two
  files it imports.
- **Scope.** As for the n = 10 file. The CNF that `sat.py` emits for this rung already had a certified model
  count of 133,118,976 (`CLAIM_TO_ARTIFACT.md` row 18, which also says what the step from the CNF to these
  orderings rests on); this is a further route to the same number by the same author.
