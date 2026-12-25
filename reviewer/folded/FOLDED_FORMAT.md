# The folded f/g/t catalog: file format and identity

Formats documented: **`F1FDLAY2`**, **`F1FDGAL2`**, **`F1FDTLY2`** (folded f, g and t layer files),
**`F1FDTMK2`** (t mark files), **`F1FDERW1`** (empty-row lists), **`FOLDED_UNIVERSE_v1`** (the catalog's universe
file), the three folded store manifests, the per-layer done records, and the two published hash lists
`FOLDED_MANIFEST.tsv` and `FOLDED_FILES.tsv`. Companion to
[F1C5_LAYER_FORMAT.md](../../documentation/F1C5_LAYER_FORMAT.md) and
[GT_LADDER_FORMAT.md](../../documentation/GT_LADDER_FORMAT.md), which define the 15 TB f, g and t ladders and the
shared file container. Read those first. Where this page says "as in the 15 TB format", it means exactly what those
pages say.

Source of truth: the folded-catalog section of `verify.c` at the build commit named in
[REFERENCE_WORKSTATION.md](REFERENCE_WORKSTATION.md) section 4 (the whole file's sha256 there is
`161a456160a76ac030b7556cba752556c9fba191df403ad537173b7733224368`; the reference workstation ran the same section and dispatch line inside a `verify.c` with sha256
`f6612f598d55961b9b39cc6631ca48729a70a5f2481992fc4caf23136b71c927`; modes `--fold-build-f`, `--fold-build-gt`,
`--fold-cut`) for the row streams, the digests and the checks; and, for the stored files, the store program: public
`solve.c` at commit `8af5e55c8eed` with [`solve_fold_r1.patch`](solve_fold_r1.patch) applied (patched source sha256
`2cc4aec66381b576da4feca388991a42e0cd438bd8b59387ee07ea2b0df42374`). If anything here fails to match the bytes of a real
catalog, that mismatch is a finding: report it, do not patch around it.

## In plain words

The project keeps three very large tables, called the f, g and t ladders. They hold exact counts about the ways to
order the 64 hexagrams under the project's rules. Stored in full, the three take about 15 TB. Many of their rows are
copies of each other: if you reorder and flip the lines of every hexagram in one of a fixed set of ways, the counts
do not change. The folded catalog keeps one copy of each such family of rows, in the same compressed file layout as
the full tables. That brings the three tables down to 3,639,977,581,054 bytes (about 3.64 TB) in 224 files. This page says what every
byte of those files means, so that anyone can write their own program to read them and check them against the
published fingerprints of the full tables.

## 1. Why this page exists

The hash lists in [`runs/20261130_folded_ladders_n31/`](../../runs/20261130_folded_ladders_n31/README.md) let a
holder of the folded files check them. They say nothing about what the bytes mean. This page does. It is written so
that a reader can be built from it alone, without reading `verify.c` or `solve.c`. A reader written that way is the
strongest test this page can get, as it was for the 15 TB format pages.

## 2. Where the space goes

| stage | 15 TB form, stored bytes | folded form, stored bytes | folded files |
|---|--:|--:|--:|
| f | 3,293,894,509,534 | 2,026,108,647,337 | 64 |
| g | 8,274,432,288,476 | 1,058,577,276,434 | 64 |
| t | 3,483,654,585,228 | 555,291,657,283 | 96 |
| all | 15,051,981,383,238 | 3,639,977,581,054 | 224 |

The 15 TB column counts 65 files per stage: 32 layer files, their 32 small statistics files and one manifest. The
folded column counts the 224 files of the hash lists.

Two things make the folded files small, and neither is enough alone.

