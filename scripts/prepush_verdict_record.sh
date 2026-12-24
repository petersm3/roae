#!/bin/bash
# prepush_verdict_record.sh — TREE-KEYED VERDICT RECORD for the pre-push hook (Q-798, 2026-09-27).
#
# WHY. scripts/pre_push_gate.sh re-runs the whole blocking battery (doc_gates all, the compile
# gate, the #167 resume legs, ...) on the pushing machine. When a separate, larger machine has
# ALREADY run that battery green on the IDENTICAL tree, the second run adds no information and
# costs the pushing machine minutes of CPU and disk I/O (Q-798: ~16 min on a 2-core box for one
# push of a tree already checked green elsewhere). This script lets the first run leave a record
# and the hook reuse it — only on an exact tree match, and only when every recorded result is PASS.
#
# WHAT IS NOT CHANGED. No gate is weakened or removed. Absent, unreadable, truncated, malformed,
# non-PASS, or for any other tree / citation base / toolchain: the hook runs the FULL battery,
# exactly as before. Legs whose answer depends on the pushing clone's refs, history, network or git
# config (branch registry, append-only ledger, revision rows, tracked-but-ignored files, new-ref
# declaration), and GATE 21 (script-paths), whose private-checkout legs depend on ROAE_PRIVATE_DIR
# (Q-919), ALWAYS run locally; see "Q-798: TREE-KEYED REUSE" in scripts/pre_push_gate.sh and
# DEVELOPMENT.md section "Pre-push verdict record".
#
# ADVISORY LEGS (lane HAJ, 2026-09-27). The record also carries the verdicts of the hook's ADVISORY
# legs whose answer depends on nothing but the tree and the toolchain (ADV_LEGS below), under the same
# exact-tree binding. They stay advisory: an ADV_ verdict never decides MATCH (a record with an ADV_
# FAIL still matches, and the hook reports that FAIL without blocking), and a record that lacks one, or
# carries NOT-RUN, MISSING, REUSED or UNREADABLE for it, only means the hook runs that leg itself.
# EXCLUDED, and why (they always run locally): doc_gates.sh --selftest (its fire-proofs read history:
# `git rev-list HEAD -- documentation/CORRECTIONS.md` and the named commits b5bcff7c and 00c0db0, in a
# clone that fetches refs/remotes/origin/*); the scale-distinguishable gate (a private script, located
# by ROAE_PRIVATE_DIR); the review-loop and Group C legs (they read $ROOT, the pushing clone's working
# tree and private state, not the pushed tree); the reproduction stamp and the row-assertion sweep
# (tree-only, but under a second each: nothing to save, and the stamp stays a local cross-check of the
# record's own LEG_TR12_STAMP_CURRENT).
#
# MODES
#   write --out FILE --hook-log F --tests-log F --citation-log F --stamp-log F [--repo DIR]
#       Distils a COMPLETED check into a record. Every verdict is read from the logs by token
#       (exactly one KEY= line, whole-line value), never taken from the caller. The repo's HEAD
#       tree must equal the hook log's PREPUSH_TREE, and the repo must be clean against HEAD, so
#       the record names the tree the checks ran on. FILE must not lie inside the repo's tree.
#       Q-956 (format v2): EVERY log is bound to that tree, not only the hook's. Each producer names
#       the tree it measured in one line, and the writer refuses (nothing written) a log whose line
#       is absent, repeated, DIRTY/NONE or names another tree:
#         hook log      PREPUSH_TREE=<tree>              (scripts/pre_push_gate.sh, per pushed sha)
#         tests log     ROAE_TESTS_TREE=<tree>           (tests.py, before the first test runs)
#         citation log  CITATION_LINE_GATE_TREE=<tree>   (citation_line_gate.sh --all-files)
#         stamp log     TR12_REPRO_GATE_TREE=<tree>      (tr12_repro_gate.sh --check)
#       TOOLCHAIN comes from the LOGS, not from the writing host: the hook log's PREPUSH_TOOLCHAIN=
#       and the tests log's ROAE_TESTS_TOOLCHAIN= (the interpreter that ran tests.py) must both be
#       present and agree with each other AND with this host's toolchain id; any disagreement is
#       refused. TESTS is PASS only with exactly one "Ran N tests" line, N >= TESTS_FLOOR (the
#       number of `    def test_` methods in the record tree's tests.py, at least 1, so "Ran 0" is a
#       FAIL), one OK line and no FAILED line, and (Q-1065, format v3) skips and expected failures
#       that are EXACTLY the tree's named allowlist (scripts/test_skip_allowlist.tsv; see SKIP_LIST).
#       Every log is read from a private snapshot, so what is judged is what is hashed.
#       Q-1157: the tests log's ROAE_TESTS_PYDEPS= line (tests.py: matplotlib, numpy, pyarrow and
#       sklearn, each name=<version> or name=MISSING) must be present once; if any of the four is
#       MISSING the writer refuses ONCE, naming the packages and the pip command, before the skips
#       are compared (nothing written). A record host must run the dependency-gated tests; dependency
#       skips are NOT on the allowlist, and there is no wildcard rule for them.
#       Tokens: PREPUSH_RECORD=WRITTEN|ERROR, and PREPUSH_RECORD_ALL_PASS=YES|NO when written.
#       Exit 0 written and all PASS / 1 written with a non-PASS result / 2 nothing written.
#   check --record FILE --tree TREE --citgate-base SHA|NONE [--forbid-under DIR]...
#       Reads a record and says whether it covers TREE. Token: PREPUSH_RECORD=MATCH|NOMATCH, and
#       on NOMATCH exactly one PREPUSH_RECORD_WHY=<code>. Exit 0 MATCH / 1 NOMATCH / 2 bad usage
#       (PREPUSH_RECORD=ERROR). WHY codes: absent unreadable inside-tree empty too-large truncated
#       nul-byte bad-line bad-header old-version checksum duplicate-key unknown-key missing-key
#       bad-value not-pass:<LEG> tests-count tree-mismatch citbase-mismatch toolchain-mismatch
#       pydeps-missing.
#       old-version (Q-956): the record is a well-formed header of another format version (a v1
#       record carries no per-log tree binding and a host-stamped toolchain); it is never reused,
#       re-run the writer with this tree's scripts. The record is read once into a private
#       snapshot and every check reads the snapshot, not the path.
#       PYDEPS (Q-1157) is an OPTIONAL key of format v3: a v3 record written before Q-1157 has none
#       and still verifies (its LEG_TESTS=PASS already required every skip to be allowlisted, and no
#       dependency skip is). When present it must name all four modules, none MISSING
#       (WHY=pydeps-missing otherwise). It is not compared with the checking host: the pushing
#       host does not run tests.py and need not have the modules.
#   toolchain
#       Prints the toolchain id this host would record (gcc and python3 versions).
#
# RECORD FORMAT, version 3 (Q-1065; v2 had a bare skip count; v1 lacked the per-log bindings and TESTS_*): plain text, one KEY=value per line, LF-terminated, no spaces, in this
# order (the order is fixed so the checksum is well defined; the reader checks key SET and values):
#   ROAE_PREPUSH_RECORD=3
#   TREE=<git tree id of the checked tree, 40 or 64 hex>
#   CITGATE_BASE=<commit the citation gate's shift leg diffed against, or NONE>
#   TOOLCHAIN=gcc-<ver>,python-<ver>          (from the hook and tests logs; see write above)
#   PYDEPS=matplotlib-<v>,numpy-<v>,pyarrow-<v>,sklearn-<v>   (Q-1157, optional on read; from the tests log)
#   TESTS_RAN=<N>  TESTS_FLOOR=<F>  TESTS_SKIPPED=<S>   (one per line; the tests log's counts)
#   TESTS_XFAILED=<X>                                   (Q-1065: expected failures, counted apart)
#   TESTS_SKIP_LIST_SHA256=<64 hex>|NONE                (Q-1065: HEAD's SKIP_LIST blob, NONE if absent)
#   TESTS_SKIP_IDS_SHA256=<64 hex>                      (Q-1065: sorted "<kind>TAB<id>" lines of the run's skips)
#   LEG_<NAME>=PASS|FAIL|NOT-RUN|MISSING|REUSED|UNREADABLE   (one per name in REQ_LEGS below)
#   ADV_<NAME>=PASS|FAIL|NOT-RUN|MISSING|REUSED|UNREADABLE   (OPTIONAL; one per name in ADV_LEGS below)
#   LOG_<NAME>_SHA256=<64 hex>                                (one per name in REQ_LOGS below)
#   RECORD_SHA256=<sha256 of every byte above this line>      (LAST line; catches truncation)
# The record is an ATTESTATION by whoever wrote it, not a proof: the operator who can hand the hook
# a record can equally run `git push --no-verify`. What it adds over --no-verify is that the hook
# still runs every local leg, refuses any record that is not complete and all-PASS for this exact
# tree, and prints the record's log digests into the push log so the reuse is visible and auditable.
set -u
export LC_ALL=C

