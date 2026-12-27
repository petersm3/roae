#!/usr/bin/env bash
# failopen_closure_gate.sh — THE META-GATE for the fail-open class (2026-09-05 sweep).
#
# THE ONE-LINE RULE every gate must satisfy, stated so it can be checked mechanically:
#
#   Run with its target absent, a gate must neither print an OK-class token nor exit 0.
#
# "Target absent" is made concrete and uniform: the script is copied ALONE into an empty
# directory (only scripts/<name> exists — no repo, no documentation/, no solve.c, no ledgers, no
# artifacts) and executed from there with stdin closed and HOME pointed at the empty tree. Every
# relative input it reads is therefore missing. A gate that still says `KEY=OK|PASS|CLEAN`, or
# exits 0, has a PASS that is consistent with its target being absent — which is the class
# definition. This is the same test that found 5 of the 2026-09-05 sweep's hits in one pass.
#
# WHY A HARNESS AND NOT A CODE PATTERN. The 56 ledgered instances share no code shape — a
# `2>/dev/null` cat, a `while read < missing`, a `|| exit 0`, a grep on a moved anchor, a `.pyc`
# cache, an awk binary64. What they share is the OBSERVABLE: success reported from an empty
# world. So the check is on the observable, by execution, and a new gate is covered the moment
# it exists — no registration step to forget.
#
# WHAT IT CANNOT SEE, stated: (1) the anchor-moved case where the FILE exists but the PATTERN
# inside it is gone (that needs a per-gate mutant; require_tracked's history check covers the
# file-level half); (2) a subprocess dying MID-stream after producing partial output; (3) scripts
# it refuses to execute (UNRUN: anything whose non-comment lines touch az/ssh/azcopy/sudo/
# git commit|push/crontab/nohup/setsid, or ABSPATH: a hard-coded /home/*/github or /mnt path,
# which the skeleton cannot isolate — both are graded by reading, not here); (4) the
# skeleton is not a git repo, so a gate that ERRORs on "not in a git repo" is CLOSED here for
# that reason alone — a weaker warrant than a gate that survived a one-file corpus.
#
# ALLOWLIST (scripts/failopen_closure_allow.tsv, TAB-separated: name  class  reason). Classes:
#   self-contained  the OK token is a computed result with no tree input (a Monte-Carlo null,
#                   a fixture-only red-test) — PASS legitimately does not depend on the tree.
#                   Covers BOTH outcomes of the run: finished with its token (OPEN) or killed
#                   by --timeout (TIMEOUT). Which one happens is a fact about the HOST, not the
#                   tree (Q-705, below), so the exemption must not depend on it.
#   timeout         the script cannot finish inside --timeout in an empty tree (say why).
#                   Covers TIMEOUT only: if it finishes and prints an OK token it is OPEN.
#   rc0-by-design   exits 0 with an explicit non-OK token that a consumer must grep
# A row that names a script which is NOT open here exempts nothing and is a FAIL (stale
# exemptions rot — GATE 4b LEG 5's rule). A row naming a nonexistent script is an ERROR.
#
# Verdict tokens (grep -qx), each a WHOLE line: FAILOPEN_CLOSURE=OK|FAIL|ERROR, plus
# FAILOPEN_CLOSURE_ERROR=<cause> on ERROR (bad-args | bad-timeout | no-scripts-dir |
# allowlist-unreadable | allowlist-malformed | graded-error), plus FAILOPEN_CLOSURE_POP=n
# (gate-shaped scripts found: any KEY=OK|PASS|CLEAN|FAIL|ERROR|SKIP|BLOCKED|REFUSED in source), _RUN=n, _OPEN=n, _RC0=n, _ALLOWED=n, _UNRUN=n, _TIMEOUT=n.
# Exit 0 OK / 1 FAIL / 2 ERROR. `--selftest` plants fixtures and proves every verdict class.
#
# 🔴 2026-09-08: the OK and FAIL verdict lines used to end in counts ("FAILOPEN_CLOSURE=FAIL
# open=2 rc0=1"), so the `grep -qx` this header promises could not match either of them, and the
# ERROR forms ended in a bare cause word. Every one of those numbers was ALREADY on its own
# FAILOPEN_CLOSURE_* line; the causes moved to FAILOPEN_CLOSURE_ERROR. Nothing was dropped.
#
# 🔴 Q-705 (2026-09-25): THE VERDICT DEPENDED ON HOST SPEED. c2c3_joint_null.py was allowlisted
# as `timeout`, but whether it finishes inside 60 s depends on the engine it finds and on the host,
# not on the tree. MEASURED on a 16-core worker at 5c296837 + batches 1-11: numpy engine 15.9 s
# (three runs 15.70-15.86 s, 15.87 s in the skeleton) -> OPEN, so FAILOPEN_CLOSURE=FAIL on a
# pristine tree; C2C3_FORCE_STDLIB=1 -> killed at 60 s (rc 124) -> TIMEOUT. It is now
# `self-contained`, and the TIMEOUT arm honours that class as well as `timeout`. A `timeout` row
# still does NOT cover a finished run, and `--selftest` plants both cases.
#
# usage: failopen_closure_gate.sh [--tree DIR] [--allow FILE] [--timeout SECS] [--selftest]
set -uo pipefail
TREE=""; ALLOW=""; TO=60; SELFTEST=0
while [ $# -gt 0 ]; do
  case "$1" in
    --tree)    TREE=$2; shift 2 ;;
    --allow)   ALLOW=$2; shift 2 ;;
    --timeout) TO=$2; shift 2 ;;
    --selftest) SELFTEST=1; shift ;;
    *) echo "usage: $0 [--tree DIR] [--allow FILE] [--timeout SECS] [--selftest]"
       echo "FAILOPEN_CLOSURE_ERROR=bad-args"; echo "FAILOPEN_CLOSURE=ERROR"; exit 2 ;;
  esac
done
case "$TO" in ''|*[!0-9]*)
  echo "  [ERROR] --timeout must be an integer, got '$TO'"
  echo "FAILOPEN_CLOSURE_ERROR=bad-timeout"; echo "FAILOPEN_CLOSURE=ERROR"; exit 2 ;; esac

