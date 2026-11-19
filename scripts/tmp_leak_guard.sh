#!/usr/bin/env bash
# tmp_leak_guard.sh [--selftest] [--] CMD...      (default CMD: python3 tests.py)
#
# Q-1158 (2026-11-19, draft, WARN-ONLY to start): run CMD under a fresh private TMPDIR, then report
# every top-level entry CMD left there that the allowlist does not name. The orchestrator's root
# disk filled on 2026-11-18 partly from test and gate runs that left dirs in /tmp
# (reviews/review_2026_09_27/TMP_LEAK_AUDIT.md in the private repo, 15 sites).
#
# Verdict (whole line): TMP_LEAK_GUARD=PASS | FAIL | ERROR
#   PASS   CMD exited 0 and left nothing un-allowlisted        rc 0
#   FAIL   CMD left entries (each printed as "  [LEAK] name")   rc 1
#   ERROR  CMD itself exited non-zero, or the guard could not set up   rc 2
# --selftest prints TMP_LEAK_GUARD_SELFTEST=PASS|FAIL (positive, negative, allowlist and mutant
# controls; a gate must discriminate, and a claim of absence needs a positive control).
#
# LIMIT: a write to a HARD-CODED /tmp path escapes any TMPDIR guard (solve.c's kc selftest dirs,
# verify.c g6v_mkdtemp, perf_bench.sh, kc_midn_validate.sh). For those this guard prints a
# warn-only census of /tmp entries owned by this user, newer than the run, with those prefixes.
# Other lanes share /tmp, so the census is a WARNING by name, never a FAIL.
#
# Wiring: none yet. The proposal is that the record-host LEG_TESTS runs the suite through this
# guard and reports LEG_TMP_LEAK=FAIL beside the test verdict without turning the leg red, until
# the audit's section A fixes have landed.
set -uo pipefail
cd "$(dirname "$0")/.." || { echo "TMP_LEAK_GUARD=ERROR cannot reach repo root"; exit 2; }
ROOT=$(pwd)
ALLOW=${TMP_LEAK_GUARD_ALLOW:-$ROOT/scripts/tmp_leak_guard.allow}   # "<ERE><TAB><reason>" per row; '#' comments
BASE=${TMPDIR:-/tmp}
G=$(mktemp -d "$BASE/roae_tmpguard.XXXXXX") || { echo "TMP_LEAK_GUARD=ERROR mktemp"; exit 2; }
echo $$ > "$G/.pid"
trap 'chmod -R u+rwX -- "${G:?}" 2>/dev/null; rm -rf -- "${G:?}"' EXIT
# Reap OUR OWN stale roots from killed runs: a root whose .pid names a dead process. Never any
# other prefix, never a root without a .pid.
for o in "$BASE"/roae_tmpguard.*; do
  [ "$o" = "$G" ] && continue
  [ -f "$o/.pid" ] || continue
  kill -0 "$(cat "$o/.pid" 2>/dev/null)" 2>/dev/null && continue
  chmod -R u+rwX -- "$o" 2>/dev/null; rm -rf -- "${o:?}"
done
FIXED_TMP_RE='^(kc_|solve_selftest_resume_|g6v_|lc_selftest|lcs_scan|q908_join_|perf_bench_|kc_midn)'

# guard_run TDIR CMD... : run CMD with TMPDIR=TDIR; print leftovers; return 0 clean, 1 leak, 2 CMD error
guard_run() {
  local tdir=$1; shift
  mkdir -p "$tdir" || return 2
  TMPDIR="$tdir" "$@" > "$G/run.log" 2>&1; local rc=$?
  local pats left
  pats=$(grep -v '^#' "$ALLOW" 2>/dev/null | cut -f1 | sed '/^$/d')
  left=$(find "$tdir" -mindepth 1 -maxdepth 1 -printf '%f\n' \
           | { if [ -n "$pats" ]; then grep -vE -f <(printf '%s\n' "$pats"); else cat; fi; } | LC_ALL=C sort)
  if [ -n "$left" ]; then printf '%s\n' "$left" | sed 's/^/  [LEAK] /'; return 1; fi
  [ "$rc" -eq 0 ] || return 2
  return 0
}

census() {  # warn-only: hard-coded /tmp entries of ours, newer than this run
  find /tmp -maxdepth 1 -mindepth 1 -user "$(id -u)" -newer "$G/.pid" -printf '%f\n' 2>/dev/null \
    | grep -E "$FIXED_TMP_RE" | LC_ALL=C sort | sed 's/^/  [warn] hard-coded \/tmp entry: /'
}

if [ "${1:-}" = "--selftest" ]; then
  ok=1
  chk() { if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FAIL $1 (got '$2', want '$3')"; ok=0; fi; }
  out=$(guard_run "$G/p" python3 -c 'import tempfile; tempfile.mkdtemp(prefix="planted_")'); rc=$?
  chk "positive control: a planted mkdtemp is a leak" "$rc" 1
  chk "positive control: the leak is named" "$(printf '%s\n' "$out" | grep -c '\[LEAK\] planted_')" 1
  out=$(guard_run "$G/n" python3 -c 'import tempfile; tempfile.TemporaryDirectory().cleanup()'); rc=$?
  chk "negative control: a cleaned TemporaryDirectory is not a leak" "$rc" 0
  out=$(guard_run "$G/e" sh -c 'exit 3'); rc=$?
  chk "a failing command with nothing left is ERROR, not PASS" "$rc" 2
  A="$G/allow"; printf '^exec_lane_logs\\.\tintended keep (selftest row)\n' > "$A"
  out=$(ALLOW=$A; guard_run "$G/a1" sh -c 'mkdir "$TMPDIR/exec_lane_logs.x"'); rc=$?
  chk "allowlist control: an allowlisted keep passes" "$rc" 0
  : > "$A"
  out=$(ALLOW=$A; guard_run "$G/a2" sh -c 'mkdir "$TMPDIR/exec_lane_logs.x"'); rc=$?
  chk "allowlist control: the same keep FAILS once its row is gone" "$rc" 1
  # The mutant control (TMPDIR="$tdir" replaced, so the guard measures a dir the command does not
  # use) lives in tests.py TestTmpLeakGuardQ1158: this --selftest must then print FAIL.
  echo "TMP_LEAK_GUARD_SELFTEST=$([ "$ok" = 1 ] && echo PASS || echo FAIL)"
  [ "$ok" = 1 ]; exit $?
fi

[ "${1:-}" = "--" ] && shift
[ "$#" -gt 0 ] || set -- python3 tests.py
out=$(guard_run "$G/t" "$@"); rc=$?
[ -n "$out" ] && printf '%s\n' "$out"
census
case $rc in
  0) echo "TMP_LEAK_GUARD=PASS"; exit 0 ;;
  1) echo "  (command log: last lines)"; tail -5 "$G/run.log" | sed 's/^/    /'; echo "TMP_LEAK_GUARD=FAIL"; exit 1 ;;
  *) echo "  (command exited non-zero; last lines)"; tail -5 "$G/run.log" | sed 's/^/    /'; echo "TMP_LEAK_GUARD=ERROR"; exit 2 ;;
esac
