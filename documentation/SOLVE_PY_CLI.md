# solve.py(1) — King Wen constraint analysis and ground-truth tool

> **CLI references:** this documents **`solve.py`** (analysis + ground truth). See also the [`solve` C binary](SOLVE_C_CLI.md) (enumerator/verifier) · [`roae.py`](ROAE_PY_CLI.md) (descriptive analyses) · [`sat.py`](SAT_CLI.md) (SAT / certificate layer).
>
> **Access boundary.** Some entries cite design or pre-registration files in `roae-private`, the
> project's private staging repository, which is not publicly accessible. Those citations are
> provenance (what was frozen, and when), not evidence a reader can fetch — a fact whose only cited
> support is a `roae-private` file is operator-attested. Every subcommand documented here is
> runnable from this repository as published.

A man-page-style command-line reference for `solve.py`, the Python
analysis + ground-truth CLI for the King Wen constraint system. Where
`roae.py` characterizes King Wen as a fixed sequence (29 analysis
sections; see [ROAE_PY_CLI.md](ROAE_PY_CLI.md)) and `solve.c`
enumerates the C1–C5 ordering space at canonical scale (see
[SOLVE_C_CLI.md](SOLVE_C_CLI.md)), `solve.py` sits between them: it runs
the constraint-structure analyses, the P2 distributional pipeline over
enumerated `solutions.bin`, the P3 SAT encoders, and the two-language
**ground-truth verifiers** that gate `solve.c`'s C ports.

Per the project single-file rule ([CLAUDE.md](../CLAUDE.md)), all
analysis Python lives in this one file (`solve.py`); the SAT layer is
the sibling `sat.py` (see [SAT_CLI.md](SAT_CLI.md)), which imports
`solve.py` for its constraint semantics.

## NAME

**solve.py** — King Wen constraint-structure analyses (pairs, the
rule-set KW satisfies, adjacency graph, boundary features, backtracking enumeration,
trigram/line/neighborhood decompositions, extremality and fingerprint
analyses), the P2 population-distribution pipeline, P3 SAT encoders, and
the ground-truth verification batteries.

## SYNOPSIS

```
python3 solve.py                         # default: --rules + --narrow
python3 solve.py --<analysis>            # run one (or several) analyses
python3 solve.py --local                 # graph + boundaries + construct
python3 solve.py --deep                  # the six deep analyses (see below)

# P2 distributional pipeline (over a solve.c solutions.bin)
python3 solve.py --compute-stats SOLUTIONS_BIN OUT_DIR
python3 solve.py --marginals CHUNKS_DIR OUT_MD
python3 solve.py --joint-density-v2 CHUNKS_DIR OUT_MD [--joint-density-bandwidth cv|silverman]

# P3 SAT encoding
python3 solve.py --sat-encode OUT.cnf [--sat-c3 pb|adder] [--sat-c4] [--sat-c5]

# TR-12 atlas consumer (over a `solve --kc-scan` atlas JSON)
python3 solve.py --atlas-queries ATLAS.json --atlas-out DIR [--atlas-select LIST]
                 [--atlas-q3-trace TRACE.txt] [--atlas-verdicts FILE]
                 [--xa-nodes-per-sec F (--xa-budget-hours F | --xa-usd-per-hour F --xa-budget-usd F)]
                 [--xa-node-mapping-cert PATH] [--atlas-allow-t-not-run]
python3 solve.py --atlas-selftest ATLAS.json --atlas-walks WALKS.txt [--atlas-q3-trace TRACE.txt] [--atlas-allow-t-not-run]
python3 solve.py --atlas-probe ATLAS.json | --atlas-residual-rank ATLAS.json [--atlas-allow-t-not-run]  # TR-12 §12 figures | the probe's residual rank

# TR-8 dof-matched KW-fitting-predicate sampler
python3 solve.py --tr8-dof-selftest
python3 solve.py --tr8-dof-emit-bank [--tr8-dof-seed ROOT] [--tr8-dof-calib-draws N]
python3 solve.py --tr8-dof-sampler OUT_DIR [--tr8-dof-pool A|B|calib] [--tr8-dof-pool-draws N]
python3 solve.py --tr8-dof-merge OUT_DIR

# Branch-yield + keystone reporting
python3 solve.py --branch-yield-report SOLUTIONS_BIN [--branch-yield-depth 1|2|3] ...
python3 solve.py --keystone-analysis SOLUTIONS_BIN OUT_MD

# Ground-truth verifiers (details in SOLVE_C_CLI.md)
python3 solve.py --f4p-verify | --f6-verify | --dav-verify | --dav2-verify | --db1-verify | --vdb-verify | --perm-verify [SEQ]
python3 solve.py --rc4b-verify [SEQ] | --rc1c-verify [SEQ] | --r11-verify [SEQ] | --r11-builder-verify
python3 solve.py --books-verify | --trigram-verify | --registry-verify | --extended-selftest SOLVE_BINARY

# H2 instrument (private hypothesis; magnitude only — over solve.c SOLVE_KNUTH_H2 dumps)
python3 solve.py --h2-verify DUMPFILE [N]
python3 solve.py --h2-mass DUMP [DUMP ...]
```

## DESCRIPTION

`solve.py` runs one or more analyses selected by flags. With **no
analysis flag**, it defaults to `--rules` + `--narrow` (the rule-set plus
constraint-narrowing). Aggregate flags expand to several
analyses: `--local` = `--graph` + `--boundaries` + `--construct`;
`--deep` = `--enumerate` + `--trigram-paths` + `--line-decomp` +
`--pair-neighborhoods` + `--residuals` + `--info`.

Several command families are **terminal**: the verifiers, the P2/P3
pipeline commands, `--branch-yield-report`, and `--keystone-analysis`
each run and exit (they do not combine with the descriptive analyses).

Output is human-readable text to stdout by default; the P2 pipeline and
the report commands write Markdown / CSV / JSON / parquet artifacts to
paths you name.

## ANALYSIS SECTIONS

Each flag runs one analysis over the King Wen sequence and its
constraint structure.

### Constraint structure & rules

| Flag | Description |
|---|---|
| `--pairs` | Show the 32 canonical pairs with their XOR products. |
| `--rules` | Print the discovered rule-set — the constraints King Wen satisfies. **Not** a generative recipe: the rules do **not** determine the sequence (millions of orderings satisfy them; see [CORRECTIONS.md](CORRECTIONS.md) §CX-02). *Part of the default run.* |
| `--narrow` | Run constraint-narrowing analysis — progressively adds constraints and reports the surviving-ordering count (Monte Carlo; honors `--trials`/`--seed`/`--verbose`). *Part of the default run.* |

### Local ordering

| Flag | Description |
|---|---|
| `--graph` | Analyze the pair-adjacency graph. |
| `--boundaries` | Analyze features at the between-pair boundaries. |
| `--construct` | Sequential-construction analysis with placement heuristics. |
| `--local` | Aggregate: runs `--graph` + `--boundaries` + `--construct`. |

### Deep analyses

| Flag | Description |
|---|---|
| `--enumerate` | Backtracking enumeration with all constraints (bounded by `--max-nodes` / `--time-limit`). |
| `--trigram-paths` | Track the upper/lower trigram paths through the sequence. |
| `--line-decomp` | Analyze each of the 6 line positions independently. |
| `--pair-neighborhoods` | Pair clustering and neighborhood structure. |
| `--residuals` | Compare the constraint survivors against King Wen. |
| `--info` | Information-content analysis. |
| `--deep` | Aggregate: runs `--enumerate` + `--trigram-paths` + `--line-decomp` + `--pair-neighborhoods` + `--residuals` + `--info`. |

### Extremality & reconstruction

| Flag | Description |
|---|---|
| `--differential` | Differential analysis: find the features on which King Wen is extremal among the solutions (bounded by `--max-nodes` / `--time-limit`). |
| `--differential-apply-c3` | Modifier for `--differential`: also apply C3 to the differential population. **Circularity note (self-documented in the flag):** King Wen is at the C3 ceiling by construction in that population, so complement-distance extremality there is a *tautology, not a finding*. |
| `--rule7` | Test the "Rule 7" candidates: filter by extremal complement distance and line autocorrelation (bounded by `--max-nodes` / `--time-limit`). |
| `--fingerprint` | Fingerprint analysis: free positions, edit distances, minimum-constraint set (bounded by `--max-nodes` / `--time-limit`). |
| `--reconstruct` | Replay King Wen's own choices step by step and count, at each step, the alternatives admissible there (no lookahead; C3 is checked at the last step only), so it does not verify uniqueness ("verifying uniqueness at each step" until 2026-10-22, CX-35V-J). Since that date the C7 and C6 slots count only pairs that satisfy the pin (2 and 1; they read 15 and 10, CX-35V-E). |

### Null model

| Flag | Description |
|---|---|
| `--null-debruijn` | Null-model comparison: test C1–C3 against sampled de Bruijn B(2,6) permutations (addresses the [CRITIQUE.md](CRITIQUE.md) structured-permutation gap; honors `--trials`/`--seed`). |

## P2 — DISTRIBUTIONAL PIPELINE