1. **The fold.** The folded catalog stores one copy per family of states (section 4), so it stores fewer entries.
   Its f layers keep the same 93,939,712 masks as the 15 TB f layers, but hold 296,425,240,523 entries against
   526,496,343,563. Its t layers hold 73,065,911,174 entries against the same 526,496,343,563 (the 15 TB t ladder has
   f's layout). These folded counts include stored zero values (section 5).
2. **Compression.** Every layer file is cut into blocks of 65,536 entries, and each block is compressed with zlib at
   level 6, exactly as in the 15 TB files. The folded layer files hold 515,638,196,892 entries in all; their keys and
   values alone take 28 bytes each, 14,437,869,512,976 bytes before compression.

So without compression the folded entries alone would take about 14.4 TB, and compression without the fold is the
15.05 TB form. Both together give 3.64 TB.

## 3. The frame: pairs, masks, budget

| item | definition |
|---|---|
| hexagrams | integers 0..63 (6 bits, one per line) |
| King Wen pairs | `KW[64]`, the pair table of [SOLUTIONS_FORMAT.md](../../documentation/SOLUTIONS_FORMAT.md); pair p = {KW[2p], KW[2p+1]}, p = 0..31 |
| anchor | pair 0 = {63, 0}. `START` = 0 is its exit (`start_exit` = 0). Pair 0 is never in the universe |
| universe | the pair list `pl`: n distinct pair indices in 1..31. The published catalog has n = 31 and `pl` = 1,2,...,31 |
| bit frame | bit u of a mask is the u-th pair of `pl` (u = 0..n-1); `pa[u] = KW[2·pl[u]]`, `pb[u] = KW[2·pl[u]+1]` |
| mask | u32, the set of placed pairs. Layer k holds masks with k bits set |
| `lasts_of(m)` | m = 0: {START}. Otherwise every hexagram of every placed pair: {pa[u], pb[u] : u in m} |
| budget `b0` | 5 counts, for steps of Hamming distance 1, 2, 3, 4 and 6 (classes c = 0..4). Distance 5 is forbidden. The counts sum to n. For n = 31: `2,8,13,7,1` |
| rid | mixed radix: `rad[0] = 1`, `rad[c+1] = rad[c]·(b0[c]+1)`, `RR = rad[5]`. Digit c of a rid is `(rid / rad[c]) mod (b0[c]+1)`, the steps of class c used. The rids of level k have digit sum k; `blist[k]` lists them ascending, `nb[k]` of them |
| slot parity | `bodd = (digit0 + digit2) mod 2` (classes 0 and 2, distances 1 and 3, are the odd ones) |
| row parity | `rowpar(m, l) = (popcount(l) + popcount(START) + Σ_{u in m} popcount(pa[u] XOR pb[u])) mod 2` |
| parity slots | a row of parity w at layer k holds the level-k rids with `bodd` = w, ascending: `plist[k][w]`, `npar[k][w]` of them; `srid[k][w][j]` is the j-th |

Why parity slots are enough for f and t: a prefix that reaches (m, last) has travelled a total distance with the
parity of popcount(last). The steps inside the placed pairs are fixed by m. Of the budgeted steps only classes 0 and
2 are odd. So the parity of digit0 + digit2 is fixed by (m, last): it is rowpar(m, last). f is zero on every other
slot at every state a prefix reaches, and so is t, which is stored only where f is not zero. g is different: the 15 TB g ladder also
stores states no prefix reaches ([GT_LADDER_FORMAT.md](../../documentation/GT_LADDER_FORMAT.md), "Stored domains"),
so folded g rows keep every slot (section 5).

## 4. The fold: the 384 moves and the 48

**The 384.** A move is a map h on hexagrams: a permutation of the 6 bits, then an XOR with a constant. The fold uses
every such map that sends every King Wen pair to a King Wen pair. There are exactly 384, and the programs check that
count when they build the list. Each one keeps the Hamming distance between any two hexagrams.

**The 48 (for f).** The moves with h(0) = 0. They also fix 63 and pair 0. A run requires that they map the universe
onto itself.

**f canonical form.** For a mask m: `C = min over the 48 of h(m)` (h acts on a mask through the pairs).
`LT[x] = min of h(x)` over the maps h with h(m) = C. A stored f row has C canonical (C is its own minimum) and
l = LT[l], with l in lasts_of(C).

**g and t canonical form.** The moves act on the **remaining** set R = FULL XOR m (FULL = 2^n − 1). A move is
*applicable* to R when every pair of R maps to a pair of the universe (never to pair 0, never to a pair outside
`pl`). Then `C = min over applicable h of FULL XOR h(R)`, and `LT[x] = min of h(x)` over the applicable h with
FULL XOR h(R) = C. The applicable moves are not a group, but "reachable by an applicable move" is an equivalence
relation, so the minimum is well defined.

**Why the 384 for g and t, and the 48 for f.** g and t depend only on the remaining pairs, the current hexagram and
the remaining budget. An applicable move turns a way to finish into a way to finish, of the same distance classes,
so it keeps g and t. f depends on the path from the fixed start, so only moves that fix hexagram 0 keep it.

## 5. Rows: the layer stream

A layer is a sequence of **rows**, strictly ascending by a u64 key. The builders write it as numbered segment files
whose concatenation in name order is the layer. This row stream defines the layer's identity (section 7).

| kind | row bytes | slots NS |
|---|---|---|
| f | u64 key, NS × 24-byte values | `npar[k][rowpar(C,l)]` (parity slots) |
| g | u64 key, NS × 24-byte values | `nb[k]`: every level-k rid, ascending, both parities |
| t | u64 key, NS × 24-byte values, NS × u32 marks | `npar[k][rowpar(C,l)]` (parity slots) |

- key = `C << 8 | l` (C the canonical mask, l the representative last). Values are unsigned 192-bit little-endian
  integers (3 × u64 LE, low word first). Marks are u32 LE. In an f or t row, slot j is the rid `srid[k][w][j]`; in a
  g row, slot j is `blist[k][j]`.
- **Zero values are kept** inside a stored row. Only whole rows are present or absent.
- An f row with NS = 0 is the bare 8-byte key (in the published catalog: 4 rows, all in f31). A stored t row always
  has a marked slot, so it is never bare. There are no bare-key g rows (nb[k] ≥ 1).

**Which rows exist.**
- **f:** every (C, l) with C a 48-canonical mask of popcount k and l a representative last in lasts_of(C). At k = 0
  the single row (0, START). Rows whose values are all zero are stored. So every 48-canonical mask of the layer has
  at least one row, and the f mask list is the complete canonical mask list.
- **g:** every (C, l) with C 384-canonical, l = LT[l], l not a hexagram of a remaining pair, and some applicable move
  sending l to a hexagram of a universe pair (k ≥ 1) or to START (k = 0). That is, the family has a **genuine**
  member. A family may contain members that are not states of the 15 TB ladders, and the representative may be one
  of them; the row is kept when some member is genuine.
- **t:** the g row set, restricted to rows with at least one mark above 0.

**The t mark.** For a t slot (row (C, l), rid), the mark is the number of unfolded f states of the family (each
48-canonical mask and each genuine last) with f > 0 at that rid. t is stored on marked slots only: t = 0 on unmarked
slots, and every t on a marked slot is at least 1. The marks are needed: a family can hold members with f = 0, and
the 15 TB t ladder has no entry there.

## 6. The stored catalog

### 6.1 Layout

```
FOLDED_UNIVERSE.txt
f/  f1c5_manifest.txt  f1c5_layer_KK.bin  f1c5_erows_KK.bin
g/  g_manifest.txt     g_layer_KK.bin     g_erows_KK.bin
t/  t_manifest.txt     t_layer_KK.bin     t_erows_KK.bin     t_marks_KK.bin
```

`KK` is the layer, zero-padded to two digits (00..31). The 224 files of the published hash lists are the layer,
empty-row and mark files: 32 + 32 for f, 32 + 32 for g, and 32 + 32 + 32 for t. `FOLDED_UNIVERSE.txt` and the
three store manifests are not in the hash lists. Their whole text is given below. A built catalog also holds the
per-layer done records (section 8) and, once it has been indexed, `reader_index/` (section 10).

**`FOLDED_UNIVERSE.txt`**, five lines: `FOLDED_UNIVERSE_v1`, `n=31`, `pl=1,2,...,31` (written out in full),
`b0=2,8,13,7,1`, `start_exit=0`.

**Store manifests** `<pfx>_manifest.txt` (`pfx` = `f1c5`, `g`, `t`): first line `<pfx>_manifest_v1`, then `n=`,
`start_exit=0`, `pl=`, `pl_hash=` (the FNV-1a-64 word hash of F1C5_LAYER_FORMAT.md, 16 hex digits; `da2d4756d0535d0e`
for the published universe), `b0=`, `last_complete_k=` (n for f, 0 for g and t), and one more line,
`folded_format=FOLDV2 (Q-1131 G4b)`. That last line is a label only. The text in parentheses is an internal work
label. It stays because the store program writes this line, and the store program's patch gives, byte for byte, the
source that was built and run (section 13). The reader and the two unfold programs carry the same line and are
published the same way.

### 6.2 The layer file

`<pfx>_layer_KK.bin` is one ladder v2 file, written by the same container code as the 15 TB files:

```
header (72 B) | masks[nm] u32 | off[nm+1] u64 | kidx[nblk+1] u64 | vidx[nblk+1] u64 | key blocks | value blocks
```

| header field (offset, size) | folded value |
|---|---|
| magic (0, 8) | `F1FDLAY2` (f), `F1FDGAL2` (g), `F1FDTLY2` (t) |
| version (8, 4) | 2 |
| n, k, start_exit (12, 16, 20) | n, layer k, 0 |
| pl_hash (24, 8) | as in the store manifest |
| n_masks (32, 8) | the number of distinct masks among the rows |
| n_entries (40, 8) | the number of **entries**: the sum over rows of NS, zeros included (a bare-key row adds 0) |
| b0[5] (48, 20) | the budget |
| pad (68, 4) | BLK = 65,536 |

- **Entries.** Each slot of each row is one entry: key u32 = `l << 16 | rid` (l the representative last, rid the
  slot's rid), value = the slot's 24 bytes. `masks[]` lists the row masks ascending. `off[i]` is the first **entry**
  of mask i, and `off[nm]` = n_entries. Within a mask, entries are in key order, which is row order, then slot order.
- **Blocks**, exactly as in F1C5_LAYER_FORMAT.md, "v2 body": block b covers entries [b·BLK, min((b+1)·BLK, ne)).
  A key block is `compress2()` of 4·bn bytes (u32 LE keys); a value block is `compress2()` of 24·bn bytes. They are
  zlib streams, not gzip, at level 6. `kblk_base = 96 + 12·nm + 16·nblk`, `vblk_base = kblk_base + kidx[nblk]`,
  and the file size is exactly `kblk_base + kidx[nblk] + vidx[nblk]`. Each block is compressed on its own, from
  fixed input, so the file does not depend on the thread count. It does depend on the zlib build (section 7).

The magics differ from the 15 TB magics on purpose. A stock 15 TB reader must refuse a folded file, because its keys
mean something else. The g magic `F1FDGAL2` marks a g layer whose rows hold every slot (section 5). A reader takes the
g domain from the magic and refuses a store whose g layers do not all carry the same magic.

### 6.3 The empty-row list and the t marks

- **Empty-row list** `<pfx>_erows_KK.bin`, always written: `"F1FDERW1"` | u32 k | u32 n | u64 count | count × u64
  row keys (`C << 8 | l`) of the rows with NS = 0, strictly ascending. The file size is 24 + 8·count.
- **t marks** `t_marks_KK.bin`: a copy of the t layer header with the magic `F1FDTMK2` (same n, k, pl_hash, n_masks,
  n_entries, pad) | midx[nblk+1] u64 (midx[0] = 0) | mark blocks. Mark block b is `compress2()` of 4·bn bytes (the u32
  marks of the entries of block b), with the same block layout as the layer. The file size is
  72 + 8·(nblk+1) + midx[nblk].

### 6.4 Rebuilding the row stream from the stored files

Walk the masks ascending. For each mask C, merge its entries with the empty-row list's keys for C, by last. A run of
entries with one last l is one row. It must hold exactly the row's NS slots (section 5), in slot order, with none
missing. Emit `C << 8 | l`, the NS values, and for t the NS marks. An empty-row key emits only its 8-byte key.

Checks a reader makes while doing this: masks strictly ascending, of popcount k, inside FULL, and canonical (48 for
f, 384 for g and t); lasts strictly ascending and representative (LT[l] = l); every row whole; a last never both an
empty row and a row with slots; every mask with at least one row; the empty-row list strictly ascending, and every
key in it belonging to a stored mask.

### 6.5 How the stored files differ from the 15 TB files

| # | difference | reason |
|---|---|---|
| 1 | magics `F1FD…` | a stock reader must refuse a folded file |
| 2 | the masks are the fold's canonical masks (48 for f, 384 for g and t) | the fold stores one row per family |
| 3 | one entry per slot of a stored row, zeros included; key = representative last << 16 \| rid | the folded row stream, which is the identity, must be rebuilt exactly, zero slots included |
| 4 | t marks in their own file | a v2 entry carries one 24-byte value |
| 5 | the empty-row list | bare-key rows are in the row stream but have no entry |
| 6 | the `folded_format=` manifest line | a label only |
| 7 | no per-layer statistics file, completion marker or ledger | the identity and the file hashes are in the done records and the two hash lists |

## 7. Identity

For each of the 96 layers (f00..f31, g00..g31, t00..t31):

- **The identity** is the sha256 of the layer's row stream (section 5), byte for byte: column
  `sha256_decompressed` of `FOLDED_MANIFEST.tsv`, and `sha256=` in the done record.
- **Four section digests**, each the sha256 of the bytes below, taken over the rows in stream order:

  | section | bytes |
  |---|---|
  | `sec_masks` | u32 LE of each distinct mask, in order |
  | `sec_off` | for each distinct mask, u64 LE index of its first **row** (a row number, not an entry number); then the total row count as u64 LE |
  | `sec_keys` | one byte per row: `key & 255` (the last) |
  | `sec_vals` | for each row, its bytes after the 8-byte key (the values; for t, the values and then the marks) |

- **KCD1**, the builders' record digest, written so that a different program can compute it the same way. One
  33-byte record per nonzero slot of f and g, and per marked slot of t:
  `mask u32 LE | last u8 | rid u16 LE | mult u16 LE | value 24 B`. `mult` is, for f, the number of lasts x in
  lasts_of(C) with LT[x] = l; for g, the number of unfolded 48-states of the family (one 48-canonical mask per
  48-orbit among the 384 images of R, every last); for t, the mark. Records go to bucket j = mask mod 1024, in stream
  order. Bucket digest = sha256(`"KCD1 bucket kind=<c> n=<n> k=<k> j=<j>\n"` ‖ records ‖ count u64 LE). Layer digest
  = sha256(`"KCD1 layer kind=<c> n=<n> k=<k> buckets=1024\n"` ‖ for j = 0..1023: count_j u64 LE ‖ bucket digest_j).
  The g layer's `kcd1` covers the nonzero slots of both parities. The g done record also keeps a second KCD1 over
  the nonzero reachable-parity slots only (`kcd1_reach=`). `entries_folded` (done record and manifest) is the number
  of KCD1 records of the layer for f and t. For g it is the record count of `kcd1_reach`, not of `kcd1`. The other
  count columns (`entries_unfolded`, `states`, `mass_unfolded`, `mass_full`) are the builders' statistics; this page
  does not define them.
- **What the identity does not depend on, by its definition:** zlib, the compiler, the thread count, the stored
  format. It is a hash of the rows, and sections 3 to 5 fix the rows.
  **What has been tested:** two zlib builds (1.3 and 1.3.1) and two compilers (gcc 13.3.0 and gcc 15.2.0), with several thread counts. Both builds wrote the same 224 files, byte for byte. **What the file hashes do depend on:** the zlib build and level. The sha256 and md5 in `FOLDED_FILES.tsv` check that a copy is intact. They are not the identity. A rebuild with yet another zlib build should give the same identities and may give other file hashes.

## 8. Build records

**Done record** `done/<layer>.done`, one per layer, text lines: `FOLDED_DONE v2`, `stage=`, `k=`, `universe=` (the
build line below), `run_id=`, `target=`, `threads=`, `rows=`, `bytes=`, `sha256=`, `masks=`, `sec_masks=`, `sec_off=`,
`sec_keys=`, `sec_vals=`, `kcd1=`, `kcd1_reach=` (g only; `-` in f and t records), `gdomain=` (`all` in g records;
`-` in f and t records), `digest_by=`, `entries_folded=`, `entries_unfolded=`, `states=`, `mass_unfolded=`, `mass_full=`,
`v2_masks=`, `v2_entries=`, `v2_blocks=`, `v2_level=`, `v2_empty_rows=`, `v2_stream_sha256=` (`not_computed` unless
asked for), one `file <relpath> <bytes> <sha256> <md5>` line per stored file, the layer's KCD1 lines (for g, both
sets), a `check` line
for every check result, times, peak memory, peak scratch size, and `END`. A layer is done when its record is in place.

**Build line**, the first line of the build's `UNIVERSE.txt`, which every resume must match and every done record
repeats: `pl=… b0=… gdomain=all format=FOLDV2 blk=65536 zlevel=6 zlib=… gcc=… v2sha=…` followed by the sha256 of
each program source the build ran (`verify_c=` and `solve_fold=`).

**`FOLDED_MANIFEST.tsv`**, one row per layer (96 rows), in build order (g 31→0, f 0→31, t 31→0), columns:
`layer stage k rows entries_folded entries_unfolded states mass_unfolded mass_full bytes sha256_decompressed
sec_masks sec_off sec_keys sec_vals kcd1 v2_masks v2_entries v2_blocks v2_level v2_empty_rows v2_stream_sha256
layer_file layer_file_bytes layer_file_sha256 layer_file_md5`. Columns 1-22 are the build's own records; columns
23-26 describe the stored layer file.

**`FOLDED_FILES.tsv`**, one row per stored file (224 rows): `layer file bytes sha256 md5`. Each list has a `.sha256`
and a `.md5` file beside it. The done records themselves are not listed in `FOLDED_FILES.tsv`.

## 9. Rebuilding the 15 TB layer streams

The **logical stream** of a 15 TB layer (F1C5_LAYER_FORMAT.md, GT_LADDER_FORMAT.md) is
`masks u32[nm] | off u64[nm+1] | keys u32[ne] | vals 24 B[ne]`, with keys `last << 16 | rid`, nonzero values only, and
masks the complete list of canonical masks of popcount k, ascending (masks with no entry kept). Its sha256 is the
layer's published content digest, in `STAGE_{F,G,T}_LAYERSHA.txt` of
[`runs/20260906_kc_ladders_n31/`](../../runs/20260906_kc_ladders_n31/README.md). The folded catalog rebuilds each
such stream without storing it.

**f.** Masks = the folded f store's masks (all canonical masks of the layer, section 5). For each mask C ascending,
and each x in lasts_of(C) ascending: w = rowpar(C, x); take the folded row (C, LT48[x]); for each slot j ascending
(rid = srid[k][w][j]) with a nonzero value v, emit the entry key `x << 16 | rid` with value v. An absent row gives no
entries. `off` is the running entry count per mask.

**t.** The same masks, offsets and keys as the rebuilt f layer (the 15 TB t layer has f's layout byte for byte). Each
entry's value is the t value at the same slot of the 384-family row (C3, LT384[x]), with C3 the 384-canonical form
of C. It is present exactly where f > 0, and then at least 1. A missing row or a zero there is a catalog defect, and
a reader must report it.

**g.** Masks = the f store's masks. For each mask C and each x in lasts_of(C) ascending (k = 0: START only), the
folded g row of the 384-family of (C, x) must exist (x is a genuine member). For each level-k rid ascending with a
nonzero g, emit the entry key `x << 16 | rid` with value g. At layer n this gives one mask (FULL) and 2n entries
(every element of every pair, rid = RR − 1, value 1); at layer 0 it gives one entry (START, value N). These are the
boundary layers GT_LADDER_FORMAT.md requires.

When all 96 rebuilt streams have the published content digests, the folded catalog holds every stored key and every
stored number of the 15 TB ladders, in the same order. The content digest covers a layer's masks, offsets, keys and
values. It does not cover the 72-byte file header. On the reference workstation that full comparison is
done: all 96 rebuilt streams have the published content digests; [REFERENCE_WORKSTATION.md](REFERENCE_WORKSTATION.md) section 6 says how it was run and section 6.1 gives the results.

## 10. Reader index and verification records

The reader keeps a per-layer index in `reader_index/` beside the catalog:

- `reader_index/fKK.vix` and `reader_index/gKK.vix` (`FOLDVIX1`): `"FOLDVIX1"` | u32 k | u32 n | u64 nm | u64 vne |
  voff[nm+1] u64, the entry offsets per mask of the rebuilt f or g layer (nm = the f store's mask count). The rebuilt
  t layer uses f's offsets.
- `reader_index/verified/<layer>.rec`, written by `--kc-fold-index ROOT --manifest FOLDED_MANIFEST.tsv` for each
  layer whose row stream rebuilt to its manifest identity:
  `layer <name> identity_sha256=<hex> rows=<r> bytes=<b>`, then one line
  `file <relpath> size=<bytes> mtime_ns=<ns> inode=<ino> [sha256=<hex>]` per stored file of the layer (and per index
  file, with its sha256). A layer that fails loses its record.
- `reader_index/VERIFIED`, written when all 96 records exist and every listed file is unchanged: `FOLDED_VERIFIED v1`,
  `manifest_sha256=`, `n=`, `layers=96`, the records in the order f, g, t and k ascending, then `END`. An index run
  deletes it before it reads its first layer. A run whose layer selector matches no layer changes nothing, if it is given
  without `--pl` and `--b0`.

The reader refuses to open the catalog unless `VERIFIED` is present, is for this n, and every listed file still has
its recorded size, mtime and inode. `SOLVE_KC_FOLD_UNVERIFIED=1` opens it anyway and prints
`WARNING: [kc-fold] UNVERIFIED CATALOG`. A change to a file that keeps its size, mtime and inode is not caught when
the catalog is opened. Run the index again with `--manifest` to catch it.

Do not give `--pl` or `--b0` to an index run on a catalog that is already built. Before it reads any layer, the
reader then writes `FOLDED_UNIVERSE.txt` again, and the three store manifests if they can be written. If the
values are not the catalog's own, the run stops with an error, and so do the queries that open the catalog
afterwards, until the changed files are put back as they were.

## 11. Writing a 15 TB layer back out

The reader can also write a rebuilt layer as a file in the 15 TB format (`--kc-fold-unfold ROOT f|g|t K OUTDIR`), so
that an unchanged 15 TB reader can read it, and can rebuild a 15 TB layer file in memory and hash it without writing
it (`--kc-fold-unfold-hash`). The written file's content digest must equal a given value (`--expect SHA256`, for
example the published `STAGE_*_LAYERSHA` value) before the file is kept. Equal file bytes, as opposed to equal
content, need the zlib build and level the original files were written with. The hash mode is given the expected
file sha256 and md5 (`--expect-sha256`, `--expect-md5`).
Both modes were tested at n = 9 and n = 16 with one zlib build (1.3) and one compiler (gcc 13.3.0). There the written files were byte-identical to the original ladder files, and the hash mode printed the original files' sha256 and md5. The n = 9 test of both modes was run again on the reference workstation (zlib 1.3.1, gcc 15.2.0) and passed; the original ladder files of that test were built on the workstation. At n = 31 the hash mode has been run on all 96 layers on the reference workstation (zlib 1.3.1, gcc 15.2.0); [REFERENCE_WORKSTATION.md](REFERENCE_WORKSTATION.md) section 6.1 has the result. The write mode has not been run at n = 31: writing all 96 layers would take about 15 TB of free disk.

## 12. How to check a copy

1. Check `FOLDED_MANIFEST.tsv` and `FOLDED_FILES.tsv` against their `.sha256` and `.md5` files, and against the
   values published in the hash-list directory.
2. Check every stored file's size, sha256 and md5 against `FOLDED_FILES.tsv`. A download must match exactly.
3. Rebuild every layer's row stream from its stored files (section 6.4) and check its sha256 and size against the
   manifest. The reader's `--kc-fold-index ROOT --manifest FOLDED_MANIFEST.tsv` does this and prints
   `FOLD_INDEX=PASS`. This step checks content only: the length and the sha256 of each layer's rebuilt row stream. It
   does not check the stored files' own sha256 or md5 (step 2 does that), and it does not check the manifest's other
   columns. For a check that does not use the reader, re-derive the identity, the four section digests and
   KCD1 from the rows yourself (section 7).
4. Rebuild the 15 TB layer streams (section 9) and compare their sha256 values with `STAGE_{F,G,T}_LAYERSHA.txt`.

The commands for steps 1 and 2, and what each step took on the reference workstation, are in [REFERENCE_WORKSTATION.md](REFERENCE_WORKSTATION.md).

## 13. The programs

All are in this directory unless marked. Each is pinned by sha256.

| what | file | pin | role |
|---|---|---|---|
| builders and checks | `verify.c` (top of the repository) at the build commit named in [REFERENCE_WORKSTATION.md](REFERENCE_WORKSTATION.md) section 4, modes `--fold-build-f`, `--fold-build-gt --kind g\|t`, `--fold-cut CMD` | `161a456160a76ac030b7556cba752556c9fba191df403ad537173b7733224368` (the whole file at the build commit; the workstation's file, with the same section and dispatch line: `f6612f598d55961b9b39cc6631ca48729a70a5f2481992fc4caf23136b71c927`) | build each layer's row stream from the definitions, with its KCD1 digest; run the checks, which hash again every row stream they read; `--fold-cut digest` computes the identity and the four section digests |
| store program | [`solve_fold_r1.patch`](solve_fold_r1.patch) on `solve.c` at commit `8af5e55c8eed`, built by [`make_solve_fold_r1.sh`](make_solve_fold_r1.sh) | base `ed9c65b24e9f2ff9cab05eef9f817dca9453ea2edf25b9186fc1f667abe063c9`; patch `113b344947d4e8d8aa2795f10cee5aceee27d85e9e3763dffe874476a2958358`; result `2cc4aec66381b576da4feca388991a42e0cd438bd8b59387ee07ea2b0df42374` | `--kc-fold-pack`: compresses each row stream into the stored files of section 6. Every done record of the published build names this source, and it wrote every stored file of the published catalog. It is published as the store program of record only. Do not use it to read a catalog. Its reading modes lack the reader's checks: on a catalog whose `FOLDED_UNIVERSE.txt` had been edited by hand it gave a wrong answer with exit status 0, where the reader refuses. It also prints each layer's identity and four section digests from the same read. The build's records take those five values from this output (`digest_by=packer` in every done record). The checks in `verify.c` then hash each row stream again and must get the same identity. |
| reader | [`solve_fold_r5.patch`](solve_fold_r5.patch), [`make_solve_fold_r5.sh`](make_solve_fold_r5.sh) | patch `278c2ed50b48e81d6624cd3d53aaf5c0de593eb639f05d7a8f1834a7295ab669`; result `e2ee1c78dcb717e21327cf516f4ea41cb1250beb960f70899010d19205adf74e` | `--kc-fold-index` and the folded views of sections 9 and 10. It carries the store program's `--kc-fold-pack` routine unchanged, but the setup code that routine shares with the reader is stricter here (for example, it refuses a budget argument with text after the five numbers). So the store program above, not this one, is the program of record for the stored files. It reads catalogs the store program wrote; that was tested at n = 9 and n = 16. |
| unfold | [`solve_unfold_r5.patch`](solve_unfold_r5.patch), [`make_solve_unfold_r5.sh`](make_solve_unfold_r5.sh) | patch `990d624ee3ec231cdfdda5c1a584cef7b577b0d1f8212d682b096d63b9270cee`; result `2200a050a12ef5082db6586dcb54bed3b9d71e6bc4a1c02a9973365f707e6fa6` | the reader plus `--kc-fold-unfold` (section 11) |
| unfold and hash | [`solve_unfold_hash_r5.patch`](solve_unfold_hash_r5.patch), [`make_solve_unfold_hash_r5.sh`](make_solve_unfold_hash_r5.sh) | patch `71709b0074f7f3faeeca3ca0117fa231e1c10afeb0e6319a0f388e5862d95f4b`; result `70239389e12d2f37429f85a10a9e9b171fcf486a115a4130d1204f686231da08` | the reader plus `--kc-fold-unfold-hash` (section 11) |
| driver | [`build_folded.sh`](build_folded.sh) | `0b74fcf7f1b96751344716315db8391584fa7cbb702035aa9ec4778851e8599a` | runs build, digest, checks, store and hash lists, one layer at a time, and can resume |
| small-n test | [`test_build_folded.sh`](test_build_folded.sh) | `3b899dd22564ed6cf364df4e000470a238acaf58992bec89510d9445d6801506` | runs the build script alone at n = 9 (and n = 16) and checks its files against pinned values |
| hash lists | [`runs/20261130_folded_ladders_n31/`](../../runs/20261130_folded_ladders_n31/README.md) | `FOLDED_FILES.tsv` `886d15254ffca2137fed362f930f54059a61a297c26bbe360887494459bf9f70`; `FOLDED_MANIFEST.tsv` `b2564e3a8e2c2cacc0e082fb80b4c2ddba3d6b9b18cac292945d8829058c6b53` | the published per-file and per-layer hashes |

Each maker reads `solve.c` at commit `8af5e55c8eed` from this repository with `git show`, checks the three pins,
applies the patch, and compiles. It stops at the first pin that does not match. Each patch gives, byte for byte, the
source that was built and run, so its comments name internal working notes that are not in this repository.
The build script's comments and a few of its messages carry such labels too.

One limit of the build script's end-of-stage gate, the check that ends each run with a `SAFE_TO_DEALLOCATE=` line
and stores that line in the catalog: The final `SAFE_TO_DEALLOCATE=YES` record is stored and is not read back. The read-back that the gate reports is of the provisional record written just before it.
A second limit of that gate, about the stored log file, is in [REFERENCE_WORKSTATION.md](REFERENCE_WORKSTATION.md)
section 9.

The builders and checks in `verify.c` share no code with `solve.c`. The one datum they share is the King Wen table.
One limit: in the build's records the four section digests of each layer were computed by the store program, which
is built from `solve.c`. `verify.c --fold-cut digest` computes the same four values without it.
The checks in `verify.c` are not independent of the builders (they share code, listed at the head of the
folded-catalog section of `verify.c`). The independent check of the builders is the comparison of every rebuilt layer
with the published content digests of the 15 TB ladders (section 9). The reader, the store program and the unfold
modes are built from `solve.c`, so that comparison is not independent of the 15 TB side in its rebuilding step.

Which build wrote the published files, and what the rebuild on the reference workstation showed, is stated in
[REFERENCE_WORKSTATION.md](REFERENCE_WORKSTATION.md) section 5.1. This page does not restate it.

### The build script's small-n test

[`test_build_folded.sh`](test_build_folded.sh) runs `build_folded.sh` on its own at a small size and checks what it
writes:

    bash reviewer/folded/test_build_folded.sh /path/to/new/work/dir        # n = 9
    bash reviewer/folded/test_build_folded.sh /path/to/new/work/dir all    # n = 9 and n = 16

It needs a full clone of this repository (the makers read `solve.c` at commit `8af5e55c8eed` with `git show`), gcc
with OpenMP, zlib and `patch`. The work directory's filesystem needs at least 400 MB free: the test sets the build
script's start threshold there, and the build refuses to start with less. On a 2-core machine n = 9 took about
5 minutes and both sizes about 8.

What it checks, at each n:

- the build script is the pinned file;
- the build ends with exit 0 and `BUILD_FOLDED=DONE`, and its end-of-stage gate passes;
- `FOLDED_FILES.tsv` and the catalog hold the same stored files: the list has the expected number of rows and its last
  row ends with a line end; each row is exactly five TAB-separated fields; each row names a file of the shape the
  build script writes, its layer name fits that file, and no file is named twice; each named file is a plain file (not
  a symlink) with that size, sha256 and md5; and everything else under the catalog's `f/`, `g/` and `t/`, except
  directories and the three store manifests, is named in the list. The order of the rows is not checked;
- the catalog's `UNIVERSE.txt` names the sha256 of the `verify.c` that was run;
- `FOLDED_MANIFEST.tsv` has the pinned sha256;
- the reader (`solve_fold_r5.patch`) indexes the catalog against that manifest with the pinned output.

It also plants four differences, one at a time and each in a copy: a changed digit in the manifest, a changed bit
in a stored file, a changed digit in the pinned value, and (at n = 9) a second catalog built with `--gdomain P`.
Each one must fail its check. If one does not, the test fails. The three that use the manifest compare are run
only when that compare passed on the build itself.

Limits:

- n = 9 and n = 16 only. Nothing here is about n = 31 or about speed.
- The pinned values were measured with zlib 1.3 and gcc 13.3.0. The manifest's sha256 covers compressed files.
  If it differs from the pinned value and the build's zlib is not 1.3, the test cannot tell a fault from a
  difference between zlib builds: it ends `TEST_BUILD_FOLDED=INCOMPLETE`, never `PASS`. The reader's pinned
  output covers the uncompressed rows and is checked under any zlib.
- It runs one build path (all-states g). It does not run the script's stop and resume paths.
- A pass says this build wrote these exact files on this machine. It is not an independent check of the numbers:
  the pinned values came from earlier runs of this same code.

## 14. Considered, not implemented: a further partial fold

The fold uses 384 moves (48 for f). A larger set of moves could fold some entries further. One extra move helps:
replace every hexagram that has an odd number of solid lines by its opposite. It keeps every step of a sequence the
same kind, except a step of distance one, which it would turn into the forbidden distance five. King Wen's budget
allows only two steps of distance one. So the move keeps a stored number exactly when that number counts only
sequences with no distance-one step: for g and t, when both such steps are already used; for f, when neither has
been used yet. On those entries a family could be up to twice as large (768 moves instead of 384; 96 instead of 48
for f).

This is **not implemented**. The catalog described on this page does not use it, and none of its files, digests or
checks depend on it. Using it would need its own table in every layer and changes to the builders, the store, the
reader, the checks and the published hashes. The extra move was tested on a smaller test problem and on parts of the full
ladders, but the programs that tested it are not in this repository, so this page gives no figure for what it would
save.

## 15. Attribution

The fold's definitions and its routes back to the 15 TB layers were worked out by a Claude Fable research lane. The
builders, the checks, the store program, the reader, the unfold modes and the driver were written by Claude Opus
lanes, and read adversarially by Claude Fable lanes. The decision that the catalog keeps every g slot is the
operator's. The container is the 15 TB ladders' own v2 format. OpenAI Codex read the merged builders and checks
(findings M1-M18), the reader (several rounds of findings) and the unfold mode (several rounds); it reported findings, and the fixes
are Claude's. These readers are AI models, not outside reviewers. Counting by symmetry classes is a standard
technique; the project's [TR-11](../../reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md) uses it for the total
count. Nothing here is claimed as new mathematics. The checks are tests, and a pass is a statement about this build.
This page was written by Claude Opus from the project's format notes and the program sources, and checked against
the sources and the build's records by Claude Fable. If any statement here disagrees with the bytes of a
real catalog, the disagreement is a finding: please report it rather than assume the page is right.
