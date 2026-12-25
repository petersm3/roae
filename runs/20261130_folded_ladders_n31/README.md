# n=31 ladders, folded form: file and layer hash lists

This directory publishes two hash lists for a **folded** copy of the n=31 f, g and t ladders. The
ladders themselves are described in [`../20260906_kc_ladders_n31/`](../20260906_kc_ladders_n31/README.md).
The folded copy holds the same ladders in a smaller stored form: 3,639,977,581,054 bytes in 224 files,
against 15.05 TB for the unfolded ladders.

**Only the lists are published here.** The 224 folded files are not distributed. These lists let a
holder of the files check them. The code that builds and checks a folded catalog is in this
repository:

- **Builders and per-layer checks:** three modes of [`verify.c`](../../verify.c) (`--fold-build-f`,
  `--fold-build-gt`, `--fold-cut`). The published files were built by three earlier stand-alone
  programs, which are not published as files. Their code is now these three modes, and the
  folded-catalog section of `verify.c` lists the differences between the two.
- **Store program:** it wrote every stored file, and it is published exactly as it ran: public
  `solve.c` at commit `8af5e55c8eed` with
  [`reviewer/folded/solve_fold_r1.patch`](../../reviewer/folded/solve_fold_r1.patch) applied.
  [`reviewer/folded/make_solve_fold_r1.sh`](../../reviewer/folded/make_solve_fold_r1.sh) checks the
  hashes of the base file, the patch and the patched source, then compiles it. It is published to
  show what wrote the files. Do not use it to read a catalog: the reader is
  [`reviewer/folded/solve_fold_r5.patch`](../../reviewer/folded/solve_fold_r5.patch), and the
  format page says why.
- **Build script:** [`reviewer/folded/build_folded.sh`](../../reviewer/folded/build_folded.sh). The
  published files were built by an earlier form of this script, which is not published. That form
  ran the three stand-alone programs where this one runs the `verify.c` modes, and it also held
  code for copying the stored files to a remote store, which is removed here. The published script
  has not been run at n = 31. The workstation page below says how the forms of the script were
  compared.
- **File format:** [`reviewer/folded/FOLDED_FORMAT.md`](../../reviewer/folded/FOLDED_FORMAT.md) says
  what every byte of the folded files means.
- **Rebuild on one workstation:**
  [`reviewer/folded/REFERENCE_WORKSTATION.md`](../../reviewer/folded/REFERENCE_WORKSTATION.md) says
  how to rebuild the catalog on one workstation and what that rebuild showed.

## The files

| file | bytes | sha256 | what it is |
|---|--:|---|---|
| `FOLDED_FILES.tsv` | 28,307 | `886d15254ffca2137fed362f930f54059a61a297c26bbe360887494459bf9f70` | one row per file: `layer`, `file`, `bytes`, `sha256`, `md5`. 224 rows; the `bytes` column sums to 3,639,977,581,054 |
| `FOLDED_MANIFEST.tsv` | 62,169 | `b2564e3a8e2c2cacc0e082fb80b4c2ddba3d6b9b18cac292945d8829058c6b53` | one row per layer: 96 rows, 32 each for f, g and t. Each row gives the layer's counts (rows, folded and unfolded entries), digests of its sections, and its layer file's name, size, sha256 and md5 |
| `SHA256SUMS` | | | covers the two lists (`sha256sum -c SHA256SUMS`). Both lists are plain text, hashed as raw bytes |

The 224 files are, per stage: f, 32 layer files and 32 small row files; g, the same; t, 32 layer
files, 32 small row files and 32 mark files. The layer-file columns of the manifest agree with the
matching rows of `FOLDED_FILES.tsv` for all 96 layers.

A catalog directory also holds four small text files that the two lists do not name. Their sha256
values for this catalog:

| file | bytes | sha256 |
|---|--:|---|
| `FOLDED_UNIVERSE.txt` | 138 | `36e1f692bc6de9130e6174649e58c0f6587b4c5d4bbd42a3da64881654f8f594` |
| `f/f1c5_manifest.txt` | 214 | `25afaae85cdb45a1d7bbde41825bd5757c340d8e262da1cc354da29125e1067c` |
| `g/g_manifest.txt` | 210 | `17ab1c2abf30a88c4c91ed4bbc0c7a9b67966d5b0c595deadad21cb3588866eb` |
| `t/t_manifest.txt` | 210 | `562170b313b1e7a2ef3264d2b77c148ce49893a513e9d60a96926c4364d27444` |

