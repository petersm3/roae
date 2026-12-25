#!/usr/bin/env bash
# test_build_folded.sh: the small-n test of build_folded.sh, the build script of the folded f/g/t catalog.
#
#   bash reviewer/folded/test_build_folded.sh WORK [9|16|all]        (default: 9)
#
# WORK is a new directory (it must not exist yet); everything is written inside it. The test reads this directory
# (build_folded.sh, the r1 and r5 makers and patches) and the repository's verify.c, and `git show 8af5e55c8eed:solve.c`
# from this repository, so it needs a full clone. Needs what build_folded.sh needs (bash, coreutils, gcc, zlib,
# python3), and git, patch and OpenMP for the reader.
#
# For each n it does this:
#   1. Checks that build_folded.sh is the pinned file (DRIVER_SHA256 below).
#   2. Runs build_folded.sh alone, once, on a fixed small universe, with the repository's verify.c, all-states g,
#      2 threads, zlib level 6. Checks: exit 0; the last line starts BUILD_FOLDED=DONE; the end-of-stage gate printed
#      PASS; FOLDED_FILES.tsv and the catalog hold the same stored files (one python3 checker; names compared as bytes):
#      7 x (n + 1) rows (two files per f and g layer,
#      three per t layer), the last row ended by a line end, each row's file name of the shape the build script writes
#      (f/f1c5_layer_NN.bin, f/f1c5_erows_NN.bin, g/g_layer_NN.bin, g/g_erows_NN.bin, t/t_layer_NN.bin, t/t_erows_NN.bin,
#      t/t_marks_NN.bin; NN two digits) and its layer name the stage letter and the same NN, its md5 32 hex digits, no
#      file named twice, each named file a plain file in the catalog (not a symlink) of that size, sha256 and md5, and
#      everything under the catalog's f/, g/ and t/ that is not a directory named, but the three per-stage manifests of
#      the store program; every row is exactly five fields of printable ASCII with one TAB between them; the order of
#      the rows is not checked, and an empty directory there is not a stored file; the catalog's UNIVERSE.txt holds no
#      NUL byte and names the sha256 of the verify.c it ran.
#   3. Compares the sha256 of the build's FOLDED_MANIFEST.tsv with the pinned value. That value hashes compressed
#      files and was measured with zlib 1.3. Equal: the check passes, whatever the zlib. Different under zlib 1.3:
#      the check fails. Different under another zlib: the check is NOT_COMPARABLE (another zlib may compress the
#      same rows to other bytes) and the test ends INCOMPLETE, never PASS.
#   4. Builds the reader (make_solve_fold_r5.sh) and indexes a copy of the catalog against the build's manifest:
#      exit 0, nothing on stderr (0 bytes read, not the file's stat size), the exact last line, the pinned number of
#      stdout lines and the pinned stdout sha256. Exit codes saved by the test are read as bytes (the code and one line end).
#   5. Seeded differences. Each is made in a copy and must make the named check FAIL; if any passes, the test fails.
#      The three that use the manifest compare (K1's first half, K3, K4) are run only when that compare passed on
#      the build itself in step 3; otherwise they are NOT_RUN, since a compare that already fails shows nothing:
#      K1  one hex digit of the f05 row's sha256_decompressed in a copy of the manifest (the site is checked to occur
#          once): the manifest compare must fail, and the reader's index against that manifest must stop with
#          exit 1 and "FOLD_INDEX=FAIL (1 layers differ from the manifest)";
#      K2  one bit in the middle of a stored g layer file, in a copy of the catalog: the stored-file check must fail
#          and name that file;
#      K3  the pinned manifest value with one hex digit changed: the manifest compare must fail;
#      K4  (n = 9 only) a second build of the same universe with --gdomain P, a different catalog: it must finish,
#          write a nonempty manifest whose sha256 can be taken (64 hex digits), and that manifest must differ from
#          the pin.
#
# Pinned values. They were measured on one host with zlib 1.3 and gcc 13.3.0, 2 threads, and equal the values of an
# earlier small-n test of the store program and the reader, run on catalogs with the same manifest. The universes:
# n = 9  pl=3,7,11,4,6,21,13,14,30 b0=2,5,0,2,0; n = 16 pl=5,8,26,31,1,9,17,19,22,25,2,12,16,18,24,28 b0=1,8,1,6,0.
#
# Limits. This test runs the build script at n = 9 and n = 16 only; it says nothing about n = 31 or about speed. It
# checks the outputs of one build path (all-states g, --digest packer, --verify compare). It does not run the
# script's stop and resume paths. In the stored-file check, the order of the rows is not checked, and an empty
# directory under f/, g/ or t/ is not reported (it holds no stored file). The manifest pin
# depends on zlib (step 3); the reader's stdout pin does not hash
# compressed bytes. A PASS says the build wrote these exact files at small n on this host; it is not an
# independent check of the numbers, since the pinned values came from earlier runs of this same code.
#
# Last line: TEST_BUILD_FOLDED=PASS | FAIL | INCOMPLETE. Exit 0 PASS, 1 FAIL, 6 INCOMPLETE, 2 usage.
# Developed with AI assistance (Claude, Anthropic).
set -uo pipefail

