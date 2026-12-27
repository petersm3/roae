#!/bin/bash
# Pre-push compile gate for solve.c
#
# Catches the failure mode that landed commit 85fff78 in main with a
# duplicate-declaration compile error, undetected for hours.
#
# DO NOT install this file as .git/hooks/pre-push directly — that was the
# install from 2026-05-12 to 2026-08-06, and it silently left the doc gates
# with no publish-point coverage. The hook is the DISPATCHER, which runs this
# gate AND scripts/doc_gates.sh:
#
#   ln -sf ../../scripts/pre_push_gate.sh .git/hooks/pre-push
#
# WHAT THIS GATE CHECKS IS THE TREE IT RUNS IN. It compiles solve.c under
# `git rev-parse --show-toplevel` of its working directory, so invoked
# standalone it gates the WORKING TREE — which is NOT what `git push`
# publishes. The dispatcher closes that mismatch (task #150) by running this
# script's own committed copy inside a temporary detached worktree of each
# pushed sha, where toplevel IS the pushed tree; at the push point the bytes
# compiled and selftested are exactly the bytes being published. Standalone
# invocation remains useful as a fast working-tree check while iterating:
#
#   bash scripts/pre_push_compile_gate.sh && git push
#
# Hard-fails (exit 1) on:
#  - solve.c missing or empty
#  - gcc returns non-zero (compile error)
#  - a WARNING outside the inventoried baseline below (new class, or a known
#    class exceeding its baselined count)
#  - verify.c missing, failing to compile, or emitting ANY warning
#  - --selftest does not produce sha 403f7202…
#  - scripts/atlas_path_portability_gate.sh does not report ATLAS_PATH_PORTABLE=PASS
#    (wired 2026-09-08; it REUSES $TMP_BIN, so it costs no second compile — see below)
#
# WARNING SEMANTICS (2026-08-06). Until today this gate printed "compiles
# cleanly under -Wall -Wextra" while inspecting ONLY gcc's exit code — gcc
# exits 0 with warnings, so warnings passed in silence (observed live: a
# -Wstringop-truncation warning sailed through a green run). The claim now
# matches the check: stderr is captured and censused per warning class.
#   - solve.c emitted 12 warnings in 7 classes (10 in 5 since 2026-09-04, re-measured 2026-09-25; 8 in 5 since 2026-09-27) (measured 2026-08-06,
#     gcc 13.3.0, the orchestrator's stock toolchain — the same toolchain
#     this hook runs on). solve.c is sha-anchored; silencing those 12 goes
#     through its own build/verify pipeline, not through this gate. Until
#     then they are BASELINED BY NAME below — a RATCHET, not an exemption:
#     any new class, or a known class growing, fails the push. When solve.c
#     drops below the baseline this gate says so on every run; ratchet the
#     table down in the same commit.
#   - verify.c is warning-free today and is held at ZERO.
#   - The baseline is toolchain-relative: a different gcc emits a different
#     warning set. If the orchestrator's toolchain moves, re-measure and
#     update the table DELIBERATELY (with the gcc version) — never widen it
#     to make a red run green.

set -e; export LC_ALL=C  # V3A-123#1: the census greps gcc's C-locale 'warning:'; a translated catalog would hide every warning

REPO_ROOT="$(git rev-parse --show-toplevel)"
SOLVE_C="$REPO_ROOT/solve.c"
VERIFY_C="$REPO_ROOT/verify.c"

if [ ! -s "$SOLVE_C" ]; then
    echo "FAIL: solve.c missing or empty"
    exit 1
fi

TMP_BIN=$(mktemp /tmp/precommit_solve.XXXXXX)
WARN_LOG=$(mktemp /tmp/precommit_warnings.XXXXXX)
trap 'rm -f "$TMP_BIN" "$WARN_LOG"' EXIT

if ! gcc -O3 -Wall -Wextra -pthread -fopenmp -march=native -DSOURCE_SHA="\"$(sha256sum "$SOLVE_C" | cut -d' ' -f1)\"" "$SOLVE_C" -lm -lz -o "$TMP_BIN" 2> "$WARN_LOG"; then   # Q-1380: the sha lets the atlas gate below establish $TMP_BIN strictly
    echo "FAIL: solve.c does not compile under -Wall -Wextra"
    cat "$WARN_LOG"
    exit 1
fi

