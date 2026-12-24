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
cd "$(dirname "$0")/.." || { echo "  [ERROR] cannot reach repo root"; echo "TMP_LEAK_GUARD=ERROR"; exit 2; }
ROOT=$(pwd)
ALLOW=${TMP_LEAK_GUARD_ALLOW:-$ROOT/scripts/tmp_leak_guard.allow}   # "<ERE><TAB><reason>" per row; '#' comments
BASE=${TMPDIR:-/tmp}
G=$(mktemp -d "$BASE/roae_tmpguard.XXXXXX") || { echo "  [ERROR] mktemp -d failed under $BASE"; echo "TMP_LEAK_GUARD=ERROR"; exit 2; }
# Round 2 (Codex Q1158 #2): .pid is written whole (temp file, then rename), so another guard never reads an
# empty or partial one.
# Round 3 (Codex Q1158 R2 #2): the .pid row is "<pid> <pid-namespace id>"; the namespace id is empty where
# /proc/<pid>/ns/pid cannot be read, and such a root is then never reaped by anyone.
MYNS=$(readlink "/proc/$$/ns/pid" 2>/dev/null) || MYNS=
echo "$$ $MYNS" > "$G/.pid.w" && mv -f -- "$G/.pid.w" "$G/.pid" || { echo "  [ERROR] could not write the pid file"; echo "TMP_LEAK_GUARD=ERROR"; rm -rf -- "${G:?}"; exit 2; }
trap 'chmod -R u+rwX -- "${G:?}" 2>/dev/null; rm -rf -- "${G:?}"' EXIT
# Reap OUR OWN stale roots from killed runs: a root whose .pid names a dead process. Never any
# other prefix, never a root without a .pid.
# Round 2 (Codex Q1158 #2, #3): a failed `kill -0` is not proof of death. A root is reaped only when it is a
# real directory (not a symlink) owned by this user, its .pid is a regular file holding a positive integer, and
# no process with that pid exists (/proc/<pid> absent; where /proc is not mounted, `ps -p` finds none). An
# empty, partial or non-numeric .pid, a live pid of any owner (EPERM included), or anything unusual: skipped.
# (Round 4: "a live pid of any owner" holds only where /proc shows every process; see hidepid below.)
# Round 3 (Codex Q1158 R2 #2, #3): death must be PROVEN, never inferred from a failed lookup. _pid_dead
# succeeds only when this guard can read its own pid namespace id, the .pid row names the SAME namespace, and
# /proc/<pid> is absent. A row with no namespace (an older guard, no /proc), another namespace (a container
# sharing TMPDIR), or no /proc at all: the root is kept. (The R2 `ps -p` fallback read a failing ps as death.)
# A root that passes is first RENAMED into this guard's own root and checked again there, so the checks and
# the chmod/rm act on the object just moved, not on whatever the old name points at by then; if the moved
# entry is no longer a real directory owned by us it is moved back and left alone.
# LIMIT: another process of THIS user can still swap entries inside our own root between the second check
# and the chmod; a pid that has been reused keeps its stale root (fail-safe).
# Round 4 (Codex Q1158 R3 #2): where /proc is mounted with a hidepid= other than off, another user's live
# process can be missing from /proc (hidepid=invisible, =ptraceable), so an absent /proc/<pid> proves nothing.
# The guard reads the /proc mount from mountinfo (TMP_LEAK_GUARD_MOUNTINFO names another file, for the tests)
# and, when it cannot show that every process is visible, proves no death at all: every root is then kept.
# Round 5 (Codex Q1158 R4 #1-#3), what "can show" means. Exactly ONE mountinfo row has the mount point /proc
# (two or more: mountinfo order is not stacking order, so the guard does not guess which one is visible, and
# keeps every root); that row is split at its first " - " separator field after the six fixed fields and the
# optional fields (a mount source or option spelled "-" is never taken for it), and the filesystem type after
# it is "proc"; and no option in that row's mount or super options is a hidepid= other than 0/off, or any
# subset=. The kernel takes the last of repeated options, and prints only one, non-default, hidepid; a row
# naming hidepid more than once with any non-off value is kept rather than ordered. subset=pid hides the
# top-level entries that are not about processes, not other users' processes; the guard keeps every root under
# it all the same, as a reading of /proc it was not built for (fail safe, not a claim about what it hides).
MOUNTINFO=${TMP_LEAK_GUARD_MOUNTINFO:-/proc/self/mountinfo}
_proc_shows_all() {
  # awk prints the joined mount and super options of the one /proc row, or exits 1 (none, several, malformed,
  # not proc). Fields 1-6 are fixed; optional fields follow; the first lone "-" from field 7 on ends them.
  local opts
  opts=$(awk '$5 == "/proc" {
                n++; sep = 0
                for (i = 7; i <= NF; i++) if ($i == "-") { sep = i; break }
                if (!sep || sep + 3 != NF || $(sep + 1) != "proc") bad = 1
                o = $6 "," $(sep + 3) }
              END { if (n != 1 || bad) exit 1; print o }' "$MOUNTINFO" 2>/dev/null) || return 1
  local -a list; local opt
  IFS=, read -r -a list <<< "$opts"
  for opt in "${list[@]}"; do
    case "$opt" in
      hidepid=0|hidepid=off) ;;
      hidepid=*|subset=*) return 1 ;;
    esac
  done
  return 0
}
PROC_ALL=0; _proc_shows_all && PROC_ALL=1
_pid_dead() {
  [ "$PROC_ALL" = 1 ] || return 1
  [ -n "$MYNS" ] && [ -d /proc/self ] || return 1
  [ "$2" = "$MYNS" ] || return 1
  [ ! -e "/proc/$1" ]
}
n=0
for o in "$BASE"/roae_tmpguard.*; do
  [ "$o" = "$G" ] && continue
  [ -d "$o" ] && [ ! -L "$o" ] && [ -O "$o" ] || continue
  [ -f "$o/.pid" ] && [ ! -L "$o/.pid" ] || continue
  op=$(cat -- "$o/.pid" 2>/dev/null) || continue
  ons=${op#* }; op=${op%% *}
  [ "$ons" != "$op" ] || continue            # no namespace field: keep
  case "$op" in ''|*[!0-9]*|0*) continue ;; esac
  _pid_dead "$op" "$ons" || continue
  n=$((n + 1)); m="$G/reap.$n"
  mv -T -- "$o" "$m" 2>/dev/null || continue
  if [ -d "$m" ] && [ ! -L "$m" ] && [ -O "$m" ]; then
    chmod -R u+rwX -- "$m" 2>/dev/null; rm -rf -- "${m:?}"
  else
    mv -T -- "$m" "$o" 2>/dev/null
  fi
