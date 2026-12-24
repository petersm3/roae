#!/usr/bin/env bash
# q1173_entry_exit_kill_check.sh — entry or exit in solve.c, measured on a modified build that is not shipped.
# The f kernel of solve.c (f1c5_gather_entries) reads the distance class from the last exit to the ENTRY of the
# child pair. This script copies the tree at COMMIT into a scratch directory, makes one edit to a scratch copy
# of solve.c (the two class reads of that function exchanged, so the kernel reads to the EXIT; called M7 below),
# builds the real source and the edited copy, and requires (every command's exit status is required too: a
# program that prints the right line and then fails does not pass):
#   * for `--f1-exact-c1c2c4c5 --f1-pairs 9 --f1-b0 2,3,2,1,1` the real build exits 0 and prints the total
#     200,064, and the edited build exits 0 and prints 191,616: exactly one total line on standard output, and
#     the number is the whole of that line after the label. These are the two numbers
#     lean/RungEntryExit.lean.optin proves for the entry rule and the exit rule on sequences (rung9_alt_card,
#     rung9_alt_exit_card);
#   * `verify.py --check-kc-transition` exits 0 and passes on the real build, and exits 1 and fails at layer 1
#     on the edited build, at n = 9 with two budgets;
#   * two tests of tests.py pass on the real source and fail on the edited copy.
#   usage: bash scripts/q1173_entry_exit_kill_check.sh CLONE COMMIT WORKDIR [identity]
#     for example, from the repository root:  bash scripts/q1173_entry_exit_kill_check.sh . HEAD /tmp/q1173_kill
# CLONE is read only through `git archive COMMIT`. WORKDIR is an absolute path that must not exist; nothing is
# ever deleted. With a 4th argument "identity" the "edited copy" is the unchanged source: the negative control of
# this script, which must end Q1173_PUBLIC_KILL=FAIL. Any other 4th argument, a 5th argument, or fewer than three
# arguments end Q1173_PUBLIC_KILL=FAIL(...) with rc 2 before anything is made.
# Verdict: the last line, Q1173_PUBLIC_KILL=PASS or =FAIL(...); rc 0 only on PASS.
# LIMITS: one edit (both class reads exchanged in f1c5_gather_entries); the totals and the direct oracle runs are
# at n = 9 only (the first of the two tests also runs the oracle at n = 13); two tests; this is a run record, not
# a test in the suite. The check is pinned to the text of f1c5_gather_entries by sha256 and stops if
# that text changes. That the edited build prints the Lean exit-rule count is evidence that it computes that
# count, not a proof. Needs git, gcc with OpenMP, zlib and python3; about 85 seconds on an 8-core host (2026-12-23).
set -uo pipefail
[ $# -ge 3 ] && [ $# -le 4 ] || { echo "Q1173_PUBLIC_KILL=FAIL(usage: CLONE COMMIT WORKDIR [identity])"; exit 2; }
G=$1; C=$2; W=$3; MODE=M7
if [ $# -eq 4 ]; then [ "$4" = identity ] || { echo "Q1173_PUBLIC_KILL=FAIL(the 4th argument can only be the word identity)"; exit 2; }; MODE=identity; fi
case $W in /*) ;; *) echo "Q1173_PUBLIC_KILL=FAIL(workdir must be an absolute path)"; exit 2 ;; esac
[ -e "$W" ] && { echo "Q1173_PUBLIC_KILL=FAIL(workdir exists)"; exit 2; }
mkdir -p "$W/tree" "$W/tmp" "$W/bin" || { echo "Q1173_PUBLIC_KILL=FAIL(mkdir)"; exit 2; }
git -C "$G" archive "$C" tests.py solve.c verify.py solve.py roae.py sat.py | tar -x -C "$W/tree" || { echo "Q1173_PUBLIC_KILL=FAIL(archive)"; exit 2; }
cd "$W/tree" || exit 2
bad=""; note(){ echo "$1"; }; req(){ [ "$2" = "$3" ] && note "ok   $1 = $2" || { note "BAD  $1 = $2 (want $3)"; bad="$bad $1"; }; }
MODE="$MODE" python3 - "$W/M7.c" <<'PY' || { echo "Q1173_PUBLIC_KILL=FAIL(anchor)"; exit 1; }
import hashlib, os, sys
b = open("solve.c", "rb").read(); text = b.decode("utf-8")
H = "static inline void f1c5_gather_entries("; A = "F1C5_CLS[__builtin_popcount(lp ^ fa)]"; B = "F1C5_CLS[__builtin_popcount(lp ^ fb)]"
def need(ok, why):   # an explicit raise: a bare assert vanishes under `python3 -O` and the pin would then check nothing
    if not ok:
        raise SystemExit("anchor check failed: " + why)
need(text.count(H) == 1, "A1")
i = text.index(H); j = text.index("\n}\n", i); fn = text[i:j + 3]
need(hashlib.sha256(fn.encode()).hexdigest() == "302a7d42163c8f65107ee0849d110e3d8b2474792b5cdb5365efd52d95b091ee", "FN_SHA: the text of f1c5_gather_entries changed; this check is pinned to it")
need(fn.count(A) == 1 and fn.count(B) == 1 and fn.index(A) < fn.index(B), "A3")
sw = fn.replace(A, "@@").replace(B, A).replace("@@", B)
need(hashlib.sha256(sw.encode()).hexdigest() == "5dfd41b63997ced6fda52c8bf7d1d7c57ce2ad3157f5bfa8f8ddffe4fbc47bfc", "M7FN_SHA")
m = text if os.environ["MODE"] == "identity" else text[:i] + sw + text[i + len(fn):]
open(sys.argv[1], "wb").write(m.encode())
print("ok   anchors; mutant sha256 %s; changed lines %d" % (hashlib.sha256(m.encode()).hexdigest(), sum(x != y for x, y in zip(text.split("\n"), m.split("\n")))))
PY
gcc -E -P -fopenmp -pthread solve.c > "$W/pp_clean.c" 2> "$W/pp_clean.err"; req "preprocess_clean.rc" "$?" 0
gcc -E -P -fopenmp -pthread "$W/M7.c" > "$W/pp_M7.c" 2> "$W/pp_M7.err"; req "preprocess_M7.rc" "$?" 0
cmp -s "$W/pp_clean.c" "$W/pp_M7.c"; cmp_rc=$?   # 1: the texts differ. 0: identical. Anything else: cmp itself failed.
[ -s "$W/pp_clean.c" ] && [ -s "$W/pp_M7.c" ] && [ "$cmp_rc" = 1 ] && note "ok   preprocessed texts differ" || { note "BAD  preprocessed texts are identical or empty, or cmp failed (cmp rc=$cmp_rc)"; bad="$bad preprocessed"; }
for w in clean M7; do src=solve.c; [ $w = M7 ] && src="$W/M7.c"
  timeout 900 gcc -O1 -pthread -fopenmp -o "$W/bin/solve_$w" "$src" -lm -lz 2> "$W/build_$w.err"; req "build_$w.rc" "$?" 0; done
tot(){ # label build want: the run exits 0 and its standard output holds exactly one total line, which is the whole line
  env -u SOLVE_F1_KEEP_LAYERS timeout 900 "$W/bin/solve_$2" --f1-exact-c1c2c4c5 --f1-pairs 9 --f1-b0 2,3,2,1,1 > "$W/tot_$2.out" 2> "$W/tot_$2.err"
  req "$1.rc" "$?" 0
  req "$1.total_lines" "$(grep -c 'orbit-quotient C5-DP total' "$W/tot_$2.out")" 1
  req "$1" "$(sed -n 's/^  orbit-quotient C5-DP total = \([0-9][0-9]*\)$/\1/p' "$W/tot_$2.out")" "$3"; }
orc(){ # label build want_rc want_tokens [verify.py arguments]: the exit status and the three token lines
  ( cd "$W/tmp" && env -u SOLVE_F1_KEEP_LAYERS SOLVE_BIN="$W/bin/solve_$2" timeout 1200 python3 "$W/tree/verify.py" --check-kc-transition "${@:5}" < /dev/null > "$W/$1.out" 2>&1 )
  req "$1.rc" "$?" "$3"
  req "$1" "$(grep -E '^KC_TRANSITION_ORACLE(_LEG|_FIRST_BAD_LAYER)?=' "$W/$1.out" | tr '\n' ' ' | sed 's/ $//')" "$4"; }
tot "live.total.clean(9;2,3,2,1,1)" clean 200064
tot "live.total.M7(9;2,3,2,1,1)" M7 191616
orc oracle.clean.n9.derived clean 0 "KC_TRANSITION_ORACLE_LEG=9:2,5,0,2,0:PASS KC_TRANSITION_ORACLE_FIRST_BAD_LAYER=-1 KC_TRANSITION_ORACLE=PASS" 9
orc oracle.M7.n9.derived M7 1 "KC_TRANSITION_ORACLE_LEG=9:2,5,0,2,0:FAIL KC_TRANSITION_ORACLE_FIRST_BAD_LAYER=1 KC_TRANSITION_ORACLE=FAIL" 9
orc oracle.clean.n9.12222 clean 0 "KC_TRANSITION_ORACLE_LEG=9:1,2,2,2,2:PASS KC_TRANSITION_ORACLE_FIRST_BAD_LAYER=-1 KC_TRANSITION_ORACLE=PASS" 9 --b0 1,2,2,2,2
orc oracle.M7.n9.12222 M7 1 "KC_TRANSITION_ORACLE_LEG=9:1,2,2,2,2:FAIL KC_TRANSITION_ORACLE_FIRST_BAD_LAYER=1 KC_TRANSITION_ORACLE=FAIL" 9 --b0 1,2,2,2,2
T1=TestQ918KcTransitionOracle.test_clean_tree_passes_n9_both_budgets_and_n13
T2=TestS5MidjoinQ822.test_n9_cli_matches_the_independent_python_leg_with_brute_force
t(){ # label source target -> last line of the unittest output
  if [ "$2" = clean ]; then env -u ROAE_TESTS_SOLVE_SRC -u SOLVE_F1_KEEP_LAYERS -u SOLVE_BIN TMPDIR="$W/tmp" timeout 2400 python3 tests.py -v "$3" > "$W/$1.log" 2>&1
  else env -u SOLVE_F1_KEEP_LAYERS -u SOLVE_BIN ROAE_TESTS_SOLVE_SRC="$W/M7.c" TMPDIR="$W/tmp" timeout 2400 python3 tests.py -v "$3" > "$W/$1.log" 2>&1; fi
  echo "rc=$? $(grep -c '^Ran 1 test in' "$W/$1.log") $(tail -1 "$W/$1.log")"; }
req "tests.oracle.clean" "$(t oracle_clean clean $T1)" "rc=0 1 OK"
req "tests.oracle.M7" "$(t oracle_M7 M7 $T1)" "rc=1 1 FAILED (failures=1)"
req "tests.oracle.M7.reason" "$(grep -c -x 'KC_TRANSITION_ORACLE_FIRST_BAD_LAYER=1' "$W/oracle_M7.log")" 1
req "tests.midjoin.clean" "$(t midjoin_clean clean $T2)" "rc=0 1 OK"
req "tests.midjoin.M7" "$(t midjoin_M7 M7 $T2)" "rc=1 1 FAILED (failures=1)"
req "tests.midjoin.M7.reason" "$(grep -c -x 'MIDJOIN=FAIL:kw-state-missing-7' "$W/midjoin_M7.log")" 1
[ -z "$bad" ] && { echo "Q1173_PUBLIC_KILL=PASS"; exit 0; }
echo "Q1173_PUBLIC_KILL=FAIL($(echo $bad | tr ' ' ','))"; exit 1