# ---- warning ratchet: census this compile's warnings against the baseline ----
# Baseline: 8 warnings / 5 classes since 2026-09-27 (10 / 5 at 2026-09-04, 12 / 7 at 2026-08-06), gcc 13.3.0 (see header); 2026-09-27: [-Wformat-truncation=] ratcheted 3 -> 1, the count gcc 13.3.0 emits on this tree.
# Format: "<max-count> <class-tag>". The (untagged) row is for warning lines gcc
# emits without a [-W...] tag; none exist today, so any is a new warning.
WARN_BASELINE='3 [-Wmisleading-indentation]
1 [-Wcomment]
1 [-Wunused-variable]
2 [-Wunused-function]
1 [-Wformat-truncation=]'
# [-Wstringop-truncation] REMOVED from the baseline 2026-09-04, in the same commit that fixed its
# only instance. `strncpy(best_dev, dev, sizeof(best_dev)-1)` + an explicit NUL became
# `snprintf(best_dev, sizeof(best_dev), "%s", dev)`, which gcc can see is safe. Removed rather than
# left at 1 because this gate's own guidance is that a stale baseline entry keeps a slot open for a
# FUTURE warning of that class to land unnoticed -- the baseline is a census of what IS, not a budget.
# ---- PER-COMPILER TABLE (Q-1542 item 2, CX-37Q-R; ruled by Claude Fable 5.2, FQ1542) ----------------
# The table above is gcc 13's. The warning set is toolchain-relative, so the table is chosen by gcc's MAJOR
# version (`gcc -dumpversion`: "13" on Ubuntu, "15.2.0" on an upstream build), and a major with no table FAILS
# CLOSED: re-measure solve.c's warnings and add a table, never run the gate against another compiler's table.
#   gcc 13 (measured 2026-12-26 on gcc 13.3.0 with this compile line: 7 warnings, the table's sites).
#   gcc 15 (measured 2026-12-26 on an upstream gcc 15.2.0 build): the same 7 sites, -Wformat-truncation= once,
#     and -Wnonnull at h2_ball_enum's guarded `if (nreq) memcpy(ts, req, ...)`. That -Wnonnull is NOT a bug:
#     every caller that passes req = NULL passes nreq = 0, and the call is under `if (nreq)`; gcc 15 warns
#     about a path in its own specialised copy that no caller takes. Its count moves with the build and the
#     flags (measured 0 to 4; the Ubuntu 26.04 build printed 1, the upstream build 2), so the row allows up
#     to 4, and ONLY at that site: every -Wnonnull diagnostic must be followed by gcc's echo of that source
#     line (matched by text, not line number). A -Wnonnull anywhere else fails on any compiler.
GCC_MAJOR=$(gcc -dumpversion 2>/dev/null) || GCC_MAJOR=""
GCC_MAJOR=${GCC_MAJOR%%.*}
NONNULL_SITE='if (nreq) memcpy(ts, req, (size_t)n * sizeof(int))'
case "$GCC_MAJOR" in
    13) ;;
    15) WARN_BASELINE="$WARN_BASELINE
4 [-Wnonnull]" ;;
    *)  [ -n "$GCC_MAJOR" ] || GCC_MAJOR=unknown; echo "FAIL: no solve.c warning baseline for gcc major '$GCC_MAJOR' (tables: 13, 15)."
        echo "      The baseline is toolchain-relative: re-measure and add a table for gcc $GCC_MAJOR."
        exit 1 ;;
esac

# Census: one "count class" line per class seen. awk ERE has no bounded
# repetition ('+' only). Lines matching ' warning:' but carrying no tag are
# counted as (untagged) so they cannot slide through the census.
# Q-970 (A12#7, Q-835 Codex review; adjudicated Q-962): THE CLASS IS THE TAG GCC APPENDS, i.e. the
# LAST [-W...] on the line. The first one was taken, so `#warning [-Wunused-function]` -- which gcc
# prints as "warning: #warning [-Wunused-function] [-Wcpp]" -- was charged to the baselined
# -Wunused-function class and passed the ratchet. Text inside a message can contain anything; the
# option tag is always the line's final token (gcc 13, -fdiagnostics-show-option, the default).
# And only a DIAGNOSTIC line is a warning: gcc's source echo under a diagnostic is indented
# ("    1 | #warning ..."), so a line that starts with a blank is quoted source, not a warning.
WARN_SEEN=$(awk '/^[^ \t].*warning:/ {
    s = $0; sub(/[ \t\r]+$/, "", s)
    if (match(s, /\[-W[a-zA-Z0-9=-]+\]$/)) c[substr(s, RSTART, RLENGTH)]++;
    else c["(untagged)"]++
} END { for (k in c) print c[k], k }' "$WARN_LOG")

WARN_BAD=0
WARN_TOTAL=0
while read -r n cls; do
    [ -n "$cls" ] || continue
    WARN_TOTAL=$((WARN_TOTAL + n))
    base=$(printf '%s\n' "$WARN_BASELINE" | grep -F -- " $cls" | awk '{print $1}')
    if [ -z "$base" ]; then
        echo "FAIL: solve.c emits a warning class OUTSIDE the baseline: $n x $cls"
        WARN_BAD=1
    elif [ "$n" -gt "$base" ]; then
        echo "FAIL: solve.c warning class $cls grew: $n emitted, baseline $base"
        WARN_BAD=1
    elif [ "$n" -lt "$base" ] && [ "$cls" != "[-Wnonnull]" ]; then
        echo "note: solve.c warning class $cls shrank ($n < baseline $base) — ratchet the baseline down"
    fi