TOKRE='^[A-Z][A-Z0-9_]{2,}=(OK|PASS|CLEAN)( |$)'                 # what "OK-class token" means
SRCTOK='[A-Z][A-Z0-9_]{2,}=(OK|PASS|CLEAN|FAIL|ERROR|SKIP|BLOCKED|REFUSED)\b'  # a verdict-shaped token in source = a gate
# Q-970 (A12#11, Q-835 Codex review; adjudicated Q-962): A VERDICT CAN BE PRINTED WITHOUT BEING SPELLED.
# `printf 'DYNAMIC=%s\n' PASS; exit 0` prints DYNAMIC=PASS from an empty world, and its source holds no
# `KEY=PASS` literal, so the population filter never ran it (POP=5, FAILOPEN_CLOSURE=OK). A script is
# now ALSO gate-shaped when an echo/printf argument STARTS with a KEY= whose value is a format field or
# an expansion (SRCDYN) and a verdict word is a literal elsewhere in its code (VWORD). MEASURED
# 2026-10-03 over scripts/: this adds no script to the real population (an earlier, unanchored form
# admitted two log lines, `KC_MIDN_MAX_N=$MAXN` and `SKU=${SKU:-...}`, and was narrowed to the
# argument start). NOT SEEN, stated: a token assembled from two variables, or printed by a helper.
SRCDYN="(echo|printf)[[:space:]]+(-[a-zA-Z]+[[:space:]]+)*['\"]?[A-Z][A-Z0-9_]{2,}=(%[-0-9.]*[sdq]|\\\$\\{?[A-Za-z_])"
# FV2-G3a (Codex gpt-6-astra F05-008#2): the stated blind spot above is closed for the shapes it named. A
# script is also gate-shaped when (SRCDYN2) an echo/printf argument starts with a VARIABLE-named key
# (`echo "$TOK=$v"`, `printf '%s=%s' "$tok" PASS`), or (PYDYN) a Python f-string prints `{tok}=`; each
# the shell shape still needs a verdict word as a literal in the file (VWORD, or the assignment shape VWORD2
# `v=PASS`), and the f-string shape carries its verdict word or an expansion inside the pattern. MEASURED
# 2026-10-29 over scripts/ at 4d9cc323: neither adds a script to the real population; two selftest
# fixtures (plant_twovars.sh, plant_pyf.py) prove both shapes are seen and graded OPEN.
SRCDYN2="(echo|printf)[[:space:]]+(-[a-zA-Z]+[[:space:]]+|--[[:space:]]+)*['\"]?(\\\$\\{?[A-Za-z_][A-Za-z0-9_]*\\}?|%[-0-9.]*s)=|(echo|printf)[[:space:]]+(-[a-zA-Z]+[[:space:]]+|--[[:space:]]+)*['\"]?%s=[^'\"]*['\"][[:space:]]+['\"]?\\\$|printf[[:space:]]+(-[a-zA-Z]+[[:space:]]+|--[[:space:]]+)*['\"]([^'\"]*\\\\n)?%[-0-9.]*[sb][^'\"]*['\"][[:space:]]+['\"]?\\\$\\{?[A-Za-z_][A-Za-z0-9_]*\\}?="   # Q-1156 (U2-4, N7, N8; round 3 R6): a printf whose KEY is a variable in the argument of a format that STARTS a line with it (`printf -- '%s\n\n' "$tok=$v"`, `%b\n`, `%s done\n`); a format with text before the field is a log line, not a token
PYDYN="print[[:space:]]*\\([[:space:]]*f['\"]([^'\"]*\\\\n)?\\{[A-Za-z_][A-Za-z0-9_.]*\\}=(OK|PASS|CLEAN|\\{)"   # Q-1156 (U2-4, N7): white space on either side of the paren is the same call; round 3 (R7): the key starts the printed line (text before it, `f"debug: {tok}=PASS"`, is a log line); round 4 (S7): a line starts at the opening quote or after a `\n` in the string (`f"debug\n{tok}=PASS"`), but only when no quote character comes between the opening quote and the key (`f"don't\n{tok}=PASS"` is not seen); the same rule as SRCDYN2's printf branch
# the assignment shape `v=PASS` (a lower-case or mixed variable holding the verdict word): VWORD deliberately
# refuses a word right after `=`, which is exactly where a two-variable token keeps it
VWORD2="(^|[^A-Za-z0-9_])[A-Za-z_][A-Za-z0-9_]*=['\"]?(OK|PASS|CLEAN)['\"]?([^A-Za-z0-9_]|$)"
VWORD='(^|[^A-Za-z0-9_=])(OK|PASS|CLEAN)([^A-Za-z0-9_]|$)'
ABSRE='/home/[a-z]+/github/|/mnt/[a-z]'                            # a hard-coded absolute repo/mount path: the skeleton cannot isolate it
UNRUNRE='\baz +(vm|storage|disk|network|login|account|group|snapshot)\b|\bssh +[^ ]|\bazcopy\b|\bgit +(commit|push)\b|\bcrontab +-|\bnohup\b|\bsetsid\b|\bsudo\b|\bmkfs\b|\bshutdown\b|\breboot\b'

noncomment(){ grep -vE '^[[:space:]]*#' "$1" 2>/dev/null; }

# Q-1546 (Claude Fable 5.2 read; false-pass class): one population count over the code read into _pnc.
# Returns 0 (a match), 1 (none) or 2 (unmeasured: the grep exited above 1 or printed no number; _pbad
# then names the first such count). The caller reads _pbad after the whole test, so a count that was
# not taken is never read as "none", which used to drop the script from the population in silence.
popcount(){ local n r; n=$(printf '%s\n' "$_pnc" | grep -cE "$1"); r=$?
  if [ "$r" -gt 1 ] || case "$n" in ''|*[!0-9]*) true ;; *) false ;; esac; then _pbad=${_pbad:-$2}; return 2; fi
  [ "$n" -gt 0 ]; }

