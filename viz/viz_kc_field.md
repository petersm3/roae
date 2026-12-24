# Visualization — V1, the positional-marginal field (where every pair can sit, exactly)

**The 32×31 heat matrix of exact placement probabilities.** ⚠ The 32 rows contain seven distinct non-pinned marginal profiles plus the identically zero pinned row
— see *"The field has SEVEN distinct non-pinned rows"* below before reading structure into it. ⚠ *(corrected 2026-09-26, Codex VIZ1 F01: this read "only seven distinct", which left out the zero row 0; exact row comparison gives 8.)*
 For every King Wen pair *j* and every
pair-slot in the ordering, the field gives the **exact fraction of the whole compiled superspace**
that places pair *j* in that slot — not a sample, not a projection: a population marginal computed
from every member at once via the compiled f·g ladders. King Wen's own 31 placements are overlaid.

← Back to the [capstone's visual showcase](README.md#king-wens-place-in-the-space-tr-12) · V-family: **V1** · [V2 river](viz_kc_river.md) ·
[V3 spectrum](viz_kc_spectrum.md) · [V4 shells](viz_kc_shells.md) · [V5 grammar](viz_kc_grammar.md) ·
See also [viz_pca.md](archive/viz_pca.md) (the enumerated-slice projections this figure contrasts with)

[![Heat matrix of the exact positional-marginal field over the C1C2C4C5 superspace: 32 rows, one per pair, against pair-slots 2 to 32, with King Wen's own 31 placements outlined along the diagonal.](../reports/figures/fig_tr12_kc_field.png)](../reports/figures/fig_tr12_kc_field.svg)

*V1 as committed, **C1C2C4C5-SUPERSPACE; C3 not imposed**. Click the image for the SVG; the full caption is in [TR-12 §2](../reports/TR12_QUERY_PROGRAM.md#2-visualization-program-v1v5), and this page is the figure's spec.*

## In plain terms

This grid has one row for each of the 32 pairs of hexagrams and one column for each place in the
sequence where a pair can go. Each square's shade is the exact share of all allowed orderings that
put that pair in that place, where "allowed" means obeying four of the project's five core rules
(every rule except the one called C3), a 40-digit number of orderings. Away from the two ends the
shades are close to even, and King Wen's own placements (outlined) carry close to the even share.
TR-12 reports this as a negative result: where a pair sits, taken one place at a time, says almost
nothing about whether an ordering is allowed (§12.5).

## What it shows

Rows are pairs j = 0…31 (pair j is King Wen's hexagrams 2j+1 and 2j+2); columns are pair-slots
s = 2…32, since C4 fixes pair 0 in slot 1. The colour of a cell is P(pair j in slot s), exact over
the superspace. Every column sums to 1 and every non-pinned row sums to 1. King Wen's own cell in each
column is outlined, cyan over a black under-stroke; because the rows are numbered by King Wen's own
pairs, the outline runs down the diagonal by construction, and the cell values are the content, not
the outline's shape. The structure you can see is forced: row 0 is zero (C4), three cells in the
slot-2 column are zero (pairs 4, 6 and 21, by C2), only 16 pairs can close the sequence in slot 32,
and the 31 free pairs share seven distinct rows, their symmetry orbits. The full reading guide is
[How to read it](#how-to-read-it) below.

## What it establishes, and what it does not

- **Establishes.** At the interior slots 3–31 the distribution over the 31 non-pinned pairs is within
  total-variation distance 0.0329 of uniform, and King Wen's own pair at its own slot carries
  0.0299–0.0337 at every interior slot: close to uniform, though the exact cells differ
  ([TR-12 §2](../reports/TR12_QUERY_PROGRAM.md#2-visualization-program-v1v5), V1 caption;
  [§12.5](../reports/TR12_QUERY_PROGRAM.md#125-the-interior-positional-pair-field-is-within-total-variation-00329-of-uniform--the-reading-of-v1-and-it-is-negative)).
- **Does not establish.** Anything about the joint placement pattern, which pairs sit where
  together: flat marginals do not test it, and §12.5 says it is not asked. The space is the
  C1C2C4C5 superspace, so C3 is not imposed and this is not the C1–C5 population. Bands of equal
  rows are forced by symmetry, not discovered. The spec's own limits are in
  [What this figure is allowed to claim](#what-this-figure-is-allowed-to-claim) and
  [What it may NOT claim](#what-it-may-not-claim).

## Provenance

- **Data.** [`reports/tr12/scan/v1_field.tsv`](../reports/tr12/scan/v1_field.tsv), sha256 prefix
  `67514134add5`, which the figure prints in its footer. It was written by the atlas consumer from the
  published n=31 atlas, `runs/20260906_kc_ladders_n31/atlas_n31.json`; the command is under
  [Generation](#generation).
- **Generator.** `fig_tr12_kc_field()` in [`viz/report_figures.py`](report_figures.py), called by
  `tr12_figures()`. It reads the table and draws it, with no analysis, and refuses a table that is
  not the complete 32×31 grid of probabilities the spec names (`FIGURE_SHAPE=FAIL`).
- **Regenerate.** The whole set, `cd reports/figures && python3 ../../viz/report_figures.py`, or
  this figure alone:

  ```bash
  cd reports/figures && python3 -c "import sys; sys.path.insert(0, '../../viz'); import report_figures as r; sys.exit(r.fig_tr12_kc_field('../tr12/scan/v1_field.tsv', n=31) is False)"
  ```

- **Toolchain.** matplotlib 3.11.0 and numpy 2.4.4. Under that pin the documented command reproduced
  the committed PNG byte for byte on 2026-09-29, with all twelve report figures (CX-233); see
  [Reproduce the figures](README.md#reproduce-the-figures).
- **Tokens.** `TR12_V1=PASS` in [`reports/tr12/VERDICTS.txt`](../reports/tr12/VERDICTS.txt);
  `POSITIONAL_TV_FROM_UNIFORM_MAX_INTERIOR=0.0329` and
  `KW_PAIR_SHARE_AT_OWN_SLOT_MIN_MAX_INTERIOR=0.0299,0.0337`, printed by
  `python3 solve.py --atlas-probe runs/20260906_kc_ladders_n31/atlas_n31.json` (TR-12 §12.9).

## Review history

- **2026-09-23.** First rendered at n=31 (TR-12 §2).
- **2026-09-26, Codex figure review VIZ1, checked by Fable.** The spec said the rows held "only
  seven" profiles, leaving out the zero row, and a caption called King Wen's pair "indistinguishable"
  from the others (F01, F02); both corrected, CX-191. Text below the 12-px floor redrawn (F18),
  CX-192.
- **2026-09-28, Codex visualization review, triaged by Fable.** The grid checks took their
  dimensions from the rows they checked (Q-892), CX-226. The title used k for both slot and layer, the
  row axis gave no way to find a row's hexagrams, and the cyan outline measured 1.89:1 on the
  brightest cell; the axes now name slot and pair, the outline is two-tone, and a note states the
  seven rows, CX-227. The probability column is checked as probabilities, CX-228.
- **2026-09-29.** The figure is shown at the top of this page, and these summary sections were added
  as part of the [capstone's visual showcase](README.md) (CX-233).

*The rest of this page is the figure's specification and drafting record, kept as written, with its
dated corrections in place.*

## Status (2026-08-22)

| Piece | Instrument | State |
|---|---|---|
| Layer-by-layer RAW positional marginals | `solve --kc-scan FDIR GDIR OUT.json --kc-raw` | **EXISTS** (source + binary, verified) |
| Internal gates (per-layer flow = N, raw row sums = N) | inside `--kc-scan` | **EXISTS**, printed as `gates` in the atlas |
| n=9 brute-force cross-check | `solve --kc-scan-selftest` | **EXISTS** (`PASS (0 failures)`) |
| Full-31 f and g ladders | Stage F / Stage G | **BUILT** — the n=31 atlas exists and the committed `reports/tr12/scan/v1_field.tsv` was emitted from it; re-rendering needs no ladder. ⚠ *Updated 2026-09-24: this read "NOT YET BUILT — no full-31 atlas exists".* |
| Atlas JSON → figure TSV | `python3 solve.py --atlas-queries ATLAS.json --atlas-out DIR` | **EXISTS** (n=9 brute-force gated: `--atlas-selftest`, `ATLAS_CONSUMER=PASS`) |

The full-31 figure cannot be rendered until Stage F **and** Stage G have landed and a
`--kc-scan … --kc-raw` pass has run. Everything below is exercised today at n=9 against the
committed reference atlas.

## The quantity plotted

Let **SUPER** = C1 ∩ C2 ∩ C4 ∩ C5 (the compiled walk superspace; C3 is **not** applied) and let
`N = |SUPER|` be its exact walk count — the `N_total` field of the atlas, equivalently
`solve --kc-count FDIR`.

Index the ordering by its **32 pair-slots** (slot 1 … slot 32). C4 pins pair 0 (King Wen hexagrams
1 and 2) to slot 1, so a walk consists of **31 free placements**, indexed by the ladder layer
`k = 0 … 30`; layer *k* is the transition from depth *k* to depth *k+1* and fills **pair-slot k+2**.

For a global pair index `j ∈ {0,…,31}` (pair *j* = the King Wen pair `(KW[2j], KW[2j+1])`, i.e.
hexagrams 2j+1 and 2j+2 in the traditional 1-based numbering) the plotted cell is

```
M[k][j] = # { w ∈ SUPER : w places pair j at pair-slot k+2 }          (exact, 192-bit integer)
P[k][j] = M[k][j] / N                                                 (the plotted value, in [0,1])
```

`--kc-scan` computes `M[k][j]` as the f·g join over the compiled layers,

```
M[k][j] = Σ_{states s at layer k} Σ_{admissible choices c at s placing raw pair j}  f(s) · g(s∘c)
```

G-expanded to raw pair identities: each canonical mask is expanded over its orbit under the
order-24 canonicalisation group, deduplicated by distinct raw transition image, and the mass
credited to the raw pair the orbit element maps the quotient slot to. `f(s)` = number of valid
prefixes reaching state *s*; `g(s)` = number of completions from *s*; their product is the exact
number of full walks through the edge.

**The matrix is 32 rows × 31 columns.** Row `j = 0` is **identically zero** — pair 0 is placed at
slot 1 by C4, before layer 0 exists. It is kept in the figure so the row index reads as the pair
index, and its zero row is itself a reader-side gate.

**`P` is doubly stochastic.** Every column sums to 1 (each walk makes exactly one placement per
layer) and every non-pinned row of a pair in the space sums to 1 (each walk places each such pair exactly once; at reduced n the pairs outside the subset are all-zero rows). Both are
checkable from the TSV; the per-column identity is additionally gated inside the engine.

### 🔴 The field has SEVEN distinct non-pinned rows, not 32 — read the shape accordingly

A 32×31 heat map invites the reading that there are 32 independently-behaving pairs. There are not.
**SUPER is G-closed**, so two pairs in the same orbit are exchanged by a group element that maps
solutions to solutions — their positional marginals are therefore **equal at every slot, exactly,
not approximately**. The engine prints the decomposition itself in its own group self-check:

```
pair-orbits of the 31 free pairs:  3:[3,7,11]  3:[4,6,21]  3:[13,14,30]  4:[5,8,26,31]
                                   6:[1,9,17,19,22,25]  6:[2,12,16,18,24,28]  6:[10,15,20,23,27,29]
```

**Seven orbits, sizes {3,3,3,4,6,6,6}.** So the field's 992 cells carry **7 rows** of population
information, replicated into 31, plus the identically zero row of the C4-pinned pair 0 (8 distinct rows in all). Measured on real atlases: **n=9 → 3 distinct rows** (sizes
`[3,3,3]`), **n=13 → 3** (`[3,4,6]`), each a union of whole orbits.

⚠ **Two consequences for how this figure is read and captioned.**
1. **Bands of identical rows are forced by symmetry, not discovered.** A viewer who reads
   clustering into them is reading the group, not the data.
2. **Any "pair *j* behaves unusually" claim is really a claim about *j*'s ORBIT** — and applies
   identically to every other member of it. There are at most 7 such statements available, not 32.

Gated, not merely asserted: `solve.py:atlas_orbit_columns()` fails the atlas if the number of
distinct rows is not a union of whole published orbit sizes. It catches what the internal
sum-to-N gate cannot — a **sum-preserving** move of one unit between two pairs of the same orbit
leaves every layer summing to N exactly, and the orbit check still FAILs.

🔴 **Two corrections to that sentence, 2026-09-04** (Codex review MQ1 §2b):

1. **It did not run at full-31 until now.** Its only call site was inside `--atlas-selftest`,
   which refuses `n > 13` ("brute force is a reduced-n gate") and returns *before* reaching it,
   and `--atlas-queries` never called it. So the guard this page cites ran at every size except
   the one where the field is published. It is now emitted by `--atlas-queries` at n = 31 as
   `TR12_A5_ORBIT_COLUMNS` (`--atlas-select a5`).
2. 🔴 **AND IT CHECKED NO INVENTORY UNTIL 2026-09-10.** Measured by an external round: a field
   carrying only `{pair3, pair7, pair11}` PASSED both A-5 checks, because the producer emits
   `marginal_raw` SPARSELY -- non-zero cells only -- so the inventory is the union over layers and
   nothing required that union to be complete. Worse, a pair that was *invalid* came back as
   `SKIP:no-raw`, which says *"we have no data for this pair"* -- the opposite claim. At n = 31 the
   union must now be the whole 31-pair set, and invalid is distinguished from absent.
3. **It checks group SIZES, not membership.** The multiset of equal-column group sizes must be a
   union of whole published orbit sizes; *which* pairs sit in which group is not examined. A
   swap of two pairs drawn from two **different orbits of the same size** leaves that multiset
   unchanged and passes. So this is a guard against orbit-equality being *broken*, not against
   pair identities being *permuted* among equal-sized orbits. Membership is checked by a second
   consumer gate in `solve.py`, which derives the pair-orbit partition itself and requires two pairs to share a column exactly when they share an orbit,
   so `--atlas-select v1,a5` emits both `TR12_A5_ORBIT_COLUMNS` and `TR12_A5_ORBIT_MEMBERSHIP=PASS` (below); `v1` alone runs neither. *(Q-901, 2026-09-28: this said membership "is owed".)*

### The King Wen overlay — and the labelling artifact it hides

King Wen's own placements are marked on the field. **They lie on the main diagonal, and that is a
labelling artifact, not a finding**: the global pair index is *defined* by King Wen's own pairing
order, so King Wen places pair `k+1` at slot `k+2` for every *k*. The diagonal shape carries no
information. What carries information is the **value of the field on that diagonal** — how much of
the superspace agrees with King Wen at each slot — read against the rest of that column.

## Input TSV

`reports/tr12/scan/v1_field.tsv` — tidy (long) format, `31 × 32 = 992` data rows at full-31, tab-separated:

| Column | Type | Meaning |
|---|---|---|
| `k` | int, 0…30 | ladder layer (the atlas's `layers[].k`) |
| `slot` | int, 2…32 | pair-slot filled at this layer = `k + 2` |
| `pair` | int, 0…31 | global pair index; pair *j* = `(KW[2j], KW[2j+1])` |
| `mass` | decimal **string** | `M[k][j]`, exact 192-bit integer — parse with Python `int()`, never `float()` |
| `p` | float | `M[k][j] / N`, the plotted value (display precision only) |
| `kw` | 0/1 | 1 iff this cell is King Wen's own placement (`pair == k + 1` at full-31) |

Long format is deliberate: the masses are 192-bit decimal strings and do not survive a dense
numeric matrix. The plotting step pivots `p` into a 32×31 array and never re-derives anything.

## Generation

**Rehearsal at n=9 (sub-second, runs today, local):**

```bash
# run from the repository root (solve.c and solve.py live there)
B=/tmp/kcbuild-$$; mkdir -p $B
gcc -O2 -pthread -fopenmp -o $B/solve solve.c -lm -lz
A=$B/n9; mkdir -p $A/f $A/g
$B/solve --kc-build   $A/f --f1-pairs 9
$B/solve --kc-g-build $A/g --f1-pairs 9
$B/solve --kc-scan    $A/f $A/g $A/atlas.json         # RAW marginals are automatic at n ≤ 13
$B/solve --kc-scan-selftest                           # expect: PASS (0 failures)
```

**Full-31 (run once, 2026-09; repeating it needs the f/g ladders mounted — re-rendering does not):**

```bash
solve --kc-scan FDIR GDIR reports/tr12/scan/atlas.json --kc-raw --kc-tdir TDIR [--kc-ooc] [--kc-cache-mb MB]
```

`--kc-raw` is **required at full-31** — RAW-frame marginals are emitted automatically only at
n ≤ 13, and at full-31 the G-expansion is the priced part of the pass. Without it a full scan above n = 13
is refused (exit 2, `KC_SCAN_RAW=REFUSED`) and writes no atlas; an older atlas that carries only `marginal_quotient` **must not** be plotted as this field (see [What it may NOT claim](#what-it-may-not-claim)).

**Atlas JSON → TSV** — the atlas consumer (`solve.py`, the single-file rule's Python home).
Pure re-shaping; the only arithmetic is the division by `N` that the figure plots, and it is done
on exact 192-bit integers, never on floats:

```bash
python3 solve.py --atlas-queries runs/20260906_kc_ladders_n31/atlas_n31.json --atlas-out reports/tr12 --atlas-select v1,a5
#   writes reports/tr12/scan/v1_field.tsv and the TR12_V1=, TR12_A5_ORBIT_COLUMNS= and
#   TR12_A5_ORBIT_MEMBERSHIP= lines in reports/tr12/VERDICTS.txt
```

⚠ *Corrected 2026-09-25 (Q-699, V3A-141#1): this command read `--atlas-select v1`. Selectors are
independent, and the A-5 orbit gates run only when `a5` is selected, so `v1` alone never checked the
orbit structure this page says the field shows. Executed on the committed atlas: `v1` alone writes
only `TR12_V1=PASS`. `v1,a5` adds `TR12_A5_ORBIT_COLUMNS=PASS` (31 pairs → 7 columns, group sizes
[3, 3, 3, 4, 6, 6, 6]) and `TR12_A5_ORBIT_MEMBERSHIP=PASS`. Both runs write a `v1_field.tsv` that is
byte-identical to the committed `reports/tr12/scan/v1_field.tsv`.*

**The full-31 atlas is in this repository:** `runs/20260906_kc_ladders_n31/atlas_n31.json`
(5,978,126 B, 31 layers, raw sha256 `9d6ba3d2b1a860b1992c3306191d228c49787c44f1d0366d23e6798b63210558`),
and the command above reads it. It re-derives `reports/tr12/scan/v1_field.tsv` with no ladder mounted;
`python3 solve.py --atlas-probe runs/20260906_kc_ladders_n31/atlas_n31.json` checks the file first
(`ATLAS_PROBE=PASS`). The output path in the `--kc-scan` line above is where a **rebuild** from the
ladders would write a fresh atlas; the ladders themselves are not distributed.

Gated at n=9 against the committed reference atlas by
`python3 solve.py --atlas-selftest ATLAS.json --atlas-walks WALKS.txt`, which re-derives every
cell of this TSV from the explicit 26,112-walk enumeration and prints `ATLAS_CONSUMER=PASS`.


**TSV → figure:** `viz/report_figures.py` (`fig_tr12_kc_field`), a `matplotlib` `imshow` of the
pivoted `p` column with the `kw == 1` cells marked. Per the standing rule the plotting step reads
the TSV and does nothing else — **no analysis logic in `viz/`**.

Outputs: the committed image is `reports/figures/fig_tr12_kc_field.{png,svg}`; the renderer writes to its working directory and
nothing is mirrored (Q-901, 2026-09-28: this named a per-run copy that does not exist); the TSV is committed alongside as evidence.

## How to read it

- **A bright cell** = a large share of the entire superspace puts that pair in that slot.
- **Read down a column** (fixed slot): the distribution over which pair occupies that slot. A flat
  column means the slot is nearly unconstrained; a peaked column means the constraint system
  concentrates that slot on a few pairs.
- **Read along a row** (fixed pair): where in the ordering that pair can live. Every non-pinned row is also a
  probability distribution (it sums to 1; pair 0's row is zero), so a tight row means a pair is positionally pinned by
  C1/C2/C5 alone.
- **Read the King Wen diagonal against its own column**: is King Wen's choice at slot *k+2* a
  high-mass or a low-mass cell of that column? This is the only comparison the figure supports —
  and it is a *marginal* one, position by position, not a joint statement about the ordering.
- **Left-to-right structure**: only the two end slots are restricted: slot 2 admits 28 of the 31 free pairs
  (C2 excludes pairs 4, 6 and 21 there) and slot 32 admits 16 (the wrap predicate, TR-12 §12.1); every
  interior slot 3–31 admits all 31 and is within total-variation 0.0329 of uniform.

## What this figure is allowed to claim

1. **Exact positional marginals over the whole superspace.** Every number is an exact integer
   divided by an exact integer — no sampling, no enumeration slice, no estimator. This is precisely
   what the [PCA figures](archive/viz_pca.md) *cannot* do: those project an enumerated budget-limited slice
   (the d3 560T canonical), this one is the population.
2. **Per-slot and per-pair positional freedom** under C1 ∩ C2 ∩ C4 ∩ C5, stated as exact
   probabilities.
3. **Where King Wen's individual placements sit within their own columns**, marginally.

## What it may NOT claim

- **Nothing about C3, and nothing about C15.** The compiled space is C1 ∩ C2 ∩ C4 ∩ C5. `--kc-scan`
  has no `--kc-c3-max` axis. Every caption must carry the space label
  `C1C2C4C5-SUPERSPACE`; "the space of valid King Wen orderings" is the wrong label for this figure.
- **No joint statement.** Marginals do not multiply. A King Wen diagonal sitting in high-mass cells
  at every slot says nothing about how much mass the *combination* has. ⚠ **That quantity is NOT
  `1/N`, and this bullet said it was until 2026-09-05 (QSET finding 7).** The cells of this figure
  are defined **orientation-free** (see the definition above), so the mass they jointly select is
  King Wen's whole **orientation fiber**, not the single oriented walk. The fiber is
  **1,720,320** walks — `python3 verify.py --recount-fiber` re-derives it from King Wen's own pair
  sequence and prints `C4-oriented fiber (opening 63,0) published 1,720,320 ours 1,720,320 MATCH`
  — so the joint mass is `1,720,320 / N`, off by that factor from what this bullet claimed.
  `1/N` is the mass of one **oriented** walk, which is what [V4](viz_kc_shells.md) decomposes and
  what V4's `Π p_i = 1/N` gate correctly checks; it is not this figure's quantity.
- **The diagonal is not evidence.** Pair indices are King Wen's own; a diagonal overlay is forced by
  the labelling. Do not describe it as structure.
- **No claim about the quotient marginals.** `marginal_quotient` in the atlas is orbit-weighted in
  the canonical frame; its `q*` labels are **not** pair identities and are meaningless as a
  pair × slot field. The atlas's own `frames` field says so; honour it.
- **No "King Wen is unusual/typical" verdict from this figure alone.** Every column sums to 1 over
  32 pairs, so a "typical" cell sits near 1/31 by construction; distinguishing claims need a
  pre-registered null, not a heat map.

## Verification gates

Printed by the engine into `gates` in the atlas, and re-checkable from the TSV:

| Gate | Where |
|---|---|
| per-layer orbit-weighted flow == N (all layers) | `gates.per_layer_flow_eq_N` |
| raw marginal row sums == N (all layers) | `gates.raw_marginal_sums_eq_N` (`"not-emitted"` without `--kc-raw` — and since 2026-09-12 `solve.py atlas_load` REFUSES that string rather than accepting it beside `fails: 0`, Q-560) |
| per-layer class row sum == N | `gates.class_row_sums_eq_N` (2026-09-08; the class frame, not the frame this figure plots) |
| per-layer quotient marginal row sum == N | `gates.quotient_marginal_sums_eq_N` (2026-09-08) — the quotient frame this figure must not be fed from, above; the gate is a total, so it is blind to mass moved between slots |
| `Σ_k cls[k][d]` == `b0[d] · N` | `gates.class_column_sums_eq_b0_N` (2026-09-08) — the only gate in the set that sees a mass-preserving rearrangement, and it does so in the CLASS frame only; in the raw pair frame this figure plots, `tail_checks.vertical_raw_eq_N` (a sibling object of `gates`) checks each free pair's mass across layers against N (and 0 for excluded pairs) when raw marginals are enabled, report-only by default |
| branch masses sum == N | `gates.branch_masses_sum_eq_N` |
| n=9 exhaustive brute-force cross-check of the whole extractor | `solve --kc-scan-selftest` |
| **reader-side:** every column of `p` sums to 1.0 | `awk -F'\t' 'NR>1{s[$1]+=$5} END{for (k in s) print k, s[k]}' reports/tr12/scan/v1_field.tsv` |
| **reader-side:** every row with any nonzero mass sums to 1.0, and there are exactly as many of them as layers; every other row (pair 0, and at reduced n each pair outside the subset) is all-zero (⚠ *corrected 2026-09-25, Q-699, V3A-141#2: this read "every non-pinned row of `p` sums to 1.0 — same with `$3` as the key", which rejects a correct reduced-n table. Executed at n=9 (`--kc-scan` → `--atlas-queries --atlas-select v1,v5`): 32 rows, 23 all-zero, 9 summing to 1 over 9 layers, so the old gate flagged 23 rows on a correct artefact*) | `awk -F'\t' 'NR>1{s[$3]+=$5; nz[$3]+=($4!="0"); K[$1]=1} END{nk=0; for (k in K) nk++; one=0; bad=0; for (j in s) {if (!nz[j]) continue; if (s[j]>1-1e-9 && s[j]<1+1e-9) one++; else {print "ROW_SUM", j, s[j]; bad=1}} if (one!=nk) {print "ROWS_EQ_1", one, "LAYERS", nk; bad=1} print (bad ? "ROW_GATE=FAIL" : "ROW_GATE=PASS")}' reports/tr12/scan/v1_field.tsv` (must print exactly `ROW_GATE=PASS`) |
| **reader-side:** row `pair == 0` is identically zero | `awk -F'\t' '$3==0 && $4!="0"' reports/tr12/scan/v1_field.tsv` (must print nothing) |

A figure whose TSV fails any of these is not publishable — the gate failure, not the picture, is
the result.

**Named keys are not a count of gate families.** The published atlas is schema version 2: its
`gates` object holds **14** named checks plus `fails`, and `tail_checks` holds **five** named checks
plus `fails` (counted in `atlas_n31.json`; Q-901, 2026-09-28: this said "seven advertised keys"). Those are emitted-field counts, not the engine's internal gate families. A named
`gates` value that ran collapses to `"see fails"` if *any* gate failed, named or not — coarse, but never
a false positive. Read `fails` first. There is deliberately **no** vertical `quotient_marginal`
gate: `kc_flookup` re-canonicalises with `f1_canon` on every lookup, so `q` indexes *this* layer's
canonical mask and is not the same slot at `k+1`; the layer-summed quotient marginal has no closed
form and must not be asserted. Full accounting in
[SOLVE_C_CLI.md](../documentation/SOLVE_C_CLI.md).

## Where the files live

- **This doc:** `viz/viz_kc_field.md`
- **Generator (TSV → figure):** `viz/report_figures.py`
- **Evidence TSV:** `reports/tr12/scan/v1_field.tsv` (committed with the figure)
- **Atlas JSON:** `runs/20260906_kc_ladders_n31/atlas_n31.json`, schema `roae-kc-scan-atlas` version 2 (Q-901: this read v1)
- **Figures:** `reports/figures/fig_tr12_kc_field.{png,svg}` (committed). The renderer writes to its working directory, and nothing is
  mirrored: no per-run copy under `runs/<run-id>/viz/` exists; render into a scratch directory to compare (Q-901, 2026-09-28).

Figures are never inlined into `viz/` itself — see [README.md](README.md).

## Related

- [SPECIFICATION.md](../documentation/SPECIFICATION.md) — C1–C5, the pair construction, and the
  forced within-pair / between-pair distance multisets.
- [BRANCHES_EXPLAINED.md](../documentation/BRANCHES_EXPLAINED.md) — first-level branches (the
  56 admissible first placements that make up layer 0 of this field).
- [SOLVE_C_CLI.md](../documentation/SOLVE_C_CLI.md) — the `--kc-*` family; full semantics for
  `--kc-scan` live in the KC/KC-H module headers in `solve.c`, per the `--kc-*` convention.

---

*Specification per TR-12 §2 (V1). Nothing here is claimed novel: this is a marginal-probability heat
map over a counting DP — standard knowledge-compilation practice (cf. Darwiche & Marquis's query
taxonomy) rendered with `matplotlib`. The contribution is exactness and the space labelling.
Developed with AI assistance (Claude, Anthropic); corrections invited.*