REC_VERSION=3
MAX_BYTES=65536
# Q-1065 skip allowlist (format v3; replaces the bare MAX_TEST_SKIPS cap, 8 under Q-956 and 9 interim). A count cannot tell an
# intended skip from a check that went quiet, so every skipped or expected-failure test of the run
# must be NAMED in the tree's SKIP_LIST, with a reason substring, the Q-row that justifies it and
# where the test does run; a listed entry that did NOT skip is a FAIL too (set equality both ways),
# so stale entries cannot pile up. The two counts below are the list's length, pinned HERE: growing
# the list takes an edit of the list AND of this script. They are also the ceiling `check` re-applies
# to a resealed record. A whole class skipped (E4: `OK (skipped=12)`) is unlisted and FAILs.
SKIP_LIST=scripts/test_skip_allowlist.tsv
SKIP_ALLOWLIST_SKIPS=5
SKIP_ALLOWLIST_XFAILS=0
TOOLCHAIN_RE='^gcc-([0-9.]+|none),python-([0-9.]+|none)$'
# Q-1157: the third-party modules a RECORD host must have (tests.py's ROAE_TESTS_PYDEPS= order), with
# the pip distribution of each. The developer path stays stdlib-only; a record certifies a full run.
PYDEPS_REQ="matplotlib numpy pyarrow sklearn"
declare -A PYDEPS_PIP=([matplotlib]=matplotlib [numpy]=numpy [pyarrow]=pyarrow [sklearn]=scikit-learn)
# Each version is 1-64 characters (Codex TH1 T1-8, 2026-11-19): unbounded, a long one made a record that
# `check` must refuse as too-large after write had said ALL_PASS=YES.
PYDEPS_RE='^matplotlib-[A-Za-z0-9._]{1,64},numpy-[A-Za-z0-9._]{1,64},pyarrow-[A-Za-z0-9._]{1,64},sklearn-[A-Za-z0-9._]{1,64}$'
# Hook legs the record carries (the hook prints PREPUSH_LEG_<NAME>= for each, per pushed sha).
# NOT CORRECTIONS_INVENTORY (Q-994, batch 47), deliberately: that leg reads the pushed commit's
# HISTORY, and a record is keyed by TREE, so it could only ever vouch for the same tree on another
# parent, which is the case the leg catches. The hook runs it on every push, record or not; its FAIL
# sets PREPUSH_VERDICT=FAIL, so LEG_HOOK keeps a run it failed from yielding an all-PASS record.
HOOK_LEGS="DOC_GATES_ALL GENERATED COMPILE_GATE PUBLISHED_CONSISTENCY R167 R167_M3 R167_M4 ATLAS_N31 TR12_OUTPUT_PATHS"
# Every result a record must carry, all PASS: the hook legs, the hook's own overall verdict, the
# regression harness, the citation gate over every target, and the reproduction stamp.
REQ_LEGS="$HOOK_LEGS HOOK TESTS CITATION TR12_STAMP_CURRENT"
REQ_LOGS="HOOK TESTS CITATION STAMP"
# Advisory hook legs the record MAY carry (the hook prints PREPUSH_ADV_<NAME>= for each, per pushed sha).
# Optional keys: a record without them is a valid record, and the hook runs those legs itself.
ADV_LEGS="Q479_F1C5_ADOPT Q479_RESUME_BUDGET Q479_MISSING_SHARD REPRODUCE_DIGESTS FAILOPEN_CLOSURE"

err() {   # $1 = ERROR cause (log line), exit 2
  echo "  [ERROR] $1"
  echo "PREPUSH_RECORD=ERROR"
  exit 2
}
nomatch() {   # $1 = WHY code, $2 = human line
  echo "  [nomatch] $2"
  echo "PREPUSH_RECORD=NOMATCH"
  echo "PREPUSH_RECORD_WHY=$1"
  exit 1
}

toolchain_id() {
  local g p
  g=$(gcc -dumpfullversion 2>/dev/null) || g=""
  case "$g" in ''|*[!0-9.]*) g=none ;; esac
  p=$(python3 -c 'import sys; print("%d.%d.%d" % sys.version_info[:3])' 2>/dev/null) || p=""
  case "$p" in ''|*[!0-9.]*) p=none ;; esac
  printf 'gcc-%s,python-%s\n' "$g" "$p"
}