# This script's own path and its directory are refused when they hold a control byte (01-1f or 7f): $(...) alone
# would drop a line feed at the end of a directory name, and the files of another directory would be tested
ctl_free(){ [ "$(printf '%s' "$1" | LC_ALL=C tr -d -c '\001-\037\177' | wc -c)" = 0 ]; }
ctl_free "$0" && HERE=$(cd "$(dirname "$0")" && pwd && echo x) && HERE=${HERE%??} && ctl_free "$HERE" \
  || { echo "the path of this script holds a control byte, or its directory cannot be entered"; echo "TEST_BUILD_FOLDED=FAIL"; exit 2; }
REPO=$(cd "$HERE/../.." && pwd)
DRIVER=$HERE/build_folded.sh
DRIVER_SHA256=0b74fcf7f1b96751344716315db8391584fa7cbb702035aa9ec4778851e8599a
ZLIB_OF_PINS=1.3
TH=2

declare -A PL B0 MAN IDX_SHA IDX_LINES LAYERS
PL[9]=3,7,11,4,6,21,13,14,30;                       B0[9]=2,5,0,2,0
PL[16]=5,8,26,31,1,9,17,19,22,25,2,12,16,18,24,28;  B0[16]=1,8,1,6,0
MAN[9]=5c2971e413e210d14b321acec2820232b16204674f4383b0ddb911b6c6471b0b
MAN[16]=aaac577fab76ab9c685ab238352cc235efe5af8e714587587d719f4e7f8786ae
IDX_SHA[9]=5c9c9b5a435a8bb1a8e254936759930f0b0135b111405aebb915e70cfaee79aa
IDX_SHA[16]=75d524cc2062f390932c143849b126c99142c32fc5975e15b2f952ae9d4f978a
IDX_LINES[9]=31;  IDX_LINES[16]=52
LAYERS[9]=30;     LAYERS[16]=51

usage(){ echo "usage: bash test_build_folded.sh WORK [9|16|all]"; echo "TEST_BUILD_FOLDED=FAIL"; exit 2; }
W=${1:-}; [ -n "$W" ] || usage
case ${2:-9} in 9) NS="9";; 16) NS="16";; all) NS="9 16";; *) usage;; esac
[ ! -e "$W" ] || { echo "WORK $W exists; give a new directory"; echo "TEST_BUILD_FOLDED=FAIL"; exit 2; }
mkdir -p -- "$W" && W=$(cd -- "$W" && pwd) || { echo "cannot make $W"; echo "TEST_BUILD_FOLDED=FAIL"; exit 2; }

FAILS=0; INCOMPLETE=0
ok(){ echo "CHECK[$1]=PASS${2:+ ($2)}"; }
no(){ echo "CHECK[$1]=FAIL${2:+ ($2)}"; FAILS=$((FAILS + 1)); }
sha(){ sha256sum < "$1" | cut -c1-64; }