done <<EOF
$WARN_SEEN
EOF
# -Wnonnull is allowed ONLY at h2_ball_enum's guarded memcpy (gcc 15 table): count the -Wnonnull diagnostics
# whose next line is not gcc's echo of that source line.
NONNULL_OFF=$(awk -v site="$NONNULL_SITE" '
    pend { if (!($0 ~ /^ *[0-9]+ \| / && index($0, site))) off++; pend = 0 }
    /^[^ \t].*warning:/ { s = $0; sub(/[ \t\r]+$/, "", s); if (s ~ /\[-Wnonnull\]$/) pend = 1 }
    END { if (pend) off++; print off + 0 }' "$WARN_LOG") || { echo "FAIL: could not read the warning log $WARN_LOG"; exit 1; }
if [ "$NONNULL_OFF" != 0 ]; then
    echo "FAIL: $NONNULL_OFF -Wnonnull diagnostic(s) not at h2_ball_enum's guarded memcpy, the only site any table allows"
    WARN_BAD=1
fi
# ---- ELIMINATED-CLASS SWEEP -------------------------------------------------
# 🔴 The census loop above iterates over classes that were EMITTED, so it can only
# report a class that SHRANK, never one that reached ZERO — the best outcome is the
# one it cannot see. Measured 2026-08-28: the -Wnonnull memcpy(_,NULL,0) UB in
# h2_ball_enum was fixed, the class went 1 -> 0, and this gate printed its ordinary
# PASS with no ratchet note. A baselined class left standing at zero is not inert:
# it keeps the class PERMANENTLY ALLOWED, so if the defect regresses the ratchet
# accepts it silently at its old count. Same shape as the verifier-closure rule --
# a check must be able to notice the target's ABSENCE, not only its presence.
while read -r base cls; do
    [ -n "$cls" ] || continue
    seen=$(printf '%s\n' "$WARN_SEEN" | grep -F -- " $cls" | awk '{print $1}')
    if [ -z "$seen" ] && [ "$cls" = "[-Wnonnull]" ]; then
        echo "note: the gcc 15 row [-Wnonnull] is not emitted by this build (its count depends on the build and flags)"
        continue
    fi
    if [ -z "$seen" ]; then
        echo "note: solve.c warning class $cls is now ELIMINATED (baseline $base, 0 emitted)"
        echo "      — remove it from WARN_BASELINE in this same commit. Leaving it keeps the"
        echo "      class permanently allowed and a regression would pass this gate silently."
    fi
done <<EOF
$WARN_BASELINE
EOF

if [ "$WARN_BAD" -ne 0 ]; then
    echo "----- full -Wall -Wextra output -----"
    cat "$WARN_LOG"
    echo "-------------------------------------"
    echo "A new warning is a defect until adjudicated. If it is genuinely benign and"
    echo "cannot be fixed (solve.c is sha-anchored), extend WARN_BASELINE in this"
    echo "script IN THE SAME COMMIT, with the reason — never silence it by ignoring."
    exit 1
fi

# ---- verify.c: compile + hold at ZERO warnings (clean today, stays clean) ----
if [ ! -s "$VERIFY_C" ]; then
    echo "FAIL: verify.c missing or empty (every tree carrying this gate version has it)"
    exit 1
fi
TMP_VBIN=$(mktemp /tmp/precommit_verify.XXXXXX)
trap 'rm -f "$TMP_BIN" "$WARN_LOG" "$TMP_VBIN"' EXIT
if ! gcc -O2 -Wall -Wextra "$VERIFY_C" -lm -lz -o "$TMP_VBIN" 2> "$WARN_LOG"; then
    echo "FAIL: verify.c does not compile under -Wall -Wextra"
    cat "$WARN_LOG"
    exit 1
fi
# NOT `VWARN=$(grep -c ...); _vw_rc=$?`: this script runs under `set -e` (line 54), and the zero-warning
# case is grep rc 1, so that form exits HERE, silently, on every clean verify.c (found by the batch-48 chain).
_vw_rc=0; VWARN=$(grep -c 'warning:' "$WARN_LOG") || _vw_rc=$?
# Q-963 (batch 48; Codex Q835 A12#8): grep -c exits 1 for zero warnings (normal) and 2 when it cannot
# read the log; `|| true` kept both, and `[ "" -ne 0 ]` is an ERROR that `if` read as "zero warnings".
if [ "$_vw_rc" -gt 1 ] || ! [[ "$VWARN" =~ ^[0-9]+$ ]]; then
    echo "FAIL: could not count verify.c's warnings (grep rc $_vw_rc on $WARN_LOG), so the zero-warning hold is unchecked"
    exit 1
fi
if [ "$VWARN" -ne 0 ]; then
    echo "FAIL: verify.c emits $VWARN warning(s) under -Wall -Wextra (baseline: zero)"
    cat "$WARN_LOG"
    exit 1
fi

# selftest is fast (~30s on a 2-core orchestrator) and exercises the full enum+merge
# pipeline at depth-2, SOLVE_THREADS=4, SOLVE_NODE_LIMIT=100000000. The binary's own
# hardcoded expected_sha is the authoritative target — branch-aware: v1 lineage
# (main) expects 403f7202..., v2 lineage (v2-bundled) expects its current v2 sha.
# We trust --selftest's internal comparison + exit code (0 = PASS, non-0 = FAIL).
# Source changes that alter the produced sha must also update the expected_sha
# constant inside solve.c at the --selftest dispatcher; otherwise this gate fails.
SELFTEST_OUT=$(mktemp /tmp/precommit_selftest.XXXXXX)
# 🔴 ALL FOUR, not two. This trap is reassigned three times, and the third reassignment used to
# drop $WARN_LOG and $TMP_VBIN from the cleanup list — so every PASSING run leaked
# /tmp/precommit_warnings.XXXXXX and /tmp/precommit_verify.XXXXXX, the latter a ~1 MB verify
# binary. On the orchestrator, whose OS disk is a P4 at 120 IOPS, that accumulates silently on
# exactly the box that ran out of resources on 2026-09-07. A trap that sheds files each time it is
# rewritten is worse than no trap, because it looks like cleanup.
trap 'rm -f "$TMP_BIN" "$SELFTEST_OUT" "$WARN_LOG" "$TMP_VBIN"' EXIT
if ! "$TMP_BIN" --selftest > "$SELFTEST_OUT" 2>&1; then
    echo "FAIL: --selftest exited non-zero"
    cat "$SELFTEST_OUT"
    echo ""
    echo "If this is an intentional sha change, update the expected_sha constant"
    echo "in solve.c at the --selftest dispatcher, then re-run this gate."
    exit 1
fi
ACTUAL=$(awk '/Actual sha256:/ {print $4}' "$SELFTEST_OUT" | head -1)

# ---- atlas path-portability (Q-92), wired 2026-09-08 -------------------------
# MEASURED INERT before this: `grep -rn atlas_path_portability` over the whole public repo returned
# the gate file and nothing else. The property it certifies — that two CORRECT --kc-scan runs in
# DIFFERENT directories produce a byte-identical atlas — is a publication property, not a runtime
# one: it is what makes a published atlas comparable across hosts by plain sha256sum, and
# tr12_repro.sh's normaliser rewrites the offending fields before diffing, so the battery cannot
# see it. A publication property belongs on the PUSH path, which is here.
#
# 🔴 IT REUSES $TMP_BIN. Run standalone the gate builds solve.c itself (its line 21) and cost 17.4 s,
# almost all of it that compile; handed the binary this gate already built it costs 0.98 s (measured
# 2026-09-08 on the orchestrator). Paying gcc twice on a two-core box is not acceptable, and
# SOLVE=${SOLVE:-} at the top of that gate is the supported hook — do not remove this assignment.
# Placed AFTER --selftest deliberately: no point spending a second on an atlas from a binary whose
# own selftest sha is wrong.
#
# Blocking, like every other check in this file. Both directions were measured before wiring:
# handed a binary built from the current solve.c it reports ATLAS_PATH_PORTABLE=PASS, and handed a
# binary predating c70582e2 (the Q-92 fix) it reports FAIL at rc=1 and quotes the differing fdir.
# Absolute path, not ./scripts/..., because this script does NOT cd to $REPO_ROOT.
if ! SOLVE="$TMP_BIN" bash "$REPO_ROOT/scripts/atlas_path_portability_gate.sh"; then
    echo "FAIL: the atlas is no longer path-portable — two correct --kc-scan runs in different"
    echo "      directories produced different bytes, so a published atlas cannot be compared"
    echo "      across hosts by sha256sum. See scripts/atlas_path_portability_gate.sh (Q-92)."
    exit 1
fi

echo "PASS: solve.c compiles under -Wall -Wextra with $WARN_TOTAL warning(s), all inside"
echo "      the inventoried baseline for gcc $GCC_MAJOR (gcc 13: 8 across 5 classes since 2026-09-27; gcc 15: the"
echo "      same plus -Wnonnull at h2_ball_enum's guarded memcpy only — no new warnings);"
echo "      verify.c compiles warning-free; selftest produces (binary-internal) canonical sha $ACTUAL;"
echo "      the --kc-scan atlas is byte-identical across directories (path-portable)"
exit 0