done
FIXED_TMP_RE='^(kc_|solve_selftest_resume_|g6v_|lc_selftest|lcs_scan|q908_join_|perf_bench_|kc_midn)'

# guard_run TDIR CMD... : run CMD with TMPDIR=TDIR; print leftovers; return 0 clean, 1 leak, 2 CMD error
# (or a census that could not be taken).
# Round 2 (Codex Q1158 #4, #11): the census is checked. An unreadable allowlist, an invalid ERE in it, or a
# `find` that fails is ERROR (rc 2), never an empty census read as PASS. Entries are read NUL-separated and
# each name is matched whole (bash [[ =~ ]]), so a name made only of newlines is still a leftover; a leftover
# is printed with printf %q so such a name is visible.
guard_run() {
  local tdir=$1; shift
  mkdir -p "$tdir" || return 2
  TMPDIR="$tdir" "$@" > "$G/run.log" 2>&1; local rc=$?
  local -a pats=() left=()
  local row pat name hit r
  # Round 3 (Codex Q1158 R2 #4): `[ -r ]` is true of a readable DIRECTORY, whose `read` then failed (EISDIR)
  # with the loop's status unchecked, so the pattern list was empty and a clean run PASSed. The allowlist
  # must now be a regular file, read whole by `cat` whose status is checked.
  local body
  if [ -e "$ALLOW" ] || [ -L "$ALLOW" ]; then
    [ -f "$ALLOW" ] || { echo "  [ERROR] allowlist $ALLOW is not a regular file"; return 2; }
    body=$(cat -- "$ALLOW") || { echo "  [ERROR] allowlist $ALLOW could not be read"; return 2; }
    while IFS= read -r row || [ -n "$row" ]; do
      case "$row" in '#'*|'') continue ;; esac
      pat=${row%%$'\t'*}
      [ -n "$pat" ] || continue
      [[ x =~ $pat ]]; r=$?
      [ "$r" -le 1 ] || { echo "  [ERROR] allowlist row is not a valid ERE: $pat"; return 2; }
      pats+=("$pat")
    done <<< "$body"
  fi
  # Round 3 (Codex Q1158 R2 #5): a command that renamed its TMPDIR and left a symlink in its place gave an
  # empty census (`find` does not follow its starting link) and PASS. The path handed out must still hold a
  # real directory. Round 4 (Codex Q1158 R3 #6, a stated limit): only the type is checked, not that it is the
  # same directory (no device/inode is kept), so a command that swaps its TMPDIR for a new empty dir passes.
  [ -d "$tdir" ] && [ ! -L "$tdir" ] || { echo "  [ERROR] $tdir is no longer a real directory (moved, removed or replaced by a link)"; return 2; }
  find "$tdir" -mindepth 1 -maxdepth 1 -printf '%f\0' > "$G/census.$$" 2>"$G/census.err" \
    || { echo "  [ERROR] census of $tdir failed: $(head -c 300 "$G/census.err")"; return 2; }
  while IFS= read -r -d '' name; do
    hit=0
    for pat in "${pats[@]}"; do [[ $name =~ $pat ]] && { hit=1; break; }; done
    [ "$hit" = 1 ] || left+=("$name")
  done < "$G/census.$$"
  rm -f -- "$G/census.$$" "$G/census.err"
  if [ "${#left[@]}" -gt 0 ]; then
    for name in "${left[@]}"; do printf '  [LEAK] %q\n' "$name"; done | LC_ALL=C sort
    return 1
  fi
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
  # Round 2 (Codex Q1158 #4, #11): a census that cannot be taken is ERROR, and a newline-only name is a leak.
  printf '[\tbad row (invalid ERE)\n' > "$A"
  out=$(ALLOW=$A; guard_run "$G/a3" true); rc=$?
  chk "an invalid allowlist ERE is ERROR, not PASS" "$rc" 2
  : > "$A"
  out=$(ALLOW=$A; guard_run "$G/u" sh -c 'mkdir "$TMPDIR/left" && chmod 000 "$TMPDIR"'); rc=$?
  chmod 700 "$G/u" 2>/dev/null
  if [ -r "$G/u" ] && [ "$(id -u)" != 0 ]; then
    chk "an unreadable TMPDIR (census failed) is ERROR, not PASS" "$rc" 2
  fi
  out=$(ALLOW=$A; guard_run "$G/nl" sh -c 'mkdir "$TMPDIR/
"'); rc=$?
  chk "a leftover named by a single newline is a leak" "$rc" 1
  # Round 3 (Codex Q1158 R2 #4, #5): a directory as the allowlist, and a TMPDIR swapped for a link, are ERROR.
  mkdir -p "$G/adir"
  out=$(ALLOW=$G/adir; guard_run "$G/a4" true); rc=$?
  chk "an allowlist that is a directory is ERROR, not PASS" "$rc" 2
  out=$(ALLOW=$A; guard_run "$G/sw" sh -c 'mkdir "$TMPDIR/left" && mv "$TMPDIR" "$TMPDIR.saved" && ln -s "$TMPDIR.saved" "$TMPDIR"'); rc=$?
  chk "a TMPDIR replaced by a link to itself is ERROR, not PASS" "$rc" 2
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