# ---- the checks, each a function so that the seeded controls run the very same code
# man_eq FILE PIN: 0 when the sha256 of FILE is PIN
man_eq(){ [ -f "$1" ] && [ "$(sha "$1")" = "$2" ]; }
# files_ok CATALOG FILES_TSV ROWS: 0 when FILES_TSV and the catalog hold the same stored files. One python3 checker
# (python3 is needed by build_folded.sh already); it reads the list and every name as bytes, so no shell splitting
# of lines or words touches them. In order, the first difference printed: the header is exactly the five column
# names with one TAB between them and a line end; the file ends in a line end (byte 0a); the rows are the bytes
# between line ends; each row is exactly five fields with one TAB between them: layer, file, bytes (plain decimal),
# sha256 (64 hex digits), md5 (32 hex digits), the file name of a shape the build script writes (the pattern NAME
# below: stage directory, store name, two digits NN, .bin) and the layer the stage letter and the same NN; no file is
# named twice; each named file is a plain file in the catalog (not a symlink, opened without following one) of that
# size, sha256 and md5; there are exactly ROWS rows; f/, g/ and t/ are directories (not symlinks) and everything
# under them that is not a directory (listed by name bytes, no symlink followed) is named by a row, except the three
# per-stage manifests the store program writes there (f/f1c5_manifest.txt, g/g_manifest.txt, t/t_manifest.txt: not
# stored layer files, so never rows). The order of the rows is not checked, and an empty directory is not a stored
# file. Names in messages: every byte outside 21-7e, and the backslash, is printed as \xHH
files_ok(){ python3 -I - "$1" "$2" "$3" <<'PY'
import hashlib, os, re, stat, sys
cat = os.fsencode(sys.argv[1]); tsv = sys.argv[2]; want = int(sys.argv[3])
def show(b): return ''.join(chr(c) if 0x21 <= c <= 0x7e and c != 0x5c else '\\x%02x' % c for c in b)
T = show(os.fsencode(tsv))
def no(m): print('  ' + m); sys.exit(1)
try:
    with open(tsv, 'rb') as fh: data = fh.read()
except OSError: no('cannot read ' + T)
if not data.startswith(b'layer\tfile\tbytes\tsha256\tmd5\n'): no('header of ' + T)
if data[-1:] != b'\n': no('the last row of %s has no line end' % T)
NAME = rb'(?:f/f1c5_(?:layer|erows)|g/g_(?:layer|erows)|t/t_(?:layer|erows|marks))_[0-9]{2}\.bin'
ROW = re.compile(rb'([fgt][0-9]{2})\t(' + NAME + rb')\t(0|[1-9][0-9]{0,18})\t([0-9a-f]{64})\t([0-9a-f]{32})')
rows = data[len(b'layer\tfile\tbytes\tsha256\tmd5\n'):].split(b'\n')[:-1]
seen = set()
for r in rows:
    m = ROW.fullmatch(r)
    if not m or m.group(1) != m.group(2)[:1] + m.group(2)[-6:-4]: no('not a row of the build script: ' + show(r))
    layer, name, nb, s, m5 = m.groups()
    if name in seen: no('named twice: ' + show(name))
    seen.add(name)
    p = os.path.join(cat, name); ok = False
    try:
        st = os.lstat(p)
        if stat.S_ISREG(st.st_mode):
            fd = os.open(p, os.O_RDONLY | os.O_NOFOLLOW)
            try:
                fst = os.fstat(fd)
                if stat.S_ISREG(fst.st_mode) and (fst.st_dev, fst.st_ino) == (st.st_dev, st.st_ino):
                    h1, h2, n = hashlib.sha256(), hashlib.md5(), 0
                    while True:
                        b = os.read(fd, 1 << 20)
                        if not b: break
                        h1.update(b); h2.update(b); n += len(b)
                    ok = (str(n).encode() == nb and str(fst.st_size).encode() == nb
                          and h1.hexdigest().encode() == s and h2.hexdigest().encode() == m5)
            finally: os.close(fd)
    except OSError: ok = False
    if not ok: no('differs: ' + show(name))
if len(rows) != want: no('%d rows in %s, %d expected' % (len(rows), T, want))
listed = set()
def walk(rel):
    for e in os.scandir(os.path.join(cat, rel)):
        x = rel + b'/' + e.name
        if e.is_dir(follow_symlinks=False): walk(x)
        else: listed.add(x)
try:
    for d in (b'f', b'g', b't'):
        if not stat.S_ISDIR(os.lstat(os.path.join(cat, d)).st_mode): raise OSError('not a directory')
        walk(d)
except OSError: no("the catalog's f/, g/, t/ could not be listed")
extra = sorted(listed - {b'f/f1c5_manifest.txt', b'g/g_manifest.txt', b't/t_manifest.txt'} - seen)
if extra: no('not listed: ' + show(extra[0]))
gone = sorted(seen - listed)
if gone: no('not in the listing of the catalog: ' + show(gone[0]))
PY
}   # files_ok
# index_run CATALOG MANIFEST TAG: the reader's index of CATALOG against MANIFEST; stdout, stderr and rc kept in WORK
index_run(){ local c=$1 man=$2 t=$3
  OMP_NUM_THREADS=$TH timeout -k 10 1800 "$W/bin/solve_fold_r5" --kc-fold-index "$c" --manifest "$man" \
    > "$W/$t.stdout" 2> "$W/$t.stderr"; echo $? > "$W/$t.rc"; }
