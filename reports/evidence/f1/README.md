# TR-11 F1 evidence

Working notes and Python prototypes behind
[TR-11 — Exact counting by symmetry quotient](../../TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md).

Published 2026-08-14. TR-11's working-notes pointer previously said publication relocation was "TBD";
this directory discharges that. Layout follows the [`f11/`](../f11/) convention: notes, scripts, and
run logs together.

## These are point-in-time snapshots — two claims inside them are superseded

The working notes and prototypes here are published **as they were written**, not edited to match
TR-11's current text. That preserves their value as evidence of how the result was reached, but it
means a reader must not take every sentence in them as the project's current position. Two specific
cases, identified by adversarial review on 2026-08-14:

- **`FH1_RESIDUAL_DOMINANCE.md` lines 85–86** — "the minimal exact per-state storage of **ANY** forward
  scheme is the live set". That universal quantifier was **later narrowed**; the note predates the
  narrowing and the scope in TR-11 is the authoritative one.
- **`f3_rung_b0_cleanroom.py` line 48** — "TR-11 §4b **currently** publishes the SORTED index sets".
  This describes TR-11 as it stood **before the v1.8 correction**, which addressed exactly the
  sorted-order issue. The script's `PUBLISHED` dict also carries `None` for n=9 and n=18 — absence of
  a recorded reference value at the time, not a claim that none exists.

Where a snapshot and TR-11 disagree, **TR-11 is authoritative.** Nothing in this directory supersedes
the report.

## Known limitation

`fh1_residual_instrument.py` keeps its sampled budgets in a Python set and picks three of them by set order when their peak values tie.
The budgets are integers drawn from seeded generators, so on one interpreter a run repeats exactly (checked on the `13` instance under two `PYTHONHASHSEED` values). The order is not guaranteed across Python implementations.

## Contents

**Result**

| File | What it is |
|---|---|
| `f1_exact.out` | The headline result: exact \|C1∩C2∩C4\| and the cross-check against the Knuth estimator (ratio 0.999945). |
| `f1_exact.progress.log` | The run's progress/telemetry stream — group self-checks, per-layer canonical-mask counts, mass, timings. **Renamed on publication** from `f1_exact.err`. It is *not* an error log; the original extension would have suggested the run failed, which it did not. |
| `ie_no_budget_full31.out` | The second instrument's run log for \|C1∩C2∩C4\|: `verify.c --ie-count --ie-no-budget` on the full 31-pair instance, run 2026-07-25, 32 lines, as recorded. Its last gate reads `MATCH` against the count in `f1_exact.out`. See [The recount's run log](#the-recounts-run-log). |
| `ie_no_budget_full31.ckpt.p0`, `ie_no_budget_full31.ckpt.p1`, `ie_no_budget_full31.ckpt.p2` | That run's three checkpoint files, one per prime modulus: a header line and 2,048 chunk rows each. |
| `ie_no_budget_full31_rerun.out` | The same recount run again on 2026-12-23 with `./verify` built from this repository's `verify.c`: the same three residues and the same count. |

**Working notes**

| File | What it is |
|---|---|
| `F1_PHASE3_RECONSTRUCTION.md` | Recursion and state math. |
| `F1_ORBIT_QUOTIENT_2026_07.md` | Quotient design and prototype validation. |
| `FH1_RESIDUAL_DOMINANCE.md` | Capping exactness, irreducibility, projections. |

**Prototypes**

| File | What it is |
|---|---|
| `f1_phase1.py`, `f1_phase2.py`, `f1_phase3.py` | The three phases of the orbit DP. |
| `f1_orbit_dp.py` | The orbit-quotient dynamic program. |
| `fh1_residual_instrument.py` | Residual-dominance instrumentation. |
| `f3_rung_b0_cleanroom.py` | Clean-room rung-b0 recomputation. |

## The recount's run log

`ie_no_budget_full31.out` is the log of the full-scale recount that
[METHODS.md](../../METHODS.md)'s canonical-quantities table and TR-11 §10(vi) cite for |C1∩C2∩C4|. It was made on
2026-07-25 by `./verify --ie-count --ie-no-budget` on the full 31-pair instance (the log's `spec=full31@0`). The
mode was committed to `verify.c` the same day (commit `1de24f9c`), and that commit's source prints the banner the
log carries. The log's first and last lines (`=== ATTEMPT 1 START … ===`, `=== ATTEMPT 1 END rc=0 … ===`) were
written by the wrapper that started the run; the 30 lines between them are the tool's output. The file is
byte-for-byte the log as it was kept (sha256
`42eb3d7e5c1c35473ebbda43de3666440d62829973f09d40983c57d53fcd4393`).

What a reader can check from the files alone, and `tests.py` checks on every run:

- each pass's `acc=` value equals the published count modulo that pass's prime;
- the three residues fix one integer below the product of the three primes (Chinese remainder), and it is the
  published count, a multiple of 24;
- in each checkpoint file the 2,048 chunk rows carry the chunk numbers 0 to 2047, each once; their residues add up
  to the pass's `acc=` modulo the prime; and their weights, subset counts and transition counts add up to the log's
  `weightsum=2147483648`, `subsets=93939712` and `transitions=2450933186308`.

Limits, stated. The checkpoint rows have five fields. `verify.c` now writes a sixth, a row hash, and today's
`./verify`, started on a copy of these files, does not take their rows as done: it computes the chunks again. So
the checkpoints are arithmetic evidence, not a resume point. The log shows what the tool printed; it does not by
itself show which source built the binary. Both instruments are project-authored, as TR-11 says.

`ie_no_budget_full31_rerun.out` answers the source question for the present tree. It is the output of
`./verify --ie-count --ie-spec full31@0 --ie-no-budget --ie-threads 8 --ie-checkpoint FILE --ie-expect 757058601340255440651419713405330315358208`,
run on 2026-12-23 with `verify` built by `cc -O2 -o verify verify.c -lz -lpthread -lm` from `verify.c` at commit
`56cd278d` (sha256 `75b54f54c1b30a44934c826e6ad1626daac63c0b879bbd29580790f46b59005f`). It prints the same three residues and the same count as the 2026-07-25 log.
Its checkpoint files are not archived here.

## Running these

The prototypes import from the repository root. On publication their `sys.path` line was changed from a
hardcoded developer path to a resolution relative to each script's own location, so they work from a fresh
clone with no editing. Without that change no reader could have run them, which would have satisfied the
letter of TR-11's artifact-access promise while defeating its purpose.

These are **prototypes**, not the canonical engine. The canonical enumeration lives in `solve.c`; the
analysis ground truth lives in `solve.py`. These scripts document how the exact count was reached and are
published so the result can be checked, not as a supported tool.

## What is not here

Compiled bytecode (`__pycache__`) is deliberately excluded — it embeds absolute build-time source paths
and carries no evidentiary value.
