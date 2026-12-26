# VERIFY.md — the independent second instruments (`verify.py`, `verify.c`)

*Companion to `verify.py` (and its C-side sibling `verify.c`). Addresses the
single-instrument caveat raised in
[TR-11 §10(vi)](../reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md): "at full
31 … the full-31 integer will initially rest on a single instrument." (That
caveat's instrument half is now closed: on 2026-07-25 `verify.c --ie-count`
performed the independent full-scale recomputation — exact match. See the
closing section.)*

## Hardware you need (added 2026-08-21)

| resource | requirement | why |
|---|---|---|
| **RAM** | **≥ 12 GB free** for the full `verify_all.sh` suite | the Lean phase peaks at **~9.3–9.6 GB** on `Automorphism.lean` and **~8.0 GB** on `KingWen.lean`; **an 8 GB host cannot check `Automorphism.lean`, and checks `KingWen.lean` only if nearly all of its memory is free** (under a memory cap with swap off `KingWen.lean` completed under 7,300 MiB and was killed under 7,200 MiB; `Automorphism.lean` completed under 9,216 MiB and was killed under 8,500 MiB; 8 GB is 7,629 MiB; [reports/evidence/lean_memory/](../reports/evidence/lean_memory/README.md)). ⚠ *(Corrected 2026-09-01: this row named `PruneGInvariance.lean` as the second-heaviest file. It is not — it measures ~4.1 GB and an 8 GB host runs it fine. The same transposition was corrected in `reports/certificates/verify_all.sh`'s header on 2026-08-28 and never propagated here; the ≥ 12 GB requirement is unchanged and was never wrong, only the file named as its reason.)* Per-file measured table in [lean/README.md](../lean/README.md) §"Verify yourself" — half the files check in ~1 s under 0.7 GB. *(Re-measured 2026-09-03 on a 31 GB host at `leanprover/lean4:v4.31.0`, all 14 files, `/usr/bin/time -v` peak RSS: `Automorphism` 9.6 GB, `KingWen` 7.9 GB, `PruneGInvariance` 3.95 GB — the figures in this row hold.)* |
| **Stack** | at least **16 MB** for any `--estimate-knuth` command — `ulimit -s 16384` suffices; `ulimit -s unlimited` is one sufficient setting, not the requirement (narrowed 2026-09-02, prose batch P37) | `main`'s frame is ~7.24 MiB and the estimator adds ~1.48 MiB, so an 8 MB default stack is exceeded on entry. The binary now **refuses with an actionable message** instead of segfaulting. ⚠ *(Corrected 2026-09-25, Q-826: this read ~7.23 MB and about one megabyte (1.02) for the estimator, from an earlier tree; `gcc -O3 -pthread -fopenmp -fstack-usage -c solve.c` with gcc 13.3.0 reports `main` at 7,590,976 bytes and `estimate_tree_knuth` at 1,553,296 bytes. The 16 MB requirement stands.)* |
| **Disk** | ~2 GB scratch | regenerated CNF + decompressed proofs |
| **CPU** | any | the verification path is not core-hungry and needs no large VM. Large-scale *enumeration* is a different matter — see [CAMPAIGN_METHODOLOGY.md](CAMPAIGN_METHODOLOGY.md) for the 128-core VM + SSD-backed disk envelope and why random-IO isolation matters there |

*These figures existed before, in `lean/README.md` and a mid-file comment in `verify_all.sh`. They
are restated here because a cold external-reviewer pass on a 4 GB host (2026-08-21) hit `ERROR 134`
on **every Lean module then present** and reported them as unverifiable — the requirement was
documented, just not where a replicator reads it.*

⚠ **That reviewer did not hit the RAM limit, and a bigger host would not have helped him
(Q-347, measured 2026-08-28).** A blanket `ERROR 134` across *every* module — including the ones
this table says check in ~1 s under 0.7 GB — is the signature of an **address-space** cap
(`ulimit -v`, which containers and CI images commonly set), not of the RSS figures above. On a
4 GB `-v`-capped host every module failed at **~480 MB RSS**, i.e. at 5 % of what this table would
have you provision for: the cap starves Lean's thread-stack reservation long before RSS
approaches anything here, and it surfaces as `lean::exception: failed to create thread`, not as an
allocator error. **Try the free fix before buying RAM:**

```sh
LEAN_NUM_THREADS=1 lake env lean <file>.lean    # or: lean --threads=1 <file>.lean
```

On that same capped host it kernel-verified `C1RuleConstants.lean` and `PruneSafety.lean`. The
table above governs case (a), genuine memory; this paragraph governs case (b), address space.
Full diagnosis in [lean/README.md](../lean/README.md) — the Q-347 note in §"Executive summary
(plain English)", under the "No proof gaps" bullet. Check which one you hit before provisioning.

`verify.py` is a genuinely **independent** second opinion on the ROAE results.
It is standard-library-only Python **on every mode but one** — `--check-t5-c3` (the T5 parquet
cross-check, below) imports `numpy` and `pyarrow`, and only to *read the parquet under test*; the
imports are function-local, so no other mode acquires the dependency, and the C3 recomputation
itself is plain Python integer arithmetic. *(Scoped 2026-09-01: this sentence was unqualified, and
had been since `--check-t5-c3` landed on 2026-08-20. Derivation-independence is unaffected —
neither library carries any ROAE semantics — but the environment contract handed to a replicator
was wrong, and on a host without them that mode dies `ModuleNotFoundError`.)* It imports
**none** of `solve.c` / `solve.py` /
`roae.py` / `sat.py`, and rebuilds every quantity **clean-room from the published
mathematical definitions** (SPECIFICATION.md constraints C1–C5, `rev`/`comp`/
`partner`, the 48-element symmetry group; TR-11's reduced-rung tables). Its
counting method is deliberately **different** from `solve.c`'s symmetry-quotient
DP, so a conceptual bug in the quotient method would not be shared.

It verifies published results on **four** surfaces — records, exact counts,
(artifact-consistency only) completed-run certificates, and — since 2026-08-11 —
**analyses over large artifacts the caller supplies** (see
§"Analyses over large artifacts" below for what that fourth surface can and
cannot promise):

| mode | what it checks |
|---|---|
| `python3 verify.py [solutions.bin]` | the RECORDS: re-decodes every record and re-checks C1–C5 (C4 in its **oriented** spec form) + record-format conformance + order/dups. See §"What the records path actually enforces" below. **Fail-closed on an empty population (2026-09-03):** an artifact whose header declares **zero records** exits `VERIFY=ERROR` rc 30 (`VERIFY ERROR: … contains ZERO records — nothing was verified`) instead of the `VERIFY PASS: all 0 records satisfy C1-C5, sorted, no duplicates` rc 0 it printed until that day — measured on a 32-byte header-only file, raw and gzipped; `solve.c --verify` has rejected the same case since 2026-08-27 (Q-285), so the two verifiers now agree on it. Verdicts are whole-line tokens — `VERIFY=PASS\|FAIL\|ERROR`, `KW_PRESENT=YES\|NO`, `KW_REQUIRED=YES\|NO` — and King Wen's presence stays **informational** unless `--expect-kw` is passed (operator ruling 2026-09-03; item 4 of that section). One mode per run: a second mode flag, or a records path given to a mode that does not read one, is refused with `VERIFY_ARGS=REFUSED`, rc 2 (only `--check-repr`, `--check-artifact` and `--fiber-sweep` read the path); a path spelled exactly `solutions.bin`, the default, is not told apart from no path |
| `--jobs N` *(modifier)* | parallelises the records pass over N worker processes. Memory is bounded by streamed 1M-record batches (~32 MB per worker), not by file size. On a **raw** `solutions.bin`, output must match `--jobs 1` byte-for-byte apart from the worker-count header line — that equality is itself a check. ⚠ **On a gzipped artifact it cannot, and gzip is the default form** (`SOLVE_COMPRESS` defaults on): the gzip branch decompresses to an `mkstemp` path and prints that random name twice — in `Detected gzip-compressed solutions.bin; decompressing to …` and again in `Verifying N records from …` — so **two runs with identical arguments already differ in those two lines**, independent of `--jobs`. A CI diff implementing the equality as written false-mismatches on compressed input. Until the gzip branch is made deterministic, run the equality on raw input, or exclude those two lines as well as the `Parallel:` line. *(Measured 2026-09-01; `verify.py` reassigns `path` to the temp file before the `Verifying …` line is printed.)* |
| `python3 verify.py --enumerate-reference N` (2≤N≤9) | small-n completeness: brute-forces the reduced N-pair problem two independent ways (exhaustive vs prune-as-you-go) and asserts identical solution sets |
| `python3 verify.py --recount` | the exact COUNTS: recomputes, with verify.py's own code (a second implementation by the same author), the small-n structural facts, the reduced-rung C1∩C2∩C4 union counts, **and (since 2026-07-21) the C5 ladder rungs n = 9/13/16** (TR-11 §4b) — each rung's budget `B0` re-derived independently by TR-11 §5's first-completion DFS, then counted by a plain budgeted (mask, last, p) DP — and prints a match table ⚠ *(reworded 2026-11-14, CX-37C-Y: this read "independently reproduces"; the code is separate, the author is the same.)* |
| `python3 verify.py --recount-fiber` | (added 2026-08-01) the **orientation fiber** of [TR-1](../reports/TR1_EIGHT_CENTURIES_MEASURED.md) §7 — the frozen dispositive null against which the eleven-functional battery's exact p-values are computed, so it is the denominator every verdict in that table rests on. A transfer DP over King Wen's *own* pair sequence, varying only the 32 within-pair orientations, with the boundary budget `B0` recomputed from KW rather than copied from the report. Reproduces **1,720,320** (C4-oriented), **983,040** (pair-only C4, flipped opening), **2,703,360** (their sum), the stated `3·5·7·2¹⁴` factorization, and the forced/free bit structure (slot 30 is the only additionally forced bit — 30 of 31 vary). Two facts make this exact rather than a 2³¹ search, and the mode re-derives both instead of assuming them: within-pair distances are orientation-invariant, so C5 reduces to the 31 between-pair values; and `C3 = 16 + 8·G` with the orientation bits cancelling in `G`, so C3 is **constant** across the fiber and constrains nothing. Instant. Reads no files |
| `python3 verify.py --fiber-sweep [solutions.bin]` | (added 2026-08-01) the **orientation-fiber factor** — the exact conversion between the two counting levels this suite publishes side by side: deduped **records** (pair orderings, what `solutions.bin` stores) and orientation-explicit **sequences** (what the C1–C5 space estimate counts). `--recount-fiber` above answers TR-1 §7's question for King Wen's *own* ordering; this mode generalises the same object to an **arbitrary C3-valid** C1 ordering (the DP assumes C3 holds — every record in a `solutions.bin` does by construction — and does not test it; C3 is constant on the fiber, so it never changes a fiber size), which is what makes the two levels inter-convertible: `N = Σ_P \|fiber(P)\|`, `R = #{P : \|fiber(P)\| ≥ 1}`, and the dedup factor is exactly the mean fiber `N/R`. Gated on King Wen's three published fiber sizes **and** on agreement with `--recount-fiber`'s independent DP before it reports anything; then, if a `solutions.bin` is present, prints the exact fiber-size distribution over its records. ~0.2 ms per ordering. Scope: the sample mean is over the records of the file given, which is a budget-truncated slice, **not** the C1–C5 space *(2026-10-01, Codex R12b #11 and #16: the sample sweep now checks that each record's **stored** orientation lies in its fiber — it read the orientations and never used them, so a record that fails C5 as stored still exited 0 — and a named artifact other than the default `solutions.bin` that does not exist is an error, exit 2, instead of a skipped sweep with exit 0. With no artifact named and no `solutions.bin` present, the gate-only run still exits 0.)* |
| `python3 verify.py --check-repr [N]` / `--check-repr-offset R` | (added 2026-08-15) the **repr(k) oracle** — independently recomputes the canonical representative for `N` records starting at record `R` (defaults: 1000 from 0) and compares it against what the artifact stores. **Why it is needed:** `solve.c`'s `--kc-repr-normalize` states outright that "there is NO separate repr oracle in this tree" — its only built-in check is IDEMPOTENCE (re-run on the output, expect byte-identical), which is self-consistent and therefore cannot catch a normalization that is stable but *wrong*. The `SOLVE_REPR_FC` A/B is weaker than it looks for the same reason at one remove: both arms share `solve.c`'s DFS, child order and code, so a defect in the shared traversal is invisible to it at any sample size. **Independence is the deliverable:** this is written from the DEFINITION in [`lean/RecordConvention.lean`](../lean/RecordConvention.lean) — repr(k) is the lexicographically least orientation completion of the pair-order key satisfying the constraint set, slot 0 forced by C4 (**the oracle implements only part of that set — see the C3 caveat below**) — not transcribed from `orb_recanon_dfs`, and it builds on this file's own KW table, `_partner()`-derived pairs and `hamming()`, re-deriving and asserting the C5 budget. Reproduces **King Wen from King Wen's own key**. Verdicts are `KEY=value` (`CHECKED`/`AGREE`/`DISAGREE`/`INCOMPUTABLE`/`CHECK_REPR=PASS\|FAIL`) plus an explicit `SCOPE=` line. **Scope, stated plainly: it checks the records it reads and no others** — use several offsets rather than resampling one window, and never report a sampled pass as whole-artifact agreement. Fails closed **only over the constraints it implements**: an *incomputable* key is a finding too, since the artifact claims a canonical record for a key this instrument says cannot be completed. ✅ **C3 landed 2026-09-02; the oracle now fails closed on it.** [`lean/RecordConvention.lean`](../lean/RecordConvention.lean) states the definition's completion predicate as `P` = "the completed sequence satisfies C2/C3/C5" (C1/C4 by construction). Until 2026-09-02 `verify.py`'s `repr_of_key` and `verify.c`'s `vc_repr_of_key` applied the forced (63,0) opening, the HD-5 exclusion and the exact C5 budget and **nothing else**, so a key whose pair sequence has `C3 > 776` — which under the definition has **no** valid completion — was completed anyway rather than reported incomputable. Because C3 is orientation-invariant it could never change *which* completion is lex-least, so no `AGREE`/`DISAGREE` verdict was ever wrong; what it corrupted was the `INCOMPUTABLE` leg, the one this row advertises as fail-closed. Both oracles now apply a **C3 pre-filter before the DFS** (C3 is a function of the key alone, so it is decided once and *prunes* rather than costing) and return no completion when the ceiling is exceeded. Red-tested before the fix and re-measured after, on a one-record artifact whose key has `C3 = 1080` and whose stored record IS the lex-least completion: **before**, both languages printed `AGREE=1`, `DISAGREE=0`, `INCOMPUTABLE=0`, `CHECK_REPR=PASS`, rc = 0; **after**, both print `AGREE=0`, `DISAGREE=0`, `INCOMPUTABLE=1`, `CHECK_REPR=FAIL`, rc = 1. Gated permanently by `tests.py::TestCheckArtifactControls::test_ctl_repr_c3_is_incomputable`, which asserts the tokens by whole-line match in **both** implementations. **No registered canonical is exposed:** every registered canonical's VERIFY PASS is a records-path pass. Python cost is a DFS per record and the underlying search is heavy-tailed, so prefer `verify.c --check-repr` (below) for large `N` **APPLICABILITY (2026-08-15): run this against a repr-NORMALIZED artifact, not against a raw merge output. `solutions.bin` is pre-normalization — `solve --kc-repr-normalize` does not exist in this tree (task #20 — ⚠ **the flag lives only on the public tag `v4-repr-fc-legc-20260813`, on no branch**; `main`'s binary answers `ERROR: [kc] unknown subcommand --kc-repr-normalize`, rc 2; see the NOT-AVAILABLE box further down this file) has not been run on it — so a DISAGREE there is EXPECTED and identifies exactly the records the post-pass would rewrite. It is the correct acceptance test for the post-pass OUTPUT. See §'What the 2026-08-15 sweep actually found' below.** |
| `python3 verify.py --check-artifact [N]` / `--check-artifact-offset R` / `./verify --check-artifact FILE [N] [OFFSET]` | (added 2026-08-15) the **artifact validator** — checks what `solutions.bin` actually CLAIMS, in one linear pass per record: (1) **validity**, each record's OWN orientations satisfy the *orientation-dependent* constraints — forced `63->0` opening (C4), no HD-5 transition, C5 budget consumed EXACTLY — plus record-format conformance (key is a permutation of the 32 pairs, reserved bit clear). **Not the whole constraint set: C3 is absent, see below;** (2) **sortedness**, pair-order keys strictly increase, matching `compare_solutions`; (3) **dedup**, strictness in (2) IS the one-record-per-canonical-class claim. `N` defaults to **-1 = to EOF** — this is a whole-artifact instrument, not a sampler, because it is linear rather than a search. **Prefer this over `--check-repr` on the merge output.** `--check-repr` cannot validate the artifact as it exists today — `solutions.bin` is pre-normalization, so its disagreements are the post-pass's work-list, not defects — and even after normalization it is *structurally blind to a wrong pair sequence* — `repr_of_key` is handed the key decoded from the very record it is compared against, so a disagreement can only ever be an orientation bit. This one checks the pair sequence directly. ✅ **C3 and header conformance landed 2026-09-02.** Until then this loop checked C4/C2/C5 and never computed the C3 sum, so a record whose decoded pair sequence has `C3 > 776` was certified `ARTIFACT=PASS` with rc = 0 by **both** implementations — and **no negative control could have shown it**, because a controls table exercises the counters that exist and is blind, by construction, to a missing predicate. The gap bit here in particular because C3 is the one constraint that is *purely* a pair-sequence property (orientation-free, constant across the orientation fiber), which is exactly what an instrument sold as checking the pair sequence directly is expected to cover. Both implementations now carry a `BAD_C3` counter, computed from the decoded sequence (**not** via the `16 + 8·G` identity, which these files exist to check rather than to assume), folded into the verdict. The same revision closed three header legs that were equally invisible — the magic was previously the *only* header field either implementation read: `BAD_HDR_VERSION` (format version must be 1), `BAD_HDR_RESERVED` (bytes 16–31 must be zero), and `BAD_GEOMETRY` (the declared count must equal the records in the stream, checked on a whole-file read only, so a sub-range invocation stays green). A fourth divergence surfaced while red-testing them and is now closed in the same direction: on a **torn trailing record** `verify.py` silently dropped the partial tail and returned `ARTIFACT=PASS` rc = 0 while `verify.c` returned `ARTIFACT=FAIL_partial_record` rc = 2; `verify.c` was right and `verify.py` now matches it. All five controls were measured RED against the pre-change binaries before the predicates were added, and are gated permanently in `tests.py::TestCheckArtifactControls`, which asserts that the two independent implementations emit **identical** verdict tokens on every fixture. **No registered canonical is exposed:** every registered canonical's VERIFY PASS is a records-path pass, and the enumerator enforces C3 in-walk. Verdicts are `KEY=value` (`RECORDS`, `BAD_KEY`, `BAD_SPARE_BIT`, `BAD_OPENING`, `BAD_HD5`, `BAD_BUDGET`, `BAD_BUDGET_RESIDUE`, `BAD_ORDER`, `BAD_C3`, `BAD_HDR_VERSION`, `BAD_HDR_RESERVED`, `BAD_GEOMETRY`, `ARTIFACT=PASS\|FAIL`) plus `SCOPE=`. **Requires a `ROAE` header and refuses without one** (`ARTIFACT=FAIL_no_ROAE_header`): a headerless raw `sub_*.bin` shard would otherwise have its FIRST RECORD silently consumed as a header, and the checker could then report `PASS` on a file it never fully read — the same failure mode as the recon off-by-one this repo already carries a fix for. It fails closed rather than auto-detecting, because this tool validates the *merged* artifact and a shard should be an explicit refusal, not a silent reinterpretation. **Does NOT check completeness** — that no valid solution is *missing* is the enumeration's claim, attested by the canonical sha; a forward pass cannot establish it. Sharding caveat: the sortedness check compares against the predecessor WITHIN the range read, so a sharded run cannot see a violation across a shard seam — overlap by one record, or run offset 0 to EOF |
| `python3 verify.py --check-shen-orbits` / `--check-flips` | (added 2026-08-15) two **reproduction commands for figures published in [CITATIONS.md](CITATIONS.md) and in this file**, because a private script does not make a public number reproducible. `--check-shen-orbits` verifies that Shen Youding's 1936 six groups of principal hexagrams are **exactly the six K₄ orbits** of his sixteen (sizes 2,2,2,2,4,4) — his criterion, equal generational rank of inner and outer trigram, is **KW-independent**, and this checks a CLASSIFICATION, not an ordering claim. It is independent of `solve.c`'s orbit code by construction: the claim is *about* orbit structure, so a check that used that code would not be independent. `--check-flips` prints the census of the 31 single-orientation-bit flips of King Wen's own record by failure mode (**9 PASS / 15 `BAD_BUDGET` / 7 `BAD_HD5`**), which exists because the figure first shipped as "16" — the measuring harness grepped `^BAD_[A-Z_]+=[1-9]`, a character class that excludes DIGITS, so `BAD_HD5` never matched. Both read **no files** |
| `python3 verify.py --check-kw-pair-adjacency` | (added 2026-08-16) **reproduction command for a classical fact and for a NEGATIVE result.** Re-verifies that King Wen seats every hexagram beside its own partner — 32 pairs, **28 by reversal, 4 by complement**, zero unrelated, zero hexagrams whose partner is not adjacent. **That rule is not ours and not new**: it is 非覆即變, stated by Kong Yingda 孔穎達 (574–648) with earlier lineage via Yu Fan 虞翻 — see [CITATIONS.md#kongyingda](CITATIONS.md#kongyingda). The command exists so a reader can confirm the premise without taking anyone's word for it. It then draws the consequence for excavated evidence: the head/tail symbols of the Shanghai Museum Chu bamboo *Zhouyi* ([Pu Maozuo 2003](CITATIONS.md#pu2003)) **cannot distinguish** "the symbol respects reversal" — Pu's claim — from "the symbol is merely constant on contiguous King Wen blocks" on the available within-pair observations, because blocks and orbits coincide by construction of the sequence (Jiang's blocks are unions of pairs, so block-constancy adds cross-pair equalities this within-pair check never tests; qualifier added 2026-10-17, CX-35T-L). It reports `SHANGBO_TESTABLE_PAIRS=3`, `SHANGBO_AGREEMENTS=3`, `SHANGBO_DISAGREEMENTS=0`, `SHANGBO_UNOBSERVED_PAIRS=6` and `SHANGBO_DISCRIMINATING_PAIRS=0`. *(Corrected 2026-11-10, CX-37B-B: it now reports `SHANGBO_TESTABLE_PAIRS=4`, `SHANGBO_TESTABLE_OUTSIDE_CLAIMED=1` and `SHANGBO_AGREEMENTS=4`. The hand-written pair list had left out (43,44) 夬+姤, whose symbols are both observed; the testable pairs are now read off the symbol table.)* **Corrected 2026-09-03 from `=9`:** until then the routine held nine King Wen *number* pairs and **no symbol value anywhere in the file**, so the count was a `len()` and the exit status turned solely on adjacency — a mistranscribed or genuinely disagreeing symbol left the output byte-identical. The observed symbols are now embedded from the per-slip 考釋 and compared, and a pair counts as testable only when **both** members carry an observed value. 🔴 **What that correction did NOT change — and what will not be changed:** the **exit status still turns solely on adjacency**. The routine ends `return 0 if adjacency else 2`, so `SHANGBO_SYMBOL_TEST=FAIL` exits **0** (measured 2026-09-07 on a flipped-symbol negative control — 豐 55 set to `black_L_faded_red` gives `SHANGBO_AGREEMENTS=2`, `SHANGBO_DISAGREEMENTS=1`, `SHANGBO_SYMBOL_TEST=FAIL`, rc **0**). That fail-open rc is **by design and was adjudicated correct**: a symbol disagreement is a finding about Pu Maozuo's reading of the manuscript, not a defect in this repository, and folding it into the exit status would make a genuine philological discovery present itself as a broken build. The rc answers only the classical adjacency question (`KW_PARTNER_ADJACENCY`). Per this file's whole-line-token rule the **token is the check**, so **callers must gate on `python3 verify.py --check-kw-pair-adjacency \| grep -qx 'SHANGBO_SYMBOL_TEST=PASS'` and never on the exit status** — and note `VACUOUS`, printed when no pair has both symbols, is not a pass. **An impossibility argument, not a criticism of his reading, and not a failed search.** ⚠ **[CLOSED HISTORICAL NOTE — scope tightened 2026-09-01, CLOSED 2026-09-03. The state described below is superseded; do not read it as current.** Between those two dates this row carried a standing gap, recorded here because the correction it prescribed has since shipped. The row had previously reported Pu's claim as holding "9 testable pairs / 9 agreements / 0 disagreements", worded as a figure the command checks, and **at that time the command did not check it**: `verify.py` then held those nine entries as King Wen *numbers* only and carried no symbol values anywhere in the file, so `SHANGBO_TESTABLE_PAIRS` was a `len()` of the transcribed list, the agreement census was **Pu's reading as transcribed** rather than anything this repository recomputed, and a mistranscribed or oppositely-classified symbol left the command's output byte-identical. The note then prescribed the fix: embed the per-slip observed values — page-cited to Pu 2003's 考釋, observed only — print `SHANGBO_AGREEMENTS=`/`SHANGBO_DISAGREEMENTS=` beside the existing tokens, and pin it with a flipped-value negative control. **That work landed on 2026-09-03 and the prescription is spent.** At HEAD `verify.py` carries `SHANGBO_OBSERVED_SYMBOL`, compares the two members of each pair, and prints `SHANGBO_SYMBOL_TEST=PASS\|VACUOUS\|FAIL`; the flipped-symbol control moves the output (`SHANGBO_DISAGREEMENTS=1`, `SHANGBO_SYMBOL_TEST=FAIL`), so this row now has the reproduction command it then lacked. The three assertions in this note — that the file carries no symbol values, that a wrong symbol leaves the output byte-identical, and that the claim has no reproduction command — were true when written and have been **false since 2026-09-03**; they survive only as the record of what was corrected. What the 2026-09-03 work did **not** touch is the exit status, deliberately — see the preceding paragraph. **The impossibility result was never affected either way**: it needs only the King Wen numbers, which are published.]** Reads **no files** |
| `python3 verify.py --check-classical-groups` | (added 2026-08-16) **the group actions the CLASSICAL literature attests, and how King Wen scores against each — the rivals are assembled here from generators the tradition supplied** ("none of the rivals are ours" until 2026-10-17, CX-35T-L). Sources: **⟨comp,rev⟩** and **⟨rev,swap⟩** both from 吳澄 Wu Cheng (1249–1333) 《易纂言外翼》卷一〈卦對第二〉 ([#wucheng](CITATIONS.md#wucheng)); **⟨comp,swap⟩** generated by complement and the **within-hexagram** exchange of upper and lower trigram, which is 虞翻 Yu Fan's 兩象易 ([#yufan](CITATIONS.md#yufan)); complement is his 旁通, but no source cited here assembles the two into this group. ⚠ **[CORRECTED 2026-09-24 (Q-753) — this rival was attributed to 焦循 Jiao Xun's 《易圖略》八卦相錯圖. [CITATIONS.md](CITATIONS.md#jiaoxun) itself records that 八卦相錯 is a different operation: an exchange of lower trigrams between **two** hexagrams, which Jiao explicitly distinguishes from 虞翻's 兩象易 (「此與相錯似近，而非」). The command implements the one-hexagram swap, so the orbit census and the 24/64 below are unchanged; only the attribution moves. The ruling rests on CITATIONS.md's description, not on a fresh reading of Jiao's text. Adjudicated by Fable (Codex V3A-061#2).]** **The result:** ⟨comp,swap⟩ has the *identical* orbit profile to ⟨comp,rev⟩ — 20 orbits, 8×2 + 12×4 — yet King Wen seats partners adjacently **64/64** under ⟨comp,rev⟩ and only **24/64** under ⟨comp,swap⟩. At the sharper pairing-rule level: reversal-with-complement-fallback (= C1, 非覆即變) scores **64/64**; every **complete** alternative pairing rule tested scores **12–16/64** (`RULE_COMP_ALONE`, `RULE_SWAP_THEN_COMP` and `RULE_COMP_OF_REV` at 16/64, `RULE_SWAP_ALONE` at 12/64). Bare reversal is the one exception and is not a rival: it is the rule C1 *completes*, scoring **56/64** (`RULE_REV_ALONE`) and leaving exactly the eight self-reverse hexagrams unpaired — 64 − 8. *(Corrected 2026-09-01: this sentence read "every alternative tested scores 12–16/64", a universal that the cited command refutes in its own output on every run.)* And this is **exact, not sampled**: of the **3.845×10⁴⁶** involutions on the 64 with eight fixed points, **exactly 70** score 64/64 — a fraction of **1.8×10⁻⁴⁵** — and all 70 agree with reversal off the degenerate hexagrams. **Those 70 are one rule under 70 labellings**, since 'fixed point' versus 'swapped pair' is a vacuous distinction on the 16 eligible hexagrams (the 8 where the two operations coincide and the 8 self-reverse; Codex final review, F03-003#5). **And the hexagrams where that freedom lives are exactly [吳澄's two degenerate classes](CITATIONS.md#wucheng)** — 正對不反易者四 + 正對兼反易者四. So a structurally indistinguishable rival, drawn from the same tradition, does not fit — the choice is a property of the sequence, not an artifact of looking for symmetry. Also re-derives 吳澄's own 「共十八對」 as a reading check (24 orbits − 6 meeting the 八純卦 = 18 ✓). **Scope: this is about PAIRING. It changes no enumeration and no published count.** Reads **no files** |
| `python3 verify.py --check-zhu-yuansheng` | (added 2026-08-16) **the earliest known complete ⟨錯,綜⟩ orbit decomposition, checked rather than trusted.** 朱元昇 Zhu Yuansheng (d. c.1273) 《三易備遺》卷八, complete by 1270 ([#zhuyuansheng](CITATIONS.md#zhuyuansheng)) — Southern Song, ~30 years before [吳澄](CITATIONS.md#wucheng), to whom this had been ceded earlier the same day. His twelve quadruples are transcribed as King Wen numbers with the **先天 (complement) and 後天 (reversal) pairs kept SEPARATE**, so each half of each line is tested on its own against this repository's bit operations: all 24 先天 pairs are true complements, all 24 後天 pairs true reversals, the 48 are disjoint from his 16 coincident hexagrams, 12×4+8×2 = **64**, his eight 不可得而反對 are exactly the self-reverse hexagrams, his eight 可得而反對亦可得而變對 are exactly those where complement = reversal, and **his twelve quadruples ARE the size-4 orbits**. A failure means the transcription is wrong or the cession is wrong — both worth knowing, which is why it ships as a command. **Scope: this attests a 13th-century READING. It changes no enumeration and no published count of ours.** Reads **no files** |
| `python3 verify.py --check-parity-alternation` | (added 2026-08-16) **re-derives the theorem's figures in [PARITY_ALTERNATION.md](PARITY_ALTERNATION.md)** — a paper-citable finding that until today published its central numbers with no way for a reviewer to re-derive them (**GATE 25 LEG 2 flagged the file; this is the answer to that flag**). Recomputes the 63 transition distances and the multiset `{1:2, 2:20, 3:13, 4:19, 6:9}` from the KW table, confirms the **15** odd transitions, confirms the pair parity class is **well defined** rather than assuming Lemma 1 (corrected 2026-09-02, prose batch P42: well-definedness is that document's Lemma 1; its Lemma 3 is the transition-parity result), confirms the **16/16** class split that `C(32,16)` presupposes, measures KW's own alternation count (**15**), checks C4 pins pair `{63,0}` to the even class, and counts the 15-change arrangements **twice by routes sharing no code** — a DP over (position, evens used, last class, changes) against the closed form `2·C(15,7)² = 82,818,450` — recovering the published `601,080,390` total and `×7.2578` reduction. **Scope: it attests the theorem's FIGURES; the theorem is a proof and is not re-proven here. Two figures on that page sit outside this command — the 48-element relabeling group (`python3 solve.py --symmetry-completeness`, leg SC-7) and Moore's 16/18 KW compliance (`python3 -c "import solve; print(18 - len(solve.h2_parity_slots(list(solve.binary_hexagrams))))"`), each named with its own reproducer there.** Reads **no files**, ~1 s |
| `python3 verify.py --recount-gender-null` | (added 2026-08-01) TR-8 §Commands' **exact pair-null Schulz-gender figure** `P(rc4_violations ≤ 2) = 47/445740`. Both prior implementations of this rational lived inside `solve.py`, so the figure was single-FILE even though it was described as verified two ways; this is the genuinely independent second instrument. The functional is rebuilt from the **published** definition (SOLVE_C_CLI.md §`--rc4b-verify`; Schulz 1990 motif 2 via Cook 2006) rather than from `solve.py`'s code, and the reading is gated on King Wen's published anchors (2 violations, class positions 25/26). The 32!·2³² null is then solved **exactly two ways** — a multivariate-hypergeometric closed form, and a slot-by-slot DP over pair-type states that never uses the closed form's decomposition — cross-asserted term-by-term, in `fractions.Fraction`. No sampling. Instant. Reads no files |
| `python3 verify.py --recount-rung N` | (N = 18 or 19) the **worker-sized C5 ladder rungs** — a packed-state budgeted DP, self-gated against the in-file plain DP at n=16. Larger rungs (n = 20–28) need a worker and are not run here |
| `python3 verify.py --recount-rung-layers N` | (N = 9, 13 or 16) gates the **per-layer masses** published in `reports/FULL31_EXACT_AGGREGATES.md` against an independent recount by the plain budgeted DP, with `B0` re-derived. The rung *totals* were already gated; until this mode the *intermediate* layers were gated by nothing. A missing or unparsable table FAILS rather than passing quietly. n=9 and n=13 run in under 20 s; **n=16 takes ~90 s and ~1 GB** (measured, 2-core host) and is the deepest rung the plain DP reaches in-process |
| `python3 verify.py --f1-dec-roundtrip` | gates `solve.c`'s 192-bit decimal renderer `f1_dec()` against exact Python integer arithmetic — both limb boundaries, 10⁰…10⁵⁷, and **every layer mass published in `reports/FULL31_EXACT_AGGREGATES.md`**. Until this mode the renderer was exercised only at 26112, which is one limb wide, while the published headline integer sits in limb 2. Needs a `solve` binary (`SOLVE_BIN` or `./solve`); absence FAILS rather than skipping *(Precision 2026-11-23, Q-1163: `./solve` here is the `solve` beside `verify.py`, not one in the working directory. The mode resolves `SOLVE_BIN`, else `os.path.join(os.path.dirname(os.path.abspath(__file__)), "solve")`. The two differ only when verify.py is run from outside the repo directory. CORRECTIONS CX-37G-S.)* |
| `python3 verify.py --f1u192-binary-roundtrip` | three arms: **v1 raw** and **v2 per-block zlib** (the format `--f1-out-of-core` writes, and therefore what every real Stage F / 560T layer is made of), each building the n=9 layers with `solve` and reading the final layer back **from raw bytes in Python** (72-byte header, `masks u32[]`, `off u64[]`, `keys u32[]`, `vals` as 24-byte little-endian limb triples) and checks its mass against this file's own independent count. `solve`'s own write→resume round-trip **cannot** do this: writer and reader share any limb-order defect and cancel it exactly — measured, see below. Absence of a binary FAILS. A third arm sweeps every kept n=16 v2 layer for block-seam structure — no rung at n≤13 reaches the 65,536-entry block size (widest n=13 layer: 11,102), so without it the block seam would never be crossed; the arm fails if it sweeps layers and none crossed it. Prints `F1U192_V2_LAYOUT=GATED` on success. **`SOLVE_BIN` overrides the binary path here too** (`verify.py:2919`, same form as `--f1-dec-roundtrip`); this row previously said only "Absence of a binary FAILS", leaving a reader without `./solve` in the repo directory with a failure and no documented way out, one line below the row that names the override. *(Line citation stale by 2026-09-21, re-pinned 2026-09-25 (Q-791): the override is `os.environ.get("SOLVE_BIN")` at `verify.py:2919` for this mode and `:2666` for `--f1-dec-roundtrip`; grep the string rather than trusting either number. Both modes executed 2026-09-21 with `SOLVE_BIN` pointing at a fresh build: `all 113 renderings exact`, `F1U192_V2_LAYOUT=GATED`, `F1U192_INTERMEDIATE_MASS=GATED`; with `SOLVE_BIN` pointing at a missing path, `*FAIL* no solve binary at …` rc 1.)* |
| `python3 verify.py --check-kc-transition N [--b0 a,b,c,d,e] [--layers DIR] [--solve-bin PATH]` | (added 2026-10-02, Q-918; the gap is Codex review finding A05) **the compiled ladder's transition kernel checked PER STATE against the plain recurrence**, at the in-process rungs N = 9, 13, 16, 18. Builds the rung's layer files with `solve --f1-exact-c1c2c4c5 --f1-pairs N [--f1-b0 …] --layers-dir` (`SOLVE_F1_KEEP_LAYERS=1`; `SOLVE_BIN` / `--solve-bin` name the binary, `--layers DIR` reads a built directory instead), recomputes the same ladder by this file's budgeted `(mask, last, residual)` recurrence with **no symmetry quotient and no shared code**, and compares every stored span `{(last, rid) → value}` with the recurrence's states at that canonical mask — keys and values, both directions — plus: every stored mask is the orbit minimum under the group derived here, every canonical mask the recurrence reaches is stored, and each layer's orbit-weighted stored mass equals the raw layer mass (the closure over the non-canonical masks). The per-layer mass recounts above are linear functionals and cannot see a relabelling or a budget-killed channel; this can. `--b0` builds the instance under a chosen budget (no DFS-derived budget uses the d=6 class; n=16 with `1,2,3,4,6` is the smallest rung on which all five channels are live with all budgets distinct). Tokens, whole-line: `KC_TRANSITION_ORACLE_LEG=<N>:<b0>:PASS\|FAIL\|ERROR`, `KC_TRANSITION_ORACLE_STATES=<raw states compared at canonical masks, or -1>`, `KC_TRANSITION_ORACLE_FIRST_BAD_LAYER=<k or -1>`, `KC_TRANSITION_ORACLE=PASS\|FAIL\|ERROR`; exit 0 / 1 / 2. **ERROR, never PASS**, when the binary is absent or refuses the option, a layer is missing, unreadable or names another instance, the instance admits no completed walk (`n=13 --b0 1,2,3,3,4` has no state past layer 9), or fewer states were compared than the per-rung floor (half the clean engine's entry counts). Measured 2026-10-02 on a 2-core host: n=9 0.8 s (950 states; 5,004 under `1,2,2,2,2`), n=13 6 s (40,461 states); n=16 is minutes and ~0.5 GB (417,169 / 524,089 states), n=18 ~1 GB. Shown able to fail by `tests.py::TestQ918KcTransitionOracle` (six kernel mutants compiled from `solve.c`, a tampered layer value, the option-absent engine and the vacuous budget). It does not pin full-31 entries and does not remove the shared-specification residual: both sides read the same published C2 and C5 |
| `python3 verify.py --recount-orbit-widths 31` | gates the **`canonical_masks` column** of `reports/FULL31_EXACT_AGGREGATES.md` — all 31 layers — by a **Burnside count** over the 24-element pair-permutation quotient, derived here from the 48 commuting bit-permutations rather than read from `solve.c` or from the artifact. It is a property of the object, not of the implementation, and had no instrument until now. Milliseconds; prints `ORBIT_WIDTHS=GATED` |
| `python3 verify.py --recount-subtree` | the exact **deterministic subtree anchors** of TR-5 §3 / SEARCH_SPACE_SIZE (KW-following prefixes at 5/7/9 free positions: `tree_nodes` 443 / 62,256 / 9,422,793 and canonical leaves 4 / 2,232 / 16,504), plus the sigma-related-prefix tree-isomorphism check. ~1–2 min. Reads no files |
| `python3 verify.py --twins-bisect SOLUTIONS_BIN` | (added 2026-09-02, TR-5 §5 code half) derives the **24 record keys (KW + 23 twins)** from the 48 valid σ — the same classification `--recount-finite` gates — and reports each one `PRESENT`/`ABSENT` in the given file as whole-line `TWIN_KW=` / `TWIN_NN=` tokens plus `KW_PRESENT=`, `TWINS_PRESENT=`, `TWINS_ABSENT=`, `TWINS_BISECT=DONE`. A raw `solutions.bin` is **bisected** on the primary sort key ([SOLUTIONS_FORMAT.md](SOLUTIONS_FORMAT.md) §Sort order; ~35 reads per key on the 560T canonical, so the 337 GB file is never streamed — `TWINS_SORT_ASSUMED=YES` states that the ABSENT verdict rests on the sort order `verify.py PATH` certifies); a gzip-framed file cannot seek and is scanned linearly (`TWINS_METHOD=scan`). The presence pattern is a **measurement** and never fails the tool: a budgeted shard legitimately lacks KW. Measured 2026-09-02 on a 135,780-record 1e8-node run (sha `403f7202…`): `KW_PRESENT=YES`, `TWINS_ABSENT=23`, 0.1 s; bisect and scan agree on every key. **An empty population is refused, not measured (2026-09-03):** a header declaring zero records prints `[*FAIL*] header declares ZERO records -- every ABSENT would be vacuous` and `TWINS_BISECT=FAIL` rc 1, where until that day it printed 24 vacuous `ABSENT` lines; a file whose size disagrees with its declared count fails the same way (both measured on a 32-byte header-only file) |
| `python3 verify.py --sigma-isomorphism-all48 [--sigma-limit N]` | (added 2026-09-02, TR-5 §3(ii) code half) walks the exact C1–C5 tree below **every one of the 48 σ image prefixes** (22 pairs each; all 48 prefixes are distinct, and the hard-coded prefix `--recount-subtree` uses must be among them) and gates each against `tree_nodes` 9,422,793 / canonical leaves 16,504. **~27 s per σ in CPython, ~21.5 min for all 48** (measured 2026-09-02) — deliberately its own flag, because folding it into `--recount-subtree` would falsify that row's published ~1–2 min. `SIGMA_ISOMORPHISM_ALL48=PASS` is printed only after all 48 match; `--sigma-limit N` is a smoke test: for 1 ≤ N < 48 its verdict token reads `PARTIAL` (or `FAIL` on a mismatch) and cannot read `PASS`; N ≥ 48 runs all 48 and is the full gate (it can read `PASS`); N < 1 is refused, exit 1, with `SIGMA_ISOMORPHISM_ALL48=FAIL` |
| `python3 verify.py --orbit-cv TABLE` | (added 2026-09-04, TR-5 §3(iii) code half) recomputes the **orbit-CV statistics** from the archived 65,281-cell Knuth per-cell estimate table (10⁵ probes per cell; whitespace columns `p1 o1 p2 o2 p3 o3 tree_nodes leaves_c1c2c4c5 leaves_canonical relerr`, `.gz` or plain, ending in the generator's `[percell] DONE <n> rows` stamp, which is **required** — its absence is a truncated table, not a table to skip). Orbits are taken under the 48 valid σ (`_sigma_valid_perms`, the classification `--recount-finite` gates), which the tool asserts equal the centraliser of the reverse permutation in S₆ — the group the 2026-07 measurement used. Gates `ORBIT_CLASSES_MET=4183`, `ORBIT_LEAVES_CANONICAL_WITHIN_CV_MEDIAN=0.1118` and `ORBIT_LEAVES_CANONICAL_POP_CV=0.7202` (published as 4,183 / 0.112 / 0.72) and prints `ORBIT_CV=PASS` only when every gate matched; the table's median `relerr` (0.1192) is printed but **not** gated, because the noise-floor figure it once stood beside was withdrawn (`RF-4e81ce69`). ~1.4 s. Reads no `solutions.bin`. Measured 2026-09-04: a deleted row, a perturbed value, a truncated `.gz`, a renamed header column, a duplicated cell, a missing file and a table without its `DONE` stamp each print `ORBIT_CV=FAIL` rc 1 |
| `python3 verify.py --orbit-coverage TABLE [--orbit-coverage-se-scale F]` | (added 2026-09-24, Q-696 / Codex V3A-082#2 — the code half of METHODS.md's reading-rule calibration) the **empirical coverage of the Knuth estimator's printed interval**, scored on the same 65,281-cell per-cell table `--orbit-cv` reads (same reader, same 48-σ orbit action, same `DONE`-stamp requirement). Cells in one G-orbit have the same true count, so each cell's `leaves_canonical` estimate is scored against the **leave-one-out mean of its orbit-mates**, the band widened by √(1 + SE_proxy²/SE²) for the proxy's own error. Three intervals are scored — the printed Wald 95% (`est ± 1.96·SE`, i.e. `est·(1 ± 1.96·relerr)`), the retired fixed ±20% band, and the log-normal `est·exp(±1.96·relerr)` — over the full table by printed-relerr subset, as bare `KEY=value` lines. Scope of the calibration: `leaves_canonical` at depth-3 cells, printed relerr 5–30% (`BIN_30_50_N=19`, `BIN_50_UP_N=0`); a figure beyond 30% relerr is uncalibrated here. The tokens: `RELERR_GE_10_N=47103`, `RELERR_GE_10_WALD95_COV=94.4`, `RELERR_GE_10_FIX20_COV=85.8`, `RELERR_GE_10_LOGN95_COV=94.9`, `RELERR_GE_10_MEDIAN_Z=-0.043`, `RELERR_GE_10_ABSZ_Q90=1.67` / `_Q95=2.02`, `RELERR_GE_10_WALD_MISSES_LOW_SIDE=85`; `RELERR_GE_20_*` (n 1,353: 92.8 / 69.9 / 96.2); the bins `BIN_10_15_*`, `BIN_15_20_*`, `BIN_20_30_*` (Wald 94.5 / 94.1 / 92.7, fixed ±20% 89.0 / 77.8 / 69.9); `ORBITS_K_GE_5=3727` and `MEDIAN_PRINTED_SE_OVER_REPLICATE_SD=1.031`, with `ORBITS_K_GE_5_ZERO_SD=5`: 3,727 of the 3,732 orbits with ≥5 cells enter the SE/SD ratio; the other 5 (40 cells, relerr 13–16%, each 8 cells that differ only in the orientation and order of two of their three pairs) carry byte-identical estimates — the same walk under the fixed base seed — so they are excluded from the ratio and score z = 0 in the coverage; excluding them from the coverage as well moves no figure by more than 0.1 point (BIN 15–20%: Wald 94.0, fixed band 77.7). Every one of those published figures is **gated** at its printed precision, and `Q696_COVERAGE=PASS` prints only when all match (otherwise `FAIL`, rc 1). `--orbit-coverage-se-scale F` is the **positive control**: every printed relerr is multiplied by F at parse time (so the relerr subsets move with it) and the run ends `Q696_COVERAGE=CONTROL`, never `PASS`; measured 2026-09-24, `RELERR_GE_10_WALD95_COV` = 72.3 / 94.4 / 99.9 at F = 0.5 / 1 / 2, so a halved or doubled SE is visible to the instrument. ~1 s. Reads no `solutions.bin`. `--orbit-coverage-se-scale` given without `--orbit-coverage` is refused: `Q696_COVERAGE=REFUSED`, rc 2. The structural table defects `--orbit-cv` rejects (a missing file, a truncated `.gz` with no `DONE` trailer) print `Q696_COVERAGE=FAIL` rc 1 — but a **single perturbed cell** is not one of them: one cell's `leaves_canonical` ×1.5 leaves both `ORBIT_CV=PASS` and `Q696_COVERAGE=PASS` (measured 2026-09-24; an aggregate at 1 dp cannot see one cell, while every 10th or every 1000th row ×1.5 fails). Per-cell integrity is not what this instrument measures; the SE-scale control is |
| `python3 verify.py --check-c2-shift [N]` | the **C2 conditioning shift** on the C3 tail by importance-weighted Monte-Carlo: `P(C3 ≤ 776 \| C1∩C2∩C4) ≈ 8.9%` (95% CI [8.620%, 9.160%], as SPECIFICATION.md gives it; Codex FV-G4-C7#5) against the exact 8.106% C1&C4 null. A measured estimate with a CI, not an exact count. `N` is the number of sampled pair orders (default 200,000 when the flag is given bare), drawn under the fixed seed 20260724, so a given `N` is reproducible; the run is gated on the acceptance identity `E[w]/2³¹ = \|C1∩C2∩C4\|/\|C1∩C4\|` at 5σ — cited in [SPECIFICATION.md](SPECIFICATION.md) §C3 |
| `python3 verify.py --check-null-g --unpinned` | the same exact G-law **without the C4 start pin**, giving `C3\|C1 = 6.4211367496%` exactly — the figure [SPECIFICATION.md](SPECIFICATION.md) and [SOLVE_SUMMARY.md](SOLVE_SUMMARY.md) both cite. `--unpinned` is a modifier on `--check-null-g`, not a mode of its own |
| `python3 verify.py --check-certificate DIR` | a completed f1c5 run's ARTIFACTS (run.out per-layer certificate rows, manifest, preserved digests) against structural identities and independently derived quantities. Recomputes **nothing** — internal-consistency and digest-integrity only, per its docstring |
| `./verify --check-layers DIR [max_k] [run.out]` | (C side, NEW 2026-07-23; orbit-weighted mass added same day) the **on-disk layer files themselves**, read against [F1C5_LAYER_FORMAT.md](F1C5_LAYER_FORMAT.md) with no `solve.c` code: header/`pl_hash`/`b0` vs the manifest, `masks`/`off` layout, per mask popcount/range/**canonicity** (numeric minimum of its orbit), and per entry the key packing, `rid < R`, ascending order, nonzero value, and the **sum invariant** (rid mixed-radix digits sum to `k`). With the TR-11 §2 group **derived independently in-file** (the 48 `C_{S6}(rev)` bit-perms → 24 induced pair-permutations → the run's distinct restricted perms, closure-verified), it re-derives the §Reading-recipe **orbit-weighted mass** `Σᵢ sᵢ·(\|G\|/\|stab(maskᵢ)\|)` from the layer bytes at **every** layer and, when a `run.out` is given, compares it to `solve.c`'s reported `mass=` per layer — the full-scale counterpart of the small-`k` plain-DP mass check. Entry-streaming and `O(nm)` memory, so it reaches every layer on disk — and at the final layer (full-31) the summed value bytes must equal the published **40**-digit count and be `≡ 0 (mod 24)`. Handles v1 (raw) and v2 (per-block zlib). **Layout invariants added 2026-09-03 (Codex V2-F59 #5), each checked before any block is inflated:** v1 `pad = 0`; exact file size against the spec formula (v1 `80 + 12·nm + 28·ne`, v2 `kblk_base + kidx[nblk] + vidx[nblk]`); v2 `kidx`/`vidx` monotone and every compressed block within `compressBound` before it is read — until then a trailing byte, or a nonzero v1 pad, produced output byte-identical to a clean run. **Layer-0 content added 2026-09-24 (Codex V3A-137#3):** the root entry's key must be `start_exit << 16` and its value 1, as the spec says; until then only its shape (`nm = 1`, mask 0, one entry) was checked, and a root value of 2 or a wrong start exit passed. `--check-layers-selftest` (**18 legs**; 15 until 2026-11-10, 14 until 2026-10-17, 11 until 2026-09-24, prints `LCSELFTEST_RESULT=PASS\|FAIL`) synthesizes v1+v2 fixtures, a corrupted case, a **non-trivial-stabilizer** mass fixture (pair-orbit `3.0`, `\|stab\|=2`, orbit `3 < \|G\|=6`), a wrong-reported-mass case, a non-canonical-mask case, and — since 2026-09-03 — a v2 file with one trailing byte, a v2 file with non-monotone `kidx`, a v1 file with one trailing byte and a v1 file with `pad = 0x5A`, and — since 2026-09-24 — a root value of 2 and a root key naming the wrong start exit, each of which must FAIL, plus the restored root, which must PASS, and — since 2026-10-17 — one entry whose stored `last` lies outside its mask's pair, which must FAIL, and — since 2026-11-10 — the valid fixture again with its placed-pair membership count, the same fixture with the membership test switched off, which must FAIL, and a resume record in the old format, which must be refused — no real data needed. `--scan-selftest` runs the same two root corruptions through both readers. **Both selftests printed FAIL from 2026-10-03 to 2026-10-17** (batch FT3j, Codex `gpt-6-astra` F12-014#2): the stored-`last` domain check added on 2026-10-03 rejected their own positive fixtures, whose `last` values lay outside their masks' pairs, and nothing ran them. The fixtures now carry domain-valid `last` values; `reports/certificates/verify_all.sh` §1 and `tests.py` (`TestBatchFT3j`) run both selftests and require the whole-line PASS token. **Campaign-VM tool** (run where the layers live). |
| `./verify --check-g-ladder FDIR GDIR [max_k]` | (C side, NEW 2026-07-24) the **g-ladder layer files** (`--kc-g-build` artifacts: exact count-from-any-prefix, the rank instrument's substrate), read against [GT_LADDER_FORMAT.md](GT_LADDER_FORMAT.md) with no `solve.c` code. Structural: `F1C5GLY1/2` magic+version, `g_manifest_v1`, header fields, v1/v2 file-size formulas, layout, mask **canonicity**, per-entry key packing / ascending order / `rid < R` / **sum invariant** / nonzero values, the **stored-domain rule** (`last` in the mask's pair-element set), and the exact **seed** (2n sorted pair elements, `rid = R−1`, all values 1) and **anchor** (layer 0 = `g(0)`) content. Identity: the **f·g cut identity** — `Σ orbit(mask)·f(s)·g(s) = N` at **every** layer, with `N` re-derived from the f ladder's final-layer value bytes (and, at full-31, checked against the published count). An independent implementation of the same gate `solve.c --kc-g-check` asserts — a true second instrument for the g ladder. The identity constrains each layer's g values collectively, not one by one: it does not pin a single entry, and a g value at a state with no f entry does not enter it at all ([GT_LADDER_FORMAT.md](GT_LADDER_FORMAT.md) §"What the two ladders are"; at n ≤ 13 `verify.py --check-midjoin` compares every entry). `max_k`, here and in `--check-t-ladder`, `--check-layers` and `--scan-layers`, must be a whole number from 0 to 31; anything else is refused, rc 2. A v2 block-size word above 2^24 is refused by this reader as by the f readers. **Campaign-VM tool** — and, since 2026-09-26, a row of the TR-12 battery: `scripts/tr12_repro.sh` runs it on its n=9 ladders as `a2_gcheck_indep` (`TR12_GCHECK_INDEP`; at n=31 only with `--with-gcheck`) |
| `./verify --check-t-ladder FDIR TDIR [max_k]` | (C side, NEW 2026-07-24) the **t-ladder layer files** (`--kc-t-build` artifacts: exact search-tree node counts, `t(s) = 1 + Σ_c t(s∘c)`), against [GT_LADDER_FORMAT.md](GT_LADDER_FORMAT.md). Structural: `F1C5TLY1/2` magic, `t_manifest_v1`, **byte-exact f-geometry mirror** (masks/off/keys identical to the f layer at every `k`), every value ≥ 1, seed layer all 1s, anchor singleton. Identity: `M_j` (orbit-weighted f masses = exact # valid depth-`j` prefixes) re-derived from the f ladder's bytes, `M_0 = 1`, then the **f·t node identity** `Σ orbit·f·t = Σ_{j≥k} M_j` at **every** layer (the backward recurrence unfolded, `S_k = S_{k+1} + M_k`) plus `t(root) = Σ M_j`. The independent counterpart of `solve.c --kc-t-check`. `--check-gt-selftest` covers both modes: it brute-forces a complete, consistent f+g+t fixture from the published definitions on a **non-trivial instance** (the 6-pair orbit `{10,15,20,23,27,29}`, transitive restricted group `geff=6`, budget spanning 3 classes incl. `d=6`, **252 dead-end states**, anchors `N=96` / `t(root)=1285` cross-derived by an independent Python implementation), round-trips v1 and v2, and asserts **nine** negative legs FAIL (seven until 2026-09-24: g value tamper, t value tamper, t geometry tamper, g/t magic confusion, g seed tamper, and — added 2026-08-30 after the skip-as-pass finding — an intermediate f layer DELETED under the g check and the final f layer DELETED beyond `max_k` under the t check: a skipped identity is a failure, never a pass; and — added 2026-09-24, Q-780 — an f+t pair whose layer-0 root keys BOTH name the wrong start exit, mirror intact, which passed until `--check-t-ladder` compared the t root key to `start_exit << 16` as the g mode already did, and a t root value off by one — plus the restored fixture, which must PASS; both modes print an `IDENTITIES_CHECKED=` / `IDENTITIES_SKIPPED=` census and exit nonzero when zero identities executed or any skip fell inside the requested range) — no real data needed. The node identity constrains each layer's t values collectively, not one by one: it does not pin a single entry. `--check-gt-selftest` legs [15]-[18] plant a v2 block-size word above 2^24 in an f, a g and a t layer, one of them a word whose 24·BLK product wraps in 32 bits, and a block size of 65536 that must pass. Since 2026-09-26 `--check-t-ladder` is also a TR-12 battery row: `scripts/tr12_repro.sh` runs it on its n=9 ladders as `b_tcheck_indep` (`TR12_TCHECK_INDEP`; at n=31 only with `--with-tcheck`) |
| `./verify --knuth-anchors` | (C side, NEW 2026-08-08, task #194) the **clean-room Knuth prober's validation gate** — run it before trusting any `--knuth-probe` run. Structural checks (partner-exact KW pairing; within-pair {2:12,4:12,6:8} + KW boundary multiset == the C5 literal; 8 self-complement pairs / 12 cross complement-couples, [lean/C3Decomposition.lean](../lean/C3Decomposition.lean)'s counts; the SPECIFICATION.md C6/C7 pin sets {29,46}/{9,36}/{11,52}/{13,44} == KW pairs 24–27; `c3x64(KW) = 776 = 16 + 8·95`), then exhaustive DFS below KW-following prefixes gated on the **published exact subtree anchors** (SEARCH_SPACE_SIZE §Validation / TR-5 §3: 5-free 443 nodes / 4 canonical, 7-free 62,256 / 2,232, 9-free 9,422,793 / 16,504, and exactly **8** of the 16,504 satisfying C6/C7) with the spec-vs-Lean C3 identity asserted at every one of the ~696K complete leaves, and finally a fixed-seed probe run on the 9-free prefix that must match the exact counts within 4σ of its own Wald CI (exercises the weighting/RNG path the exact DFS never runs). ~2 s. Reads no files |
| `./verify --knuth-probe N [--knuth-seed S] [--knuth-threads T] [--knuth-no-c67] [--knuth-free F]` | (C side, NEW 2026-08-08, task #194; pre-registered gate in the private repo before first run) **Runnable form — the corpus published only this synopsis until 2026-09-02, so a reader had no invocation that runs verbatim; measured: `./verify --knuth-probe 10000 --knuth-seed 1 --knuth-threads 1` exits 0 in ~5 s and prints the `[knuth] RESULT tree nodes: est=…  relerr=…` line (10⁴ probes is a smoke test, not the calibration run; `N` is mandatory — the bare flag exits 2 with the usage line).** the **clean-room Knuth (1975) random-probe estimator** — a second, independent instrument on the published `solve.c --estimate-knuth` estimate \|C1∩C2∩C3∩C4∩C5∩C6∩C7\| ≈ 5.21×10³¹, whose one uncorroborated full-scale factor is the **C3 conditional ratio (~0.101)** (every existing full-scale cross-check is C3-free by scope). Own C3 predicate — computed BOTH ways at every complete leaf, the SPECIFICATION.md positional sum and the Lean slot decomposition `16 + 8·G`, cross-asserted — and own C6/C7 pin logic (pinned pairs excluded from non-pinned slots, which removes only zero-leaf subtrees, so the walk tree differs from `solve.c`'s but the leaf estimands are unbiased for the same targets). Default estimates the C6/C7-pinned targets; `--knuth-no-c67` the C1–C5 space; `--knuth-free F` probes the KW (32−F)-slot prefix subtree (validation aid). Reports canonical + no-C3 + tree-node estimates with Wald CIs, the seed, and a free calibration: the no-C3 leaf estimand is compared against this file's own **exact** Route B/D constants (5.16880…×10³² pinned / 1.097051…×10³⁹ unpinned). splitmix64 RNG, per-thread disjoint 2⁴⁰-draw segments; modulo child-selection bias < d/2⁶⁴ ≈ 4×10⁻¹⁸, negligible. Reads no files. `N` and `S` must be whole numbers (`100x` or a seed of `junk` is refused, rc 2) |
| `python3 verify.py --check-null-g` | the **reference distribution for C3**: the exact G-distribution under the C1&C4 null (12 cross-couples + 7 self-pairs into 31 slots), gated against `total == 31!`, support `[12,228]`, `E[G] == 128` (also true DP-free by linearity, since `E\|i−j\| = (n+1)/3` for a uniform 2-subset of `{1..n}`), and `P(G ≤ 95) == 641983711307479/7919632354008375`. Since `C3 = 16 + 8·G`, this is the baseline any "KW's C3 is unusual" claim must beat. Accumulates **open-couple counts, not ± slot indices** — deliberately different arithmetic from `solve.c`'s G channel, so agreement is evidence rather than tautology. **Scope: C1&C4 only** — no C2, no C5, no budget truncation; not like-for-like against ceiling-tie shares measured over conditioned enumerated populations. Reads no files |
| `python3 verify.py --t3-stats DIR` | (added 2026-08-11) two of the three pre-registered validity statistics of the **T3 exact-uniform draw sample** — (a) uniformity of the rank stream (χ² over 16 equal buckets, bucket = ⌊16·r/N⌋, 15 dof, **PASS below 37.70**) and (c) the C3 fraction at `cd ≤ 387` against `p₀ = 1/8.26 = 0.12107`, **flagged beyond 4σ** either direction. Both bars are frozen in the pre-registration (private repo, `PREREG_F_CATALOG_T1_T4_2026_08_06.md` §3, committed **before** the first recorded draw) and neither may be adjusted to make a result land — a breach quarantines the sample. `N = \|C1∩C2∩C4∩C5\| = 1,097,051,278,789,181,790,036,112,071,176,579,186,688` (TR-11 §9). Statistic (b) is deliberately **not** restated here; run `--t3-membership`. DIR is a directory of `t3_stream_*.out[.gz]`, or one such file. **Input is not in this repo** — see §"Analyses over large artifacts" for the generating command and its measured cost. Analysis itself: **≈22.9 MB peak RSS** for 10⁶ draws (reproducible across 7 runs); wall is a few seconds but is load-dependent and is **not** a reproducible figure — see §"Analyses over large artifacts" *(2026-10-01, Codex R12b #12: a PASS now requires the pre-registered population, 16 streams × 62,500 draws. The only guard had been zero draws, so a 16-line fixture with one rank centred in each bucket scored χ² = 0 and passed. On any other population the statistics are still printed and the exit is 1.)* |
| `python3 verify.py --t3-membership PATH [--t3-membership-limit N]` | (added 2026-08-11) the third pre-registered statistic, (b) **membership**: every emitted walk must satisfy C1∩C2∩C4∩C5. Bar **100%** — a single failure is a first-order finding. This is the *second language* for that check, so its value is that it shares no code with the sampler: the predicates are transcribed from [SPECIFICATION.md](SPECIFICATION.md) §C1/C2/C4/C5 and it uses only `verify.py`'s own rule-derived helpers (`_partner`, `hamming`, `compute_comp_dist`), all gated at import against the spec literals. Before reporting anything it (i) self-tests the transcription (partner is an involution; exactly 8 self-reverse hexagrams; `partner(63) = 0`; the C5 target sums to 63; `compute_comp_dist(KW) = 776`; King Wen itself is accepted) and (ii) runs a **positive control per constraint** — each control targets one of C1/C2/C4/C5 and the run aborts unless that constraint's own predicate fires (a control may break others too: on King Wen the C1, C2 and C4 controls also break C5, and a C2 break necessarily changes C5's histogram; "breaks exactly one" until 2026-10-22, CX-35V-J), which is what separates a working checker from one that says MEMBER to everything. Two checks beyond the prereg: the engine-recorded `cd=` is independently recomputed (`cd = compute_comp_dist(S)/2 − 1`, the −1 being the C4-pinned `(63,0)` pair), and duplicates are detected. `--t3-membership-limit 1000` on one stream reproduces exactly the pre-registered spot-check leg in a fraction of a second. Full census: **≈149 MB peak RSS** for 10⁶ draws, the one figure that reproduced across every measurement condition; wall ranged **60–98 s** depending on what else the box was doing and is **not** a reproducible figure — see §"Analyses over large artifacts", which records two successive wrong answers about it *(2026-10-01, Codex R12b #12: a duplicate walk is now a failure, not only a printed count. Two identical draw lines used to exit 0; under the uniform null over ≈1.1 × 10³⁹ walks a repeat among 10⁶ draws is not expected, so a duplicate means a copied stream or a reused seed.)* |
| `python3 verify.py --g-structure C2ON_LOG C2OFF_LOG` | (added 2026-08-11) structure of the **full-31 G distribution** from two enumerator logs carrying `G_HIST` lines — C2-ON (C1&C2&C4) and C2-OFF (C1&C4). Re-derives the moments as exact rationals, checks every bin is divisible by 48, and on the C2-OFF side runs the sharp identities: `G_HIST_WSUM == 128 · G_HIST_TOTAL` exactly, and `P(G ≤ 95)` equal **as a rational** to the closed-form null `641983711307479/7919632354008375` — the same constant `--check-null-g` derives from scratch, so this is a cross-instrument agreement rather than a restatement. Then a convolution printout (`q^(1/m)` coefficient tails for 14 values of m) — an analysis printout, not a gate: its `VERDICT: no m truncates` line is printed unconditionally, it addresses i.i.d. m-fold sums only, and for m ∈ {2,3,4,6,7} the inspected coefficient window (degrees 30–34) lies inside a legitimate m-th root's support (span 216), so what it can show is that no i.i.d. m-fold convolution with m ≥ 8 fits — consistent with a permutation statistic (sampling without replacement). **Scope:** this says nothing about prefix-G g48-invariance; a quotiented run cannot test the assumption its own quotient makes. Analysis is instant and reads only the logs; producing them is not — see §"Analyses over large artifacts" |
| `python3 verify.py --check-t5-c3 SOLUTIONS_BIN CHUNKS_DIR` | (added 2026-08-20) independently recomputes `c3_total` for **every** record of the T5 mega-sample and compares it against the parquet that the `solve.py` pipeline produced. The two routes are disjoint: this one uses `C3 = 16 + 8·G` over the 12 complement-couples' **slot gaps** (machine-checked in [lean/C3Decomposition.lean](../lean/C3Decomposition.lean)) — slot map only, no transition walk, no path, orientation-independent — while `solve.py --compute-stats` walks the ordering. It exists because T5's load-bearing figure, `P(C3 ≤ 776) = 12.1288%`, came out of a single pipeline, and a pipeline agreeing with itself is not a check. All 1,000,000 records, never a subsample; ~5 s. Verdict `T5_C3_AGREE=PASS`/`=FAIL`, matched with `grep -qx`; a single swapped pair-index in one record is caught and its index printed. **The one non-stdlib mode:** it imports `numpy` and `pyarrow` function-locally to read the parquet; on a host without them it stops with `T5_C3_AGREE=ERROR` rc 2 naming the missing module (measured with `python3 -S`), and a run that compares **zero** records — a header declaring 0 beside parquet chunks holding 0 rows — is `T5_C3_AGREE=FAIL zero records compared -- nothing was verified` rc 1, not the `T5_C3_AGREE=PASS` rc 0 it was until 2026-09-03. **Scope: `verify.py` imports nothing from `solve.py`, so this is IMPLEMENTATION-independent — but both are Python, so it does NOT discharge the two-LANGUAGE half of the cross-check gate.** *(Input form, measured 2026-09-21: until that day this mode opened `SOLUTIONS_BIN` raw only and answered `T5_C3_AGREE=FAIL bad magic in …` rc 1 on a gzip-framed artifact — the default form, and the one every other record-reading mode of this file accepts. It now streams through `gzip.open` when the two-byte magic is `1f 8b`; on the repo sample with its own `--compute-stats` chunks it prints `T5_C3_AGREE=PASS`. Pinned by `tests.py::TestP2GzipInputIsTheDocumentedInput`.)* *(Same day: a missing or unreadable `SOLUTIONS_BIN` is `T5_C3_AGREE=ERROR cannot read PATH: …` rc 2 — the `ERROR` value this row already documents for a missing module; until then it was a `FileNotFoundError` traceback with no token. Pinned by `tests.py::TestMissingInputIsRefusedNotCrashed`.)* *(2026-10-01, Codex R12b #11: the header's format version is now checked, with the reserved bytes — anything but version 1 with zero reserved bytes is `T5_C3_AGREE=FAIL`, exit 1. It was printed and never compared, so a version-2 header still passed.)* *(2026-10-03, Q-930: the T5 two-language agreement is one-language by decision. The T5 check is `verify.py --check-t5-c3` against the `solve.py` pipeline's parquet, and no C-side per-record export will be built.)* |
| `python3 verify.py --check-layer-sidecars DIR` | the per-layer SIDECARS (`f1c5_layer_stats_KK.json`): two *independent* marginal decompositions (`marginal_last_mass` by terminal pair, `marginal_rid_mass` by boundary-residue id) each summing to `mass_total`; histogram totals against `n_entries` / `n_masks − n_empty_masks`; `mass_total` inside its own value-histogram bounds; `n`/`b0`/`pl_hash` agreement with the manifest; and the layer-to-layer **sha256 lineage chain** (`input_sha256_decompressed[k] == own_sha256_decompressed[k−1]`). Reads **only** the small JSON sidecars — no layer-file I/O, so it costs nothing and works long after the campaign VM is gone. Recomputes no masses. With a manifest, the highest sidecar must be its `last_complete_k`: a set whose top sidecars are missing fails, however many links it walked |
| `python3 verify.py --recount-finite` | the **finite record-mode and wrap/parity tallies**: TR-5's 48-of-720 σ(KW) validity classification (each image checked from the constraint definitions, not by group membership; all 672 invalid images fail C1 first), 24 records / 23 twins, TR-6's 15 linear and 16 circular parity-class alternations, 30 transition-parity switches, the odd wrap distance 3 and the circular 16-of-64, the 82,818,450 arrangement count (DP and closed form), TR-7's rotation counterexample (21 of the 31 non-identity pair-slot rotations violate C3 and 10 survive; rotate-4 888, rotate-16 1240, maximum 1320, also printed as `KW_ROTATIONS_VIOLATING_C3=`, `KW_ROT4_C3=` and the like, from both of this file's C3 routes) and the 56 hexagrams with rev = partner (`REV_EQUALS_PARTNER_COUNT=`). The rev/partner leg has a second instrument in C, `./verify --rev-partner`: it shares no code with this file, reads nothing, and prints the same `REV_EQUALS_PARTNER_COUNT=` and `REV_FIXES_ALL_PAIRS=` lines. One `[ MATCH]` / `[*FAIL*]` line per gate; exit 0 iff every gate matches. Seconds; reads no `solutions.bin`. (Row added 2026-11-14, CX-37C-W: until then the mode was named only in passing.) |

The C-side sibling, **`verify.c`** (same independence discipline: no `solve.c` header, no shared traversal, no copied table of *results* — the King Wen **input**
`KW[64]` is deliberately the same 64-entry literal in `solve.c`, `verify.c` and
`verify.py`, an acknowledged data-level closure anchored externally, not an
independence claim; `verify.c`'s header says so in the same words), recomputes the engine's per-layer
*plain* masses with a plain, non-quotient layered DP **on the true full-31
instance** and compares against the run.out rows — agreeing at every layer
within its memory reach (the plain state space grows ~16× per layer, so it
exhausts long before k = 31; it is corroboration, **not** the independent
full-scale recomputation §10(vi) asks for). Run as `./verify RUN.OUT [max_layer]`. A first argument that begins with `--` and is not one of `verify.c`'s modes is refused with exit 2 and a `VERIFY_C_ARGS=REFUSED` line before any file is read; name a run log whose name begins with `--` as `./NAME`.

## Analyses over large artifacts — reproducible *at a stated price*

*Added 2026-08-11 (task #213 C). Read this before citing `--t3-stats`,
`--t3-membership` or `--g-structure` as "reproducible".*

Three analyses used to exist only as scripts in the private staging repo. The
numbers they produce were published; the method was not runnable by anyone
outside the project. **A script in a private repo does not make a public number
reproducible** — that was the whole of the #213 debt, and moving the *analysis*
into `verify.py` is what pays it down.

What moved is the analysis, not the data. The inputs are large and remain
privately held, so each mode takes an **artifact path from the caller**. That
is an honest promise only if the reader is also told how to *generate* the
artifact and what that costs, so both are stated here and in each flag's
`--help`:

| mode | input artifact | how it is generated | measured cost to generate |
|---|---|---|---|
| `--t3-stats`, `--t3-membership` | the T3 exact-uniform draw sample: 16 streams × 62,500 draws = 10⁶ draws (~107 MB gzipped) | one KC-sampler invocation per stream — arguments `--kc-sample <f-dir> 62500 <seed_i> --kc-record --kc-ooc --kc-cache-mb 384`, with `SOLVE_F1_OOC_READ_MB=1`, against the Stage F **f-ladder** — the sixteen `<seed_i>` values are **published below**, so this is a runnable recipe rather than a template. **On `main`** since 2026-07-17 — see the corrected branch note below the table *(this cell read "Not on `main`" until 2026-09-11; the prose note was corrected and the table row was not, so the page contradicted itself in two places)* | **≈12.6 h wall** on one 16-core VM (16 lanes, a 4 TB SSD-backed f-disk) against a **3.29 TB** f-ladder — plus building the branch that carries the sampler. Seed-deterministic: the same seeds, f-ladder and binary regenerate the same draws — and **the seeds are now published** (§"The sixteen T3 seeds" below), so that promise is checkable instead of asserted |
| `--g-structure` | two full-31 enumerator logs carrying `G_HIST` bin lines — one C2-ON (base C1∩C2∩C4), one C2-OFF (base C1∩C4) | two full-31 `solve --f1-c3-hist --f1-pairs 31 --f1-out-of-core DIR` runs, the C2-OFF one adding `--no-c2` (all on `main`; see [SOLVE_C_CLI.md](SOLVE_C_CLI.md) §`--f1-c3-hist`) | **23,054 s** (C2-ON) and **39,003 s** (C2-OFF) on 128 threads — see the cost caveat below the table |

**Branch note (T3 sampler).** 🔴 **CORRECTED 2026-09-11.** This note read *"The `--kc-*`
subcommands are **not on `main`**. They live in `solve.c` on the published branch
`v4-compiler`, which [BRANCH_REGISTRY.tsv](BRANCH_REGISTRY.tsv) classes as a
*snapshot* — a frozen working branch, not the authoritative corpus, and not
something to cite for claims."* **The `--kc-*` subcommands ARE on `main`** and
have been since **2026-07-17**; measured at the correction,
`git show origin/main:solve.c | grep -c -- '--kc-'` returns **563** at `92516f8d`. *(Stated with its sha deliberately: the first pass wrote 562, measured at `a2a7054d`, and the very commit carrying the correction moved it to 563 — a bare count is a claim with a hidden timestamp.)* The note was
accurate when written and nothing propagated the merge back to it, so for weeks it
sent a reader to a snapshot branch for a surface that was in front of them — and
told them not to cite the only copy it named. Regenerating the T3 sample needs no
checkout of another branch, and the ~12.6 h of compute is the whole cost.
*(A second correction, 2026-09-11, found by F-5 round 5: the first pass at this note left the
original sentence — "Regenerating the T3 sample therefore costs a checkout and build of that branch
on top of the ~12.6 h of compute" — standing immediately after the sentence that refutes it. Two
adjacent sentences said opposite things. A correction that does not delete what it corrects is not a
correction.)* The arguments above are deliberately
written **without** a `solve` prefix: an invocation form would assert that the
command runs against this ref's binary, and it does not.
⚠ **[CORRECTED 2026-09-21 — the sentence immediately above is the THIRD survivor of the same
stale claim, and it contradicts the two corrections that precede it.** If the `--kc-*` subcommands
are on `main`, the command does run against this ref's binary; measured on a fresh build of
`b2f6ac51`'s `solve.c`, `solve --kc-sample` prints `Usage: solve --kc-sample DIR [args] … [--kc-record]`,
i.e. every argument in the recipe is accepted here. The no-prefix rendering was a rationale for a
state that no longer holds; it is left as written, per this file's own rule that a correction records
rather than rewrites. The same stale claim was also carried by `verify.py` itself — in the `--t3-stats`
and `--t3-membership` `--help` text and in the `GENERATING THE INPUT` block both modes print at
runtime — and was corrected in code the same day; `tests.py::TestCliHelpDescribesTheCode` now
asserts that those three texts say "on main" only while `solve.c` literally dispatches `--kc-sample`.]**

**The sixteen T3 seeds (published 2026-09-01).** Until today the generation recipe above carried
only a `<seed>` placeholder and no seed value appeared anywhere in this repository — so a
replicator could spend the stated ~12.6 h against the 3.29 TB f-ladder and obtain **a different
million draws**, while this section promised the opposite. The seeds were hash-committed before
the first recorded draw (private pre-registration `PREREG_F_CATALOG_T1_T4_2026_08_06.md` §3); what
was missing was publication, not determinism. This closes that gap for the same reason the section
opens with: *a script in a private repo does not make a public number reproducible*, and a seed a
replicator cannot see is the same defect one level down.

**Derivation convention (A-4), so the table is self-checking.** Stream `i` (0–15) has seed string
`ROAE-A34-MEGASAMPLE-2026-08-06/stream-<i>`, and its `uint64` seed is the **first 8 bytes,
big-endian, of that string's SHA-256**. Recompute all sixteen without trusting this table:

```sh
python3 -c 'import hashlib
for i in range(16):
    s = "ROAE-A34-MEGASAMPLE-2026-08-06/stream-%d" % i
    print(i, int.from_bytes(hashlib.sha256(s.encode()).digest()[:8], "big"))'
```

| stream `i` | `uint64` seed | SHA-256 of that stream's RAW (uncompressed) `.out` |
|---|---|---|
| 0 | `9669408800517721104` | `e832639eb0f13634c2d57dd3e5225497490053173258c8ddf35439d7b029b878` |
| 1 | `6242241442386181616` | `bb4422881da274f843447a055cc9d89564d045ae2d29d11b72243001f6b9f75f` |
| 2 | `1416358277983929375` | `53d1029227ad7e4880df85819d0aa81b8109845660cef9f2bdaf0190c15a6a75` |
| 3 | `4646029019256462395` | `bcb19f5775b4c2cf64c26748881d3bed18ce1ea39d543a2ce6ed763768312e5a` |
| 4 | `10132470525042148459` | `ec75437bee24937d85860e181511afedca9632dc52643761f84c395b15f25667` |
| 5 | `5461764689074339727` | `c9d36ea1004cf5d46ae74b556e753a95960181401285c7c7ea3d99ac40c07f1f` |
| 6 | `5499611017164625166` | `5412b8bf7a1aee48597fc1e2b876b795108a933c605ccd5d2f07960c6873ac65` |
| 7 | `13711452108361363374` | `b15bb27dc29fa1640ba30a5b2a7940e347b5963cd0f7b82e18e57125301d7096` |
| 8 | `1690275703773005641` | `92d673b3d78304ce775d10f0e839bc13786a2ab49cae1bcf660c2105d7dcb975` |
| 9 | `7786930182613696262` | `317310fd82eecd4f1a7c971ef65e9dc38e62ba4b6c4dd8151660157df93a138b` |
| 10 | `2270373624679916037` | `d3e2158191965cffc295e77ece87695f21223953273285d1b1d4e429f774e007` |
| 11 | `12452849671881695376` | `7121dbaf5fe9c4cb692d0480960d287827c59d20550fe8fdfc9cee9e7b3d4c05` |
| 12 | `12023112334724232975` | `ec9f9c75a95bc9f373eb310e4d769342daee66aeecfbea8e01f36d46eb95c169` |
| 13 | `18396732811704272006` | `c72acc338db7b6adde2fcb7d5a3b3bd3c430fc05f3b20cb57f0f4c3c572d539c` |
| 14 | `3818886581895625039` | `fe3790886dff1dd281a01124089dd811c7b78ec000096474e76fccc297e2e74c` |
| 15 | `1763809942541937727` | `620027c5a0ac66b7ca3f5fde365f49b90e8c2281a6d162cc88aef3148b0afe35` |

The third column lets a regenerated stream be checked byte-for-byte without access to the archived
sample: run the stream, `sha256sum` its raw stdout, compare. (The archive stores the streams
gzipped and carries the same digests in its own `RAW_SHA256.txt`; verify with
`gzip -dc t3_stream_<i>.out.gz | sha256sum`.)

**Truncation provenance.** The pre-registration froze 16 streams × **625,000** draws (M = 10⁷).
Before any T3 stream started, the prereg's own frozen truncation clause was exercised — measured
throughput extrapolated M = 10⁷ to ~10–14 days wall, past both the committed wall bound and the
cost band — and all sixteen streams were cut to an **equal** 62,500 each (M = 10⁶). Seeds, command
and every decision rule were unchanged, and no draw was ever discarded selectively; an
equal-length prefix of an exact-uniform iid stream is exact-uniform iid. So the 62,500 above is
the clause being exercised as written, not a discrepancy with the pre-registration.

**f-ladder identity.** The draws descend the Stage F ladder recorded by the run's own
`[kc-ooc] opened` line as `n=31 layers=0..31 kind=f format=v2` (3.29 TB, Premium P50). A
regeneration against a *different* f-ladder is not a reproduction of this sample, however the
seeds are set.

**Cost caveat (`--g-structure` inputs).** Those two figures are each the
**final attempt's** reported wall. Both runs were checkpoint/resumed across Spot
evictions — the C2-OFF log on hand begins with `RESUME from last complete layer
k=16`, so its 39,003 s covers layers 17–31 only. They are therefore **lower
bounds** on from-scratch cost, not the total. For scale, the C2-ON run's
first-attempt-start to final-exit span was ≈33.6 h.

Analysing an artifact you already have is cheap by comparison. Measured
2026-08-11 with `/usr/bin/time -v` on the project's 2-vCPU orchestrator VM
(2 vCPUs, AMD EPYC 9V74, the two vCPUs being SMT siblings; Python 3.12.3),
over the same 10⁶-draw sample:

| analysis | peak RSS — reproducible | wall — band, not a figure |
|---|---|---|
| `--t3-stats` | 22,740–23,084 kbytes (≈22.9 MB), 7 runs | ~3–5 s — load-dependent |
| `--t3-membership`, full census | 148,844–149,092 kbytes (≈149 MB), 7 runs | ~60–100 s — load-dependent |
| `--g-structure` | not measured | not measured |

**Peak RSS is the reproducible figure. Wall is not — quote it only as an order
of magnitude.** This section has now been wrong twice about wall, in opposite
directions, and both errors are recorded here rather than replaced quietly:

1. It first published a bare **"82 s"**. Five identical full-census runs spanned
   **76.9–97.9 s**, so a single number was never right.
2. It was then rewritten to publish that band and to assert the spread was
   intrinsic — *"the spread is in user CPU time … a quieter machine will not
   remove it."* **That was also wrong.** Independent re-measurement on a genuinely
   idle box returned **60.6–61.2 s at 99 % CPU**, below the whole published band.
   A quieter machine did remove it. The "carrying no workload but the runs
   themselves" claim was simply false: several agents were writing to this
   two-vCPU box concurrently while those numbers were taken, and the two clusters
   near 78 s and 96 s are that contention, not a property of the workload.

The lesson generalises past this file: **a wall-clock figure measured on a
2-vCPU shared-tenancy box while anything else runs is not a measurement of the
program.** Peak RSS reproduced across every condition — 0.17 % over the noisy
runs, and the independent idle runs landed inside the same band — so RSS is what
this section stands behind. Re-measure either mode yourself with `/usr/bin/time -v` in front of the
documented command — the input directory is the one described in the table
above.

So the cost of reproduction is dominated entirely by regenerating the input, and
that is the number a reader needs.

**Independence is unchanged.** These modes import nothing from `solve.c` /
`solve.py` / `roae.py` / `sat.py`, exactly like the rest of this file. The
membership evaluator is the sharpest case: its *only* value is that it shares no
code with the sampler whose output it judges, so its predicates are transcribed
from [SPECIFICATION.md](SPECIFICATION.md) and `partner` is re-derived from the
stated rule (reverse; complement for the self-reverse hexagrams) rather than
copied from any table. It reuses `verify.py`'s own rule-derived helpers, which
are gated at import by `_verify_tables_against_rules()` against the
SPECIFICATION.md literals — the same clean-room derivation, not a shortcut
through the engine. Importing an engine helper here would destroy the property
that makes the check worth running; the source carries that warning too.

**What these modes do not establish.** `--t3-stats` (a) tests uniformity of the
**rank stream**, i.e. the unrank path — not uniformity over the solution space
in any richer sense; a PASS licenses the rank stream — duplicate walks are
counted and printed but do not fail the verdict (`failed` folds in the predicate,
structural and `cd=` legs only), so a sample of two distinct walks repeated 800×
passes — and says nothing about whether a particular downstream observable is
well-behaved. *(2026-10-01, Codex R12b #12: no longer so — `--t3-membership` now fails on any duplicate walk, and `--t3-stats` prints no PASS on any population but the pre-registered 16 × 62,500 draws, so that 800× sample fails both modes; the `failed` verdict described here is `--t3-membership`'s.)*
`--g-structure` says nothing about prefix-G g48-invariance, because a quotiented
run cannot test the assumption its own quotient makes.

## The independent method (`--recount`)

Two methods, deliberately unlike the symmetry-quotient DP:

1. **Exhaustive backtracking** (no memoization, no DP table, no symmetry):
   place the pairs one at a time in every order and both orientations, prune
   only on the published boundary rule (Hamming distance ≠ 5), count the
   complete leaves. This is as primitive and independent as it gets, and is used
   both for the small-n `--enumerate-reference` check and to cross-validate the
   recurrence.
2. **Plain layered subset DP** (a *counting recurrence*): state = `(placed-pair
   mask, last-exit hexagram)` → exact big-integer count; a transition places any
   unused pair in either orientation iff the boundary distance ≠ 5 (C2). It
   stores **every** mask (no canonical-representative collapse), so a
   quotient/canonicalization bug **cannot** be shared with `solve.c`. Only two
   popcount layers are ever live; peak memory is ~24 MB.

All arithmetic is exact Python big integers. The two methods are shown to agree
exactly on small prefixes (k = 3..7) before the recurrence is trusted at U1/U2/U3.

## Match table (from `python3 verify.py --recount`)

Every quantity below carries a **published** value and an **independent** value
computed by the method named; ✓ = exact match.

### Target 1 — small-n structural facts

| quantity | published | independent | match | method |
|---|---|---|---|---|
| Canonical partner-pairing == 32 published KW pairs | (equal sets) | equal | ✓ | derive `partner()` orbits, compare |
| KW is a permutation of {0..63} | true | true | ✓ | flatten published pair table |
| C1: every KW pair is {h, partner(h)} | true | true | ✓ | recompute `partner()` |
| Within-pair distance multiset (32 pairs) | {2:12, 4:12, 6:8} | {2:12, 4:12, 6:8} | ✓ | popcount within each pair |
| XOR-product set {h ⊕ partner(h)} | {12,18,30,33,45,51,63} | same | ✓ | XOR within each pair, dedup |
| KW difference-wave D(S), 63 transitions (C5) | {1:2,2:20,3:13,4:19,6:9} | same | ✓ | popcount along KW |
| KW between-pair boundary multiset, 31 boundaries (reduced-C5 B0) | {1:2,2:8,3:13,4:7,6:1} | same | ✓ | popcount at 31 boundaries |
| KW C3 complement-distance sum (×64 integer form) | 776 | 776 | ✓ | Σ\|pos(h)−pos(comp(h))\| |
| C2: no distance-5 adjacency in KW | true | true | ✓ | popcount |
| C4: KW starts (63, 0) | true | true | ✓ | read s₀,s₁ |
| \|symmetry group C_S₆(rev)\| | 48 | 48 | ✓ | keep perms commuting with reversal |
| group fixes {0,63} + is Hamming-isometric | true | true | ✓ | check on all/subset |
| distinct induced pair-permutations (record group S₄) | 24 | 24 | ✓ | induce on 32 pairs, dedup |
| King Wen orbit size at record level (KW + twins) | 24 | 24 | ✓ | apply 48 bit-perms, canonicalize |
| King Wen record-level twin count | 23 | 23 | ✓ | orbit − KW |

### Target 2 — reduced-rung C1∩C2∩C4 union counts (TR-11 Verification Guide §4a)

| rung | published | independent | match | method |
|---|---|---|---|---|
| U1 = 9 pairs {3.0,3.1,3.2}@0 | 63,366,144 | 63,366,144 | ✓ | counting recurrence |
| U1 (same), second method | 63,366,144 | 63,366,144 | ✓ | raw exhaustive backtracking |
| U2 = 12 pairs {6.0,6.1}@0 | 1,961,990,553,600 | 1,961,990,553,600 | ✓ | counting recurrence |
| U2 closed form 12!·2¹² | 1,961,990,553,600 | 1,961,990,553,600 | ✓ | closed form |
| U3 = 13 pairs {3.0,4.0,6.2}@63 | 39,239,811,072,000 | 39,239,811,072,000 | ✓ | counting recurrence |

⚠ *(Dated note, added 2026-11-24, Q-1096, CX-37G-W.)* U1's 63,366,144 is also proved in Lean 4 (`lean/RungAnchors.lean`, `rung9_c142_card`). That proof is not a row of this table: `verify.py` does not run Lean.

**Result: every quantity RE-COUNTED HERE reproduced its published target EXACTLY,
0 mismatch** (rerun `python3 verify.py --recount` to regenerate the full table; exit 0
requires every re-counted target to match AND at least one target to have been
re-counted — the six large C5 rungs that exceed this host are reported as
`RECOUNT_NA` in the machine-readable summary, not silently folded into the claim).
Peak RSS ~24 MB for the tables above; wall time dominated by the 63 M-leaf U1
backtracking and the n = 16 budgeted DP.

### Target 3 — reduced-rung C1∩C2∩C4∩**C5** ladder (TR-11 §4b; added 2026-07-21)

| rung | published | independent | match | method |
|---|---|---|---|---|
| n=9 `{3.0,3.1,3.2}@0`, B0 = (2,5,0,2,0) | 26,112 | 26,112 | ✓ | B0 re-derived by §5 Step-1 DFS, then plain budgeted (mask, last, p) DP |
| n=13 `{3.0,4.0,6.2}@0`, B0 = (1,6,0,6,0) | 2,063,395,607,040 | 2,063,395,607,040 | ✓ | same |
| n=16 `{4.0,6.0,6.1}@0`, B0 = (1,8,1,6,0) | 267,765,117,419,520 | 267,765,117,419,520 | ✓ | same |

The larger rungs (n = 20–28) remain out of pure-Python reach on a light host (n = 18 and 19 fit — [REPRODUCE.md](REPRODUCE.md); Codex final review, F09-H02#3)
(the budget dimension multiplies the state count by thousands); they are covered
by the engine's own 4/4 cross-mode ladder (TR-11 §8), not by this instrument.

## Two published-recipe defects this instrument surfaced (both fixed)

1. **The reduced-C5 rung definition was under-specified (F-3, fixed in TR-11
   v1.2, 2026-07-20).** As originally published, the recipe said to retain
   states whose boundary multiset was a *sub-multiset* of King Wen's — under
   which the 13-pair rung counts 38,492,859,594,240, **not** the published
   2,063,395,607,040 — and the per-rung target budget vector lived only in
   `solve.c`'s private `f1c5_unions[]` table. TR-11 §4b/§5 now publish the
   ordered pair lists, the per-rung `B0` targets, and the exact-match rule; the
   Target-3 checks above run against the corrected public recipe, with `B0`
   re-derived rather than copied.
2. **The full-31 `B0`-coincidence claim was false (fixed in TR-11 v1.8,
   2026-07-21).** TR-11 §5 claimed the Step-1 first-completion DFS reproduces
   King Wen's boundary multiset at full 31. Both this file's Python and
   `verify.c`'s C implementation of the published recipe return (2,7,13,8,1)
   against KW's (2,8,13,7,1): at full 31 the budget is **defined** as KW's
   multiset, not derived via Step 1. No published number was affected — the
   engine uses KW's multiset — but the documented derivation was wrong, and an
   independent instrument is what caught it.

## What the records path actually enforces (A3 audit, 2026-08-01)

An adversarial audit asked a narrow question of `verify.py [solutions.bin]`: for
each of C1–C5, is the predicate the code tests **logically equivalent** to the
formal statement in SPECIFICATION.md, or has it drifted? Four defects in the
instrument itself, all now fixed:

1. **C4 was only half-checked (the serious one).** SPECIFICATION.md C4 is two
   conjuncts — `s₀ = 63` **and** `s₁ = 0` — but the code tested only the *pair
   index* (`first_pair != START_PAIR`), never the orientation bit. Because the
   2026-07-26 retraction established that complementation `x ↦ x ⊕ 63` is an
   exact symmetry of C1∩C2∩C3∩C5 (machine-checked, `lean/KingWen.lean`), **no
   other check in the file could compensate**: a record encoding `comp(KW)` —
   which opens (0, 63) — passed C1, C2, C3 and C5, passed the index-only C4, and
   printed `VERIFY PASS`. The check had been silently leaning on the
   enumerator's hardcoded `seq[0]=63; seq[1]=0`, which is precisely the
   invariant an *independent* verifier is not entitled to assume — its job is to
   catch enumerator bugs, not inherit them. A correct oriented predicate already
   existed in `--recount-finite`'s `classify()`, but not on the records path.
   Now tested in spec form. *(No canonical artifact was ever affected: `solve.c`
   pins the orientation, and the format's dedup rule keeps the byte-wise smallest orient variant
   among those a run inserted ([SOLUTIONS_FORMAT.md](SOLUTIONS_FORMAT.md) §Deduplication semantics). The defect was a latent false-PASS, not a false
   result.)*
2. **The reference tables were self-verifying.** `PAIRS`, `KW_DIST` and
   `KW_COMP_DIST` are all derived from the `KW` literal at the top of the file,
   so a corrupted `KW` table would silently redefine C1 and C5 and then check
   every record against the corruption — accepting violating records and
   rejecting compliant ones, consistently. The rule-derived cross-checks existed
   but were reachable only via `--recount`. They are now an **import-time gate**
   (`_verify_tables_against_rules()`): KW is a permutation of {0..63}; `PAIRS`
   equals the `partner()`-derived canonical pairing; every pair is
   partner-exact; the difference-wave multiset equals SPECIFICATION.md C5's
   literal `{1:2, 2:20, 3:13, 4:19, 6:9}`; `cd(KW) = 776`. Explicit raises, not
   `assert`, so they survive `python3 -O`. *(Added 2026-10-02, GATES-06: those checks are blind to 9 of the 32 single pair-block orientation flips, and `decode()` reads each pair's orientation from `PAIRS`, so a flipped block would silently reverse that pair in every decoded record. The gate now also pins the literal's exact order and orientation by sha256 of `bytes(KW)`; all 528 pair-block transpositions and flips are refused at load (`tests.py::TestQ944Gates06KwPin`). The pin is a checksum of the same literal, not an independent derivation of the order.)*
3. **Reserved fields were unchecked.** SOLUTIONS_FORMAT.md specifies `bit 0:
   unused, always 0` per record byte, and header bytes 16–31 `MUST be zero`.
   Record bit 0 is masked out of the canonical sort key (`& 0xFC`) but *does*
   participate in the full-byte dedup tie-break, so a set bit 0 breaks
   byte-exact reproducibility between two otherwise-conformant implementations.
   Both are now counted as format errors — counted rather than raised, so the
   record-level verdicts are still reported alongside them.
4. **King Wen's presence was print-only.** `King Wen: YES/No` was never folded
   into the exit status, so on a complete canonical its absence — a real defect
   — was visible only to an operator reading the line. The default is correct
   and unchanged (an individual shard legitimately need not contain KW); the
   new **`--expect-kw`** promotes presence to a hard requirement for runs over a
   complete canonical. *(2026-09-02, code batch V-1:)* the records pass now also
   prints whole-line tokens — `VERIFY=PASS|FAIL`, `KW_PRESENT=YES|NO`,
   `KW_REQUIRED=YES|NO` — and a PASS without King Wen says so in its own
   sentence, so the SCOPE of a default PASS is machine-readable (`grep -qx`)
   rather than inferred from prose. The default itself is unchanged.

Found sound and unchanged: **C2** (all 63 linear transitions, correct range, no
spurious wrap-around); **C3** (`Σ|pos(v) − pos(v⊕63)| ≤ 776`, the ceiling
anchored to the spec literal); **C5** (exact multiset equality, which also
forces the d=5 count to zero); **C1**'s permutation property (`pidx < 32` +
each pair used exactly once + disjoint partner-pairs); header/framing; the
chunk-boundary stitching (adjacent-pair sortedness ⇒ global sortedness, no
off-by-one at the seams); the gzip path; and the `& 0xFC` dedup key, which is
correct rather than over-strict because the format collapses orientation
variants by design. `verify.c` was not part of this audit: its records path, `--check-artifact`, has its own section below.

All four fixes are covered by regression tests in `tests.py`: `comp(KW)` must
FAIL on C4 **alone** (it passes C1/C2/C3/C5 — a live executable demonstration
of the Complement Z₂ symmetry theorem), a bit-0-tampered record and a nonzero
header reserved field must FAIL on format, `--expect-kw` must fail when King
Wen is absent, King Wen itself must still PASS, and the table gate must reject
a corrupted `KW`. That last fixture is chosen so **only** the C5 gate can catch
it: swapping pair-blocks 1 and 2 leaves cd exactly 776 (the C3 anchor is
blind), leaves the pairing set unchanged (the C1 gate is blind), and introduces
no d=5 transition (a C2-style check is blind).

*Audit provenance: the same drift was found independently twice — by Fable on
2026-07-30 (fixes held for the commit window) and again by a fresh probe on
2026-08-01 that was given no knowledge of the first. Two independent
rediscoveries of the same defect set, with the second adding the header
reserved-field item, is the cross-model control the review protocol asks for.*

## The repr(k) oracle in C: `verify.c --check-repr`

`./verify --check-repr FILE [N] [OFFSET]` is the same instrument as
`verify.py --check-repr` above, in C, because Python cannot cover 1.78×10⁹
records: the underlying search is a DFS per record and its cost is heavy-tailed.
It is written independently of the Python version as well as of `solve.c` — same
definition from [`lean/RecordConvention.lean`](../lean/RecordConvention.lean),
built on `verify.c`'s `KW[]` (the shared input literal — see the independence note
under the mode table), its own `build_pairs()` and `hamming()`, with the C5
budget re-derived and asserted against `[0,2,20,13,19,0,9]`. Reads gzip or plain
via zlib; skips to `OFFSET` by reading rather than seeking, so a short read is
distinguishable from EOF at the target rather than silently landing elsewhere.

The two implementations agree with each other on King Wen's key, and both
reproduce King Wen from it. Negative controls fire in both: a flipped orientation
bit is caught, and reversing the DFS child order to 1-before-0 yields a strictly
*greater* record — which is what makes the lexicographic-minimum claim
non-vacuous rather than merely "some valid completion was found".

✅ **The C3 gap recorded here was closed 2026-09-02, in this implementation and
its Python twin together.** `vc_repr_of_key` previously applied the forced opening,
the HD-5 exclusion and the C5 budget only, so a key whose pair sequence has
`C3 > 776` was completed rather than reported `INCOMPUTABLE`: `./verify --check-repr FILE`
(the fixture as `FILE`) printed `AGREE=1`, `INCOMPUTABLE=0`, `CHECK_REPR=PASS`, rc = 0 on the `C3 = 1080`
fixture. It now applies a C3 pre-filter before entering the DFS and returns no
completion, giving `INCOMPUTABLE=1`, `CHECK_REPR=FAIL`, rc = 1 — byte-identical
verdict tokens to `verify.py` on the same fixture. The controls in the paragraph
above could not have shown the original gap, for the same structural reason the
`--check-artifact` controls table could not: each perturbs a record until an
*existing* check fires, and there was no C3 check to fire. That is why the
replacement control asserts a **token** (`INCOMPUTABLE=1`) rather than the mode
verdict — `CHECK_REPR=FAIL` alone would have been satisfied by a record that failed
for an unrelated reason.

Same verdict vocabulary and the same scope caveat as the Python mode: it checks
the records it reads. Spread coverage with several `OFFSET` values instead of
enlarging `N` at one position.

The model-level theorem these oracles complement is
[`lean/PruneReprFC.lean`](../lean/PruneReprFC.lean); as everywhere in this tree,
that proof is about the model and the bridge to the shipped binary is carried by
prose plus runtime gates, not by the proof.

## The Route B engine: `verify.c --ie-count`

`./verify --ie-count` recomputes \|C1∩C2∩C4∩C5\| by classical signed inclusion–exclusion over
subsets of the 31 free pairs: N = Σ_S (−1)^(31−|S|) W(S), where W(S) counts repetition-allowed
31-step walks over S with the d ∈ {1,2,3,4,6} boundary predicate and class budgets capped at
KW's boundary multiset (2,8,13,7,1). DP state is `(last hexagram, budget vector)` — no mask,
<1 MB per thread. The 24-element record group enters only as a startup-re-verified
subset-enumeration lemma (W(gS) = W(S)); `--ie-no-quotient` disables it. Arithmetic: three
passes modulo the largest primes below 2⁶³ (Miller–Rabin-proven at startup), CRT-combined; on
small instances the mod-2⁶⁴ wrap pass cross-checks the mod-p path exactly. Spot-safe chunk
checkpointing (`--ie-checkpoint`; a checkpoint row failing its hash refuses the resume,
`IE_CHECKPOINT=CORRUPT` rc 1); `--ie-negctl` is a must-differ negative control — **enforced, not
narrated**, see the option synopsis below for `IE_NEGCTL=INAPPLICABLE` / `NO_TARGET`; `--ie-probe NSAMP`
sizes a full run. Every run ends with a `compare :` line and `IE_COMPARED=0` or `=1`: a full-31 run with
no pins, or with `--ie-pin-c6c7` as its only pins, auto-compares to the published exact and a
disagreement is `*** MISMATCH ***` rc 1. Until 2026-09-03 the pinned form compared nothing, so
three forged checkpoints summing to N = 0 resumed under `--ie-pin-c6c7` to `RESULT: pass complete;
all in-run gates hold` rc 0 with no comparison line at all (Codex V2-F59 #1). Validation ladder and
the 2026-07-25 full-scale MATCH: TR-11 §10(vi).

## Corroboration chain for the full-scale count

- **Independent full-scale recomputation (`verify.c --ie-count`, 2026-07-25).** A signed
  inclusion–exclusion transfer-walk over free-pair subsets (DP state `(last, budget)`, no mask
  — a different algorithm class sharing no code with `solve.c`; the one shared mathematical premise is orbit–stabiliser weighting under the same 24-element group, as `verify.c`'s own header states) recomputed the
  full-31 integer via three Miller–Rabin-proven 63-bit prime passes, CRT-combined: **exact
  match**, with the mod-24 gate holding. This is the direct discharge of TR-11 §10(vi)'s
  instrument half; the items below are the (retained) corroboration that pre-dated it.

Tier-2 scope was intentional (per TR-11, the full 31-pair count is out of scope
here). **"Tier-2" here means the reduced-rung scope — the <=28-pair rungs where two independent
engines can both run — and nothing else on this page or elsewhere in the repo defines it. It is
not the campaign "Tier 2", not a Lean proof tier, and not a `tier-2` scoring axis; the term is kept
because the corroboration bullets below already use it.** The full-scale exact count
|C1∩C2∩C4∩C5| = 1,097,051,278,789,181,790,036,112,071,176,579,186,688 (TR-11 §9)
does **not** rest on this instrument. Its corroboration chain is:

- **Method-agreement at the reduced rungs (here).** An independent instrument,
  a different counting method (plain no-quotient recurrence + raw backtracking),
  and stdlib-only code reproduce the C1∩C2∩C4 unions, the C5 ladder rungs
  n = 9/13/16 (budgets re-derived), and every small-n structural fact exactly —
  validating the recursion and the pairing/symmetry machinery the full-scale
  run depends on.
- **The project's own two engines agree at every validated subset size (≤28
  pairs).** The in-RAM symmetry-quotient DP and the out-of-core streaming DP
  produce identical layer content and digit-identical totals at every validated
  subset size (24/25/27/28 pairs reproduced digit-for-digit, TR-11 §8;
  byte-identical files in those v1-format validation runs — under current
  defaults the two modes' files are content-identical but byte-different, per
  TR-11 §10(vi)'s precision note). At full 31 the in-RAM path is infeasible
  (TR-11 §6), so this agreement does **not** extend to full scale. The
  compiler / DFS lineages cross-check the enumeration side.
- **Per-layer mass agreement at full 31, within memory reach (`verify.c`).** A
  plain non-quotient DP reproduces the engine's per-layer plain masses on the
  true full-31 instance for every layer it can hold — exercising exactly the
  stabilizer bookkeeping TR-11 §2 flags as delicate.
- **The mod-24 free-action gate.** The free action of the order-24 record group
  forces N ≡ 0 (mod 24); the full-scale integer satisfies it exactly — a
  zero-code reader-side arithmetic check. *(2026-10-02, Q-946: `verify.c`'s two
  full-31 gates — `--check-layers` and the `--ie-count` CRT total — now also
  assert 48 | N and print a `mod 48` line beside the `mod 24` one, because the
  order-48 lift acts freely on orientation-explicit sequences
  ([TR-5](../reports/TR5_SYMMETRY.md) §4), and `solve.c`'s two totals gates moved
  to 48 in the same change. The archived integer is ≡ 0 (mod 48). Either gate is
  a necessary condition with 1-in-24 or 1-in-48 power against an arbitrary wrong
  integer, not a confirmation; the confirmation is the exact two-instrument match.)*
- **The Knuth estimator.** The exact full-scale integer falls inside the
  independent unbiased random-probe estimate's stated ±0.01% envelope (the
  0.0044% figure sometimes quoted is measured against the rounded 1.0971×10³⁹; against the archived 1.097088×10³⁹ the estimator's deviation is 0.0033 %,
  and rounding adds about 0.0011 %; "is the estimate's five-sig-fig rounding gap, not a resolved estimator error" until 2026-11-12, CX-37C-H).

Method-diverse agreement at Tier-2 here, the ≤28-pair two-engine equivalence,
the full-31 per-layer masses within `verify.c`'s reach, the mod-24 gate, and
the estimator together corroborate the full-scale count. TR-11 §10(vi)'s
instrument half is now discharged: the full-31 integer was independently
recomputed at full scale (2026-07-25) by `verify.c --ie-count` and matches
exactly. The remaining honest residual is that both instruments are
project-authored — no third-party recomputation exists. (The C5-ladder
definitional gap this instrument originally surfaced
is resolved — see the defects section above.)

---
*`verify.py` imports no project code and is stdlib-only except `--check-t5-c3`, which needs
`numpy` + `pyarrow` to read the parquet under test — run `python3 verify.py
--recount` to regenerate the match table. `verify.c` builds with `cc -O2 -o
verify verify.c -lz -lpthread -lm` and reads a run's `run.out`. (⚠ `-lm` corrected
2026-08-21: the line previously omitted it and **failed to link** — `kn_ci` calls `sqrtl`, so
`cc` reports `undefined reference to 'sqrtl'`. Found by a cold external-reviewer pass and
reproduced here; the asymmetry with solve.c's own documented `-lm` build line had been sitting
in the text.) Developed with AI assistance
(Claude, Anthropic).*

**Provenance of the C5-ladder rows (2026-07-21):** the C5 ladder entries in the Target 3 table above are backed by an actual
`python3 verify.py --recount` execution on 2026-07-21 (27 quantities reproduced, 0 MISMATCH,
~134 s), not merely by TR-11's published statement. The landed run's `count_result.json` retains
its original `"estimate accurate to 0.0044%"` note verbatim: it is a machine-readable record of
what that run produced, so it is annotated here rather than edited — post-hoc rewriting of a
landed artifact would damage its provenance value. The hedged reading (that figure is the
distance to the estimate's rounded numeral, of which 0.0033 % is the estimator's deviation and about 0.0011 % rounding's; "estimate's rounding gap, not a resolved error" until 2026-11-12, CX-37C-H) is carried in the surrounding prose.

## `--check-artifact`, and what the 2026-08-15 sweep actually found

`./verify --check-artifact FILE [N] [OFFSET]` / `python3 verify.py --check-artifact [N]`.
Two implementations, no shared code; both were gated against the same fourteen
controls below (a positive plus thirteen negatives; this sentence read "seven" until
2026-09-03 — the negative count before the six rows added 2026-09-02) and agree
counter-for-counter.

### The sweep result, and the correct reading of it

A `--check-repr` sweep was **started** against the 1,776,347,935-record merge output on
2026-08-15, **stopped early**, and reported disagreement — **regionally**, at rates
from **1.06 % to 42.2 %**, with **9 chunks of 5,242,880 records each agreeing
perfectly** (47,185,920 records) and `INCOMPUTABLE=0` throughout.
**Coverage, stated exactly: this did NOT cover the whole artifact.** Nine chunks passed, 212
reported disagreement, and the run was halted. The per-chunk manifest is not published, so the
percentages below are attributable to a named instrument and a named artifact, but are **not
reproducible from this repository alone**. A uniformly broken oracle cannot
produce that pattern, so the sweep was stopped before any conclusion was drawn
about the data.

**CONFIRMED 2026-08-15 — this is no longer an expectation.** The post-pass was run: 1,776,347,935
records normalized, idempotent (a second pass is byte-identical),
`--check-artifact` PASS over the whole output, and **`--check-repr` on the output AGREES 100 %** —
100,000/100,000 at each of six offsets, against 1.06–42.2 % disagreement on the input. *Scope: the
agreement is measured on 600,000 sampled records; the whole-artifact independent pass has not been
run, and the output's sha is deliberately NOT published here — registering a canonical is a
decision that has not been taken.*

**`solutions.bin` is a PRE-NORMALIZATION artifact.** The global repr(k) is
applied by `orb_normalize_rec_op` → `orb_repr_global`, exposed as
`solve --kc-repr-normalize IN.bin OUT.bin` (task #20) — ⚠ **on the public tag `v4-repr-fc-legc-20260813` only, NOT in this
tree; see the box immediately below** — and that pass has not been run on it. The disagreeing records **are** the post-pass's work-list. So
`--check-repr` is the right acceptance test for the post-pass *output* and is
expected to fail on its *input*; running it on a raw merge is a category error,
not a finding.

> **⚠ NOT AVAILABLE IN THIS TREE — and where the pieces live differs.** None of
> `--kc-repr-normalize`, `orb_normalize_rec_op`, `orb_repr_global` or `orb_recanon` exists in
> `main`'s `solve.c` (zero occurrences, re-measured 2026-10-02; `main`'s binary answers
> `ERROR: [kc] unknown subcommand --kc-repr-normalize`, rc 2). Where each piece is public:
>
> * `orb_normalize_rec_op`, `orb_repr_global`, `orb_recanon` — on the tag
>   **`archive/orbit-port-188-candidate-20260824`** (commit `fb19a66b`), the retired candidate that
>   [BRANCH_REGISTRY.tsv](BRANCH_REGISTRY.tsv) records as not merged and not mergeable as-is.
> * **`--kc-repr-normalize` and the forward-checked prunes (`SOLVE_REPR_FC`) — on the public tag
>   `v4-repr-fc-legc-20260813`** (commit `5f473242`, which contains `46c4a6d9`, the commit that
>   added them) and on no branch. A later commit, `c996a42b` (prune-A exact-consumption fail-safe
>   plus an in-process FC-equivalence selftest), is on **no public ref**. A reader can fetch the
>   tag and build it; nothing on `main` offers these.
>
> ⚠ Consequently [`lean/PruneReprFC.lean`](../lean/PruneReprFC.lean) is a **model-level result
> whose implementation is on the tag, not here**: its §1/§3 statements and the §5 counterexample
> stand on their own; the declared bridge to a binary (prose comment + code review + runtime gates)
> can be inspected on the tag, and its in-process FC-equivalence selftest (`c996a42b`) cannot. Read
> the theorem as about the model, never as evidence about `main`'s binary. A reader of `main` cannot run this pass. Relatedly, the `--check-repr` row's quotation *"there is NO separate
> repr oracle in this tree"* is that tag's **runtime output**, not text in `main`'s `solve.c`, and
> must not be read as quoting this repository.

**One misreading, made and retracted the same day, is worth recording** so it is
not repeated. `orb_recanon` pins slots 0..3 from a member *cell's* prefix, and it
is tempting to read that as the record convention. It is not: its only caller is
`orb_expand_record`, for cell-faithful expansion shards. The "orb_recanon DFS
shape" named in `RecordConvention.lean` is `orb_recanon_dfs`, the shared DFS that
`orb_repr_global` enters at slot 1 having forced slot 0 alone. Cell-scoped
visited-min was considered and **proven insufficient** as a record representative
(`visitedMin_not_nested`): the merged cross-cell min moves with budget, breaking
partition-invariance and record-level nesting. The convention is settled, and it
is global.

### Why a linear instrument was still worth building

`--check-repr` cannot validate an un-normalized artifact, and it has a second
limitation that survives normalization: it is **structurally blind to a wrong
pair sequence**, because `repr_of_key` is handed the key decoded from the very
record it is compared against, so a disagreement can only ever be an orientation
bit. `--check-artifact` checks the pair sequence directly, applies to the
artifact as it exists today, and being linear rather than a search it streams the
whole file in minutes instead of the ~47 h a repr sweep costs.

### Direct evidence that a key has many valid orientations

Of the 31 single-orientation-bit flips of King Wen's own record, **9 still validate** under
`--check-artifact`; **15 trip `BAD_BUDGET`** and **7 trip `BAD_HD5`**. *(Corrected 2026-08-15: this
first read "16", computed as 31−15 on the assumption that `BAD_BUDGET` was the only failure mode.
The measuring harness grepped `^BAD_[A-Z_]+=[1-9]`, whose character class excludes DIGITS, so
`BAD_HD5=1` — the one counter whose name contains a digit — never matched, and 7 failures were
silently counted as passes. The conclusion below survives; the number did not.)*

**Reproduce, and do not trust any grep of mine:** `python3 verify.py --check-flips` prints the full
census by failure mode. Reads no files. So a pair-order key
routinely admits many valid orientation completions, and *which* one an
un-normalized record carries is walk-dependent — though not in the way an earlier revision of this
section said. Each thread keeps the **byte-wise least** variant it has seen for a canonical class
(`solve.c`: *"Lex-smallest record wins"*), chosen precisely so the result does **not** depend on
thread arrival order. The real dependence is on the **visited set**: the least-among-VISITED variant
moves as the budget slice changes. Normalization is what replaces that with a function of the key
alone — which is precisely why it is required for partition-invariance.

### Controls (a positive plus thirteen negatives; all pass)

| control | differs from positive by | expected |
|---|---|---|
| `ctl_pos` | — (6 valid records, King Wen among them) | `ARTIFACT=PASS` |
| `ctl_key` | one slot's pair index duplicated | `BAD_KEY=1` |
| `ctl_open` | slot 0 pair swapped away from (63,0) | `BAD_OPENING=1` |
| `ctl_hd5` | a pair placed at slot 1 with HD(0,first)=5 | `BAD_HD5=1` |
| `ctl_orient` | orientation bit at one specific slot | `BAD_BUDGET=1` — **the slot matters**: across all 31 flips, 9 pass, 15 give `BAD_BUDGET`, 7 give `BAD_HD5` |
| `ctl_spare` | one reserved bit0 set | `BAD_SPARE_BIT=1` |
| `ctl_dup` | one record repeated | `BAD_ORDER=1` (duplicate class) |
| `ctl_order` | two adjacent records swapped | `BAD_ORDER=1` (out of order) |
| `ctl_c3` | a record whose pair sequence has `C3 = 1080` (C1/C2/C4/C5-valid) | `BAD_C3=1` |
| `ctl_hdr_version` | header format version set to `2` | `BAD_HDR_VERSION=1` |
| `ctl_hdr_reserved` | one header reserved byte (16–31) nonzero | `BAD_HDR_RESERVED=1` |
| `ctl_geometry` | header declares 5 records over a 1-record body | `BAD_GEOMETRY=1` |
| `ctl_partial` | a torn trailing record (10 stray bytes after a whole one) | `ARTIFACT=FAIL_partial_record`, rc 2 |
| `ctl_repr_c3` | (`--check-repr`) the lex-least completion of a `C3 = 1080` key | `INCOMPUTABLE=1`, `CHECK_REPR=FAIL` |

`BAD_BUDGET_RESIDUE` has **no control because none is possible**: the budget totals
63 and a complete record consumes exactly `1 + 31*2 = 63`, so a record whose every
decrement succeeded has zero residue by arithmetic. It is retained as a fail-closed
guard against a future table change, and is documented as unreachable rather than
claimed as tested.

⚠ **What this table structurally cannot show (added 2026-09-01; the instance below
was closed 2026-09-02, the limitation was not).** Every row here perturbs a record until an
*existing* counter fires. That design can only ever exercise predicates the code already
implements — it is blind, by construction, to a constraint with no counter at all. **The
limitation is permanent and this note stays regardless of how many rows the table grows.**

The instance it was written about was **C3**, and it is now fixed, so the paragraph is kept as
the worked example rather than as an open item. Both implementations certified `ARTIFACT=PASS`
on a record whose pair sequence violates `Σ|pos(v) − pos(v⊕63)| ≤ 776`, and every row above
still behaved exactly as documented, because there was no `BAD_C3` to fire. The same omission
sat in the **repr oracle** — `repr_of_key` / `vc_repr_of_key` implemented a C4/C2/C5 completion
predicate where `RecordConvention.lean`'s is C2/C3/C5 — so `--check-repr` returned a completion,
and `INCOMPUTABLE=0`, for a key the definition says cannot be completed: two modes and four code
paths, found by sweeping the sibling class of the `--check-artifact` finding rather than by a
fresh charge. **Closed 2026-09-02**: a C3 leg in all four paths, a `BAD_C3` counter kept
counter-for-counter across the `--check-artifact` pair, an `INCOMPUTABLE`-side C3 rejection in
the repr pair, and the six new rows above — every one of them measured RED against the
pre-change binaries first. Three header legs (`BAD_HDR_VERSION`, `BAD_HDR_RESERVED`,
`BAD_GEOMETRY`) and one genuine two-instrument divergence on a torn trailing record were closed
in the same pass, the latter found only because red-testing the geometry control put a
malformed tail in front of both readers at once.

It was the **third instance** of the class the A3 audit above names — an independent verifier
inheriting an enumerator-enforced invariant instead of re-deriving it (the other two are that
section's items 1 and 2) — and the first to appear in a *new* instrument: `--check-artifact`
landed 2026-08-15, fourteen days after that audit fixed the class on the records path. The rule
that should have carried forward, and that the fix above is the occasion to restate: **any new
record-reading mode must enumerate its C1–C5 coverage against SPECIFICATION.md and justify each
omission in its docstring.**

## `verify.c` full option synopsis — Routes B and D, and the scan driver

**Added 2026-08-16.** `./verify --ie-count` was documented in this file; **its options were not,
and neither was the entire Route D DP engine nor the parallel scan driver** — 25 flags that a
reader of `documentation/` could not discover at all. A reviewer could start the Route B walk and
had no way to learn how to pin it, thread it, resume it, or cross-check it.

**Transcribed from `verify.c`'s own header block, which stays authoritative** — if these disagree,
the source is right and this section is stale. Routes B and D each have a fuller section header in
the source beside their implementation.

### Route B — independent inclusion–exclusion transfer walk (`--ie-count`)

The independent recount of `|C1∩C2∩C4∩C5|` (TR-11 §10(vi)); the second instrument behind the exact
full-scale figure.

```
./verify --ie-count [--ie-spec "3.0,3.1,3.2@0" | --ie-spec full31@0]
         [--ie-mod all|wrap|p0|p1|p2] [--ie-no-quotient] [--ie-no-budget]
         [--ie-threads N] [--ie-chunk-bits B] [--ie-checkpoint FILE]
         [--ie-range LO HI] [--ie-b0 a,b,c,d,e] [--ie-negctl]
         [--ie-expect DECIMAL] [--ie-pin SLOT:PAIR ...] [--ie-pin-c6c7]
         [--ie-brute]
./verify --ie-probe NSAMP [--ie-threads N]        # full-31 throughput probe
```

- `--ie-no-budget` — the `C1∩C2∩C4` (F4) variant.
- `--ie-pin` / `--ie-pin-c6c7` — the pinned-step (T3) variant for `|C1∩C2∩C4∩C5∩C6∩C7|`.
  `--ie-pin-c6c7` as the only pin set, budget on, auto-compares to the published exact
  `516880238445773965371923491676160` (as `--dp-count` already did; added to this route
  2026-09-03); any other pin set has no published exact and needs `--ie-expect`.
- `--ie-brute` — an independent small-n reference by explicit permutation DFS. **`n ≤ 12` only**,
  per the source; it is a cross-check on the walk, not a route to the full count.
- `--ie-negctl` — a negative control. A control that does not change the answer is not a control.
  Both routes now refuse to narrate that (2026-09-03): on a rung whose budget has d2 == d4 — the
  published n=13 rung `3.0,4.0,6.2@0`, B0 = (1,6,0,6,0) — the d2/d4 swap is the identity, and
  `--ie-negctl`/`--dp-negctl` exit 1 with `IE_NEGCTL=INAPPLICABLE` / `DP_NEGCTL=INAPPLICABLE`; a
  control with **no comparison value** (no default published target and no
  `--ie-expect`/`--dp-expect`) exits 1 with `IE_NEGCTL=NO_TARGET` / `DP_NEGCTL=NO_TARGET`;
  `--dp-no-budget --dp-negctl` is `DP_NEGCTL=INAPPLICABLE` (nothing to swap); and
  `--ie-mod wrap --ie-negctl --ie-expect N` now compares (before that day the wrap-only control
  compared nothing). Every run prints `IE_COMPARED=0|1` / `DP_COMPARED=0|1` and a `compare :` line
  naming what, if anything, the count was compared to. Measured 2026-09-03 on the n=9 rung
  `3.0,3.1,3.2@0` (B0 = (2,5,0,2,0), d2 ≠ d4): `--ie-negctl` alone → `IE_NEGCTL=NO_TARGET` rc 1;
  `--ie-negctl --ie-expect 26112` → `vs published 26112 : DIFFERS (negative control passed)` rc 0
  under both `--ie-mod all` and `--ie-mod wrap`; `--dp-negctl` alone → N = 38400,
  `DP_NEGCTL=NO_TARGET` rc 1; `--dp-negctl --dp-expect 26112` → `DIFFERS (negative control
  passed)` rc 0; the n=13 rung → `INAPPLICABLE` rc 1 on both routes.

### Route D — layered exact-cover mask DP (`--dp-count`)

The **second instrument for the pinned (C6/C7) exact count, and a different algorithm class** — a
direct layered exact-cover mask DP with **no inclusion–exclusion**, so it shares no method with
Route B. That independence is the point of it.

```
./verify --dp-count [--dp-spec "3.0,3.1,3.2@0" | --dp-spec full31@0]
         [--dp-pin SLOT:PAIR ...] [--dp-pin-c6c7] [--dp-b0 a,b,c,d,e]
         [--dp-mod all|p0|p1|p2] [--dp-threads N] [--dp-checkpoint FILE]
         [--dp-expect DECIMAL] [--dp-negctl] [--dp-no-budget]
         [--dp-size-only]
```

Defaults: `spec full31@0`, `mod all`, `threads` = online CPUs. `--dp-negctl` swaps B0's d2/d4
budgets, and **the count MUST differ** — that is the control's whole content, and since
2026-09-03 it is enforced rather than printed (see the negative-control bullet under Route B for
`DP_NEGCTL=INAPPLICABLE` / `NO_TARGET` and `DP_COMPARED=`). A `--dp-checkpoint` row failing its hash
refuses the resume with `DP_CHECKPOINT=CORRUPT` rc 1 — the IE route has had that gate since Q-286;
this one installed the corrupt row as a unit value until 2026-09-03. `--dp-no-budget`
drops C5 entirely, giving a plain `(M,last)` DP and the F4-variant cross-check.

### Pinned-window join of the stored ladders (`--c67-join`) — a third instrument

**Added 2026-09-30 (Q-908).** Routes B and D each recompute the slot-pinned count from the
constraint definitions and never read a ladder file. This mode computes the same quantity from the
**stored f and g ladder bytes**: the f layer just before the pinned window and the g layer just
after it, with the pinned steps walked explicitly between them.

```
./verify --c67-join FDIR GDIR (--join-pin SLOT:PAIR ... | --join-c6c7) [--join-expect DECIMAL]
```

- **Semantics** are those of `--ie-pin` / `--dp-pin`: slot `SLOT` (1-based; slot 0 is the C4 pair)
  holds pair `PAIR` (KW pair order), orientation free. The pins must be 1 to 8 **consecutive**
  slots `S..S+w−1`. Under the `--ie-pin` convention (slot `s` is the step from layer `s−1` to layer `s`), f layer `a` holds the
  prefixes with `a` slots filled, so the window joins **f layer `S−1` to g layer `S+w−1`**; the
  C6/C7 window (`--join-c6c7`: slots 24..27 := KW pairs #24..27, cross-checked against the
  SPECIFICATION.md hexagram constants) is **f layer 23 → g layer 27**. With `--join-c6c7` as the
  only pin set the target defaults to the published `516880238445773965371923491676160`; any other
  pin set needs `--join-expect`.
- **Method.** `count = Σ f(s) · Σ g(m ∪ pins, l_w, r_w)` over raw f states `s = (m, l, r)` whose mask
  avoids the pinned pairs, the inner sum over the `2^w` orientation choices that pass every pinned
  step (C2 `d ≠ 5`; C5 class digit below `b0`). The pins break the 24-group, so each canonical f
  mask is **expanded over its orbit** with the re-verified hexagram lifts, and each raw end state is
  canonicalised (numeric minimum of its orbit) for the g lookup. A built-in gate requires the orbit
  images of the f mask list to tile all `C(n, S−1)` masks exactly (`C67_JOIN_ORBIT_TILING=PASS`).
- **Tokens.** `C67_JOIN_COUNT=<decimal>`; with a target `C67_JOIN=PASS` (rc 0) or `C67_JOIN=FAIL`
  (rc 1), else `C67_JOIN_COMPARED=0`. A missing, short or malformed layer or manifest is refused:
  rc 2, `C67_JOIN=REFUSED`, `C67_JOIN_REFUSED=<reason>`. One pair pinned at two slots counts 0 by
  definition.
- **Memory / reads.** Opens the two manifests and the two layer files only; g layer `S+w−1` is held
  in RAM, f layer `S−1` is streamed one mask span at a time.
- **Scope.** Agreement with Routes B and D attests, under a pinned (not G-invariant) functional that
  the per-layer cut and mass identities do not constrain, the stored f layer `S−1` values at the
  states whose mask orbit avoids the pinned pairs and the g layer `S+w−1` values at the masks
  containing them. It is one linear functional of those bytes, not an entry-level check, and it says
  nothing about the ladder's other layers.
- **Result at n=31 (2026-09-30).** `C67_JOIN_COUNT=516880238445773965371923491676160`, `C67_JOIN=PASS`,
  equal to Routes B and D; transcript `runs/20260906_kc_ladders_n31/C67_JOIN_n31.txt`.
- **Acceptance.** `scripts/q908_join_accept.sh` (needs compiled `solve` and `verify`) builds n=9
  and n=10 ladders, requires the join to equal `--ie-count --ie-pin … --ie-no-quotient` (and the
  `--ie-brute` DFS) exactly on six windows, checks the pin-sum identity and a duplicate pin, and
  runs negative controls (doubled and single-entry-corrupted g values, a wrong pin, a truncated g
  layer, a missing f layer). The script does not run the full-31 join; that result is the bullet above.

### The parallel scan driver (`--scan-layers`)

```
./verify --scan-layers DIR [max_k] [run.out]
./verify --scan-selftest
```

Runs **the same checks and masses as `--check-layers`** through a multi-observable parallel driver
(N `O_DIRECT` read lanes, plus riders: T7/BL-7 orbit census and a T6-slot stub). Environment:
`LC_SCAN_LANES`, `LC_SCAN_CHUNK_KB`, `LC_SCAN_ODIRECT`, `LC_SCAN_T6STUB`. `--scan-layers`, `--check-layers`, `--check-g-ladder` and `--check-t-ladder` exit **1** with `*** FAIL: cannot read DIR/f1c5_manifest.txt` when DIR (FDIR for the two ladder checks) holds no readable `f1c5_manifest.txt`; a directory that does not exist is the same case.

**`LC_RESUME=<path>`** *(documented 2026-08-22 — it was read by `verify.c` and documented nowhere,
flagged by the 2026-08-20 hardening sweep §F1a)*: path to a prior run's per-layer summary output.
When set, `--check-layers` **replays** the summary lines for layers already recorded there instead of
re-streaming those layers from disk, so an interrupted multi-layer check resumes rather than
restarting. The per-layer summary line is **identical for a freshly streamed layer and an
`LC_RESUME`-replayed one** (the g-build GA9 invariant, restated at the replay site in `verify.c`),
which is what makes the resumed output comparable to an unresumed one **per layer** — and only per
layer, see below. ⚠ A replayed layer is **asserted from the prior run, not re-read** — `census_got[k]`
is 0 for replayed layers. **A resumed run therefore attests less than a full one;
do not report it as a from-scratch verification.** Since 2026-09-03 the program enforces this
itself: the record is `LC_RESUME_V3` *(`LC_RESUME_V4` since 2026-11-10, see the `LAST_IN_PLACED_PAIR_` paragraph below)* (its header pins `n`, `pl_hash`, `start_exit` and the budget `b0`, so a record from another
run is refused; each row carries an FNV-1a hash of its text, and a row failing it refuses the whole
resume with `LC_RESUME=CORRUPT` rc 1; a V1 or V2 file fails the header compare; V2 pinned only `n` and `pl_hash`, so a record from a run with the same pairs and another budget replayed until 2026-10-22, CX-35V-J),
the final label is **not** identical between a straight-through and a resumed run — it reads
`N RE-DERIVED from bytes in this run … M REPLAYED from the LC_RESUME record of a prior run
(asserted, NOT re-read here)` and prints `LAYERS_REDERIVED=` / `LAYERS_REPLAYED=` — and a run in
which **every** present layer was replayed exits nonzero, because it re-derived nothing. The
`re-derived at every layer` wording is printed only when nothing was replayed. (Before that day a
record with its mass edited to 999 replayed and the label still read `re-derived at every layer`,
rc 0 — Codex V2-F59 #2.)

**`LC_LAYERS_COMPLETE=1` and `LAYERS_ABSENT=`** *(2026-09-29, Codex KCV R5, triaged by Fable;
CX-241)*: `--check-layers` skips a layer file that is not on disk, because a rolling-window build
prunes old layers. So its rc 0 means "every **present** layer in `0..min(last_complete_k, max_k)`
checked", not "every layer checked". It now always prints `LAYERS_ABSENT=<n>` after
`LAYERS_REPLAYED=`. With `LC_LAYERS_COMPLETE=1` in the environment (strictly `1`) it also prints
`LAYERS_COMPLETE_MODE=1` and fails on three further conditions: any layer in that range absent
(each named `layer file absent`), and, when a run log is given, any checked layer `k ≥ 1` whose
mass line is missing from it, and a manifest whose `last_complete_k` is not `n`, run log or not (that field belongs to the ladder under test, so it cannot be what makes the range complete). A statement that the whole ladder was checked must rest on this mode
together with `LAYERS_REDERIVED=` equal to the layer count and `LAYERS_ABSENT=0`, not on rc 0
alone. `--scan-layers` shares the driver and prints the same lines. **`LAST_IN_PLACED_PAIR_CHECKED=`, `LAST_IN_PLACED_PAIR_REPLAYED=` and `LAST_NOT_IN_PLACED_PAIR=`** *(2026-11-10, TODO-1 of the Q-902 drive run)*: the stored-`last` check (F1C5_LAYER_FORMAT.md §Invariants: `last` is an element of one of the pairs its mask selects; layer 0: the start exit) has run in `--check-layers` and `--scan-layers` since 2026-10-03 and in `--check-t-ladder` since 2026-10-22, but it printed a line only when an entry failed it. Each of the three modes now also prints it as a count after `LAYERS_ABSENT=` (f) or `IDENTITIES_SKIPPED=` (t): `LAST_IN_PLACED_PAIR_CHECKED=<entries tested in this run>` and `LAST_NOT_IN_PLACED_PAIR=<entries that failed>` (each failure also fails its layer, `… entries whose last is not an element of a pair in their mask`). The f modes add `LAST_IN_PLACED_PAIR_REPLAYED=<entries of replayed LC_RESUME rows>`. A layer whose entries were not **all** tested fails (`placed-pair membership of last tested on X of Y entries`), so the check cannot be switched off silently. The format does not record which pair was placed last apart from `last` itself: the pair holding `last` is, by definition, the last-placed pair, so membership in the mask's pairs is the whole check the format allows. A statement that every entry of a ladder passed it rests on `LAST_NOT_IN_PLACED_PAIR=0` with `CHECKED` + `REPLAYED` equal to the ladder's entry count. The `LC_RESUME` record is now **`LC_RESUME_V4`**: the V3 header, plus a `dom=<entries tested>` field in each row (inside the row hash; a row whose `dom` differs from its `ne` is corrupt). A V3 record is refused by name (`LC_RESUME=OLD_VERSION`, rc 1) and left as it was; delete it, or point `LC_RESUME` at a new path, to re-derive. `--check-layers-selftest` gains legs [16]–[18] (the count on a valid fixture, the check switched off must FAIL, a V3 record must be refused) and leg [15] now also requires the count to name exactly its one bad entry.

**Readers tightened on 2026-09-29** *(Codex KCV R10, R11, R14 and R17, triaged by Fable; CX-241)*.
None of these changes a published ladder's verdict: they refuse malformed shapes that no published
file has. They apply to `--check-layers`, `--scan-layers`, `--check-g-ladder` and
`--check-t-ladder` alike.
- **Mask lists must be complete.** GT_LADDER_FORMAT.md §"Mask lists" says every layer lists every
  canonical mask, with an empty span for one whose states all vanished. The readers checked only
  that each listed mask was canonical, so a list with a mask and its span removed passed. Each
  layer's mask count must now equal the Burnside count
  `(1/|G|) Σ_σ [x^k] Π_{cycles c of σ} (1 + x^{|c|})` over the run's restricted pair-permutations,
  computed from the group alone (the count `verify.py --recount-orbit-widths` makes for the
  published n = 31 column).
- **A v2 block is exactly one zlib stream.** Block decoding used zlib's `uncompress()`, which stops
  at the end of the first stream and ignores any bytes after it inside the block's indexed span.
  Every block is now inflated with `inflate(Z_FINISH)` and must end the stream, fill the expected
  size exactly and consume every byte of its span. `solve.c`'s block reader got the same change.
- **The manifest tag must be line 1, exactly.** It was accepted as a prefix of any line.
- **A full-31 ladder must be rooted at exit 0.** The headers were compared with the manifest's
  `start_exit` only; at n = 31 the manifest itself must now say `start_exit=0` (King Wen's root).

**Identity contract:** with `[scan] `-prefixed lines removed, its stdout and its return code are
**byte-identical** to `--check-layers`. `--scan-selftest` proves that on fixtures — so the fast path
is held to the slow path's output, not merely believed to agree with it. Since 2026-10-17 its positive fixtures must also exit 0 in both readers (before then two readers that rejected a valid fixture alike still passed the identity legs), and it prints `SCAN-SELFTEST: PASS` on success.

---

## TR-12 query program — what a reproducer runs, in what order, on what hardware

*Added 2026-08-22 on branch `v4-query-program`. Authority for individual flag syntax is
[SOLVE_C_CLI.md](SOLVE_C_CLI.md) and [SAT_CLI.md](SAT_CLI.md); this section is the **battery and
its order**, which no per-flag reference states.*

### Scope, stated before any command

**Constraint scope.** Every quantity below is computed over **SUPER = C1∩C2∩C4∩C5**, the frozen
v4 constraint set that the knowledge compiler compiles. **C15** (C1–C5, i.e. C3 applied) is a
*membership gate*, not a counting space: **no instrument in this program counts C3-conditioned**, so
C15-scoped results are estimates-with-CI, witnesses, or filtered enumerations — **never exact
counts**. ⚠ **[CORRECTED 2026-09-05 — this read "exact C3-conditioned counting is an open
obstruction", which is a claim about what is *possible* and is one this project withdrew.
[TR-11](../reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md) §10(ii) v1.5 (2026-07-21) retired
the structural framing in favour of "the remaining barrier is footprint cost, not structure", on
the machine-checked identity C3 = 16 + 8·G
([`lean/C3Decomposition.lean`](../lean/C3Decomposition.lean), `c3_slot_decomposition`); a
bounded-state exact design therefore exists, `--f1-c3-hist --with-c5` is it, and a full-31 run was
priced and declined on cost. What bounds THIS battery is unchanged: the f/g/t ladders carry no C3
channel, `--kc-c3-max` is refused by the profile mode, and so nothing here returns an exact
C15 count.]** Any output that mixes the two without a space label is a defect, not a result.

**Units gate.** True C3 ≤ 776 ⟺ the walk functional `--kc-c3-max 387` at full 31 pairs
(`cd_true = 2·(walk_cd+1)`). Pass **387**, never 776. Passing 776 silently doubles the ceiling.

**Constraint-freeze hedge (standing, required wherever this program's results are stated).** The
v4 constraint set was declared final on 2026-08-22. *"Final" means frozen by operator decision
after auditing every source available at freeze time — **not** a claim that no unexamined source
contains a further constraint, which no finite audit could establish.* **These results are final
at freeze time, not exhaustive.** If a constraint is later found it forks a v5-class definition
(or becomes a labelled in-path filter, as C3 already is); it does **not** invalidate these
artifacts, which remain exact for their stated scope, the C1∩C2∩C4∩C5 space (Codex final review, F09-H02#4) — of which any later space is a subset.

### Stage 0 — build and the sha gate

Linux x86-64 (glibc, gcc with OpenMP, zlib) — the platform [reviewer/README.md](../reviewer/README.md) supports ("Any machine" until 2026-10-17, CX-35T-L). ~11 s to compile, ~30 s for the selftest on 2 cores. Reads no campaign data.

```bash
gcc -O2 -pthread -fopenmp -DGIT_HASH="\"$(git rev-parse --short HEAD 2>/dev/null || echo unknown)\"" -DSOURCE_SHA="\"$(sha256sum solve.c | cut -d' ' -f1)\"" -DGIT_BRANCH="\"$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)\"" -o solve solve.c -lm -lz
./solve --selftest
bash scripts/pre_push_compile_gate.sh
```

⚠ **The three `-D` flags are not decoration and this file is the reason they are here.** (`-DGIT_BRANCH` added 2026-09-12: `tr12_repro_gate.sh:13-14` records that the build line published here defined no branch, so a reproducer's binary emitted `branch=unknown` against expected blocks that diffed the field verbatim — this is the fix that comment asks for. The TR-12 goldens are unaffected: `tr12_repro.sh:400` normalises the trailer to `branch=<BRANCH>`.) The
"Reporting a number" rule below requires every published figure to carry "its command line, the
build identity, and the tokens" — and until 2026-09-06 the build line published *in this file*
omitted the identity, so a run built from it recorded `git_hash "unknown"` and `source_sha
"unknown"`. The document demanded a thing its own command could not produce. That is Q-331 item (7),
whose own wording was *"wire identity flags in before full-31 publication."*

**They are sha-neutral, measured rather than assumed** (2026-09-06): builds with and without both
flags produce the identical `--selftest` anchor
`403f7202a33a9337b781f4ee17e497d5c0773c2656e16fa0db87eeccd6f3332e` and both report PASS. Adding them
therefore cannot move any pinned sha in this repository. Verify it yourself rather than taking this
sentence for it — build both ways and compare, which is the same advice this section already gives
about never copying a sha out of a document.

⚠ **One width caveat, added 2026-09-22 (CX-61), for anyone reproducing an artifact that PINS
`engine_git`.** The line above uses `git rev-parse --short HEAD`, whose width is chosen by git and
is **8 hex on this repository** (measured 2026-09-22). Artifacts written by the KC scan record
`engine_git` as **12** hex — TR-12 §12 pins `8af5e55c8eed` — so a binary built from the line above
stamps the right commit at the wrong width, and any digest taken over bytes containing that field
will not match. Where the goal is to reproduce such a digest rather than to pass the selftest, use
`--short=12`; `reports/TR12_QUERY_PROGRAM.md` §R Tier A step 2 prints that form and explains why.
This does not affect the `--selftest` anchor or any sha in this file, both of which are
flag-neutral as the paragraph above measures.

`git rev-parse` falls back to `unknown` outside a checkout, so the line still works from a plain
tarball; `SOURCE_SHA` is derived from `solve.c` itself and always resolves. It is deliberately **one
line**: `scripts/tr12_repro_gate.sh` extracts the published build with `grep -m1` and runs it
verbatim, so a continuation would silently truncate the command the gate actually executes.

**Verdict: exit status 0** from both. `--selftest` compares against a sha compiled into the binary
itself; the gate additionally holds the `-Wall -Wextra` build to its committed warning baseline (a ratchet: no new warning class, no higher count; not a warning-free build, corrected 2026-10-22, CX-35V-J). The query subcommands are
argv-dispatched and **never run inside `--selftest`**, so the selftest sha must be *unchanged* by
any query-program work — capture your own baseline with `./solve --selftest | grep 'Actual sha256'`
before editing and compare that line after, with exit status 0 both times. ⚠ **[CORRECTED 2026-09-24
(Q-753) — this read `./solve --selftest | sha256sum`, which never matches itself: the first line of
the selftest's output names its random `mktemp` directory, so two runs of one unchanged binary hash
differently. Measured 2026-09-24 on a build of this repository's `solve.c`: two runs, rc 0 both, four
lines of stdout each, whole-output digests different, the `Actual sha256` line identical. Adjudicated
by Fable (Codex V3A-061#5).]** **Never copy a sha out of a document**, this one included.

### Stage 1 — the n=9 reduced-universe battery

**It costs nothing.** Any 2-core machine; no campaign
data and no network, only writable scratch space for the ladders and atlas it builds (Codex final review, F09-H02#2); every command below returns in well under a second. A reproducer with
no access to the ladders can still run all of it.

🔴 **It is not, however, "the whole correctness argument" — this passage said that until
2026-09-07 (Codex MQ1 §1), and the claim was stronger than the mechanism.** The battery mixes
two kinds of block. A few are graded against an **independently derived** value — an exact
count, or an identity recomputed by a second route — and those do test correctness. Most are
**stability pins**: a block captured from a first run, compared byte-for-byte on every run
after. A stability pin that matches proves the engine still emits what it emitted before,
which is a regression check. **If the first capture was wrong, every later run agrees with it
forever.** `scripts/tr12_repro.sh --n9 --regen` both generates and grades, so the diff is the
only place that distinction is visible — which is why the instruction is to READ the diff
before committing it, never to regenerate until it is quiet. Recorded as **CX-39**.

Order matters — ladders before their consumers:

```bash
A=$(mktemp -d); mkdir -p "$A"/f "$A"/g "$A"/t
./solve --kc-build   "$A"/f --f1-pairs 9      # f ladder: prefixes reaching a state
./solve --kc-g-build "$A"/g --f1-pairs 9      # g ladder: completions from a state
./solve --kc-t-build "$A"/f "$A"/t            # t ladder: search-tree node counts
./solve --kc-g-check "$A"/f "$A"/g            # Sum orbit*f*g == N at every layer
./solve --kc-t-check "$A"/f "$A"/t            # the f*t node identity at every layer
./solve --kc-scan    "$A"/f "$A"/g "$A"/atlas.json --kc-tdir "$A"/t --kc-raw   # --kc-raw is auto at n<=13 but pass it always: see step 3
python3 verify.py --check-atlas-orbit-frames "$A"/atlas.json   # cross-frame gate; see below
```

### The rest of `verify.py`'s surface

Documented 2026-08-24 after GATE 2 (doc-vs-code) flagged three flags present in `verify.py` and
absent here. One of the three, `--q6-extremes-oracle`, had been added the same day — the gate caught
it before the push, which is the case it exists for.

| flag | what it does | verdict |
|---|---|---|
| `--q6-extremes-oracle WALKS.txt` | The **independent Q6 reading-(B) extremes oracle**. `state = (placed-set, LAST ENDPOINT)`, `choice = the UNORDERED pair`, `mass = unweighted raw walk count`. This function **is** the operational definition of reading (B) — the English specification demonstrably is not, having produced two different wrong implementations before this oracle rejected both. Consumes a walk list (one walk per line, comma-separated, as `solve --kc-enum-desc` prints); the harness **regenerates** that list rather than committing it. Shares no code, constant or data structure with the engine's extremes path. | `Q6_EXTREMES_ORACLE=OK\|FAIL` *(2026-09-21: a missing `WALKS.txt` prints `Q6_EXTREMES_ORACLE=FAIL (cannot read PATH: …)` rc 1 and a non-integer field `Q6_EXTREMES_ORACLE=FAIL (PATH:LINE: not a comma-separated integer walk: …)` rc 1 — the mode's existing `FAIL (reason)` form; both were tracebacks with no token until that day. Pinned by `tests.py::TestMissingInputIsRefusedNotCrashed`.)* |
| `--q1-labeling-oracle WALKS.txt` | The **O3 labeling theorem, executed** rather than argued. Ranks one anchor walk under THREE labelings of the same order family (pair-vector lex, then orientation lex) over the fully enumerated universe: `O3` as implemented (label = global KW pair index), `O3-KW9` with labels derived from the anchor itself — the full-31 situation in miniature — and `O3'` intrinsic and KW-free. Needs `--q1-anchor`. The audit's F1 objected that *"a verifier that cannot show rank 0 on the relabeled universe has not tested the claim"*; this is that verifier, and it fails in **both** directions — change the fixture triple and `O3` fails, change the relabeling and `O3-KW9` stops being 0. Asserts the universe size first, because truncating the walk list removes only walks ranked *above* the anchor and would otherwise pass. `n>9` is refused, not attempted: 26,112 walks at n=9, 2.06e12 at n=13. | `Q1_LABELING_ORACLE<TAB>PASS` (tab-separated, not KEY=value: match with `grep -qxP 'Q1_LABELING_ORACLE\tPASS'`), else a `Q1_LABELING_FAIL<TAB>reason` line and exit 1; `--q1-labeling-oracle` without `--q1-anchor` prints `--q1-labeling-oracle needs --q1-anchor` and exits 2 |
| `--q1-anchor WALK` | The comma-separated anchor walk for `--q1-labeling-oracle`. Required by it; meaningless alone. | — |
| `--enumerate-reference NPAIRS` | Independent completeness reference: brute-forces the reduced `NPAIRS`-pair problem (C1+C2+C4, with C4 orientation-free: the opening pair in either order, `REFERENCE_C4=PAIR_ONLY_ORIENTATION_FREE`; scoped 2026-10-22, CX-35V-J) **two ways** — exhaustive versus prune-as-you-go — and asserts the sets are identical. Does **not** read `solutions.bin`. `2 <= NPAIRS <= 9`. | exit status |
| `--nuclear-selftest` | Independent gate on the **nuclear-hexagram (互卦)** operation. Derives it from the **classical line definition** — lower trigram = lines 2,3,4; upper = lines 3,4,5 — working on an explicit bottom-first line list and reassembling, deliberately **not** replicating the engine's shifts, so a wrong shift in `f5_nuc` (`solve.c:6968`) cannot be reproduced here by construction; since 2026-10-22 the engine side is `f5_nuc` read from `solve.c` itself (until then it was a Python restatement inside `verify.py`, so an engine-only change could not turn the gate red; CX-35V-F) *(re-pinned by content 2026-09-25: this cell cited line 6269, stale since at least 2026-09-21; the function name is the stable anchor, and `verify.py`'s own `--help` for this flag dropped the number on 2026-09-21)*. Compares on all 64 hexagrams. ⚠ Note for anyone extending it: under a deliberate perturbation the *structural* checks (乾/坤 fixed points, image size 16) **stayed green** — only the per-hexagram comparison caught the fault. Invariants constrain; they do not identify. | `NUCLEAR_SELFTEST=PASS\|FAIL` |
| `--jobs N` | Parallel workers for the `solutions.bin` pass. Default `1`, which is single-threaded and identical to the legacy behaviour; recommended value is the physical core count. Affects speed only, never the verdict. | — |

**`verify.py --check-atlas-orbit-frames ATLAS.json`** (added 2026-08-23; the gap it closes was
identified by an **OpenAI Codex** review, target `R/T` series turn 3, which classified the n=9
gate surface and found the quotient marginals had no independent oracle — acknowledged, not
credited as an author). Emits
`ATLAS_ORBIT_FRAMES=PASS|FAIL`; exit 0 / 1, or 2 with `=SKIP` if the atlas carries only one frame
(pass `--kc-raw`).
**Added 2026-09-21:** `ATLAS_ORBIT_FRAMES=ERROR (cannot read PATH: …)` rc 2 for a missing, unreadable
or non-JSON atlas — a new value on this token, chosen over `=SKIP` because every grader in this
repository reads SKIP as not-a-failure, and over the `FileNotFoundError` traceback it replaced because a
traceback prints no token at all. Pinned by `tests.py::TestMissingInputIsRefusedNotCrashed`.

The atlas publishes each layer's marginals in two frames — **canonical-quotient** and **raw** — and
the engine's own gate checks only that each frame's layer *total* equals `N`. **A total is blind to
mass moved between pairs**, so a quotient distribution can be wrong in every cell and still pass.
Both frames describe the same walks, so aggregating either over a whole symmetry **orbit** must give
the same number; the raw frame is already gated against brute force at n=9, which makes it a usable
reference for the quotient frame.

**Why it is an independent check and not a second opinion:** `verify.py` derives the orbit partition
itself — bit-position permutations commuting with line reversal (the centralizer of reversal in
S₆, order 48), pushed down to an action on the 32 pairs, then union-found — and it recovers which
orbits the subset contains from the atlas's own raw keys. It imports no orbit table and no union
spec from the engine. An oracle that read the engine's orbit table could not detect a wrong orbit
table.

⚠ **Stated limit.** This catches mass moved **across** orbits, not **within** one. It is a necessary
condition, not a sufficient one. It was verified able to fail: a single-unit cross-orbit shift that
leaves the layer total exactly equal to `N` is rejected, while the same shift **within** an orbit is
not detected — and that is a real gap, not a rounding tolerance.

Then the gates. Each is self-contained and synthesises its own fixtures:

```bash
for g in --kc-g-selftest --kc-t-selftest --kc-scan-selftest --kc-o3-selftest \
         --kc-oracle-selftest --kc-ladder-selftest --kc-cert-selftest \
         --kc-ar2-selftest --check-arrangement-selftest; do
    ./solve "$g" >/dev/null || { echo "GATE_FAILED=$g"; exit 1; }
done
```

**Verdict tokens — read this before writing any harness.**

| gate | how to decide it |
|---|---|
| `--kc-enum-desc-selftest` | `grep -qx 'KC_ENUM_DESC_SELFTEST=PASS'` — a real `KEY=value` token |
| all nine gates in the loop above | **exit status** (`0` = pass, `1` = failure) |

The nine loop gates print a human line of the form `[kc-scan-selftest] PASS (0 failures)`. **That
is output shape, not a verdict — do not grep it.** Gating on shape is what the project's verdict
rule forbids: the line can be reformatted without any behaviour change, and a harness matching it
would then pass a broken build. Each gate's `return fails ? 1 : 0` is the contract. Where a
`KEY=value` token exists, match it with `grep -qx` and nothing looser — `grep PASS` matches
`KC_ENUM_DESC_SELFTEST=FAIL` inside a surrounding "expected PASS" message.

**A gate that has never been observed to fail does not count.** Before trusting any of the above,
break one deliberately (corrupt a byte in a built ladder, or pass a mismatched `FDIR`/`GDIR`
pair), confirm the non-zero exit, restore, and confirm zero. The n=9 universe makes this free.

### Every published EXACT count — the command that produces it

**Every count in this section is `|C1∩C2∩C4∩C5|`** — the flagship population, at `n` pairs. Saying so
is not decoration. **C3 is NOT among the constraints counted**, and neither are C6 and C7; the KC is
an exact compiler for this intersection and for no larger one, and a reader who takes an unqualified
"exact count" for a count of the full constraint set has been misled by the omission. The C3
conditional remains sampled by design (`DESCRIPTION_LENGTH.md`), and `|C1–C5|` and `|C1–C7|` are
published elsewhere as **validated estimates, not exact counts** (`CITATIONS.md`). The same
qualification is carried at `CLAIM_TO_ARTIFACT.md:34`, `CITATIONS.md:540` and `:1688`,
`CLAIMS_DECIDED.md:12` and `DESCRIPTION_LENGTH.md:77`; it was missing here alone.

**No exact count is published in this project without the command that reproduces it.** Three of the
four are reproducible on any laptop in under a second; the fourth is not, and that is stated rather
than hidden.

| n | exact `\|C1∩C2∩C4∩C5\|` | reproduce | build | count |
|--:|---|---|--:|--:|
| 9 | `26112` | `solve --kc-build D --f1-pairs 9 && solve --kc-count D` | 170 ms | 9 ms |
| 13 | `2063395607040` | `solve --kc-build D --f1-pairs 13 && solve --kc-count D` | 352 ms | 9 ms |
| 16 | `267765117419520` | `solve --kc-build D --f1-pairs 16 && solve --kc-count D` | 753 ms | 15 ms |
| **31** | **`1097051278789181790036112071176579186688`** | `solve --kc-count FDIR` against a **completed Stage F ladder** | ⚠ see below | 10.3 s |

*(measured on a 2-vCPU VM; ladder sizes 156 KB / 1.6 MB / 12 MB)*

**Independent checks anyone can run on all four, with no ladder at all:**
```bash
python3 -c "N=1097051278789181790036112071176579186688; print('N mod 24 =', N % 24)"   # must be 0
```
`24 | N` is forced by the TR-5 automorphism theorem. It is an **external** constraint — the count had
no obligation to satisfy it, so it is evidence rather than a restatement. All four counts pass.

⚠ **The n=31 count is NOT laptop-reproducible, and the honest statement is that reproducing it means
rebuilding the ladder or running the independent inclusion–exclusion recount** (below; Codex final review, F09-H01#5). `--kc-count` itself is a 10-second manifest-and-total read, but its input is
a **3.29 TB** retained-layer ladder produced by the Stage F campaign over weeks of cloud compute (the
measured size, `du -sb $FDIR`; see the f-ladder row in the sizing table below — this sentence read
"~2.6 TB" until 2026-09-05, a pre-measurement design estimate). What a
reader CAN do without that:
- **Run the identical code path at n=9/13/16** (above) — same builder, same reader, same arithmetic;
- **check `N mod 24 == 0`** (one line, no data);
- **compare against the independent Monte-Carlo estimate** `1.0971×10³⁹` published in
  `SEARCH_SPACE_SIZE.md` — agreement is **0.0044 per cent**;
- **check the two ladders against each other**: the forward f ladder (`--kc-count`) and the
  **backward g ladder** (`--kc-g-build`, which prints `g0=`) are built by different recursions from
  opposite ends and return the identical 40-digit value.

**Ladder provenance for the published n=31 count** — quote these when citing it:
`f1c5_manifest_v1`, `n=31`, `start_exit=0`, `pl_hash=da2d4756d0535d0e`, `b0=2,8,13,7,1`,
`last_complete_k=31`.

### Stage 2 — full-31 queries against mounted ladders

**Not reproducible on a laptop.** This stage needs the three on-disk ladders (f from Stage F, g,
and t) attached to a worker-class machine. Point queries need **f and g**; the exhaustion-atlas
tables additionally need **t**.

Run order is chosen so that cheap, durable results are banked before anything long-running can be
interrupted:

1. `./solve --kc-scan-selftest` — **stop here if it fails.** Never run a priced pass on a binary
   that fails its own free gate.
2. **Point queries (minutes, bankable):** `--kc-rank` / `--kc-unrank` (REL order),
   `--kc-o3-rank … --kc-trace --kc-bracket` (citable O3 order, per-position f·g descent trace,
   neighbour-bracket certificate), `--kc-member`, `--kc-sample`, `--kc-midn`,
   `--check-arrangement KW --cert-out FILE`.
3. **The scan (long):** `./solve --kc-scan FDIR GDIR atlas.json --kc-tdir TDIR --kc-raw`.
   🔴 **`--kc-raw` is REQUIRED at n=31 and is not optional.** `kc_scan_main` auto-enables raw
   expansion only when `n <= 13`. Omit it above n=13 and the scan refuses to start: exit 2,
   `KC_SCAN_RAW=REFUSED`, nothing written. The whole scan, a `--kc-layers` chunk and
   `--kc-scan-merge` all refuse; a measurement run, which writes no atlas, does not. An atlas that an
   earlier build wrote without the flag carries its raw-frame gates as the string `"not-emitted"`.
   🔴 **Corrected 2026-09-12 (Q-560): the loader now REFUSES that string.** `solve.py atlas_load` does not treat it as passing.
   🔴 **`--kc-tdir` is REQUIRED for the same reason, and for a sharper one.** The t ladder supplies
   the *only* value-level check on `fmass[k]` for `k < n`. On a merged table each of those masses is
   **carried from one chunk and never recomputed**, so the identity `t(root) == sum_k fmass[k]` is the
   single 192-bit equation tying every chunk to an independently derived total. Omit `--kc-tdir` and
   that gate never runs, `gate_fails` is never incremented, and the atlas reports `"fails": 0` with
   every other gate `true`. Since 2026-08-25 the atlas discloses this as
   `gates.t_root_eq_f_layer_sum: "not-run (requires --kc-tdir)"` — **treat any atlas carrying that
   string as UNVERIFIED ACROSS CHUNKS**, however clean the rest of it looks. 🔴 **Since 2026-10-11 (Q-564) the loader refuses it** unless the reader passes `--atlas-allow-t-not-run`, and then it says so on stderr.
   **Gate on the tokens, not on the prose.** Both paths emit `KEY=value` lines; match them with
   `grep -qx`, never by scraping the `VERDICT:` sentence, which reads `PASS` whenever nothing
   *failed* — including when the t-identity never *ran*:
   ```
   KC_SCAN_TIDENTITY=VERIFIED|SKIPPED|FAILED          KC_SCAN=OK|FAIL          # --kc-scan
   KC_SCAN_MERGE_TIDENTITY=VERIFIED|SKIPPED|FAILED    KC_SCAN_MERGE=OK|FAIL    # --kc-scan-merge
   ```
   **`SKIPPED` with `OK` is the dangerous combination**: the run is sound but *strictly weaker*, and a
   wrapper testing only `KC_SCAN=OK` will not notice. A production atlas requires `VERIFIED`.
4. **The chunked merge path — this is what a real n=31 run uses.** The scan in step 3 is a single
   pass with no resume flag, far longer than a Spot MTBE of roughly 15 h, so production splits it.

   🔴 **The "48–85 h" wall this file used to give is WITHDRAWN (2026-09-05), and no
   replacement figure is published here.** That number was an *assumed* total read volume (~10.9 TB, the
   f and g ladders' combined **footprint** as then estimated; ⚠ *Q-725, 2026-09-24: the measured
   footprint is 3.29 TB + 8.27 TB = **11.57 TB**, per TR-12 §R.0's measured table, so even that
   estimate was low*) divided by a measured rate. The assumption is wrong, and it
   is wrong in the direction that matters: `kc_h_scan_layers` does **not** stream the g ladder. It
   streams f sequentially and then, for **every f entry** at layer `k`, issues `2·(31−k)` **random point
   lookups** into g (`kc_glookup`), served through a fixed-size OOC block cache that at n=31 covers a
   small fraction of a single mid layer. The physical read volume is therefore very much larger than the
   ladders' size, and the wall is correspondingly longer — days-to-weeks in the chunked shape below, not
   hours. It has never been measured end to end, so this file states the mechanism and gives no number.
   See [CORRECTIONS.md](CORRECTIONS.md).

   Both flags carry over, and **the merge is exactly where omitting `--kc-tdir` does the most damage**,
   because that is the path on which `fmass[k<n]` is carried rather than recomputed:

   ```
   ./solve --kc-scan       FDIR GDIR out.chunk0.json --kc-layers 0 A  --kc-tdir TDIR --kc-raw
   ./solve --kc-scan       FDIR GDIR out.chunk1.json --kc-layers A B  --kc-tdir TDIR --kc-raw
   #   ... one chunk per layer range; the ranges must tile [0, n) with no gap and no overlap ...
   ./solve --kc-scan-merge FDIR GDIR atlas.json out.chunk*.json      --kc-tdir TDIR --kc-raw
   ```

   **Check the merged atlas before trusting it:**
   ```
   grep -o '"t_root_eq_f_layer_sum": [^,]*' atlas.json      # must be: true
   grep -o '"class_row_sums_eq_N": [^,]*' atlas.json        # must be: true
   grep -o '"quotient_marginal_sums_eq_N": [^,]*' atlas.json # must be: true
   grep -o '"class_column_sums_eq_b0_N": [^,]*' atlas.json  # must be: true
   grep -o '"fails": [0-9]*' atlas.json                     # must be: "fails": 0
   ```
   The three middle keys were added 2026-09-08 and assert, in order: every layer's distance-class
   row sums to `N`; every layer's quotient-frame marginal row sums to `N`; and, summed **down** the
   layer axis, the class-`d` mass equals `b0[d] * N`. The third is the only one of these three that
   can see a mass-preserving *rearrangement* — a `d1`/`d2` swap inside one layer row leaves
   `flow[k]` and both row sums untouched. All three are gated against the ladder total rather than
   against `flow[k]`, so they stay meaningful when `flow` is itself the tampered value.
   🔴 **The `gates` object names fourteen checks plus `fails`; the five greps above read four of the checks and `fails`.** Some tail
   checks are guarded by a direct t recursion the tail attempts only when `N <= 2^27`, so they do not run
   at n=31 at all (`SOLVE_C_CLI.md` lists each key and its guard). Every advertised
   field except `t_root_eq_f_layer_sum` collapses to `"see fails"` if *any* gate failed, named or not — the object is coarse but
   never false-positive. Read `fails` first. There is deliberately **no** vertical
   `quotient_marginal` gate: `kc_flookup` re-canonicalises with `f1_canon` on every lookup, so `q`
   indexes *this* layer's canonical mask and is not the same slot at `k+1`; the layer-summed
   quotient marginal has no closed form and must not be asserted. See `SOLVE_C_CLI.md` under
   `--kc-layers / --kc-scan-merge`.
   A merged atlas that reports `"not-run (requires --kc-tdir)"` **is not a failed run — it is an
   unchecked one**, which is worse, because nothing in its verdict line says so: the merge still
   prints `VERDICT: PASS (0 gate failures)`. `solve.py --atlas-queries` and `--atlas-selftest` therefore refuse it at load (Q-564, 2026-10-11) unless `--atlas-allow-t-not-run` is given, and so, since 2026-10-15 (Q-1000), does `--atlas-residual-rank`.
5. **Atlas-derived tables (milliseconds):** everything downstream reads the emitted JSON.

**Hardware and cost, honestly labelled.** Sizing guidance from the project's own instrumented
runs, **not reproducible figures** — they depend on the disk class, the machine and what else it
was doing, so reproduce them by timing your own run rather than by citing these:

| quantity | observed | how to read it |
|---|---|---|
| f-ladder size | **3,293,894,951,830 B ≈ 3.29 TB** at full 31 (`du -sb $FDIR`) | plan storage, not a claim. This row read "~3.1 TB" until 2026-09-05 |
| streaming rate | ~128 MB/s | earlier planning assumed ~2 GB/s and was wrong by ~16× |
| descent cost | ~12.5 s/row cold → ~1 s/row warm | two-phase; a cold first query is not representative |
| `--kc-g-check` | measurably **single-threaded** | core count buys nothing here; size the VM for I/O |
| full scan wall | 🔴 **withdrawn 2026-09-05**; read as *unmeasured, and much longer than the ~48–85 h this row gave*. **No resume flag** in an unchunked pass; `--kc-layers` is the production shape | a preemptible instance will not survive an unchunked pass. The retired figure divided the ladders' **footprint** by a measured rate, but the f-by-g join makes random point lookups into g rather than streaming it — see [CORRECTIONS.md](CORRECTIONS.md) |

The atlas JSON stores all counts as **decimal strings** (they exceed 64 bits — 192-bit values at
full scale), not JSON numbers. Parse with an arbitrary-precision integer type; a naive JSON
float parse silently loses precision.

### What passing this battery does and does not establish

- **Does:** that the ranking, scanning and ladder code agrees with exhaustive brute force on a
  complete small universe, and that the f/g/t ladders satisfy their cut identities layer by layer.
- **Does not:** say anything about the *contents* of the full-31 artifacts. Completeness of an
  enumeration is attested by its canonical sha, not by a forward pass.
- **Does not:** upgrade any C15-scoped estimate to an exact count.
- Emitted certificates are **certificates, not proofs** — they state what was checked, by which
  build, over which scope, and are re-derivable by a reader; they are not a proof of the claim.

Every published number from this program must carry its command line, the build identity
(git hash + source sha), the layer-directory sha registry, its `#provenance` scope line, and the
reader-side re-derivation. A number without its reproduction command is not published, it is
asserted.

*Section by Claude (Opus 5), 2026-08-22. Developed with AI assistance (Claude, Anthropic).
Technique-level prior art is classical throughout (Nijenhuis–Wilf ranking; knowledge-compilation
query taxonomies) — no novelty is claimed for any mechanism, only for the instantiation and the
exactness discipline. Errors are Claude's; corrections invited.*

---

## `scripts/tr12_repro.sh` — the whole battery as one command

*Added 2026-08-22 on branch `v4-query-program`. TR-12 §R step 6 / §8 item 13.*

Everything above is a list of commands a reproducer runs by hand. This is the same list as a
driver: it runs **every query row of the TR-12 query set that has a commanded instrument** against
named ladder directories ⚠ (*narrowed 2026-09-05, QSET finding 1: this read "**every** TR-12 query".
It is not every one — TR-12 §10's capstone additions A–G carry MUST language and have no inventory
row, and some of the inventory's rows are pinned as SKIP or PENDING (13 on 2026-09-05; the battery prints the current `skip=` count). The battery's own
`_EXPECTED_SKIPS.txt` names them, and `documentation/QUERY_INVENTORY.md` §7 discloses the §10
exclusion; the overclaim was here, not in either of those*), diffs each output against a
committed expected-output block, and **exits non-zero on any mismatch**. Shell only — it adds no
`.c` and no `.py` file, and calls `solve`, coreutils, `awk`, `sed` and `bc`.

```bash
scripts/tr12_repro.sh --n9                         # self-contained: builds its own n=9 f/g/t
                                                   # ladders, ~90 s on two cores, no campaign data
scripts/tr12_repro.sh --fdir F --gdir G --tdir T   # full-31 against the mounted ladders
scripts/tr12_repro.sh --n9 --regen                 # re-mint the expected blocks, then READ the diff
scripts/tr12_repro.sh --help                       # every flag and environment knob
```

**Exit status** — `0` every executed row matched (`TR12_REPRO=PASS`, or `PASS:MINTED-<n>` when `<n>`
of those rows had no expected block and this run **wrote** one under `--mint-missing`, so for those
rows nothing was diffed); `1` a mismatch, a non-zero row, or a missing expected block
(`TR12_REPRO=FAIL`, never qualified); `2` usage or environment error.

**Run order is fixed and is not a preference.** `A0` (no ladder) → `A1` (f) → `A2` (f+g) →
`B` (the scan) → `C` (atlas-derived). `--kc-scan` is one long pass with no resume flag that
writes its atlas *once, at the end*, so an interruption at any point before the end yields nothing;
everything cheap is therefore banked before it. (This sentence said "one 48–85 h pass" until
2026-09-05; that wall figure is withdrawn — see [CORRECTIONS.md](CORRECTIONS.md). The *argument* for
the run order does not depend on it and is if anything stronger.) Ordering costs zero and is the cheapest crash insurance available.
The script offers no flag to reorder it. Q3, the Q3 reader check, EW-1 and V4 are **pre-scan** —
they need f+g and no atlas at all.

**Verdicts** are `KEY=value` lines in `$OUT/VERDICTS.txt`, matched with `grep -qx` and never by
output shape:

```bash
grep -qx 'TR12_REPRO=PASS'          "$OUT/VERDICTS.txt"   # the battery
grep -qx 'TR12_Q3_READER=PASS'      "$OUT/VERDICTS.txt"   # one row
grep -qx 'TR12_REPRO_COMPLETE=YES'  "$OUT/VERDICTS.txt"   # ... and nothing was skipped
```

**The first of those is deliberately strict.** Since 2026-09-13 a run that **minted** any expected
block — `--mint-missing` writes one for a row that has none, so that row is diffed against nothing —
reads `TR12_REPRO=PASS:MINTED-<n>` instead, and the whole-line match above stops matching. That is
the intent: a reader who asked for a reproduction is not handed a run that compared nothing. `--n9`
mints nothing, because every block it needs is committed, so the check above is the right one for
it. Where either outcome is acceptable, read `TR12_REPRO_GOLDEN_STATE=DIFFED|MINTED-UNVERIFIED`
beside it, with `TR12_REPRO_MINTED=<n>` counting the rows. `FAIL` is never qualified.

Skipped values are short and machine-matchable — `SKIP:doc-only`, `SKIP:wave3-not-budgeted`,
`PENDING:--kc-coset-census` — with the long human reason on a separate `<TOKEN>_REASON` line.

**A skip is not a pass, and the script will not let it look like one.** Every row that cannot run
is printed in a `SKIPPED` block with its reason, `TR12_REPRO_SKIPPED=<n>` and
`TR12_REPRO_COMPLETE=NO` are emitted, and a parent token with a skipped leg is downgraded to
`SKIP:leg-<child>` rather than reporting `PASS` with a hole in it. A universe with **no** expected
blocks at all is a `FAIL`, not a vacuous pass.

**A minted golden is not a reproduced one.** `--mint-missing` lets a first run at a universe with
no committed expected blocks (n=31) execute: a row with no block is *written* to `--expect` instead
of failing, and counted in `TR12_REPRO_MINTED=<n>` (with the ids on `TR12_REPRO_MINTED_ROWS=`).
Such a row's `PASS` attests exit status and in-row gates only. Rows that already have a block
are still diffed, and the flag is never to be used where goldens exist and are meant to be
enforced — read `TR12_REPRO_MINTED` next to `TR12_REPRO_COMPLETE` before quoting a battery.

**Reader arithmetic is separated from engine attestation.** `--kc-o3-rank --kc-trace` prints
`product(p_i)=1/N EXACT` — that is the *engine* grading its own homework. Row `a2_q3_reader`
re-derives it from the emitted `p_num`/`p_den` columns instead, as three exact integer identities
(`p_den₁ = N`, `p_denᵢ = p_numᵢ₋₁`, `p_numₙ = 1`), and reports `TR12_Q3_READER` separately.

🔴 **CORRECTED 2026-09-05 — until this date the row was NOT exact at full-31, and this paragraph
was false as written.** The identities were decided by awk `!=` over two fields, which awk
evaluates *numerically* through a binary64 whenever both operands look numeric. Below 2^53 — every
n=9 run the battery has ever made, N = 26,112 — that is integer equality. At n=31, N ≈ 1.1×10³⁹,
it is a 53-bit equality: a second-row `p_den` and `g_parent` raised by 1, or by 10²⁰, left the exit
status and the entire row transcript unchanged (`reader_telescoping OK`, `... EXACT`,
`READER_FAILS 0`). Found by Codex review MQ1A finding 3 (executed against the repository's own awk
programme), reproduced here with GNU Awk 5.2.1. The row now forces string comparison of the columns
and refuses any column that is not a canonical decimal integer — a string comparison of canonical
decimals *is* integer equality — and prints `EXACT` only when all identities hold. The pass-path
transcript is byte-identical, so the n=9 goldens did not move.
`scripts/q3_reader_exactness_gate.sh` (`Q3_READER_EXACT_GATE=PASS|FAIL`) pins it: **nine** legs at
full-31 magnitude including the +1 and +10²⁰ cases, **seven** mutants including the original defect,
and it FAILS when pointed at the pre-fix row or at a file lacking the row. Legs 8 and 9 and mutants
M6/M7 were added 2026-09-11 (V3A-041#3) for a second defect in the same row: it checked telescoping
and canonical-decimal shape only, and asserted **none** of the three pre-known V4 tail cells
`g(s_22) = 690,176`, `g(s_24) = 5,624`, `g(s_26) = 52` that
`documentation/PREREG_CLASSA_QUERY_SET.md` publishes and calls checks "a descent that disagrees with
them is wrong". Measured at that tip, `git grep 690176` over `scripts/ solve.py solve.c` returned
nothing, so a full-31 descent carrying `g(s_26) = 51` passed every verdict token this program emits.
The row now compares all three at `NP == 31`, failure-only, so the n=9 transcript is byte-identical. Note that the *consumer's*
`TR12_Q3_READER` (`solve.py::atlas_q3_reader_check`, exact `Fraction` arithmetic over the
`--kc-o3-rank` trace) was never affected; the shell row reads the *other* instrument
(`--kc-profile --kc-tsv`), and the token you grep out of `VERDICTS.txt` is the shell row's. ⚠ *Corrected 2026-09-25 (Q-699, V3A-125#1/#2): the gate above had **nine** legs and **seven** mutants and had **eleven** and **nine** after that fix; it has **nineteen** legs and **fifteen** mutants in this tree (the gate prints the count on every run). Measured before the fix, replacing the row's `p_numₙ = 1` test with `if (0)` left the gate at PASS: no leg presented a trace whose only defect was the terminal numerator (now leg 10 and mutant M8). The canonical-integer test also accepted `0`, so a trace with a zero shell at step 30 (`p_num₃₀ = p_den₃₁ = 0`, then `p_num₃₁ = 1`) printed `1/N EXACT` and exited 0 on a 0/0 factor. The row now accepts **positive** canonical decimals only (now leg 11 and mutant M9). The pass-path transcript is unchanged, so the n=9 golden did not move.*

🔴 **CORRECTED 2026-09-05 — four rows attested a computation other than the one their prose
names (roae-private `D5_QUERY_PROGRAM_REVIEW_2026_09_04.md`, D5-02/-03/-04/-08).** None of them
could be seen at n=9, because each was either n-independent or only wrong at full-31.
*Q8 (`a1_q8_chi2`, `TR12_Q8_CHI2`)*: the row ran `--kc-midn 13 --kc-chi2-samples 20000`, the
engine's n=13 sampler self-test, while TR-12 §Q8 promises a chi-square over 16 rank buckets of the
gallery draws; it now computes exactly that from the `rank` column of `q8_super.tsv` — bucket
`⌊16·rank/N⌋` in `bc` integer arithmetic (a binary64 bucketing is a 53-bit bucketing at N ≈ 1.1×10³⁹),
`chi² = (16·S − k²)/k`, bar 37.70 decided in integers — and the self-test survives as its own row
`a1_q8_midn13` (`TR12_Q8_MIDN13`). Against the 1,000 full-31 draws of 2026-08-07 the row reproduces
the launcher-side figure exactly: buckets `[71,55,64,59,75,58,53,74,51,49,64,60,58,81,60,68]`,
chi² = 20.224. *LS-w0 (`a0_ls_w0`, `TR12_LS_W0`)*: the row ran `--null-pair-constrained 1000000`
(C2|C1 and C3|C1 conditional rates) while TR-12 §4(a)(5) names TR-8's pair-only null, which TR-8
v1.6 made exact — `solve.pair_null_gender_le2_exact()` = 47/445740; the row now evaluates that call
and the Monte-Carlo survives, labelled, as `a0_ls_w0_mc` (`TR12_LS_W0_COND_MC`). *Q7*: TR-12 §Q7
promised serial numbers for the SAT witnesses, but nothing in the battery invokes `sat.py`, so at
full-31 the "ranks of IN members" leg would have been `rank_O3(KW) = 0` alone with `TR12_Q7=PASS`;
the witness leg is now a named skip `a0_q7_witnesses` (`TR12_Q7_WITNESSES=PENDING:kissat`) and a leg
of `TR12_Q7`, so the parent reads `SKIP` — **no non-KW sequence receives a serial number in this
battery**, and that sentence of TR-12 is withdrawn until the witness row exists. ⚠ *(corrected
2026-09-25, CX-93: the witness row exists. `a0_q7_witnesses` verifies the two PINNED witnesses
(`reports/evidence/q7_witnesses/`, produced once with kissat 4.0.4) with no solver on PATH —
`--check-arrangement` IN SUPER and IN C15, not KW, every enforced rule re-scored 0 — so
`TR12_Q7_WITNESSES=PASS` and the skip pin no longer depends on `command -v kissat`; the live re-solve
is the opt-in row `a0_q7_resolve` (`--q7-resolve`, pinned `TR12_Q7_RESOLVE=SKIP:opt-in`), which never
compares bytes. The witness's rank is in TR-12 §Q7: `rank_O3` = 1,969,309,902,352, re-derived with no
ladder by `python3 reports/evidence/q7_witnesses/q7_witness_rank_ladderfree.py`. `d5_04_q7_witnesses_gate.sh` now pins the new contract — red on a planted
C1 break, an IN-C15 rule break, King Wen as the witness, a missing and a malformed file; green on the
pinned files; output byte-identical with and without a solver.)* *Q6 / Q10a shell
legs*: `c_q6` now reports the anchor's per-layer class statistics `anchor_p` and `anchor_class_pct`
(Q-394 §3) instead of the `mass_below` "percentile", and `c_q10a` transcribes the per-layer state
census from the f-ladder sidecars (Q-394 §5) instead of printing N/24 once per layer. Rows: 57 → 60
(45 → 47 pass, 12 → 13 skip; the new skip is the witness leg). Each fix is pinned by its own gate —
`scripts/d5_02_q8_chi2_gallery_gate.sh`, `d5_03_ls_w0_exact_gate.sh`, `d5_04_q7_witnesses_gate.sh`,
`d5_08_q6_q10a_shell_gate.sh` — with mutants, a red test against the pre-fix row and a closure check,
all wired into `scripts/tr12_repro_gate.sh`.

**The n < 31 anchor is a stand-in and is labelled as one.** Q1/Q1b/Q1c/Q3/EW-1/V4 are all "…of
KW", and KW exists only at n = 31. In a reduced universe the driver uses `unrank_O3(⌊N/2⌋)` and
prints `anchor_label=O3-MIDPOINT(...)` in the artifact. Nothing from a reduced run is ever reported
as a King Wen result.

**Shown able to fail** (this is required of it, not optional): corrupting one digit of one expected
block, deleting a block, changing the sampling seed, or passing the banned C3 value `776` instead
of the walk-functional gate each produce a named `FAIL` row and exit `1`; restoring returns exit
`0`. Reproduce any of them in seconds against the n=9 universe before trusting the battery.

The blocks live in `scripts/tr12_expected/n<N>/` — see `scripts/tr12_expected/README.md` for what is and
is not normalised before a diff.

*Section by Claude (Opus 5), 2026-08-22. Developed with AI assistance (Claude, Anthropic). The
driver is a certificate of what the binary does on a named universe, not a proof. Errors are
Claude's; corrections invited.*

## Brute-force prefix checks: `--brute-masses` and `--brute-g` (added 2026-09-28)

Two `verify.c` modes count prefixes by walking to each one. They use no layered DP, no memo table,
no symmetry quotient and no orbit weight. That is a different algorithm class from the engine's
orbit-quotient DP and from this file's own plain DP (`./verify run.out`), which merges prefixes
into `(mask, last, budget)` states. The instance comes from this file's KW table: `build_pairs()`
gives the 32 pairs, C2 excludes distance 5, and the C5 budget `(2,8,13,7,1)` is re-derived from
KW's 31 between-pair boundaries. They answer residuals R2 and R1 of the 2026-09-27 review of the
n=31 f/g/t ladders.

```
./verify --brute-masses RUN.OUT [K] [THREADS]      # K in 1..10, default 6
./verify --brute-g TSV [KMIN] [FMAX] [THREADS]     # KMIN in 18..31 (default 24), FMAX in 0..12 (default 8)
```

**`--brute-masses`** counts every valid length-k prefix from the C4-pinned root (last exit 0) for
k = 1..K. It compares each count with the `mass=` on RUN.OUT's `[f1c5] layer k=` line. For
`runs/20260716_f1c5_c1c2c4c5_d128westus3/run.out` that is the `mass` column of
[FULL31_EXACT_AGGREGATES.md](../reports/FULL31_EXACT_AGGREGATES.md) §1. A layer in 1..K with no
mass line fails, and so does a log with none. The tokens are `BRUTE_MASSES_COMPARED=`,
`BRUTE_MASSES_MISMATCHED=` and `BRUTE_MASSES_RESULT=PASS|FAIL`.

Measured 2026-09-28 on a 16-core worker: K = 7 gave 56; 3,030; 158,364; 7,975,320; 386,225,352;
17,953,712,064; 799,742,878,656. All seven match, in 163 s wall (2,606 s CPU). K = 6 takes 3.4 s.
The work grows with the number of prefixes counted: 3.4 s to 163 s from K = 6 to 7, and
M_8/M_7 ≈ 43, so K = 8 would take about two hours on the same machine. It was not run. The same seven values are the layer masses that
`verify --check-t-ladder` re-derived from the n=31 f ladder's own bytes
([transcript](../runs/20260906_kc_ladders_n31/VERIFY_CHECK_T_LADDER_n31.txt),
`S_k − S_{k+1} = M_k`). So the brute count ties the published column to the ladder for k ≤ 7.

**`--brute-g`** reads a `--kc-profile` trace along King Wen's path, such as
`reports/evidence/tr12/banked_n31_20260922/a2_q3_profile.txt`. That trace has a row per step
s = 1..31, with the f and g ladder values for KW's depth-s state, and an `#alt` row with g for
every alternative child. For every row with s ≥ KMIN the mode rebuilds the state from this file's
KW table and checks that the trace's step rows are that path. It then checks that the row's
placement is a valid child and counts the completions by exhaustive DFS. For every step row with
s ≤ FMAX it counts f instead: every ordering and orientation of KW's first s pairs that is a valid
prefix ending at the same exit with the same budget use. The ladders store per-representative
values that are G-equivariant, so they are compared as they stand. The tokens are
`BRUTE_G_ROWS_CHECKED=`, `BRUTE_G_MISMATCHED=`, `BRUTE_F_ROWS_CHECKED=`, `BRUTE_F_MISMATCHED=` and
`BRUTE_G_RESULT=PASS|FAIL`. A zero g census fails. So does a trace whose step rows leave King
Wen's path, a row that is not a valid child, or a missing step row in KMIN..31 or, with FMAX > 0, in 1..FMAX. A TSV that cannot be opened prints `ERROR: --brute-g: cannot open PATH` on stderr and exits **1**, with none of these tokens.

Measured 2026-09-28 on the same worker, on `a2_q3_profile.txt`:
- `--brute-g … 24 10`: 54 g entries (8 on KW's path, 46 alternatives) and 10 f entries match, in 15 s.
- `--brute-g … 20 11`: 135 g entries (12 + 123) and 11 f entries match, in 343 s wall. KW's own g
  from step 20 to 31 is 227,745,800; 8,889,000; 690,176; 51,280; 5,624; 320; 52; 10; 6; 2; 2; 1.
  f from step 1 to 11 is 1; 1; 3; 6; 18; 75; 378; 4,128; 85,184; 2,059,040; 38,593,744.
- `--brute-g … 18 0` was stopped, unfinished, after 44 min 45 s wall (39,798 s CPU). The 47 g
  entries at steps 18 and 19 sum to about 5.3×10¹¹ completions, and the search visits many dead
  ends besides. KMIN = 18 is therefore a job of hours, not minutes.

**What a PASS does and does not establish.** It pins M_1..M_K and the named individual ladder
entries to counts made without the engine. It says nothing about M_k for k > K, or about any entry
the trace does not name. The review's residuals R1 and R2 get smaller; they are not closed.

*Section by Claude (Opus 5.5), 2026-09-28. Developed with AI assistance (Claude, Anthropic).
Errors are Claude's; corrections invited.*

## S5: `--check-midjoin` (added 2026-10-15)

```
python3 verify.py --check-midjoin FDIR GDIR OUTDIR [--midjoin-walk WALK] [--midjoin-tdir TDIR] [--midjoin-layers A B]
```

**the independent leg of `solve --kc-midjoin`**. It recomputes every gated integer of each `midjoin_layer_<kk>.json` in OUTDIR and diffs them field by field. f comes from this file's plain budgeted recurrence (no symmetry quotient), and is checked state for state against the f layer file. g, and t when given, are read from their layer files through this file's own reader of `F1C5_LAYER_FORMAT.md` (v1 or v2, block size from the header, every block inflated to its exact size). Canonical masks and orbit sizes come from the group derived here. The walk's canonical `last` must be the image of its raw `last` under one of the 48 commuting bit-permutations that carries its raw mask to the canonical one, and every such image must read the same f and g. With t, each layer's `Σ orbit·f·t` must equal the number of search-tree nodes at depth ≥ k, from the recurrence's own layer masses. At n = 9 it also runs an exhaustive brute force over every walk: the walks through each raw state give `W` per orbit and every mass-weighted triple, and through/f gives g at every raw state for the state weighting. The entropy, a display double, is checked to 1e-5. The walk defaults to the one recorded in the JSONs and is re-validated from the rules. Tokens, whole-line: `MIDJOIN_CHECK_LAYERS=<n>`, `MIDJOIN_CHECK_BRUTE=PASS|FAIL|SKIP`, `MIDJOIN_CHECK=PASS|FAIL|ERROR`; exit 0 / 1 / 2. ERROR, never PASS, when OUTDIR holds no layer JSON, a file is unreadable, or n > 13, the f manifest is unreadable or its `pl_hash` disagrees with the one derived here, or the layer JSONs carry a `t` block but `--midjoin-tdir` was not given (then also `MIDJOIN_CHECK_T=UNCHECKED`: no PASS for a partly checked result); a manifest whose `b0` does not sum to n, or a layer JSON that names another instance, is FAIL, exit 1 (Codex FV-S5-K2#12). The JSON set must be exactly layers 0..n; `--midjoin-layers A B` checks exactly A..B-1, the range `solve --kc-midjoin --kc-layers A B` writes, so the folder of a failed or interrupted run is FAIL, and so is a `midjoin_progress.json` that names a layer with no JSON (`MIDJOIN_CHECK_RANGE=` names the range). Every stored g and t entry of each checked layer is then compared with the exact value of a plain backward recurrence over the recurrence's raw states (g = 1 and t = 1 on layer n; g sums its children, t is 1 plus the sum of its children; a g key with no f entry is computed the same way), and every state with f > 0 and g > 0 must be stored; `MIDJOIN_CHECK_G_ENTRIES=` and `MIDJOIN_CHECK_T_ENTRIES=` count the entries compared. The per-layer sums alone constrain a layer's values only together. Measured 2026-10-15 on a 2-core host: n=9 0.4 s, n=13 1.9 s. Nothing is imported from `solve.py`. Shown able to fail by `tests.py::TestS5MidjoinQ822` (a JSON with one count edited is FAIL, naming the field).

*Section by Claude (Opus 5.5), 2026-10-15, porting the n=9 prototype of the S5 design by Claude
(Fable 5.1). Developed with AI assistance (Claude, Anthropic). Errors are Claude's; corrections
invited.*

## The folded-catalog modes of `verify.c`: `--fold-build-f`, `--fold-build-gt`, `--fold-cut`

`./verify` sends every first argument that begins with `--fold-` to the folded-catalog section of
`verify.c`. That section has three modes. Any other name that begins with `--fold-` prints the
section's usage line and exits 2. `./verify` with no argument does not list the three modes.

This section is transcribed from the header comments of that part of `verify.c`, which stay
authoritative: if the two disagree, the source is right and this section is stale.

```
./verify --fold-build-f  --pl P1,..,Pn --b0 a,b,c,d,e --scratch DIR --out OUTDIR [--to K] [--threads T]
                         [--mem-mb M] [--chunk-mb C] [--dump] [--keep] [--resume] [--budget-s S]
                         [--reserve-gb G]
./verify --fold-build-gt --kind g|t --pl P1,..,Pn --b0 a,b,c,d,e --scratch DIR --out OUTDIR
                         [--f-scratch FDIR] [--gall] [--to K] [--threads T] [--mem-mb M] [--chunk-mb C]
                         [--dump] [--keep] [--resume] [--budget-s S] [--reserve-gb G] [--no-count]
./verify --fold-cut CMD ARGS
```

`--fold-build-f` is the out-of-core builder of the folded f layers. `--fold-build-gt` builds the
folded g layers (`--kind g`) or t layers (`--kind t`). `--fold-cut` runs the per-layer checks,
digests and byte ranges; `CMD` is one of `cut`, `rec`, `rowset`, `digest`, `cat`, `summarize`,
`index`, `add`, `sha`, `shatest`. The three modes share no code with `solve.c`. The checks are not
independent of the builders: they share this section's setup code, and they test the stored
numbers against published totals only when those totals are given.

### The two builders

| option | meaning |
|---|---|
| `--pl P1,..,Pn` | the pair list of the instance: n distinct pair indices in 1..31 |
| `--b0 a,b,c,d,e` | the five budget counts; they must sum to n |
| `--scratch DIR` | where the layers are built and kept between layers |
| `--out OUTDIR` | where the log and the digest file are written |
| `--to K` | the last layer to build. The f builder goes up from layer 0 (default: layer n); the g and t builder goes down from layer n (default: layer 0) |
| `--threads T` | 1 to 256 threads (default 1) |
| `--mem-mb M` | the memory the builder sizes its sort and merge buffers with, in MiB (default 1024) |
| `--chunk-mb C` | the chunk in which a stored layer is read, in MiB (default: one eighth of `--mem-mb`, at least 4096 bytes); `--mem-mb` must exceed it |
| `--dump` | also write each layer's digest records to a `.kcd` file in OUTDIR |
| `--keep` | keep the previous layer in the scratch folder; without it the builder removes that layer when the next one is complete |
| `--resume` | go on from the last complete layer found in the scratch folder, and append to the log and to the digest file |
| `--budget-s S` | do not start a layer whose predicted end is past S seconds of run time |
| `--reserve-gb G` | add G GB to the free scratch space a layer needs before it may start |
| `--kind g\|t` | (`--fold-build-gt`) which ladder to build |
| `--f-scratch FDIR` | (`--kind t`, required) the scratch folder that holds the complete f layers |
| `--gall` | (`--kind g` only) the all-states g form: each row holds every state of its level, and a second digest file is written for that form |
| `--no-count` | (`--kind g`) skip the count of canonical masks that is compared with the merge's group count at each layer |

A builder stops before a layer when the scratch folder has too little free space for it, or when
`--budget-s` would be passed, and says so in its log. A builder run that lacks a required option
prints its usage line and exits 2; an argument it does not know prints `unknown argument` and exits
2; a fatal error exits 9.

### The checks (`--fold-cut`)

```
--fold-cut cut       --pl .. --b0 .. --k K --f FDIR (--g GDIR | --t TDIR) [--N DEC] [--tail DEC]
--fold-cut rec       --pl .. --b0 .. --kind g --k K --cur GDIR [--child DIR]
--fold-cut rec       --pl .. --b0 .. --kind t --k K --cur TDIR --gkeys GDIR [--child DIR]
--fold-cut rowset    --pl .. --b0 .. --k K --g GDIR
--fold-cut digest    --pl .. --b0 .. --kind f|g|t --k K --in DIR
--fold-cut index     --pl .. --b0 .. --kind f|g|t --k K --in DIR
--fold-cut summarize --pl .. --b0 .. FILE...
--fold-cut cat       --in DIR --off O --len L [--sha-out FILE]
--fold-cut add DEC...
--fold-cut sha FILE...
--fold-cut shatest
```

| command | what it does |
|---|---|
| `cut` | at layer K, with `--g`: the sum over the f rows of orbit × multiplicity × f × g; with `--N` the sum must equal that decimal. With `--t`: the stored t marks against marks recomputed from f, and the sum over the f rows of orbit × multiplicity × f × t; with `--tail` (the sum of a per-layer figure over the layers above K) that sum must equal the tail plus the same figure at layer K. One of `--g` and `--t` per call |
| `rec` | the recurrence at layer K: with `--kind g`, each g value is the sum of its children; with `--kind t`, each t value is 1 plus the sum of its children on marked slots and 0 elsewhere, and every t row is a g row (`--gkeys`). `--child` names the layer K+1 folder and is needed below layer n |
| `rowset` | the stored g rows of layer K are exactly the rows found by enumerating every mask |
| `digest` | the sha256 of the layer's decompressed stream and its four section digests (masks, off, keys, vals) |
| `index` | one line per row: offset, size, W, key |
| `summarize` | reads the result lines of the other commands from the named files and prints the summary lines and `FOLDCUT=PASS` or `FOLDCUT=FAIL` |
| `cat` | writes bytes [O, O+L) of a layer's stream to standard output (`--off`, `--len`); `--sha-out FILE` names a file for the sha256 of those bytes. It reads raw segment files only |
| `add` | prints the exact sum of the decimals given |
| `sha` | prints the sha256 of each file in the form of `sha256sum` |
| `shatest` | tests the section's SHA-256 code against published test vectors and random buffers and prints a line that begins `SHA_SELFTEST=PASS` on success |

Options of the checks: `--threads T` (default 1); `--mem-gb G`, a cap on the data that `cut`, `rec`
and `rowset` hold in memory (a single row that does not fit: `CHECK_MEM=REFUSED`, exit 4);
`--held-bytes B`, the held budget itself in bytes, used by tests, which overrides `--mem-gb`;
`--gdomain all|P`, which says whether the g inputs hold the all-states rows (`all`, the form
`--gall` writes) or the reachable-parity rows (`P`, the default). For each layer input of `cut`,
`rec`, `rowset` and `digest` there is a pair of options that pin it: the stream read must have the
given sha256 (`--f-sha`, `--g-sha`, `--t-sha`, `--cur-sha`, `--child-sha`, `--gkeys-sha`,
`--in-sha`) and the given decompressed size in bytes (`--f-bytes`, `--g-bytes`, `--t-bytes`,
`--cur-bytes`, `--child-bytes`, `--gkeys-bytes`, `--in-bytes`), else the check fails.

A layer folder holds either raw segment files or gzip parts of the same stream, never both. Exit
status of the checks: 0 pass, 1 fail, 4 the memory cap refused the run, 9 a fatal error. `cut`,
`rec`, `rowset`, `digest`, `index` and `cat` stop with a fatal error on an option they do not take.

The SHA-256 of this section uses the processor's SHA instructions when they are present and
portable code otherwise; the digest is the same. `FOLD_SHA_IMPL=portable` in the environment forces
the portable code.

*Section by Claude (Fable 5.2), transcribed from `verify.c`. Developed with AI assistance (Claude,
Anthropic).*