# build N DIR [EXTRA...]: one run of the build script, alone, in DIR
build(){ local n=$1 d=$2; shift 2; mkdir -p -- "$d"
  ( cd -- "$d" && timeout -k 10 7200 bash "$DRIVER" --target workstation --gdomain all --digest packer --verify compare \
      --src "$REPO" --scratch scr --catalog cat --out out --threads "$TH" --pl "${PL[$n]}" --b0 "${B0[$n]}" \
      --mem-mb 64 --min-free-start 400000000 --floor 150000000 --poll-s 1 --step-timeout 600 "$@" > stdout.txt 2>&1
    echo $? > rc ); }
# nul_free FILE: 0 when FILE can be read and holds no NUL byte (only a count passes through $(...), which would drop a NUL)
nul_free(){ local c; [ -f "$1" ] && c=$(tr -d -c '\000' < "$1" | wc -c) && [ "$c" = 0 ]; }
# rc_is FILE CODE: 0 when FILE is exactly CODE and one line end, compared as bytes
rc_is(){ printf '%s\n' "$2" | cmp -s -- - "$1"; }
# empty_file FILE: 0 when FILE is a file and 0 bytes are read from it (a stat size of 0 is not enough: /proc files)
empty_file(){ [ -f "$1" ] && [ "$(wc -c < "$1")" = 0 ]; }
# verify_c_ok UNIVERSE VERIFY_C: UNIVERSE holds no NUL byte and its first line's verify_c= field is the sha256 of VERIFY_C
# (64 hex digits: a VERIFY_C that cannot be read gives no digest, and an absent field must not equal that)
verify_c_ok(){ local h; h=$(sha "$2") && [[ $h =~ ^[0-9a-f]{64}$ ]] && nul_free "$1" && [ "$(head -n 1 "$1" | tr ' ' '\n' | sed -n 's/^verify_c=//p')" = "$h" ]; }
build_done(){ rc_is "$1/rc" 0 && nul_free "$1/stdout.txt" && [ "$(tail -n 1 "$1/stdout.txt" | cut -d' ' -f1)" = BUILD_FOLDED=DONE ]; }

echo "test_build_folded: work $W, n = $NS"
echo "build_folded.sh $(sha "$DRIVER")"
echo "verify.c        $(sha "$REPO/verify.c")"
echo "gcc             $(gcc -dumpfullversion 2>/dev/null || gcc -dumpversion)"
if [ "$(sha "$DRIVER")" = "$DRIVER_SHA256" ]; then ok driver_sha256; else no driver_sha256 "not the pinned $DRIVER_SHA256"; fi

mkdir -p -- "$W/bin"
if timeout -k 10 1800 sh "$HERE/make_solve_fold_r5.sh" "$W/bin" > "$W/make_solve_fold_r5.log" 2>&1 \
   && [ "$(tail -1 "$W/make_solve_fold_r5.log")" = MAKE_SOLVE_FOLD_R5=PASS ]; then ok make_reader
else no make_reader "see $W/make_solve_fold_r5.log"; fi