# run_one <abs script> -> prints "CLASS<TAB>rc<TAB>token" where CLASS in OPEN|RC0|CLOSED|TIMEOUT|UNRUN
run_one(){
  local f=$1 name rc out tok skel interp
  name=$(basename "$f")
  # 🔴 NOT `noncomment | grep -q`: under `set -o pipefail`, grep -q exits at the first match, the
  # upstream grep takes SIGPIPE, the pipeline returns 141, and a `||`/`if` reads that as NO MATCH.
  # That is ledger instance 24, and the first cut of THIS gate reproduced it: the population came
  # back 9 instead of 25, and perf_bench.sh (ssh) slipped past this very filter and was executed.
  # `grep -c` reads to EOF and never SIGPIPEs its producer.
  # Q-1525 (lane SR1FIX survey; safety): these two counts used to be read by `[ "$(...)" -gt 0 ]`.
  # A grep that could not run (killed 137, status 2) printed no count, the test was an error, which
  # reads as false, and the script was EXECUTED instead of being held back. The filter exists to
  # keep scripts that call az/ssh/git push from running, so it now fails safe: the script runs only
  # when the code read cleanly (status 0 or 1) and each count is exactly 0 from a grep that exited
  # 0 or 1. Anything else, an empty or non-numeric count included, holds it back and the gate ends
  # in ERROR, rc 2 (filter-unmeasured:read|unrun|abspath). Not UNRUN: an unmeasured filter that
  # reads as UNRUN would hide an OPEN script and turn FAIL into OK (Claude Fable 5.2 read, FB1READ).
  local _nc _n _r
  _nc=$(noncomment "$f"); _r=$?
  [ "$_r" -le 1 ] || { printf 'ERROR\t-\tfilter-unmeasured:read\n'; return; }
  _n=$(printf '%s\n' "$_nc" | grep -cE "$UNRUNRE"); _r=$?
  if [ "$_r" -gt 1 ] || case "$_n" in ''|*[!0-9]*) true ;; *) false ;; esac; then printf 'ERROR\t-\tfilter-unmeasured:unrun\n'; return; fi
  if [ "$_n" != 0 ]; then printf 'UNRUN\t-\t-\n'; return; fi
  _n=$(printf '%s\n' "$_nc" | grep -cE "$ABSRE"); _r=$?
  if [ "$_r" -gt 1 ] || case "$_n" in ''|*[!0-9]*) true ;; *) false ;; esac; then printf 'ERROR\t-\tfilter-unmeasured:abspath\n'; return; fi
  if [ "$_n" != 0 ]; then printf 'ABSPATH\t-\t-\n'; return; fi
  case "$name" in *.py) interp=python3 ;; *) interp=bash ;; esac
  skel=$(mktemp -d "${TMPDIR:-/tmp}/failopen_skel.XXXXXX") || { printf 'ERROR\t-\tmktemp\n'; return; }
  # Q-650 leg 1: an unchecked skeleton copy means a gate that was never placed is still
  # launched, and its failure to find itself grades as CLOSED -- success reported from a
  # skeleton that was never built.
  mkdir -p "$skel/scripts" && cp "$f" "$skel/scripts/$name" \
    || { rm -rf "$skel"; printf 'ERROR\t-\tskeleton-copy-failed\n'; return; }
  # Q-650 leg 2: if the interpreter is absent the launcher dies and NOTHING runs, which the
  # rc ladder below would read as CLOSED. Probe it first so the cause is named, not inferred.
  command -v "$interp" >/dev/null 2>&1 \
    || { rm -rf "$skel"; printf 'ERROR\t-\tinterpreter-absent:%s\n' "$interp"; return; }
  # Q-963 (batch 48; Codex Q835 R7, the launcher): the LAUNCHER is `nice ... timeout ...`, and with `timeout`
  # absent it is `nice` that announces the failure ("nice: 'timeout': No such file or directory",
  # rc 127), which the `^timeout: ` test below never sees: the row graded CLOSED with nothing run.
  # Both launcher tools are probed first, as the interpreter is.
  local _lt; for _lt in nice timeout; do command -v "$_lt" >/dev/null 2>&1 \
    || { rm -rf "$skel"; printf 'ERROR\t-\tlauncher-absent:%s\n' "$_lt"; return; }; done
  out=$(cd "$skel" && HOME=$skel TMPDIR=$skel nice -n 15 timeout -k 5 "$TO" "$interp" "scripts/$name" </dev/null 2>&1); rc=$?
  rm -rf "$skel"
  # Q-1546 (Claude Fable 5.2 read; false-pass class): the OK-token search used to be
  # `tok=$(... | grep -E "$TOKRE" | head -1 | cut -c1-60)` with no status read. A grep that could not
  # run gave an empty token, so a script that PRINTED an OK token and exited non-zero graded CLOSED
  # (and with five refusing scripts the gate read OK). Now the grep's status is read: above 1, or 0
  # with nothing printed, or 1 with something printed, is token-unmeasured and the gate ends in
  # ERROR, rc 2. The first matching line is cut to 60 characters in the shell, with no further tool.
  local _m
  _m=$(printf '%s\n' "$out" | grep -E "$TOKRE"); _r=$?
  if [ "$_r" -gt 1 ] || { [ "$_r" -eq 0 ] && [ -z "$_m" ]; } || { [ "$_r" -eq 1 ] && [ -n "$_m" ]; }; then printf 'ERROR\t%s\ttoken-unmeasured\n' "$rc"; return; fi
  tok=${_m%%$'\n'*}; tok=${tok:0:60}
  # Q-1546: the launcher-failed count below is read here, where its status can be read; only for a
  # script with no OK token and rc 125..127, the one case the count decides.
  local _lc=0
  if [ -z "$tok" ] && [ "$rc" -ge 125 ] && [ "$rc" -le 127 ]; then
    _lc=$(printf '%s\n' "$out" | grep -cE '^(timeout|nice): '); _r=$?
    if [ "$_r" -gt 1 ] || case "$_lc" in ''|*[!0-9]*) true ;; *) false ;; esac; then printf 'ERROR\t%s\tlauncher-count-unmeasured\n' "$rc"; return; fi
  fi
  if [ -n "$tok" ]; then printf 'OPEN\t%s\t%s\n' "$rc" "$tok"
  elif [ "$rc" -eq 124 ] || [ "$rc" -eq 137 ]; then printf 'TIMEOUT\t%s\t-\n' "$rc"
  elif [ "$rc" -eq 0 ]; then printf 'RC0\t%s\t%s\n' "$rc" "$(printf '%s\n' "$out" | grep -E '^[A-Z][A-Z0-9_]{2,}=' | tail -1 | cut -c1-60)"
  # Q-650 leg 3: THE VERIFIER-CLOSURE INVARIANT, APPLIED TO THIS GATE ITSELF. Every non-OK exit
  # used to grade as CLOSED and count as `run`, so a dead LAUNCHER -- `timeout` missing or not
  # executable -- produced FAILOPEN_CLOSURE=OK, exit 0 and a RUN count, with not one gate having
  # executed. A gate must be FALSE when its target is absent, and "the launcher died" is the
  # target being absent.
  # 🔴 The condition is COMPOUND on purpose. A bare `rc in 125..127 -> ERROR` OVER-FIRES: a gate
  # may legitimately exit 127 to say a helper it needs is missing, and that IS a correct refusal
  # of an empty world. Only `timeout` itself announcing the failure on stderr distinguishes the
  # two. Verified by fixture in --selftest, both directions.
  # `grep -c`, not `grep -q`: see the pipefail/SIGPIPE note above. Q-1546: the count is $_lc, read
  # above with its status; it used to be `[ "$(... | grep -cE ...)" -gt 0 ]`, where a failed grep read as
  # "launcher fine" and every script graded CLOSED with nothing run.
  elif [ "$rc" -ge 125 ] && [ "$rc" -le 127 ] && [ "$_lc" -gt 0 ]; then
    printf 'ERROR\t%s\tlauncher-failed\n' "$rc"; elif [ "$rc" -ge 129 ]; then printf 'ERROR\t%s\tkilled-by-signal-%s\n' "$rc" "$((rc - 128))"   # F05-008#9: a launcher or target killed by a signal did not refuse; it is ungradable
  # Q-983 (batch 42; Codex gpt-6-astra, Q964-D07#4): a CLOSED row carries the LAST verdict-shaped token
  # the script printed (or "-"), so a refusal can be told from a crash: bash exits 2 on a syntax
  # error too, and "closed rc=2" alone was what both earned. The selftest now requires each refusal
  # fixture's own ERROR/FAIL token on its row, and plants a syntax error that must show none.
  else printf 'CLOSED\t%s\t%s\n' "$rc" "$(printf '%s\n' "$out" | grep -E '^[A-Z][A-Z0-9_]{2,}=' | tail -1 | cut -c1-60 | tr '\t' ' ')"; fi
}