The P2 pipeline measures where King Wen sits in the joint distribution
of observables across an enumerated population. Its stage-1/2/3 entry
points (`--compute-stats`, `--marginals`, `--bivariate`,
`--joint-density`) are documented in
[SOLVE_C_CLI.md](SOLVE_C_CLI.md#--compute-stats-solvepy-only); see also
[DISTRIBUTIONAL_ANALYSIS.md](DISTRIBUTIONAL_ANALYSIS.md). The refined
**v2** analyses and the pipeline modifiers below have no other CLI home:

**Stage 0 — `--encode-solutions OUT_BIN IN [IN ...]`.** The P2 entry points read a
`solutions.bin`; an exact-uniform *sample* arrives as text. ⚠ **[CORRECTED 2026-09-22 (V3A-055#2) — the encoded population is NOT the draw.** `solve.c:39476` and `:39483` emit **repr(k)** on the record line, and `solve.py:17251` encodes only record lines, so what reaches the binary carries the CANONICAL REPRESENTATIVE's orientation rather than the orientation actually drawn. Measured: KW peak **374.77** as a control, and all 32 single-pair flips differ, ranging **336.32 to 403.11** — while `c3_total` is **INVARIANT at 776** across all 32. So the one public T5-derived figure, **87.9%**, is untouched; only `fft_dominant_freq` and `fft_peak_amplitude` are affected by the substitution.]** This encodes the sample's
`record` lines into that binary (32-byte `ROAE` header; 32-byte records,
`byte[i] = (pair_index << 2) | (orient << 1)`, KW-consecutive pair table). A
**mandatory round-trip gate** re-reads the output with `verify.py`'s own decoder and
requires exact equality on every record, printing `ENCODE_ROUNDTRIP=PASS` or `=FAIL`
(match with `grep -qx`); any mismatch exits non-zero. ⚠ Sample `record` lines carry
**62** hexagrams — the C4-forced slot-0 pair `(63, 0)` is implicit and is prepended.
⚠ Downstream `--marginals` bins are scoped to the **enumerated** population; a sample
drawn without C3 will legitimately fall outside them. Use `--uniform-marginals` for such a
sample — measured on the 10⁶-draw T5 mega-sample, **87.9%** of rows fall outside the
declared `c3_total` bins, so this is the normal case at that scope, not an edge.
⚠ **Attested, not reproducible from this repo.** The figure is 878,975 / 1,000,000 =
87.897%. Neither the T5 sample nor its producer ships here: the `--kc-*` sampler that
drew it is **not on `main`** (it lives on the `v4-compiler` snapshot branch — see the
*Branch note (T3 sampler)* under [VERIFY.md](VERIFY.md) §"Analyses over large
artifacts"). `--uniform-marginals` would recompute the figure from the T5 chunks, but
nothing on `main` can *produce* those chunks, so on this branch the number is attested
rather than checkable.
⚠ **[CORRECTED 2026-09-21 — the branch claim in this paragraph is false, and the note it cites
says so.** The `--kc-*` sampler **is on `main`** and has been since 2026-07-17: `git show
origin/main:solve.c | grep -c -- '--kc-sample'` returns 12 at `5219dc43`, and a fresh build
accepts `--kc-sample DIR M SEED --kc-record`. VERIFY.md's *Branch note (T3 sampler)* — the very
note this paragraph points a reader to — was corrected to that effect on 2026-09-11; this paragraph
was not, so it sent a reader to a note that refutes it. What stays true is the **attestation
status**: the T5 chunks themselves are not published, so the 87.9% figure is still attested rather
than recomputable from this repository — but the reason is the absent artifact, not an absent
producer. A reader with the 3.29 TB f-ladder can draw a sample with this tree's binary.]**

### Refined (v2) analyses

| Flag | Description |
|---|---|
| `--joint-density-v2 CHUNKS_DIR OUT_MD` | Joint density with an automatic variance filter and CV bandwidth selection; sampled by default (`--joint-density-exhaustive` for exact). Documented alongside `--joint-density` in [SOLVE_C_CLI.md](SOLVE_C_CLI.md#--joint-density-solvepy-only). Since 2026-11-03 (FV2-P D1490, Codex F02-H05#17) `--joint-density-dims DIM[,DIM...]` (default: the 7 informative dims; each a P2 column) and `--joint-density-seed N` (default 42) set the fit, so the multi-seed 2-D audit can be re-run from the public surface. |
| `--joint-density-bandwidth cv\|silverman` | v2 bandwidth method (default `cv`). |
| `--joint-density-exhaustive` | v2: stream every record through the fitted KDE (slow in pure Python; ~10× faster with `--native-solve-binary`). |
| `--stratified-by-position-2-pair CHUNKS_DIR OUT_MD` | v2: per-stratum (`position_2_pair`) recomputation of KW's percentile (sampled by default). *(Fixed 2026-09-25, V3A-135#7: with `--stratified-exhaustive`, both scoring arms read the unfiltered columns against means and spreads fitted on the variance-filtered ones, so any column the filter dropped crashed the run after the fit; both now read the filtered set. Latent: whether the real corpus ever drops a column is not determined, and no stratified result is published.)* |
| `--stratified-exhaustive` | v2: exhaustive per-stratum scoring (very slow at full canonical scale). |
| `--joint-permutation-test CHUNKS_DIR OUT_MD` | v2: per-dimension [Bonferroni](CITATIONS.md#bonferroni1936) + joint multi-test extremity table. |
| `--native-solve-binary PATH` | Path to a compiled `solve` binary that supports `--kde-score-stream`; enables fast native exhaustive scoring for the v2 exhaustive/stratified modes. |

### Pipeline modifiers

| Flag | Default | Applies to | Effect |
|---|---|---|---|
| `--compute-stats-workers N` | `cpu_count()` | `--compute-stats` | Worker-process count for the parquet stat pass. |
| `--encode-solutions OUT IN...` | — | (stage 0) | Encode `record`-tagged sample lines (plain or `.gz`) into a `solutions.bin` the P2 pipeline can read. Feeds `--compute-stats` from a sampled population rather than an enumerated one. Emits `ENCODE_ROUNDTRIP=PASS`/`FAIL`. |
| `--compute-stats-chunk-size N` | 1,000,000 | `--compute-stats` | Records per parquet chunk. |
| `--compute-stats-max-records N` | (all) | `--compute-stats` | Cap total records processed (testing). |
| `--joint-density-samples-per-chunk N` | 30 | `--joint-density*`, `--stratified-*`, `--joint-permutation-test` | Samples drawn per chunk. |
| `--joint-density-bootstrap-n N` | 1000 | `--joint-density`, `--joint-density-v2` | Bootstrap resamples for the CI on KW's percentile. |

### `compute_stats.json` — the producer sidecar's keys

`--compute-stats` writes `compute_stats.json` beside the parquet chunks in
`OUT_DIR`. It exists so a consumer (`--uniform-marginals`) can test the
chunks' completeness against something **not derived from the chunks**. Only
two of its fields are load-bearing in that test — `rows_written` and `chunks`;
the rest are provenance the consumer echoes but never compares.

⚠ **The sidecar is written only on the success path.** A run whose workers
produced fewer rows than the header declared prints `COMPUTE_STATS=FAIL` and
returns before this file is opened. So the presence of `compute_stats.json`
already attests `rows_written == min(declared_records, max_records or
declared_records)`, and comparing those two fields to each other can never
detect a truncated `solutions.bin` — the torn case leaves **no sidecar at
all**, which is why the consumer reports `UNVERIFIED` rather than PASS when
the file is missing. Since 2026-09-26 (Q-850) a failed run also removes the `chunk_NNNNN.parquet` files it wrote, so it leaves neither a sidecar nor a partial population in `OUT_DIR`; any file that was in `OUT_DIR` before the run is left as it was. Until then the chunks that finished before the refusal stayed, and only the next run's refusal of a populated `OUT_DIR` flagged them.

| Key | Invariant |
|---|---|
| `solutions_bin` | The absolute path of the input, resolved on the **producing host** at run time. Provenance, not a portable pointer and not an identity: no size, mtime or digest of the artifact is recorded, so a consumer cannot establish that the chunks and its own input are the same bytes — it only prints the basename back. ⚠ **Measured false for a gzipped input until 2026-09-21** — and gzip is the default form: the wrapper decompresses to an `mkstemp` file and the sidecar recorded *that* path (`/tmp/roae_gz_py_pd730rkk.bin` on the repo sample), a name that exists on no host after the run, so the field was provenance of nothing. Fixed the same day: the argument as given is recorded, and a boolean `gzip_decompressed` sits beside it (`true` when the wrapper inflated the input). Pinned by `tests.py::TestP2GzipInputIsTheDocumentedInput`. |
| `declared_records` | The record count read out of the `solutions.bin` **header**, before any cap is applied. It is the artifact's own claim about itself, not a count of the body; the body is separately required to match it, and a run where it does not never reaches this file. |
| `max_records` | The `--compute-stats-max-records` argument as passed, and **`null` when the flag was not given** (its default is `None`, not 0 and not the record count). A `null` here is the normal full-population case. |
| `rows_written` | Rows actually emitted into the parquet chunks, summed across workers as each chunk completed. Because the workers round a short read **down** to whole records, this is a count of complete 32-byte records only; a trailing partial record is silently not counted, and the equality check above is what turns that into a failure rather than a quiet undercount. Equals `declared_records` on an uncapped run — see the warning above for why that equality is not independent evidence. |

## P3 — SAT ENCODING

`solve.py` can emit a DIMACS CNF of the constraint system for external
`#SAT` model counting or SAT solving. (The witness-search / certificate
workflow lives in the sibling `sat.py`; see [SAT_CLI.md](SAT_CLI.md).)

| Flag | Description |
|---|---|
| `--sat-encode OUT_CNF` | Emit DIMACS CNF for C1+C2 over the King Wen sequence to `OUT_CNF`. A `OUT_CNF.meta.json` sidecar (var/clause counts, the flags in force, and `sha256_clauses_only`) is always written alongside. |
| `--sat-c3 none\|pb\|adder` | Default `none`. `pb` writes the C3 bound as a pseudo-Boolean constraint into a **separate `OUT_CNF.opb` file** — the DIMACS `.cnf` itself never carries C3 (see the two-file note under the P3 example below). `adder` is **deferred/superseded** — see the note below. |
| `--sat-c4` | Force C4 in its **oriented** form: position 0 = Qian (hexagram **63**), position 1 = Kun (0), per [SPECIFICATION.md](SPECIFICATION.md) §C4. *(Corrected 2026-08-01: previously pinned hexagram 0 first — Kun — the complement of the spec. Isomorphic under this encoder's C1∩C2 scope, and the certification path is `sat.py`, which has no `--sat-c4`, so no published result moved.)* |
| `--sat-c5` | C5 cardinality constraints — **deferred/superseded**; see the note below. |

**Deferred/superseded flags — `--sat-c3 adder` and `--sat-c5` (honest
status, operator decision 2026-07-10).** Neither encoder is built: the
requested constraint is not encoded, a `status:
deferred_superseded_by_pairslot_model` entry is recorded in the
`.meta.json` sidecar, and the run prints a WARNING stating that the DIMACS
file carries C1+C2 only (plus `+C4` when pinned; under `--sat-c3 pb` it adds
that C3 lives in the OPB companion). Until 2026-10-01 the warning keyed on
`--sat-c3` not being `pb`, so `--sat-c3 pb --sat-c5` — a deferred C5 beside a
real PB C3 — printed no warning although the sidecar carried the deferred
record; it now keys on the deferred records themselves. ⚠ "Not encoded" is not the same as "emits nothing",
and the two flags differ (measured 2026-08-31, this tree): `--sat-c5`
emits **no** extra clauses — 4,096 vars / 272,128 clauses, clause-sha
identical to `--sat-c3 none`. **`--sat-c3 adder` used to differ, and no longer
does.** Until 2026-09-02 it still emitted the `pb` mode's aux scaffolding —
262,144 `pair[v][i][j]` variables and 786,432 linking clauses, 266,240 vars /
1,058,560 clauses, the same clause-sha as `--sat-c3 pb` — while the C3 bound
itself was written nowhere, since no `.opb` is produced in `adder` mode. It
therefore cost a 16 MB file and bought nothing over `none`.

**Fixed 2026-09-02: `adder` now emits no scaffolding and is byte-identical to
`none`** *(in its clauses: the DIMACS files still differ by the one `c` comment line `adder` writes; scoped 2026-10-22, CX-35V-J)* — 4,096 vars / 272,128 clauses. ⚠ **Its clause-sha therefore MOVED, from
`968090af86ae3ffd16c1918b1f451800d13d17c137b14c18356d738184b76d18` to
`de6749511bf06a95b810adac19f740ed595b2ad148f600092237fda231699a15` (the
`sha256_clauses_only` field of the `.meta.json` sidecar — the same value `none`
carries, as it must now that the two clause sets are identical), and that move is INTENDED.** A reader comparing
against the pre-fix figures should expect it. `pb` is unchanged, `.opb` included.

The removal needed no model-count argument: the linking is a full Tseitin
AND-definition (`pair[v][i][j] ↔ x[i][v] ∧ x[j][c̄(v)]`), so the aux variables are
*defined* by `x`, and removing a defined variable together with its definition is
a conservative extension in reverse — the projected model count over `x[i][p]`
cannot change. Confirmed by a Beth-definability certificate rather than asserted:
two copies of the linking over one shared `x` plus "some aux differs" is **UNSAT**
(cadical, drat-trim VERIFIED). They are not on any live path — C3 (Sinz
sequential counters) and C5 are **native in `sat.py`'s pair-slot model**,
which is the only certification-path model (see
[SAT_CLI.md](SAT_CLI.md)). This legacy position-hexagram `x[i][p]` encoder
gets those constraints only if a future **variable-pairing analysis** ever
needs an instance the pair-slot model cannot express (e.g. relaxing the
fixed pairing). Effort on record if that day comes: C5 is heavy (31
per-boundary distance-class indicator families, each boundary touching
64×64 (p,q) tuples, plus `exactly_k` cardinality); C3 needs a DIMACS
adder summing network (large, and likely not faster than the PB route).

### `OUT_CNF.meta.json` — what each key measures

The sidecar is written on **every** `--sat-encode` run, before the run's own
summary lines. Its keys are a record of the *request* and of the emitted
DIMACS file; they are not a report on what the constraint system contains, and
three of them are routinely read as if they were.

| Key | Invariant |
|---|---|
| `out_cnf` | The `--sat-encode OUT_CNF` argument **verbatim**, exactly as typed — not absolutized and not normalized, so a relative path stays relative and is meaningful only from the directory the run was launched in. It is the path the DIMACS was written to; the sidecar itself is that path with `.meta.json` appended. |
| `out_opb` | The companion OPB path, `out_cnf` + `.opb` — but **`null` on every run that is not `--sat-c3 pb`**. `null` here does not mean "the OPB was not requested"; it means *this run wrote no OPB* — and, since 2026-10-01, that no `out_cnf.opb` exists beside the output either: a run that writes no OPB **refuses** (`ERROR: --sat-encode: REFUSING: a stale OPB companion … exists`, exit 2, nothing written) when an `.opb` from an earlier `--sat-c3 pb` run is already there, because that file would lack this run's constraints while the sidecar denied its existence (measured before the fix: the old OPB's hash was unchanged and the sidecar said `null`). Remove the stale companion or pass `--sat-c3 pb`, which rewrites it. `null` is also the state under `--sat-c3 adder` (see the deferred-flags note above). Where it is non-null it is likewise the verbatim, un-absolutized path. |
| `include_c3` | The `--sat-c3` argument as a **string** — `"none"`, `"pb"` or `"adder"`. ⚠ It records what was ASKED FOR, never what was encoded: `"adder"` puts no C3 into the CNF and produces no `.opb`, so `"adder"` and `"none"` describe byte-identical output. Only `"pb"` puts C3 anywhere, and even then **not in the `.cnf`** — the `.cnf` gains only the Tseitin `pair[v][i][j]` linking clauses, and the distance bound itself exists solely in the `.opb`. |
| `include_c4` | The `--sat-c4` flag as a **boolean**. Unlike the other two `include_*` keys this one *is* faithful: `true` means two unit clauses forcing the oriented slot-0 pair are in the CNF. Note the type asymmetry — `include_c3` is a string while `include_c4` and `include_c5` are booleans, in the same object. |
| `include_c5` | The `--sat-c5` flag as a **boolean**, and the flag is **deferred/superseded**. ⚠ `true` here means *requested*, and adds **zero** clauses and zero variables; the only trace is a `status: deferred_superseded_by_pairslot_model` entry in `pb_constraints`. A reader who takes `include_c5: true` as "this CNF constrains the Hamming distribution" is wrong; the clause-sha is identical to a run with the flag absent. |
| `boundary_clauses_c2` | The number of **binary forbidding clauses the C2 pass appended**, counted as it appended them. It ranges over the **31 inter-pair boundaries** — the seams *between* consecutive pairs, not the 32 pairs — and adds one clause per ordered `(p, q)` with `popcount(p ^ q) == 5`. Each hexagram has exactly `C(6,5) = 6` neighbours at distance 5, so every boundary contributes `64 × 6 = 384` and the field is the **flag-independent constant `31 × 384 = 11,904`** on every invocation. It is therefore a structural self-check of the encoder, not a measurement of anything that varies: any other value means the C2 loop changed. Reproduce with `python3 -c "print(sum(1 for _ in range(31) for p in range(64) for q in range(64) if bin(p^q).count('1')==5))"`. |
| `pb_constraints` | A list of records describing the pseudo-Boolean side of the request, **with the giant `opb_terms` coefficient list stripped** so the sidecar stays readable — the terms live only in the `.opb`. It is empty under `--sat-c3 none` with no `--sat-c5`; it holds a `form`/`bound`/`n_terms`/`n_aux_vars`/`n_link_clauses` record only under `--sat-c3 pb`; and under `--sat-c3 adder` or `--sat-c5` it holds a `status: deferred_superseded_by_pairslot_model` record that documents a constraint **absent** from the output. A non-empty `pb_constraints` is thus not evidence that any PB constraint was emitted. |

## TR-8 — DOF-MATCHED KW-FITTING-PREDICATE SAMPLER

`--tr8-dof-sampler` is the instrument
[TR-8](../reports/TR8_REORDERING_REVISITED.md) names as the fix for its own
withdrawn dof-matched median
([CORRECTIONS.md](CORRECTIONS.md) CX-27): *"a `solve.py` sampler over the
≈16-clause KW-fitting predicate space, published with its seed and probe
count, reporting the median rarity with a CI."*

**Read this before running it.** These flags are an **instrument**, not a
result. A *recorded* run — one whose output may be cited anywhere — is gated
on a **frozen pre-registration** (`roae-private`
`PREREG_TR8_DOF_MATCHED_SAMPLER_*`), which fixes the clause bank, the
admission band, the K ladder, the sample sizes, the seed strings and the
decision rule **before** any data exists. Nothing this sampler produces
reinstates the withdrawn figure: that registration pre-commits that the
withdrawn number is either **replaced** by a new, artifact-backed measurement
or **stays withdrawn**. Runs made before the freeze (including the smoke run
in EXAMPLES below) are instrument tests and are not results.

**What it measures.** A *KW-fitting predicate of order K* is a conjunction of
K distinct clauses drawn without replacement from a bank of cheap structural
templates, each **instantiated at the value King Wen exhibits** — so King Wen
satisfies every drawn predicate by construction (sanity gate **H-a**). The
rarity of a predicate is its probability under the **pair-only (C1) null**
(TR-8 §2 null (b): a uniform permutation of the 32 traditional pairs into the
32 pair-slots with an independent fair orientation coin per pair), estimated
by direct sampling. The comparator is King Wen's own exact Schulz-gender
rarity over that same null, `pair_null_gender_le2_exact()` = 47/445740. The
sampler reports, per K, the **fraction of predicates at least as rare as King
Wen** (Clopper–Pearson 95% CI ⚠ **[CORRECTED 2026-09-22 (V3A-055#4) — the interval is CONDITIONAL ON THE SHARED POOL, a qualifier this doc and the docstring omit.** `solve.py:685-689` classifies on the integer test `hits <= H`, H = ⌊`n_pool` · 47/445740⌋ (since 2026-10-03, CX-279; a float rate test `hits/n_pool <= r_KW` before that, identical at 10⁷), and applies CP over the **predicate count only**. "Immune to censoring" is numerically true *at the registered pool* — `N_pool = 1e7` (`PREREG_TR8_DOF_MATCHED_SAMPLER_20260811.md:419`) puts the CP-95 upper bound for 0 hits at `3.69e-7`, far below `r_KW = 1.054e-4` — but what is genuinely unpropagated is **boundary noise: relative sd 3.1% at r_KW, correlated across predicates through the shared pool**. The private pre-registration already carries this at `:556` (*"conditional on the pool"*, with the pool-B replication as the pre-registered check) and `:419` (*"~4% relative error per predicate"*); this public doc did not. Adjudicated 2026-09-19, rank (d): no `F̂` is published and no recorded run exists, so no figure moves. The `tr8_statistics` docstring and the `RESULTS.md` statistics line now carry the pool-conditional scope too (2026-09-25, V3A-135#6).]** — the primary statistic, because it is immune to
censoring) and the **median rarity** (distribution-free order-statistic 95%
CI — the statistic CX-27 names). *(2026-10-03, CX-293: a recorded run now exists, so the "no recorded run" in the bracket above is history; the pre-registered run is published in [TR-8](../reports/TR8_REORDERING_REVISITED.md) v1.21, with its files in `runs/20261003_tr8_dof_sampler_35782834/`.)*

**The clause bank.** Nine families, `B_raw` = 36 + 64 + 32 + 63 + 32 + 15 + 8
+ 64 + 5 = **319** instances: **A** gender label per inversion-class position,
**B** popcount parity per position, **C** within-pair Hamming distance per
slot, **D** seam-distance parity per seam, **E** within-slot orientation
relation, **F** sign of the running yang balance, **G** per-block yang mass,
**H** lower-trigram yang-majority class per position, **I** five global
statistics (shared-trigram adjacencies, `par_switch`, lag-1 distance
autocorrelation, five-line transitions, distinct within-pair XOR products). No
template names a hexagram's *identity* at a position. Each instance is
**admitted** only if its measured marginal under the null lies in the band
**[0.25, 0.75]**; the band is stated without reference to King Wen's rarity,
deliberately. Templates outside the band are dropped, and the drop is data —
family **E** (`sign(popcount(later) − popcount(earlier))` per slot, the registered
three-valued form since 2026-10-03, CX-279) is admitted in **zero** instances because it is
degenerate under this null (the 28 reversal pairs tie by construction), and the
distinct-within-pair-XOR clause is constant for the same reason. `B_admitted`
is therefore a **measured** quantity of each calibration draw, not a constant.

| Flag | Description |
|---|---|
| `--tr8-dof-sampler OUT_DIR` | Run the sampler; write `header.json`, `env.json`, `bank.json`, `results.json` and `RESULTS.md` to `OUT_DIR` (terminal command). |
| `--tr8-dof-emit-bank` | Measure and print the admitted clause bank with its marginals, then exit — the pre-registration's bank-freeze step. Combine with `--tr8-dof-sampler OUT_DIR` to also write `bank.json` there (the bank is emitted and the pool is **not** run). Exit 1 if King Wen fails a raw template (H-a); exit **5** if `B_admitted` is below the registration's abort floor of 120 (the bank is still printed and written; CX-279, §"TR-8 sampler — CX-279 additions" below). |
| `--tr8-dof-merge OUT_DIR` | Merge the per-shard hit files in `OUT_DIR` and compute the statistics (terminal command). Refuses to merge a partial pool or shards whose run headers disagree. Once merged, it exits 1 (with `results.json` and `RESULTS.md` still written) when sanity gate H-a or H-b fails, and 0 otherwise; a failed bank gate changes only `verdict`, and the pool-B gate's outcome is in `replication.json`, not the exit status. The whole-pool `--tr8-dof-sampler` run exits the same way. With `--tr8-dof-replicate B_DIR` (2026-10-03, CX-279) it also applies the pre-registered pool-B replication gate and writes `OUT_DIR/replication.json`; see §"TR-8 sampler — CX-279 additions" at the end of this document. |
| `--tr8-dof-selftest` | Run the instrument self-tests — bank integrity, H-a, the H-b null calibration, determinism, and shard/merge equivalence — then exit. Exit 0 = all passed. These are also standing regressions in `tests.py`. |
| `--tr8-dof-seed ROOT` | Seed **root** string. Every seed is `uint64(sha256("ROOT/<purpose>")[:8], big-endian)` over the purposes `bank-calibration`, `pool-<A\|B>/shard-<i>`, `predicates/K-<K>`, `timing-probe` (**`timing-probe` is reserved and unused** — it is derived and echoed but no code path reads it; see §Cost). Echoed verbatim in `header.json` together with every derived seed as a decimal integer. Default: the pre-registration namespace. |
| `--tr8-dof-pool A\|B\|calib` | Which seed family the pool draws from (default `A`). The registration's pool-B replication gate re-runs the identical measurement on `B`. |
| `--tr8-dof-pool-draws N` | `N_pool` — total pair-only-null draws, the **probe count** (default 10000000). Split equally across the shards. |
| `--tr8-dof-predicates N` | `N_pred` — predicates drawn per K (default 1000). |
| `--tr8-dof-k LIST` | Comma-separated K ladder (default `8,12,16,20,24`). The headline verdict is read at K = 16; the ladder ships because K = 16 is inherited from TR-8's own "≈16 clauses" and has no derivation anywhere. |
| `--tr8-dof-shards N` | Number of equal-size pool shards (default 8). `N_pool` must be divisible by it. |
| `--tr8-dof-shard I` | Run **only** shard `I` and write its per-predicate hit file for a later `--tr8-dof-merge`. Hits are additive across shards because every shard scores the identical predicate ensemble, so a merged run equals the single-process run exactly (asserted by `--tr8-dof-selftest`). Default: run every shard in this process. |
| `--tr8-dof-calib-draws N` | Draws in the dedicated bank-calibration pool, which has its own seed and is never merged into a measurement pool (default 100000). |

**Output.** `header.json` is **deterministic** — the seed root, every derived
seed, `N_pool`, `N_pred`, the K ladder, the admission band, `B_raw`,
`B_admitted`, the admitted-bank sha256 and the `solve.py` sha256 — so
"same seed root ⇒ byte-identical header" is a testable property. Wall time,
host and interpreter version live in `env.json` for exactly that reason.
`RESULTS.md` restates the seed and probe count at the top, because that is
what TR-8 requires published alongside the number.

**Sanity gates, both blocking.** **H-a**: King Wen must satisfy every raw
template; a single failure is an implementation finding, not a result, and the
run aborts. **H-b**: the pool's own rate of `rc4_violations(seq)[0] <= 2`,
scored by the **unmodified** `rc4_violations`, must reproduce
`pair_null_gender_le2_exact()` within the frozen band **`|observed − expected| ≤ 4σ`**
(binomial σ = `sqrt(N_pool · p · (1 − p))`, p = 47/445740; implemented as `hb_ok` in
`solve.py`'s `_tr8_finish`, band from `tr8_hb_band`: **[925, 1184]** at `N_pool` = 10⁷) — this
is the evidence that the pool is the same null the comparator was computed over. H-b
failure forces the verdict to `INCONCLUSIVE`. ⚠ *Corrected 2026-10-03 (CX-279, Q-932): until
then this paragraph and the code applied `|observed − expected| ≤ 5σ + 3` with a Poisson σ, a
WIDER band than the one the pre-registration froze — at 10⁷ a pool with `n_le2` in 889–924 or
1185–1219 would have passed here and failed the registration. The band is the registration's,
not a tuning choice.* At the 200,000-draw smoke scale below (E ≈ 21.09) the gate is weak by construction.

**Cost.** Measured on the 2-core orchestrator, 2026-08-11: ~10,000 draws/s per
core for the full per-draw scoring path (draw + 319 templates + the H-b
`rc4_violations` pass). `--tr8-dof-selftest` runs in ~6 s. Memory scales as
`B_admitted` × `N_pool` / 8 bytes for the bit-column layout, so the default
`N_pool` = 10⁷ needs a few hundred MB and **must not** be run on the 2-core /
8 GB orchestrator. A timing probe is a short run into a throwaway `OUT_DIR`
with a small `--tr8-dof-pool-draws`; its output is **timing evidence only** and
is never merged into a measurement pool — **by convention, not by code**: a probe
runs the ordinary sampler and writes a full `results.json`/`RESULTS.md` like any
other run (`solve.py:1093-1096`); the operator discards them. ⚠ **[CORRECTED
2026-09-02 — this paragraph previously said the `timing-probe` seed is recorded
in `header.json` so that the probe is reproducibly fixed by it, and that a probe
produces no statistic. Both halves are false, and the second is what makes the
first matter. The seed is derived and written (`solve.py:750`) but **no code path
reads it** — that string is its only occurrence in the file; the pool draws come
from the `pool-<A|B>/shard-<i>` seeds (`solve.py:901`), and `tr8_pool_shard`
seeds a fresh `random.Random` with them. So a probe run with the same seed root
and pool name does not get an isolated stream: it redraws a **prefix of the
measurement pool's own shard streams**. The `timing-probe` entry in `header.json`
is **reserved and unused**, there is no dedicated timing-probe mode, and no
reproducibility property is claimed for a probe. To keep a probe off the
measurement streams, give it its own `--tr8-dof-seed` root.]**
*(Line citations in the two paragraphs above were measured stale on 2026-09-21 and re-pinned by
content on 2026-09-25 (Q-791): the `timing-probe` derivation is `solve.py:750`, the pool-seed use
`solve.py:901` and the results writer `solve.py:1093-1096`, and `scripts/citation_line_gate.sh
--all-files --all-targets` now fails a change that moves those lines without moving these numbers.
The claims themselves were re-checked by grep — `"timing-probe"` occurs once in `solve.py`, in the
`seeds` dict — and by execution of the smoke example below; the symbol names `tr8_seed`,
`tr8_pool_shard` and `_tr8_finish` remain the durable anchors.)*

### The four JSON artifacts — what each key measures

A sampler run writes `header.json`, `env.json`, `bank.json` and
`results.json`; a `--tr8-dof-shard I` run writes `env_shard_I.json` and
`shard_<pool>_<I>.json` instead, and only shard 0 writes the header and the
bank, because eight processes writing one path concurrently is a torn file.
`--tr8-dof-merge` sums the shard files and writes `results.json`. The keys
below are stated as invariants because several of them do not measure what
their names suggest.

✅ **`bank.json` has ONE schema, whichever flag wrote it** *(corrected 2026-09-25,
Q-450)*: both `--tr8-dof-emit-bank` and a plain `--tr8-dof-sampler` run write
it through the single writer `tr8_emit_bank_json`, so both carry `calibration_seed`,
`h_a_kw_satisfies_all` and a per-instance calibration `hits` count. Until then
the two flags wrote two schemas to the same path — the sampler's lacked those
three fields — so a sampler run into a directory that already held an emit-bank
`bank.json` **overwrote the richer file with the leaner one** and silently lost
them. An emit-bank file is byte-identical to what it was before the fix; a
sampler file gains the three fields. The merge reads neither of them, so no
merge result changes.

#### `header.json` — the deterministic run header

| Key | Invariant |
|---|---|
| `seed_root` | The `--tr8-dof-seed` argument echoed **verbatim** (default: the pre-registration draft's namespace token). Every other seed in the run is a pure function of it, so this string plus the flag values reconstructs the whole run. Also echoed into `bank.json`. |
| `n_pool` | The `--tr8-dof-pool-draws` argument: the total pair-only-null draws the run is *configured* for, and the "probe count" TR-8 requires published. It is the **plan**, not a tally — a shard run records the full `n_pool` here while drawing only `n_pool / n_shards`. The number actually drawn is `results.json`'s `draws_used`. |
| `n_pred` | The `--tr8-dof-predicates` argument: predicates drawn **per K**, not in total. The ensemble at each K is drawn from its own `predicates/K-<K>` seed, so the K rungs are independent ensembles of this size, not nested subsets of one. |
| `k_ladder` | The `--tr8-dof-k` list, in the order given. Every rung is measured; only K = 16 is read for the verdict. `results.json`'s `statistics.by_k` has one entry per rung. |
| `admission_band` | The `[lo, hi]` marginal band a raw template must fall inside to be admitted (default `[0.25, 0.75]`). It is stated **without reference to King Wen's rarity**, deliberately, so admission cannot be tuned toward the comparator. The same quantity is spelled `band` — not `admission_band` — in `bank.json`; the two names are one value. |
| `calibration_draws` | The `--tr8-dof-calib-draws` argument: draws in the **dedicated bank-calibration pool**, which has its own seed and is never merged into a measurement pool. Every marginal, and therefore admission itself, is measured at this size and not at `n_pool`. Also echoed into `bank.json`. |
| `b_raw` | The size of the **raw** template bank — every instance the nine families generate, before the band is applied. It is a property of the templates and the King Wen values they are instantiated at, so it does not vary with the seed. Also in `bank.json`. |
| `b_admitted` | How many of those raw instances fell inside `admission_band` **on this run's calibration pool**. It is a **measured** quantity, not a constant: a different `--tr8-dof-seed` or `--tr8-dof-calib-draws` can admit a different number. Also in `bank.json`. |
| `admitted_family_counts` | Admitted instances per family, as a `family → count` object. 🔴 It ranges over the **admitted** list only, so **a family admitted zero times has no key at all — not a key with value 0.** Family E is in exactly that state (its three-valued `sign(popcount(later) − popcount(earlier))` template is degenerate under this null), so the object is missing an `"E"` entry rather than reporting `"E": 0`, and a reader summing the values gets `b_admitted` while a reader counting the keys gets fewer than nine families. The text report from `--tr8-dof-emit-bank` does print the zeros, because it iterates the family table instead. |
| `admitted_bank_sha256` | sha256 over one line per **admitted** instance, in admission order, each line being the family, index, comparator, template text **and that instance's calibration marginal rounded to six decimals**. Because the marginal is inside the digest, it changes whenever the calibration pool changes, even if the identical set of instances is admitted — it identifies a *measured* bank, not a set of templates. `--tr8-dof-merge` recomputes it from `bank.json` with the same expression and refuses to merge on a mismatch. ⚠ The check is skipped, silently, if the header carries no value for it. |
| `solve_py_sha256` | sha256 of the `solve.py` source file the run loaded, read back off disk by path. ⚠ It may legitimately be **`null`**: the helper returns `None` on any `OSError` rather than failing the run, so a source file that has been moved or is unreadable at write time yields a null field instead of an abort. A null is an unproven provenance, not a proven absence. |
| `r_kw` | King Wen's comparator rarity, the exact Schulz-gender figure over the same pair-only null. ⚠ It is emitted as a **hard-coded string literal**, not rendered from `pair_null_gender_le2_exact()`, which is what the statistics themselves use. It is a transcription for the reader; if the exact computation ever moved, this field would not follow it. `results.json`'s `statistics.r_kw` *is* computed, and is a float. |

#### `bank.json` — the admitted clause bank

| Key | Invariant |
|---|---|
| `calibration_seed` | The derived integer seed of the `bank-calibration` purpose — the same value `header.json` carries under `seeds`. Written by both flags since 2026-09-25 (Q-450; the sampler's `bank.json` omitted it before — see the ✅ above). |
| `h_a_kw_satisfies_all` | Sanity gate H-a as evaluated at bank-emission time: does King Wen satisfy **every raw template**, all `b_raw` of them, *before* admission? It is not scoped to the admitted subset and has nothing to do with the drawn predicates. Under `--tr8-dof-emit-bank`, `false` also sets the command's exit status to 1; the sampler refuses to run at all when it would be `false`. Written by both flags since 2026-09-25 (Q-450; it was emit-bank only before). |

#### `env.json` / `env_shard_<I>.json` — the non-deterministic half

Wall time, host and interpreter version live here rather than in the header so
that "same seed root ⇒ byte-identical `header.json`" stays a testable property.

| Key | Invariant |
|---|---|
| `shards_run` | The shard indices **this process** ran, written after its loop completed: the full `0 .. n_shards-1` list for a whole-pool run, and the single-element `[I]` for a `--tr8-dof-shard I` run. 🔴 It is per-process, so it never describes the pool's coverage — eight concurrent shard processes each write their own `env_shard_I.json` saying `[I]`, and no file in the directory lists the pool as a whole. Completeness is established by `--tr8-dof-merge`, which refuses both a missing shard and a shard outside the header's declared range; it is not established by reading this key. |

#### `shard_<pool>_<I>.json` — one shard's contribution

| Key | Invariant |
|---|---|
| `hb_hits` | The sanity-gate-H-b counter for **this shard only**: draws in this shard whose `rc4_violations(seq)[0] <= 2`, scored by the **unmodified** `rc4_violations` — deliberately a second pass over each draw rather than something derived from the clause columns, because it is the only evidence that the pool is the same null the comparator was computed over. It is additive across shards; the merge sums it into `results.json`'s `h_b_observed`. (It appears in the shard file, not in `env.json`.) |

#### `results.json` — statistics, gates and verdict

| Key | Invariant |
|---|---|
| `statistics.by_k` | One entry per K rung, keyed by the K value **as a decimal string** (JSON object keys are strings), each holding that rung's `f_hat`, its Clopper–Pearson interval, the median with its order-statistic interval and censoring flag, deciles, min and max. ⚠ With `sort_keys=True` the rungs land in **lexicographic**, not numeric, order — the default ladder appears as `12, 16, 20, 24, 8`. *(Measured false 2026-09-21: the rungs are `int` keys in memory and `json.dump(sort_keys=True)` sorts keys **before** stringifying them, so the file order is numeric — `python3 -c 'import json; print(json.dumps({8:1,12:1,16:1,20:1,24:1}, sort_keys=True))'` prints `{"8": 1, "12": 1, "16": 1, "20": 1, "24": 1}`, and the documented smoke run's `results.json` reads `"8", "12", "16"` in that order. The keys ARE strings once written, so a reader must still not sort them as strings, which is the hazard this cell meant to flag.)* Per-rung rarities are `hits / draws_used`, so every rung shares one denominator. |
| `draws_used` | Pool draws actually summed into the statistics, and the **denominator of every rarity in `by_k`**. For a whole-pool run it is `n_pool`; for a merge it is the sum of the shard files' own `draws`. It equals `header.n_pool` in any file that exists, because the merge refuses a pool that is missing a shard *and* refuses one holding a shard the header does not declare — so a short denominator cannot reach this field. Prefer it over `n_pool` when reasoning about the numbers, since it is the one the arithmetic used. |
| `gates.h_a_kw_satisfies_every_raw_template` | `all(...)` over King Wen's clause vector against the **raw template bank**, all `b_raw` instances — the identical computation `bank.json` records as `h_a_kw_satisfies_all`. It inspects **no drawn predicate**: that every drawn predicate holds on King Wen is a *consequence* (a predicate is a conjunction of admitted bank clauses, each instantiated at the value King Wen exhibits, and the admitted clauses are a subset of the raw bank), not something this field checked. The raw bank is kept, rather than narrowed to the admitted subset, because it is the stronger check: a raw template King Wen fails is an implementation defect even if the band would have dropped it. It is re-evaluated here rather than copied, so that a `--tr8-dof-merge`, which never runs the sampler's own pre-flight check, cannot report a gate it did not execute. *(Renamed 2026-09-25, Q-451: until then the key was `h_a_kw_satisfies_every_predicate`, a name wider than the measurement; the value and its computation are unchanged, and no recorded run exists.)* *(2026-10-03: the recorded run now exists, TR-8 v1.21; the key reads `true` in both pools' `results.json`.)* |
| `gates.h_b_observed` | The H-b count over the whole measurement: draws with `rc4_violations <= 2`, summed across the shards that were merged. Same quantity as the shards' `hb_hits`, aggregated. |
| `gates.h_b_expected` | The **expected** H-b count under the exact closed form: `pair_null_gender_le2_exact() × draws_used`. A real-valued expectation, not a rounded count, and computed from the exact fraction rather than from `header.r_kw`. |
| `gates.h_b_sigma` | The **binomial** standard deviation of that expectation, `sqrt(draws_used · p · (1 − p))` with p = 47/445740 — a spread of the **expected** count, not a dispersion measured from the pool. ⚠ *Corrected 2026-10-03 (CX-279): until then this was the Poisson `sqrt(h_b_expected)`, hard `0.0` at a non-positive expectation, and the row said so; the two differ by `sqrt(1 − p)`, under 0.01% here. The inclusive integer band is now written beside it as `gates.h_b_band` (§"TR-8 sampler — CX-279 additions").* |
| `gates.h_b_null_calibration` | The H-b verdict: `\|h_b_observed − h_b_expected\| <= 4 × h_b_sigma`, the pre-registration's frozen 4σ binomial bar. ⚠ *Corrected 2026-10-03 (CX-279): until then the code applied `<= 5 × h_b_sigma + 3` with a Poisson σ, and this row described that wider band as "frozen in the pre-registration"; it was not — the registration's band is the one here.* The gate is **weak by construction at small pool sizes**. `false` forces the verdict to `INCONCLUSIVE`. |
| `gates.h_b_note` | A **constant explanatory string**, not a measurement — it restates the band and the exact probability for a reader of the file. ⚠ The probability inside it is a separately hard-coded fraction, not rendered from the value `h_b_expected` was computed with, so it is documentation embedded in data and carries no attestation. |
| `verdict_reason` | The one-sentence justification for `verdict` (**D1**; since 2026-10-03, CX-279, read from the Clopper–Pearson interval only, never from the median's censoring, which is the separate `d2_k16` — §"TR-8 sampler — CX-279 additions"). When every gate passes it is the frozen decision rule's own sentence, read at **K = 16 only** and describing where that rung's `f_hat` confidence interval sits relative to the 0.05 and 0.95 bars. When a gate fails it is overwritten by that gate's name. 🔴 **The overwrites are ordered: H-a first, then H-b, then the bank floor, then `b_raw`.** If several gates fail, this field names the last and the earlier failures are invisible here — read the `gates` object for them, never this string. |
| `geometric_mean_admitted_marginal` | The geometric mean of the **admitted** instances' calibration marginals — measured on the bank-calibration pool, not on the measurement pool, so it does not move with `n_pool`. It is a summary of how central the admitted bank is inside `admission_band`. Two edge behaviours: instances with a non-positive marginal are **dropped from the mean rather than counted**, and an empty input returns a literal `0.0` rather than null. Neither can arise while the band excludes zero, so both are defensive. |

## BRANCH-YIELD REPORTING

`--branch-yield-report` reads a `solutions.bin` and reports the yield
(record count) per partition-prefix — useful for analyzing asymmetric
milestone extensions where some sub-branches were walked at a higher
per-sub-branch budget. (Design notes: `roae-private` BRANCH_YIELD_REPORT_DESIGN.md.)

| Flag | Description |
|---|---|
| `--branch-yield-report SOLUTIONS_BIN` | Per-partition-prefix yield count from `SOLUTIONS_BIN` (terminal command). |
| `--branch-yield-baseline BASELINE_BIN` | Diff the yields against this baseline `solutions.bin`. |
| `--branch-yield-manifest MANIFEST_JSON` | Annotate with a `manifest.json` per-sub-branch budget map. |
| `--branch-yield-depth 1\|2\|3` | Granularity: 1 = first-level (default), 2 = depth-2, 3 = depth-3. |
| `--branch-yield-csv OUT_CSV` | Also write the report as CSV. |
| `--branch-yield-json OUT_JSON` | Also write the report as JSON. |

### `--branch-yield-json` — what each key measures

The JSON report has three parts: `input` (the arguments as given), `summary`
(three whole-file totals) and `buckets` (one object per partition prefix).

🔴 **`summary.buckets_count` is not the length of the `buckets` array**, and
the two differ exactly when a branch was lost. `buckets_count` counts the
distinct prefixes observed in the **current** `solutions.bin` only — the
bucket map is a `defaultdict` populated as records stream past, so a prefix
with no records is never created and never counted. The `buckets` array, by
contrast, iterates the **union** of the current and baseline prefixes, so that
a branch present in the baseline and absent now still gets a row rather than
vanishing into the total delta. With `--branch-yield-baseline`,
`len(buckets) - summary.buckets_count` is therefore precisely the number of
**lost branches**, the same figure the text report prints as "Baseline buckets
with ZERO records now". Without a baseline the two coincide. Neither is a
count of *possible* prefixes.

| Key | Invariant |
|---|---|
| `input.baseline_bin` | The `--branch-yield-baseline` argument **verbatim as typed** — not absolutized, unlike `compute_stats.json`'s `solutions_bin` — and **`null` when no baseline was given**. `null` is the signal that the whole comparison half of the report is absent: no bucket carries `baseline_count`, `delta` or `pct_change`, and `summary.baseline_total` is `null` too. *(Measured 2026-09-21: on a gzip-framed baseline — the default form — this field recorded the mkstemp path the wrapper decompressed to (`/tmp/roae_gz_py_….bin`, gone after the run), not the argument, and `input.solutions_bin` did the same; the `compute_stats.json` defect of the same day. Both now record the argument as typed; on a raw `.bin` input the value was already the argument and is unchanged.)* |
| `summary.baseline_total` | The baseline file's **own record count**, taken from its 32-byte `ROAE` header and required to equal its body length ÷ 32 before any bucketing happens — a header/body disagreement aborts the report rather than reporting over it. It is a whole-file total, not the sum of the baseline buckets shown (though it equals it, since both come from the same single stream). `null` without a baseline. |
| `summary.buckets_count` | Distinct partition prefixes **holding at least one record in the current file**, at the `--branch-yield-depth` granularity. See the 🔴 above: this is the current file's non-empty prefixes, not the array length and not the space of prefixes. |
| `buckets[].baseline_count` | The baseline's record count for **this** prefix, defaulting to `0` for a prefix the baseline never produced. Because baseline buckets are only created by observed records, a `0` here always means "this prefix does not occur in the baseline at all" — it is never a measured zero, and the two cases are not distinguishable in the file. Present only when a baseline was given. |
| `buckets[].pct_change` | Percent change against the baseline, `(count − baseline_count) / baseline_count × 100`. 🔴 **`null` does not mean "not computed".** It is the serialization of `+inf`, emitted when `baseline_count` is 0 and `count` is not — a branch that did not exist in the baseline and does now, i.e. an unbounded increase. The same condition is written as the literal string `"inf"` in `--branch-yield-csv`, so the CSV and the JSON disagree in shape while agreeing in meaning. When both counts are 0 the field is `0.0`, not `null`. |

## KEYSTONE ANALYSIS

`--keystone-analysis` is a counterfactual study of the `{1,4,21,25,27}`
minimum boundary set (see
[BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md)): it builds a per-record
5-bit match-mask histogram and does a drop-one analysis to identify the
specific record families each keystone boundary uniquely eliminates.

| Flag | Description |
|---|---|
| `--keystone-analysis SOLUTIONS_BIN OUT_MD` | Run the keystone counterfactual; write the Markdown report to `OUT_MD` (terminal command). |
| `--keystone-dump-dir DIR` | Optional output directory for record dumps from the interesting masks (drop-25, drop-27, all-5). |
| `--keystone-dump-limit N` | Cap on records dumped per interesting mask (default 10,000). |

## TR-12 ATLAS CONSUMER

`solve --kc-scan` writes an atlas JSON (`"type": "roae-kc-scan-atlas"`) —
one streaming join of the f- and g-ladders, emitted once at the end of the
pass. These two commands are its **only** consumer: they re-shape it into
the tab-separated evidence tables the TR-12 queries and the V-family
figures read, and they gate the tables they write: V1 column sums, V2/Q6 layer
sums and flows, and the XA identities; Q3 by `TR12_Q3_READER`; V5's `(d, w)`
cross-tab is gated at emit time — it must marginalise over `w` back to
`by_class[d]` at every `(k, d)` and sum to the layer flow, or the emitter
refuses — and cell-by-cell against the explicit enumeration at n ≤ 13.
⚠ **[Updated 2026-09-23** — this read "V5 is reduced
(`PASS:REDUCED-NO-CROSSTAB`) and is gated by the battery's `c_xcheck` row only."
Both halves have moved: the `w` axis has landed (operator-pinned), and V5 now
carries gates of its own on both the n-independent and the brute-force paths.**]**
⚠ **[CORRECTED 2026-09-11 (V3A-055#3)** — this read "gate every table they
write". V1's column sums were gated only inside `--atlas-selftest`, which refuses
n > 13, so at full-31 the table the figure plots was ungated; `TR12_V1` was a
literal `PASS`. The V1 gate now lives in the emitter, which is what this sentence
had been claiming.]

```
--atlas-queries ATLAS_JSON   Read the atlas; write the query/figure TSVs.
--atlas-out DIR              Output root (default: the atlas's own directory).
--atlas-select LIST          Comma list of q3,q6,v1,v2,v5,xa,q10a,a2,a3,a5 (default: all).
                             `a5` is the orbit-column check (`TR12_A5_ORBIT_COLUMNS`) and,
                             since 2026-09-10, an INVENTORY leg: at n = 31 the union of pairs
                             carrying `marginal_raw` across all layers must be the complete
                             31-pair set. Before that, `{pair3, pair7, pair11}` alone PASSED
                             both A-5 checks, and an invalid pair was reported as
                             `SKIP:no-raw` -- i.e. "we have no data" -- rather than as invalid.
                             Those are opposite states and are no longer conflated,
                             emitted at n=31 ONLY: below full-31 `--atlas-selftest`
                             already runs it on the brute-force path. Wired 2026-09-04 —
                             viz/viz_kc_field.md cited it as the field's guard while its
                             only call site sat behind `--atlas-selftest`'s `n > 13`
                             refusal, so it ran at every size except the published one.
                             `TR12_A5_ORBIT_COLUMNS` gates the group-SIZE multiset, not pair membership; pair membership is the separate `TR12_A5_ORBIT_MEMBERSHIP` verdict (`atlas_orbit_membership`), emitted under the same selector.
                             `a2`/`a3` are the EXTERNAL checks: the atlas's final-layer raw
                             marginal against numbers published in TR-7 before the scan
                             existed (`TR12_A2_SLOT`, `TR12_A3_EXTERNAL`). Both need
                             full-31 -- they rest on C4 fixing slot 0 -- and emit
                             `SKIP:n=<n>` below it, never a PASS. Added 2026-09-04: they
                             existed but had no call site and were not selectable.
                             `a2` grades pair-slot 2 = `layers[0]` and pair-slot 32 =
                             `layers[30]`, per viz/viz_kc_field.md's "layer k ... fills
                             pair-slot k+2"; it read `layers[1]` (slot 3) until
                             2026-09-04, and TR-7's 5.20% vs 3.84% makes those two
                             distinguishable. Gated by scripts/a2_slot_verdict_gate.sh.
--atlas-q3-trace FILE        The Q3 source. EITHER `solve --kc-o3-rank F G WALK
                             --kc-trace` text OR a `solve --kc-profile F G WALK
                             --kc-tsv FILE` table (auto-detected). Supplies Q3/V4
                             only (not Q6: its percentile columns read the atlas; corrected 2026-10-22, CX-35V-J).
--atlas-verdicts FILE        KEY=value verdict file (default <out>/VERDICTS.txt).
--atlas-selftest ATLAS_JSON  Reduced-n (n <= 13) brute-force gate over the whole
                             consumer; prints ATLAS_CONSUMER=PASS|FAIL|SKIP:<reason>.
                             Its n-independent gates also run from --atlas-queries
                             at every n (RCQ04 F1, 2026-09-25; see the verdict
                             tokens below).
--atlas-walks FILE           --atlas-selftest: the explicit enumeration
                             (`solve --kc-enum FDIR`, one walk per line) the gate
                             recounts against. Without it the verdict is
                             SKIP:no-brute-force-walks — never PASS.
--atlas-keep DIR             --atlas-selftest: keep the emitted tables in DIR.
--atlas-allow-t-not-run      --atlas-queries/--atlas-selftest/--atlas-residual-rank (and, since 2026-11-07, --xa-w0d-lb-cert and --kc-class-swap-detect; Q-1006, CX-36Y-A): load an atlas whose
                             t-identity gate did not run (its gates carry
                             "not-run (requires --kc-tdir)": the scan had no t
                             ladder). WITHOUT THIS FLAG SUCH AN ATLAS IS REFUSED
                             AT LOAD (Q-564, 2026-10-11; operator ruling D11 of
                             2026-09-30), the way a failed or un-emitted gate
                             is. With it, the atlas loads, a WARNING naming the
                             gate goes to stderr, and every verdict is
                             UNVERIFIED ACROSS CHUNKS (VERIFY.md). Every
                             production path passes --kc-tdir; the flag exists
                             for diagnostic work on a t-less scan.
--atlas-fault NAME           TEST ONLY. Deliberately corrupt one emitted column so
                             the gate can be shown able to fail. One of
                             v1-drop-pair, v2-class-swap, xa-drop-branch,
                             q3-perturb, q10-mod24, q10-mod48, v2-mod48,
                             v1-mod16, ratio-zero, xa-strip-tsource,
                             v5-cross-swap. Never on a
                             real run. `ratio-zero` (added 2026-09-05, Q-422)
                             makes the formatter emit 0 for every derived ratio
                             while every integer column stays right;
                             `xa-strip-tsource` (added 2026-09-11, V3A-041#4)
                             makes every branch's `t_source` read ABSENT, which
                             must turn TR12_XA_B red; `v5-cross-swap` (added
                             2026-09-23 with the V5 `w` axis) moves one unit of
                             mass between two `w` cells INSIDE a single
                             `(k, d)`, which preserves `by_class[d]`, the layer
                             flow and every horizontal gate in the program — it
                             is caught only by the brute-force `(d, w)` recount,
                             which is the point of shipping it; the others
                             corrupt an integer column.
--atlas-probe ATLAS_JSON     TR-12 §12 (added 2026-09-21). Recompute every atlas-
                             derived figure from a `--kc-raw` atlas ALONE -- no
                             ladder, no `solve` binary, no network -- and print
                             each as a whole-line KEY=value token (match with
                             `grep -Fqx`, never by shape -- -F is REQUIRED, two
                             of these tokens carry `digits=[...]` and a bracket
                             expression is regex syntax, so plain -qx fails to
                             match their own output line). Every table is re-summed
                             against N and the atlas's own gates before a figure
                             that depends on it is printed. Works at any n the
                             scan supports; the King-Wen cross-checks run at
                             n = 31 ONLY, because below full-31 the walk that
                             `kwrank` tracks is the reduced universe's O3
                             midpoint (`kw_src`), not King Wen -- those legs print
                             `SKIP:n=<n>`, never PASS. Exit status carries the
                             verdict: 0 on `ATLAS_PROBE=PASS`, 1 on FAIL, 2 on
                             `ATLAS_PROBE=ERROR:<reason>` (unreadable path, a malformed count -- a sign, space, `_` separator or negative, named with its field on stderr --, a key the probe parses an index out of that is not spelled as the producer writes it -- `pair05`, `pair1_0`, `m01_2`, a wrong prefix; refused before any token is printed -- or an
                             atlas lacking a table the probe needs -- a quotient-
                             only atlas has no `kernel`/`marginal_raw` and is
                             refused, not scored). Tokens, in print order:
                             ATLAS_N, ATLAS_N_TOTAL, ATLAS_VERSION,
                             ATLAS_TYPE_IS_KC_SCAN, ATLAS_LAYER_COUNT_EQ_N,
                             ATLAS_GATE_INVENTORY_MISSING,
                             ATLAS_GATE_INVENTORY_UNEXPECTED,
                             ATLAS_GATE_INVENTORY_COMPLETE, ATLAS_GATES_ALL_TRUE,
                             ATLAS_TAIL_CHECK_INVENTORY_MISSING,
                             ATLAS_TAIL_CHECK_INVENTORY_UNEXPECTED,
                             ATLAS_TAIL_CHECK_INVENTORY_COMPLETE,
                             ATLAS_TAIL_CHECKS_ALL_PASS (the four INVENTORY
                             tokens were printed from 2026-09-22 and missing from
                             this list until 2026-09-24),
                             ATLAS_GATE_COUNT, ATLAS_TAIL_CHECK_COUNT (how many
                             self-reported checks the two verdicts ranged over --
                             14 and 5 on the n=31 atlas; `{"fails": 0}` alone
                             would satisfy both verdicts, so the count is printed
                             beside them), INTERIOR_LAYER_WINDOW (slots 1..n-2);
                             BY_CLASS_KEYS_EQ_REGISTRY_EVERY_LAYER (added
                             2026-11-03, FV2-P D1483, Codex F04-012#2: an
                             extra by_class key carrying mass N passed every
                             conservation gate, which iterate d1..d6 only);
                             B0_COLUMN_SUMS_EXACT_MULTIPLES_OF_N,
                             B0_FROM_COLUMN_SUMS (the run's C5 budget, recovered
                             from the by_class column sums / N), B0_SUM_EQ_N,
                             BY_CLASS_ROW_SUMS_EQ_N_EVERY_LAYER (re-summed here,
                             not read from the atlas's own gate; added by the
                             2026-09-21 adversarial review, which found that
                             moving N units of one class between two layers
                             scored PASS); the G48 divisibility block (Q-734,
                             2026-09-24: the consumer's XA-48 / V2-48 / V1-16
                             gates live in --atlas-selftest, which refuses
                             n > 13, so until then none of them ran on the
                             n = 31 atlas) -- N_TOTAL_MOD48_EQ_0,
                             LAYER_FLOW_EQ_N_EVERY_LAYER (the `flow` column
                             re-summed; before this only the atlas's own
                             `per_layer_flow_eq_N` covered it),
                             BY_CLASS_EVERY_CELL_MOD48_EQ_0,
                             MARGINAL_RAW_EVERY_CELL_MOD_STABILISER_EQ_0
                             (|Stab(p)| = 48 / |G48-orbit of p| divides every
                             raw cell of pair p; a theorem at every rung
                             --f1-pairs builds: each such universe contains an
                             orbit whose hexagram set has trivial pointwise
                             stabiliser in G48 -- all but {13,14,30}, which is
                             never built alone -- so G48 acts freely on its
                             complete walks; checked exhaustively at n = 9, 13,
                             16 and 31), and
                             MARGINAL_RAW_MOD16_BASIS and
                             MARGINAL_RAW_EVERY_CELL_MOD16_EQ_0 (16 | every raw
                             cell; ..._MOD16_EQ_0_EMPIRICAL, "measured not proven"
                             at n = 31, until 2026-11-13; a theorem at both
                             distributed rungs: at n = 9 the stabiliser gate
                             (THEOREM:G48_STABILISER); at n = 31 with King Wen's
                             budget a consequence of Q-735's proof that 2^19
                             divides every V1 cell (THEOREM:Q735_N31;
                             reports/evidence/q735_two_adic/); any other atlas
                             reports EMPIRICAL. A labelled extra beside the Q-738
                             theorem gates); CLASSES_WITH_ZERO_MASS_AT_SOME_LAYER_K_GE_1
                             (NONE at n = 31; `d3,d6` at n = 9),
                             LARGEST_CLASS_SET_OVER_LAYERS (the set of per-layer
                             argmax classes; `d3` alone means d3 is the largest
                             class at every layer),
                             D6_MASS_AT_LAYER0, D3_MIN_LAYER_SHARE,
                             BY_CLASS_MAX_ABS_DEV_FROM_B0_OVER_N_INTERIOR,
                             D6_POSITION_LAW_MIN_MAX_INTERIOR;
                             FMASS_LENGTH_EQ_N_PLUS_1, FMASS_SUM_EQ_T_ROOT,
                             DEAD_PLUS_LIVE_EQ_FMASS_EVERY_LAYER, PROBE_DEAD_OUTDEG_TIE,
                             FMASS_N_EQ_N_TOTAL, DOOMED_PREFIX_NODES,
                             DOOMED_FRACTION_OF_T_ROOT (share of the pruned-DFS
                             tree, in t-units, spent on prefixes with g = 0),
                             LIVE_FRACTION_OF_T_ROOT_INCL_LEAVES,
                             FIRST_LAYER_WITH_DEAD_PREFIXES,
                             FIRST_LAYER_DEAD_FRACTION_ABOVE_HALF,
                             DEAD_FRACTION_BY_LAYER,
                             DOOMED_MASS_TAIL_SHARE_FROM_LAYER;
                             RID_MASS_EVERY_LAYER_SUMS_TO_N,
                             RID_DIGIT_SUM_EQ_LAYER_EVERY_CELL,
                             RID_KEYS_WITHIN_RADIX_RANGE_EVERY_CELL (gate, added
                             2026-09-22: the probe decodes a rid key modulo
                             (b0[d]+1) per digit, so a key past the radix top
                             ALIASES onto a valid cell. Silent precondition of the
                             omitted-mass identity below), RID_CELLS_TOTAL,
                             RID_SUPPORT_CELLS_TOTAL,
                             RID_SUPPORT_CELLS_WITH_ZERO_OBSERVED_MASS (added
                             2026-09-22: support cells the atlas stores no row
                             for, whose observed/null ratio is 0 and which the two
                             CELL tokens below therefore cannot report; 129 at
                             n = 31),
                             EXCHANGEABLE_NULL_TV_MAX_OVER_LAYERS (total-
                             variation distance of the residual-digit joint
                             `rid_mass[k]` from the multivariate-hypergeometric
                             law of a uniformly random arrangement of the b0
                             multiset),
                             EXCHANGEABLE_NULL_TV_MAX_OVER_LAYERS_EXACT (added
                             2026-11-14, Q-1134: the same maximum as an exact
                             reduced fraction p/q. TR-12 12.6 quotes it; the
                             4-dp token above cannot show it),
                             EXCHANGEABLE_NULL_TV_BY_LAYER,
                             EXCHANGEABLE_NULL_OMITTED_MASS_MAX_OVER_LAYERS,
                             EXCHANGEABLE_NULL_OMITTED_MASS_BY_LAYER (the null's
                             mass on support cells the atlas omits, added into
                             the TV above),
                             CONTROL_WRONG_NULL_PRODUCT_FORM_TV_MAX (the same
                             distance from a deliberately wrong null, the product
                             of the joint's own digit marginals),
                             CONTROL_WRONG_NULL_OMITTED_MASS_MAX_OVER_LAYERS,
                             CONTROL_WRONG_NULL_MASS_OFF_BUDGET_HYPERPLANE_MAX_OVER_LAYERS
                             (added 2026-09-22: the product null's mass OFF the
                             sum(c)=k hyperplane. Every observed cell lies ON it,
                             so this equals CONTROL_WRONG_NULL_PRODUCT_FORM_TV_MAX
                             to 4 dp -- the wrong-null control mostly measures
                             that a product form ignores the budget identity, NOT
                             dependence among the digits given it. Print both
                             before reading the ratio as a discrimination claim),
                             CONTROL_WRONG_NULL_TV_OVER_EXCHANGEABLE_TV (their
                             ratio -- a reading, not a gate: ~20 at n = 31, just
                             ABOVE 1 at n = 9. Corrected 2026-09-22 (CX-60) from
                             "~10 at n = 31, below 1 at n = 9": the TV sum
                             omitted the null's mass on cells the atlas does not
                             store, which halved both controls. n=31 19.97,
                             n=9 1.03 -- the n=9 side FLIPS above 1),
                             EXCHANGEABLE_NULL_MOST_SUPPRESSED_CELL,
                             EXCHANGEABLE_NULL_MOST_ENHANCED_CELL (the cells with
                             the smallest and largest observed/null mass ratio --
                             ranging over cells WITH OBSERVED MASS only);
                             REF_WALK_SOURCE (`kw_src`: `KW` at n = 31),
                             REF_WALK_CLASSES_ARE_ADMISSIBLE,
                             REF_WALK_CLASS_MULTISET_EQ_B0,
                             REF_WALK_RID_RANK_BY_LAYER_1_IS_MODAL,
                             RID_CELLS_BY_LAYER,
                             REF_WALK_TRANSITIONS_MATCH_KW_CLS (the walk's
                             transitions are rebuilt from `kw_exit` and the pair
                             table: exit of the previous pair, pair-mate of the
                             placed exit), REF_WALK_IS_KING_WEN (n = 31 only);
                             KERNEL_EVERY_LAYER_SUMS_TO_N,
                             KERNEL_CLASS_MARGINALS_EQ_BY_CLASS_EVERY_LAYER (the
                             kernel re-summed by popcount(a XOR b) reproduces
                             by_class -- a +1/-1 edit inside one layer keeps the
                             layer sum at N and only this sees it),
                             KERNEL_TV_ADJACENT_LAYERS_K1_TO_KNM1,
                             KERNEL_TV_ADJACENT_LAYERS_K1_TO_KNM1_FULL (added
                             2026-09-22: the SAME vector at 10 decimals. At the
                             4-dp precision of the token above, 0.00099 and
                             0.0010 are INDISTINGUISHABLE, so four layers could
                             not be told apart and TR-12 12.4's published
                             figures -- 0.004979, 0.001105, 0.001007, 0.001025,
                             0.000290 and 0.0009874424 -- had been settled by a
                             PRIVATE recomputation. That made them the one
                             exception to 12's promise that a single public
                             command reproduces every figure. Use this token to
                             reproduce them),
                             KERNEL_INTERIOR_WINDOW (layers 6..n-8, n >= 14),
                             KERNEL_TV_ADJACENT_MAX_INTERIOR,
                             REF_WALK_KERNEL_CELLS_ALL_NONZERO,
                             REF_WALK_KERNEL_LOG2_SCORE (sum over layers of
                             log2 of the walk's kernel cell / N),
                             KERNEL_POPULATION_MEAN_LOG2_SCORE (minus the sum of
                             the per-layer kernel entropies -- the same score
                             averaged over all walks),
                             REF_WALK_KERNEL_SCORE_MINUS_POPULATION_MEAN_BITS,
                             KERNEL_SCORE_INDEPENDENT_STEP_SD_BITS (added
                             2026-09-22: the score's SD WERE the 31 per-step terms
                             independent -- 1.943 bits at n = 31. They are NOT
                             independent; this is the scale the marginals fix, not
                             the true dispersion),
                             KERNEL_SCORE_SD_UPPER_BOUND_ANY_DEPENDENCE_BITS (a
                             Minkowski bound -- rigorous under ANY dependence,
                             10.794 bits at n = 31),
                             KERNEL_SCORE_PER_STEP_SD_MIN_MAX_BITS,
                             REF_WALK_KERNEL_SCORE_DEVIATION_OVER_INDEPENDENT_STEP_SD
                             (the deviation in units of the independent-step SD,
                             -0.053 at n = 31. NO GATE on any of these four: every
                             gate over them is a theorem and cannot fail, which is
                             the KCR1-7 defect class itself),
                             STEP_XOR_DISTINCT_VALUES,
                             STEP_XOR_TOTAL_EQ_N_TIMES_N_TOTAL,
                             STEP_XOR_POPCOUNT1_SHARE_MIN_MAX,
                             STEP_XOR_POPCOUNT2_SHARE_MIN_MAX,
                             STEP_XOR_POPCOUNT3_SHARE_MIN_MAX,
                             STEP_XOR_POPCOUNT4_SHARE_MIN_MAX,
                             STEP_XOR_POPCOUNT6_SHARE_MIN_MAX;
                             PAIR_UNIVERSE_SIZE, PAIR_UNIVERSE_SIZE_EQ_N,
                             MARGINAL_RAW_ROW_SUMS_EQ_N_EVERY_LAYER (re-summed
                             here; a row summing to 2N scored PASS before the
                             2026-09-21 review),
                             KERNEL_ENTRY_PAIR_MARGINALS_EQ_MARGINAL_RAW_EVERY_LAYER
                             (the kernel re-summed by the entry hexagram's pair
                             reproduces marginal_raw cell for cell),
                             KERNEL_ROW_SUMS_EQ_PREVIOUS_LAYER_EXIT_SUMS_EVERY_LAYER
                             (Q-734, 2026-09-24: layer k's kernel row sums
                             re-summed against layer k-1's exit sums, cell for
                             cell. Until then the atlas's own
                             `kernel_cross_layer_eq` tail check was trusted, and
                             a 48-unit partner flip at layers n-1 and n-2 that
                             kept every class column and every divisibility
                             scored PASS on a corrupted n = 31 atlas),
                             KERNEL_MASS_ONLY_AT_POSSIBLE_CELLS_EVERY_LAYER
                             (Q-755, 2026-09-25: the producer's own check that
                             no kernel cell carries mass at an impossible
                             transition, re-derived: the class of x XOR y is
                             admissible, the entry's pair is in the universe,
                             and after layer 0 the exit belongs to a DIFFERENT
                             pair of the universe. The producer's layer-0 clause,
                             exit = the anchor 0, is the V5 gate below and is not
                             repeated here. Mass on the cells from x to its own
                             pair-mate at a layer after 0, traded against
                             present cells so that every row, column and class
                             sum and G48 invariance hold, scored PASS before
                             this gate, and only this gate sees it),
                             PAIR_UNIVERSE_IS_G48_CLOSED,
                             KERNEL_G48_INVARIANT_EVERY_LAYER,
                             KERNEL_ENTRY_COLUMN_TOTALS_REV_SYMMETRIC,
                             MARGINAL_RAW_COLUMN_SUMS_EQ_N_EVERY_PAIR,
                             DIGITS_WEIGHTED_SUM_EQ_CLASS_PREFIX_EVERY_LAYER,
                             RID_MASS_DIGIT_MARGINALS_EQ_DIGITS_EVERY_LAYER
                             (Q-738, 2026-09-24: the atlas's remaining tail
                             checks -- `kernel_g_invariance`,
                             `kernel_rev_column_eq`, `vertical_raw_eq_N` and
                             `digit_cross_table_eq_cls_prefix` -- re-derived
                             from the tables instead of trusted as booleans.
                             Each is a theorem of the raw census. Every G48
                             element maps complete walks to complete walks layer
                             by layer, so M_k[(g x, g y)] = M_k[(x, y)] once the
                             pair universe is a union of G48 orbits (gated
                             first); rev is in G48, so the kernel's entry-column
                             totals are rev-symmetric; every walk places each
                             free pair exactly once, so each pair's
                             `marginal_raw` column sums to N; and `digits` is the
                             class-count census of the prefixes, so its
                             j-weighted sums are the by_class prefix sums and it
                             is `rid_mass`'s digit marginal. An atlas without
                             `digits` is refused like any other missing table),
                             PAIRS_NEVER_FIRST, PAIRS_NEVER_FIRST_HEX_POPCOUNTS,
                             PAIRS_NEVER_FIRST_ARE_EXACTLY_THE_POPCOUNT5_PAIRS,
                             PAIRS_ADMISSIBLE_LAST_COUNT,
                             MARGINAL_RAW_NONZERO_CELL_MIN_MAX (all layers; its
                             extremes are the two end slots),
                             MARGINAL_RAW_NONZERO_CELL_MIN_MAX_INTERIOR (layers
                             1..n-2),
                             POSITIONAL_TV_FROM_UNIFORM_MAX_INTERIOR,
                             KW_PAIR_SHARE_AT_OWN_SLOT_MIN_MAX_INTERIOR (n = 31
                             only); the V5 `(d, w)` factorisation block — gates
                             V5_CROSSTAB_W_IN_C1_CLASSES_AND_MARGINALISES_TO_BY_CLASS_EVERY_LAYER,
                             V5_K0_EXIT_IS_ANCHOR_HEXAGRAM_EVERY_KEY, then
                             V5_K0_ADMISSIBLE_DW_CELLS,
                             V5_FACTORISATION_MAX_DEV_ALL{,_AT},
                             V5_FACTORISATION_MAX_DEV_K0{,_AT},
                             V5_K0_MAX_DEV_CELL_JOINT_AND_PRODUCT,
                             V5_FACTORISATION_MAX_DEV_K_GE_1{,_AT},
                             V5_FACTORISATION_MAX_DEV_INTERIOR{,_AT} (max over
                             cells of |P(d,w|k) − P(d|k)P(w|k)|; layer 0 is
                             reported separately because C4 pins its exit, so
                             only 7 of 15 cells are admissible there);
                             KWRANK_BINS_SUM_TO_CLASS_MASS_EVERY_LAYER,
                             REF_WALK_CELL_PERCENTILE_BY_LAYER_MASS_WEIGHTED_LT
                             (`lt/(lt+eq+gt)` from the L6a `kwrank` bins: the
                             walk-mass share of same-class transitions at that
                             layer lighter than the walk's own),
                             REF_WALK_CELL_PERCENTILE_MEAN_OVER_N_STEPS,
                             REF_WALK_CELL_PERCENTILE_STEPS_BELOW_0_25,
                             CELL_PERCENTILE_NULL_MEAN_PER_STEP (a statement,
                             not a measurement: 0.5 less half the tie mass);
                             OUTDEG_WALK_MASS_EVERY_LAYER_SUMS_TO_N,
                             LIVE_BRANCHING_ENTRY_WEIGHTED_BY_LAYER,
                             LIVE_BRANCHING_WALKMASS_WEIGHTED_BY_LAYER,
                             HIST_WALK_MASS_EVERY_LAYER_SUMS_TO_N,
                             HALF_MASS_TRANSITION_SHARE_UPPER_BOUND_BY_LAYER,
                             LAYERS_WHERE_ONE_MASK_IS_MAX_WITNESS_FOR_ALL_5_CLASSES;
                             ATLAS_PROBE_FAILS, ATLAS_PROBE. Gated by
                             tests.py `TestAtlasProbe`: a real n=9 atlas passes,
                             a perturbed class mass turns it red (rc 1), a
                             quotient-only atlas is refused (rc 2), and -- from
                             the 2026-09-21 review -- a broken by_class row sum
                             and a broken marginal_raw row sum each turn their
                             OWN gate red while every older gate stays green,
                             so the new gates are proven load-bearing. Since
                             Q-734 (2026-09-24) the class also probes the
                             published n = 31 atlas itself (digest checked against
                             TR-12 first; it must print ATLAS_PROBE=PASS), and
                             three kernel-consistent n = 9 mutants turn only
                             gates added since Q-734 red. Since Q-738 three more
                             n = 9 mutants do the same: a class-preserving 2x2
                             kernel rectangle (only the G48 gate sees it), an
                             interior 16-unit V1 move (only the G48, rev-column
                             and V1 column-sum gates see it) and a one-unit
                             `digits` move (only the two digit gates see it).
                             What the probe still cannot see, stated (Q-738,
                             2026-09-24): the published V1 field and every class
                             figure are checked exactly; the rectangle and the
                             16-unit move above are caught by theorem gates. The
                             kernel is checked up to a residual lattice of
                             perturbations that are G48-invariant at every layer
                             and keep every exit-row, entry-column and class
                             marginal of every layer. Its rank is 3788 on the
                             published n = 31 atlas (0 at layer 0, 112 at
                             layer 1, 129 at each of layers 2..29, 64 at layer
                             30) and 11 on the n = 9 atlas tests.py builds;
                             `python3 solve.py --atlas-residual-rank
                             runs/20260906_kc_ladders_n31/atlas_n31.json`
                             reproduces the first (see that flag below; first
                             measured privately by Fable T, 2026-09-24). A
                             rectangle trade summed over its 48 G48
                             images is an explicit member at both n; tests.py
                             carries it as a mutant every gate must pass and on
                             which KERNEL_SCORE_INDEPENDENT_STEP_SD_BITS must
                             move. No table in the atlas can see that lattice:
                             each is either a marginal of the kernel, which the
                             lattice fixes, or a census of prefix states that the
                             probe can tie to the kernel only through those
                             marginals. Seeing it needs the ladder. So no
                             marginal figure in TR-12 §12 can feel it, while the
                             kernel-score tokens, which read kernel cells one by
                             one, can. The mod-16 gate stays as a labelled extra
                             (EMPIRICAL until 2026-11-13). The dead/live split
                             inside `counts` is checked for additivity against
                             `fmass` and, since 2026-09-29, tied per layer to the
                             out-degree census `outdeg` (PROBE_DEAD_OUTDEG_TIE: the
                             c = 0 column's count and f-mass must equal the
                             dead-end fields, and its walk mass must be 0), so
                             DOOMED_FRACTION_OF_T_ROOT rests on two shipped tables
                             agreeing. ⚠ CORRECTED 2026-09-29 (Codex KCV R9, CX-241):
                             this said no other table carried the split; the
                             `outdeg` table does; and a
                             PASS is an internal-consistency verdict, never a
                             statement that the figures match §12 -- match each
                             figure with `grep -Fqx` (-F required; see the
                             bracket-token note above).
--atlas-residual-rank ATLAS_JSON
                             Q-755 (added 2026-09-25). The exact rank of the
                             kernel perturbations `--atlas-probe` cannot see,
                             from the atlas alone. Per layer: one unknown per
                             G48 orbit of the kernel cells that carry mass (so
                             the perturbation stays on the atlas's support and
                             is G48-invariant by construction), one linear
                             constraint per exit row, per entry column and per
                             distance class (keeping those sums keeps the
                             cross-layer identity, `marginal_raw` and
                             `by_class`); the layer's rank is the number of
                             orbits minus the rank of that constraint matrix,
                             and the total is the sum over layers. Integers
                             only (fraction-free elimination, every division
                             checked exact; the null vectors by exact rational
                             back-substitution), with a certificate each way:
                             the pivot minor is non-zero modulo a prime
                             (rank >= r), and one integer null vector per free
                             column, independent by construction, is multiplied
                             back against every row of the original matrix
                             (rank <= r). Tokens, in print order:
                             ATLAS_RESIDUAL_N,
                             ATLAS_RESIDUAL_SUPPORT_CELLS_BY_LAYER,
                             ATLAS_RESIDUAL_SUPPORT_IS_G48_CLOSED_EVERY_LAYER
                             (the premise: the support is a union of G48
                             orbits), ATLAS_RESIDUAL_G48_ORBITS_BY_LAYER,
                             ATLAS_RESIDUAL_CONSTRAINT_RANK_BY_LAYER,
                             ATLAS_RESIDUAL_RANK_MINOR_CERT_EVERY_LAYER,
                             ATLAS_RESIDUAL_RANK_NULL_VECTOR_CERT_EVERY_LAYER,
                             ATLAS_RESIDUAL_RANK_BY_LAYER, ATLAS_RESIDUAL_RANK,
                             ATLAS_RESIDUAL_RANK_VERDICT. Exit status: 0 on
                             `ATLAS_RESIDUAL_RANK_VERDICT=PASS`, 1 on FAIL (the
                             premise or a certificate failed; the rank is still
                             printed), 2 on `ERROR:<reason>` (unreadable or
                             malformed atlas, or one `atlas_load` refuses: since Q-1000 (2026-10-15) the atlas is loaded through it first, so a t-identity gate that did not run is `ERROR:t-identity-not-run` unless `--atlas-allow-t-not-run`, which loads it with the loader's WARNING). Measured 2026-09-25: on
                             runs/20260906_kc_ladders_n31/atlas_n31.json it
                             prints `ATLAS_RESIDUAL_RANK=3788` and
                             `ATLAS_RESIDUAL_RANK_BY_LAYER=0,112,129,...,129,64`
                             (28 layers at 129) in about 3 s; on the n = 9 atlas
                             `ATLAS_RESIDUAL_RANK=11`, by layer
                             `0,1,2,2,2,2,1,1,0`. Gated by tests.py
                             `TestAtlasResidualRank`: both exact values, a
                             mutant with one G48 orbit removed from one layer
                             that moves the rank to 10 (and one that keeps it at
                             11, so the figure is not a count of orbits), a
                             support that is not a union of orbits (rc 1), the
                             two ERROR paths (rc 2), the certified rank against
                             an independent rational rank, and the
                             impossible-cell mutant above.
--xa-nodes-per-sec F         XA-c/d: measured DFS throughput anchor.
--xa-usd-per-hour F          XA-c/d: worker price anchor.
--xa-budget-usd F            XA-c/d: the ceiling the EXHAUSTIBLE/INFEASIBLE call
                             is made against.
--xa-budget-hours F          XA-c/d: a wall-clock ceiling in hours at the
                             --xa-nodes-per-sec rate, in place of
                             --xa-usd-per-hour and --xa-budget-usd: the call is
                             made in time units and xa_verdict.md prints no $
                             column. Giving it together with either $ anchor is
                             an error (two ceilings for one call). Added
                             2026-10-11 (Q-433, operator decision D2(a) of
                             2026-09-30: a one-sided call stated in node-count or
                             time units, no money).
--xa-node-mapping-cert P     XA-c/d: path to a W0-D t-unit -> SOLVE_NODE_LIMIT
                             mapping certificate. WITHOUT A USABLE ONE THE
                             PRICING PATH REFUSES with
                             TR12_XA_CD=PENDING:W0-D-node-mapping and emits no
                             EXHAUSTIBLE/INFEASIBLE row. A t-unit is one valid
                             oriented SUPER prefix; SOLVE_NODE_LIMIT counts
                             production-DFS nodes, and `solve --kc-t-cert` does
                             not certify the map between them (its own JSON:
                             solve_node_limit_mapping: NOT CLAIMED HERE); it is
                             refused by its type. The runbook's EXACT producer
                             (W0-D, reduced-n production DFS) does not exist
                             (Q-433, operator-gated). The one producer in the
                             repository is --xa-w0d-lb-cert (below): a
                             LOWER-BOUND certificate for the full-31 space
                             only. Without a certificate every real run reads
                             PENDING.
                             The certificate is a fixed JSON schema (Q-772,
                             2026-09-24), read at the TOP LEVEL only:
                             "type": "roae-w0d-node-mapping-certificate",
                             "version": 1, "mapping": {"kind": "exact" |
                             "upper-bound" | "lower-bound", "nodes_per_t_unit":
                             "p/q" (an exact rational STRING, p, q >= 1; a JSON
                             number is refused), "residual": <int, 0 when
                             exact>, "formula": <text>, "law": <text>},
                             "measured": {...}, "provenance": {"engine_git":
                             <text>, ...}. Anything else -- including the
                             legacy key solve_node_limit_mapping, however
                             worded -- is refused with a reason, never an
                             exception. The factor F is USED: each row prices
                             t-units x F production-DFS nodes, and
                             xa_verdict.md echoes the certificate path, sha256,
                             kind, F, residual, formula, law, measured.n,
                             measured.verdict_line and provenance.engine_git
                             beside the priced table. kind limits the call:
                             exact -> EXHAUSTIBLE/INFEASIBLE and
                             TR12_XA_CD=PASS (UNDECIDED:hedge for a row inside
                             the hedge band, and TR12_XA_CD=UNDECIDED:hedge when
                             that row is the argmin); upper-bound -> EXHAUSTIBLE or
                             UNDECIDED:upper-bound (never INFEASIBLE);
                             lower-bound -> INFEASIBLE or UNDECIDED:lower-bound
                             (never EXHAUSTIBLE); a bound's token is
                             TR12_XA_CD=ONE-SIDED:<kind>, never PASS.
--xa-w0d-lb-cert OUT [ATLAS] XA-c/d: write the W0-D LOWER-BOUND node-mapping
                             certificate (kind lower-bound, nodes_per_t_unit
                             "1/1", scope n=31 only) to OUT. Claim: for every
                             first-level branch b of the full-31 production
                             space, the exhaustive SOLVE_NODE_LIMIT counter
                             total over b's sub-branches (normal mode,
                             SOLVE_DEPTH 2 or 3) is >= t(b). Basis: C3 is a
                             leaf filter in solve.c's production DFS, not a
                             prune, and its combined 63-transition C5 budget is
                             weaker than the t-ladder's boundary cap, so every
                             t-unit prefix is a production node (K within P);
                             the only t-units the counter skips are the
                             sub-branch trunk (T(b) <= 56), and the producer
                             enumerates, EXACTLY and with no sampling, at least
                             T(b) counted P-not-K prefixes per branch (found at
                             depth 5), so no additive term is needed. Tokens:
                             W0D_LB_B0, W0D_LB_BRANCHES,
                             W0D_LB_K_PREFIXES_DEPTH_1_2_3,
                             W0D_LB_P_PREFIXES_DEPTH_1_2_3 (56,3030,158364 =
                             the normal-mode partition),
                             W0D_LB_K_SUBSET_P_VIOLATIONS,
                             W0D_LB_BRANCHES_X_GE_T_SOLVE_DEPTH_2|3,
                             W0D_LB_X_SEARCH_DEPTH_MAX, and with ATLAS (must be
                             n=31; anything else is ERROR before enumerating; then loaded through `atlas_load`, so a t-identity gate that did not run is `ERROR:atlas-t-identity-not-run` unless `--atlas-allow-t-not-run` and any other refusal is `ERROR:atlas-malformed:<type>`, both before enumerating and with no certificate written — Q-1006, CX-36Y-A, 2026-11-07; until then a t-identity-not-run atlas printed PASS and the certificate was written)
                             W0D_LB_ATLAS_FMASS_1_2_3_EQ_K and
                             W0D_LB_ATLAS_BRANCH_SET_EQ, then (PASS only) W0D_LB_CERT_PATH. Verdict
                             XA_W0D_LB_CERT=PASS|FAIL:<why>|ERROR:<why>, exit
                             0/1/2; OUT is written only on PASS. It says
                             NOTHING about a reduced-n atlas. ⚠ Corrected
                             2026-10-11: this read "the consumer does not check
                             scope, so do not pass it with an n<31 atlas"; it
                             does (Q-841 S5), as the end of this entry says. JSON beyond the Q-768 schema: "scope"
                             {"n": 31, "space", "enumerator", "excluded"};
                             "measured" {"n": [31], "per_n": [{"n", "B0"
                             ("d1:2,..."), "K_prefixes_depth_1_2_3",
                             "P_prefixes_depth_1_2_3", "K_subset_P_violations",
                             "atlas_sha256" (null without ATLAS), "branches":
                             [{"pair", "orient", "entry", "exit", "k2", "p2",
                             "k3", "p3", "T_d2", "T_d3", "X_found",
                             "X_search_depth"}]}], "method", "verdict_line"};
                             "provenance" {"engine_git", "engine_source_sha"
                             (sha256 of solve.c), "producer_source_sha" (of
                             solve.py), "host_fingerprint", "produced"}. The XA
                             consumer refuses a certificate whose "scope.n"
                             differs from the atlas's n. Evidence and method:
                             reports/evidence/w0d_lower_bound/README.md.
--xa-hedge F                 XA-c/d: throughput hedge for scale (default 2.0), a
                             BAND on the rate: the true rate is taken to lie in
                             [nodes/sec / hedge, nodes/sec x hedge] (each divided
                             by the work factor). A row reads EXHAUSTIBLE only if
                             its cost at the slow end fits the ceiling,
                             INFEASIBLE only if its cost at the fast end exceeds
                             it, and UNDECIDED:hedge between; a hedge below 1 is
                             an error. ⚠ Corrected 2026-10-11 (Q-433): until then
                             the hedge only divided the rate, which doubled every
                             cost at the default -- cautious for EXHAUSTIBLE and
                             the unsound direction for INFEASIBLE, the only call
                             a lower-bound certificate can print.
--xa-work-factor F           XA-c/d: engine work factor to divide the rate by
                             (default 1.0 = none).
--xa-anchor-note TEXT        XA-c/d: provenance string echoed into xa_verdict.md.
```

### What it writes

| File | Feeds | Content |
|---|---|---|
| `<out>/scan/v1_field.tsv` | **V1**, Q6 | `k slot pair mass p kw` — the positional-marginal field, RAW frame (requires an atlas built with `--kc-raw`; a quotient-only atlas is refused, not plotted). |
| `<out>/scan/v2_river.tsv` | **V2** | `k d mass p kw_d` — per-layer boundary-distance class mass. |
| `<out>/scan/v2_branches.tsv` | **V2** panel (b) | `branch pair entry exit d solutions share prefixes_t_units t_source kw`. |
| `<out>/scan/v5_grammar.tsv` | **V5** | `k d w mass p_cond kw_d kw_w` — the (distance × within-pair) cross-tab, `31 × 5 × 3 = 465` rows at full-31. ⚠ **Updated 2026-09-23:** this read "`w = -1` where the … cross-tab is not emitted by the scan". The cross-tab needs **no** scan-side emission: it is a consumer-side derivation over `layers[].kernel`, which already ships (`d = popcount(a ^ b)` and `w = popcount(b ^ partner(b))` are both functions of the `m<a>_<b>` key alone), and the category `w` was **pinned by operator ruling** to the within-pair Hamming distance per `viz/viz_kc_grammar.md`. `w = -1` now means only that the atlas carries **no kernel** to refine by (a quotient-only scan above n = 13, which the loader itself refuses on its `not-emitted` gates, so the CLI does not reach this form there; CX-35V-J); the full 5 × 3 product is emitted including zero cells, because the figure's row axis is the class set and a hole would fail the renderer's grid check. |
| `<out>/scan/q6_layer_mass.tsv` | **Q6** | `k slot d mass p is_argmax is_argmin_nonzero`. |
| `<out>/scan/q6_layer_extremes.tsv` | **Q6** | per-layer argmax / argmin-nonzero, their ratio, and King Wen's own class `kw_d`, its class mass `kw_class_mass`, `kw_p = m_k(d_KW)/N` and `kw_class_pct = Σ_{d: m_k(d) ≤ m_k(d_KW)} m_k(d)/N` (−1 below n=31, where KW is absent). ⚠ **Corrected 2026-09-05 (Q-394 item 3 / Codex A09 f3):** until then the last two columns were `kw_mass_below` / `kw_pct`, read from the `--kc-trace` `mass_below` column — an O3 rank-block contribution, not a percentile numerator (n=9 k=1: 2720 beside a `g_parent` of 2368), and identically 0 for KW at full-31 under KW-derived labels. The KW columns no longer read `--atlas-q3-trace`. The shell leg `scripts/tr12_repro.sh` row `c_q6` computes the same two statistics for the battery's anchor walk (`anchor_p`, `anchor_class_pct`), so the two implementations are comparable at n=31. Since 2026-09-26 (Q-615) row `c_xcheck` does compare them: where this table has `kw_d >= 0`, the shell anchor's class and class mass must equal `kw_d` and `kw_class_mass` as strings. |
| `<out>/q3_profile_kw.tsv` (King Wen's walk at n = 31) or `<out>/q3_profile.tsv` (everything else) | **Q3**, **V4**, EW-1 | `step pair entry exit orient alts mass_below f g g_parent p_num p_den p bits`, plus `dclass g_alt_min g_alt_max choice_rank` when the source was `--kc-profile --kc-tsv` (those four are V4's optional alternatives band). `mass_below` is an O3-rank quantity: it reads `-1`, not a guess, when the source was `--kc-profile`. The table is named `q3_profile_kw.tsv` only when the trace is King Wen's walk at n = 31, and `q3_profile.tsv` otherwise: every n ≠ 31, **and** an n = 31 trace that is not King Wen's (`TR12_Q3_KW=NOT-KW`). ⚠ *Corrected 2026-09-24 (Q-776): the file column read "`<out>/q3_profile_kw.tsv` (`q3_profile.tsv` at n ≠ 31)", which left out the n = 31 NOT-KW case.* Each write first **removes the other name**, the other name's `.provenance.txt` sidecar and this name's own old sidecar (Q-766), so a reused `--atlas-out` never holds both. The sidecar `<table>.provenance.txt` (`q3_table=`, `q3_is_king_wen=`, `q3_reason=`, `atlas_n=`, `atlas_N_total=`, `atlas_space=`, `atlas_pl_hash=`, and since 2026-09-28 `q3_table_sha256=`, the sha256 of the table's bytes) is written whenever an atlas was loaded. `viz/report_figures.py` `tr12_figures` chooses V4's table **by the sidecar, not by which name exists** (`_tr12_q3_table`): it takes `q3_profile_kw.tsv` only when that table's own sidecar reads `q3_is_king_wen=PASS` and `q3_table=q3_profile_kw.tsv` and its `q3_table_sha256=` equals the table's sha256 (lane VR4, 2026-09-28: a PASS without that digest, or with another one, is refused; a plain table's sidecar digest, when present, must match too), and it refuses to draw V4 when both names are present, when the KW table's sidecar contradicts it, or when the KW table has no sidecar while `q3_profile.tsv.provenance.txt` sits beside it (a leftover of an earlier run). ⚠ *Corrected 2026-09-25 (Q-776): this listed the first two refusals only.* One exception: a directory with no sidecar for either name, such as the committed `reports/tr12/` tree, has its KW table taken as written. |
| `<out>/q10_orbit_census.tsv` | **Q10(a)**, XA-24 | `scope k flow flow_div_24 mod24_ok`. ⚠ *(corrected 2026-09-26: the fourth column was headed `orbits`; it is `flow // 24`, which is not the orbit count of the 48-element symmetry group (whose sequence orbits have size 48, TR-11 §2), and the header named no group. Relabelled in the emitter, its reader and the tracked `reports/tr12/q10_orbit_census.tsv`.)* |
| `<out>/xa_branches.tsv` | **XA-a/b** | the branch table plus the `walks` column. |
| `<out>/xa_verdict.md` | **XA-c/d**, XA-24 | the gate table, the branch extremes, and the exhaustibility call. |
| `<out>/VERDICTS.txt` | the harness | one `KEY=value` line per row; an existing key is replaced, not duplicated. |

### `--kc-class-swap-detect` — the whole-row class-mass detector

Folded into `solve.py` on 2026-09-11 from a standalone script under `scripts/`, which was removed
in the same commit along with CLAUDE.md's approved-separates exception for it. **The path is
deliberately not cited here**: a backticked path that resolves nowhere is a dangling reference, and
`doc_gates.sh` correctly refused an earlier draft of this section for exactly that.

```
solve.py --kc-class-swap-detect --atlas ATLAS.json [--alpha A] [--exact]
                                [--show K] [--json OUT] [--atlas-allow-t-not-run] SAMPLE [SAMPLE ...]
```

🔴 **Its argv is split off BEFORE `argparse` runs, deliberately.** The detector takes `--atlas`, and
this module defines twelve `--atlas-*` flags (nine at the fold); argparse **abbreviation matching** makes a bare
`--atlas` ambiguous against all of them, and `nargs=REMAINDER` does not prevent it. Measured during the
fold: the first wiring produced `error: ambiguous option: --atlas could match --atlas-queries, ...`
— a detector unreachable through its own documented interface. `tests.py` pins the intercept.

| flag | meaning |
|---|---|
| `--atlas ATLAS.json` | the atlas under test; its `by_class` table is the reference distribution. Since 2026-11-07 (Q-1006, CX-36Y-A) it is loaded through `atlas_load`, so every refusal of the consumer applies (`ERROR`, rc 2, with the loader's reason), and an atlas whose t-identity gate did not run is refused unless `--atlas-allow-t-not-run` is also given, which loads it with the loader's WARNING. Until then it was read with a bare `json.load` and checked no gate |
| `--alpha A` | simultaneous error probability for the Hoeffding bound (default 0.001, i.e. 99.9 % simultaneous confidence); must lie in (0, 1). ⚠ *Corrected 2026-10-02 (Q-410, batch 32): this read "simultaneous confidence level (default 0.001 …)"; `A` is the error probability, as `solve.py`'s own help says, and the confidence is 1 − `A`.* |
| `--exact` | the SAMPLE is a complete `--kc-enum` enumeration, not a draw; compares cell-for-cell |
| `--show K` | print the K worst cells |
| `--json OUT` | write the full result as JSON |
| `SAMPLE …` | one or more raw walk-uniform `--kc-sample DIR M SEED` files (the Q4AC draw the driver retains with `--keep`), pooled |

**Verdict token:** `KC_CLASS_SWAP_DETECT=CLEAN | SUSPECT | ERROR`, a whole line, matched with
`grep -Fqx`. `ERROR` is the could-not-measure value and is **never** agreement. Exit codes 0/1/2
mirror it but never carry it alone.

**`--json` keys:** `token`, `verdict`, `n`, `mode`, `draws`, `N_total`, `cells`, `statistic`, `eps`, `alpha`,
`atlas`, `samples`, `offenders`, `limits`, `power`. `statistic` is `max_abs_diff` in sample mode and
`differing_cells` under `--exact`; `eps` is the simultaneous Hoeffding bound at `alpha` — the
resolution floor, about **±0.0025 of total mass at the production M=10⁶** over 155 cells.

⚠ **MEASURED POWER — do not read a `CLEAN` verdict as "no swap".** Swapping every layer pair of the
real n=13 atlas against a real 10⁶ draw detected **23 of 78 — exactly those involving layer 0 or
layer 1 — and missed all 55 among interior layers 2..12**, whose rows differ by at most 0.0017549 of
total mass. At n=9, 35 of 35 were detected, which is what a universe with no deep interior looks
like. The `limits` and `power` paragraphs travel with **every** verdict, including clean ones, so
the caveat cannot be separated from the number. See `QUERY_INVENTORY.md` for why the documented
undetectability limit **stands** on measured rather than by-construction grounds.

Verdict tokens emitted: `TR12_Q3`, `TR12_Q3_KW`, `TR12_Q3_READER`, `TR12_Q6`,
`TR12_Q6_EXTREMES`, `TR12_RATIO_COLUMNS`, `TR12_V1`, `TR12_V2`, `TR12_V5`, `TR12_XA_A`, `TR12_XA_B`,
`TR12_XA_CD`, `TR12_XA_MOD24`, `TR12_Q10A`, `TR12_A2_SLOT`, `TR12_A3_EXTERNAL`,
and `TR12_A5_ORBIT_COLUMNS` and `TR12_A5_ORBIT_MEMBERSHIP` (both `SKIP:n=<n>` below full-31; 18 tokens in all) — matched with `grep -Fqx`, never by output
shape. *(`-F` added 2026-09-22, CX-62: a token is a literal string, and without
`-F` any `.` or `[` in a value is regex syntax — which silently both misses real
matches and accepts corrupted ones.)*
🔴 **Four of these were verdicts that could not fail, until 2026-09-04** (Codex
review MQ1 §2d): `TR12_Q10A` and `TR12_XA_A` were the literal string `PASS`,
`TR12_XA_B` tested only that `t_root_t_units` was PRESENT rather than that its
identity held, and `TR12_XA_MOD24` covered `N mod 24` but not the per-layer
flows — each of the four sitting beside a `xa_verdict.md` table that was free
to print `FAIL`. All four are now read off that table, so token and table
cannot disagree. Pinned by `scripts/a2_slot_verdict_gate.sh` (LEG 6). `TR12_Q3_READER` is deliberately
separate from `TR12_Q3`: the engine's trace asserts `Π p_i = 1/N` itself, and
this consumer recomputes that product independently in exact big-integer
rationals from the written TSV. The engine does not grade its own homework.

**Three of these carry QUALIFIED values, and the qualification is the point**
(added 2026-09-04): *(Noted 2026-11-23, Q-1163: the table has since grown to six rows. Three of them, `TR12_Q6`, `TR12_V5` and `TR12_V2`, carry a `PASS:<reduction>` form, which is the qualification this heading means. `TR12_Q3_KW` carries `NOT-KW` and `SKIP:n=<n>` (and `SKIP:no-trace(--atlas-q3-trace)` when no trace is given), values that are neither PASS nor FAIL. `TR12_Q6_EXTREMES` and `TR12_RATIO_COLUMNS`, added later, are plain PASS/FAIL gates. CORRECTIONS CX-37G-S.)*

| token | values | why it is not a bare `PASS` |
|---|---|---|
| `TR12_Q3_KW` | `PASS` · `NOT-KW` · `SKIP:n=<n>` | The Q3 table is written as `q3_profile_kw.tsv` **only** when the trace has been checked row-for-row against `binary_hexagrams`. Naming was previously decided by `n == 31` alone — a property of the *universe*, not of the *walk* — so any valid full-31 walk was published under King Wen's name, and `TR12_Q3_READER`'s `Π p_i = 1/N` could not tell the difference because every valid walk satisfies it. A non-King-Wen trace now writes `q3_profile.tsv`, says so on stdout, and a sidecar `<table>.provenance.txt` binds the table to the atlas's `n`, `N_total`, `space` and `pl_hash`. |
| `TR12_Q6` | `PASS:REDUCED-DISTANCE-CLASS` | The atlas carries per-layer per-**distance-class** mass, not the spec's per-`(state, choice)` extremes. |
| `TR12_Q6_EXTREMES` | `PASS` · `FAIL:<n>-bad-row(s)` | Added 2026-09-11 for reviewer R5 item 1b. `q6_layer_extremes.tsv` — the argmax/argmin/ratio columns and King Wen's `kw_class_mass`/`kw_p`/`kw_class_pct` — **had no check that runs at n=31**. The existing gate lives in the brute-force selftest, which refuses `n > 13`, and reads `B["byclass"]`, the **recount**, not the atlas — so the queued RCQ04 F1 lift ("lift the 22 no-walks gates into `atlas_queries`") **does not reach it**, before or after F1 closes. ⚠ *(2026-09-25: F1 has now landed, see "The n-independent gates run at every n" below, and this still holds: the lifted gates read the emitted tables, never a recount.)* This token is the atlas-sourced twin: it recomputes every published cell from `atlas.layers[k].by_class` in exact integer arithmetic and compares. It is n-independent, and an absent table **FAILS rather than skips** — a checker that cannot read its subject must not report agreement. ⚠ It does **not** see a whole-row class permutation; nothing atlas-sourced can. |
| `TR12_RATIO_COLUMNS` | `PASS` · `FAIL:<n>-bad-cell(s)` · `FAIL:no-cell-judged` | Added 2026-09-26 (Q-615). This is the sibling of `TR12_Q6_EXTREMES` for the other ratio columns: V1 `p`, V2 `p`, V5 `p_cond`, Q6-mass `p` and the `share` column of `v2_branches.tsv` and `xa_branches.tsv`. Until then every checker of those columns lived in the brute-force selftest, which refuses `n > 13`, so at n=31 nothing checked them. The token recomputes each cell from the atlas's integers: `marginal_raw`, `by_class`, the `(d, w)` sum of `kernel` over `flow`, and `branch_atlas[].solutions` over `N_total`. The printed mass must equal that integer, and the ratio must be its correctly rounded 17-digit form. The check uses the `TR12_Q6_EXTREMES` oracle, which shares no code with `_atlas_f`. A dropped or extra row fails, and so does an absent table. The token is written only when one of `v1`, `v2`, `v5`, `q6` or `xa` is selected. ⚠ Like its twin, it cannot see a defect in the atlas itself. |
| `TR12_V5` | `PASS` · `PASS:REDUCED-NO-CROSSTAB` | ⚠ **Updated 2026-09-23.** This row read `PASS:REDUCED-NO-CROSSTAB` unconditionally, with "the new-pair-category axis is PENDING, so every row is emitted with the honest placeholder `w = -1`". The axis has landed: the operator pinned the category as the within-pair distance `w = popcount(entry ^ exit) ∈ {2, 4, 6}` and the cross-tab derives from `layers[].kernel` with no scan-side change. The token now names the form actually written — bare `PASS` for the `(d, w)` cross-tab, `PASS:REDUCED-NO-CROSSTAB` when the atlas carries no kernel and the honest `w = -1` table is emitted instead. A verdict hardcoded to REDUCED would under-report a landed axis, the mirror of the bare `PASS` it replaced overstating a pending one. ⚠ *(Scoped 2026-10-22, CX-35V-J; Codex F12-005#13: the reduced form is not reachable through `--atlas-queries` on a real quotient-only scan, whose raw and kernel gates read `not-emitted`, which `atlas_load` refuses before V5 runs. `PASS:REDUCED-NO-CROSSTAB` is emitted only for a kernel-less atlas whose gates ran.)* |
| `TR12_V2` | `PASS:REDUCED-NO-BRANCH-CLASS-RIVER` | `viz/viz_kc_river.md` row (c), the branch-class river, is PENDING and is not a flag. |

A bare `PASS` is a claim about the **query**; these are claims about a
**reduction** of it, and the token now says which reduction. The `PASS:` prefix
is kept so a reader asking only "did anything fail?" still reads them as
non-failures. `TR12_A2_SLOT` and `TR12_A3_EXTERNAL` report `SKIP:n=<n>` below
full-31 and never `PASS` — see `--atlas-select` above.

**The n-independent gates run at every n** (RCQ04 F1, landed 2026-09-25). Until
then the 22 consumer gates that need no explicit enumeration — the float-literal
check, the V1/V2/V5/Q6 layer and row sums, V2-B0, the per-layer flows, the XA sum,
t-unit, mod-24 and mod-48 checks, V2-48, V1-16, layer 0 against the branch table,
the three Q3 legs and A-5 — ran only inside `--atlas-selftest`, which refuses
`n > 13`. At n=31 `TR12_V1`, `TR12_V2`, `TR12_V5` and `TR12_Q6` were therefore
written as `PASS` without any of them having read the numbers. They now run inside
`--atlas-queries` (`atlas_arith_gates` in `solve.py`), and `--atlas-selftest`
reports the same results under the same names. Each gate runs only on tables
this invocation wrote: under a partial `--atlas-select` a gate whose table was
not selected is reported as not run. Without `--atlas-q3-trace` the three Q3 legs
do not run, so 19 of the 22 do. A failed gate turns every verdict it vouches for
into `FAIL:arith-gate:<ids>`, for example `TR12_V1=FAIL:arith-gate:V1-row`. The
ids are listed in `_ATLAS_ARITH_IDS`. A verdict its emitter had already failed
keeps the emitter's reason. Above n = 13 every gate prints one
`[atlas-arith] <gate> PASS|FAIL|SKIP` line, then a count line, then
`ATLAS_ARITH=PASS` or `ATLAS_ARITH=FAIL`. This token is on stdout only and is
not written to the verdict file. At n ≤ 13 the pass path prints nothing,
because `--atlas-selftest` prints these gates at that size. A failure prints at
every n. On the committed n=31 atlas all 19 gates that can run without a trace
print `PASS`. With `--atlas-q3-trace reports/tr12/q3_trace_kw.txt`, the committed attested trace (2026-09-26), all 22 run and print `PASS`.

### Exit-status contract

`--atlas-queries` exits **1 if any verdict it wrote is a failure**, `2` on an
`AtlasError` (a malformed or unreadable atlas), and `0` otherwise. A verdict
is a failure iff its token is exactly `FAIL` or begins `FAIL:`; `PASS`,
`PASS:<reduction>`, `SKIP:<reason>` and `PENDING:<reason>` are **not**
promoted to failures — they are honest statements that a query did not run,
and a reduced-n battery is full of them.

🔴 **This path exited 0 unconditionally until 2026-09-04** (Codex review MQ1
§2a). `[atlas] A2 slot check: FAIL` printed the word FAIL on stdout and the
process still returned success, while `scripts/tr12_repro.sh` row `c_consumer`
grades this invocation on its **return code** and never ingests the tokens —
so the first full-31 `--regen` could have captured a genuine failure as the
expected output, after which the battery could only ever have detected drift
*away* from a wrong answer. A verdict file is a claim; an exit code is what a
shell can act on, and the two must agree. Pinned by
`scripts/a2_slot_verdict_gate.sh`.

### Precision contract

Every count in the atlas but three (`branch_atlas[].walks`, `branch_atlas[].prefixes_t_units` and `t_root_t_units`, bare JSON integers; scoped 2026-10-22, CX-35V-J) is a **decimal string** carrying up to a 192-bit
value. They are parsed with `int()` and only with `int()`; a JSON float
literal anywhere in the atlas is refused with a diagnostic rather than
rounded, and the `mass` columns are written from the exact integer. The
`p` / `p_cond` / `share` columns are correctly-rounded renderings of an
exact `Fraction` and are **display only** — never the quoted value. Since
2026-09-05 that rendering is itself gated: the n=9 brute-force legs below
re-render every derived cell from the recounted integers by integer long
division (`_atlas_ratio_text_ok`, which never calls the formatter) and
compare digit strings. Before that date the sentence above was checked by a
unit test of the formatter in isolation (`tests.py TestAtlasRatioPrecision`)
and by nothing in the battery. Since 2026-09-26 `TR12_RATIO_COLUMNS` runs the same oracle at every n against the atlas's integers (Q-615), and a negative count is refused at load with a reason naming it (Q-502; until then `"-48"` loaded and was published).

### What it will not do

- **It will not invent the XA cost anchors.** Without
  `--xa-nodes-per-sec` and a ceiling (`--xa-budget-hours`, or
  `--xa-usd-per-hour` with `--xa-budget-usd`) the
  exhaustibility section of `xa_verdict.md` reads PENDING and the token is
  `TR12_XA_CD=PENDING:xa-throughput-anchors` once a node-mapping certificate is accepted (without one it is `PENDING:W0-D-node-mapping`, which comes first; corrected 2026-10-22, CX-35V-J). The exact t-unit column
  stands on its own.
- **It will not re-derive the t-unit accounting convention.** A t-unit is
  one valid oriented prefix (the empty prefix counts; dead ends count);
  that convention is certified exhaustively at n=9 by `solve --kc-t-cert`
  (TR-12 XA(iii)) and is cited, not re-claimed, here.
- **It will not publish the mod-24 gate outside its scope.** The order-24
  action is free on solutions, so `N_total` and every per-layer flow are
  divisible by 24; per-branch and per-pair counts are **not** expected to
  be and are not gated.
- **It will not pass its own gate without a brute-force recount.**

### The n=9 gate

```bash
B=$(mktemp -d); gcc -O2 -pthread -fopenmp -o $B/solve solve.c -lm -lz
mkdir -p $B/f $B/g $B/t
$B/solve --kc-build   $B/f --f1-pairs 9
$B/solve --kc-g-build $B/g --f1-pairs 9
$B/solve --kc-t-build $B/f $B/t
$B/solve --kc-scan    $B/f $B/g $B/atlas.json --kc-tdir $B/t
$B/solve --kc-enum    $B/f | grep -v '^\[' > $B/walks.txt        # 26,112 walks
python3 solve.py --atlas-selftest $B/atlas.json --atlas-walks $B/walks.txt
# ... 33 gates (36 with --atlas-q3-trace); expect: ATLAS_CONSUMER=PASS
```

Every emitted table is re-derived from that **explicit enumeration** and
diffed against the TSV read back off disk — not against the in-memory atlas.
Adding `--atlas-fault v2-class-swap` (or any of the other ten faults) makes
the gate print `ATLAS_CONSUMER=FAIL` and exit 1.

🔴 **The class-swap fault used to be caught ONLY by the brute-force leg**, and
this paragraph said so. That was a load-bearing weakness rather than a
curiosity: brute force means explicitly enumerating every walk, which exists
at n=9 and **cannot exist at n=31**, so the one fault that moves mass between
distance classes was invisible in exactly the regime the published numbers come
from. Every V1/V2/V5/Q6 gate was HORIZONTAL — it sums one layer across classes
and compares to `N_total`, and a swap inside a layer preserves that sum.
Two VERTICAL legs (`V2-B0`, Q-314 item 3) now sum one class DOWN the layers and
catch it with no walks at all. MEASURED on the n=9 atlas: under
`--atlas-fault v2-class-swap` with no `--atlas-walks`, the two `V2-B0` legs were
the **only** failures when they were added — every pre-existing gate stays green, which is what makes
them new coverage rather than a second opinion. Since 2026-09-26 the run also counts two query verdicts as failures: `TR12_V2=FAIL:arith-gate:V2-B0-col+V2-B0-budget` (the same two legs) and `TR12_RATIO_COLUMNS=FAIL:4-bad-cell(s)` (a separate check), so it ends `19 gate(s) run, 4 failure(s)`. ⚠ *(reworded 2026-12-24, CX-37L-H: this said the two `V2-B0` legs are the only failures, and line 1386 that `ratio-zero` turns no other line red; in both runs two query verdicts are also counted as failures. [CORRECTIONS.md](CORRECTIONS.md) CX-37L-H quotes the old wording.)*

🔴 **WHAT "diffed" COVERS, EXACTLY.** This paragraph said "diffed **cell by
cell**" without qualification, and **that was false as written until
2026-09-05** (Codex review MQ1 §2c and MQ1A finding 2, adjudicated in
`CODEX_MQ1_ADJUDICATION.md` / `CODEX_MQ1A_ADJUDICATION.md`; corrected in
prose 2026-09-04, in code 2026-09-05 as Q-422). Until then the brute-force
legs compared the **exact integer** columns and only those — `mass`,
`solutions`, the per-layer `flow` — and the **derived** columns `p`,
`p_cond`, `share`, the Q6 `ratio` / `kw_p` / `kw_class_pct` and the Q3 `p`
were re-derived by nothing and compared against nothing. That was not
academic: **V1 plots `float(r["p"])`**, and a formatter returning `"0"`
zeroed every plotted probability while all 24 gates passed,
`tr12_repro.sh --n9` reported `TR12_REPRO=PASS`, and the committed golden
stayed byte-identical (measured at `76e5d680`).

What is checked **now**, by the five gates added 2026-09-05: every derived
cell in `v1_field.tsv`, `v2_river.tsv`, `v2_branches.tsv`,
`v5_grammar.tsv`, `q6_layer_mass.tsv`, `q6_layer_extremes.tsv`,
`xa_branches.tsv` (not the Q3 profile: its ratios are checked against the trace's own integers and their telescoping product, not the enumeration; scoped 2026-10-22, CX-35V-J) is re-rendered **from the recounted
integers** (numerator and denominator both taken from the enumeration, so
the wiring at each emit site is gated, not just the formatter) by integer
long division at 17 significant digits and compared as a digit string; the
Q6 `argmax`/`argmin` integers are recomputed the same way, and at reduced
n the King Wen placeholders must read `-1`. The oracle shares no code with
`_atlas_f`. `--atlas-fault ratio-zero` turns exactly those five gate lines red (four without `--atlas-q3-trace`, which the Q3 `p` gate needs) and no other gate line;
the query verdicts `TR12_Q6_EXTREMES` and `TR12_RATIO_COLUMNS` written by the same run also read `FAIL:<reason>` and are counted in the failure total; `scripts/q422_ratio_columns_gate.sh` (wired into
`scripts/tr12_repro_gate.sh`) pins that, kills six mutants including
`_atlas_f → "0"` itself, and refuses to pass against a tree without the
oracle. **Still not covered:** the `kw_p` / `kw_class_pct` recomputation
for a present King Wen walk runs only at full-31, where `--atlas-selftest`
refuses (`n > 13`) — that branch is exercised by no reduced-n leg. The
re-golding this required was additive (five `PASS` lines and the gate
count in `c_consumer.txt`; no pinned number changed), which is the case
§1's circularity concern does not cover. ⚠ *(2026-09-26, Q-615: those five gates still need the recount, so they still stop at `n > 13`. `TR12_RATIO_COLUMNS` now checks the `p`, `p_cond` and `share` cells of V1, V2, V5, Q6-mass and both branch tables at every n, against the ATLAS's integers. Row `c_xcheck` checks the shell's `anchor_p`, `anchor_class_pct` and V5 `p` against the integers beside them.)*

### Rendering the figures

`viz/report_figures.py` turns these TSVs into V1–V5
(`fig_tr12_kc_field`, `_river`, `_spectrum`, `_shells`, `_grammar`):

```bash
cd reports/figures/ && python3 ../../viz/report_figures.py /path/to/tr12
```

TSV in, figure out — no analysis logic lives in `viz/`. V1, V2, V4 and V5
are **required**: a missing or malformed TSV prints `SKIP …`/a shape refusal,
then `TR12_FIGURES=FAIL required=<list>`, and `tr12_figures` raises, so the
process exits non-zero. V3 alone is **optional** and is only reported when absent (Q-893, 2026-09-28: a V3 table that is PRESENT and refused now fails the run too, named in `TR12_FIGURES=FAIL required=…`); it may be
absent, because it does not ride the atlas: its input is the rank grid joined
to the frozen `--compute-stats` battery by `solve.py --v3-spectrum` (see the
table below and [../viz/viz_kc_spectrum.md](../viz/viz_kc_spectrum.md)), read
from `<root>/spectrum/v3_spectrum.tsv` or, failing that, `<root>/v3_spectrum.tsv`
(the committed `reports/tr12/` layout).
⚠ **[Corrected 2026-09-24** — this read "Each figure is skipped with a message
if its TSV is absent", which has been true only of V3 since the required-figure
gate (Codex KCP1 findings 6/7, 2026-09-11; `viz/report_figures.py::tr12_figures`).**]**

## ANALYSIS MODIFIERS

```
--max-nodes N      Max nodes for backtracking enumeration (default 10,000,000)
                   — applies to --enumerate, --differential, --rule7, --fingerprint
--time-limit N     Time limit in seconds for enumeration (default 60)
                   — same four analyses
--trials N         Number of random samples (default 100,000)
                   — applies to --narrow and --null-debruijn
--seed N           Random seed for reproducible Monte Carlo results
                   — applies to --narrow and --null-debruijn
--verbose          Print progress during the search (--narrow)
```

## VERIFICATION & COMPANION COMMANDS

These commands run and exit. **Most** are documented in full in
[SOLVE_C_CLI.md](SOLVE_C_CLI.md) (they are the two-language ground-truth
gates and the P2 pipeline stage entry points), but several are not — so the
authoritative home is whatever each row's **Reference** column names, not
`SOLVE_C_CLI.md` by default. `(this doc)` means the row below **is** the
primary documentation; `—` means no separate reference exists. Listed here
for discovery — follow the Reference for the full description:

| Command | One-liner | Reference |
|---|---|---|
| `--f4p-verify` | Verify the 13 pre-registered F4′ ordering-layer functionals on KW. | [SOLVE_C_CLI.md#--f4p-verify](SOLVE_C_CLI.md#--f4p-verify) |
| `--f6-verify` | Verify the 7 frozen F6 Nielsen-audit functionals ([Wu Deng](CITATIONS.md#wudeng) warp/weft + [Jing Fang](CITATIONS.md#jingfang) bagong) on KW. | [SOLVE_C_CLI.md#--f6-verify](SOLVE_C_CLI.md#--f6-verify) |
| `--dav-verify` | Verify the 9 pre-registered [Davis (2012)](CITATIONS.md#davis2012) composite candidates on KW. | [SOLVE_C_CLI.md#--dav-verify](SOLVE_C_CLI.md#--dav-verify) |
| `--dav2-verify` | Verify the 2 pre-registered [Davis (2012)](CITATIONS.md#davis2012) wave-2 candidates (`tquartet` C-D9, `xunslots` C-D10) on KW. | [SOLVE_C_CLI.md#--dav2-verify](SOLVE_C_CLI.md#--dav2-verify) |
| `--qoy-verify SRC` | Print the pre-registered Q-OY1 / Q-992 statistics (`X`, `W`, `T`, `A`, `D`, `NSAME`, the coset-consistency flag and the 32 coset ids), one `qoy …` line per ordering of `SRC` (`KW`, or a file of orderings, 64 integers per line), then `QOY_VERIFY_N=<count>`. The SPEC side of the two-language gate. | [SOLVE_C_CLI.md#--qoy-verify](SOLVE_C_CLI.md#--qoy-verify) |
| `--qoy-gate BINARY` | The two-language gate of the Q-OY1 / Q-992 pre-registration (§7.1): writes King Wen plus `--qoy-gate-n N` (default 100000) orderings drawn with the frozen gate seed, runs `BINARY --qoy-verify` on them under `timeout`, and compares its output with `--qoy-verify` byte-for-byte. King Wen's line must also equal the recorded `QOY_KW_EXPECTED`. Prints `QOY_VERIFY=PASS\|FAIL`; exit 0 on PASS, 1 on FAIL. `--qoy-gate-skip-kw` leaves out the King Wen line; the measurement used it once, for the self-test before King Wen was first evaluated. | (this doc) |
| `--c8-print FILE` | Print the 1,349 pre-registered Pilot A C8-screen member values, one `c8 …` line per C1 ordering of `FILE` (64 integers per line), then `C8_VERIFY_N=<count>`. The SPEC side of the two-language gate; the member code is the frozen reference implementation carried byte-for-byte as `C8_REFERENCE_SRC`. No King Wen source. | [SOLVE_C_CLI.md#--c8-verify](SOLVE_C_CLI.md#--c8-verify) |
| `--c8-verify BINARY` | The Pilot A two-language gate: writes `--c8-verify-n N` (default 100000) C1∩C4 orderings drawn with the frozen gate seed (never King Wen), runs `BINARY --c8-verify` on them under `timeout` and compares its output with `--c8-print` byte-for-byte, and requires `BINARY --c8-list members` / `subgroups` to hash to the frozen `MEMBER_LIST_SHA256` / `SUBGROUP_LIST_SHA256`. Prints `C8_VERIFY=PASS\|FAIL`; exit 0 on PASS, 1 on FAIL. | (this doc) |
| `--c8-kw --c8-pin TEXT` | The first evaluation of the 1,349 members on King Wen, run once by the measurement lane after the pre-registration's instrument pin is recorded; `TEXT` is that pin and is echoed as `C8_KW_PIN`. Prints `C8_KW_DATE_UTC`, one `c8_kw <member-id> <value>` line per member and `C8_KW_MEMBERS=1349`. Without a pin it evaluates nothing and exits 2 with `C8_KW_PIN=REFUSED`. | (this doc) |
| `--c8-controls` | The pre-registration's §4.4 corpus controls under its amendment 1 (A2): the 1,349 members evaluated on the Jing Fang, Mawangdui and Fu Xi orderings held in this file (`_r7_jingfang`, `_r7_mawangdui`, `_r7_fuxi`; none is a C1 ordering). A positional member (`C-D`, `P-CM`/`P-DISP`, `Y-CM`/`Y-DISP`, `T-CM`/`T-DISP`, `T-*[pure]`) is printed as `NA` when the slot or boundary set it positions does not have the cardinality every C1∩C5 leaf forces; count members are always defined. Prints one `c8_ctrl <CTRL> <member-id> <value\|NA>` line per member, `C8_CTRL_IS_C1_<CTRL>=NO`, `C8_CTRL_NA_<CTRL>` (must be 54, 54, 49), `C8_CTRL_MEMBERS=1349` and `C8_CONTROLS_NA_MAP=PASS\|FAIL`; exit 1 on FAIL. No member is evaluated on King Wen. | (this doc) |
| `--db1-verify` | Verify Drasny's "Rule of Ten" D-B1 classifier (== Table 4.1, all 64 hexagrams) and the KW conformity count (X=22) — the two-language SPEC gate for `solve.c --db1-verify`. | [SOLVE_C_CLI.md#--db1-verify](SOLVE_C_CLI.md#--db1-verify) |
| `--vdb-verify` | Verify the 8 [Van den Berghe](CITATIONS.md#vandenberghe1999) structural candidates on KW. | [SOLVE_C_CLI.md#--vdb-verify-solvepy-only](SOLVE_C_CLI.md#--vdb-verify-solvepy-only) |
| `--f5-verify` | The 11 frozen F5 orientation-layer functionals — a **`solve` C** gate; `solve.py`'s side of #11 (`f5_vdb_nuc`) is `--vdb-verify`'s `vdb_nucorient`. | [SOLVE_C_CLI.md#--f5-verify](SOLVE_C_CLI.md#--f5-verify) |
| `--books-verify` | Verify the machine-checkable structural claims from the audited books (Wu Deng via [Nielsen 2003](CITATIONS.md#nielsen2003), [Lai Zhide](CITATIONS.md#laizhide), [Goldenberg 1975](CITATIONS.md#goldenberg1975), Jing Fang, [Yu Fan](CITATIONS.md#yufan)) on KW. | [SOLVE_C_CLI.md#--books-verify-solvepy-only](SOLVE_C_CLI.md#--books-verify-solvepy-only) |
| `--symmetry-completeness` | TR-5 v2.0 completeness certificate: exhaustively verify (gates SC-1…SC-8, no sampling) that the order-48 symmetry group is complete over ALL 64! hexagram relabelings — ψ-isomorphism of the distance-5 graph to Q₆, hypercube two-common-neighbor rigidity, the explicit 46,080-element Aut(G₅), the fix-0 and partner-commuting filters, and the 1,824-sequence C2 witness family. Exit 0 iff certified. Companion SAT kernel: `sat.py --rigidity-cnf`. Sha-neutral. | [SYMMETRY_SEARCH.md §Completeness](SYMMETRY_SEARCH.md) |
| `--trigram-verify` | Two-language ground truth for [`lean/TrigramTheorems.lean`](../lean/TrigramTheorems.lean): independently re-compute every finite fact and every KW instance of its machine-checked trigram-level statements (18 claims, TG1-a … TG5-b). No `solve` C equivalent. Sha-neutral. Scope + attribution: [TRIGRAM_STRUCTURE.md](TRIGRAM_STRUCTURE.md). | [TRIGRAM_STRUCTURE.md](TRIGRAM_STRUCTURE.md) |
| `--registry-verify` | Run every `reg_*` candidate-rule ground-truth checker and assert each equals its registry KW-expected value. | [SOLVE_C_CLI.md#--registry-verify-solvepy-only](SOLVE_C_CLI.md#--registry-verify-solvepy-only) |
| `--perm-verify [SEQ]` | Two-language ground truth for the 13 FROZEN R3 permutation-cycle functionals (`perm_ncyc_bot` … `perm_desc_top`; KW = 7,33,1,1,1320,31,1,3,52,0,1,260,30) on KW — or on an explicit `"h0,...,h63"` hexagram-value sequence. **Two modes, two contracts.** *KW mode* (no argument): prints one `perm_<name>: <value> OK/FAIL` line each plus `PERM VERIFY: PASS`; exit 0 iff all 13 match, 1 otherwise. *SEQ mode* (explicit sequence): prints **15** comma-separated raw values — the 13 functionals in the order above, then the 2 template indicators, matching `solve.c`'s `SOLVE_PERM_TESTVEC` ordering — and makes **no comparison at all**: it always exits 0 (exit 1 only if SEQ is not a permutation of 0..63). SEQ mode is a raw-values twin for external cross-language diffing; **the diff is the gate, not the exit status** — do not branch automation on SEQ mode's exit code. This is the authoritative ground truth for the C `SOLVE_KNUTH_SCORE_PERM` population scorer (no `solve` C subcommand equivalent; the C side is the env-var scorer). Observable axis anchor: [Ge 2026](CITATIONS.md#ge2026). Sha-neutral. | [SOLVE_C_CLI.md#environment](SOLVE_C_CLI.md#environment) (`SOLVE_KNUTH_SCORE_PERM`) |
| `--rc4b-verify [SEQ]` | Two-language ground truth for the R13 HEC two-convention parity predicates ([Schulz 1990](CITATIONS.md#schulz1990-motifs) gender/position-parity, elaborated [Cook 2006](CITATIONS.md#cook2006)): asserts the KW anchors — 2 violations at adjacent class positions [25, 26]; R-C4-A (published ≤2 relaxation), R-C4-B (exception form: 0 violations OR 2 adjacent), R-C4-C (exactly {25,26}) and the rc3/rc3w level-3 checks all pass. With a 64-int SEQ prints `viol,vp0,vp1,rc4a,rc4b,rc4c,rc3,rc3w`. Sha-neutral. | [SOLVE_C_CLI.md#--rc4b-verify](SOLVE_C_CLI.md#--rc4b-verify) |
| `--rc1c-verify [SEQ]` | Two-language ground truth for the R6 circular anchor-adjacency predicate (R-C1c): on KW the A2 anchor pair {21, 42} gives `slot2 = 0, slot32 = 1, adjacent = 1`. With a 64-int SEQ prints `slot2,slot32,adjacent` (ordering matches `solve.c --rc1c-verify SEQ`). Sha-neutral. | [SOLVE_C_CLI.md#--rc1c-verify](SOLVE_C_CLI.md#--rc1c-verify) |
| `--r11-verify [SEQ]` | Two-language ground truth for the R11 frozen 8-axis violation bundle (g1..g6 T1 + g7, g8 T2); KW expected vector `2,2,2,0,0,0,0,0`. No-arg mode additionally prints a `violation positions` line (parity pair-slots, rhythm adjacent-pairs, gender inversion-class positions) for the three graded rules — an analysis extra beyond the C twin, which emits counts only. With a 64-int SEQ prints just the 8 values (ordering matches `solve.c --r11-verify SEQ`; this machine-output mode is the two-language gate and is unchanged). Sha-neutral. | [SOLVE_C_CLI.md#--r11-verify](SOLVE_C_CLI.md#--r11-verify) |
| `--r11-builder-verify` | R11 structural smoke-test of the M_G greedy-builder machinery (KW-path softmax numerator, P_complete simulation, synthetic draw) — **not** the four-class Bayes verdict. `solve.py`-only (no `solve` C equivalent). Sha-neutral. | (this doc) |
| `--h2-verify DUMPFILE [N]` | H2 near-precursor instrument (a **private hypothesis** classified SEMI-FITTED — this command verifies the instrument, it promotes nothing): independently recompute `N` (default 2) randomly-selected GS leaves from a `solve.c` `SOLVE_KNUTH_H2=1` audit dump (`SOLVE_KNUTH_H2_DUMP=<path>`), re-deriving each leaf's exact radius-3 slot-edit-ball tallies (`nvp`, `nvc`, `fp`, `fc`) with `solve.py`'s own scorers (structurally distinct enumeration from `solve.c`'s) — counts must match exactly, masses to 1e-9 relative. Also asserts fixed KW / grand-witness ground-truth gates before touching the dump (KW strict-axes (2,2,2), C3 x64 total 776, population membership; the TR-2 grand witness valid, triple-strict, C3 776, slot-distance 3 from KW). Leaf selection is seeded (20260726) and deterministic. Exit 0 iff all gates and leaves PASS. `solve.py`-only (the C side is the env-var-driven Knuth scorer). Sha-neutral. | (this doc) |
| `--h2-mass DUMP [DUMP ...]` | H2 near-precursor instrument, final pooled estimate: one `SOLVE_KNUTH_H2` dump per independent-seed run. Computes the self-normalized importance ratio E[f] = ΣW·f / ΣW pooled across runs, a stratified bootstrap 95% CI (B = 20,000; leaves resampled within runs), per-run seed spread, and folds the N_gs measurement uncertainty in quadrature (lognormal); prints the mass `m` and `bits = -log2(m)` for both denominators (flagship C1∩C2∩C4∩C5, exact; canonical C1–C5, estimate). Aborts (exit 1) on an empty dump or any leaf that failed its in-dump brute cross-check; exit 0 otherwise. **Magnitude only** — H2 remains a private SEMI-FITTED hypothesis (C3/C5-class, MDL-net-negative); no promotion, no spec change, no sha touched. | (this doc) |
| `--r7-verify` | R7 cross-tradition corpus-control: assert the frozen anchors deterministically — FC-2 construction cross-validation (roae.py Mawangdui == solve.c `--null-historical`; each ordering a permutation of 0..63); the Jing Fang family J1–J5 reproduces its tradition; the Mawangdui family M1–M5 + the exact M1∧M3∧M4 reconstruction of the corrected silk-text array; the two diff-wave signatures ({1:48,3:15} / {1:21,2:10,3:29,4:2,5:1}); the cross-application matrix a-priori/theorem cells; the FC-1 positive-control expectation at the pilot N=10⁴ (Jing Fang & Mawangdui ≥8/11 EXTREME, KW extremes == {a,b,f}); and the Amendment-1 (2026-07-12) corrected FC-4 anchor counts over the exact J1 space (comp-sum-1024 attainers 9,216/40,320 ≈ 22.86%, mid-percentile 88.57; P(J4\|J1) numerator 384; P(J2∧J3\|J1) numerator 1 — counts-only fast path). No N=10⁶ measurement. Sha-neutral. Frozen design: an operator-held record (printed as `<private design record>`) + its Amendment 1. | [SOLVE_C_CLI.md#--r7-verify-solvepy-only](SOLVE_C_CLI.md#--r7-verify-solvepy-only) |
| `--r7-corpus [--r7-n N] [--r7-seed S]` | R7 battery (the operator-gated measurement): each historical ordering's own constraint family in its own representation (KW C1–C5; Jing Fang J1–J5, palace-orbit repn; Mawangdui M1–M5, trigram-octet repn; Fu Xi B1, identity) vs matched nulls. Emits the L0 uniform-null scoreboard (11 F8 observables × 4 orderings, plus the P(comp-sum=1024\|L0) rate, the TG-3 S₃-relabel-invariance note on the c1/c2 columns, and the §7 pilot-vs-rerun EXTREME-boundary halt-rule diff), the KW pair-preserving second null, the cross-application matrix (the manufacture alarm), the Jing Fang L1 **exact** 8!=40,320 null (full 11-observable battery + P(J1\|L0) analytic, P(J2∧J3\|J1), P(J4\|J1), and the Amendment-1-corrected comp-sum anchor), the Mawangdui L1 sampled ladder ×2 (full 11-observable battery + exact P(M4\|M1)=1/8! with sampled cross-check), the Mawangdui L2 null (named "M1∧M3-conditioned", but sampled with both classical conventions freed over 8!×8!, wider than the implemented M3, which fixes the lower-cycle convention Λ — Codex FV-G4-C5#6; sampled per the frozen <2 h exact-grid-else-sampled decision rule, deviation logged), the MDL pricing row, and the FC-1..FC-4 verdicts (FC-4 per the corrected Amendment-1 anchor) — markdown to stdout, report-only. **Heavy** at the frozen defaults (N=10⁶, seed 42): run on a Spot D4/D8 worker, NOT the orchestrator. `--r7-n`/`--r7-seed` override only for smoke tests. Sha-neutral. | [SOLVE_C_CLI.md#--r7-corpus-solvepy-only](SOLVE_C_CLI.md#--r7-corpus-solvepy-only) |
| `--kc-x-recheck CERT.json [CERT.json …]` | **The TR-12 §Q5 two-language obligation.** Re-evaluate Φ on the witness walk inside one or more `solve --kc-extremal --kc-json` certificates, using `solve.py`'s own `_dist_multiset` / `_boundary_distances` / `_yang_count` — the three functions `solve.c`'s registry `py_ref` column has always cited and which, until 2026-09-10, did not exist in any tracked Python file (Codex KCQ03 #1, adjudicated TRUE 2026-09-02; Fable review 2026-09-09 F2) — and require the result to equal both `extreme_value` and `witness_value`. The formulas are derived from each registry row's documented description, not transcribed from `solve.c`, and the pair table is rebuilt from `build_pairs()`; the certificate's `start_exit` supplies the boundary convention so none is assumed. ⚠ *Added 2026-09-24 (Q-775): the refusals below landed with Q-771 and were not listed here.* **Per-certificate refusals, checked in this order before Φ is evaluated** (each is a `FAIL-<reason>` in that certificate's `KC_X_PYCHECK_ROW=` line and makes the run `FAIL`): `FAIL-no-start-exit` — the certificate has no `start_exit` field; `FAIL-bad-start-exit` — `start_exit` is not the integer 0 or 63 (the two G-fixed starts). This is checked for every functional, including `yangcount`, which never reads it; before Q-771 a hand-edited `"start_exit": 99` re-checked as `CHECKED-AGREE`; `FAIL-null-vs-g` — `null_vs_g` is `"INCONSISTENT"`: the producer's `--kc-gdir` structural cross-gate (X(s) = NULL ⇔ g(s) = 0) failed, so its ladder is not trusted; `FAIL-bad-null-vs-g` — `null_vs_g` is present but is neither `null` nor `"CONSISTENT"`; `FAIL-no-null-vs-g` — `gdir` is set but `null_vs_g` is `null` or missing, so the cross-gate result is absent and is not read as `CONSISTENT`. `null_vs_g: null` together with `gdir: null` means the cross-gate was not run (no `--kc-gdir`). That is accepted, and nothing is claimed about it. ⚠ *Added 2026-10-01 (Q-905, Codex LSD review R18e, Fable triage): the certificate is bound to its universe.* Until then a witness was checked only for being n distinct canonical pairs, so a walk placing the pinned {0,63} pair as a free pair, or crossing a distance-5 boundary under a functional that never reads distances (`yangcount`), re-checked as `CHECKED-AGREE` — the review's `wrong-pairs` and `wrong-C2` mutants both returned `PASS`. The producer now writes `pairs` (the ladder's pair list in `pl` order, King Wen orientation) and `b0` (its C5 budget over the classes 1,2,3,4,6), and these refusals follow the ones above, still before Φ: `FAIL-no-universe` — no `pairs` or no `b0` (a certificate from before this change; membership is not assumed); `FAIL-bad-universe` — `pairs` is not n King Wen pairs in `(KW[2p], KW[2p+1])` orientation, lists pair 0 (`[63,0]`, the pinned opening pair) or repeats one, or `pl_hash` is missing or is not a 16-digit lowercase hex string (a malformed field; until Q-916, 2026-10-01, a malformed `pl_hash` was labelled `FAIL-pl-hash-mismatch`); `FAIL-pl-hash-mismatch` — `solve.c`'s FNV-1a `pl_hash` over (`n`, `start_exit`, the recovered pair indices) is recomputed by `_kc_x_pl_hash` and differs from the certificate's well-formed value, so the pair list is not the ladder's (a changed `start_exit` fails here too); `FAIL-bad-budget` — `b0` is not the budget `_kc_x_derive_b0` assigns to that universe (full 31: King Wen's whole-walk boundary multiset minus the within-pair distances; a rung: the first-completion DFS of `solve.c`'s `f1c5_derive_b0`, over the pairs in their listed order); `FAIL-witness-outside-universe` — a placement is a canonical pair but not one of the ladder's; `FAIL-witness-outside-budget` — a boundary at distance 5 (or 0), or a boundary-class multiset that is not `b0`. Scope: this binds the walk to the stated instance; it still does not re-derive extremality. The other row verdicts are `CHECKED-AGREE`, `CHECKED-DISAGREE`, `REFUSED` (`g_invariant: false`, no value) and `FAIL-not-a-certificate` / `-unknown-version` / `-value-on-refused-run` / `-no-extreme-value` / `-no-witness` / `-witness-not-verified` / `-unevaluable`. Prints `KC_X_PYCHECK_SCOPE=`, one `KC_X_PYCHECK_ROW=` per certificate (an unreadable file's row reads `UNREADABLE`), the counts `KC_X_PYCHECK_CHECKED=`/`_AGREE=`/`_REFUSED=`/`_FAILED=` (and `KC_X_PYCHECK_ERROR=<why>` on stderr for ERROR) and the whole-line verdict `KC_X_PYCHECK=PASS|FAIL\|ERROR` (exit 0/1/2). `ERROR` — no certificate given, none readable, or every one a refused (non-invariant) run — is distinct from `FAIL` because a check that measured nothing must never read as agreement. **SCOPE: attainability, not extremality.** It re-checks that the published walk evaluates to the published number; it does not reimplement the DP. Run by `scripts/tr12_repro.sh` row `a1_q5`, which fails on anything but `PASS`. Sha-neutral. \| [SOLVE_C_CLI.md#--kc-extremal](SOLVE_C_CLI.md#--kc-extremal) |
| `--extended-selftest SOLVE_BINARY` | Small-scale path-invariance + resume regression suite against a compiled `solve` binary (CI gate; wall ~10 min). | [SOLVE_C_CLI.md#--extended-selftest-solvepy-not-a-solve-c-subcommand](SOLVE_C_CLI.md#--extended-selftest-solvepy-not-a-solve-c-subcommand) |
| `--compare-depth-profile RUN_A_LOG RUN_B_LOG` | Tree-walk validator (#48): compare `DEPTH_PROFILE` node counts from two run logs; PASS if divergence < `--compare-depth-profile-threshold` (default 0.005). | [SOLVE_C_CLI.md#--compare-depth-profile-solvepy-only](SOLVE_C_CLI.md#--compare-depth-profile-solvepy-only) |
| `--compute-stats SOLUTIONS_BIN OUT_DIR` | P2 stage 1: stream `solutions.bin`, emit per-chunk parquet stats. | [SOLVE_C_CLI.md#--compute-stats-solvepy-only](SOLVE_C_CLI.md#--compute-stats-solvepy-only) |
| `--marginals CHUNKS_DIR OUT_MD` | P2 stage 2: per-dimension marginal percentiles with KW marked. | [SOLVE_C_CLI.md#--marginals-solvepy-only](SOLVE_C_CLI.md#--marginals-solvepy-only) |
| `--v3-spectrum GRID_TSV OUT_TSV` · `--v3-spectrum-order REL\|O3` | **The V3 join** — the instrument [viz/viz_kc_spectrum.md](../viz/viz_kc_spectrum.md) calls the one V-family member with a real missing piece. Both unrankers existed and the battery existed, but `--kc-unrank` prints a walk as an `entry,exit,…` line while `--compute-stats` consumes 32-byte records, and nothing adapted between them. Reads the `i`/`r`/`walk` rank grid (`reports/tr12/v3_rel_grid.tsv`, row `a1_v3`), packs each walk into a record (C4-pinned pair prepended, `byte = (pair_index << 2) \| (orient << 1)`), evaluates the **frozen** `--compute-stats` battery — `_P2_INT_COLS`/`_P2_FLOAT_COLS` are read, never widened — and writes `OUT_TSV` (by convention `<consumer>/spectrum/v3_spectrum.tsv`; the committed REL table is `reports/tr12/v3_spectrum.tsv`, which `viz/report_figures.py::tr12_figures` falls back to) for `fig_tr12_kc_spectrum`: `i`, exact decimal `rank`, `x` = rank/N, the **mandatory** `order`, the walk, one column per observable in the spec's table order, and a constant `kw_<observable>` column **for every observable except the four KW-anchored ones** — `edit_dist_kw`, `first_position_deviation`, `shift_conformant_count`, `c6_c7_count` (`_KW_TAUTOLOGICAL` in `solve.py::v3_spectrum`) — which get **no** `kw_` column and so no King Wen reference line: all four measure similarity to King Wen, on which King Wen necessarily takes the extreme value, so a line there would restate the circularity DISTRIBUTIONAL_ANALYSIS.md's 2026-07-26 audit withdrew a headline for. The observable columns themselves are all kept. REL therefore writes 9 observable columns + 5 `kw_` columns (`kw_c3_total`, `kw_max_transition_hamming`, `kw_fft_dominant_freq`, `kw_mean_transition_hamming`, `kw_fft_peak_amplitude`), and the PASS line reports the suppressed count. A `kw_` column is the only way the renderer draws a reference line, since `viz/` holds no analysis. ⚠ *Corrected 2026-09-24: this read "a constant `kw_<observable>` column per observable".* Because a wrong adapter *fabricates* rather than fails (Q-430), membership is re-derived from every emitted record through the battery's own decoder and checked against C1 (partner pairs), C2 (no 5-line transition), C4 (the `(63, 0)` opening) and C5 (the exact `{1:2, 2:20, 3:13, 4:19, 6:9}` multiset), with King Wen packed as a positive control that must reproduce every frozen `_P2_KW_VALUES` entry; any failure refuses the run instead of emitting an unverified spectrum. `c3_total` is accepted against the exact identity **C3 = 16 + 8·G** and the published floor 112, **not** against the withdrawn `424…776` range (wrong at both ends, QSET finding 8 — values above King Wen's 776 are expected, since the space is C1∩C2∩C4∩C5 and C3 is not applied). `fft_peak_amplitude` is accepted against the proven Parseval envelope **75.0…836.0** (`_V3_FLOAT_ACCEPT`), not against `_P2_FLOAT_COLS`' `0.0…500.0`. That figure is a `--marginals` histogram limit, and a C1∩C2∩C4∩C5 member scores 517.53 ([viz_kc_spectrum.md](../viz/viz_kc_spectrum.md); ⚠ *added 2026-09-25, Q-698*). `--v3-spectrum-order O3` **holds out** `first_position_deviation`, whose trend on that axis is forced by lex order rather than measured (QSET-2 finding 4); REL is unaffected. One TSV per order, never mixed. Emits `V3_SPECTRUM=PASS`/`=FAIL` as a bare line of its own — match with `grep -qx` — with the detail (`[v3-spectrum] 1000 rows, …` or the refusal reason) on the next line. ⚠ *Corrected 2026-09-25 (Q-690): until then both verdict lines carried trailing detail on the same line (`V3_SPECTRUM=PASS 1000 rows, …`), so `grep -qx 'V3_SPECTRUM=PASS'` never matched even on success, and a 2026-09-24 note here advised matching the prefix `^V3_SPECTRUM=PASS ` instead. That prefix no longer matches; use the exact line.* Sha-neutral. ⚠ **Not run by the reproduction battery:** `scripts/tr12_repro.sh` produces the rank grid (row `a1_v3`) but never invokes this join, so inside the battery the figure's input is absent and `TR12_V3_FIG` stays `PENDING:viz-v3-spectrum`; the committed table and `reports/figures/fig_tr12_kc_spectrum.{png,svg}` were produced outside it. ⚠ *Updated 2026-09-25 (Q-430): row `c_v3_join` of `scripts/tr12_repro.sh` now runs this join at n=31, before the render step. At n<31 `TR12_V3_FIG` is `SKIP:reduced-universe`.* ⚠ *Updated 2026-09-26: that row was run standalone at n=31 on 2026-09-25, and it gave `TR12_V3_FIG=PASS` with the output byte-identical to the committed `reports/tr12/v3_spectrum.tsv` (`reports/evidence/tr12/v3_rows_n31_20260925/`). This was not a full battery run.* | — |
| `--uniform-marginals CHUNKS_DIR OUT_MD` | Marginals for an exact-uniform **C1∩C2∩C4∩C5 (no C3)** sample — the knowledge compiler's native population. Bins are derived from the observed data instead of `--marginals`' enumerated-scope `_P2_INT_COLS` ranges, which cannot represent it; the declared ranges are carried alongside as a column so the scope gap is visible. Two exact passes, chunk-wise, no sampling. Emits `UNIFORM_MARGINALS=PASS`/`=FAIL` (per-column coverage gate: histogram counts == row count); match with `grep -qx`. | — |
| `--extraction-null N` · `--extraction-null-seed S` | **The decoy sampler.** Draws `N` orderings uniformly from **C1∩C2** and prints each one's 63-transition Hamming multiset in the exact `d:count,…` form `SOLVE_KNUTH_C5_BUDGET` consumes, so a null distribution is built by composition rather than by a bespoke harness. This is the mode [SPECIFICATION.md](SPECIFICATION.md)'s null-model caveat names as its outstanding fix — that caveat's "9 of 10" figure is flagged there as an **unreproduced historical observation** precisely because no command, seed or target list for it existed. The draw shuffles the 32 King Wen pairs with random orientations (uniform over C1) and **rejects** any draw carrying a distance-5 or distance-0 transition (that is C2) — rejection, not repair, because repairing would bias the very multiset being measured. Measured acceptance **4.349 %** at the default seed (`EXTRACTION_NULL=OK n=1000 accepted=4.3490% seed=20260904`), 0.4σ from the published exact C2 rate of 4.29341 % *(corrected 2026-09-05 — this read "~4.9%", which is ≈4σ above the exact rate and was never the sampler's output; [CORRECTIONS.md](CORRECTIONS.md) 2026-09-05)*. The composed run — sampler piped into `./solve --estimate-knuth 100000` with the load-bearing `SOLVE_THREADS=2` — and its archived output are at [TR-9](../reports/TR9_PRICING_THE_CONSTRAINTS.md) §Verification Guide. ⚠ **C4 is not resampled**: the opening pair stays King Wen's, so the null it feeds asks whether King Wen's *difference-wave signature* is unusually restrictive with the pair set and opening held fixed. Deterministic under `--extraction-null-seed` (default `20260904`). Emits `EXTRACTION_NULL=OK n=… accepted=…` or `EXTRACTION_NULL=ERROR` with a non-zero exit — never a silently short list. | — |
| `--bivariate CHUNKS_DIR OUT_DIR` | P2 stage 2: hexbin heatmaps for 5 observable pairs with KW marked. | [SOLVE_C_CLI.md#--bivariate-solvepy-only](SOLVE_C_CLI.md#--bivariate-solvepy-only) |
| `--joint-density CHUNKS_DIR OUT_MD` | P2 stage 3: KDE joint density over the 7 informative dims + bootstrap CI on KW's percentile. ⚠ **[CORRECTED 2026-09-22 (V3A-055#1) — this cell reproduces figures that are WITHDRAWN AS EVIDENCE.** [DISTRIBUTIONAL_ANALYSIS.md](DISTRIBUTIONAL_ANALYSIS.md):347-349 states that this pipeline *"reproduces the figures **withdrawn as evidence** in 2026-07-26 and retained only in HISTORY.md; it does *not* reproduce the ≈ 30% de-circularized result."* The word "informative" entered at `b75adb68` on 2026-04-22, **before** the 2026-07-26 withdrawal, so it is stale text rather than a `--joint-density-v2` regression. The command still runs and the dimension count is unchanged; what is wrong is that this row presented it with no withdrawal warning. See `--joint-density-v2` below, and the de-circularized 2-dim re-run at DISTRIBUTIONAL_ANALYSIS.md:217.]** | [SOLVE_C_CLI.md#--joint-density-solvepy-only](SOLVE_C_CLI.md#--joint-density-solvepy-only) |

## DEFAULT BEHAVIOR

With no analysis flag, `solve.py` runs `--rules` + `--narrow`. Passing
any one of the descriptive analysis flags overrides that default and
runs only what you asked for (aggregates `--local` / `--deep` expand as
above). The verifier, P2/P3, branch-yield, and keystone commands are
terminal and take precedence.

## EXIT STATUS

| Code | Meaning |
|---|---|
| 0 | Success (or, for a verifier, all checks PASS). |
| 1 | A verifier reported at least one mismatch (`--f4p-verify`, `--f6-verify`, `--dav-verify`, `--dav2-verify`, `--db1-verify`, `--vdb-verify`, `--perm-verify`, `--rc4b-verify`, `--rc1c-verify`, `--r11-verify`, `--r11-builder-verify`, `--r7-verify`, `--books-verify`, `--trigram-verify`, `--registry-verify`, `--extended-selftest`, `--h2-verify`, `--h2-mass`), or a command's **own** argument validation rejected its input (e.g. `--perm-verify` given anything but a permutation of 0..63); or `--atlas-selftest` did not reach `ATLAS_CONSUMER=PASS`. |
| 2 | `argparse` usage error — unknown flag, missing argument value, or a value outside a flag's declared choices (e.g. `--branch-yield-depth 4` → `invalid choice: 4 (choose from 1, 2, 3)`). **Malformed command lines exit 2, not 1**; a wrapper that branches only on 1 will misclassify them. `--atlas-queries` also exits 2 when it **refuses its input** (not an atlas, a float where a count belongs, a count spelled with a sign, surrounding space, `_` separator or non-ASCII digit, a `layers[i].k` that is not the integer `i`, a `marginal_raw` or `kernel` key not spelled as the producer writes it (`pair5`, `m3_17`; no `+`, space, digit separator such as `1_0`, or leading zero), no RAW marginals, an unknown `--atlas-select` value) — a deliberate refusal to publish a number it cannot vouch for, not an argparse error. |

⚠ *(Scoped 2026-11-14, CX-37C-W: rows 1 and 2 are not exhaustive. Exit 1 is also the FAIL verdict of `--atlas-queries`, `--atlas-probe`, `--atlas-residual-rank`, `--xa-w0d-lb-cert`, `--kc-x-recheck`, `--kc-class-swap-detect` (SUSPECT), `--qoy-gate`, `--c8-verify`, `--c8-controls`, `--c1-constants-check`, `--r7-palace-sweep`, `--symmetry-completeness`, `--compute-stats`, `--keystone-analysis`, `--uniform-marginals`, `--extraction-null`, and of `--tr8-dof-sampler` / `--tr8-dof-merge` when H-a or H-b fails. Exit 2 is also the ERROR form of the first five, `--c8-kw` without `--c8-pin`, and the `--qoy-verify` / `--c8-print` input refusals. Each mode's own row is authoritative.)* The descriptive analyses print to stdout and exit 0; they do not encode
findings in the exit status.

⚠ **Measured 2026-09-21 (every row executed, this tree): the table above was incomplete in two
ways, and the second was a defect, fixed the same day.** (1) **Exit 2 is not only argparse and
`--atlas-queries`.** `--marginals`, `--bivariate`, `--joint-density`, `--joint-density-v2`,
`--joint-permutation-test` and `--stratified-by-position-2-pair` on a directory holding no
`chunk_*.parquet` exit **2** with `ERROR: no chunk_*.parquet files found in …` ⚠ *[Re-measured against source 2026-11-14, CX-37C-W: `--joint-permutation-test` and `--stratified-by-position-2-pair` do not take this path; both reach `_p2_v2_load_sample`, which exits **1** with `[v2] no chunk_*.parquet files in DIR` on stderr.]* (`--bivariate` and
`--joint-density` joined that family on 2026-09-21: until then the first created `OUT_DIR` and ran
"sampling from 0 chunks", the second died in numpy's `need at least one array to concatenate`);
`--encode-solutions` on an unreadable input prints `ENCODE_ROUNDTRIP=FAIL` and exits **2**.
(2) **Until 2026-09-21 a missing input file was a Python traceback, exit 1, no token**, for
`--atlas-queries` and `--atlas-selftest` (their `--atlas-walks` / `--atlas-q3-trace` inputs too),
`--compute-stats`, `--branch-yield-report` / `--branch-yield-baseline` / `--branch-yield-manifest`,
`--keystone-analysis`, `--compare-depth-profile`, `--tr8-dof-merge`, `--h2-verify` and `--h2-mass`
(`FileNotFoundError` from the open), and a wrong-format file — a text file where `solutions.bin` was
expected, a non-JSON atlas or manifest, a `.gz`-named log that is not gzip, a shard file that is not a
shard — was a `ValueError` / `JSONDecodeError` / `KeyError` traceback the same way. The exit status
was non-zero, so a shell gate failed closed, but no `KEY=value` line was printed, so every whole-line
token gate in this repository was blind to it — and `scripts/exec_lane.sh` grades a "No such file"
line as SKIP-MISSING-INPUT, so a genuinely broken command was scored as skipped rather than broken.
(`--extended-selftest` was named in the first draft of this note in error: it has refused a missing
binary with `FAIL: solve binary not found: …` rc 1 all along.) **Each of those modes now refuses in
its own existing vocabulary**, measured on this tree, pinned by
`tests.py::TestMissingInputIsRefusedNotCrashed`, and each guard was shown FAILING on a per-site mutant
that reverts it. The healthy-path output of every mode is unchanged (diffed pre/post on the repo
sample, an n=9 atlas with walks, a sharded TR-8 pool and two `DEPTH_PROFILE` logs). What each prints:

| Mode | Missing / unreadable / wrong-format input prints | rc |
|---|---|---|
| `--atlas-queries` | `ERROR: [atlas] PATH: cannot read the atlas (No such file or directory)` on stderr; also `… not a JSON document (…)`, `… not a roae-kc-scan-atlas document (top level is a JSON list, not an object)`, `… cannot read the Q3 trace (…)`, `cannot create the output root DIR (…)` | 2 |
| `--atlas-selftest` | `ATLAS_CONSUMER=FAIL:refused-at-load` (atlas), `ATLAS_CONSUMER=FAIL:refused-at-query` (`--atlas-q3-trace`), `ATLAS_CONSUMER=FAIL:refused-walks` (`--atlas-walks`) — the mode's `FAIL:<reason>` grammar; the last two reasons are new that day | 1 |
| `--compute-stats` | `COMPUTE_STATS=FAIL cannot read PATH: No such file or directory` / `COMPUTE_STATS=FAIL PATH: Not v1 solutions.bin (magic=b'…')` / `COMPUTE_STATS=FAIL PAIR_INDEX_OUT_OF_RANGE: …` for a record byte of 0x80..0xFF (pair index 32..63; the solve.c text, also as `ERROR: …` on stderr; added 2026-09-26, Q-846) / `COMPUTE_STATS=FAIL RESERVED_BIT_SET: PATH record R byte B = 0xVV has reserved bit 0 set; MUST be zero per SOLUTIONS_FORMAT.md` for a record byte with bit 0 set (the `./solve --verify` text; added 2026-09-26, Q-850). On any failed run the `chunk_NNNNN.parquet` files that run wrote are removed from `OUT_DIR` (Q-850; files already there are left) | 1 |
| `--keystone-analysis` | `KEYSTONE_ANALYSIS=FAIL cannot read PATH: …` / `KEYSTONE_ANALYSIS=FAIL PATH: Not v1 solutions.bin (magic=b'…')` / `KEYSTONE_ANALYSIS=FAIL PAIR_INDEX_OUT_OF_RANGE: …`, the same refusal (Q-846) / `KEYSTONE_ANALYSIS=FAIL RESERVED_BIT_SET: …` (Q-850) | 1 |
| `--branch-yield-report` (`SOLUTIONS_BIN`, `--branch-yield-baseline`, `--branch-yield-manifest`) | `ERROR: --branch-yield-report: cannot read SOLUTIONS_BIN\|BASELINE_BIN\|MANIFEST_JSON PATH: …` (also bad magic, torn body, zero records, non-JSON manifest, and — Q-846 — a record byte decoding a pair index of 32..63, whose detail is `PAIR_INDEX_OUT_OF_RANGE: PATH record R byte B = 0xVV decodes pair index P, …`, and — Q-850 — a record byte with reserved bit 0 set, whose detail is `RESERVED_BIT_SET: PATH record R byte B = 0xVV has reserved bit 0 set; MUST be zero per SOLUTIONS_FORMAT.md`; PATH is the input as given, never the temp file a gzipped input is inflated to). This mode has **no `KEY=value` token** (`BRANCH_YIELD_SANITY=` is printed only under a manifest) and none was coined | 2 |
| `--compare-depth-profile` | `ERROR: cannot read A=PATH (…)` / `B=…` (also a `.gz` name over non-gzip bytes) — the shape of its existing `ERROR: no DEPTH_PROFILE lines …` refusal; its verdict line is `VERDICT: PASS\|FAIL`, not `KEY=value` | 2 |
| `--tr8-dof-merge` | one line on stderr — `cannot read OUT_DIR PATH (…) — nothing to merge`, `cannot read shard file PATH (…) — refusing to merge`, `PATH is not a --tr8-dof-shard file (missing field 'header'; expected header, hits, shard, hb_hits, draws) — refusing to merge`, `cannot read …/bank.json (…) …` — the mode's existing `SystemExit(message)` shape; no `KEY=value` token | 1 |
| `--tr8-dof-sampler` | `--tr8-dof-sampler: n_pool (N) must be a positive multiple of n_shards (S) — …` and `--tr8-dof-sampler: cannot create OUT_DIR PATH (…)` on stderr (were `ValueError` / `PermissionError` tracebacks); a non-integer in `--tr8-dof-k` is an argparse usage error | 1 / 2 |
| `--h2-verify` | `h2-verify: PATH: cannot read the dump (…) — REFUSING.` then `H2 VERIFY: FAIL (unreadable dump)` (a malformed `H2LEAF` line is named by `PATH:LINE`); a non-integer `N` is an argparse usage error | 1 / 2 |
| `--h2-mass` | `h2-mass: PATH: cannot read the dump (…) — aborting` | 1 |
| `--sat-encode` | `ERROR: --sat-encode: cannot write OUT_CNF PATH: …` (was a `FileNotFoundError` traceback after the whole encoding had been built); since 2026-10-01 also `ERROR: --sat-encode: REFUSING: a stale OPB companion PATH.opb exists from an earlier run …` when a run that writes no OPB finds one beside its output (nothing written; see the `out_opb` row) | 2 |

Modes that already refused with a message and are unchanged: `--kc-x-recheck` (`KC_X_PYCHECK=ERROR`,
rc 2), `--kc-class-swap-detect` (`KC_CLASS_SWAP_DETECT=ERROR`, rc 2), `--uniform-marginals`
(`UNIFORM_MARGINALS=FAIL …`, rc 1 — the token line carries a reason suffix, so
`grep -qx 'UNIFORM_MARGINALS=FAIL'` cannot match it; gate on the absence of `=PASS`),
`--extended-selftest` (`FAIL: solve binary not found: …`, rc 1), `--encode-solutions`
(`ENCODE_ROUNDTRIP=FAIL`, rc 2). Three modes — `--branch-yield-report`, `--compare-depth-profile` and
`--tr8-dof-merge` / `--tr8-dof-sampler` — have **no `KEY=value` verdict token at all**; a token for
them would be new vocabulary and was deliberately **not** introduced (candidate names, not emitted:
`BRANCH_YIELD_REPORT=`, `DEPTH_PROFILE_COMPARE=`, `TR8_DOF_MERGE=`). Method: every option of the live
parser whose metavar names a path (32 options) was run with a nonexistent path; **zero tracebacks
remain on that surface**. Not covered: a missing third-party module (`pyarrow`, `matplotlib`,
`sklearn`) is still an `ImportError` traceback in the P2 modes that import them, and an unwritable
output path is guarded only where it was measured to crash (`--atlas-queries`, `--bivariate`,
`--sat-encode`, `--tr8-dof-sampler`).** *(Three input opens were still unguarded until 2026-10-22 — `--qoy-verify`, `--c8-print` and `--v3-spectrum`'s grid read; CX-35V-C.)*

## EXAMPLES

**Default run (rule-set + constraint narrowing):**

```
python3 solve.py
```

**Reproducible constraint narrowing:**

```
python3 solve.py --narrow --trials 1000000 --seed 42
```

**All the deep analyses at once:**

```
python3 solve.py --deep
```

**Bounded backtracking enumeration:**

```
python3 solve.py --enumerate --max-nodes 50000000 --time-limit 120
```

**P2 pipeline end-to-end (from a `solve.c` solutions.bin):**

```
python3 solve.py --compute-stats solutions.bin chunks/ --compute-stats-workers 32
python3 solve.py --marginals chunks/ marginals.md
python3 solve.py --joint-density-v2 chunks/ joint.md --joint-density-bandwidth cv
```

**Emit the C1+C2 CNF plus an OPB sidecar carrying C3 as a pseudo-Boolean
constraint (two files):**

```
python3 solve.py --sat-encode kw.cnf --sat-c3 pb --sat-c4
```

⚠ **This writes two constraint files, and C3 is in only one of them.**
`kw.cnf` (DIMACS) carries **C1+C2 (+C4)** together with the 262,144
`pair[v][i][j]` aux variables and their 786,432 definitional linking
clauses; the linking is bidirectional, so the aux vars are functionally
determined and the model count over the `x[i][p]` variables is unchanged
by their presence. The C3 bound itself — `Σ |i−j| · pair ≤ 776`, 258,048
terms — is written **only** to `kw.cnf.opb`. A pure-`#SAT` counter pointed
at `kw.cnf` therefore counts C1∩C2(∩C4) and **not** C3: it will report the
wrong population. Give the `.opb` to a PB-capable solver (`ganak --pb`,
`d4 --opb`, `sharpSAT-TD`) if you need C3 enforced. The `.cnf`'s own comment
header now says so: it reads `c constraints: C1+C2` (`+C4` when asked) followed
by a `c NOT in this file:` line naming C3 and pointing at the `.opb`. *(Corrected
2026-09-02, code batch C3. Until then the header echoed the request flags rather
than the file, printing `c constraints: C1+C2+C3(pb)`; `--sat-c5` was the same
defect unreported, since C5 is deferred here and emits no clause. The standing
"do not trust the header" warning that stood in this paragraph is retired with
the fix, and `tests.py` now measures that C3 and C5 add zero clauses before it
lets the header claim anything.)*

**Per-branch yield diff against a baseline, with CSV out:**

```
python3 solve.py --branch-yield-report solutions.bin \
    --branch-yield-baseline baseline.bin --branch-yield-depth 2 \
    --branch-yield-csv yields.csv
```

**Ground-truth gate before shipping a `solve.c` port change:**

```
python3 solve.py --f6-verify && python3 solve.py --registry-verify
```

**TR-8 sampler — instrument check, then a smoke run that is NOT a result:**

```
python3 solve.py --tr8-dof-selftest
python3 solve.py --tr8-dof-sampler /tmp/tr8smoke \
    --tr8-dof-seed SMOKE-THROWAWAY-DO-NOT-CITE \
    --tr8-dof-pool-draws 200000 --tr8-dof-predicates 200 \
    --tr8-dof-k 8,12,16 --tr8-dof-shards 4 --tr8-dof-calib-draws 20000
```

The explicit throwaway seed root is the point: it marks the output as an
instrument test rather than a measurement. A recorded run uses the frozen
pre-registration's seed root and its frozen `N_pool` / `N_pred`, and does not
happen before that registration is frozen.

**TR-8 sampler — sharded across cores, then merged (an instrument example, so it carries the throwaway seed root too; note 2026-10-22, Codex F11-015#7, CX-35X-N: without `--tr8-dof-seed` this example drew from the frozen pre-registration root):**

```
for i in 0 1 2 3 4 5 6 7; do
  python3 solve.py --tr8-dof-sampler out/ --tr8-dof-seed SMOKE-THROWAWAY-DO-NOT-CITE --tr8-dof-shard $i &
done; wait
python3 solve.py --tr8-dof-merge out/
```

## FILES

**Reads:**

- Hexagram data and the King Wen ordering are hard-coded in `solve.py`
  (shared ground truth). The P2, branch-yield, and keystone commands
  additionally read a `solve.c`-produced `solutions.bin` (or its
  per-chunk parquet directory).

**Writes (only for the pipeline / report commands):**

- Parquet chunks (`--compute-stats`), Markdown reports (`--marginals`,
  `--joint-density*`, `--stratified-*`, `--joint-permutation-test`,
  `--keystone-analysis`), heatmap images (`--bivariate`), DIMACS CNF
  (`--sat-encode`, with its `.meta.json` sidecar and, under `--sat-c3 pb`, the `.opb` companion), `compute_stats.json` (`--compute-stats`), the atlas TSVs, `xa_verdict.md` and `VERDICTS.txt` (`--atlas-queries`), the TR-8 JSON artifacts, `RESULTS.md` and `replication.json` (`--tr8-dof-*`), the spectrum TSV (`--v3-spectrum`), JSON (`--kc-class-swap-detect --json`, `--xa-w0d-lb-cert`), CSV/JSON (`--branch-yield-*`), and optional record
  dumps (`--keystone-dump-dir`).

## SCIENTIFIC SCOPE — the three CLIs

| | `roae.py` | `solve.py` | `solve` (C, from `solve.c`) |
|---|---|---|---|
| **Role** | KW as a fixed sequence (29 analysis sections; 28 statistical + the theorem-backed `--parity`) | Constraint-structure analyses, ground truth, P2/P3 pipelines | Canonical enumeration of the C1–C5 space |
| **Reference** | [ROAE_PY_CLI.md](ROAE_PY_CLI.md) | this doc | [SOLVE_C_CLI.md](SOLVE_C_CLI.md) |
| **Scale** | single sequence | single sequence + population post-processing | up to 560T-node canonical runs |
| **Deps** | Python 3 stdlib (+ optional export deps) | Python 3 (+ `numpy`/`pyarrow` for P2; `matplotlib` for `--bivariate`; `scikit-learn` for the joint-density / stratified modes). Outside P2, two more modes need `numpy`: `--keystone-analysis` and `--v3-spectrum`. `--branch-yield-report` needs no third-party module. | gcc with OpenMP (`-fopenmp`, required), pthread, zlib, sha256sum |

`solve.py` is the **ground-truth authority**: `solve.c`'s ports of F4′, F6, the
registry rules and the Davis / Van den Berghe candidates are gated two-language
against the matching `solve.py` verifier, and `sat.py` imports `solve.py` rather
than re-encoding any constraint (see [SAT_CLI.md](SAT_CLI.md)).

⚠ **[CORRECTED 2026-09-03 — this sentence listed **F5** among the two-language-gated
functionals (Codex V2-F52 #3), and this same file contradicts it four hundred lines
earlier. `--f5-verify` covers the **11 frozen F5 orientation-layer functionals** and is
described at its own table row as *"a `solve` **C** gate"*; only functional #11
(`f5_vdb_nuc`) has a `solve.py` twin, reached through `--vdb-verify`'s `vdb_nucorient`.
So F5 is **1 of 11** two-language, not two-language as a set. The remaining ten are
C-side only, and a reader sizing the independence of the F5 layer needs that number, not
the category.]**

## SEE ALSO

- [SOLVE_C_CLI.md](SOLVE_C_CLI.md) — `solve` (C) enumerator/verifier reference (also documents the verify + P2 commands in full)
- [ROAE_PY_CLI.md](ROAE_PY_CLI.md) — `roae.py` descriptive-analysis reference
- [SAT_CLI.md](SAT_CLI.md) — `sat.py` SAT/certificate-layer reference
- [DISTRIBUTIONAL_ANALYSIS.md](DISTRIBUTIONAL_ANALYSIS.md) — the P2 distributional results and interpretation
- [BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md) — the minimum boundary set behind `--keystone-analysis`
- [SPECIFICATION.md](SPECIFICATION.md) — formal C1–C5 definitions
- [CRITIQUE.md](CRITIQUE.md) — methodological caveats (incl. the null-model gap `--null-debruijn` addresses)

## Two-language verifier flags — restored from `origin/main`, 2026-08-26

GATE 2 reported these five present in `solve.py` and absent from this document. **All five are
documented on `origin/main`**, so this is branch staleness, not a missing description — the rows
below are lifted **verbatim from main** rather than re-derived. Re-deriving an upstream description
would produce a second wording that has to be reconciled at merge, which is the mistake already made
once with `.gitignore` and deliberately not repeated.

```
python3 solve.py --f4p-verify | --f6-verify | --dav-verify | --dav2-verify | --db1-verify | --vdb-verify | --perm-verify [SEQ]
python3 solve.py --rc4b-verify [SEQ] | --rc1c-verify [SEQ] | --r11-verify [SEQ] | --r11-builder-verify
```

| flag | description |
|---|---|
| `--dav2-verify` | Verify the 2 pre-registered [Davis (2012)](CITATIONS.md#davis2012) wave-2 candidates (`tquartet` C-D9, `xunslots` C-D10) on KW. \| [SOLVE_C_CLI.md#--dav2-verify](SOLVE_C_CLI.md#--dav2-verify) |
| `--db1-verify` | Verify Drasny's "Rule of Ten" D-B1 classifier (== Table 4.1, all 64 hexagrams) and the KW conformity count (X=22) — the two-language SPEC gate for `solve.c --db1-verify`. \| [SOLVE_C_CLI.md#--db1-verify](SOLVE_C_CLI.md#--db1-verify) |
| `--r11-builder-verify` | R11 structural smoke-test of the M_G greedy-builder machinery (KW-path softmax numerator, P_complete simulation, synthetic draw) — **not** the four-class Bayes verdict. `solve.py`-only (no `solve` C equivalent). Sha-neutral. \| (this doc) |
| `--r11-verify [SEQ]` | Two-language ground truth for the R11 frozen 8-axis violation bundle (g1..g6 T1 + g7, g8 T2); KW expected vector `2,2,2,0,0,0,0,0`. No-arg mode additionally prints a `violation positions` line (parity pair-slots, rhythm adjacent-pairs, gender inversion-class positions) for the three graded rules — an analysis extra beyond the C twin, which emits counts only. With a 64-int SEQ prints just the 8 values (ordering matches `solve.c --r11-verify SEQ`; this machine-output mode is the two-language gate and is unchanged). Sha-neutral. \| [SOLVE_C_CLI.md#--r11-verify](SOLVE_C_CLI.md#--r11-verify) |
| `--rc1c-verify [SEQ]` | Two-language ground truth for the R6 circular anchor-adjacency predicate (R-C1c): on KW the A2 anchor pair {21, 42} gives `slot2 = 0, slot32 = 1, adjacent = 1`. With a 64-int SEQ prints `slot2,slot32,adjacent` (ordering matches `solve.c --rc1c-verify SEQ`). Sha-neutral. \| [SOLVE_C_CLI.md#--rc1c-verify](SOLVE_C_CLI.md#--rc1c-verify) |

## Q-944 flags — added 2026-10-02 (batch 35)

Two report-only commands. Neither reads a data file or moves any published sha; both print
`KEY=value` lines and end with one whole-line verdict.

```
python3 solve.py --c1-constants-check
python3 solve.py --r7-palace-sweep [N] [--r7-seed S]
```

| flag | description |
|---|---|
| `--c1-constants-check` | The numerical half of `lean/C1RuleConstants.lean`'s transcription bridge, as a shipped command. Drives this file's own `reg_*` for the eight rules that file proves constant on the C1 space (mmt4, p1c4, s1, s6, r3, r4, r5, c2) over 5,455 C1-valid orderings — KW and 6 seeded random C1 bases, each with its 32 single-pair flips, 31 adjacent pair-slot transpositions and full reversal (455), plus 5,000 seeded random C1 orderings — and requires every value and its type to equal `REGISTRY_KW_EXPECTED`. Controls: 200 random non-C1 permutations must each deviate on at least one rule, and a cross-pair mis-reading of r4 (a rule that does not factor through the pair partition) must be caught. Deterministic, seed 944; about 9 CPU-s. Prints `STRUCTURED_SEQUENCES`, `RANDOM_C1_SEQUENCES`, `TOTAL_SEQUENCES`, `SEQUENCES_WITH_DEVIATION`, `PER_RULE_DEVIATIONS`, `POSITIVE_CONTROL_DEVIATING`, `MUTANT_CROSS_PAIR_R4_CAUGHT_ON` and `C1_CONSTANTS_CHECK=PASS\|FAIL`; exit 0 on PASS, 1 otherwise. Measured 2026-10-02: 0 deviations, 200/200, 4,857/5,455, PASS. It checks the transcription on samples; it is not a proof of it. |
| `--r7-palace-sweep [N]` | R7 FC-1: how far the Jing Fang leg of the FC-1 broken-instrument gate moves under the other palace orders. Evaluates every one of the 8! = 40,320 palace orders with the R7 machinery unchanged (`_r7_W`, the 11 `_R7_OBSERVABLES`, `_r7_uniform_nulls(N, seed)`, and the EXTREME rule of `_r7_l0_extreme_counts`), after checking that its percentile reproduces `_r7_l0_extreme_counts` on the attested order. `N` defaults to 10⁴ (the `--r7-verify` pilot null); the seed is `--r7-seed` (default 42). Exact over the 40,320 orders for that seeded null; the published FC-1 figures are at N = 10⁶ (`--r7-corpus`). About 15 CPU-s at N = 10⁴. Prints `N=… SEED=…`, `CANONICAL_JF_EXTREME_COUNT`, `CANONICAL_JF_EXTREMES`, `ORDERS_TESTED`, `EXTREME_COUNT_HISTOGRAM`, `ORDERS_AT_CANONICAL_COUNT`, `ORDERS_BELOW_FC1_GATE_8`, `DIFFWAVE_REPRODUCING_ORDERS`, `DIFFWAVE_ORDERS_HISTOGRAM`, `DIFFWAVE_ORDERS_BELOW_FC1_GATE_8`, `MIN_EXTREME_COUNT`, `MAX_EXTREME_COUNT` and `FC1_PALACE_SWEEP=DONE\|FAIL`; exit 0 on DONE, 1 on FAIL (N < 1, `_r7_jingfang()` not 8 world-stage palaces, or the percentile cross-check disagrees). Measured 2026-10-02 at N = 10⁴, seed 42: histogram 5:934, 6:6594, 7:13978, 8:14466, 9:4348; 21,506 orders below the gate of 8; 114 of the 1,152 diff-wave-preserving orders below it. See [CRITIQUE.md](CRITIQUE.md) "Specificity, measured three ways". |

## TR-8 SAMPLER — CX-279 ADDITIONS (2026-10-03, Q-932)

Added 2026-10-03, before the sampler's recorded run and before any frozen seed was consumed,
so that the public instrument computes exactly what the frozen pre-registration (escrowed
digest `4b307f07…`, [PREREGISTRATION_ESCROW.md](PREREGISTRATION_ESCROW.md)) says. The six
divergences this closes are itemised in [CORRECTIONS.md](CORRECTIONS.md) CX-279 and in the
public pre-run addendum
[PREREG_TR8_DOF_MATCHED_SAMPLER_20260811_ADDENDUM_A1_20261003.md](PREREG_TR8_DOF_MATCHED_SAMPLER_20260811_ADDENDUM_A1_20261003.md).
This section is appended here, rather than woven into the sections above, so that no line of
this document cited elsewhere moves; the rows above carry same-line dated notes pointing here.

### `--tr8-dof-replicate B_DIR` — the pool-B replication gate

| Flag | Description |
|---|---|
| `--tr8-dof-replicate B_DIR` | With `--tr8-dof-merge OUT_DIR` (pool A): after the merge, apply the pre-registered **pool-B replication gate** against the already-merged pool B in `B_DIR` — PASS iff `\|F̂_A(16) − F̂_B(16)\| ≤ 0.05`, decided in exact rationals on the raw counts, **and** the two pools' D1 verdicts are identical — and write `OUT_DIR/replication.json`. Refuses a `B_DIR` that has not been merged (no `results.json`), two pools whose headers disagree on any frozen parameter or on `admitted_bank_sha256`, and directories whose headers are not pool `A` and pool `B`. Alone, without `--tr8-dof-merge`, it is refused by name (the merge directory would otherwise be `None`). The merge's own exit status is unchanged by the gate: a failed gate is a finding written to the file, not an error. |

Order of operations for a recorded run: merge pool B (`--tr8-dof-merge B_DIR`), then merge
pool A with the gate (`--tr8-dof-merge A_DIR --tr8-dof-replicate B_DIR`). Pool A is the
reported pool; pool B is never substituted for it (pre-registration §3.5).

### `replication.json` — the governing verdict

| Key | Invariant |
|---|---|
| `pool_a_dir`, `pool_b_dir`, `k_head` | The two directories as given on the command line (A first), and the headline K the gate was read at (`16`; the registration's K_primary). Provenance fields, so the file says which pools and which rung it compares. |
| `x16_a`, `x16_b`, `f16_a`, `f16_b` | The raw counts `f_hat_x` and the fractions `f_hat` at K = 16 of the two pools, copied from their `results.json`. |
| `abs_diff_f16`, `tolerance` | `\|F̂_A − F̂_B\|` as a float of the exact rational difference, and the frozen tolerance `0.05`. The comparison itself is done on the rationals, not on this float. |
| `d1_a`, `d1_b`, `d1_a_reason`, `d1_b_reason` | Each pool's own `verdict` and `verdict_reason` — D1 after that pool's own H-a, H-b and bank gates. |
| `gate_pass` | `true` iff the rational difference is ≤ 0.05 **and** `d1_a == d1_b`. |
| `governing_d1_k16` | **The verdict a writeup may cite:** `d1_a` when `gate_pass` is `true`, else `INCONCLUSIVE`. Disagreement between the pools is a finding and is never resolved by choosing a pool. |
| `d2_k16` | Pool A's D2 (`CENSORED` / `UNCENSORED`), copied so the file is self-contained. |
| `s6_outcome` | The pre-registration's §6 meaning assignment: `REFILLED` iff `gate_pass` and `governing_d1_k16` is `BULK`, `TAIL-EXTREME` or `COMMON`; otherwise `STAYS_WITHDRAWN`. The H-a, H-b and bank gates are already folded into `d1_a`, so this one field is the whole §6.1 conjunction. |
| `withdrawn_6e-5_figure` | The constant `NEVER_REINSTATED`: no outcome of this instrument reinstates TR-8's withdrawn ~6×10⁻⁵ median (CX-27). |

### New and changed `results.json` keys

| Key | Invariant |
|---|---|
| `statistics.h_threshold` | `H = floor(draws_used · 47/445740)`, the integer threshold of the rarity comparison: a predicate counts toward `f_hat_x` iff its summed `hits <= H` (1054 at 10⁷; 527 at 5×10⁶; 210 at 2×10⁶; 105 at 10⁶). Until CX-279 the comparison was the float test `hits / n_pool <= float(47/445740)`, which agrees at 10⁷ but is not the registered definition. |
| `gates.h_b_band` | The inclusive integer band `[ceil(E − 4σ), floor(E + 4σ)]` the H-b gate applies — `[925, 1184]` at `draws_used` = 10⁷ — written so a reader can check `gates.h_b_null_calibration` against `gates.h_b_observed` by eye. `gates.h_b_sigma` is now the binomial σ and the band is the registration's; the superseded `5σ + 3` Poisson band is recorded in the two rows above and in CX-279. |
| `gates.b_raw_eq_319`, `gates.b_admitted_ge_floor` | The pre-registration's two bank gates, re-evaluated from the header: `b_raw == 319` and `b_admitted >= 120`. Either `false` forces `verdict` to `INCONCLUSIVE`. The sampler itself refuses to draw a pool below the floor (below), so the second can be `false` only in a merge of shards produced some other way. |
| `verdict` | **D1**, read from the Clopper–Pearson interval of `f_hat` at K = 16 **only** — `BULK`, `TAIL-EXTREME`, `COMMON` or `INCONCLUSIVE` — and at `n_pred` = 1000 cross-checked against the registration's raw-count column (BULK 65–935, TAIL-EXTREME ≤ 36, COMMON ≥ 964, INCONCLUSIVE otherwise); a disagreement is an implementation bug and the merge **halts** with `IMPLEMENTATION_BUG` on stderr rather than writing a verdict. Until CX-279 a censored K = 16 median forced this field to `INCONCLUSIVE`, which the registration forbids: D1 is censoring-immune by design. |
| `d2_k16` | **D2**, the median deliverable at K = 16: `UNCENSORED` (fewer than half the predicates have zero hits; the median is a point estimate with its order-statistic CI) or `CENSORED` (at least half have zero hits; the median is censored: `< 1/draws_used` is the detection floor, not a bound, since zero hits do not bound a probability — TR-8 §1; Codex FV-G23-C5#2). It never alters `verdict`. `null` when 16 is not in the ladder. |
| `ensemble_context` | Per K (decimal-string keys): `mean_pairwise_clause_overlap` — the mean of `\|P ∩ Q\|` over all C(`n_pred`, 2) unordered predicate pairs, computed exactly from per-clause draw counts; `expected_overlap_k2_over_b` — the K²/`b_admitted` reference the registration cites beside its abort floor; `family_composition` — clause slots per family across the drawn predicates, summing to K · `n_pred`. Rebuilt from the frozen `predicates/K-<K>` seeds and the admitted bank, so a merge reports it without the shard files carrying it. |

`RESULTS.md` gains the same facts in prose: H, the 4σ band beside the H-b line, the bank gates,
an ensemble-context table, and a final line that states D1 and D2 side by side.

### The bank floor, and two clause templates re-stated

- **`B_admitted < 120` halts before any pool draw.** `--tr8-dof-sampler` writes `bank.json`
  (shard 0 and whole-pool runs; other shards write nothing, so no file is torn) and exits with
  `--tr8-dof-sampler: B_ADMITTED_BELOW_FLOOR: …` on stderr, rc 1, having drawn no predicate and
  no pool. `--tr8-dof-emit-bank` prints and writes the bank as before and exits **5**. Nothing is
  widened, lowered or re-banded to fit: a thinner bank needs a new dated pre-registration.
- **Family E** is the registration's three-valued `sign(popcount(σ[2s]) − popcount(σ[2s−1]))`
  per slot (later minus earlier), compared by equality with King Wen's value. Until CX-279 the
  code computed the boolean `earlier ≤ later`. Both readings are degenerate under the pair-only
  null (the 28 reversal pairs tie), so no instance was ever admitted either way; the registered
  clause is the one the code now computes, and `bank.json`'s E templates read accordingly.
- **Instance I3** is the registration's `sign(Σ_{t=1}^{62} (d_t − d̄)(d_{t+1} − d̄))` over the 63
  seam distances, compared by **equality** (it is a sign in {−1, 0, +1}), computed exactly in
  integers; its template reads `dist_autocorr_lag1_sign == v`. Until CX-279 the slot held the
  raw product sum `Σ d_t·d_{t+1}` compared with `>=`, a different clause with a different
  comparator; it was never admitted on any throwaway calibration. Family I's comparators are
  therefore per instance (`I1`, `I2`, `I4`, `I5` ≥; `I3` ==), exactly as the registration's
  family-I table pins them.

Every item above is pinned by `tests.py::TestTr8PreregConformanceQ932` (ten tests, each red on
the previous code) and by the re-pinned `TestHbBandIsDescribedAsImplemented`; the smoke example
in §EXAMPLES is unchanged and remains an instrument test, not a result.