for n in $NS; do
  D=$W/n$n; echo "== n = $n: pl=${PL[$n]} b0=${B0[$n]}"
  build "$n" "$D"
  if build_done "$D"; then ok "n$n:build" "$(tail -1 "$D/stdout.txt" | cut -d' ' -f1)"
  else no "n$n:build" "rc $(cat "$D/rc"), last line: $(tail -1 "$D/stdout.txt" | sed "s#$W#<WORK>#g")"; continue; fi
  if grep -qE '^[0-9TZ:-]+ END_OF_STAGE_GATE PASS: expected ' "$D/stdout.txt"; then ok "n$n:gate"; else no "n$n:gate" "no END_OF_STAGE_GATE PASS line"; fi
  if out=$(files_ok "$D/cat" "$D/out/FOLDED_FILES.tsv" $((7 * (n + 1)))); then ok "n$n:stored_files" "$(($(wc -l < "$D/out/FOLDED_FILES.tsv") - 1)) files"
  else no "n$n:stored_files" "$out"; fi
  U=$(head -1 "$D/cat/UNIVERSE.txt"); ZV=$(echo "$U" | tr ' ' '\n' | sed -n 's/^zlib=//p')
  echo "  universe record: $U"
  if verify_c_ok "$D/cat/UNIVERSE.txt" "$REPO/verify.c"; then ok "n$n:verify_c_recorded"
  else no "n$n:verify_c_recorded" "UNIVERSE.txt holds a NUL byte or does not name this verify.c"; fi
  M=$(sha "$D/out/FOLDED_MANIFEST.tsv"); echo "  FOLDED_MANIFEST.tsv sha256 $M (pin ${MAN[$n]}, zlib $ZLIB_OF_PINS; this build zlib $ZV)"
  MANOK=0
  if man_eq "$D/out/FOLDED_MANIFEST.tsv" "${MAN[$n]}"; then ok "n$n:manifest"; MANOK=1
  elif [ "$ZV" != "$ZLIB_OF_PINS" ]; then echo "CHECK[n$n:manifest]=NOT_COMPARABLE (differs from the pin; this build's zlib is $ZV, the pin's is $ZLIB_OF_PINS)"; INCOMPLETE=1
  else no "n$n:manifest" "sha256 $M"; fi
  # the reader's index, on a copy of the catalog
  if [ -x "$W/bin/solve_fold_r5" ]; then
    cp -a -- "$D/cat" "$D/idx_cat"; index_run "$D/idx_cat" "$D/out/FOLDED_MANIFEST.tsv" "n$n.index"
    want="FOLD_INDEX=PASS n=$n layers=${LAYERS[$n]} of ${LAYERS[$n]} manifest=EQUAL verified=WRITTEN(reader_index/VERIFIED)"
    got_sha=$(sha "$W/n$n.index.stdout"); got_lines=$(wc -l < "$W/n$n.index.stdout")
    echo "  index: rc $(cat "$W/n$n.index.rc"), stdout $got_lines lines sha256 $got_sha, stderr $(wc -c < "$W/n$n.index.stderr") bytes"
    if rc_is "$W/n$n.index.rc" 0 && empty_file "$W/n$n.index.stderr" && [ "$(tail -1 "$W/n$n.index.stdout")" = "$want" ] \
       && [ "$got_lines" = "${IDX_LINES[$n]}" ] && [ "$got_sha" = "${IDX_SHA[$n]}" ]; then ok "n$n:reader_index"
    else no "n$n:reader_index" "want rc 0, empty stderr, '$want', ${IDX_LINES[$n]} lines, sha256 ${IDX_SHA[$n]}"; fi
  else no "n$n:reader_index" "no reader binary"; fi

  # ---- seeded differences: each must FAIL the check it targets
  K=$D/seeds; mkdir -p -- "$K"
  # K1: one digit of f05's sha256_decompressed (column 11) in a copy of the manifest
  awk -F'\t' -v col=11 'BEGIN{OFS="\t"} $1 == "f05" { c = substr($col, 1, 1); $col = (c == "0" ? "1" : "0") substr($col, 2); n++ }
    { print } END { if (n != 1) exit 3 }' "$D/out/FOLDED_MANIFEST.tsv" > "$K/FOLDED_MANIFEST.tsv"; rk=$?
  if [ $rk = 0 ] && [ "$(head -1 "$D/out/FOLDED_MANIFEST.tsv" | cut -f11)" = sha256_decompressed ] \
     && [ "$(cmp -l "$D/out/FOLDED_MANIFEST.tsv" "$K/FOLDED_MANIFEST.tsv" | wc -l)" = 1 ]; then
    if [ $MANOK = 0 ]; then echo "CHECK[n$n:K1_manifest_digit]=NOT_RUN (the manifest compare did not pass on the build itself)"
    elif man_eq "$K/FOLDED_MANIFEST.tsv" "${MAN[$n]}"; then no "n$n:K1_manifest_digit" "the manifest compare passed"; else ok "n$n:K1_manifest_digit" "the manifest compare failed"; fi
    if [ -x "$W/bin/solve_fold_r5" ]; then cp -a -- "$D/cat" "$K/cat1"; index_run "$K/cat1" "$K/FOLDED_MANIFEST.tsv" "n$n.K1"
      if rc_is "$W/n$n.K1.rc" 1 && [ "$(tail -1 "$W/n$n.K1.stdout")" = "FOLD_INDEX=FAIL (1 layers differ from the manifest)" ] \
         && [ ! -e "$K/cat1/reader_index/VERIFIED" ]; then ok "n$n:K1_index" "rc 1, FOLD_INDEX=FAIL (1 layers differ from the manifest), no VERIFIED"
      else no "n$n:K1_index" "rc $(cat "$W/n$n.K1.rc"): $(tail -1 "$W/n$n.K1.stdout")"; fi; fi
  else no "n$n:K1_manifest_digit" "the seed site (row f05) was not found exactly once"; fi
  # K2: one bit in the middle of the largest stored g layer file, in a copy of the catalog
  cp -a -- "$D/cat" "$K/cat2"; g=$(cd "$K/cat2" && ls -S g/g_layer_*.bin | head -1)
  f2=$K/cat2/$g; off=$(( $(stat -c %s "$f2") / 2 )); v=$(od -An -tu1 -j "$off" -N1 "$f2" | tr -d ' ')
  printf "$(printf '\\%03o' $((v ^ 1)))" | dd of="$f2" bs=1 seek="$off" count=1 conv=notrunc status=none
  if out=$(files_ok "$K/cat2" "$D/out/FOLDED_FILES.tsv" $((7 * (n + 1)))); then no "n$n:K2_stored_bit" "the stored-file check passed"
  elif [ "$out" = "  differs: $g" ]; then ok "n$n:K2_stored_bit" "the stored-file check failed on $g"
  else no "n$n:K2_stored_bit" "failed, but not on $g: $out"; fi
  # K3: the pin with one digit changed
  p=${MAN[$n]}; p=$([ "${p:0:1}" = 0 ] && echo 1 || echo 0)${p:1}
  if [ $MANOK = 0 ]; then echo "CHECK[n$n:K3_pin_digit]=NOT_RUN (the manifest compare did not pass on the build itself)"
  elif man_eq "$D/out/FOLDED_MANIFEST.tsv" "$p"; then no "n$n:K3_pin_digit" "the manifest compare passed"; else ok "n$n:K3_pin_digit" "the manifest compare failed"; fi
  # K4 (n = 9): another catalog of the same universe (--gdomain P): it must build, write a nonempty manifest whose sha256
  # is 64 hex digits, and that manifest must not match the pin (a missing manifest or a failed hash is a FAIL, never a
  # "differs")
  if [ "$n" = 9 ] && [ $MANOK = 0 ]; then echo "CHECK[n9:K4_gdomain_P]=NOT_RUN (the manifest compare did not pass on the build itself)"
  elif [ "$n" = 9 ]; then build 9 "$K/gdomainP" --gdomain P; m4=$K/gdomainP/out/FOLDED_MANIFEST.tsv
    if ! build_done "$K/gdomainP"; then no "n9:K4_gdomain_P" "the second build did not finish: rc $(cat "$K/gdomainP/rc")"
    elif [ ! -f "$m4" ] || [ ! -s "$m4" ]; then no "n9:K4_gdomain_P" "the second build wrote no manifest, or an empty one"
    elif ! h4=$(sha "$m4") || ! [[ $h4 =~ ^[0-9a-f]{64}$ ]]; then no "n9:K4_gdomain_P" "the sha256 of the second manifest could not be taken (got '$h4')"
    elif [ "$h4" = "${MAN[9]}" ]; then no "n9:K4_gdomain_P" "the manifest compare passed"
    else ok "n9:K4_gdomain_P" "the manifest compare failed; its manifest $h4"; fi; fi
done

if [ $FAILS -gt 0 ]; then echo "TEST_BUILD_FOLDED=FAIL ($FAILS checks failed)"; exit 1; fi
if [ $INCOMPLETE = 1 ]; then echo "TEST_BUILD_FOLDED=INCOMPLETE (the manifest differs from the pin under another zlib: see the manifest line)"; exit 6; fi
echo "TEST_BUILD_FOLDED=PASS"; exit 0
