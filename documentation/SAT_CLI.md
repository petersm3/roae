# sat.py(1) — SAT / certificate layer for the C1–C5 constraint system

> **CLI references:** this documents **`sat.py`** (SAT / certificate layer). See also the [`solve` C binary](SOLVE_C_CLI.md) (enumerator/verifier) · [`solve.py`](SOLVE_PY_CLI.md) (analysis + ground truth) · [`roae.py`](ROAE_PY_CLI.md) (descriptive analyses).

A command-line reference for `sat.py`, the SAT-encoding and
witness-search tool for the King Wen constraint system. `sat.py`
translates the C1–C5 constraints (and literature-derived composite
rules) into DIMACS CNF, runs an external SAT solver, and decodes /
verifies the result back through `solve.py`.

## NAME

**sat.py** — emit DIMACS CNF for a named constraint target, or search
for a satisfying King Wen–shaped ordering ("witness") via an external
SAT solver, with the answer decoded and re-verified against `solve.py`
ground truth.

## SYNOPSIS

```
python3 sat.py --emit-cnf TARGET OUT.cnf [--with-c3] [--c3-max N] [--c3-min N] [--not-kw] | [--f1-pairs N]
python3 sat.py --decode   MODEL.txt [TARGET]        [--with-c3] [--c3-max N] [--c3-min N] [--not-kw] | [--f1-pairs N]
python3 sat.py --witness  TARGET                    [--with-c3] [--c3-max N] [--c3-min N] [--not-kw]
python3 sat.py --certify-count TARGET               [--f1-pairs N]
                                                    [--expect N] [--keep DIR]
python3 sat.py --rigidity-cnf OUT.cnf               [--run]
python3 sat.py --ccn4-equiv-cnf SIDE OUT.cnf        [--run]     SIDE = fwd | rev
python3 sat.py --c5-selfcheck
python3 sat.py --kw-control TARGET                 [--c3-min N]
```

With no arguments, `sat.py` prints its module docstring (the full target
catalogue) and exits 0. An unrecognised flag — or, since 2026-09-02, an
unrecognised subcommand token such as `--wittness` — exits 1 with
`unrecognised flag(s): …` and writes nothing (before 2026-09-02 a mistyped
subcommand printed the docstring and exited 0). A recognised modifier given
with **no subcommand** (`--with-c3`, `--expect 26113`, `--c3-max 800` on their
own) exits 1 with `modifier(s) … given without a subcommand: nothing was run`
— before 2026-10-01 the stripped modifier left an empty argument list and the
no-argument branch printed the catalogue and exited 0, so a caller checking
the exit status mistook a missing operation for success.

## EXTERNAL-BINARY REQUIREMENTS (all optional)

`sat.py` itself is stdlib-only Python: `--emit-cnf` and `--decode` need
**no** third-party binaries. Three subcommand forms invoke optional external
tools and **exit gracefully with a clear install message** (never a
traceback) if the tool is not on `PATH`:

| Subcommand | Requires on `PATH` | Role |
|---|---|---|
| `--witness`; `--rigidity-cnf OUT.cnf --run`; `--ccn4-equiv-cnf SIDE OUT.cnf --run` | [`kissat`](https://github.com/arminbiere/kissat) (`--run` also uses `drat-trim` when present) | external SAT solver for the witness-search loop; deciding the rigidity CNF |
| `--certify-count` | [`d4`](https://github.com/crillab/d4) **and** `cpog-gen` + `cpog-check` ([CPOG](https://github.com/rebryant/cpog)) **and**, transitively via `cpog-gen`, `cadical` + `drat-trim` — five binaries | d-DNNF compilation + certified model counting |

No other part of `sat.py` (or of the project's Python layer) needs any
of these; everything else works without them.

## DESCRIPTION

`sat.py` is the third canonical source file of the project, alongside
`solve.c` (enumeration, sha-anchored) and `solve.py` (analysis +
ground truth). It was operator-approved 2026-07-02 to add a
SAT/certificate layer.

**Header rule (enforced by the file's own docstring):** `sat.py` must
contain no hand-written constraint *predicates* — rule predicates are imported from `solve.py`, with one exception: the two gender-violation tests inside the gender and CC-N8 builders (`viol_hex`, `viol_ex`) are written locally in `sat.py`, not imported (named 2026-10-17, CX-35T-F); the import-time guards check King Wen's violation set against `solve.rc4_violations` and a local parity identity, not these predicates, which are exercised by the King-Wen-pinned validation targets and `tests.py` `TestSatEmittedClausesNonKW` ("checked against solve.py's parity table at import" until 2026-10-22); the clause arithmetic that positions them (station offsets `base = st2 + 2 + c`, the gender station list) is `sat.py`'s own and is covered by the King-Wen-pinned validation targets and, since 2026-09-29, by `tests.py` `TestSatEmittedClausesNonKW` (the emitted clauses evaluated on the 44 public non-King-Wen witnesses and one constructed sequence that separates an offset mutant) — tested, not derived or proved. Every constraint it
encodes is derived from `solve.py` imports — the single source of
truth for the King Wen ground truth and C1–C5 semantics. A clause that
encodes a C-rule from scratch is "a bug by definition." Every encoding
is round-trip checked (SAT model → `decode()` → `solve.py` constraint
functions) before any UNSAT claim from it is trusted.

The two C5 tables the encoder and the round-trip verifier depend on —
King Wen's 63-transition Hamming multiset `{1:2, 2:20, 3:13, 4:19, 6:9}`
and its 31 pair-boundary multiset `{1:2, 2:8, 3:13, 4:7, 6:1}` — are
**derived at import** by `derive_c5_tables(solve.binary_hexagrams)` (three
`solve.bit_diff` counts sharing no intermediate) and gated by
`c5_tables_guard()` against `solve.h2_kw_multiset()`, the distances over
`solve.build_pairs()`, the cardinalities 63/32/31 and the identity
`tot = wp + between`. `--c5-selfcheck` demonstrates that guard refusing a
common-mode corruption. From 2026-07-02 to 2026-09-02 both tables were
hand-written literals — correct, but in breach of this rule — behind a
guard that compared only their difference and therefore passed a `+1`
applied to both (see [CORRECTIONS.md](CORRECTIONS.md), 2026-09-02).

⚠ **The rule is the file's stated policy, and it currently has two measured
exceptions.** No *clause* is hand-written, but two C5 *parameter* tables are
hard-coded rather than derived (line numbers at `84259168d19c`): `sat.py:139` `BETWEEN_MULTISET`, which builds
the C5 CNF, and `sat.py:143` (at `84259168d19c`) `_tot`, the round-trip verifier's acceptance
multiset. Both are **correct today** — re-derived clean-room on 2026-09-01 from
`solve.binary_hexagrams` and `solve.bit_diff` alone, giving exactly
`{1:2, 2:8, 3:13, 4:7, 6:1}` and `{1:2, 2:20, 3:13, 4:19, 6:9}` respectively.
But the in-file guard at `sat.py:152-154` at `84259168d19c` ties only their *difference* to the
derived within-pair multiset, so an equal edit to both passes it: adding 1 to
the `d = 2` entry of each literal was measured on 2026-09-01 to satisfy the
guard. Deriving both from `solve.py` is a three-line change with no interface
impact; until it lands, read the header rule as holding for clauses, and as
guarded-but-not-derived for these two tables. *(Caveat added 2026-09-01.)*
⚠ **[SUPERSEDED — note added 2026-09-21.** The caveat above describes the
file as it stood on 2026-09-01 and is kept as that record; the paragraph
before it is the current description. Since 2026-09-02 (`73d31e8b`) both
tables are derived at import — `sat.py:255`
`_tot, _wp, BETWEEN_MULTISET = derive_c5_tables(KW)` — and
`python3 sat.py --c5-selfcheck` prints `C5_LITERALS_DERIVED=1` (measured
2026-09-21 at `5219dc43`, rc 0, all five tokens at their passing values).
The line numbers 139 / 143 / 152-154 it cites no longer point at literals.]**

External solvers (`kissat` / `CaDiCaL`) run as separate binaries; their
UNSAT answers are only trusted via DRAT/LRAT certificates checked by an
independent checker. Two are used, and their trust status differs — the
distinction matters, so it is stated rather than blurred:

* **drat-trim** is the checker `verify_all.sh` runs. It is independent of
  the solver but is **not itself formally verified**; it is an ordinary C
  program with a soundness-fix history.
* **cake_lpr** is *formally verified* — its soundness is machine-checked in
  HOL4 down to the machine code. On 2026-07-27 the then-complete 21-certificate
  archive passed `drat-trim → LRAT → cake_lpr` (pinned commit
  `a36874a8b750b43fe4b385b8ddbf5b033e46a3fa`), a chain in which drat-trim
  is an **untrusted elaborator**: cake_lpr checks the LRAT against the
  regenerated CNF directly, so a bad elaboration can only be rejected.

An UNSAT claim resting on drat-trim alone is scoped by an unverified
checker. **As of 2026-09-19 no archived certificate is in that position:
all 24 have passed cake_lpr** — the 21 archived before 2026-09-02 in the
2026-07-27 batch; `core_gender_ccn4_unsat.drat.gz` on 2026-09-02, on a
binary rebuilt from the same pin whose compiled sha is byte-identical to
the batch binary; and the two cardinality-only subsets
`alt_le_14_noY_unsat` / `alt_ge_16_noY_unsat` on 2026-09-19, when the whole
24-certificate archive was re-run through the chain in one pass of the
shipped harness (24/24 `s VERIFIED UNSAT`, 0 FAIL; pin `a36874a8`,
`CAKE_LPR_ID=98c1649d…`, `cake_lpr.S` sha256 `2f3af32d…` —
`reports/certificates/README.md` §Checker coverage carries the full shas
and the scope of what that does and does not certify).
⚠ **[RE-DATED 2026-09-19 — this read "As of 2026-09-02 no archived
certificate is in that position", and went stale the next day: the two
`noY` certificates were archived on 2026-09-03 carrying drat-trim only,
and stayed drat-trim-only until the 2026-09-19 run. The date and the
count are now true as written.]**

⚠ **Two things to know before wiring `cake_lpr` into anything.** It
**exits 0 whether it verifies or fails** — the verdict is the
`s VERIFIED UNSAT` line and nothing else, so any harness that gates on
exit status will pass a rejected proof. And its default heap and stack
(4096 + 4096 MB) exceed an 8 GB host, where it aborts with "failed to
allocate sufficient CakeML heap and stack space"; `--CML_HEAP_SIZE` and
`--CML_STACK_SIZE` are runtime sizing flags of the same verified binary
and do not change what is being checked.
(Third-party solver use authorized by the operator 2026-07-02.)

**How `reports/certificates/verify_all.sh` consumes the two checkers (2026-09-02).**
Each certificate's replay runs through `require_verdict_line`, which captures
the checker's *unfiltered* output into the log first and only then judges it
on two separate legs: the checker's exit status must be 0 **and** the exact
whole line — `s VERIFIED` for drat-trim, `s VERIFIED UNSAT` for cake_lpr —
must be present (`grep -Fqx` on the captured file, never `cmd | grep -q`).
It writes one token per certificate, `DRAT_VERIFIED_<cert>=PASS` (or
`=FAIL rc=<n> verdict_line=<present|absent>`), and after the loop the
script prints `DRAT_CERTS_CHECKED=<n>` (floor 24, a shrunken corpus fails; since 2026-09-29 `<n>` counts only certificates whose drat-trim run passed, where it had counted attempts, so a run in which every certificate failed could have printed 24)
and `ALT_NOY_SUBSET_UNSAT=PASS|FAIL|NOT_RUN` for the two cardinality-only
certificates; since 2026-10-02 each replay is also paired with the King Wen
over-constraint control (`--kw-control`, below), one `KW_CONTROL_<cert>=PASS|FAIL…`
token per certificate through the same `require_verdict_line`, the rigidity
kernel stated `INAPPLICABLE`, and `KW_CONTROLS_PASSED=<n>` (floor 23) after
the loop. Three measured facts explain the shape. drat-trim **exits 0
on a run that checked nothing** — an empty CNF yields
`c ERROR: did not find p cnf line`, no `s` line, rc 0 — so its exit status
alone is fail-open; on a truncated or empty proof of a non-trivial instance
it prints `s NOT VERIFIED` and exits 1 (that is 18 of the 24 archived certificates; the six whose formula unit propagation refutes verify with any proof file, and `reports/certificates/README.md` lists them). drat-trim also **prefixes every
output line with a bare carriage return** (its progress-line erase):
`grep -cx 's VERIFIED'` on a clean run's output is 0, and 1 after
`tr -d '\r'`, which is the one byte the harness normalises. And, as above,
cake_lpr's exit status carries no verdict at all. The cake_lpr leg is
**opt-in**: `CAKE_LPR=/path/to/cake_lpr bash reports/certificates/verify_all.sh`
(add `CAKE_LPR_OPTS='--CML_HEAP_SIZE=2048 --CML_STACK_SIZE=1024'` on an
8 GB host) makes section 3 elaborate every proof to LRAT and section 3c
check each with cake_lpr, tokens `CAKE_LPR_LEG=RUN`, `CAKE_LPR_ID=<sha256>`
and `CAKE_LPR_VERIFIED_<cert>=PASS|FAIL`; an absent or empty LRAT fails
loudly. Unset, section 3c prints `CAKE_LPR_LEG=NOT_RUN` and the shipped
verification is the drat-trim leg — the archive's cake_lpr coverage is
the out-of-band record in `reports/certificates/README.md`
§Checker coverage. `NOT_RUN` is neither a pass nor a failure; a `CAKE_LPR`
that is set but does not resolve is a FAIL, never a silent fallback.

**A third checker, in the shipped harness (section 3d, added 2026-11-12).**
Every archived certificate is also accepted by the formally verified LRAT
checker shipped with Lean 4 (v4.31.0) — `Std.Tactic.BVDecide.LRAT.check`,
whose theorem `check_sound` says that when it returns true the CNF is
unsatisfiable. The run is `reports/certificates/verify_all.sh` §3d, executed
2026-11-12 on all 24 (`LRAT_LEAN_CERTS_CHECKED=24`, `LRAT_LEAN_PLANT=REJECTED_AS_EXPECTED`,
`LRAT_LEAN_AXIOMS=PASS`). What Lean checks is drat-trim's `-L` conversion of
each archived proof against the regenerated CNF — the same relationship the
cake_lpr leg has to drat-trim: the archived DRAT bytes are the input to an
untrusted elaborator, and the verified checker judges what it produces. Two
pieces of untrusted preprocessing sit between drat-trim and Lean, and neither can
cause a false `VERIFIED`, because the checker judges the
file they write with its own theorem: `scripts/lratcheck/renumber_lrat.py`
renumbers drat-trim's lemma ids consecutively (drat-trim's `-L` output has id
gaps where it dropped non-core lemmas, and the Lean checker rejects
non-consecutive ids — the B.14 finding of the n=12 work), and the driver reads
drat-trim's hint-less fresh-variable steps (`id lits 0 0`) as RAT steps with
no resolution candidates. **17 of the 24 proofs are checked against a
tautology-padded CNF whose unsat is proved to imply the original's**: those 17
(kissat 4.0.1 with factoring) use solver extension variables above the CNF's
maximum variable, and `LRAT.check` sizes its formula from the CNF and silently
drops any step naming a variable outside it, so the checker `scripts/lratcheck/`
shipped on 2026-11-10 (`lratcheck`) rejects them — measured, 17 of 17. The
second executable of the same Lake project, `lratcheck_padded`
(`scripts/lratcheck/MainPad.lean`; `Main.lean` is unchanged), appends one
tautological clause on the proof's maximum variable and proves in Lean that
the padded formula's unsatisfiability implies the original CNF's
(`unsat_of_padTaut_unsat`, chained to the library's `check_sound` as
`lratcheck_padded_relies_on`; axioms `propext`, `Classical.choice`,
`Quot.sound` only, checked by `#print axioms` in §3d), so the printed verdict
is about the CNF as regenerated. For the 7 in-range proofs the padded and the
unchanged checker compute the same internal formula and agree, 7 of 7. CNF
regeneration (`sat.py`) is in the trust base, as it is for drat-trim and
cake_lpr; so are the DIMACS parser in `MainPad.lean` (Main's, byte for byte),
the Lean compiler and runtime, and file I/O (the `MainPad.lean` header also lists the library's LRAT parser, and says a defect there is harmless, since `check_sound` holds for every proof). The leg is
automatic when the second executable `lratcheck_padded` has been built in
`scripts/lratcheck/` (`cd scripts/lratcheck && lake build`; the Lean 4 v4.31.0
toolchain via elan, no packages) or `LRATCHECK_PADDED` names the binary; otherwise §3d prints
`LRAT_LEAN_LEG=SKIP_NO_LRATCHECK` and SKIPs by name. Tokens: `LRAT_LEAN_LEG`,
`LRATCHECK_PADDED_ID=<sha256>`, `LRAT_LEAN_<cert>=PASS|FAIL…` per certificate
(whole line `LRAT_LEAN=VERIFIED` and rc 0, through `require_verdict_line`),
`LRAT_LEAN_CERTS_CHECKED=<n>` counting PASS only (floor 24), the plant (one
renumbered proof with its middle add line deleted must be `REJECTED`) and the
axiom census. The mutation control is a deleted add line and not a dropped
hint: a hint naming a formula unit clause is redundant under the Lean checker's
semantics (it assigns a unit on insertion), so that mutant stays verified,
correctly. `reports/certificates/README.md` §Checker coverage carries the
per-certificate column.

Argument parsing is hand-rolled `sys.argv` inspection (no `argparse`);
the dispatch lives in the `__main__` block at the bottom of the file.

## SUBCOMMANDS

### --emit-cnf TARGET OUT.cnf

```
python3 sat.py --emit-cnf alt-le-14 f.cnf
```

Builds the CNF for `TARGET` and writes DIMACS to `OUT.cnf` (both
positional arguments required — exactly `--emit-cnf TARGET OUT`).
Prints a `vars=… clauses=… -> OUT.cnf` summary line. The resulting
file is fed to an external `#SAT` / SAT solver (e.g.
`kissat f.cnf`). `TARGET` is one of the named constraint bundles
below.

#### `TARGET-noY` — the cardinality-only clause subset (2026-09-02)

```
python3 sat.py --emit-cnf alt-le-14-noY f.cnf
python3 sat.py --emit-cnf alt-ge-16-noY f.cnf
```

Emits **exactly the clauses of `alt-le-14` / `alt-ge-16` in which no
ordering (Y) variable occurs**, with the variable numbering unchanged,
so the output is a syntactic subset of the full CNF. The selection rule
is that one predicate: the Y variables are allocated first in `build()`
(`1..1922` = 31 slots × 62 pair/orientation atoms), so "no Y variable"
is "every |literal| > 1922". What survives is the per-boundary distance
`exactly_one`, the C5 per-distance `exactly_k`, the `odd[s] ⇔ T[s,1] ∨ T[s,3]`
definitions and the alternation bound; every C1/C2/C4 clause is dropped.
Measured 2026-09-02: `alt-le-14-noY` keeps **11,073 of 240,039** clauses,
`alt-ge-16-noY` **11,134 of 240,100**, both UNSAT (kissat 4.0.1), both
proofs `s VERIFIED` by drat-trim with ~36.7k / ~11.8k core lemmas — so
neither is decided by unit propagation. The archived files are the
**core-trimmed** proofs (`drat-trim -l` on the raw kissat output, then
re-verified from the trimmed file: ~36.4k / ~11.7k lemmas in core, a
half-truncated copy `s NOT VERIFIED`); trimming cut the gzipped sizes
from 1,049,354 / 330,799 B to 614,082 / 171,203 B. These are the two certificates
`reports/certificates/alt_le_14_noY_unsat.drat.gz` /
`alt_ge_16_noY_unsat.drat.gz`, replayed by `verify_all.sh`, which prints
`ALT_NOY_SUBSET_UNSAT=PASS` when both verify. They certify the *semantic*
claim behind [TR-6](../reports/TR6_PARITY_SKELETON.md)'s "corroborating,
not independent" verdict — the alternation theorem follows from C5's
cardinalities before any ordering variable is consulted — and **not** the
claim "no ordering variable appears in the full proofs" (the archived
`alt-le-14` core contains 356 of them; drat-trim cores are proof-relative).

The extractor prints five whole-line tokens before the summary line —
`NOY_Y_VARS=1922`, `NOY_TOTAL_CLAUSES=…`, `NOY_KEPT_CLAUSES=…`,
`NOY_DROPPED_CLAUSES=…`, `NOY_Y_LITERALS_IN_OUTPUT=0` — and refuses
(exit 1, nothing written) an empty or total subset and any surviving Y
literal, so it cannot vouch for its own filter. Scope is the two
alternation targets only; `plain-noY`, `grand-ccn4-noY` or a `-near-k`
base are refused rather than extrapolated, as are `--with-c3`, `--c3-max`,
`--c3-min` and `--not-kw` (each adds Y-touching clauses the predicate
would then silently remove, so the label would name a formula the file
does not contain). `--witness`, `--decode` and `--certify-count` refuse a
`-noY` target: the Y-free formula has no ordering to decode or count.

### --decode MODEL.txt [TARGET]

```
python3 sat.py --emit-cnf plain plain.cnf
kissat -q plain.cnf > model.txt
python3 sat.py --decode model.txt plain
python3 sat.py --emit-cnf f1c5 n13.cnf --f1-pairs 13
kissat -q n13.cnf > model13.txt
python3 sat.py --decode model13.txt --f1-pairs 13
```

`MODEL.txt` is a **SAT solver's output for the CNF that `--emit-cnf` wrote** —
nothing in `sat.py` writes it (`--witness` runs `kissat` on a temporary CNF and
decodes in-process; it keeps no model file). Until 2026-09-21 this section showed
only the two `--decode` lines, so a reader who pasted them got
`--decode 'model.txt': no such file` (exit 1) — the same fails-when-followed
class as LEADERBOARD's LB-A6/LB-A7 (Q-435). Three facts about the producer side,
each measured on the parser in `_read_model_lits` rather than assumed:
`kissat`'s whole stdout is accepted as it comes (once a `v` line is present the
`s`/`c` lines are ignored; a bare signed-integer list works too), `kissat`
exits **10** on `s SATISFIABLE` (the contract `--witness` itself checks), so
the middle line needs `|| true` under `set -e`; and the `TARGET` and flags given
to `--decode` must be the ones given to `--emit-cnf`, because `--decode`
rebuilds that formula to recover the variable map — a model of a *different*
formula is not recognised as such: it is checked against the rebuilt formula only, and fails when it falsifies one of that formula's clauses, as King
Wen's `plain` model decoded as `grand-strict` does (`MODEL_CHECK=FALSIFIED`, `DECODE_VERDICT=FAIL`), and a full-31 model decoded
with `--f1-pairs N` is `verify=False`, `DECODE_VERDICT=FAIL`, exit 1 (until
2026-09-21 that last case was an `IndexError` traceback: the literals hit some
subset slots but not all, and the boundary walk ran past the partial sequence).

Rebuilds the CNF for `TARGET` (default `plain`, or the reduced subset when
`--f1-pairs N` is given) to recover the variable map, parses the model
(`v`-lines, or a bare whitespace/newline-separated list of signed integers),
decodes the true position variables into a hexagram sequence, and re-verifies
it against `solve.py`'s **base** ground truth — C1 (a permutation of 0..63 in which every slot pair is a complement/reverse partner pair; until 2026-09-29 `verify_seq` checked only the permutation), C2 (no
distance-5 step) and the C5 transition multiset, via `verify_seq`. For a
full-31 target it prints the 64-hexagram sequence, `verify=…`, and the C3
complement distance; for a `--f1-pairs N` subset it prints the 2N-hexagram
sequence and the per-class boundary histogram against the derived budget `B0`.
This is the standalone form of the `decode()` helper the `--witness` loop uses
internally.

Since 2026-09-03 `--decode` is a **verdict emitter**. After the sequence it
prints whole-line tokens (`grep -qx`):

| Token | Meaning |
|---|---|
| `TARGET_RULES=…` | the literature rules `TARGET` enforces strictly (`none` for base targets) |
| `TARGET_RULES_VIOLATED=…` | `rule=count` for every enforced rule with a non-zero `solve.py` score, `none`, or `n/a (base checks failed)`; all **five** rules (parity, rhythm, gender, ccn4, ccn8) are re-scored — until 2026-09-03 only three were |
| `MODEL_CHECK=SATISFIED\|CONSISTENT\|FALSIFIED` | the literals checked against the **formula** by unit propagation: `SATISFIED` = every clause has a true literal; `CONSISTENT` = no clause falsified but some left open (a partial model *can* leave counter registers undetermined — *not refuted*, not proven — but whether it does depends on the formula: measured 2026-09-21, King Wen's 31 Y literals under `plain` propagate to every one of its 6,882 variables and read `SATISFIED` with 0 undetermined clauses, while under `plain --with-c3` the same 31 literals leave 931 C3-ladder clauses open and read `CONSISTENT`; until 2026-09-21 this cell offered "the 31 Y literals of a sequence" as the example, which is false for `plain`); `FALSIFIED` = a clause with every literal false, contradictory input literals, or a literal naming a variable the formula does not have |
| `MODEL_FALSIFIED_CLAUSES=` / `MODEL_UNDETERMINED_CLAUSES=` / `MODEL_FOREIGN_LITERALS=` | the tallies behind that verdict |
| `MODEL_FALSIFIED_BY_FAMILY=family:count;…` | which clause families (C1, C2, C5, `rule parity`, …, `KW pin`, `C3 <= N bound`, …) are falsified. **Scope:** exact when the model assigns every variable (`MODEL_FAMILY_ATTRIBUTION=exact`); for a partial model it is a *first-conflict* attribution (`MODEL_FAMILY_ATTRIBUTION=first-conflict`) — the verdict is propagation-order independent, but which of two clauses forcing opposite values ends up falsified is not, so a family named here beside the expected one may be an artefact of the queue (measured: King Wen's 31 Y literals under `alt-le-14` name `C2 + boundary distance indicators` beside the alternation bound, though KW satisfies C2). The order-independent family-level control is `model_check(cnf, lits, exclude_stages=…)` in `tests.py` (`TestSatLane12`) |
| `MODEL_INPUT_CONTRADICTORY=0\|1` | the model file asserted both `x` and `-x` |
| `DECODE_VERDICT=PASS\|FAIL` | `PASS` iff base checks pass, no enforced rule is violated, C3 is inside the requested window (`--c3-max`/`--c3-min`, default `≤ 776`), and `MODEL_CHECK` is not `FALSIFIED`; the exit status is 0 on `PASS`, 1 on `FAIL` |

The model-check leg is independent of the sequence-level leg: a King Wen model
decoded under `plain --not-kw` passes every sequence check and still fails
(`MODEL_FALSIFIED_BY_FAMILY=not-kw layout exclusion:1`), because the formula
excludes it. Until 2026-09-03 `--decode` consulted no target, re-scored three of
the five rules, carried a literal `776` in place of `--c3-max`, never checked the
literals against the formula, and exited 0 whatever it printed (measured
2026-09-01: a King Wen model decoded as `grand-strict` printed `verify=True`
above three non-zero rule scores and exited 0). An empty model file or a
non-integer token exits 1 with a message (both were tracebacks before).

### --emit-cnf … --f1-pairs N

```
python3 sat.py --emit-cnf f1c5 n13.cnf --f1-pairs 13
```

Emits the **reduced** C1∩C2∩C4∩C5 instance for the group-closed N-pair orbit
union (`N ∈ {3,4,6,7,9,10,12,13,15,16,18,19,21,22,24,25,27,28}`, the 18 rows of
`solve.c`'s `f1c5_unions[]`: one union of whole pair-orbits per realizable size
below 31, the orbit sizes being 3,3,3,4,6,6,6) — exactly the object that
`solve --f1-exact-c1c2c4c5 --f1-pairs N` counts. ⚠ *(Corrected 2026-11-02,
CX-36K: until then `sat.py`'s table held nine of the eighteen rows —
9,13,16,18,19,24,25,27,28 — and this page and the refusal message presented
those nine as the whole domain; 10 and 12 were refused although `solve.c` had
accepted them since 2026-08-09. `tests.py` `TestBatchQ54` now requires the
`sat.py` table to equal the C table.)* The C5 budget `B0` (the target
boundary distance-class multiset) is derived per subset from `solve.py`
semantics via the deterministic first-completion DFS (a port of `solve.c`'s
`f1c5_derive_b0`/`f1c5_b0_dfs`); the print line reports the pair list,
`start_exit`, and `B0`. This is the small-n certified-count probe instance
(TASK #225 §6.4): a scale at which a proof-emitting `#SAT` counter (D4/CPOG)
can compile a certificate, cross-checked against the exact DP count.

`f1c5` is the reduced instance's only name, and it exists only under this
flag: `--emit-cnf f1c5 x.cnf` without `--f1-pairs` is `unknown target: f1c5`
(exit 1). Since 2026-09-21 any other `TARGET` given with `--f1-pairs` is
refused — `--f1-pairs N builds the reduced f1c5 instance, whose only name is
'f1c5'; TARGET '…' has no reduced form`, exit 1, nothing written — because the
C3 and literature-rule targets have no reduced form. Until then the handlers
never read `TARGET` under this flag: measured 2026-09-21 at `5219dc43`,
`--emit-cnf nonsense-target n13.cnf --f1-pairs 13` exited 0 and wrote a CNF
byte-identical (same sha256) to the `f1c5` one — the pre-2026-09-03
silent-drop class, on a positional. An `N` that is not a subset sum of the
orbit sizes (1,2,5,8,11,14,17,20,23,26,29,30), or 31, is refused with the
domain printed from the table (`--f1-pairs 11: no group-closed orbit union of
that size (the pair-orbit sizes are 3,3,3,4,6,6,6; 31 is the full system, not a
reduced instance); have 3,4,6,7,9,10,12,13,15,16,18,19,21,22,24,25,27,28`;
before 2026-11-02 the example here was `--f1-pairs 10`, which is a rung).

### --witness TARGET

```
python3 sat.py --witness moore-strict
```

Builds the CNF for `TARGET`, runs `kissat -q` on it, and — if
SATISFIABLE — checks the solver's model against the formula
(`model_check`, every variable assigned, so the check is a direct
evaluation), decodes the `v`-lines into a 64-hexagram sequence,
re-verifies it via `solve.py` (`verify_seq` plus every literature rule
the target enforces, all five re-scored), and checks the C3
complement-distance window (`--c3-max`/`--c3-min`; default ≤ 776, KW's
ceiling). If the witness fails only the *default* C3 window — C3 not in
the formula — it adds a blocking clause and iterates (up to 200
attempts). **Requires `kissat` on `PATH`** (see the requirements table
above); if it is missing, `sat.py` exits with a clear install message.

> **Every target's enforced rules are re-scored on the decoded witness, the KW-pinned
> encoding-validation targets included (2026-10-23, Codex gpt-6-astra F12-012#5).** Until then
> `sat.py` skipped the re-score for any target whose name contains `kw`, so `moore-kwtest` with its
> `rule parity` family removed and King Wen handed back by a solver stub printed
> `WITNESS_RESULT=WITNESS` (measured); it now prints `ENCODING_DIVERGENCE`, exit 3. A KW-pinned
> target either has no witness (King Wen violates the rule, so the formula is UNSAT) or has King Wen
> as its witness, which the re-score accepts (`rc4-kwexempt`'s exemption is in `rule_scores`).
> Since 2026-10-27 (Codex rev_g8l #1) a witness on a KW-pinned target whose documented expectation is
> UNSAT (`KW_PIN_EXPECT_UNSAT`: `rc4-kwtest`, `ccn4-kwfail`, `ccn8-kwfail`, `ccn8-kwchain-not`,
> `moore-kwtest`, `rhythm-kwtest`) is `ENCODING_DIVERGENCE`, exit 3, whatever the re-score says: the
> re-score runs `solve.py`'s ordinary scorers and cannot see an altered requirement (`ccn4-kwfail`'s
> permuted faces, `ccn8-kwfail`'s locus), so with that family dropped King Wen scored `ccn4=0`,
> `violated={}` (measured). Such a target has no witness by construction; a witness means the
> family that refutes King Wen is missing or weakened.

> ⚠ **Pinned witnesses (2026-09-25, CX-93).** The `moore-strict` and `grand-strict` witnesses
> that TR-12 §Q7 names are **pinned** in `reports/evidence/q7_witnesses/` (produced once with
> kissat 4.0.4; the README there gives the commands, the CNF and model sha256s). The battery
> verifies the pinned sequences *without* a solver (`scripts/tr12_repro.sh` row
> `a0_q7_witnesses`); its opt-in `--q7-resolve` row runs this command live and asserts only the
> `WITNESS_RESULT=WITNESS` token plus the same property checks on whatever ordering comes back —
> never byte-equality with the pinned file, because which satisfying ordering a solver returns
> is build-dependent. On the producing build both targets returned the same ordering at attempt
> 0 (that is an observation, not a contract).

Since 2026-09-03 the loop ends with a whole-line `WITNESS_RESULT=` token
and a matching exit status:

| `WITNESS_RESULT=` | Meaning | Exit |
|---|---|---|
| `WITNESS` | `WITNESS: [...]` printed — passed base, every enforced rule and the C3 window | 0 |
| `UNSAT` | the solver printed the whole line `s UNSATISFIABLE` **and** exited 20 | 0 |
| `SOLVER_ERROR` | anything else from the solver (a bare exit status, a truncated or CR-prefixed verdict line, an `s SATISFIABLE` without exit 10, or — since 2026-10-01 — a `v` line carrying a non-integer token such as `v nope 0`, which was an uncaught `ValueError` traceback with exit 1 and no token before), or a claimed model that does not satisfy the formula — e.g. one that ignores the blocking clauses | 2 |
| `ENCODING_DIVERGENCE` | a genuine model of the formula decodes to an ordering the formula was meant to exclude: base C1/C2/C5 fails, an *encoded* rule is violated, or C3 falls outside a *natively encoded* window — the Q-58 signal, never blocked-and-retried | 3 |
| `EXHAUSTED` | 200 blocking rounds without a verdict | 4 |

Until 2026-09-03 a solver exiting 42 with empty stdout was reported as
`UNSAT (or solver error) at attempt 0` with exit 0 — the same first
token and exit status as a real UNSAT; 200 exhausted rounds printed no
verdict line and exited 0; and the solver's model was never checked
against the CNF (measured with a stub that returned the same assignment
after every blocking clause: believed 200 times).

### --rigidity-cnf OUT.cnf [--run]

```
python3 sat.py --rigidity-cnf rigidity.cnf
python3 sat.py --rigidity-cnf rigidity.cnf --run   # requires kissat; drat-trim optional
```

⚠ **Measured 2026-09-01: the second form exits 1 and writes nothing.** The
global unrecognised-flag guard added 2026-08-28 (`sat.py:1406-1409` at `84259168d19c`) rejects
`--run` before dispatch, printing `unrecognised flag(s): --run`. The `--run`
implementation is intact but unreached (`sat.py:1557-1578` at `84259168d19c` — `kissat`
preflight, `kissat -q`, an expected-UNSAT assertion, and the optional
`drat-trim` leg). Until the guard is taught this flag, emit the CNF with the
first form and run `kissat` and `drat-trim` yourself. *(Behaviour note added
2026-09-01; the paragraph below describes the intended, currently unreachable
path.)*
⚠ **[STALE — note added 2026-09-21.** The note above records the
2026-08-28 → 2026-09-02 window and is kept as that record; it is not the
current behaviour. Measured 2026-09-21 at `5219dc43` on a host without
`kissat`: `python3 sat.py --rigidity-cnf rigidity.cnf --run` **writes the
CNF** (`wrote … (4096 vars, 282760 clauses); encoding self-validation PASS`,
4,400,140 B) and then exits 1 with `kissat is required for --rigidity-cnf
--run but was not found on PATH` — the path the paragraph below describes,
reachable since `sat.py` consumes `--run` before its stray-flag scan
(2026-09-02, pinned by `tests.py`). With `kissat` present the `--run` leg
could not be executed on this host and is described from the source only.]**

TR-5 v2.0 symmetry-completeness rigidity kernel **[expect UNSAT]**: a
bijection on the 64 hexagrams that is edge-preserving on the
Hamming-distance-5 graph (adjacency derived from `solve.bit_diff` — no
hand-written semantics), fixes 0 and its six distance-5 neighbors
pointwise, yet differs from the identity. 4,096 vars, 282,760 clauses.
The encoding is deliberately RELAXED (bijection + one-directional
edge-support only) so its UNSAT is a-fortiori sufficient for the
theorem's kernel. Emission self-validates (the identity assignment must
satisfy every clause except the final not-identity clause) and refuses
to write on failure. With `--run` (see the caveat above): kissat
decides (UNSAT expected, DRAT proof written to `OUT.cnf.drat`), then
`drat-trim` verifies the proof if present on PATH (else the proof is
emitted unverified with an explicit message). With `kissat` absent, `--run`
exits 1 with an install message after the CNF has been written. From
2026-08-28 to 2026-09-02 the stray-flag guard rejected `--run` itself
(`unrecognised flag(s): --run`, rc 1, nothing written), so this documented
form was unreachable; fixed and pinned by `tests.py`. Prose + the
exhaustive non-SAT machine check of the
same kernel: [SYMMETRY_SEARCH.md §Completeness](SYMMETRY_SEARCH.md) and
`solve.py --symmetry-completeness` (gate SC-4).

### --ccn4-equiv-cnf SIDE OUT.cnf [--run]

```
python3 sat.py --ccn4-equiv-cnf fwd ccn4_fwd.cnf          # emit + self-validate; then kissat ccn4_fwd.cnf
python3 sat.py --ccn4-equiv-cnf rev ccn4_rev.cnf          # emit + self-validate; then kissat ccn4_rev.cnf
python3 sat.py --ccn4-equiv-cnf fwd ccn4_fwd.cnf --run    # requires kissat; expects UNSAT; drat-trim verifies the proof when on PATH
python3 sat.py --ccn4-equiv-cnf rev ccn4_rev.cnf --run
```

Added 2026-10-02 (backlog row Q-934). The four-rule conflict theorem (`grand-ccn4`) and three
of its four minimal two-rule cores run through the `rule ccn4` clause family, and until this
date that family was validated at King Wen only (`ccn4-kwtest` / `ccn4-kwfail` above, both
KW-forced) plus a unit-propagation check on 44 public witnesses of which 43 violate the rule.
This subcommand asks the question for **every C1-valid ordering with the (63,0) opening fixed (C1∩C4 — a superset of the C1∩C2∩C4∩C5 base the conflict instances share, so the equivalence covers them; "the universe the conflict instances share" until 2026-10-22) at once** (scoped 2026-10-17,
CX-35T-F: this read "every C1-valid ordering"; an ordering that does not open (63,0) is not representable in
the instance): it emits the
`C1` and inversion-class-counter families of `five-sub-ccn4` as the universe, the `rule ccn4`
family of that build verbatim as one side, and an independently written encoding of CC-N4 as
the other — one existential per station ("some slot holds the orient whose first hexagram is
the required face, with exactly k−2−s palindrome pairs before it"), counted by its own
thermometer chain rather than the shipped counter. `fwd` is *shipped AND NOT spec*, `rev` is
*spec AND NOT shipped*; **UNSAT on both** means the emitted family holds on an ordering iff the
rule does, over the whole universe. Pair-once is load-bearing in the universe: without it a
palindrome pair can recur and both counters go under-determined rather than contradictory
(measured: both sides SAT on an assignment with 27 palindrome-pair slots over 5 distinct pairs).

Before writing, the encoder self-validates solver-free (`ccn4_equiv_validate`): King Wen's
full assignment refutes each instance and does not refute it with the negation family removed
(encoding sanity), and with the spec table replaced by the `ccn4-kwfail` derangement a full
satisfying assignment is exhibited for each side (the instance pattern **can** be satisfied
when the two sides differ). Measured 2026-10-02 with CaDiCaL 1.5.3 (via PySAT) on the emitted
files: `fwd` 7,176 vars / 119,555 clauses UNSAT in 1.1 s; `rev` 8,172 vars / 120,543 clauses
UNSAT in 2.9 s; the spec table permuted → SAT on both sides; station 28 dropped from the spec
→ `fwd` UNSAT and `rev` SAT, as a one-sided weakening must. The population leg beside it
(`tests.py` `TestSatCcn4ClausesBeyondKingWen`: 1,039 seeded C1-valid orderings, 151 satisfying
CC-N4, and four planted mis-encodings that pass both KW-forced gates yet are each caught) is
the solver-free check that the independent encoding is the rule `solve.reg_ccn4` scores.
Every previously emitted formula is byte-identical (`grand-ccn4`, `grander-strict`,
`five-sub-ccn4`, `five-sub-gender+ccn4`, `ccn4-kwtest`, `ccn4-kwfail`, `--rigidity-cnf`;
sha256 compared), so no existing certificate moves.

### --kw-control TARGET [--c3-min N]

```
python3 sat.py --kw-control grander-strict
python3 sat.py --kw-control kw-pin --c3-min 777 | grep -qx 'KW_CONTROL=PASS'
```

The King Wen over-constraint control for an UNSAT target (Q-58; added
2026-10-02, Q-946). Every archived certificate is an UNSAT proof, and DRAT is
monotone: a formula carrying a stray extra clause has the same, or a shorter,
refutation, so a certificate that verifies says nothing about whether the
regenerated formula forbids orderings the target's *statement* does not. The
executable control is King Wen itself: it is C1–C5 valid, and `solve.py`'s own
scorers say exactly which literature rules it violates (parity 2, rhythm 2,
gender 2; CC-N4 and CC-N8 satisfied), so under an UNSAT target KW must falsify
**only** the clause families the target is about and nothing else. Three legs,
each a whole-line token:

| Token | Passing value means |
|---|---|
| `KW_CONTROL_TARGET=<target>` | printed first: the target as given, with `c3>=N` appended after a space when a C3 minimum is set; not a leg |
| `KW_CONTROL_EXPECTED=<f1>;<f2>…` | the families KW may falsify: the target's theorem family (`alternation bound (alt-le-14)`, `C3 >= N bound`, the permuted faces of `ccn4-kwfail` (since 2026-10-27), the shifted locus of `ccn8-kwfail`, the chain negation of `ccn8-kwchain-not`) plus `rule <r>` for each enforced rule the scorers say KW violates. `none` for a target KW satisfies |
| `KW_CONTROL_REFUTED=FALSIFIED` | leg 1: KW's 31 literals refute the full formula (for `EXPECTED=none`, `SATISFIED`: KW is a model) |
| `KW_CONTROL_REST_FALSIFIED=0`, `KW_CONTROL_REST_FOREIGN=0` | leg 2: on the formula **minus** the expected families, nothing is falsified — the exclusion form, which is propagation-order independent (`model_check` docstring) where "which clause ended up falsified" is not |
| `KW_CONTROL_REST_SAT=SAT`, `KW_CONTROL_REST_RESIDUAL=<n>` | leg 2, strong form (2026-10-23, Codex gpt-6-astra F01-001#3): the formula **minus** the expected families is *satisfiable with King Wen asserted* — KW extends to a model of everything the target is not about. `model_check` is unit propagation and reports `CONSISTENT` on clauses it leaves undecided, so a family unsatisfiable by search rather than by propagation (Codex's four clauses over two fresh variables, outside every excluded family) passed the control until this date; now the clauses propagation leaves open (`RESIDUAL`: 0 for 18 of the 23 certified targets, 59–117 for the `-near-k` slot-agreement counters) go to a bounded DPLL, and `UNSAT` or `UNDECIDED` (budget exhausted) is a `FAIL` |
| `KW_CONTROL_EACH_FAMILY_NECESSARY=k/n` | leg 3: each expected family, with the other expected families removed, still refutes KW on its own (`k = n`) — an emitter that silently emitted nothing is caught here |
| `KW_CONTROL_FORM=direct` / `closure(<base>)` | a `-noY` subset's clauses name no ordering variable, so KW's literals propagate nothing there; the control then evaluates KW's unit-propagation closure on the full base formula minus the expected families (conflict-free, hence unique) against the subset |
| `KW_CONTROL=PASS` | all legs; exit 0 iff `PASS` |

`KW_CONTROL_FALSIFIED_BY_FAMILY=` is printed for the record and is **not** a leg: on a partial model it is a first-conflict attribution (a gender forbid
and the counter implication it contradicts blame each other), which is
exactly why the legs use exclusion.

Scope, stated: this is a **family-level** control. An over-constraint hidden
inside a family King Wen already violates (an extra forbid under `rule
parity`, say) is invisible to it, because that family is excluded wholesale;
`tests.py` asserts that limitation so it cannot be read as coverage. It is also a **one-point** control: only King Wen is tried. A stray clause that King Wen satisfies (a forbid on a placement King Wen does not use, say) passes this control, and it can pass the proof replay too: a proof step checked by unit propagation replays unchanged on a formula with one more clause, while a step that needs the RAT rule is not guaranteed to. So `KW_CONTROL=PASS` beside `s VERIFIED` shows that the formula does not exclude King Wen for a reason outside the target; it does not show that the formula excludes nothing else that the target allows. `tests.py` asserts this second limitation too. The
rigidity kernel (`--rigidity-cnf`) is not a sequence formula and has no
target name, so `--kw-control rigidity` is refused (`unknown target`); its
own positive control is `rigidity_validate()`, run before the file is written.
`reports/certificates/verify_all.sh` runs this subcommand beside every
certificate replay (one `KW_CONTROL_<cert>=PASS|FAIL…` token each, the
rigidity kernel stated `INAPPLICABLE`, and `KW_CONTROLS_PASSED=<n>` with floor
23 after the loop); it needs no external binary. `tests.py` pins the expected
family of every certified target in a hand table that
`kw_control_expected()` is checked against, and shows three planted defects —
an over-constraint under a non-theorem family, a theorem family emitting
nothing, a theorem bound KW happens to satisfy — each turn the verdict `FAIL`.

### --c5-selfcheck

```
python3 sat.py --c5-selfcheck
python3 sat.py --c5-selfcheck | grep -qx 'GUARD_REJECTS_COMMON_MODE=1'
```

Behavioural evidence for the header rule on the C5 tables (added
2026-09-02). Prints `KEY=value` verdict lines — gate on them with
`grep -qx`, never on output shape — and exits 0 iff every verdict passes:

| Token | Passing value means |
|---|---|
| `C5_LITERALS_DERIVED=1` | the module tables equal `derive_c5_tables(KW)`; the derivation is input-sensitive (a non-KW sequence yields different tables); no dict literal equal to either table exists in `sat.py`'s AST |
| `GUARD_ACCEPTS_TRUE_TABLES=1` | `c5_tables_guard` accepts the real tables |
| `GUARD_REJECTS_COMMON_MODE=1` | `c5_tables_guard` refuses copies with `+1` applied to **both** tables at d=2 — the corruption the pre-2026-09-02 guard accepted. The red test. |
| `GUARD_REJECTS_CORRUPTIONS=k/n` | the wider battery (common-mode `+1` at every admissible d, on all three tables, a sum-preserving 2↔4 transposition, each single-table `+1`); passing value is `k = n` |
| `GUARD_REJECTS_NON_KW=1` | the guard refuses the tables of a non-KW sequence — anchored to King Wen, not to its input |

Needs no external binary. `tests.py` pins the tokens and repeats the red
test in-process with the reference recomputed from `solve.py` primitives.

### --certify-count TARGET

```
python3 sat.py --certify-count f1c5 --f1-pairs 9 --expect 26112
python3 sat.py --certify-count plain --keep certs/plain
```

Produces a **certified model count of the CNF it emits** for `TARGET`
(or, with `--f1-pairs N`, for the reduced small-n probe instance —
the object `solve --f1-exact-c1c2c4c5 --f1-pairs N` counts).
`cpog-check` (an unverified C prototype) checks the certificate against
that CNF. The certificate covers the CNF's model count only: whether the
CNF's models are the orderings the instance names is a separate step,
stated in NOTES (*What a certified count covers*). *(Reworded 2026-11-08:
this read "an independently certified model count", which claimed more
than the certificate covers; CORRECTIONS.md CX-36Z-A.)*

> **Model-count-safe targets only:** `--certify-count` refuses
> `--with-c3` / `--c3-max` / `--c3-min` / `--not-kw` and `*-near-k` targets. The C3 encoding's
> auxiliary `X` variables are deliberately one-directional (an unforced
> `X` may float true, multiplying the model count), and near-k targets
> leave bare at-most/at-least cardinality registers undetermined — the
> tool would certify a count that is valid **for the CNF** but is *not*
> the count of orderings. Plain/exact-k targets (all auxiliary
> variables functionally determined) are safe and accepted.

> **External dependency (this subcommand only):** `--certify-count`
> requires the **D4** d-DNNF compiler
> (<https://github.com/crillab/d4>) and the **CPOG** toolchain's
> `cpog-gen` / `cpog-check`
> (<https://github.com/rebryant/cpog>; Bryant, Nawrocki, Avigad
> & Heule, SAT 2023) on `PATH` — and, transitively, **`cadical` and `drat-trim`**,
> which `cpog-gen` shells out to. That is **five** binaries, not three:
> measured 2026-08-20, with `drat-trim` absent the n=9 run fails
> (`sh: 1: drat-trim: not found`, rc=1) and no certificate is produced.
> If any of the five is missing, the subcommand exits without a traceback —
> **the rest of `sat.py` works without them**, exactly as `kissat` is
> required only by `--witness` and `--rigidity-cnf --run`. The message
> differs by which binary is absent, and the difference is stated rather than
> blurred: `sat.py` preflights only the three it invokes itself, so a missing
> `d4`, `cpog-gen` or `cpog-check` gets the four-line install message naming
> it (measured 2026-09-21 without `d4`: `… but 'd4' was not found on PATH`,
> rc 1); a missing `cadical` or `drat-trim` is seen only by `cpog-gen`, so it
> surfaces as `cpog-gen failed (rc=1)` with the shell's `drat-trim: not
> found` in the quoted output tail — that is the 2026-08-20 measurement
> above, read from `_run_tool`/`certify_count`, not re-executed (no CPOG
> toolchain on the auditing host). With `--keep DIR`, `DIR` is created and
> `instance.cnf` written *before* the first tool runs, so on such a host they
> exist when the message is printed (measured 2026-09-21: `plain`,
> 3,619,520 B).

Pipeline: (1) emit the DIMACS CNF (the same `build()` /
`build_subset()` machinery as `--emit-cnf`); (2) `d4 -dDNNF … -out=…`
compiles it to Decision-DNNF; (3) `cpog-gen` derives a CPOG
certificate from the CNF + d-DNNF; (4) `cpog-check` verifies the
certificate **against the original CNF** and reports the model count.
The count printed as `CERTIFIED count=…` is `cpog-check`'s: the certificate is
checked against the original CNF by a checker that does not read the compiler's output (`cpog-check` reads the CNF and
`cpog-gen`'s certificate, not `d4`'s d-DNNF, and is an unverified C prototype, as above), the same trust model as the DRAT/LRAT-checked UNSAT
verdicts. D4's own (uncertified) count is cross-checked against it
when parseable; a disagreement is a hard error. *(Reworded 2026-11-10: this read "it is trusted because the certificate is checked independently of the compiler", which claimed more than the check gives; CORRECTIONS.md CX-37A-B.)*

With `--expect N` (the reference count, e.g. from
`solve --f1-exact-c1c2c4c5 --f1-pairs N` — `sat.py` never invokes the
C binary itself) it prints `PASS`/`FAIL` and exits non-zero on `FAIL`.
With `--keep DIR` the `instance.cnf` / `instance.nnf` /
`instance.cpog` artifacts are preserved in `DIR` instead of a deleted
temp directory, together with `d4.tail`, `cpog-gen.tail` and
`cpog-check.tail`: the last 1 MiB of each tool's merged stdout/stderr,
which is where the verdict lines (`CHECK: FULL-PROOF SUCCESS`, `CHECK:
Regular model count = N`) are. `sat.py` keeps only that tail in memory
(since 2026-11-05, CX-36T): `cpog-check` prints two `Looking for
clause` lines per clause lookup, 7.7 GB for the n=9 certificate, and
until then `sat.py` captured all of it, so the n=9 run needed about
22 GB of RAM although `cpog-check` itself peaks below 1 GB.

**What the Lean 4 checkers trust (added 2026-12-07, Q-1102, CX-37H-J).** The pipeline above checks its
certificate with `cpog-check`. Two formally verified Lean 4 checkers appear elsewhere on this page: the LRAT
checker shipped with Lean 4 (§"A third checker" above, and the pieces with no models in NOTES) and the checker
shipped with CPOG (NOTES). Each is formally verified in one precise sense: the checking function has a
soundness proof in Lean (`check_sound`, a theorem of the Lean 4 library, for the LRAT checker; the CPOG
authors' own proof for the CPOG checker, not audited here). The runs used executables that `lake build`
compiled from that Lean code, so each run also trusts the Lean compiler and runtime. That is the same kind of
extra trust a `native_decide` proof carries ([lean/README.md](../lean/README.md), trust-base note). cake_lpr's
theorem, by contrast, reaches the x64 machine code. No run checked a certificate inside the Lean kernel.
[reports/certificates/README.md](../reports/certificates/README.md) §"What the two Lean 4 checkers trust" has
the details, and §"Verification pathways" there lists checking routes this project used, declined, or has
not tried.

## MODIFIERS

| Token | Effect |
|---|---|
| `--with-c3` | Include the C3 complement-distance constraint in the encoding (bounded at KW's C3, 776, unless `--c3-max` overrides). |
| `--c3-max N` | Include C3 and set the maximum total complement distance to `N` (implies `--with-c3`). Values below the structural minimum C3 = 112 (2·8 self-complementary pairs + 8·12 complement couples at slot distance ≥ 1) are refused with a non-zero exit: no C1 layout attains them, and the unary ladder cannot represent such a bound. Consumes the following token as the integer bound. Since 2026-09-03 the `--decode` window label and the `--witness` acceptance test both honour `N` (until then both fell back to a literal `c3 ≤ 776` unless `--c3-min` was also given — measured 2026-09-01 on a C3 = 792 witness under `--c3-max 800`, reported `fail C3`). |
| `--c3-min N` | Encode C3 ≥ `N` (the ≥ side of the unary couple-distance ladder). Does **not** imply the ≤ 776 ceiling — combine with `--c3-max` to window C3 exactly. Unlike the relaxed one-directional ≤ encoding, the ≥ side is exact (two-sided X↔Y binding plus spurious-true-distance-lit kill clauses), so a model's ladder value equals the decoded ordering's true couple-distance sum. Used by the C3 positional certificates (above-ceiling witness `--c3-min 784`, i.e. G ≥ 96; the G = 95 tie witness via `--c3-min 776 --c3-max 776`; and the `kw-pin --c3-min 777` KW-exactness UNSAT gate). Consumes the following token as the integer bound. |
| `--not-kw` | Exclude every ordering whose pair-slot **layout** matches King Wen's (slot s = pair s for all s) — KW itself and all its within-pair orientation variants. Since the excluded set contains KW, any witness is ≠ KW, and stronger: it places at least one pair in a non-KW slot (G is orientation-blind, so an orientation-only variant would tie G trivially). |
| `--f1-pairs N` | Build the reduced C1∩C2∩C4∩C5 instance for the group-closed N-pair orbit union (`N ∈ {3,4,6,7,9,10,12,13,15,16,18,19,21,22,24,25,27,28}`, `solve.c`'s `f1c5_unions[]`; nine of these were missing from `sat.py`'s table until 2026-11-02, CX-36K) instead of the full-31 system — the object `solve --f1-exact-c1c2c4c5 --f1-pairs N` counts. Applies to `--emit-cnf`, `--decode` and `--certify-count` (not `--witness`). `TARGET` must be `f1c5` (any other is refused since 2026-09-21; it was silently ignored before — see §`--emit-cnf … --f1-pairs N`). The C5 budget `B0` is derived per subset. Refuses combination with `--with-c3`/`--c3-max`/`--c3-min`/`--not-kw`: the subset instances encode C1&C2&C4&C5 only (before 2026-08-27 those flags were silently ignored here). Consumes the following token as the integer `N`. |
| `--expect N` | (`--certify-count` only) Assert the certified count equals `N` (the caller-supplied native reference count); prints `PASS`/`FAIL` and exits non-zero on `FAIL`. Consumes the following token as the integer `N`. |
| `--keep DIR` | (`--certify-count` only) Preserve the `instance.cnf`/`.nnf`/`.cpog` artifacts in `DIR` (created if needed) instead of a removed temporary directory, with the three `*.tail` files (the last 1 MiB of each tool's output; since 2026-11-05). Consumes the following token as the directory path. |

All modifiers may precede or follow the subcommand tokens — they are
stripped from `argv` before the subcommand is dispatched.

## TARGETS

`TARGET` names a constraint bundle over the ordering. All targets
layer on the base C1+C2+C4+C5 system (semantics imported from
`solve.py`). Highlights (see the `sat.py` module docstring for the full
catalogue and the expected SAT/UNSAT verdict of each):

| Target | Meaning (expected verdict) |
|---|---|
| `plain` | C1+C2+C4+C5 only — baseline satisfiability sanity. |
| `alt-le-14` / `alt-ge-16` | Base AND odd between-pair transitions ≤ 14 / ≥ 16 (both UNSAT ⇒ SAT-certified parity-alternation theorem; see [PARITY_ALTERNATION.md](PARITY_ALTERNATION.md)). |
| `alt-le-14-noY` / `alt-ge-16-noY` | The cardinality-only clause subset of the row above — every clause with no ordering variable, numbering unchanged (11,073 of 240,039 / 11,134 of 240,100 clauses). Both UNSAT on their own: the alternation theorem is decided by C5's cardinalities alone (TR-6). `--emit-cnf` only; see §`TARGET-noY` above. |
| `moore-strict` | Base AND [Moore 2005](CITATIONS.md#moore2005) parity (all 18) AND [Moore 1989](CITATIONS.md#moore1989) rhythm (0 breaks) — expect SAT → explicit witness. |
| `rc4-strict` | Base AND [Schulz 1990](CITATIONS.md#schulz1990-motifs) gender/position-parity, 0 violations (semantics = `solve.rc4_violations`). |
| `grand-strict` | Moore parity + Moore rhythm + Schulz gender simultaneously ("grand unified precursor" question). |
| `grand-ccn4` / `grander-strict` | The four- / five-rule conflict decisions (#217); UNSAT proves no **C1∩C2∩C4∩C5-valid** ordering is perfect under the combined rule set (the base is stated in the table preamble; repeated here because this row is often quoted alone). |
| `wrap-d5` | Base AND wrap distance d(s63, s0) = 5 — the [McKenna](CITATIONS.md#mckenna-mckenna1975) circular-reading decision (see [CIRCULAR_KING_WEN.md](CIRCULAR_KING_WEN.md)). |
| `ccn4-kwtest` / `ccn4-kwfail` | CC-N4 encoding validation, both KW-forced: `ccn4-kwtest` adds the ccn4 clauses as-is (expect **SAT** — KW satisfies CC-N4); `ccn4-kwfail` permutes the required S25–S28 face hexagrams (S25↔S26 and S27↔S28 values swapped) so KW mismatches all four stations (expect **UNSAT**). The required faces are derived at import from `solve.reg_ccn4`/`solve._reg_stations` (not hand-written), and the negative gate catches an over-constrained ccn4 encoding that a SAT-expected gate alone cannot. *(2026-10-02, Q-934: both gates pin King Wen, and four planted mis-encodings pass both — `base = st2 + 4`, a counter saturating at 2, station 28 unenforced, the palindrome forbid removed — so they are the KW round-trip, not the validation of the family; that is `--ccn4-equiv-cnf` below, UNSAT on both sides, plus the 1,039-ordering population in `tests.py`.)* |
| `*-kwtest` / `*-kwexempt` / `*-kwfail` / `*-kwchain` | Encoding-validation targets that force KW and assert the expected verdict — the two-language gate that the clauses match `solve.py` semantics. |
| `BASE-near-k` | Any target above AND "differs from King Wen in at most `k` slots" (`k` in 0..31; a slot differs when its (pair, orientation) content does) — the minimal-repair form ([TR-2](../reports/TR2_THE_RULES_CONFLICT.md): `moore-strict-near-2` UNSAT, `moore-strict-near-3` SAT). The suffix **conjoins**: the base's own clause family is still emitted (2026-09-19, Q-648 — until then `alt-le-14`, `alt-ge-16` and `wrap-d5` keyed on the full target string, so a suffixed target silently built the plain `near-k` formula and King Wen passed a check he must fail). **Refused** on the KW-pinned bases (`kw-pin`, `*-kwtest`, `*-kwfail`, `rc4-kwexempt`, `ccn8-kwchain*`): the pin already forces every slot, so the label would name a relaxation the formula does not contain. `-noY` and `--certify-count` refuse it as documented above. |

## EXAMPLES

Emit CNF for the parity-alternation lower branch and solve it directly:

```
python3 sat.py --emit-cnf alt-le-14 f.cnf && kissat f.cnf
```

Search for an explicit ordering satisfying both Moore rules:

```
python3 sat.py --witness moore-strict
```

Reproduce the four-rule conflict theorem (`grand-ccn4` enforces exactly Moore parity +
Moore rhythm + Schulz gender + CC-N4), and the five-rule union that adds CC-N8
(`grander-strict`):

```
python3 sat.py --emit-cnf grand-ccn4 f.cnf && kissat f.cnf
python3 sat.py --emit-cnf grander-strict f.cnf && kissat f.cnf
```

What that UNSAT rests on, as of 2026-10-02: the `rule ccn4` family in those formulas is
shown equivalent, over every C1-valid ordering with the (63,0) opening fixed (C1∩C4 — a superset of the C1∩C2∩C4∩C5 base the conflict instances share, so the equivalence covers them; "the universe the conflict instances share" until 2026-10-22), to an independent encoding of CC-N4
(`--ccn4-equiv-cnf fwd` and `rev`, both UNSAT), and that independent encoding agrees with
`solve.reg_ccn4` on a seeded population of 1,039 orderings of both polarities
(`tests.py` `TestSatCcn4ClausesBeyondKingWen`). What remains outside any of these checks is the
registry's reading of Schulz — that `solve.reg_ccn4` is the rule Schulz 2011/2016 states — which
is a question about the source, not the encoding:

```
python3 sat.py --ccn4-equiv-cnf fwd ccn4_fwd.cnf --run
python3 sat.py --ccn4-equiv-cnf rev ccn4_rev.cnf --run
```

Decide the circular (wrap-around) reading:

```
python3 sat.py --witness wrap-d5
```

Reproduce the grand-strict witness:

```
python3 sat.py --witness grand-strict
```

Certified count of the N=9 probe instance, checked against the native
reference count (requires `d4` + `cpog-gen`/`cpog-check` on `PATH`):

```
python3 sat.py --certify-count f1c5 --f1-pairs 9 --expect 26112
```

## EXIT STATUS

The scientific verdict is conveyed on stdout as whole-line tokens
(`vars=/clauses=` summary for `--emit-cnf`; `DECODE_VERDICT=` for
`--decode`; `WITNESS_RESULT=` for `--witness`; `C5_…`/`GUARD_…` for
`--c5-selfcheck`), and since 2026-09-03 the exit status agrees with the
token: `--decode` exits 0 on `PASS`, 1 on `FAIL`; `--witness` exits 0 on
`WITNESS`/`UNSAT`, 2 `SOLVER_ERROR`, 3 `ENCODING_DIVERGENCE`, 4
`EXHAUSTED`. Trust in an UNSAT verdict still comes from an external
DRAT/LRAT certificate checker, not from `sat.py`'s own exit status.
`--certify-count` exits non-zero on a `--expect` `FAIL`, on any toolchain
failure, and (like `--witness` with `kissat`) when its required external
binaries are not on `PATH` — the latter with a clear install message.
`--rigidity-cnf --run` and `--ccn4-equiv-cnf SIDE OUT.cnf --run` (a SIDE other than `fwd`/`rev` exits 1 before anything is built) exit non-zero when `kissat` is absent, when the
verdict is not UNSAT (whole line **and** exit status 20, since
2026-09-03), or when `drat-trim` is present and does not verify the
proof. `--c5-selfcheck` exits 0 iff every verdict token has its passing
value; so does `--kw-control` (`KW_CONTROL=PASS`, since 2026-10-02). An unrecognised flag or subcommand token exits 1; so does a
recognised modifier on a subcommand it does not apply to (e.g. `--expect`
with `--emit-cnf`), a wrong argument count (`--emit-cnf plain` with no
`OUT.cnf` — it printed the help banner and exited 0 before 2026-09-03),
and an `OUT.cnf` that cannot be written (checked before the build): a new
file in a directory that does not exist or is not writable, an existing
file that is not writable, or a path that is a directory. An existing
writable file is accepted regardless of its directory, so `/dev/null` is a
valid `OUT.cnf` for a build-only check (e.g. `--emit-cnf plain /dev/null
--with-c3 --c3-max 111` exercises the below-minimum refusal without
touching disk). Before 2026-09-24 the check required the *directory* to be
writable even for an existing file, so `/dev/null` was refused as "not
writable", and a directory given as `OUT.cnf` was an `IsADirectoryError`
traceback after the build.

## NOTES

- `--decode MODEL.txt [TARGET]` is now wired in `__main__` as a standalone
  subcommand (it decodes/re-verifies a solver model; `--witness` uses the same
  `decode()` helper internally).
- `--f1-pairs N` reduced-subset instances derive two *parameters* — the
  group-closed pair-orbit partition and the C5 budget `B0` — from `solve.py`
  primitives, ported from `solve.c`'s `f1c5` path. As with every target, no
  constraint clause is hand-written; the reduced B0 values and reference counts
  are pinned in `tests.py` (`TestSatC5Subset`); `--certify-count` is the
  proof-emitting `#SAT` side of the model-count cross-check at these N
  (the C-binary side is `solve --f1-exact-c1c2c4c5 --f1-pairs N`, run
  separately). The D4/CPOG invocation format is
  **run-validated**: 2026-08-20, and reproduced 2026-08-26 on a
  separate host with the toolchain rebuilt from source, giving a **certified
  n=9 count of 26,112**, agreeing with the native reference; the `--expect`
  control has been shown able to fail (2026-08-26, `--expect 26113` →
  `expect=26113 certified=26112  FAIL`, exit 1). The certificate itself is
  **not shipped** — the n=9 `instance.cpog` is 1,392,854,105 B — so it is
  identified by hash instead: `instance.cpog` sha256
  `b311715fcc4e225fb7dfc2e444141aa1011739b23b9d017fa94ba4843921a087`,
  `instance.cnf` (71,429 B) sha256
  `800fde577c86e99ed611ebc6088c49a083169b8c6ffeb510df1a965946335f16`, and
  `instance.nnf` (1,834,177 B) sha256
  `2317b6c2bc813c287f07465aa3d0119c46cf4537b7da4cf814d3f8cb03d7ddc8`,
  produced with
  **d4 v1 `333370cc`, CPOG `a97ed854`, cadical `c6073042`, drat-trim
  `2e3b2dc0`** under gcc 13.3.0, `cpog-check` reporting FULL-PROOF SUCCESS.
  Regenerate with `--certify-count f1c5 --f1-pairs 9 --keep DIR` and compare
  the sha. *(Artifact identification added 2026-09-01; the two run dates above
  previously stood without any hash or toolchain pin.)*
  On 2026-11-07 the certificate was regenerated with the pinned toolchain
  (all three hashes above matched) and was also accepted by the formally
  verified Lean 4 checker shipped with CPOG (`VerifiedChecker/` in CPOG
  `a97ed854`, built with Lean v4.4.0-rc1): `PROOF SUCCESSFUL`,
  `Model count: 26112`. That checker checks the certificate against the
  CNF. It does not check the step from the CNF to the orderings, which is
  unchanged (*What a certified count covers*, below). *(Added 2026-11-08.)*
  **No certified count exists at n=13** — `d4` v1 (crillab `333370cc`, which
  was upstream v1 HEAD when checked on 2026-08-21, so no upstream fix exists)
  overflows a **signed 32-bit index in its DAG storage**: `idxUnitLit` in
  `DAG/Branch.hh`, which holds the return of `saveUnitLit` in `DAG/DAG.hh`. It
  segfaults after 298,549,248 DAG nodes (13,185 s), before writing the n=13
  d-DNNF; a wrapped node count of -84,627,967 was observed at the crash. So
  2,063,395,607,040 remains an engine/DP result and must not acquire
  "certified" by proximity. (The absent-tools graceful path is gated in
  `tests.py`.) *(Diagnosis attributed to a named source symbol and a pinned
  commit 2026-09-01; it was previously asserted with neither.)*
- **Certified counts at n=3, 4, 6 and 7: 48, 144, 1,920 and 38,016**
  (run 2026-11-05; published 2026-11-08). Each is a certified model count
  of the CNF `sat.py --emit-cnf f1c5 OUT.cnf --f1-pairs N` emits, with the scope
  stated for n=12 below. These rungs are small enough that each was
  certified whole, as one CPOG certificate checked by `cpog-check`, by the
  driver used for n=12 (`scripts/decomp_certify_v3.py` with
  `--force-split-depth 0` and `--expect` set to the count from
  `solve --f1-exact-c1c2c4c5 --f1-pairs N`); each run ended with one piece,
  `DECOMP_RESULT=PASS` and `N12_POSTCHECK=PASS`. The certificate sha256s
  are `8c38caed85b8b82d9839623afd324c497fb43cbc44048cbe75504aa587192f5e`
  (n=3), `ecc401e19c06e079e0d0df09dc41f325522ce6156fc090aa522bff2b7441f742`
  (n=4), `90c4127f9823cb07b7c78e4de79b2933f490c1cd02d09203175c1af8bba71058`
  (n=6) and `cd972c67cdf9205f4f8ceb120ee43eef3f57c0b71430e70ed2488582bb6fa3b6`
  (n=7); they were regenerated on 2026-11-08 with the same hashes. The n=3,
  4, 6 and 7 certificates were also accepted by the formally verified Lean 4
  checker shipped with CPOG (`VerifiedChecker/`, built at Lean v4.4.0-rc1).
  *(Added 2026-11-24, Q-1096, CX-37G-W.)* At n = 3, 4, 6, 7 and 9 the counts
  48, 144, 1,920, 38,016 and 26,112 are also proved in Lean 4
  (`lean/RungAnchors.lean`, `rung3_card` to `rung9_card`) from the
  constraint predicates over orderings of the hexagrams, with no SAT
  encoding involved. At n = 6, 7 and 9 the kernel evaluates a counter, and
  structural proofs show that its value is the number of valid orderings;
  at n = 3 and 4 it evaluates the length of a pruned candidate list, and the
  counter gives the same two numbers. The pair lists are computed in the
  same file as orbit unions; which orbits make a rung, the King Wen sequence
  and the budgets are constants of that file, and the budgets are checked
  against a Lean restatement of `derive_b0`. What the counts test: at n = 3
  every ordering that satisfies C1 and C4 also satisfies C2 and C5; at n = 4
  it is C5 that cuts 384 to 144, and a second budget also gives 144; C5
  implies C2, so C2 is tested separately, without C5. At n = 6 C2 cuts
  46,080 orderings to 23,040, all at the opening boundary. Between placed
  pairs it is tested on a six-pair orbit union that is not a rung, where it
  cuts 46,080 to 27,264 and removes none at the opening boundary. At n = 9,
  a rung that contains that union, exactly 63,366,144 orderings satisfy C1,
  C2 and C4 (`rung9_c142_card`). That number is TR-11 §4a's validation
  union U1 (also `VERIFY.md` Target 2), and this is its first
  kernel-checked proof. The file has the same author as the enumerator and
  the encoder.
- **Certified count at n=12: 133,118,976** (run finished 2026-11-07;
  published 2026-11-08). The count is a certified model count of the CNF
  `sat.py --emit-cnf f1c5 n12.cnf --f1-pairs 12` emits (sha256
  `4ef27df3622dbf82be5a1f22fbbe61d73e19082fea315cd32e0713a815427025`,
  924 variables, 13,816 clauses): `cpog-check` (an unverified C prototype)
  and `drat-trim` certify each piece and a syntactic partition check
  witnesses the sum. That this CNF's models correspond one-to-one to the
  valid walks of the reduced C1∩C2∩C4∩C5 instance is machine-checked for
  an abstract model of the encoder (`lean/SatEncodingFidelity.lean`,
  uniform in n) and carried to the emitted file by a measured but not
  machine-checked correspondence; that the instance is the one
  `solve --f1-exact-c1c2c4c5 --f1-pairs 12` counts rests on the ported
  union table and budget derivation, checked by tests and by three
  agreeing instruments, not by Lean. It is not a certificate of any n=13
  quantity.

  *How it was done, in plain terms.* The n=12 CNF is too large for one
  certificate, so it was cut into pieces. Each cut uses one of the CNF's
  own "exactly one of these" clauses: a piece is the CNF plus one extra
  one-literal clause per cut, so every model lands in exactly one piece.
  The run made 529 cuts and ended with 12,168 pieces. Each piece got its
  own check: the 7,085 pieces that have models went through `d4` →
  `cpog-gen` → `cpog-check` (`CHECK: FULL-PROOF SUCCESS` plus the count
  line), and the 5,083 pieces with no models went through `cadical` and
  `drat-trim` (`s VERIFIED`). No piece was counted without a certificate.
  A separate program, `scripts/n12_partition_all.py`, which imports
  nothing from the driver, rebuilt every cut from the source CNF and
  checked with `scripts/q424_partition_check.py` that the pieces split
  their parent exactly. It also checked that each certified piece file
  has the same sha256 as the piece rebuilt from the source CNF.
  `scripts/n12_postcheck.sh` then re-added the piece counts with `awk` and
  required every piece's verdict lines: `N12_POSTCHECK=PASS`. Every cut
  was made for size, never because a check failed: 447 pieces were over
  the projected certificate-size limit, 57 ran out of memory in `cpog-gen`
  at the 6 GiB per-tool cap, and 25 cuts at the top two levels were made
  on purpose. The run took 208,192 s (about 58 h) on an 8-vCPU, 15 GiB
  host, two pieces at a time, with the toolchain pins of the n=9 run
  above. The driver is `scripts/decomp_certify_v3.py`; the copy that ran
  had sha256 `0fdbc5fd5d97f76293ce9e0d7720329e271f35d7c04bd3e666b8586341ceb1e7`,
  and the shipped copy differs from it only in five lines of its opening
  docstring (names of internal notes and of the host were taken out; no
  code changed), so a re-run's log prints the shipped copy's sha256, not
  this one. The copies of `n12_partition_all.py` and `n12_postcheck.sh`
  that ran also differ from the shipped ones in docstring or comment lines
  only. `q424_partition_check.py` differs from the copy that ran only in its input checks: the shipped copy also refuses a malformed header or an unterminated clause with `PARTITION_CHECK=FAIL` where the copy that ran used `assert`, and refuses a results file given without the expected count. On well-formed pieces, called with three arguments as `n12_partition_all.py` calls it, the two give the same result. The
  certificates are not shipped (the largest piece proof is 4.4 GB). Their
  hashes are in the run's ledger files, which are not in this repository.
  The count has been produced by one run on one host.

  ⚠ **[UPDATED 2026-11-24 (Q-1093)** — this compared the files as shipped
  on 2026-11-08. Since 2026-11-24 the shipped driver also runs the two
  verified checkers on every piece (the bullet "The driver now runs both
  verified checkers itself"), and `n12_partition_all.py` and
  `n12_postcheck.sh` read its new columns, so all three differ from the
  copies that ran in code as well; `835250de` has the earlier copies.**]**

  ```
  python3 sat.py --emit-cnf f1c5 n12.cnf --f1-pairs 12        # sha256 4ef27df3…
  python3 scripts/k37_isclause_port.py 12 n12.cnf              # K37_BRIDGE_N12=MATCH
  python3 scripts/decomp_certify_v3.py n12.cnf --bin DIR --expect 133118976 \
      --jobs 2 --vcap-kb 6291456 --timeout 3600 --disk-gate-mb 6000 \
      --force-split-depth 2 --max-pieces 200000 --workdir n12_work > n12_run.log 2>&1
  bash scripts/n12_postcheck.sh n12.cnf n12_work n12_run.log 133118976   # N12_POSTCHECK=PASS
  ```

  `DIR` holds the five pinned binaries (`d4`, `cpog-gen`, `cpog-check`,
  `cadical`, `drat-trim`). The run log opens with the sha256 of the
  driver, of each binary and of the CNF, so a log names what produced it.
  `scripts/k37_isclause_port.py` is the measured correspondence named
  above: it rebuilds the clause set from the constructors of
  `lean/SatEncodingFidelity.lean` (a Python port, not Lean) and compares it
  with the clauses in the emitted file; it matched at n=3, 4, 6, 7, 9 and 12.

  ⚠ **[UPDATED 2026-11-24 (Q-1093)** — with the driver as shipped since
  2026-11-24, the `decomp_certify_v3.py` command above also needs `checker`
  and `lratcheck` in `DIR`; it then runs the two verified checks as it
  goes, which the n=12 run did not do. To repeat the run as it was made,
  add `--no-lean`: the result line then ends `LEAN=SKIPPED`, and the
  verified checks are the separate passes described below. The same
  holds for the n=10 command and for the n=3, 4, 6 and 7 runs.**]**
- **What a certified count covers.** A certified count (n=3, 4, 6, 7, 9 and 12
  above) is a model count of the emitted CNF. The certificate does not
  show that the CNF encodes the problem; that step is the Lean model
  theorem for an abstract encoder plus the two non-Lean bridges named in
  the n=12 paragraph, and the same scope applies at every rung listed here. *(Added
  2026-11-08 with CX-36Z-A.)*
- **Certified count at n=10: 123,677,568** (run 2026-11-08; published
  2026-11-10). It is a certified model count of the CNF
  `sat.py --emit-cnf f1c5 n10.cnf --f1-pairs 10` emits (sha256
  `271e80a6c264bfb31a2e373b7119945467adb68dbe8f3408f3a6afdb976bf5a0`,
  550 variables, 7,834 clauses), with the scope stated for n=12 above;
  `scripts/k37_isclause_port.py 10 n10.cnf` gives `K37_BRIDGE_N10=MATCH`. The
  method is the n=12 one. The run made 1,050 cuts and ended with 19,951
  pieces: `cpog-check` certified the 9,497 pieces that have models and
  `cadical` + `drat-trim` the 10,454 that have none, and
  `scripts/n12_postcheck.sh` gave `N12_POSTCHECK=PASS`. It took about
  3.7 h on a 128-vCPU host, with the toolchain pins of the n=9 run. The
  run was stopped once, after 15 minutes and 225 piece attempts made by
  the n=12 driver, and resumed with a variant of it,
  `scripts/decomp_certify_v3_pipe.py`. The variant changes two things:
  it drops `cpog-check`'s `Looking for clause` lines in a `grep` filter
  before Python reads the output (they had slowed the driver; no verdict
  line can be dropped), and, when `SATCERT_PIECE_TMP` is set, it writes
  the piece files to that directory (here a RAM disk). Piece
  construction, gates, verdict parsing, ledgers and resume are the n=12
  driver's code. The copy that ran had sha256
  `0dd18fa92e78843ebc50dc5b8f2a44116b29dd501b0f7a478234a9b96720ce81`;
  the shipped copy differs from it in docstring and comment lines only.
  The command below is the resumed run's (the first 15 minutes used
  `--jobs 28 --vcap-kb 8388608 --disk-gate-mb 6000`). A fresh run may
  cut the CNF differently; the total it must reach is the same.

  ⚠ **[UPDATED 2026-11-24 (Q-1093)** — true of the variant as shipped on
  2026-11-10; since 2026-11-24 it carries the same in-line Lean checks as
  the driver. `tests.py` still requires the two files to differ in
  `run` and `attempt_piece` only.**]**

  ```
  python3 sat.py --emit-cnf f1c5 n10.cnf --f1-pairs 10        # sha256 271e80a6…
  python3 scripts/k37_isclause_port.py 10 n10.cnf              # K37_BRIDGE_N10=MATCH
  SATCERT_PIECE_TMP=/dev/shm/n10_pieces python3 scripts/decomp_certify_v3_pipe.py n10.cnf \
      --bin DIR --expect 123677568 --jobs 32 --vcap-kb 4194304 --timeout 1800 \
      --disk-gate-mb 12000 --force-split-depth 3 --max-pieces 400000 --workdir n10_work > n10_run.log 2>&1
  bash scripts/n12_postcheck.sh n10.cnf n10_work n10_run.log 123677568   # N12_POSTCHECK=PASS
  ```
- **The n=12 and n=10 pieces, checked again by formally verified
  checkers** (runs 2026-11-08 and 2026-11-09; published 2026-11-10).
  Every piece with models (7,085 at n=12, 9,497 at n=10) was also
  accepted by the formally verified Lean 4 checker shipped with CPOG
  (`VerifiedChecker/` in CPOG `a97ed854`, built with Lean v4.4.0-rc1),
  and the counts it printed sum to 133,118,976 and 123,677,568. Every
  piece with no models (5,083 at n=12, 10,454 at n=10) was also accepted
  by the formally verified LRAT checker shipped with Lean 4 (v4.31.0).
  *(Added 2026-11-24, Q-1098, CX-37G-Y.)* Every piece with no models
  (5,083 at n=12, 10,454 at n=10) was also accepted by a second formally
  verified checker, cake_lpr (pin `a36874a8b750b43fe4b385b8ddbf5b033e46a3fa`,
  `cake_lpr.S` sha256 `2f3af32d…`, built with gcc 13.3.0, binary sha256
  `1822ca1e…`). Each piece was rebuilt from the source CNF and had to
  match the run's recorded sha256; `cadical` 3.0.1 wrote a new LRAT proof;
  cake_lpr had to print the whole line `s VERIFIED UNSAT` (its exit status
  is not used). All 15,537 were accepted on the first attempt (run
  2026-11-22). cake_lpr's correctness proof covers reading the CNF file as
  well as checking the proof, and it shares no code with the Lean checker.
  This pass ran once, on one host. It covers only the pieces with no
  models; the pieces with models and the cut tree are checked as described
  here. The runner is `scripts/cake_lpr_run.py` (command below the one
  for `lrat_run.py`).
  The cut tree has its own certificate (below). Every piece was accepted
  on its first attempt (the n=10 LRAT pass had one false start, with a
  time cap set too low, that checked no piece). Each pass ran once, on
  one host.

  *How.* The run had deleted its certificates, so each piece was rebuilt
  from the source CNF. Its CNF had to have the sha256 the run recorded.
  For a piece with models, the pinned `d4` and `cpog-gen` rebuilt the CPOG
  certificate, whose sha256 and size had to equal the run's record; then
  `checker --count piece.cnf piece.cpog` had to print `PROOF SUCCESSFUL`
  and a `Model count:` equal to the run's count. The runners are
  `scripts/n12lean_run.py` and, for n=10, `scripts/n10lean_run.py`,
  which imports it with n=10 defaults and two fixes to its lock and
  signal handling. For a piece with no models, the pinned `cadical` made
  a new proof in LRAT form (`cadical --no-binary --lrat --unsat`), and
  `scripts/lratcheck/` checked it. That is a small Lean program that
  runs the Lean 4 library function `Std.Tactic.BVDecide.LRAT.check`; its
  theorem `check_sound` says that when it returns true the CNF is
  unsatisfiable. So the verified checker judged a new LRAT proof, not the
  DRAT proof that `drat-trim` checked in the run. Runner:
  `scripts/lrat_run.py`.

  *The cover certificate.* From the source CNF F and the run's ledger,
  `scripts/cover_cert_emit.py` writes a CNF that is F plus one clause per
  piece ("not in this piece"), and an LRAT proof, built from the cut tree,
  that this CNF has no models. The formally verified LRAT checker shipped
  with Lean 4 (v4.31.0) accepted it at n=12 (25,984 clauses, 529 proof
  steps) and at n=10 (27,785 clauses, 1,050 steps). That shows every
  model of F lies in at least one piece. That no model lies in two pieces
  is not part of that certificate. `scripts/cover_cert_check.py`, a
  second program that shares no code with the emitter, checks it
  syntactically: for every cut, each pair of literals in the cut clause
  is ruled out by a two-literal clause that is in F (146,004 pairs at
  n=12 and 199,500 at n=10, none missing). It also rebuilds the tree from
  the ledger and checks the certificate's layout. No machine-checked
  proof says the pieces split F's models exactly; that step rests on this
  check and on `scripts/n12_partition_all.py`.

  *What is not verified.* The tools that make the proofs (`d4`,
  `cpog-gen`, `cadical`); the claims do not rest on them, because the
  checkers judge what they produce. The Python that builds each piece
  CNF from F (gated on the run's sha256), the sum of the piece counts
  (Python and `awk`), and the two syntactic checks above. The checkers'
  own trust base: for the LRAT checker, the DIMACS parser in
  `scripts/lratcheck/Main.lean`, the Lean compiler and runtime, and file I/O (that file's header also lists the library's LRAT parser; the `MainPad.lean` header says a defect there is harmless, since `check_sound` holds for every proof);
  for the CPOG checker, its Lean 4 toolchain and
  whatever its own proof leaves out, which was not audited here. And, as
  for every certified count here, the step from the CNF to the orderings
  (*What a certified count covers*): the verified checkers check
  certificates against CNFs, nothing more.

  ```
  python3 scripts/n12lean_run.py --src n12.cnf --proofs n12_work/proofs.tsv --route CPOG \
      --expect-sum 133118976 --d4 DIR/d4 --cpog-gen DIR/cpog-gen --checker VC/checker --out lean12
  python3 scripts/n10lean_run.py --src n10.cnf --proofs n10_work/proofs.tsv \
      --d4 DIR/d4 --cpog-gen DIR/cpog-gen --checker VC/checker --out lean10     # N10_LEAN_FULL=PASS
  (cd scripts/lratcheck && lake build)                                        # Lean v4.31.0, no packages
  python3 scripts/lrat_run.py --run-name n12 --source n12.cnf --proofs n12_work/proofs.tsv \
      --bin DIR --lean scripts/lratcheck/.lake/build/bin/lratcheck --out lrat12  # UNSAT_LEAN_FULL=PASS
  python3 scripts/cake_lpr_run.py --run-name n12 --out cake12 --work /dev/shm/cake12 \
      --source n12.cnf --source-sha 4ef27df3622dbf82be5a1f22fbbe61d73e19082fea315cd32e0713a815427025 \
      --proofs n12_work/proofs.tsv --proofs-sha "$(sha256sum < n12_work/proofs.tsv | cut -c1-64)" --expect-leaves 5083 \
      --cadical DIR/cadical --cadical-sha 37198263f4323d102964874d63672266be5e3e5d428e5b7a1cde207712aa807b \
      --cake CAKE/cake_lpr --cake-sha 1822ca1e5d0f925e8f3b73047941a8261bee65eef6ccb0e33bb49f92821a09ca \
      --estimate-s 900          # last line of cake12/run.log: CAKE_LPR_LEAVES_n12=5083/5083 status=PASS ...
  python3 scripts/cover_cert_emit.py --cnf n12.cnf --ledger n12_work/ledger.tsv --out cover12
  scripts/lratcheck/.lake/build/bin/lratcheck cover12/cover.cnf cover12/cover.lrat \
      > cover12/lratcheck.out; echo $? > cover12/lratcheck.rc                # LRAT_LEAN=VERIFIED
  python3 scripts/cover_cert_check.py --cnf n12.cnf --ledger n12_work/ledger.tsv \
      --dir cover12 --label n12                                               # COVER_CERT_n12=PASS
  ```

  `CAKE` is a build of cake_lpr at the pin above (`make` in a checkout of
  github.com/tanyongkiam/cake_lpr at `a36874a8`; with gcc 13.3.0 the
  binary's sha256 is the one given, and another compiler gives another
  sha, so pass that build's sha256). `cake_lpr_run.py` checks the sha256
  of each of its four inputs before the first piece and refuses on a
  mismatch, and the number of pieces with no models must equal
  `--expect-leaves`. The n=10 command is the same with n10 names and
  `--expect-leaves 10454`.

  `VC` is CPOG's `VerifiedChecker/.lake/build/bin`. The n=12 runner's
  token is `N12_LEAN_FULL=PASS`; the LRAT runner's is the last line of
  its `run.log`. The n=10 commands are the same with n10 names. The
  copies of `n12lean_run.py`, `lrat_run.py` and `cover_cert_emit.py`
  that ran differ from the ones at commit `6ac67c4a` in docstring and
  comment lines only, except one `--help` string in `lrat_run.py`;
  `n10lean_run.py` also pins the shipped `n12lean_run.py` by sha256, so
  that one constant changed with it. `cover_cert_check.py` and
  `cake_lpr_run.py` at `6ac67c4a`, and `scripts/lratcheck/`, are
  byte-identical to what ran. The shipped copies differ from those in
  code (CX-37K-O). The three runners (`n12lean_run.py`, `lrat_run.py`,
  `cake_lpr_run.py`) write the sha256 of their inputs and tools to
  `pins.tsv` in `--out` at the first start. A later start into the same
  `--out` stops with exit status 3 when those differ, or when the
  directory has results and no `pins.tsv`; it reuses a recorded piece
  only when the recorded sha256 of the piece is this run's. They also
  make their path arguments absolute: the copies at `6ac67c4a` pass no
  piece when `--out` or `--work` is relative. In `cake_lpr_run.py` the
  code from the piece emission to the start of `main` is the text that
  ran (`tests.py` pins its sha256). `cover_cert_check.py` accepts a pair
  only when it is a two-literal clause of F; `cover_cert_emit.py` ends
  with `EMIT_COVER=FAIL` on a pair that is not. `n12_postcheck.sh`,
  `n12_partition_all.py` and the driver require a piece with no models
  to carry count 0. With the shipped copies the two cover certificates
  were made again from the runs' ledgers on 2026-12-22: `cover.cnf` and
  `cover.lrat` are byte-identical to the files of 2026-11-09, the Lean
  checker printed `LRAT_LEAN=VERIFIED`, and the result was
  `COVER_CERT_n12=PASS` and `COVER_CERT_n10=PASS`, with 146,004 and
  199,500 pairs in F and none missing; `n12_partition_all.py` printed
  `PARTITION_ALL=PASS` for both runs, and all 5,083 and 10,454 pieces
  with no models carry count 0. The pieces themselves were not checked
  again. `n12lean_run.py` gives no `PASS` for a table with no pieces, and
  stops with exit status 2 when a full run over the CPOG pieces is started
  without `--expect-sum`; `n10lean_run.py` requires 9,497 pieces for its
  default run. Both take `--selftest` without `--out`. `n12lean_run.py`
  finishes a piece it has to retry, and on SIGTERM it ends its running
  tools. The driver keeps a work directory in the mode it was started
  in: a ledger with `D4ONLY` pieces is refused without `--uncertified`,
  and a ledger with certified pieces is refused with it (CX-37M-O).
  `lrat_run.py` also ends its running tools on SIGTERM; before, the
  runner itself did not end. Both it and `n12lean_run.py` then wait
  until no process of a tool is left (those left after 15 s and 35 s
  get SIGKILL), and neither writes `FAIL_RESOURCE` for a piece that a
  signal stopped. `n12lean_run.py` reads an empty `--tags` as no
  `--tags` (CX-37M-V).
  The certificates are not shipped. *(Added
  2026-11-10.)* ⚠ **[UPDATED 2026-11-12 (Q-1094)** — "`scripts/lratcheck/`
  is byte-identical to what ran" was true of the directory as shipped on
  2026-11-10 and is now true of `Main.lean`, `lean-toolchain` and
  `lake-manifest.json` only: the project gained a second executable,
  `lratcheck_padded` (`MainPad.lean`, with a second `[[lean_exe]]` in
  `lakefile.toml`) and the helper `renumber_lrat.py`, for
  `verify_all.sh` §3d (the checker on the 24 archived certificates, above).
  `Main.lean`, the program that ran for these pieces, is unchanged
  (sha256 `3341ef7a…`, pinned by `tests.py`).**]**
- **The driver now runs both verified checkers itself, by default**
  (driver change of 2026-11-24; validated at n=7 on 2026-11-22; no count
  changed). Before this change the driver checked each piece with
  `cpog-check` or `drat-trim`, and the two formally verified Lean 4
  checkers were run afterwards by separate runners (the bullet above).
  `scripts/decomp_certify_v3.py` and `scripts/decomp_certify_v3_pipe.py`
  now run them on every piece, before the piece is recorded:

  - a piece with models: after `cpog-check` accepts the certificate,
    `checker --count piece.cnf piece.cpog` (the checker shipped with
    CPOG) must exit 0 and print `PROOF SUCCESSFUL` and one
    `Model count:` line equal to the count (`LEAN_CPOG`);
  - a piece with no models: after `drat-trim` prints `s VERIFIED`,
    `cadical --no-binary --lrat --unsat` makes a second proof in LRAT
    form and `lratcheck piece.cnf piece.lrat` (`scripts/lratcheck/`)
    must exit 0 and print `LRAT_LEAN=VERIFIED` (`LEAN_LRAT`).
    `drat-trim` is not used to make the LRAT proof: its `-L` output
    numbers the steps with gaps, which this checker does not accept.

  The defaults: both checks are on. The driver looks for the two
  binaries as `checker` and `lratcheck` in `--bin DIR` (or
  `--lean-cpog PATH` / `--lean-lrat PATH`, or `$SATCERT_LEAN_CPOG` /
  `$SATCERT_LEAN_LRAT`) and stops before the first piece if one is
  missing. A Lean check starts only when its memory reservation fits:
  3.7 × the certificate's size plus 512 MB for `LEAN_CPOG`
  (`--lean-rss-factor`, `--lean-margin-mb`), 16 × the LRAT proof's size
  plus 512 MB for `LEAN_LRAT` (`--lean-lrat-factor`), with 8 % of the
  host's memory (at least 2,048 MB) left free (`--lean-headroom-mb`).
  A piece whose Lean check cannot fit the host, or is killed for time
  or memory, is cut further, like any other piece that is too big. A
  piece whose Lean check rejects the proof stops the run:
  `DECOMP_RESULT=FAIL`, and no total is printed.

  `proofs.tsv` has nine columns: the seven it had, then `LEAN_CPOG`
  and `LEAN_LRAT` (`PASS`, `SKIPPED`, or `-` for the other kind of
  piece). The result line reads
  `DECOMP_RESULT=PASS (certified total matches expected N; LEAN_CPOG=PASS a/a LEAN_LRAT=PASS b/b)`;
  the driver counts a and b from `proofs.tsv` against its ledger.
  `--no-lean` turns both checks off, and the line then reads
  `… ; LEAN=SKIPPED)`. A work directory made with `--no-lean`, or by
  the driver before this change, cannot be resumed as a checked run:
  the driver stops and says so. `scripts/n12_postcheck.sh` has an
  eighth leg, `N12_LEAN_TAILS`: it re-reads every piece's kept Lean
  output and the two new columns, and prints `N12_LEAN_TAILS=SKIPPED`
  for a run without the checks.

  *Validation, n=7 only.* On the n=7 CNF (sha256
  `49e36aa7cb7fade701d4b52b69895afc35a8057459b23ddb3ee893a385602403`,
  38,016 models) the changed driver, run whole, produced the certificate
  with the sha256 given above for n=7 (`cd972c67…`), and the verified
  checker accepted it in-line (16.8 s, 1.6 GB of memory, for a 447 MB
  certificate). Cut two levels on purpose (196 pieces: 72 with models,
  124 with none), every piece passed its Lean check, the total was
  38,016, and each piece's certificate had the same sha256 as the one
  the unchanged driver made. `N12_POSTCHECK=PASS` both times. One host,
  one run of each. The pieces with no models are tiny at n=7 (the
  largest LRAT proof is 2,425 bytes), so this run does not show how the
  `LEAN_LRAT` leg behaves on large proofs; the n=12 and n=10 passes
  above do, through `scripts/lrat_run.py`. No n=9, 10 or 12 run was
  repeated with the changed driver.

  ```
  (cd scripts/lratcheck && lake build)        # Lean v4.31.0; then copy or link lratcheck and CPOG's checker into DIR
  python3 scripts/decomp_certify_v3.py n7.cnf --bin DIR --expect 38016 --jobs 2 \
      --vcap-kb 6291456 --timeout 3600 --force-split-depth 0 --workdir n7_work > n7_run.log 2>&1
  bash scripts/n12_postcheck.sh n7.cnf n7_work n7_run.log 38016   # N12_LEAN_TAILS=PASS, N12_POSTCHECK=PASS
  ```
- `sat.py` imports `solve.py` as `solve`; if you change constraint
  semantics, change them in `solve.py` — never re-encode them here.

## SEE ALSO

- [SOLVE_C_CLI.md](SOLVE_C_CLI.md) — `solve` (C) enumerator/verifier reference
- [SOLVE_PY_CLI.md](SOLVE_PY_CLI.md) — `solve.py` analysis-CLI reference (SAT encoders `--sat-encode`/`--sat-c3/c4/c5` live there too)
- [PARITY_ALTERNATION.md](PARITY_ALTERNATION.md) — parity-alternation theorem (SAT-certified via `alt-le-14`/`alt-ge-16`)
- [CIRCULAR_KING_WEN.md](CIRCULAR_KING_WEN.md) — circular-reading SAT decision (`wrap-d5`)
- [LITERATURE_RULES_POPULATION_TESTS.md](LITERATURE_RULES_POPULATION_TESTS.md) — literature-rule population tests + the SAT-decided exact results
- [CITATIONS.md](CITATIONS.md) — attribution ledger for the encoded literature rules