**Do not compare these digests with `STAGE_{F,G,T}_LAYERSHA.txt`.** Those are content digests of
the unfolded layers. The manifest's `sha256_decompressed` column is taken over the folded form, and
none of its 96 values equals any of the 96 published unfolded values. The `v2_stream_sha256` column
reads `not_computed` in every row: that digest was not taken.

## How the files were built

- Format `FOLDV2`, block size 65,536, zlib compression level 6.
- Built between 2026-11-28 and 2026-11-30 in several sessions, each resuming from saved progress.
  Every session ran Ubuntu 24.04.5 with gcc 13.3.0 and zlib 1.3 (package `zlib1g`
  `1:1.3.dfsg-3.1ubuntu2.3`). Each of the 96 per-layer completion records states the same format,
  block size, level, zlib and gcc.
- Some project records name zlib 1.2.11. None of them is about the folded files: they belong to
  the earlier unfolded f ladder (and the first launch of the unfolded g ladder), and to the machine
  that did the 2026-12-01 read-back below. Decompression reads zlib data written by any zlib version.

Compressed bytes can depend on the zlib version. A rebuild with a different zlib may give different
file digests even when the content is the same.

## What was checked

Each item says which program ran the check, so a holder of the files knows which checks can be
re-run with the code in this repository.

- **When the build finished (2026-11-30):** a cut check over all 32 layers of each stage, run by the
  stand-alone form of what is now `verify --fold-cut`. The f·g and f·t identities summed to the
  published totals (N = 1,097,051,278,789,181,790,036,112,071,176,579,186,688 for g;
  8,690,552,978,660,778,147,480,075,615,137,911,218,123 nodes for t), the g and t recurrences showed
  no violations, and the t marks recomputed from f matched. Verdict `FOLDCUT=PASS`.
- **Read-back on a second machine (2026-12-01):**
  - All 224 files were copied to a separate local drive and hashed again. sha256 matched 224 of 224
    and md5 matched 224 of 224 against `FOLDED_FILES.tsv`. The commands under "How to use the lists"
    repeat this check.
  - A quick query set ran on that copy: 24 of 24 tier A queries matched their expected answers.
    Twenty of them unfold a whole layer (eight f, six g, six t) and compare its content digest with
    the published `STAGE_{F,G,T}_LAYERSHA.txt` value. The other four check the g root total, the t
    root total, the f top-layer sum and one f·g identity. Six tier B queries were not run. The
    quick query program is not in this repository, so a reader cannot re-run these queries.
  - **Not completed:** the next step, building a read index over the copy, was run with the index
    mode of the store program above. To repeat this step, use the reader
    (`reviewer/folded/solve_fold_r5.patch`), not the store program. The step reached its 6-hour
    time limit and stopped during g layer 16. Before
    it stopped it had decoded 48 of the 96 layers in full (all 32 f layers and g layers 0 to 15).
    For each of those 48, the sha256 and size of the decoded folded stream matched that layer's
    `sha256_decompressed` and `bytes` in `FOLDED_MANIFEST.tsv`. The other 48 layers (g layers 16 to
    31 and all 32 t layers) did not get this check. Because the step did not finish, the planned
    sample checks against the unfolded ladders and the read-speed measurements did not run. Nothing
    in this directory rests on them.

## The 1:1 check against the original ladders

On the reference workstation the reader rebuilt each of the 96 original layer files from the folded files in memory. All 96 have the sha256, md5 and content digest published for the original file. The workstation page says how the check was run (section 6) and gives the results and the limits (section 6.1). Query answers were not part of this check.

## How to use the lists

```bash
sha256sum -c SHA256SUMS
# then, from the directory that holds the f/, g/ and t/ folders:
tail -n +2 FOLDED_FILES.tsv | awk -F'\t' '{print $4 "  " $2}' | sha256sum -c
tail -n +2 FOLDED_FILES.tsv | awk -F'\t' '{print $5 "  " $2}' | md5sum -c
```

All three commands hash files as raw bytes, exactly as they are stored. The two lists are plain text.
The folded layer and mark files hold zlib-compressed blocks inside, but none of the 224 files has an
outer gzip wrapper, so do not run `gzip -dc` on them first: `FOLDED_FILES.tsv` gives the digest of
each file as it is stored. The manifest's `sha256_decompressed` column is a different digest (of a
layer's decoded folded stream), and these commands do not check it.