# Exactly-one reader, same contract as one_token() in pre_push_gate.sh: the count of ^KEY= lines
# must be 1, else nothing is believed. Sets TOKV to the value (text after the first '=').
TOKV=""
one_val() {   # $1 key, $2 file
  local n
  TOKV=""
  n=$(grep -acE "^$1=" "$2" 2>/dev/null) || true
  [ "${n:-0}" = 1 ] || return 1
  TOKV=$(grep -aE "^$1=" "$2")
  TOKV=${TOKV#*=}
  return 0
}

# Is $1 (a path) at or under directory $2? Both are resolved; an unresolvable path is "under"
# (fail closed: a record we cannot place is not trusted).
path_under() {
  local p d
  p=$(realpath -m -- "$1" 2>/dev/null) || return 0
  d=$(realpath -m -- "$2" 2>/dev/null) || return 0
  [ -n "$p" ] && [ -n "$d" ] || return 0
  case "$p/" in "$d"/*) return 0 ;; esac
  return 1
}

is_hex_id() { [[ "$1" =~ ^([0-9a-f]{40}|[0-9a-f]{64})$ ]]; }

MODE=${1:-}
[ $# -gt 0 ] && shift

# =============================================================================================
if [ "$MODE" = toolchain ]; then
  toolchain_id
  exit 0
fi

# =============================================================================================
if [ "$MODE" = write ]; then
  OUT=""; HL=""; TL=""; CL=""; SL=""; REPO=.
  while [ $# -gt 0 ]; do
    case "$1" in
      --out)          OUT=${2:-}; shift 2 || shift ;;
      --hook-log)     HL=${2:-}; shift 2 || shift ;;
      --tests-log)    TL=${2:-}; shift 2 || shift ;;
      --citation-log) CL=${2:-}; shift 2 || shift ;;
      --stamp-log)    SL=${2:-}; shift 2 || shift ;;
      --repo)         REPO=${2:-}; shift 2 || shift ;;
      *) err "write: unknown argument '$1'" ;;
    esac
  done
  [ -n "$OUT" ] && [ -n "$HL" ] && [ -n "$TL" ] && [ -n "$CL" ] && [ -n "$SL" ] \
    || err "write needs --out, --hook-log, --tests-log, --citation-log and --stamp-log"
  for f in "$HL" "$TL" "$CL" "$SL"; do
    [ -f "$f" ] && [ -r "$f" ] || err "write: log '$f' is missing or unreadable — nothing to distil"
  done
  top=$(git -C "$REPO" rev-parse --show-toplevel 2>/dev/null) || err "write: '$REPO' is not a git work tree"
  path_under "$OUT" "$top" && err "write: --out '$OUT' lies inside the checked tree ($top); a record must live outside it"
  headtree=$(git -C "$top" rev-parse -q --verify 'HEAD^{tree}' 2>/dev/null) || err "write: no HEAD commit in $top"
  [ "$(git -C "$top" rev-parse --is-shallow-repository 2>/dev/null)" = false ] || err "write: $top is a shallow clone; doc_gates.sh's require_tracked() reads history for an absent path, so a record from here would not carry a full clone's answers"
  # The logs describe the working tree they ran in; the record names a TREE ID. Those are the same
  # thing only when tracked content equals HEAD, so a dirty tree is refused, not recorded.
  git -C "$top" diff --quiet HEAD -- 2>/dev/null && git -C "$top" diff --cached --quiet HEAD -- 2>/dev/null \
    || err "write: $top has tracked changes against HEAD; the logs cannot be attributed to tree $headtree"
  # Q-956: judge and hash private snapshots, so a log rewritten mid-distil cannot split the two.
  SNAP=$(mktemp -d "${TMPDIR:-/tmp}/prepush_logs.XXXXXX") || err "write: mktemp failed"
  trap 'rm -rf "$SNAP"' EXIT
  cp -- "$HL" "$SNAP/hook" && cp -- "$TL" "$SNAP/tests" && cp -- "$CL" "$SNAP/citation" && cp -- "$SL" "$SNAP/stamp" \
    || err "write: could not snapshot the logs"
  HL=$SNAP/hook; TL=$SNAP/tests; CL=$SNAP/citation; SL=$SNAP/stamp
  one_val PREPUSH_TREE "$HL" || err "write: the hook log has no single PREPUSH_TREE= line (one pushed sha per producer run)"
  [ "$TOKV" = "$headtree" ] || err "write: the hook log gated tree '$TOKV', but HEAD's tree is $headtree"
  one_val PREPUSH_CITGATE_BASE "$HL" || err "write: the hook log has no single PREPUSH_CITGATE_BASE= line"
  cb=$TOKV
  { [ "$cb" = NONE ] || is_hex_id "$cb"; } || err "write: PREPUSH_CITGATE_BASE='$cb' is neither NONE nor an object id"
  # Q-956 (2): every auxiliary log names the tree it measured; a log for another tree, a dirty
  # tree, or no tree at all is not evidence about this one.
  for _b in "tests:$TL:ROAE_TESTS_TREE" "citation:$CL:CITATION_LINE_GATE_TREE" "stamp:$SL:TR12_REPRO_GATE_TREE"; do
    _n=${_b%%:*}; _k=${_b##*:}; _f=${_b#*:}; _f=${_f%:*}
    one_val "$_k" "$_f" || err "write: the $_n log has no single $_k= line (its producer predates Q-956, or it is not that producer's log)"
    [ "$TOKV" = "$headtree" ] || err "write: the $_n log measured tree '$TOKV', but the record's tree is $headtree"
  done
  # Q-956 (1): the toolchain is what the logs say ran, and it must be this host's too.
  one_val PREPUSH_TOOLCHAIN "$HL" || err "write: the hook log has no single PREPUSH_TOOLCHAIN= line"
  tc_hook=$TOKV
  one_val ROAE_TESTS_TOOLCHAIN "$TL" || err "write: the tests log has no single ROAE_TESTS_TOOLCHAIN= line"
  tc_tests=$TOKV
  [[ "$tc_hook" =~ $TOOLCHAIN_RE ]] || err "write: PREPUSH_TOOLCHAIN='$tc_hook' is not a toolchain id"
  [ "$tc_tests" = "$tc_hook" ] || err "write: the tests ran under '$tc_tests' but the hook under '$tc_hook'"
  [ "$tc_hook" = "$(toolchain_id)" ] || err "write: the logs were measured with '$tc_hook' but this host has $(toolchain_id); distil on the host that ran them"
  # Q-1157: the modules the interpreter that ran tests.py could find. A missing one is ONE named
  # refusal here, before the per-test skip comparison (which would report each gated test as an
  # unlisted skip and never name the cause). Fail closed: an absent or malformed line refuses too.
  one_val ROAE_TESTS_PYDEPS "$TL" || err "write: the tests log has no single ROAE_TESTS_PYDEPS= line (its tests.py predates Q-1157, or it is not tests.py's log)"
  pyd_raw=$TOKV; pydeps=""; pymiss=""; pypip=""
  # Exactly four non-empty comma-separated fields, checked on the raw value: `read -a` drops one trailing
  # empty field, so `...,sklearn=1.0,` used to pass the field count below (Codex TH1 T1-6, 2026-11-19).
  [[ "$pyd_raw" =~ ^[^,]+,[^,]+,[^,]+,[^,]+$ ]] || err "write: ROAE_TESTS_PYDEPS='$pyd_raw' does not name exactly the four modules $PYDEPS_REQ"
  IFS=, read -r -a _pf <<< "$pyd_raw"
  [ "${#_pf[@]}" = 4 ] || err "write: ROAE_TESTS_PYDEPS='$pyd_raw' does not name exactly the four modules $PYDEPS_REQ"
  _i=0
  for _m in $PYDEPS_REQ; do
    _f=${_pf[$_i]}; _i=$((_i + 1)); _v=${_f#*=}
    { [ "${_f%%=*}" = "$_m" ] && [ "$_f" != "$_m" ] && [[ "$_v" =~ ^[A-Za-z0-9._]{1,64}$ ]]; } \
      || err "write: ROAE_TESTS_PYDEPS='$pyd_raw' is not matplotlib=<v>,numpy=<v>,pyarrow=<v>,sklearn=<v> (field $_i)"
    if [ "$_v" = MISSING ]; then pymiss="$pymiss, $_m"; pypip="$pypip ${PYDEPS_PIP[$_m]}"; fi
    pydeps="$pydeps,$_m-$_v"
  done
  pydeps=${pydeps#,}
  [ -z "$pymiss" ] || err "write: record host lacks declared dependency: ${pymiss#, } (pip install${pypip}). A record certifies a full run, so the dependency-gated tests must run here; dependency skips are not allowlisted (Q-1157; DEVELOPMENT.md \"Record host prerequisites\")"
  [[ "$pydeps" =~ $PYDEPS_RE ]] || err "write: composed PYDEPS='$pydeps' does not match the record grammar"

  declare -A V=()
  for leg in $HOOK_LEGS; do
    if one_val "PREPUSH_LEG_$leg" "$HL"; then
      case "$TOKV" in PASS|FAIL|NOT-RUN|REUSED) V[$leg]=$TOKV ;; *) V[$leg]=UNREADABLE ;; esac
    else V[$leg]=MISSING; fi
  done
  declare -A A=()
  for leg in $ADV_LEGS; do
    if one_val "PREPUSH_ADV_$leg" "$HL"; then
      case "$TOKV" in PASS|FAIL|NOT-RUN|REUSED) A[$leg]=$TOKV ;; *) A[$leg]=UNREADABLE ;; esac
    else A[$leg]=MISSING; fi
  done
  if one_val PREPUSH_VERDICT "$HL"; then
    case "$TOKV" in PASS) V[HOOK]=PASS ;; FAIL) V[HOOK]=FAIL ;; *) V[HOOK]=UNREADABLE ;; esac
  else V[HOOK]=MISSING; fi
  # tests.py is unittest: PASS = exactly one "Ran N tests in" line, exactly one bare OK line (with
  # or without a parenthesised skip/xfail count), and no FAILED line anywhere. Q-956 (3): and N is
  # at least the tree's own test count (so "Ran 0 tests" + OK, or a one-class run, is a FAIL).
  # Q-1065: and the skips and expected failures are exactly the tree's SKIP_LIST (judged below).
  nran=$(grep -acE '^Ran [0-9]+ tests? in ' "$TL"); _crc=$?; [ "$_crc" -le 1 ] || err "write: counting the Ran lines of the tests log failed (grep rc $_crc)"   # Q-1156 (U2-8): each count's grep status is read, as for tfloor below
  nok=$(grep -acE '^OK( \([a-z_=0-9, ]+\))?$' "$TL"); _crc=$?; [ "$_crc" -le 1 ] || err "write: counting the OK lines of the tests log failed (grep rc $_crc)"
  nfail=$(grep -acE '^FAILED' "$TL"); _crc=$?; [ "$_crc" -le 1 ] || err "write: counting the FAILED lines of the tests log failed (grep rc $_crc), and a count that did not happen is not zero"
  tran=0; tskip=0; txf=0
  if [ "${nran:-0}" = 1 ]; then tran=$(grep -aE '^Ran [0-9]+ tests? in ' "$TL" | sed -E 's/^Ran ([0-9]+) .*/\1/'); fi
  if [ "${nok:-0}" = 1 ]; then
    _okl=$(grep -aE '^OK( \([a-z_=0-9, ]+\))?$' "$TL")
    # Q-1065: skips and expected failures are counted SEPARATELY (each has its own pinned ceiling).
    for _sk in $(printf '%s\n' "$_okl" | grep -oE 'skipped=[0-9]+' | sed 's/.*=//'); do tskip=$((tskip + 10#$_sk)); done
    for _sk in $(printf '%s\n' "$_okl" | grep -oE 'expected failures=[0-9]+' | sed 's/.*=//'); do txf=$((txf + 10#$_sk)); done
  fi
  # Q-982 (c) (batch 42; Codex gpt-6-astra, Q964-D07#3): the floor's POPULATION must be read, not
  # assumed. This was `git show … 2>/dev/null | grep -c … || true` and then `[ -ge 1 ] || tfloor=1`, so
  # a failed READ of HEAD:tests.py floored to ONE and `Ran 1 test` + `OK` recorded LEG_TESTS=PASS.
  # Now: HEAD's listing must be readable; a tests.py it lists must be read, and must hold at least one
  # test method; either failure is an ERROR and no record is written. A HEAD that carries no tests.py
  # at all (the hook's own test fixtures) keeps the floor of 1, as before.
  _tls=$(git -C "$top" ls-tree HEAD -- tests.py 2>/dev/null) \
    || err "write: cannot list HEAD (git ls-tree failed), so the tree's test count (the TESTS floor) is unknown"
  _tpy=; if [ -n "$_tls" ]; then   # F05-003#1 (Codex gpt-6-astra, final review): ONE read, checked, and the count comes from it
    _tpy=$(git -C "$top" show HEAD:tests.py 2>/dev/null) \
      || err "write: HEAD lists tests.py but it cannot be read, so the TESTS floor is unknown"
  fi
  # FV2-G3b (CX-36G-E; Codex F05-003#1; FV2 D1192): grep's own status is read -- 0 (some) or 1 (none) is a count; any
  # other status is a count that did not happen, which `|| true` turned into 0 and then a floor of 1.
  tfloor=$(printf '%s\n' "$_tpy" | grep -cE '^    def test_'); _tfrc=$?
  [ "$_tfrc" -le 1 ] || err "write: counting the test methods of HEAD:tests.py failed (grep rc $_tfrc), so the TESTS floor is unknown"
  case "$tfloor" in ''|*[!0-9]*) tfloor=0 ;; esac
  if [ -n "$_tls" ]; then
    [ "$tfloor" -ge 1 ] || err "write: HEAD:tests.py has no test methods, so the TESTS floor has no population"
  else
    tfloor=1
  fi
  case "$tran" in ''|*[!0-9]*) tran=0 ;; esac
  tran=$((10#$tran))
  # ---- Q-1065: the skip allowlist ------------------------------------------------------------
  # (a) The list is HEAD's $SKIP_LIST (tree-bound like tests.py; its sha256 goes in the record). A
  #     HEAD without one has an empty list: every skip FAILs (stricter, never weaker). Each data line
  #     is 5 TAB-separated fields:  <Class.method>  skip|xfail  <reason substring>  <Q-row>  <where it runs>.
  # (b) The list's skip and xfail entry counts must equal the literals pinned above.
  # (c) Each entry's Q-row is bound at the skip site: HEAD:tests.py's method body must carry a
  #     `# SKIP-ALLOWLIST <Q-row>` comment, so a list line cannot be added without touching the test.
  # (d) tests.py (Q-1065 producer) names every skip/xfail in one block before its summary:
  #       ROAE_TESTS_SKIPS=<n> / n x ROAE_TESTS_SKIP=<kind>TAB<id>TAB<reason> / ROAE_TESTS_SKIPS_END=<n>
  #     The block must agree with the OK line's counts, and the observed set must EQUAL the list:
  #     unlisted -> FAIL, reason without the substring -> FAIL, same id twice -> FAIL, listed but ran -> FAIL.
  skipfail=0
  skp() { echo "  [skips] $1"; skipfail=1; }
  _als=$(git -C "$top" ls-tree HEAD -- "$SKIP_LIST" 2>/dev/null) \
    || err "write: cannot list HEAD (git ls-tree failed), so the skip allowlist is unknown"
  : > "$SNAP/skiplist"
  alsha=NONE
  if [ -n "$_als" ]; then
    git -C "$top" show "HEAD:$SKIP_LIST" > "$SNAP/skiplist" 2>/dev/null \
      || err "write: HEAD lists $SKIP_LIST but it cannot be read"
    alsha=$(sha256sum < "$SNAP/skiplist" | cut -c1-64)
  fi
  printf '%s\n' "${_tpy-}" > "$SNAP/testspy"   # ${..-}: Q-982's floor mutant splices out the read; markers then fail closed
  declare -A AL_KIND=() AL_RS=() AL_HIT=()
  al_skips=0; al_xf=0; _ln=0
  while IFS= read -r _l || [ -n "$_l" ]; do
    _ln=$((_ln + 1))
    case "$_l" in '#'*|'') continue ;; esac
    _nt=$(printf '%s' "$_l" | tr -cd '\t' | wc -c | tr -d ' ')
    [ "$_nt" = 4 ] || { skp "$SKIP_LIST line $_ln: not 5 TAB-separated fields"; continue; }
    _id=${_l%%$'\t'*}; _r=${_l#*$'\t'}; _kind=${_r%%$'\t'*}; _r=${_r#*$'\t'}
    _rs=${_r%%$'\t'*}; _r=${_r#*$'\t'}; _row=${_r%%$'\t'*}; _where=${_r#*$'\t'}
    [[ "$_id" =~ ^Test[A-Za-z0-9_]*\.(test_[A-Za-z0-9_]+|setUpClass)$ ]] || { skp "$SKIP_LIST line $_ln: id '$_id' is not Class.test_method"; continue; }
    case "$_kind" in skip|xfail) ;; *) skp "$SKIP_LIST line $_ln: kind '$_kind' is not skip or xfail"; continue ;; esac
    [ -n "$_rs" ] && [ -n "$_where" ] || { skp "$SKIP_LIST line $_ln: empty reason substring or where-it-runs"; continue; }
    [[ "$_row" =~ ^Q-[0-9]+$ ]] || { skp "$SKIP_LIST line $_ln: row '$_row' is not Q-<n>"; continue; }
    [ -z "${AL_KIND[$_id]+x}" ] || { skp "$SKIP_LIST line $_ln: $_id is listed twice"; continue; }
    _cls=${_id%%.*}; _meth=${_id#*.}
    awk -v cls="$_cls" -v meth="$_meth" -v row="$_row" '
      /^class / { incls = (index($0, "class " cls "(") == 1 || index($0, "class " cls ":") == 1); inm = 0; next }
      incls && /^    (def |@)/ { inm = (index($0, "    def " meth "(") == 1); next }
      incls && /^[^ \t#]/ { incls = 0; inm = 0 }
      inm && $0 ~ ("^[ \t]*# SKIP-ALLOWLIST " row "([^0-9]|$)") { found = 1 }
      END { exit(found ? 0 : 1) }' "$SNAP/testspy" \
      || skp "$SKIP_LIST line $_ln: $_id carries no '# SKIP-ALLOWLIST $_row' comment in HEAD:tests.py (the row is not bound at the skip site)"
    AL_KIND[$_id]=$_kind; AL_RS[$_id]=$_rs
    if [ "$_kind" = skip ]; then al_skips=$((al_skips + 1)); else al_xf=$((al_xf + 1)); fi
  done < "$SNAP/skiplist"
  if [ -n "$_als" ]; then
    [ "$al_skips" = "$SKIP_ALLOWLIST_SKIPS" ] \
      || skp "$SKIP_LIST has $al_skips skip entries but this script pins SKIP_ALLOWLIST_SKIPS=$SKIP_ALLOWLIST_SKIPS (a list edit needs the literal edited with it)"
    [ "$al_xf" = "$SKIP_ALLOWLIST_XFAILS" ] \
      || skp "$SKIP_LIST has $al_xf xfail entries but this script pins SKIP_ALLOWLIST_XFAILS=$SKIP_ALLOWLIST_XFAILS"
  fi
  # The producer's block.
  nsb=$(grep -acE '^ROAE_TESTS_SKIPS=' "$TL") || true
  nse=$(grep -acE '^ROAE_TESTS_SKIPS_END=' "$TL") || true
  nsl=$(grep -acE '^ROAE_TESTS_SKIP=' "$TL") || true
  : > "$SNAP/events"
  if [ "${nsb:-0}" = 0 ] && [ "${nse:-0}" = 0 ] && [ "${nsl:-0}" = 0 ]; then
    [ $((tskip + txf)) = 0 ] \
      || skp "the tests log reports $tskip skipped and $txf expected-failure tests but names none (no ROAE_TESTS_SKIPS block: its tests.py predates Q-1065)"
  elif [ "${nsb:-0}" != 1 ] || [ "${nse:-0}" != 1 ]; then
    skp "the tests log has $nsb ROAE_TESTS_SKIPS= and $nse ROAE_TESTS_SKIPS_END= lines (want one each)"
  else
    _bn=$(grep -anE '^ROAE_TESTS_SKIPS=' "$TL" | cut -d: -f1)
    _en=$(grep -anE '^ROAE_TESTS_SKIPS_END=' "$TL" | cut -d: -f1)
    _bv=$(grep -aE '^ROAE_TESTS_SKIPS=' "$TL"); _bv=${_bv#*=}
    _ev=$(grep -aE '^ROAE_TESTS_SKIPS_END=' "$TL"); _ev=${_ev#*=}
    _rn=$(grep -anE '^Ran [0-9]+ tests? in ' "$TL" | head -1 | cut -d: -f1)
    # Q-1183 (GDELTA-1123 #2, Codex gpt-6-astra; Q-1171 class, as U2-8): the grep's status is read. Through
    # `| awk | wc -l` a grep that failed (rc 2) gave 0 lines outside the block, which reads as a clean block.
    # Round 2 (GFIX-1123 #2 partial): awk's status is read too; the count is then taken in the shell.
    _ol=$(grep -anE '^ROAE_TESTS_SKIP=' "$TL"); _orc=$?
    _ow=$(printf '%s\n' "$_ol" | awk -F: -v b="$_bn" -v e="$_en" 'NF && ($1 <= b || $1 >= e)'); _arc=$?
    _out=0; [ -z "$_ow" ] || { _out=${_ow//[!$'\n']/}; _out=$(( ${#_out} + 1 )); }
    if [ "$_orc" -gt 1 ] || [ "$_arc" -ne 0 ]; then
      skp "could not read the tests log for ROAE_TESTS_SKIP= lines (grep rc $_orc, awk rc $_arc), so the skip block was NOT checked"
    elif ! [[ "$_bv" =~ ^(0|[1-9][0-9]{0,5})$ ]] || [ "$_bv" != "$_ev" ]; then
      skp "the skip block's counts disagree or are not numbers (ROAE_TESTS_SKIPS=$_bv, ROAE_TESTS_SKIPS_END=$_ev)"
    elif [ "$_bv" != "$nsl" ] || [ "$_out" != 0 ]; then
      skp "the skip block declares $_bv entries but the log has $nsl ROAE_TESTS_SKIP= lines ($_out outside the block)"
    elif [ "$_bv" != $((tskip + txf)) ]; then
      skp "the skip block names $_bv tests but the OK line counts $tskip skipped + $txf expected failures"
    elif [ -z "$_rn" ] || [ "$_en" -ge "$_rn" ]; then
      skp "the skip block does not precede the Ran line (it is written by tests.py at stopTestRun)"
    else
      grep -aE '^ROAE_TESTS_SKIP=' "$TL" | sed 's/^ROAE_TESTS_SKIP=//' > "$SNAP/events"
    fi
  fi
  obs_skip=0; obs_xf=0
  while IFS= read -r _l || [ -n "$_l" ]; do
    [ -n "$_l" ] || continue
    _kind=${_l%%$'\t'*}; _r=${_l#*$'\t'}; _id=${_r%%$'\t'*}; _reason=${_r#*$'\t'}
    [ "$_r" != "$_l" ] && [ "$_id" != "$_r" ] || { skp "malformed ROAE_TESTS_SKIP line: $_l"; continue; }
    case "$_kind" in skip) obs_skip=$((obs_skip + 1)) ;; xfail) obs_xf=$((obs_xf + 1)) ;; *) skp "ROAE_TESTS_SKIP kind '$_kind' for $_id"; continue ;; esac
    if [ -z "${AL_KIND[$_id]+x}" ] || [ "${AL_KIND[$_id]}" != "$_kind" ]; then
      skp "unlisted $_kind: $_id ($_reason)"; continue
    fi
    [ -z "${AL_HIT[$_id]+x}" ] || { skp "$_id reported $_kind more than once (one entry covers one skip)"; continue; }
    AL_HIT[$_id]=1
    case "$_reason" in *"${AL_RS[$_id]}"*) ;; *) skp "reason drift: $_id skipped with '$_reason', which does not contain the listed '${AL_RS[$_id]}'" ;; esac
  done < "$SNAP/events"
  if [ -s "$SNAP/events" ]; then
    [ "$obs_skip" = "$tskip" ] && [ "$obs_xf" = "$txf" ] \
      || skp "the block names $obs_skip skips and $obs_xf expected failures; the OK line says $tskip and $txf"
  fi
  for _id in "${!AL_KIND[@]}"; do
    [ -n "${AL_HIT[$_id]+x}" ] || skp "listed but did not ${AL_KIND[$_id]}: $_id (it ran here; remove its entry and lower the pinned count in the same commit)"
  done
  # The hard ceiling, also re-applied by `check`: never more than the pinned list length.
  [ "$tskip" -le "$SKIP_ALLOWLIST_SKIPS" ] || skp "$tskip tests skipped (ceiling SKIP_ALLOWLIST_SKIPS=$SKIP_ALLOWLIST_SKIPS)"
  [ "$txf" -le "$SKIP_ALLOWLIST_XFAILS" ] || skp "$txf expected failures (ceiling SKIP_ALLOWLIST_XFAILS=$SKIP_ALLOWLIST_XFAILS)"
  idsha=$(cut -f1,2 "$SNAP/events" | LC_ALL=C sort | sha256sum | cut -c1-64)
  if [ "${nran:-0}" = 1 ] && [ "${nok:-0}" = 1 ] && [ "${nfail:-0}" = 0 ] \
     && [ "$tran" -ge "$tfloor" ] && [ "$skipfail" = 0 ]; then V[TESTS]=PASS; else V[TESTS]=FAIL; fi
  [ "$tran" -ge "$tfloor" ] || echo "  [tests] Ran $tran test(s), fewer than the tree's $tfloor test methods"
  if one_val CITATION_LINE_GATE "$CL"; then
    [ "$TOKV" = PASS ] && V[CITATION]=PASS || V[CITATION]=FAIL
  else V[CITATION]=MISSING; fi
  if one_val TR12_REPRO_GATE_CURRENT "$SL"; then
    [ "$TOKV" = YES ] && V[TR12_STAMP_CURRENT]=PASS || V[TR12_STAMP_CURRENT]=FAIL
  else V[TR12_STAMP_CURRENT]=MISSING; fi

  body=$(mktemp "${TMPDIR:-/tmp}/prepush_record.XXXXXX") || err "write: mktemp failed"
  {
    printf '%s=%s\n' ROAE_PREPUSH_RECORD "$REC_VERSION"
    printf '%s=%s\n' TREE "$headtree"
    printf '%s=%s\n' CITGATE_BASE "$cb"
    printf '%s=%s\n' TOOLCHAIN "$tc_hook"
    printf '%s=%s\n' PYDEPS "$pydeps"
    printf '%s=%s\n' TESTS_RAN "$tran"
    printf '%s=%s\n' TESTS_FLOOR "$tfloor"
    printf '%s=%s\n' TESTS_SKIPPED "$tskip"
    printf '%s=%s\n' TESTS_XFAILED "$txf"
    printf '%s=%s\n' TESTS_SKIP_LIST_SHA256 "$alsha"
    printf '%s=%s\n' TESTS_SKIP_IDS_SHA256 "$idsha"
    for leg in $REQ_LEGS; do printf '%s=%s\n' "LEG_$leg" "${V[$leg]}"; done
    for leg in $ADV_LEGS; do printf '%s=%s\n' "ADV_$leg" "${A[$leg]}"; done
    printf '%s=%s\n' LOG_HOOK_SHA256     "$(sha256sum < "$HL" | cut -c1-64)"
    printf '%s=%s\n' LOG_TESTS_SHA256    "$(sha256sum < "$TL" | cut -c1-64)"
    printf '%s=%s\n' LOG_CITATION_SHA256 "$(sha256sum < "$CL" | cut -c1-64)"
    printf '%s=%s\n' LOG_STAMP_SHA256    "$(sha256sum < "$SL" | cut -c1-64)"
  } > "$body" || { rm -f "$body"; err "write: could not compose the record"; }
  printf '%s=%s\n' RECORD_SHA256 "$(sha256sum < "$body" | cut -c1-64)" >> "$body"
  # Atomic replace: a reader never sees a half-written record under the final name.
  tmp="$OUT.tmp.$$"
  cp -- "$body" "$tmp" && mv -f -- "$tmp" "$OUT" || { rm -f "$body" "$tmp"; err "write: could not write '$OUT'"; }
  rm -f "$body"
  allpass=YES
  for leg in $REQ_LEGS; do
    [ "${V[$leg]}" = PASS ] || { allpass=NO; echo "  [not-pass] LEG_$leg=${V[$leg]}"; }
  done
  for leg in $ADV_LEGS; do
    [ "${A[$leg]}" = PASS ] || echo "  [advisory] ADV_$leg=${A[$leg]} (advisory: does not affect ALL_PASS)"
  done
  echo "  record for tree $headtree written to $OUT"
  echo "PREPUSH_RECORD=WRITTEN"
  echo "PREPUSH_RECORD_ALL_PASS=$allpass"
  [ "$allpass" = YES ] && exit 0
  exit 1
fi

# =============================================================================================
if [ "$MODE" = check ]; then
  REC=""; WANT_TREE=""; WANT_CB=""; FORBID=()
  while [ $# -gt 0 ]; do
    case "$1" in
      --record)       REC=${2:-}; shift 2 || shift ;;
      --tree)         WANT_TREE=${2:-}; shift 2 || shift ;;
      --citgate-base) WANT_CB=${2:-}; shift 2 || shift ;;
      --forbid-under) FORBID+=("${2:-}"); shift 2 || shift ;;
      *) err "check: unknown argument '$1'" ;;
    esac
  done
  [ -n "$REC" ] && [ -n "$WANT_TREE" ] && [ -n "$WANT_CB" ] \
    || err "check needs --record, --tree and --citgate-base"
  is_hex_id "$WANT_TREE" || err "check: --tree '$WANT_TREE' is not an object id"
  { [ "$WANT_CB" = NONE ] || is_hex_id "$WANT_CB"; } || err "check: --citgate-base '$WANT_CB' is neither NONE nor an object id"

  [ -e "$REC" ] || nomatch absent "no record at $REC"
  [ -f "$REC" ] && [ -r "$REC" ] || nomatch unreadable "$REC is not a readable regular file"
  for d in "${FORBID[@]+"${FORBID[@]}"}"; do
    [ -n "$d" ] || continue
    path_under "$REC" "$d" && nomatch inside-tree "$REC lies inside $d; a record inside the tree it vouches for is refused"
  done
  # Q-956: read the record ONCE into a private snapshot (one byte past the limit is enough to tell
  # too-large); every check below reads the snapshot, so the path cannot change between passes.
  SNAP=$(mktemp "${TMPDIR:-/tmp}/prepush_rec.XXXXXX") || err "check: mktemp failed"
  trap 'rm -f "$SNAP"' EXIT
  head -c "$((MAX_BYTES + 1))" -- "$REC" > "$SNAP" 2>/dev/null || nomatch unreadable "could not read $REC"
  REC_SHOWN=$REC; REC=$SNAP
  size=$(wc -c < "$REC" | tr -d ' ') || size=""
  case "$size" in ''|*[!0-9]*) nomatch unreadable "could not size $REC" ;; esac
  [ "$size" -gt 0 ] || nomatch empty "$REC is empty"
  [ "$size" -le "$MAX_BYTES" ] || nomatch too-large "$REC_SHOWN is more than $MAX_BYTES bytes"
  [ "$(tail -c1 "$REC" | od -An -tx1 | tr -d ' \n')" = 0a ] || nomatch truncated "$REC does not end in a newline"
  [ "$(tr -d '\000' < "$REC" | wc -c | tr -d ' ')" = "$size" ] || nomatch nul-byte "$REC contains a NUL byte"
  nbad=$(grep -avcE '^[A-Z][A-Z0-9_]*=[A-Za-z0-9._,:-]+$' "$REC") || true
  [ "${nbad:-1}" = 0 ] || nomatch bad-line "$nbad line(s) of $REC are not KEY=value"
  _h1=$(head -n1 "$REC")
  if [ "$_h1" != "ROAE_PREPUSH_RECORD=$REC_VERSION" ]; then
    [[ "$_h1" =~ ^ROAE_PREPUSH_RECORD=[0-9]+$ ]] \
      && nomatch old-version "record format v${_h1#*=} is not v$REC_VERSION, the only format this tree reuses (Q-956: v1 records carry no per-log tree binding; Q-1065: v2 records carry a bare skip count, not the named skips); re-run scripts/prepush_verdict_record.sh write with this tree's scripts"
    nomatch bad-header "first line is not ROAE_PREPUSH_RECORD=$REC_VERSION"
  fi
  last=$(tail -n1 "$REC")
  case "$last" in RECORD_SHA256=*) ;; *) nomatch truncated "last line is not RECORD_SHA256= (record cut short)" ;; esac
  [ "$(sed '$d' "$REC" | sha256sum | cut -c1-64)" = "${last#RECORD_SHA256=}" ] \
    || nomatch checksum "RECORD_SHA256 does not match the lines above it"
  dup=$(cut -d= -f1 "$REC" | sort | uniq -d | head -1)
  [ -z "$dup" ] || nomatch duplicate-key "key $dup appears more than once"
  allowed=" ROAE_PREPUSH_RECORD TREE CITGATE_BASE TOOLCHAIN TESTS_RAN TESTS_FLOOR TESTS_SKIPPED TESTS_XFAILED TESTS_SKIP_LIST_SHA256 TESTS_SKIP_IDS_SHA256 RECORD_SHA256 "
  for leg in $REQ_LEGS; do allowed="$allowed LEG_$leg "; done
  for lg in $REQ_LOGS;  do allowed="$allowed LOG_${lg}_SHA256 "; done
  optional=" PYDEPS "   # Q-1157: optional, so a pre-Q-1157 v3 record still verifies (see the header)
  for leg in $ADV_LEGS; do optional="$optional ADV_$leg "; done
  while IFS= read -r k; do
    case "$allowed$optional" in *" $k "*) ;; *) nomatch unknown-key "key $k is not in record format v$REC_VERSION" ;; esac
  done < <(cut -d= -f1 "$REC")
  for k in $allowed; do
    grep -aqE "^$k=" "$REC" || nomatch missing-key "key $k is missing"
  done
  one_val TREE "$REC";  rtree=$TOKV
  is_hex_id "$rtree" || nomatch bad-value "TREE=$rtree is not an object id"
  one_val CITGATE_BASE "$REC"; rcb=$TOKV
  { [ "$rcb" = NONE ] || is_hex_id "$rcb"; } || nomatch bad-value "CITGATE_BASE=$rcb"
  for lg in $REQ_LOGS; do
    one_val "LOG_${lg}_SHA256" "$REC"
    [[ "$TOKV" =~ ^[0-9a-f]{64}$ ]] || nomatch bad-value "LOG_${lg}_SHA256 is not a sha256"
  done
  one_val TOOLCHAIN "$REC"
  [[ "$TOKV" =~ $TOOLCHAIN_RE ]] || nomatch bad-value "TOOLCHAIN=$TOKV is not a toolchain id"
  if one_val PYDEPS "$REC"; then
    case ",$TOKV," in *-MISSING,*) nomatch pydeps-missing "PYDEPS=$TOKV: the record host lacked a declared dependency, so its dependency-gated tests did not run (Q-1157)" ;; esac
    [[ "$TOKV" =~ $PYDEPS_RE ]] || nomatch bad-value "PYDEPS=$TOKV is not matplotlib-<v>,numpy-<v>,pyarrow-<v>,sklearn-<v>"
  fi
  one_val TESTS_SKIP_LIST_SHA256 "$REC"
  [[ "$TOKV" =~ ^([0-9a-f]{64}|NONE)$ ]] || nomatch bad-value "TESTS_SKIP_LIST_SHA256 is neither a sha256 nor NONE"
  one_val TESTS_SKIP_IDS_SHA256 "$REC"
  [[ "$TOKV" =~ ^[0-9a-f]{64}$ ]] || nomatch bad-value "TESTS_SKIP_IDS_SHA256 is not a sha256"
  for k in TESTS_RAN TESTS_FLOOR TESTS_SKIPPED TESTS_XFAILED; do
    one_val "$k" "$REC"
    [[ "$TOKV" =~ ^(0|[1-9][0-9]{0,8})$ ]] || nomatch bad-value "$k=$TOKV is not a count"
  done
  one_val TESTS_RAN "$REC"; rran=$TOKV
  one_val TESTS_FLOOR "$REC"; rfloor=$TOKV
  one_val TESTS_SKIPPED "$REC"; rskip=$TOKV
  one_val TESTS_XFAILED "$REC"; rxf=$TOKV
  # Q-956 (3), re-checked here so a resealed record cannot carry a PASS over a short run; Q-1065: the
  # skip and xfail counts are held to the pushed tree's pinned list lengths (the writer's ceiling).
  { [ "$rfloor" -ge 1 ] && [ "$rran" -ge "$rfloor" ] && [ "$rskip" -le "$SKIP_ALLOWLIST_SKIPS" ] \
      && [ "$rxf" -le "$SKIP_ALLOWLIST_XFAILS" ]; } \
    || nomatch tests-count "TESTS_RAN=$rran TESTS_FLOOR=$rfloor TESTS_SKIPPED=$rskip TESTS_XFAILED=$rxf: not a full test run within the pinned skip allowlist"
  for leg in $ADV_LEGS; do
    one_val "ADV_$leg" "$REC" || continue
    case "$TOKV" in PASS|FAIL|NOT-RUN|MISSING|REUSED|UNREADABLE) ;; *) nomatch bad-value "ADV_$leg=$TOKV" ;; esac
  done
  # Every result must be PASS. NOT-RUN, MISSING, REUSED (a record distilled from a hook run that
  # itself reused a record) and FAIL all refuse the whole record: a partial record is no record.
  for leg in $REQ_LEGS; do
    one_val "LEG_$leg" "$REC"
    [ "$TOKV" = PASS ] || nomatch "not-pass:$leg" "LEG_$leg=$TOKV — the record is not all-PASS"
  done
  [ "$rtree" = "$WANT_TREE" ] || nomatch tree-mismatch "record is for tree $rtree, the pushed tree is $WANT_TREE"
  [ "$rcb" = "$WANT_CB" ] || nomatch citbase-mismatch "record's citation base is $rcb, this push's is $WANT_CB"
  one_val TOOLCHAIN "$REC"
  [ "$TOKV" = "$(toolchain_id)" ] || nomatch toolchain-mismatch "record was measured with $TOKV, this host has $(toolchain_id)"
  echo "  record $(sha256sum < "$REC" | cut -c1-16) ($REC_SHOWN) covers tree $rtree (citation base $rcb, $TOKV)"
  for lg in $REQ_LOGS; do one_val "LOG_${lg}_SHA256" "$REC"; echo "    log ${lg}: sha256 $TOKV"; done
  one_val TESTS_SKIP_LIST_SHA256 "$REC"; echo "    skip allowlist: sha256 $TOKV ($rskip skipped, $rxf expected failures)"
  # Advisory verdicts the hook may reuse: only PASS and FAIL are measurements; the rest are omitted.
  for leg in $ADV_LEGS; do
    one_val "ADV_$leg" "$REC" || continue
    case "$TOKV" in PASS|FAIL) printf '%s=%s\n' "PREPUSH_RECORD_ADV_$leg" "$TOKV" ;; esac
  done
  echo "PREPUSH_RECORD=MATCH"
  exit 0
fi

echo "usage: $0 write --out FILE --hook-log F --tests-log F --citation-log F --stamp-log F [--repo DIR]"
echo "       $0 check --record FILE --tree TREE --citgate-base SHA|NONE [--forbid-under DIR]..."
echo "       $0 toolchain"
echo "PREPUSH_RECORD=ERROR"
exit 2