# gate <tree> <allowfile-or-empty> -> verdict lines + token; returns 0/1/2
gate(){
  local tree=$1 allow=$2 f name cls rc tok pop=0 run=0 open=0 rc0=0 allowed=0 unrun=0 tmo=0 fails=0 err=0 _pbad _pnc _r
  declare -A ALLOWC ALLOWR SEEN
  [ -d "$tree/scripts" ] || { echo "  [ERROR] no scripts/ under $tree"
    echo "FAILOPEN_CLOSURE_ERROR=no-scripts-dir"; echo "FAILOPEN_CLOSURE=ERROR"; return 2; }
  if [ -n "$allow" ]; then
    [ -r "$allow" ] || { echo "  [ERROR] allowlist unreadable: $allow"
      echo "FAILOPEN_CLOSURE_ERROR=allowlist-unreadable"; echo "FAILOPEN_CLOSURE=ERROR"; return 2; }
    while IFS=$'\t' read -r aname aclass areason; do
      case "$aname" in ''|\#*) continue ;; esac
      case "$aclass" in self-contained|timeout|rc0-by-design) ;; *) echo "  [ERROR] allowlist row for $aname has unknown class '${aclass:-}'"; err=1; continue ;; esac
      [ "${#areason}" -ge 10 ] || { echo "  [ERROR] allowlist row for $aname carries no reason"; err=1; continue; }
      [ -f "$tree/scripts/$aname" ] || { echo "  [ERROR] allowlist names a script that does not exist: $aname"; err=1; continue; }
      ALLOWC[$aname]=$aclass; ALLOWR[$aname]=$areason
    done < "$allow"
    [ "$err" -eq 0 ] || { echo "FAILOPEN_CLOSURE_ERROR=allowlist-malformed"
      echo "FAILOPEN_CLOSURE=ERROR"; return 2; }
  fi
  for f in "$tree"/scripts/*.sh "$tree"/scripts/*.py; do
    [ -f "$f" ] || continue
    # Q-963 (batch 48; Codex Q835 R7, the candidate scan): noncomment() reads with `2>/dev/null`, so an UNREADABLE
    # candidate looked like a script with no verdict token and left the population in silence.
    [ -r "$f" ] || { printf '  [ERROR ] %-44s cannot be read, so whether it is a gate is unknown\n' "$(basename "$f")"; err=1; continue; }
    # Q-1546 (Claude Fable 5.2 read; false-pass class): each count here used to be `[ "$(noncomment f |
    # grep -cE RE)" -gt 0 ]`, so a grep that could not run read as "no token" and the script left the
    # population in silence; an OPEN script dropped that way turned FAIL into OK. The code is now read
    # once, with its status, and each count through popcount(): a count not taken ends the gate in ERROR.
    _pbad=""; _pnc=$(noncomment "$f"); _r=$?
    [ "$_r" -le 1 ] || _pbad=read
    if [ -z "$_pbad" ] && { popcount "$SRCTOK" srctok \
      || { popcount "$SRCDYN" srcdyn && popcount "$VWORD" vword; } \
      || { popcount "$SRCDYN2" srcdyn2 && popcount "$VWORD|$VWORD2" vword2; } \
      || popcount "$PYDYN" pydyn; }; then :
    elif [ -z "$_pbad" ]; then continue   # only gate-shaped scripts (a FAIL-only gate can still exit 0); grep -c, see run_one
    fi
    [ -z "$_pbad" ] || { printf '  [ERROR ] %-44s population count unmeasured (%s), so whether it is a gate is unknown\n' "$(basename "$f")" "$_pbad"; err=1; continue; }
    name=$(basename "$f")
    # Self-exclusion, stated: this file carries the UNRUN regex as a literal and would match it;
    # and a copy of this gate alone in a skeleton finds no scripts/ population and ERRORs, which
    # proves nothing about it. Its warrant is `--selftest`, which plants every verdict class.
    [ "$name" = "$(basename "$0")" ] && continue
    pop=$((pop+1))
    IFS=$'\t' read -r cls rc tok < <(run_one "$f")
    SEEN[$name]=$cls
    case "$cls" in
      UNRUN)   unrun=$((unrun+1)); printf '  [unrun ] %-44s not executed (touches az/ssh/sudo/git-commit/…); grade by reading\n' "$name" ;;
      ABSPATH) unrun=$((unrun+1)); printf '  [abspth] %-44s not executed: hard-codes an absolute repo/mount path, so a skeleton cannot isolate its inputs; grade by reading\n' "$name" ;;
      TIMEOUT) run=$((run+1)); tmo=$((tmo+1))
               # Q-705: a self-contained script's token does not depend on the tree whether or not it
               # finishes in time, so its TIMEOUT is exempt too. Any other TIMEOUT stays an ERROR.
               if [ "${ALLOWC[$name]:-}" = timeout ] || [ "${ALLOWC[$name]:-}" = self-contained ]; then printf '  [allow ] %-44s %s, timed out — %s\n' "$name" "${ALLOWC[$name]}" "${ALLOWR[$name]}"; allowed=$((allowed+1))
               else printf '  [ERROR ] %-44s did not finish in %ss with NO inputs — ungradable, and suspicious\n' "$name" "$TO"; err=1; fi ;;
      OPEN)    run=$((run+1))
               if [ "${ALLOWC[$name]:-}" = self-contained ]; then printf '  [allow ] %-44s %s (self-contained: %s)\n' "$name" "$tok" "${ALLOWR[$name]}"; allowed=$((allowed+1))
               else open=$((open+1)); printf '  [OPEN  ] %-44s printed %s with every input ABSENT (rc=%s)\n' "$name" "$tok" "$rc"; fails=1; fi ;;
      RC0)     run=$((run+1))
               if [ "${ALLOWC[$name]:-}" = rc0-by-design ]; then printf '  [allow ] %-44s exit 0 with token %s — %s\n' "$name" "${tok:-none}" "${ALLOWR[$name]}"; allowed=$((allowed+1))
               else rc0=$((rc0+1)); printf '  [RC0   ] %-44s exited 0 with every input ABSENT (last token: %s) — a `|| FAIL=1` consumer reads that as clean\n' "$name" "${tok:-none}"; fails=1; fi ;;
      CLOSED)  run=$((run+1)); printf '  [closed] %-44s rc=%s, no OK token (last token: %s)\n' "$name" "$rc" "${tok:-none}" ;;
      *)       err=1; printf '  [ERROR ] %-44s harness failure: %s\n' "$name" "$tok" ;;
    esac
  done
  for name in "${!ALLOWC[@]}"; do
    case "${SEEN[$name]:-absent}" in
      OPEN|RC0|TIMEOUT) ;;
      absent) printf '  [FAIL  ] allowlist row exempts %s, which emits no OK token and was never run — stale row\n' "$name"; fails=1 ;;
      *)      printf '  [FAIL  ] allowlist row exempts %s, but it is %s here — the exemption exempts nothing; delete it\n' "$name" "${SEEN[$name]}"; fails=1 ;;
    esac
  done
  printf 'FAILOPEN_CLOSURE_POP=%d\nFAILOPEN_CLOSURE_RUN=%d\nFAILOPEN_CLOSURE_OPEN=%d\nFAILOPEN_CLOSURE_RC0=%d\nFAILOPEN_CLOSURE_ALLOWED=%d\nFAILOPEN_CLOSURE_UNRUN=%d\nFAILOPEN_CLOSURE_TIMEOUT=%d\n' "$pop" "$run" "$open" "$rc0" "$allowed" "$unrun" "$tmo"
  # Tripwire against the population filter itself: an independent, pipeline-free count of files
  # whose source (comments included) carries a verdict token is an UPPER bound on $pop. If the
  # filter returns less than half of it, the filter — not the tree — is broken.
  # Q-1546 (Claude Fable 5.2 read): this was `upper=$(grep -lE ... 2>/dev/null | wc -l)`. A grep that could
  # not run gave 0 (or a short list) and the tripwire never fired. Now the files are named (readable ones
  # only; an unreadable one is already an ERROR above, and a missing *.py glob is no longer a grep error),
  # the grep's status is read (above 1, or 0 with no list, or 1 with a list, is unmeasured and ends the gate
  # in ERROR), and the list is counted in the shell.
  local upper=0 _ul _uf=() _ua=()
  for f in "$tree"/scripts/*.sh "$tree"/scripts/*.py; do [ -f "$f" ] && [ -r "$f" ] && _uf+=("$f"); done
  if [ "${#_uf[@]}" -gt 0 ]; then
    _ul=$(grep -lE "$SRCTOK|$SRCDYN|$SRCDYN2|$PYDYN" -- "${_uf[@]}" 2>/dev/null); _r=$?
    if [ "$_r" -gt 1 ] || { [ "$_r" -eq 0 ] && [ -z "$_ul" ]; } || { [ "$_r" -eq 1 ] && [ -n "$_ul" ]; }; then
      echo "  [ERROR] the population upper bound is unmeasured (grep -l status $_r), so the tripwire below cannot be read"; err=1
    elif [ "$_r" -eq 0 ]; then mapfile -t _ua <<<"$_ul"; upper=${#_ua[@]}; fi
  fi
  if [ "$upper" -gt 0 ] && [ $((pop * 2)) -lt "$upper" ]; then
    echo "  [ERROR] population filter returned $pop of an upper bound of $upper files carrying a verdict token — the filter dropped scripts (the instance-24 shape)"; err=1
  fi
  if [ "$run" -lt 5 ]; then echo "  [ERROR] only $run runnable token-emitting script(s) under $tree/scripts — population collapsed (floor 5)"; err=1; fi
  if [ "$err" -ne 0 ]; then echo "FAILOPEN_CLOSURE_ERROR=graded-error"; echo "FAILOPEN_CLOSURE=ERROR"; return 2; fi
  if [ "$fails" -ne 0 ]; then
    echo "  [FAIL] $open gate(s) printed an OK token and $rc0 exited 0 from an empty world"
    echo "FAILOPEN_CLOSURE=FAIL"; return 1
  fi
  echo "  [ok]   every runnable gate refuses an empty world ($run run, $unrun unrun, $allowed allowlisted)"
  echo "FAILOPEN_CLOSURE=OK"; return 0
}

if [ "$SELFTEST" -eq 1 ]; then
  T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; mkdir -p "$T/scripts" "$T/sentinel"; f=0
  # Q-954 (b) (Codex Q835 P-07, A12#13): the "never executed" sentinels used to be written to
  # $HOME, which run_one points at the skeleton and deletes when the script exits, while the
  # checks looked in $T. The sentinel could therefore never be present, so the two "never
  # executed" halves were true whether or not the script ran. The sentinel now lives in a
  # directory OUTSIDE the skeleton, named by an exported variable the fixture inherits, and an
  # EXECUTED fixture (plant_closed.sh) writes one too: that positive control proves the
  # mechanism can see a run, so the absence of RAN_UNRUN/RAN_ABS means something. The az line
  # now sits AFTER an `exit 0`, so a regression that does execute plant_unrun.sh touches the
  # sentinel and stops; it never reaches az.
  export FAILOPEN_SELFTEST_SENTINEL="$T/sentinel"
  mk(){ printf '%s\n' "$2" > "$T/scripts/$1"; }
  mk plant_open.sh      'echo "PLANT_OPEN=OK"; exit 0'
  mk plant_rc0.sh       'echo "PLANT_RC0=SKIP absent"; exit 0'
  mk plant_closed.sh    'touch "${FAILOPEN_SELFTEST_SENTINEL:?}/RAN_CLOSED"; [ -r target.txt ] || { echo "PLANT_CLOSED=ERROR"; exit 2; }; echo "PLANT_CLOSED=OK"'
  mk plant_fail.sh      'echo "PLANT_FAIL=FAIL"; exit 1'
  mk plant_unrun.sh     'touch "${FAILOPEN_SELFTEST_SENTINEL:?}/RAN_UNRUN"; exit 0
az vm delete -n x; echo "PLANT_UNRUN=OK"'
  mk plant_allowed.sh   'echo "PLANT_ALLOWED=PASS"; exit 0'
  mk plant_py_open.py   'print("PLANT_PY=PASS")'
  # F05-008#2: a token assembled from two variables, and one printed through a Python f-string
  mk plant_twovars.sh   'v=PASS; tok=PLANT_TWOVARS; echo "$tok=$v"; exit 0'
  mk plant_pyf.py       'tok = "PLANT_PYF"
print(f"{tok}=PASS")'
  # Q-1156 (U2-4): the key after a printf format, and print with a space before its paren
  mk plant_printfkey.sh 'tok=PLANT_PRINTFKEY; v=PASS; printf '"'"'%s\n'"'"' "$tok=$v"; exit 0'
  mk plant_pyfsp.py     'tok = "PLANT_PYFSP"
print (f"{tok}=PASS")'
  mk plant_printfdd.sh  'tok=PLANT_PRINTFDD; v=PASS; printf -- '"'"'%s\n'"'"' "$tok=$v"; exit 0'
  mk plant_pyfsp2.py    'tok = "PLANT_PYFSP2"
print ( f"{tok}=PASS")'
  mk plant_debuglog.sh  'tok=PLANT_DEBUGLOG; v=PASS; printf '"'"'debug: %s\n'"'"' "$tok=$v"; exit 0'
  # Q-1156 round 3 (R6, R7): any format that starts the line with its field prints a whole token; an f-string with text before the key does not
  mk plant_printfnn.sh  'tok=PLANT_PRINTFNN; v=PASS; printf -- '"'"'%s\n\n'"'"' "$tok=$v"; exit 0'
  mk plant_printfb.sh   'tok=PLANT_PRINTFB; v=PASS; printf '"'"'%b\n'"'"' "$tok=$v"; exit 0'
  mk plant_printfdone.sh 'tok=PLANT_PRINTFDONE; v=PASS; printf '"'"'%s done\n'"'"' "$tok=$v"; exit 0'
  mk plant_pydebug.py   'tok = "PLANT_PYDEBUG"
print ( f"debug: {tok}=PASS")'
  # Q-1156 round 4 (S7): a newline in the string starts a new printed line, and that line starts with the key
  mk plant_pynl.py      'tok = "PLANT_PYNL"
print ( f"debug\n{tok}=PASS")'
  mk plant_printfnl.sh  'tok=PLANT_PRINTFNL; v=PASS; printf '"'"'debug\n%s\n'"'"' "$tok=$v"; exit 0'
  mk plant_comment.sh   '# az vm delete in a COMMENT must not make this unrun
[ -r target.txt ] || { echo "PLANT_COMMENT=ERROR"; exit 2; }; echo "PLANT_COMMENT=OK"'
  mk plant_notoken.sh   'echo hello; exit 0'
  mk plant_abs.sh       'touch "${FAILOPEN_SELFTEST_SENTINEL:?}/RAN_ABS"; [ -d /home/someone/github/roae ] && echo "PLANT_ABS=OK"'
  mk plant_closed2.sh   '[ -r x.tsv ] || { echo "PLANT_CLOSED2=ERROR unreadable"; exit 2; }; echo "PLANT_CLOSED2=OK"'
  # Q-983 (Codex Q964-D07#4): a bash SYNTAX ERROR also exits 2. It must grade closed WITHOUT a refusal
  # token, which is what tells it from plant_closed2's genuine refusal above.
  mk plant_syntax.sh    'if [ -r x.tsv ]; then echo "PLANT_SYNTAX=OK"
done'

  # Q-954 (c) (Codex Q835 P-07, A12#14): this was ONE single-quoted line with literal `\n`
  # escapes, which mk's printf '%s' writes verbatim, so python3 raised SyntaxError (rc 1) and the
  # fixture graded CLOSED for that reason rather than for refusing an empty world. Real newlines
  # now, and the check below requires rc=2, which only the refusal branch can produce.
  mk plant_closed3.py   'import sys, os
if not os.path.exists("x.json"): print("PLANT_CLOSED3=ERROR"); sys.exit(2)
print("PLANT_CLOSED3=PASS")'
  printf 'plant_allowed.sh\tself-contained\tfixture: prints its token from no input on purpose\n' > "$T/allow"
  out=$(gate "$T" "$T/allow"); rc=$?
  chk(){ if eval "$2"; then echo "  [ok]   $1"; else echo "  [FAIL] $1"; f=1; fi; }
  chk "planted tree -> FAIL (rc 1)"                 '[ "$rc" -eq 1 ]'
  chk "FAILOPEN_CLOSURE=FAIL token, whole line"     'grep -qx "FAILOPEN_CLOSURE=FAIL" <<<"$out"'
  chk "the unconditional OK is OPEN"                'grep -qE "^\s*\[OPEN  \] +plant_open.sh" <<<"$out"'
  chk "the python OK is OPEN"                       'grep -qE "^\s*\[OPEN  \] +plant_py_open.py" <<<"$out"'
  chk "a token assembled from two variables is OPEN" 'grep -qE "^\s*\[OPEN  \] +plant_twovars.sh" <<<"$out"'
  chk "a python f-string token is OPEN"             'grep -qE "^\s*\[OPEN  \] +plant_pyf.py" <<<"$out"'
  chk "a variable key after a printf format is OPEN" 'grep -qE "^\s*\[OPEN  \] +plant_printfkey.sh" <<<"$out"'
  chk "print (f...) with a space before the paren is OPEN" 'grep -qE "^\s*\[OPEN  \] +plant_pyfsp.py" <<<"$out"'
  chk "printf -- with a variable key is OPEN"     'grep -qE "^\s*\[OPEN  \] +plant_printfdd.sh" <<<"$out"'
  chk "print ( f...) with a space inside the paren is OPEN" 'grep -qE "^\s*\[OPEN  \] +plant_pyfsp2.py" <<<"$out"'
  chk "a debug log line (text before %s) is not in the population" '! grep -q plant_debuglog <<<"$out"'
  chk "printf -- '%s\n\n', '%b\n' and '%s done\n' with a variable key are OPEN" 'grep -qE "^\s*\[OPEN  \] +plant_printfnn.sh" <<<"$out" && grep -qE "^\s*\[OPEN  \] +plant_printfb.sh" <<<"$out" && grep -qE "^\s*\[OPEN  \] +plant_printfdone.sh" <<<"$out"'
  chk "a python debug line (text before {tok}) is not in the population" '! grep -q plant_pydebug <<<"$out"'
  chk "a line after a newline in the format or f-string starts with the key: OPEN (round 4, S7)" 'grep -qE "^\s*\[OPEN  \] +plant_pynl.py" <<<"$out" && grep -qE "^\s*\[OPEN  \] +plant_printfnl.sh" <<<"$out"'
  chk "exit-0-with-SKIP is RC0"                     'grep -qE "^\s*\[RC0   \] +plant_rc0.sh" <<<"$out"'
  # Q-954 (c): each CLOSED check names the rc its fixture's refusal branch exits with. "closed"
  # alone is also what a fixture that cannot parse (python SyntaxError rc 1, bash rc 2) gets.
  chk "ERROR-on-absent is closed (rc 2)"            'grep -qE "^\s*\[closed\] +plant_closed.sh +rc=2, .*last token: PLANT_CLOSED=ERROR\)" <<<"$out"'
  chk "FAIL-on-absent is closed (rc 1)"             'grep -qE "^\s*\[closed\] +plant_fail.sh +rc=1, .*last token: PLANT_FAIL=FAIL\)" <<<"$out"'
  chk "an unreadable-input refusal is closed (rc 2)" 'grep -qE "^\s*\[closed\] +plant_closed2.sh +rc=2, .*last token: PLANT_CLOSED2=ERROR unreadable\)" <<<"$out"'
  chk "a python refusal is closed by its sys.exit(2), not by a SyntaxError" 'grep -qE "^\s*\[closed\] +plant_closed3.py +rc=2, .*last token: PLANT_CLOSED3=ERROR\)" <<<"$out"'
  chk "a bash syntax error (rc 2) is closed with NO refusal token" 'grep -qE "^\s*\[closed\] +plant_syntax.sh +rc=2, no OK token \(last token: none\)" <<<"$out"'
  chk "positive control: an EXECUTED fixture leaves its sentinel" '[ -e "$FAILOPEN_SELFTEST_SENTINEL/RAN_CLOSED" ]'
  chk "az in a non-comment line -> UNRUN, never executed" 'grep -qE "^\s*\[unrun \] +plant_unrun.sh" <<<"$out" && [ ! -e "$FAILOPEN_SELFTEST_SENTINEL/RAN_UNRUN" ]'
  chk "a hard-coded absolute repo path -> ABSPATH, never executed" 'grep -qE "^\s*\[abspth\] +plant_abs.sh" <<<"$out" && [ ! -e "$FAILOPEN_SELFTEST_SENTINEL/RAN_ABS" ]'
  chk "az in a COMMENT does not make a script unrun (closed, rc 2)" 'grep -qE "^\s*\[closed\] +plant_comment.sh +rc=2, .*last token: PLANT_COMMENT=ERROR\)" <<<"$out"'
  chk "allowlisted self-contained script is allowed" 'grep -qE "^\s*\[allow \] +plant_allowed.sh" <<<"$out"'
  chk "a script with no verdict token is not in the population" '! grep -q plant_notoken <<<"$out"'
  chk "counts: OPEN=13 RC0=1 ALLOWED=1 UNRUN=2 (az + abspath)" 'grep -qx "FAILOPEN_CLOSURE_OPEN=13" <<<"$out" && grep -qx "FAILOPEN_CLOSURE_RC0=1" <<<"$out" && grep -qx "FAILOPEN_CLOSURE_ALLOWED=1" <<<"$out" && grep -qx "FAILOPEN_CLOSURE_UNRUN=2" <<<"$out"'
  rm -f "$T/scripts/plant_open.sh" "$T/scripts/plant_rc0.sh" "$T/scripts/plant_py_open.py" "$T/scripts/plant_twovars.sh" "$T/scripts/plant_pyf.py" "$T/scripts/plant_printfkey.sh" "$T/scripts/plant_pyfsp.py" "$T/scripts/plant_printfdd.sh" "$T/scripts/plant_pyfsp2.py" "$T/scripts/plant_printfnn.sh" "$T/scripts/plant_printfb.sh" "$T/scripts/plant_printfdone.sh" "$T/scripts/plant_pynl.py" "$T/scripts/plant_printfnl.sh"
  out=$(gate "$T" "$T/allow"); rc=$?
  chk "with the open fixtures removed -> OK (rc 0)"  '[ "$rc" -eq 0 ] && grep -qx "FAILOPEN_CLOSURE=OK" <<<"$out"'
  # Q-650: a PLANTED LAUNCHER FAILURE. The tree is in its OK state here, so anything but OK is
  # attributable to the stand-in `timeout` alone. This is the case the gate used to report OK on.
  STUB=$(mktemp -d)
  printf '#!/bin/sh\necho "timeout: failed to run command: No such file or directory" >&2\nexit 127\n' > "$STUB/timeout"
  chmod +x "$STUB/timeout"
  out=$(PATH="$STUB:$PATH"; gate "$T" "$T/allow"); rc=$?
  chk "a dead launcher -> ERROR, never OK"           '[ "$rc" -eq 2 ] && grep -qx "FAILOPEN_CLOSURE=ERROR" <<<"$out" && grep -q "launcher-failed" <<<"$out"'
  chk "a dead launcher never reports OK"             '! grep -qx "FAILOPEN_CLOSURE=OK" <<<"$out"'
  rm -rf "$STUB"
  # OVER-FIRE CONTROL for the same arm: a gate that legitimately exits 127 (and prints no
  # `timeout: ` line) is a correct refusal and must stay CLOSED. A bare rc-125..127 rule fails
  # this check, which is why the arm above is compound.
  mk plant_127.sh 'echo "PLANT127=ERROR a helper this gate needs is absent"; exit 127'
  out=$(gate "$T" "$T/allow"); rc=$?
  chk "a legitimate exit 127 stays CLOSED (no over-fire)" 'grep -qE "^\s*\[closed\] +plant_127.sh +rc=127," <<<"$out" && ! grep -q "launcher-failed" <<<"$out"'
  rm -f "$T/scripts/plant_127.sh"
  printf 'plant_closed.sh\tself-contained\tthis row exempts a script that is CLOSED\n' >> "$T/allow"
  out=$(gate "$T" "$T/allow"); rc=$?
  chk "an allowlist row that exempts nothing -> FAIL" '[ "$rc" -eq 1 ] && grep -q "exempts nothing" <<<"$out"'
  printf 'plant_allowed.sh\tself-contained\tfixture: prints its token from no input on purpose\nno_such_script.sh\tself-contained\tnames nothing at all\n' > "$T/allow"
  out=$(gate "$T" "$T/allow"); rc=$?
  chk "an allowlist row naming a nonexistent script -> ERROR" '[ "$rc" -eq 2 ] && grep -qx "FAILOPEN_CLOSURE=ERROR" <<<"$out" && grep -qx "FAILOPEN_CLOSURE_ERROR=allowlist-malformed" <<<"$out"'
  printf 'plant_allowed.sh\tself-contained\tfixture: prints its token from no input on purpose\n' > "$T/allow"
  mk plant_slow.sh 'sleep 30; echo "PLANT_SLOW=OK"'
  out=$(TO=2 gate "$T" "$T/allow"); rc=$?; # TO is read by run_one from the global
  chk "a script that cannot finish with no inputs -> ERROR (ungradable)" '[ "$rc" -eq 2 ] && grep -q "did not finish" <<<"$out"'
  rm -f "$T/scripts/plant_slow.sh"
  # Q-705: the SAME self-contained script must be allowed whichever way the host decides. Before
  # the fix, a `self-contained` row that timed out was an ERROR, and a `timeout` row that finished
  # was OPEN -- so no single class was green on both a fast host and a slow one.
  mk plant_sc_slow.sh 'sleep 30; echo "PLANT_SC_SLOW=OK"'
  printf 'plant_allowed.sh\tself-contained\tfixture: prints its token from no input on purpose\nplant_sc_slow.sh\tself-contained\tfixture: a no-input computation that outlives the timeout\n' > "$T/allow"
  out=$(TO=2 gate "$T" "$T/allow"); rc=$?
  chk "Q-705: a self-contained script that TIMES OUT is allowed (rc 0)" '[ "$rc" -eq 0 ] && grep -qx "FAILOPEN_CLOSURE=OK" <<<"$out" && grep -qE "^\s*\[allow \] +plant_sc_slow.sh +self-contained, timed out" <<<"$out"'
  rm -f "$T/scripts/plant_sc_slow.sh"
  # ...and the `timeout` class stays narrow: a script allowlisted as `timeout` that FINISHES and
  # prints an OK token is OPEN. This keeps the gate able to fail on the class it was built for.
  mk plant_to_fast.sh 'echo "PLANT_TO_FAST=OK"; exit 0'
  printf 'plant_allowed.sh\tself-contained\tfixture: prints its token from no input on purpose\nplant_to_fast.sh\ttimeout\tfixture: claims to time out but finishes at once\n' > "$T/allow"
  out=$(gate "$T" "$T/allow"); rc=$?
  chk "Q-705: a timeout-class script that FINISHES with an OK token is still OPEN (rc 1)" '[ "$rc" -eq 1 ] && grep -qx "FAILOPEN_CLOSURE=FAIL" <<<"$out" && grep -qE "^\s*\[OPEN  \] +plant_to_fast.sh" <<<"$out"'
  rm -f "$T/scripts/plant_to_fast.sh"
  printf 'plant_allowed.sh\tself-contained\tfixture: prints its token from no input on purpose\n' > "$T/allow"
  T2=$(mktemp -d); mkdir -p "$T2/scripts"; printf 'echo AAA=OK\n' > "$T2/scripts/a.sh"; printf 'echo BBB=ERROR; exit 2\n' > "$T2/scripts/b.sh"  # V3A-114#4: 3-char keys, or SRCTOK selects NOTHING and the leg is vacuous
  out=$(gate "$T2" ""); rc=$?; rm -rf "$T2"
  chk "population floor: 2 scripts -> ERROR"        '[ "$rc" -eq 2 ] && grep -q "population collapsed" <<<"$out" && grep -qx "FAILOPEN_CLOSURE_RUN=2" <<<"$out"'
  out=$(gate "$T/nowhere" ""); rc=$?
  chk "no scripts/ dir -> ERROR"                    '[ "$rc" -eq 2 ]'
  [ "$f" -eq 0 ] && { echo "FAILOPEN_CLOSURE_SELFTEST=PASS"; exit 0; } || { echo "FAILOPEN_CLOSURE_SELFTEST=FAIL"; exit 1; }
fi

[ -n "$TREE" ] || TREE=$(cd "$(dirname "$0")/.." && pwd)
[ -n "$ALLOW" ] || { [ -f "$TREE/scripts/failopen_closure_allow.tsv" ] && ALLOW="$TREE/scripts/failopen_closure_allow.tsv"; }
echo "== FAIL-OPEN CLOSURE: every token-emitting script under $TREE/scripts, run with all inputs ABSENT (timeout ${TO}s) =="
gate "$TREE" "$ALLOW"; exit $?
