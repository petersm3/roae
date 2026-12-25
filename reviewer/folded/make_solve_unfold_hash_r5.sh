#!/bin/sh
# make_solve_unfold_hash_r5.sh OUTDIR [REPO]
# Builds the reader r5 plus the unfold and in-memory unfold-hash programs from public solve.c at commit 8af5e55c8eed plus solve_unfold_hash_r5.patch (in this directory).
# The base, the patch and the patched source are each checked against a sha256 pin before anything is compiled and
# again after it; any mismatch stops with MAKE_SOLVE_UNFOLD_HASH_R5=FAIL. The compiler's dependency-output variables
# (DEPENDENCIES_OUTPUT, SUNPRO_DEPENDENCIES) are cleared first: set, they make gcc append a dependency rule to the file
# they name, which may be the source itself. REPO is the git checkout to read the base from (default: the one holding
# this script); it is only read. Writes only inside OUTDIR. Needs git, sha256sum, patch, gcc with OpenMP, zlib.
# Six more variables that gcc or the linker read are cleared too: CPATH, C_INCLUDE_PATH (header search), LIBRARY_PATH
# (library search), GCC_EXEC_PREFIX, COMPILER_PATH (which compiler parts run) and LD_RUN_PATH (the program's run-time
# library path). So a zlib that is found only through CPATH or LIBRARY_PATH is not found here. This is not every way
# the environment can change the program (PATH chooses the gcc). A PASS is about the three sources: the program's own
# sha256 is not pinned.
# This script's own path, its directory, OUTDIR and every pinned path are refused when they hold a control byte
# (01-1f or 7f), a line feed at the end of a directory name included. Each pin reads the file once on its standard input and
# compares the whole output line of sha256sum to the pin; nothing parses a file name. The three lines printed at the
# end are the very values the pins after the compile compared, and each is compared to its pin again before PASS.
set -eu
unset DEPENDENCIES_OUTPUT SUNPRO_DEPENDENCIES CPATH C_INCLUDE_PATH LIBRARY_PATH GCC_EXEC_PREFIX COMPILER_PATH LD_RUN_PATH
NAME=solve_unfold_hash_r5
BASE_SHA=ed9c65b24e9f2ff9cab05eef9f817dca9453ea2edf25b9186fc1f667abe063c9
PATCH_SHA=71709b0074f7f3faeeca3ca0117fa231e1c10afeb0e6319a0f388e5862d95f4b
OUT_SHA=70239389e12d2f37429f85a10a9e9b171fcf486a115a4130d1204f686231da08
O=${1:?usage: make_solve_unfold_hash_r5.sh OUTDIR [REPO]}
fail() { echo "MAKE_SOLVE_UNFOLD_HASH_R5=FAIL ($1)"; exit 1; }
ctl() { case $(printf '%s' "$1" | LC_ALL=C tr -d -c '\001-\037\177' | wc -c) in 0) ;; *) fail "a path holding a control byte is refused";; esac; }
pin() { ctl "$2"; H=$(sha256sum < "$2") || fail "sha256sum of $2"; [ "$H" = "$1  -" ] || fail "$2 is not sha256 $1"; }
# this script's own path, its directory and OUTDIR are refused the same way, before anything is made; "&& echo x"
# keeps a line feed at the end of a directory name, which $(...) alone would drop (and so name another directory)
ctl "$0"; ctl "$O"
HERE=$(cd "$(dirname "$0")" && pwd && echo x) || fail "cannot enter the directory of this script"; HERE=${HERE%??}; ctl "$HERE"
REPO=${2:-$HERE}
mkdir -p "$O"; O=$(cd "$O" && pwd && echo x) || fail "cannot enter $O"; O=${O%??}; ctl "$O"
# a program left by an earlier run is removed here: a FAIL after this line and before the compile leaves no program
rm -f "$O/$NAME" || fail "cannot remove an earlier $O/$NAME"
git -C "$REPO" show 8af5e55c8eed:solve.c > "$O/solve.c" || fail "git show 8af5e55c8eed:solve.c"
pin "$BASE_SHA" "$O/solve.c"
pin "$PATCH_SHA" "$HERE/$NAME.patch"
( cd "$O" && patch -s -F 0 -o "$NAME.c" solve.c < "$HERE/$NAME.patch" ) || fail "patch did not apply"
pin "$OUT_SHA" "$O/$NAME.c"
rm -f "$O/$NAME" || fail "cannot remove an earlier $O/$NAME"
gcc -O2 -pthread -fopenmp -o "$O/$NAME" "$O/$NAME.c" -lm -lz || fail "gcc"
[ -f "$O/$NAME" ] && [ -x "$O/$NAME" ] || fail "gcc wrote no program $O/$NAME"
# after the compile: the three inputs are checked against their pins again; the values those pins compared are printed
pin "$BASE_SHA" "$O/solve.c"; HB=$H
pin "$PATCH_SHA" "$HERE/$NAME.patch"; HP=$H
pin "$OUT_SHA" "$O/$NAME.c"; HO=$H
[ "$HB" = "$BASE_SHA  -" ] && [ "$HO" = "$OUT_SHA  -" ] && [ "$HP" = "$PATCH_SHA  -" ] || fail "a printed digest is not its pin"
printf '%s  %s\n%s  %s\n%s  %s\n' "${HB%  -}" solve.c "${HO%  -}" "$NAME.c" "${HP%  -}" "$NAME.patch"
echo "MAKE_SOLVE_UNFOLD_HASH_R5=PASS"
