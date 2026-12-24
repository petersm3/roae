#!/usr/bin/env bash
#
# tr12_repro.sh — the TR-12 reproduction battery driver.
#
# TR12_QUERY_PROGRAM §R step 6 / §8 item 13:
#   "runs every TR-12 query against named FDIR/GDIR, diffs each output against the committed
#    expected-output blocks, non-zero exit on any mismatch (shell only, no new .c/.py)."
#
# It is shell only: it adds no .c and no .py file of its own.  Its own arithmetic — including the
# 192-bit atlas sums, the mod-24 gates and the Q3 reader check — is done in `awk` and `bc`, never
# by a helper script.  It does CALL the repo's existing Python where that Python is the authority:
#   * `python3 -c "import solve; ..."` for the three historical arrangements of Q7 and for the KW
#     walk at n=31 (both have a shell-only fallback or a loud SKIP), and `python3 - <<PY` over
#     solve.py/sat.py/verify.py for the literature-rule re-score of the PINNED Q7 SAT witnesses
#     (row a0_q7_witnesses; the rules exist only there) and for `sat.py --witness` in the opt-in
#     re-solve row a0_q7_resolve;
#   * `python3 solve.py --atlas-queries/--atlas-selftest` for the atlas consumer, as a SECOND
#     implementation to cross-check the awk+bc legs against;
#   * `python3 solve.py --kc-x-recheck` for row a1_q5, which is the TR-12 §Q5 TWO-LANGUAGE
#     obligation itself: solve.c prints the extremal witness, solve.py re-evaluates Phi on it
#     from its own formulas.  This one is NOT optional -- without it the Q5 numbers are, by the
#     KC-X module header's own rule, not shippable, so the row SKIPS rather than passing;
#   * `viz/report_figures.py` for the V1/V2/V4/V5 figures.
# Every one of the others is optional: if the interpreter, the module or matplotlib is absent, the
# row reports SKIPPED with the reason instead of failing or, worse, quietly passing.
#
# ---------------------------------------------------------------------------------------------
# WHAT IT DOES
#   1. Determines the universe (n, N) from the mounted f-ladder.
#   2. Runs the battery in the QUERY_INVENTORY §5 RUN ORDER:
#          A0 (no ladder)  ->  A1 (f)  ->  A2 (f+g)  ->  B (the scan)  ->  C (atlas-derived)
#      That order is eviction insurance: the scan is one unresumable pass that writes its atlas
#      only at the end, so everything cheap is banked before it. The order is NOT optional and
#      this script does not offer a flag to reorder it.
#   3. Normalises each output (build identity, absolute paths and wall-clock timings are the only
#      things stripped — see `norm` below, which lists every substitution) and DIFFS it against
#      the committed expected block for this universe.
#   4. Emits one KEY=value verdict per row into $OUT/VERDICTS.txt, matched with `grep -qx`.
#   5. Prints an explicit SKIPPED report. A skip is never silent and never counts as a pass:
#      TR12_REPRO_COMPLETE=NO is emitted whenever anything was skipped, and a parent token whose
#      leg was skipped is itself downgraded to SKIP — never left reading PASS.
#   6. Exits NON-ZERO on any mismatch, any non-zero row exit, or any missing expected block.
#
# EXIT STATUS
#   0  every executed row matched its expected block   (TR12_REPRO=PASS)
#   1  at least one row failed / mismatched / had no expected block   (TR12_REPRO=FAIL)
#   2  usage or environment error (no binary, no ladder, unusable universe)
#
# USAGE
#   scripts/tr12_repro.sh --n9                       # self-contained: builds its own n=9 ladders
#   scripts/tr12_repro.sh --fdir F --gdir G --tdir T # full-31 (or any n) against mounted ladders
#   scripts/tr12_repro.sh --n9 --regen               # (re)mint the expected blocks for n=9
#
# OPTIONS
#   --n9                 build a throwaway n=9 f/g/t ladder set and run against it
#   --pairs N            with --n9, use n=N instead of 9. Accepted ONLY for the measured set
#                        {7, 9, 10}. Any other n is REFUSED before the build, with TR12_REPRO=ERROR and
#                        TR12_REPRO_REASON=unsupported-pairs-n<N> (exit 2); see the Q-461 note. Only
#                        n=9 has committed expected blocks. At any other accepted n, a plain run ends
#                        TR12_REPRO=FAIL (no-expected-block-set-for-n<N>), which is not a defect in
#                        your tree. Run it with --regen --expect <scratch dir>, and read the resulting
#                        PASS:MINTED-<k> as exit status and in-row gates only, NOT as a reproduction.
#                        (This line said "n<=13 is the sane range" until 2026-09-24. It was never
#                        measured, and n=6 fails.)
#   --fdir/--gdir/--tdir named ladder directories (TDIR is optional; without it the t-legs SKIP)
#   --solve PATH         the solve binary (default: build solve.c into a temp dir)
#   --out DIR            artifact root (default: a temp dir; printed at the end)
#   --expect DIR         expected-block directory (default: scripts/tr12_expected/n<N>); REQUIRED with --regen or --mint-missing at n!=9 (Q-716)
#   --regen              write the expected blocks from this run instead of diffing against them
#   --wave3              also run the wave-3 rows that are cost-gated at full-31 (Q5 extremals)
#   --with-gcheck        run --kc-g-check at full-31 (a ~24 h single-threaded full ladder pass), and verify.c --check-g-ladder beside it
#   --with-laddersha     run the FULL --f1c5-layer-sha passes (a1_fsha/a2_gsha/b_tsha) at n>=31.
#                        MEASURED 2026-09-14 on a 64-core storage-optimised VM over the real n=31 ladders: 24-61 MB/s
#                        at ~34% of ONE core of 64 -- f 38 h, g 94 h, t 40 h, and the post-scan
#                        --atlas run repeats each, so ~340 h for the three rows alone. The limit
#                        is PER PROCESS, inside solve's single-threaded inflate->pipe->external-sha
#                        chain, and NOT a global ceiling (Q-589; this comment said "GLOBAL" until
#                        2026-09-24). MEASURED 2026-09-17: 40 concurrent --f1c5-layer-sha processes
#                        digested all 96 f/g/t layers in 7 h 11 m against a 102.54 h serial sum
#                        (14.3x), 2,268 MB/s aggregate -- within 2% of the 2,314 MB/s plain
#                        sha256sum reaches on the same device at eight streams. An earlier reading
#                        (four concurrent processes, 54 MB/s against 61 for one) stays UNRECONCILED:
#                        its untested causes are the device or build contention on 2026-09-14.
#                        This script runs the three rows ONE AFTER ANOTHER, so the flag still costs
#                        the serial figure above; the 14.3x was taken outside it. Without this flag the
#                        rows are cost-gated and ladder identity is pinned instead by the
#                        *_ident rows below, which compare the BUILDER's recorded
#                        own_sha256_decompressed against the PUBLISHED n=31 registry in 0.00 s.
#                        WITH the flag those *_ident rows now run TOO (Q-683, taken 2026-09-25 under
#                        Q-782); until then they were skipped, leaving the registry comparison unmade.
#   --with-chunked       run the chunked-scan == whole-scan identity at full-31 (a second scan)
#   --no-scan            skip Group B's long pass (Group C then reports SKIP, not PASS)
#   --atlas PATH         do NOT scan; validate the atlas at PATH (row b_atlas_supplied, token
#                        TR12_SCAN_SUPPLIED) and run Group C against it. TR12_SCAN is recorded as
#                        SKIP:atlas-supplied -- this battery never claims a scan it did not run.
#                        Added 2026-09-08 (roae-private F-5 D1) so the production driver can hand
#                        its chunk-banked, merged atlas to THIS file instead of mirroring Group C.
#   --mint-missing       a row with no expected block is MINTED (written to --expect) and counted
#                        in TR12_REPRO_MINTED instead of failing with no-expected-block; rows that
#                        do have a block are still diffed. This is how a first run at a universe
#                        with no committed goldens (n=31) can execute and record what it saw.
#                        Never use it where goldens exist and you want them enforced -- they are.
#   --q7-resolve         run row a0_q7_resolve: the LIVE re-solve of the Q7 witness targets with
#                        `python3 sat.py --witness moore-strict|grand-strict` (needs kissat on PATH;
#                        FAILS loudly without it). Asserts SAT status and re-verifies whatever
#                        sequence comes back, never byte-equality with the pinned witnesses, which
#                        row a0_q7_witnesses verifies solver-free on every run. Off by default so
#                        the n=9 skip pin does not depend on what is on PATH (CX-93, 2026-09-25).
#   --keep               keep the work directory
#
# ENVIRONMENT KNOBS (all have defaults; every one is echoed into the run header)
#   TR12_C3MAX   TR12_SEED   TR12_Q8_K   TR12_Q4AC_M   TR12_Q1C_M   TR12_V3_K
#
# ---------------------------------------------------------------------------------------------
# 2026-08-22. Claude (Opus 5). Developed with AI assistance (Claude, Anthropic).
# Direction and the query program are the operator's; TR-12's query specifications are by
# Claude (Fable 5), 2026-07-17; the executable contract this drives is QUERY_INVENTORY.md.
# This driver is a certificate of what the binary does on a named universe, not a proof.
# Errors are Claude's; corrections invited.
# ---------------------------------------------------------------------------------------------

set -u
# Every embedded Python check here is meant to run as written: an inherited PYTHONOPTIMIZE would strip
# any `assert` among them (Codex, gpt-6-astra, F04-020#5), so the battery runs without it.
unset PYTHONOPTIMIZE
# NOTE: pipefail is deliberately NOT set. Several rows legitimately end a pipeline in
# `head -1` or `grep -q`, which SIGPIPEs the producer; under pipefail that reads as a failure.
# Every row captures the rc of its primary command directly instead.

if [ -z "${BASH_VERSINFO:-}" ] || [ "${BASH_VERSINFO[0]}" -lt 4 ]; then
    echo "FATAL: bash >= 4 required (associative arrays)" >&2; exit 2
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"

# ------------------------------------------------------------------ defaults / arg parsing ----
MODE_N9=0; PAIRS=9
FDIR=""; GDIR=""; TDIR=""
SOLVE=""; OUTDIR=""; EXPECTDIR=""
REGEN=0; WAVE3=0; WITH_GCHECK=0; WITH_CHUNKED=0; DO_SCAN=1; KEEP=0; WITH_LADDERSHA=0; WITH_TCHECK=0; VHW=0   # FV2 D1291: set here so it is never inherited from the caller
Q7_RESOLVE=0
ATLAS_IN=""; MINT_MISSING=0

# --help prints the file's leading comment block verbatim (it stops at the first non-comment line).
usage(){ awk 'NR>1 { if (!/^#/) exit; sub(/^# ?/,""); print }' "${BASH_SOURCE[0]}"; }

while [ $# -gt 0 ]; do
    case "$1" in
        --n9)           MODE_N9=1 ;;
        --pairs)        PAIRS="$2"; shift ;;
        --fdir)         FDIR="$2"; shift ;;
        --gdir)         GDIR="$2"; shift ;;
        --tdir)         TDIR="$2"; shift ;;
        --solve)        SOLVE="$2"; shift ;;
        --out)          OUTDIR="$2"; shift ;;
        --expect)       EXPECTDIR="$2"; shift ;;
        --regen)        REGEN=1 ;;
        --wave3)        WAVE3=1 ;;
        --with-gcheck)  WITH_GCHECK=1 ;;
        --with-laddersha) WITH_LADDERSHA=1 ;;
        --with-tcheck)  WITH_TCHECK=1 ;;
        --with-chunked) WITH_CHUNKED=1 ;;
        --no-scan)      DO_SCAN=0 ;;
        --atlas)        ATLAS_IN="$2"; DO_SCAN=0; shift ;;
        --mint-missing) MINT_MISSING=1 ;;
        --q7-resolve)   Q7_RESOLVE=1 ;;
        --keep)         KEEP=1 ;;
        -h|--help)      usage; exit 0 ;;
        *) echo "FATAL: unknown option '$1' (try --help)" >&2; exit 2 ;;
    esac
    shift
done

if [ "$MODE_N9" -eq 0 ] && [ -z "$FDIR" ]; then
    echo "FATAL: give --n9 (self-contained reduced universe) or --fdir/--gdir [--tdir]" >&2
    usage >&2; exit 2
fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/tr12repro.XXXXXX")" && [ -n "$WORK" ] && [ -d "$WORK" ] || { echo "FATAL: mktemp failed under ${TMPDIR:-/tmp}; refusing to run with an empty WORK (Codex F04-015#9, FV2 D1277)" >&2; exit 2; }
# 🔴 2026-09-11: KILL THE CHILDREN BEFORE REMOVING THEIR FILES. This trap used to be only the rm.
# When the shell died on a full disk (H-2, n=13) it unlinked $WORK/walks.txt while `solve --kc-enum`
# still held it open; the child was reparented to init and wrote 14.58 GB into a file nothing could
# see. A cleanup that deletes without killing turns an early exit into an invisible leak. Descendants
# first -- the engine runs inside a `( ... )` row subshell, so the holder is a GRANDCHILD -- then files.
_tr12_kill_tree(){ local c; for c in $(pgrep -P "$1" 2>/dev/null); do _tr12_kill_tree "$c"; kill -TERM "$c" 2>/dev/null; done; }
trap '_tr12_kill_tree $$; [ "$KEEP" -eq 1 ] || rm -rf "$WORK"' EXIT   # Codex F04-020#6 (FV2 D1278): --keep keeps the FILES, never the children; the descendant kill always runs
[ -n "$OUTDIR" ] || OUTDIR="$WORK/out"
mkdir -p "$OUTDIR" && OUTDIR="$(cd -- "$OUTDIR" && pwd)" || { echo "FATAL: cannot create/resolve --out '$OUTDIR'" >&2; exit 2; }  # absolute, like REPO_ROOT (2026-09-27): c_viz and c_consumer use $OUTDIR paths after a cd, so a relative --out broke them

# The ladder dirs too (Codex, gpt-6-astra, F04-020#8): norm() rewrites each dir's spelling to <FDIR>/...,
# and a RELATIVE spelling such as `--fdir f` matched every lowercase f, digest digits and f1c5 basenames
# included. An absolute spelling begins with "/", which a digest or a basename never contains.
for _v in FDIR GDIR TDIR; do case "${!_v}" in ''|/*) ;; *) printf -v "$_v" '%s/%s' "$PWD" "${!_v}" ;; esac; done
RAWDIR="$OUTDIR/raw";  GOTDIR="$OUTDIR/got";  DIFFDIR="$OUTDIR/diff"; ARTDIR="$OUTDIR/artifacts"
mkdir -p "$RAWDIR" "$GOTDIR" "$DIFFDIR" "$ARTDIR"
VERD="$OUTDIR/VERDICTS.txt"; : > "$VERD"
LOG="$OUTDIR/tr12_repro.log"; : > "$LOG"

say(){ printf '%s\n' "$*" | tee -a "$LOG"; }; py_import_state(){ command -v python3 >/dev/null 2>&1 || { echo ABSENT; return 0; }; local o; o=$(PYTHONPATH="$REPO_ROOT" python3 -c 'exec("import importlib, sys\nm = sys.argv[1:]\ntry:\n    [importlib.import_module(x) for x in m]\nexcept ModuleNotFoundError as e:\n    if (e.name or \"\") in m: print(\"PY_IMPORT=ABSENT\"); sys.exit(0)\n    raise\nprint(\"PY_IMPORT=PRESENT\")")' "$@" 2>/dev/null) && [ "$(grep -c '^PY_IMPORT=' <<<"$o")" = 1 ] && { case "$(sed -n 's/^PY_IMPORT=//p' <<<"$o")" in PRESENT) echo PRESENT ;; ABSENT) echo ABSENT ;; *) echo BROKEN ;; esac; return 0; }; echo BROKEN; }; row_broken(){ row_begin "$1"; echo "PY_IMPORT_BROKEN	$3: the import failed for a reason other than an absent module (a crash, a kill, a syntax error) -- not a skip (Q-983)" >>"$RAW"; row_end "$2" 1; }   # Q-983 (batch 42; Codex gpt-6-astra, Q964-D04#9 sibling sweep): py_import_state MOD... prints PRESENT, ABSENT (no python3, or a ModuleNotFoundError naming a probed module) or BROKEN (any other failure); the import probes below took ANY nonzero rc for "unavailable" and skipped, so a crash or syntax error in solve.py read as SKIP:python3-unavailable. A BROKEN import fails its row (row_broken). Kept on this one line so no cited line below moves. FV2 D1279 (Codex F05-002#2): only an exact PRESENT or ABSENT value is a state; anything else (PRESENT\r, an empty value) is BROKEN.
die(){ say "FATAL: $*"; exit 2; }

# ---- Q-461 (2026-09-24): --pairs is REFUSED outside the MEASURED set, by name, before any build.
# The help text used to offer "n<=13 is the sane range", and the battery does not deliver it. Only
# n=9 has committed expected blocks. MEASURED 2026-09-24 with --regen into a scratch --expect:
#   n=7   every row PASSes or SKIPs by name (PASS:MINTED-55). Before the a2_q1_relabel fix below,
#         TR12_Q1_RELABEL FAILed and stood the scan down.
#   n=6   NOT supported. Every walk has cd=36, above the default C3 threshold T=31, so C15 is EMPTY:
#         a1_q8_c15's rejection sampler never returns (killed after 19 min), and
#         a1_q8_subset, a1_q2c and a1_q2d FAIL.
#   n=10  every row PASSes or SKIPs by name (PASS:MINTED-54), about 1.5 min on 8 cores.
# Any other n is unmeasured and refused. A FAIL or a hang at an n nobody has run looks like a defect in
# the reader's own tree, which is what this row was filed to prevent. TR12_ALLOW_UNSUPPORTED_PAIRS=1
# lets a developer measure a new n on purpose. That run is exploration, never a reproduction.
TR12_PAIRS_SUPPORTED="7 9 10"
if [ "$MODE_N9" -eq 1 ] && [ "${TR12_ALLOW_UNSUPPORTED_PAIRS-}" != 1 ] \
   && ! grep -qF " $PAIRS " <<<"$(printf ' %s ' $TR12_PAIRS_SUPPORTED)"; then
    say "REFUSED: --pairs $PAIRS is outside the measured set {$TR12_PAIRS_SUPPORTED}; see the Q-461 note"
    say "         in this file. Set TR12_ALLOW_UNSUPPORTED_PAIRS=1 to explore it deliberately."
    printf 'TR12_REPRO=ERROR\nTR12_REPRO_REASON=unsupported-pairs-n%s\n' "$PAIRS" | tee -a "$VERD"
    exit 2
fi

# ------------------------------------------------------------------------------- the binary ---
SOLVE_HANDED_IN=0; [ -n "$SOLVE" ] && SOLVE_HANDED_IN=1
if [ -z "$SOLVE" ]; then
    [ -f "$REPO_ROOT/solve.c" ] || die "no --solve given and $REPO_ROOT/solve.c not found"
    say "[build] gcc -O2 -pthread -fopenmp -o solve solve.c -lm -lz"
    SOLVE="$WORK/solve"
    gcc -O2 -pthread -fopenmp -o "$SOLVE" "$REPO_ROOT/solve.c" -lm -lz 2>"$WORK/build.err" \
        || { cat "$WORK/build.err" >&2; die "solve.c did not compile"; }
fi
[ -x "$SOLVE" ] || die "solve binary '$SOLVE' is not executable"

# 🔴 EXECUTABLE IS NOT CURRENT. The build arm above compiles $REPO_ROOT/solve.c seconds
# before use and is safe by construction. `--solve <path>` is not: it names a PATH, and the line
# above checks only the +x bit. tr12_repro_gate.sh:810 passes a binary it just built from the
# PUBLISHED build line, so the pre-push route was never exposed; a hand run
# `scripts/tr12_repro.sh --n9 --solve ./solve` is, and that is the documented way to run this
# battery against an existing binary. This file is the TR-12 REPRODUCTION harness: every row it
# grades -- counts, ranks, atlas digests -- is an assertion about the engine, so a stale subject
# here turns "the committed tree does not reproduce its own published battery" into a statement
# about an artifact nobody committed.
#
# Added 2026-09-08 after scripts/resume_budget_infinity_gate.sh -- same shape -- reported FAIL, an
# UNDERCOUNT PRESENTED AS A COMPLETE ENUMERATION, against a ./solve two days older than 779fff4c,
# the commit that fixed exactly that. Stale -> FAIL, built from HEAD -> PASS, same tree, one night.
#
# ERROR, NEVER FAIL. TR12_REPRO=ERROR is written to $VERD as well as stdout, so a caller that
# reads the verdict file (tr12_repro_gate.sh does; it ignores this script's exit status) sees an
# unestablished subject rather than an absent PASS it would otherwise narrate as a reproduction
# failure. exit 2 matches die()'s code and is distinct from a graded FAIL.
#
# Called INSIDE an `if`. This file sets no pipefail, but lib_binary_currency.sh's foreign-sha arm
# ends in a `grep -vxF` that exits 1 in the NORMAL case; keeping the call in a condition is the
# rule that makes it safe in every caller regardless of shell options.
#
# ONLY A HANDED-IN BINARY IS CHECKED -- the internally built one cannot be stale, and it is built
# by a bare `gcc -O2 ...` with no -DSOURCE_SHA, so it carries no source-sha signal to check.
if [ "$SOLVE_HANDED_IN" = 1 ] && [ "${TR12_REPRO_ALLOW_STALE-}" != "1" ]; then
    . "$SCRIPT_DIR/lib_binary_currency.sh"
    if ! solve_binary_currency_strict "$SOLVE" "$REPO_ROOT/solve.c"; then   # Q-1380 (F5): strict; mtime-weak is not established
        say "ERROR: $BINCUR_MSG"
        say "       (set TR12_REPRO_ALLOW_STALE=1 to override, deliberately.)"
        echo "TR12_REPRO=ERROR" | tee -a "$VERD"
        exit 2
    fi
fi

# ------------------------------------------------------------------------------ the universe --
if [ "$MODE_N9" -eq 1 ]; then
    FDIR="$WORK/f"; GDIR="$WORK/g"; TDIR="$WORK/t"; mkdir -p "$FDIR" "$GDIR" "$TDIR"
    say "[ladders] building the reduced universe n=$PAIRS (f, g, t) — seconds, \$0"
    "$SOLVE" --kc-build   "$FDIR" --f1-pairs "$PAIRS" >"$WORK/bf.log" 2>&1 || die "--kc-build failed"
    "$SOLVE" --kc-g-build "$GDIR" --f1-pairs "$PAIRS" >"$WORK/bg.log" 2>&1 || die "--kc-g-build failed"
    "$SOLVE" --kc-t-build "$FDIR" "$TDIR"             >"$WORK/bt.log" 2>&1 || die "--kc-t-build failed"
fi
[ -d "$FDIR" ] || die "FDIR '$FDIR' is not a directory"
[ -n "$GDIR" ] && [ -d "$GDIR" ] || die "GDIR '$GDIR' is not a directory (f+g rows need it)"
HAVE_T=0; [ -n "$TDIR" ] && [ -d "$TDIR" ] && HAVE_T=1

# the producer's own status (sibling of F04-020#2): `| tail -1` used to answer for --kc-count.
"$SOLVE" --kc-count "$FDIR" > "$WORK/kc_count.out" 2>/dev/null || die "--kc-count failed on FDIR"
COUNTLINE="$(grep '^KC COUNT' "$WORK/kc_count.out" | tail -1)"
N_PAIRS="$(printf '%s' "$COUNTLINE" | sed -n 's/^KC COUNT n=\([0-9]*\) = .*/\1/p')"
N_TOTAL="$(printf '%s' "$COUNTLINE" | sed -n 's/^KC COUNT n=[0-9]* = \([0-9]*\)$/\1/p')"
[ -n "$N_PAIRS" ] && [ -n "$N_TOTAL" ] || die "could not parse the universe from: $COUNTLINE"

N_MINUS_1="$(echo "$N_TOTAL - 1" | bc)"
N_HALF="$(echo "$N_TOTAL / 2" | bc)"
N_MOD24="$(echo "$N_TOTAL % 24" | bc)"
N_DIV24="$(echo "$N_TOTAL / 24" | bc)"
# Q-716: a WRITING run at n!=9 names --expect; the default below is the source tree, where only n9/ is committed.
if [ -z "$EXPECTDIR" ] && { [ "$MINT_MISSING" -eq 1 ] || [ "$REGEN" -eq 1 ]; } && [ "$N_PAIRS" != 9 ]; then say "REFUSED: --mint-missing/--regen at n=$N_PAIRS without --expect would write into the source tree ($SCRIPT_DIR/tr12_expected/n$N_PAIRS); name a directory with --expect DIR (Q-716)"; printf 'TR12_REPRO=ERROR\nTR12_REPRO_REASON=mint-without-expect-n%s\n' "$N_PAIRS" | tee -a "$VERD"; exit 2; fi
[ -n "$EXPECTDIR" ] || EXPECTDIR="$SCRIPT_DIR/tr12_expected/n${N_PAIRS}"
# knobs — reduced universes get reduced batch sizes so the whole battery stays under a minute
if [ "$N_PAIRS" -ge 31 ]; then
    C3MAX_DEF=387;  Q8K_DEF=1000; Q4ACM_DEF=1000000; Q1CM_DEF=10000; V3K_DEF=1000
    # WHY Q4ACM = 1e6 (Q-590, 2026-09-24). The size is set by a1_q4ac's RECORD-level HT column, whose
    # interval uses n_eff = (sum w)^2 / sum w^2, not the draw count. It is not set by the walk-level
    # p_hat. MEASURED on the n=31 battery (M=1e6, receipt 2026-09-22): n_eff = 17,883 of 120,937
    # C15-accepted draws (14.8%), mu_rec_C15_HT = 0.0759 +/- 0.0039 (Wilson 95%, ~5% relative), while
    # p_hat = 0.1209 +/- 0.0006, and 1e4 draws would already give p_hat +/-0.0064. A half-width scales as
    # 1/sqrt(M), so for mu_rec 1e5 gives ~+/-0.012 (~16% relative) and 1e4 ~+/-0.039 (~51%). 1e6
    # is the smallest decade that puts the HT column near 5% relative precision, at ~19 h (Q-590
    # timing, 2026-09-18). NO precision target was pre-registered; this is a post-hoc defence, not a
    # derivation. For a target half-width h, take M = 1e6 * (0.0039 / h)^2.
else
    C3MAX_DEF=31;   Q8K_DEF=200;  Q4ACM_DEF=20000;   Q1CM_DEF=200;   V3K_DEF=32
fi
C3MAX="${TR12_C3MAX:-$C3MAX_DEF}"
SEED="${TR12_SEED:-9276183659154465378}"     # int(sha256("TR12-GALLERY-1")[:16],16), QUERY_INVENTORY §0.4(1)
Q8K="${TR12_Q8_K:-$Q8K_DEF}"
Q4ACM="${TR12_Q4AC_M:-$Q4ACM_DEF}"
Q1CM="${TR12_Q1C_M:-$Q1CM_DEF}"
V3K="${TR12_V3_K:-$V3K_DEF}"

# ================================================================================================
# NORMALISATION — the ONLY things stripped before a diff, and why each one has to be.
# ================================================================================================
# Every substitution below removes something that varies between two correct runs of the same
# binary on the same universe. Nothing else is touched: all counts, ranks, walks, shas, gate
# verdicts and provenance scope strings are diffed verbatim.
#
#   <FDIR>/<GDIR>/<TDIR>/<OUT>/<WORK>/<SOLVE>/<REPO>  absolute paths (mount point is the
#                                                     reproducer's choice, not a result)
#   <SELFTEST_TMP>        any mktemp scratch dir a self-contained gate makes for itself — both
#                         --selftest's and the ones --kc-scan-selftest prints in its [sidecar]
#                         lines. NOTE: this is why
#                         `./solve --selftest | sha256sum` is NOT a stable anchor — the
#                         canonical anchor is the Expected/Actual sha256 pair, which IS diffed.
#   git=<GIT> source_sha=<SRC>   build identity from -DGIT_HASH / -DSOURCE_SHA. Recorded
#                         separately in the run header (BUILD block) and diffed there; a
#                         reproducer builds from their own checkout and will differ.
#   branch=<BRANCH>       the #provenance trailer's branch field. Normalised since 2026-08-24.
#                         It USED to be a hard-coded string literal, so diffing it verbatim was
#                         harmless; commit 5f2b1e71 correctly made it report the branch actually
#                         built, which makes it BUILD-ENVIRONMENT-DEPENDENT. The published build
#                         line in documentation/VERIFY.md defines no branch, so a stranger's
#                         binary emits `branch=unknown` and every block carrying the trailer
#                         mismatched -- 11 of the 13 failures on a clean checkout. Which branch a
#                         reproducer built is not a result; git=/source_sha= already carry the
#                         build identity, and they are normalised here for exactly this reason.
#   <T>s / <T> us / <T> MB       wall-clock timings and derived rates.
#   peak_rss_mb=<RSS>            resident-set high-water mark (machine-dependent).
# ================================================================================================
norm(){
    local -a s=( -e "s#\\x00##g" )   # never empty: set -u would reject "${s[@]}" on an empty array
    # 🔴 Q-92, 2026-09-07. These substitutions exist because the ATLAS embedded absolute ladder
    # paths, so the artifact differed between hosts and the diff had to normalise them away. That
    # normalisation is exactly why the defect survived: the battery stayed green while the artifact
    # the query program exists to produce was not sha-comparable across machines. The atlas now
    # emits BASENAMES and its golden asserts them literally ("fdir": "f"), so the portability is
    # CHECKED rather than erased. The rules stay for the other paths in the raw logs -- OUT, WORK,
    # SOLVE, REPO, and the chunk writer, which still binds merge identity on the full path.
    # 🔴 ESCAPE BEFORE INTERPOLATING (fixed 2026-09-09). These eight values become sed
    # REGEXES, and an unescaped "." matches any character. Invoked as `--solve ./solve`, the
    # pattern "./solve" matched "p/solve" inside "/tmp/solve_selftest_XXXX", rewriting it to
    # "/tm<SOLVE>_selftest_XXXX" -- which the <SELFTEST_TMP> rule below then could not match, so
    # the RANDOM SUFFIX survived into the golden. a0_build.txt therefore baked in one run's temp
    # suffix and TR12_BUILD could never pass twice: it passed only in the run that generated it.
    # Measured 2026-09-09: golden held YPd1rQ, the next run produced zJwQx7.
    _rq() { printf '%s' "$1" | sed -e 's#[][\.*^$/&#]#\\&#g'; }
    # 🔴 A NEWLINE IN A PATH IS NOT ESCAPABLE HERE (RCQ01 F4, second half). _rq escapes regex
    # metacharacters; it cannot escape a newline, which TERMINATES the sed s-command. Measured
    # 2026-09-09: a SOLVE path containing a newline makes this chain print
    # "sed: -e expression #2, char 10: unterminated `s' command" and return 1 -- and before the
    # status check above, the caller took the empty result and, under --mint-missing, minted an
    # EMPTY golden from it. Refuse the input rather than normalise it wrongly; a path like this is
    # a mistake in every case we care about, and silently producing a blank artifact is worse.
    # NB: NOT $(printf '\n') -- command substitution strips trailing newlines, so that pattern is
    # `**` and matches every path. It did, and the guard refused a perfectly ordinary run.
    case "$FDIR$GDIR$TDIR$ARTDIR$OUTDIR$SOLVE$WORK$REPO_ROOT" in
      *$'\n'*)
        echo "TR12_REPRO=ERROR" >&2
        echo "ERROR: a path (FDIR/GDIR/TDIR/ARTDIR/OUTDIR/SOLVE/WORK/REPO_ROOT) contains a newline;" >&2
        echo "       the output normaliser cannot escape one, and would emit an empty block." >&2
        exit 2 ;;
    esac
    # ...and a dir is replaced only as a WHOLE path token (F04-020#8): not inside a longer name or a
    # digest. Each rule is applied twice because a boundary character consumed by one match cannot
    # open the next (`D D`).
    _rb(){ printf '\\(^\\|[^A-Za-z0-9._/-]\\)%s\\([^A-Za-z0-9._-]\\|$\\)' "$(_rq "$1")"; }
    [ -n "$FDIR" ] && s+=( -e "s#$(_rb "$FDIR")#\1<FDIR>\2#g" -e "s#$(_rb "$FDIR")#\1<FDIR>\2#g" )
    [ -n "$GDIR" ] && s+=( -e "s#$(_rb "$GDIR")#\1<GDIR>\2#g" -e "s#$(_rb "$GDIR")#\1<GDIR>\2#g" )
    [ -n "$TDIR" ] && s+=( -e "s#$(_rb "$TDIR")#\1<TDIR>\2#g" -e "s#$(_rb "$TDIR")#\1<TDIR>\2#g" )
    [ -n "$ARTDIR" ] && s+=( -e "s#$(_rq "$ARTDIR")#<ART>#g" )
    [ -n "$OUTDIR" ] && s+=( -e "s#$(_rq "$OUTDIR")#<OUT>#g" )
    [ -n "$SOLVE" ] && s+=( -e "s#$(_rq "$SOLVE")#<SOLVE>#g" )
    [ -n "$WORK" ] && s+=( -e "s#$(_rq "$WORK")#<WORK>#g" )
    [ -n "$REPO_ROOT" ] && s+=( -e "s#$(_rq "$REPO_ROOT")#<REPO>#g" )
    sed "${s[@]}" -e 's#\(/kc_oocverify_v[12]_n[0-9]*\)_p[0-9]*#\1#g' \
        -e 's#[^[:space:]]*/solve_selftest_[A-Za-z0-9._]*#<SELFTEST_TMP>#g' \
        -e 's#/tmp/[A-Za-z0-9][A-Za-z0-9_.-]*_[A-Za-z0-9]\{6\}#<SELFTEST_TMP>#g' \
        -e 's#"engine_git": "[^"]*"#"engine_git": "<GIT>"#g' \
        -e 's#"engine_source_sha": "[^"]*"#"engine_source_sha": "<SRC>"#g' \
        -e 's#"git_hash": "[^"]*"#"git_hash": "<GIT>"#g' \
        -e 's#source_sha=[0-9A-Za-z._-]*#source_sha=<SRC>#g' \
        -e 's#git=[0-9A-Za-z._-]*#git=<GIT>#g' \
        -e 's#branch=[0-9A-Za-z._/-]*#branch=<BRANCH>#g' \
        -e 's#elapsed=[0-9.]*s#elapsed=<T>s#g' \
        -e 's#build_s=[0-9.]*#build_s=<T>#g' \
        -e 's#peak_rss_mb=[0-9.]*#peak_rss_mb=<RSS>#g' \
        -e 's#wall time [0-9.]*s#wall time <T>s#g' \
        -e 's# in [0-9.]*s# in <T>s#g' \
        -e 's#[0-9.]* us/#<T> us/#g' \
        -e 's#[0-9.]* us each#<T> us each#g' \
        -e 's#rss_peak=[0-9.]*#rss_peak=<RSS>#g' \
        -e 's#[0-9.]* MB/s#<T> MB/s#g' \
        -e 's#([0-9.]* s)#(<T> s)#g'
}

# ================================================================================================
# ROW + TOKEN MACHINERY
# ================================================================================================
declare -A TOKSTATE=()      # token -> PASS | FAIL:... | SKIP:...
declare -A TOKROWS=()       # token -> space separated row ids
declare -A TOKREASON=()     # token -> the long human reason for a skip
declare -a TOKORDER=()
declare -a SKIPPED=()
declare -a FAILED=()
declare -a MINTED=()        # rows whose expected block was WRITTEN by this run (--mint-missing)
NROWS=0; NPASS=0; NFAIL=0; NSKIP=0

# expected_block_for ROWID -> prints the path of the block to diff ROWID against, or nothing.
# One derived case: b_atlas_supplied (an atlas handed in with --atlas) has no block of its own,
# but the committed b_scan block ends in "### atlas" + the whole-shot atlas, and that tail IS the
# expected content -- so at n=9 a supplied atlas is diffed against the golden whole-shot atlas,
# which makes "chunked-merged == whole-shot" a fact this battery checks rather than one the
# supplier asserts. Where neither block exists the caller sees nothing and --mint-missing decides.
expected_block_for(){
    local id="$1" exp="$EXPECTDIR/$1.txt"
    if [ -f "$exp" ]; then printf '%s\n' "$exp"; return; fi
    if [ "$id" = b_atlas_supplied ] && [ -f "$EXPECTDIR/b_scan.txt" ] && grep -qx '### atlas' "$EXPECTDIR/b_scan.txt"; then
        sed -n '/^### atlas$/,$p' "$EXPECTDIR/b_scan.txt" > "$WORK/b_atlas_supplied.expected"
        printf '%s\n' "$WORK/b_atlas_supplied.expected"
    fi
}

tok_record(){   # tok_record TOKEN STATUS ROWID
    local t="$1" st="$2" id="$3"
    if [ -z "${TOKSTATE[$t]+x}" ]; then TOKORDER+=("$t"); TOKSTATE[$t]="$st"; TOKROWS[$t]="$id"
    else
        TOKROWS[$t]="${TOKROWS[$t]} $id"
        # FAIL dominates everything; a SKIPPED leg downgrades a PASS parent to SKIP.
        # 🔴 N3, 2026-09-10: ERROR* joins FAIL* on BOTH sides. A measured-null producer that cannot
        # take its measurement reports ERROR:<why> -- "I cannot tell" -- and that is a failure, not
        # a pass. Before this, an ERROR-valued token was counted in NPASS and could be overwritten
        # by a later leg, i.e. the one verdict that exists to say "do not trust this row" was the
        # one verdict the driver ignored.
        case "${TOKSTATE[$t]}" in
            FAIL*|ERROR*) : ;;
            *)     case "$st" in
                       FAIL*|ERROR*)  TOKSTATE[$t]="$st" ;;
                       SKIP*|PENDING*) case "${TOKSTATE[$t]}" in SKIP*|PENDING*) : ;; *) TOKSTATE[$t]="SKIP:leg-$id-not-run" ;; esac ;;
                       *)             : ;;
                   esac ;;
        esac
    fi
}

ROW_ID=""; RAW=""
row_begin(){ ROW_ID="$1"; RAW="$RAWDIR/$1.txt"; : > "$RAW"; }

row_end(){  # row_end TOKEN RC
    local token="$1" rc="$2"
    local got="$GOTDIR/$ROW_ID.txt" exp="$EXPECTDIR/$ROW_ID.txt" status minted=0
    # 🔴 "WRITTEN" MUST MEAN WRITTEN (RCQ01 F4, CONFIRMED by execution 2026-09-09). norm's status
    # was discarded and mkdir/cp were unchecked, so with cp shadowed to fail both helpers recorded
    # a minted row, incremented NPASS, left NFAIL=0 and returned 0 -- announcing a golden that was
    # never on disk. At n=31 --mint-missing is how new goldens are established.
    norm < "$RAW" > "$got" || status="FAIL:normalize"
    NROWS=$((NROWS+1))
    [ -f "$exp" ] || exp="$(expected_block_for "$ROW_ID")"
    if [ -n "${status:-}" ]; then
        :                                     # normalisation already failed; keep that verdict
    elif [ "$rc" -ne 0 ]; then
        status="FAIL:nonzero-exit($rc)"
    elif [ "$REGEN" -eq 1 ]; then
        # 🔴 MINTED+= added 2026-09-22 (Q-683, Codex KCR1-6). This arm WRITES the expected block and
        # diffs nothing, exactly like the --mint-missing arm below, but it used to leave MINTED
        # empty -- and GOLDSTATE keys on MINTED being empty. So a --regen run reported
        # TR12_REPRO_GOLDEN_STATE=DIFFED having diffed NOTHING, and PASSTOK=PASS rather than
        # PASS:MINTED-<n>. Codex executed it: REGEN=1 GOLDSTATE=DIFFED PASSTOK=PASS. Reusing the
        # existing minted-unverified mechanism rather than inventing a third state keeps consumers
        # failing closed the way tr12_n31_golden_gate.sh's split already taught them to.
        if mkdir -p "$EXPECTDIR" && cp "$got" "$EXPECTDIR/$ROW_ID.txt"; then
            MINTED+=("$ROW_ID"); status="PASS"
        else status="FAIL:mint-write"; fi
    elif [ -z "$exp" ] && [ "$MINT_MISSING" -eq 1 ]; then
        if mkdir -p "$EXPECTDIR" && cp "$got" "$EXPECTDIR/$ROW_ID.txt"; then
            MINTED+=("$ROW_ID"); minted=1; status="PASS"
        else status="FAIL:mint-write"; fi
    elif [ -z "$exp" ]; then
        status="FAIL:no-expected-block"
    elif diff -u "$exp" "$got" > "$DIFFDIR/$ROW_ID.diff" 2>&1; then
        rm -f "$DIFFDIR/$ROW_ID.diff"; status="PASS"
    else
        status="FAIL:output-mismatch"
    fi
    case "$status" in
        PASS) NPASS=$((NPASS+1))
              if [ "$minted" -eq 1 ]; then printf '  [MINT] %-22s %s   (no expected block existed; WRITTEN, not diffed)\n' "$ROW_ID" "$token" | tee -a "$LOG"
              else printf '  [ok  ] %-22s %s\n' "$ROW_ID" "$token" | tee -a "$LOG"; fi ;;
        *)    NFAIL=$((NFAIL+1));  FAILED+=("$ROW_ID  $token  $status")
              printf '  [FAIL] %-22s %-24s %s\n' "$ROW_ID" "$token" "$status" | tee -a "$LOG"
              [ -f "$DIFFDIR/$ROW_ID.diff" ] && head -40 "$DIFFDIR/$ROW_ID.diff" | tee -a "$LOG" ;;
    esac
    tok_record "$token" "$status" "$ROW_ID"
    ROW_ID=""
}

row_end_val(){ # row_end_val TOKEN RC VALUE
    # Same golden-diff as row_end, but records VALUE instead of "PASS" when the row reproduces.
    #
    # 🔴 WHY THIS EXISTS. QUERY_INVENTORY.md specifies TR12_EW1_NULL=<verdict>, where the verdict
    # is an OUTCOME NAME, not PASS/FAIL -- the whole point of a calibrated null is that its result
    # is data. Before this helper the only way to record a data-valued token was row_skip, i.e. by
    # declaring the row NOT RUN. A harness that can only say PASS about a row that executed cannot
    # express a measured verdict, so it would have had to be smuggled into prose or a second token.
    # The golden diff still guards correctness: the full band -- percentiles, anchor, position --
    # is in the row output and is compared byte-for-byte.
    local token="$1" rc="$2" value="$3"
    local got="$GOTDIR/$ROW_ID.txt" exp="$EXPECTDIR/$ROW_ID.txt" status
    norm < "$RAW" > "$got" || status="FAIL:normalize"      # RCQ01 F4, see row_end above
    NROWS=$((NROWS+1))
    if [ -n "${status:-}" ]; then
        :
    elif [ "$rc" -ne 0 ]; then
        status="FAIL:nonzero-exit($rc)"
    elif [ -z "$value" ]; then
        status="FAIL:no-verdict-extracted"
    elif [ "$REGEN" -eq 1 ]; then
        # MINTED+= added 2026-09-22 (Q-683, Codex KCR1-6) -- the row_end_val twin of the arm above.
        # Fixing one arm and not its sibling is the propagation failure this corpus keeps recording.
        if mkdir -p "$EXPECTDIR" && cp "$got" "$exp"; then
            MINTED+=("$ROW_ID"); status="$value"
        else status="FAIL:mint-write"; fi
    elif [ ! -f "$exp" ] && [ "$MINT_MISSING" -eq 1 ]; then
        if mkdir -p "$EXPECTDIR" && cp "$got" "$exp"; then
            MINTED+=("$ROW_ID"); status="$value"
            printf '  [MINT] %-22s %s   (no expected block existed; WRITTEN, not diffed)\n' "$ROW_ID" "$token" | tee -a "$LOG"
        else status="FAIL:mint-write"; fi
    elif [ ! -f "$exp" ]; then
        status="FAIL:no-expected-block"
    elif diff -u "$exp" "$got" > "$DIFFDIR/$ROW_ID.diff" 2>&1; then
        rm -f "$DIFFDIR/$ROW_ID.diff"; status="$value"
    else
        status="FAIL:output-mismatch"
    fi
    case "$status" in
        FAIL*|ERROR*) NFAIL=$((NFAIL+1));  FAILED+=("$ROW_ID  $token  $status")
               printf '  [FAIL] %-22s %-24s %s\n' "$ROW_ID" "$token" "$status" | tee -a "$LOG"
               [ -f "$DIFFDIR/$ROW_ID.diff" ] && head -40 "$DIFFDIR/$ROW_ID.diff" | tee -a "$LOG" ;;
        *)     NPASS=$((NPASS+1));  printf '  [ok  ] %-22s %-24s %s\n' "$ROW_ID" "$token" "$status" | tee -a "$LOG" ;;
    esac
    tok_record "$token" "$status" "$ROW_ID"
    ROW_ID=""
}

row_skip(){ # row_skip ROWID TOKEN VALUE REASON
    # VALUE is the SHORT machine verdict — "SKIP:<code>" or "PENDING:<flag>" — so that
    #   grep -qx 'TR12_Q4B=PENDING:sat-c3min-driver'
    # works. REASON is the long human sentence; it goes to the skip report and to a separate
    # <TOKEN>_REASON line, never into the value.
    local id="$1" token="$2" value="$3" reason="$4"
    NROWS=$((NROWS+1)); NSKIP=$((NSKIP+1))
    SKIPPED+=("$id|$token|$value|$reason")
    TOKREASON[$token]="$reason"
    printf '  [SKIP] %-22s %-24s %-34s %s\n' "$id" "$token" "$value" "$reason" | tee -a "$LOG"
    tok_record "$token" "$value" "$id"
}

group(){ say ""; say "=== $* ==="; }

# convenience: run a solve subcommand into $RAW, return its rc
S(){ "$SOLVE" "$@" >>"$RAW" 2>&1; }

# ratio9 NUM DEN -> NUM/DEN as a 9-place decimal, ROUNDED HALF-UP, in exact integer arithmetic.
#
# 🔴 Q-316 item (3), fixed 2026-09-04. `bc` TRUNCATES at `scale`; it does not round. `scale=9;
# 2720/26112` yields 0.104166666 where the correct 9-place value is 0.104166667, and the wrong
# digit was COMMITTED into scripts/tr12_expected/n9/c_q6.txt -- i.e. into the fixture set that
# gates this whole battery, so the battery was enforcing the defect rather than catching it.
# Q-316 named the two c_q6 cells; the same expression at the V5 site had put EIGHT more into
# c_v5.txt, which nothing had looked at. Ten wrong last digits in the published fixtures.
#
# WHY THE ARITHMETIC IS WHAT IT IS. These numerators are 192-bit at full-31, so awk's `%.9f`
# (a double) is not an option -- that trades a truncation for a silent precision loss at scale.
# bc stays, but the rounding is done in INTEGERS before any fractional division:
#     floor(n/d * 1e9 + 1/2)  ==  (2*n*1e9 + d) / (2*d)     with bc's scale=0 integer division
# exact for every magnitude bc can hold, and half-up by construction.
# A zero numerator still prints a bare `0`, which is the shape the fixtures already carry.
ratio9(){  # ratio9 NUM DEN
    local n="$1" d="$2" r
    [ -n "$n" ] && [ -n "$d" ] || { printf 'NA'; return; }
    [ "$(echo "$d == 0" | bc 2>/dev/null)" = 1 ] && { printf 'NA'; return; }
    r=$(echo "(2*$n*1000000000 + $d) / (2*$d)" | bc) || { printf 'NA'; return; }
    echo "scale=9; $r/1000000000" | bc | sed 's/^\./0./'
}

# ================================================================================================
# N3 — THE TWO MEASURED NULLS.  Q1c's conditioning interval, and Q10a's KW-orbit-rank leg.
# ================================================================================================
# WHY THEY EXIST. Both were carried as HAND-WRITTEN claims: `row_skip a0_q1c TR12_Q1C
# "SKIP:merged-into-Q4AC"` and, in c_q10a's own header, the literal sentence "(iv) KW-orbit-rank:
# DROPPED (no commanded source; 0 under KW-derived labels)". Neither had been checked by anything.
# "SKIP" says WE DID NOT RUN IT and a prose "DROPPED" says nothing a reader can grep, but the real
# state in both cases is WE COMPUTED IT AND THE ANSWER IS NOTHING -- the opposite epistemic
# position, and the one worth publishing. A hand-typed `EMPTY` would be the same defect wearing a
# better word, so each null gets a producer that can FAIL, and both are red-tested in both
# directions by scripts/n3_measured_nulls_gate.sh.
#
# COST. Neither runs the engine. They read artifacts this battery has ALREADY written:
#   a2_q1  --kc-o3-cert  ->  $ARTDIR/q1_rank.json
#   a2_q3  --kc-o3-rank  ->  $ARTDIR/q3_profile.txt
# Marginal cost at n=31 is zero, which is why they ride the pass that is already budgeted.
#
# VERDICT PROTOCOL. Each writes whole-line KEY=value verdicts to a file, matched with `grep -qx`;
# neither signals through exit status or output shape. Values are:
#   TR12_Q1C          EMPTY:interval-degenerate-at-n31 | NONEMPTY:interval-cardinality-<c> | ERROR:<why>
#   TR12_Q10A_KWRANK  EMPTY:class-rank-uncomputable-under-kw-labels | NONVACUOUS:<why>
#                     | COMPUTABLE:<why> | ERROR:<why>
# ERROR is a first-class outcome: "I cannot tell" is honest and EMPTY is not, so a measurement
# that cannot be taken says so. `tok_record`/`row_end_val` count an ERROR* token as a FAILURE.
#
# >>> N3-PRODUCERS-BEGIN  (scripts/n3_measured_nulls_gate.sh extracts everything between these two
#     anchor lines verbatim and sources it; do not reformat the anchors.)

# _n3_json_str FILE KEY -> the value of a JSON string field, or empty. Top-level scalars only.
# JSON allows whitespace around the colon (Codex, gpt-6-astra, F05-019#6); the readers do too.
_n3_json_str(){ sed -n 's/^[[:space:]]*"'"$2"'"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$1" | head -1; }
# _n3_json_num FILE KEY -> the value of a JSON bare-number field, or empty.
_n3_json_num(){ sed -n 's/^[[:space:]]*"'"$2"'"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\),*[[:space:]]*$/\1/p' "$1" | head -1; }
# _n3_is_dec S -> true iff S is a non-empty run of decimal digits (192-bit safe: never arithmetic).
_n3_is_dec(){ case "${1:-}" in ''|*[!0-9]*) return 1 ;; *) return 0 ;; esac; }

# q1c_interval_measure CERT_JSON O3RANK_TXT VERDICT_FILE
#
# Measures the CARDINALITY of Q1c's conditioning interval [0, rank_O3(anchor)) -- the set Q1c
# draws its M samples from. That cardinality IS rank_O3(anchor), because O3 is a bijection onto
# [0, N); so the interval is empty exactly when the anchor is the O3-least object in the universe.
# At n=31 the anchor is King Wen and the O3 labels ARE King Wen's own pair table (QUERY_INVENTORY
# 9.1), which forces rank 0 -- but that is the argument, not the measurement, and this row exists
# so the battery does not have to take the argument's word for it.
#
# THREE WITNESSES, because one source that agrees with itself proves nothing:
#   A  rank3 from --kc-o3-cert's certificate JSON
#   B  rank3 from --kc-o3-rank's transcript (a different subcommand, a different code path)
#   C  the certificate's own neighbour bracket: rank 0 has NO predecessor (neighbor_prev_rank
#      NONE); rank r>0 must have exactly r-1. A rank that claims 0 while naming a predecessor is
#      a defect, and this is the leg that catches it.
# Any disagreement, any missing input, any rank outside [0, N) -> ERROR. Never EMPTY.
q1c_interval_measure(){   # CERT_JSON  O3RANK_TXT  VERDICT_FILE
    local cert="$1" o3txt="$2" vf="$3" ra rb prev ntot exp
    _n3_q1c_err(){ printf 'q1c_error\t%s\n' "$1"
                   printf 'Q1C_CARD\tNA\nq1c_verdict\tERROR\n'
                   printf 'TR12_Q1C=ERROR:%s\n' "$2" > "$vf"; }
    : > "$vf"
    echo "# Q1(c) — the conditioning interval [0, rank_O3(anchor)) is MEASURED, not assumed."
    echo "# Sources: A = --kc-o3-cert JSON (row a2_q1); B = --kc-o3-rank transcript (row a2_q3);"
    echo "# C = the certificate's own predecessor witness. Disagreement is an ERROR, never an EMPTY."
    [ -s "$cert" ]  || { _n3_q1c_err "no --kc-o3-cert certificate to read" "cert-absent";  return 0; }
    [ -s "$o3txt" ] || { _n3_q1c_err "no --kc-o3-rank transcript to read"  "o3rank-absent"; return 0; }
    ra=$(_n3_json_str "$cert" rank3)
    rb=$(awk -F'\t' '$1=="rank3"{print $2; exit}' "$o3txt")
    prev=$(_n3_json_str "$cert" neighbor_prev_rank)
    ntot=$(_n3_json_str "$cert" N_total)
    _n3_is_dec "$ra" || { _n3_q1c_err "source A has no decimal rank3 (got '${ra:-}')" "cert-rank-unparsed"; return 0; }
    _n3_is_dec "$rb" || { _n3_q1c_err "source B has no decimal rank3 (got '${rb:-}')" "o3rank-unparsed"; return 0; }
    printf 'q1c_rank_A_kc_o3_cert\t%s\n' "$ra"
    printf 'q1c_rank_B_kc_o3_rank\t%s\n' "$rb"
    if [ "$ra" != "$rb" ]; then
        printf 'q1c_sources_agree\tNO\n'
        _n3_q1c_err "the two engine subcommands disagree about rank_O3(anchor): A=$ra B=$rb" "sources-disagree"; return 0
    fi
    printf 'q1c_sources_agree\tYES\n'
    if [ "$ra" = "0" ]; then exp="NONE"; else exp=$(echo "$ra - 1" | bc 2>/dev/null); fi
    printf 'q1c_predecessor_witness\t%s\t(expected %s)\n' "${prev:-<absent>}" "$exp"
    if [ "${prev:-}" != "$exp" ]; then
        _n3_q1c_err "the bracket contradicts the rank: rank3=$ra but neighbor_prev_rank='${prev:-<absent>}', expected '$exp'" "predecessor-witness-contradicts-rank"; return 0
    fi
    if _n3_is_dec "$ntot"; then
        printf 'q1c_universe_N\t%s\n' "$ntot"
        if [ "$(echo "$ra < $ntot" | bc)" != "1" ]; then
            _n3_q1c_err "rank3=$ra is not inside [0, N=$ntot); a rank outside its own universe is not a rank" "rank-outside-universe"; return 0
        fi
    else
        _n3_q1c_err "the certificate carries no decimal N_total, so [0, N) cannot be bounded" "universe-size-unparsed"; return 0
    fi
    printf 'q1c_interval\t[0, %s)\n' "$ra"
    printf 'Q1C_CARD\t%s\n' "$ra"
    if [ "$ra" = "0" ]; then
        printf 'q1c_verdict\tEMPTY\n'
        printf '# The interval is degenerate: the anchor IS the O3-least object, so there is nothing\n'
        printf '# below it to draw from and P(C3 <= T | rank < rank(anchor)) has no conditioning set.\n'
        printf '# This is a RESULT, not a skip; the estimate that would consume the interval is not run\n'
        printf '# because it has been MEASURED to have no input, not because it was descoped.\n'
        printf 'TR12_Q1C=EMPTY:interval-degenerate-at-n31\n' > "$vf"
    else
        printf 'q1c_verdict\tNONEMPTY\n'
        printf 'TR12_Q1C=NONEMPTY:interval-cardinality-%s\n' "$ra" > "$vf"
    fi
    return 0
}

# q10a_kwrank_measure CERT_JSON VERDICT_FILE
#
# Q10a's KW-orbit-rank leg -- "KW's orbit's rank among the 24-orbits" -- was dropped for TWO
# stated reasons, and until now neither was checked by anything:
#   (1) NOT COMPUTED. The o3-cert says so in its own words (class_rank_note: "class-rank =
#       distinct records preceding, NOT computed") and, more to the point, carries no field that
#       supplies one. Leg 1 asserts the ABSENCE by enumerating the field names that would end it,
#       so the day the engine grows one this row stops saying EMPTY instead of going stale.
#   (2) VACUOUS UNDER KW-DERIVED LABELS. If rank_O3(anchor) = 0 the anchor is the O3-least object
#       in the universe, so its 24-orbit contains the global minimum and no orbit can precede it:
#       the orbit rank is FORCED to 0 by the labelling, whatever a producer would compute. Leg 2
#       measures that forcing (rank3, class_first_rank3 and orient_idx all 0, and no predecessor)
#       rather than asserting it -- and at n<31, where the labels are not anchor-derived, it
#       measures that the forcing does NOT hold and refuses to call the quantity vacuous.
# EMPTY needs BOTH. Leg 1 alone would be "no one has computed it"; leg 2 alone would be "it is 0".
q10a_kwrank_measure(){    # CERT_JSON  VERDICT_FILE
    local cert="$1" vf="$2" note keys k hit r c o prev sum
    local forbidden="class_rank orbit_rank orbit_index orbit_rank3 class_rank3 kw_orbit_rank record_rank"
    _n3_q10a_err(){ printf 'q10a_error\t%s\n' "$1"; printf 'q10a_verdict\tERROR\n'
                    printf 'TR12_Q10A_KWRANK=ERROR:%s\n' "$2" > "$vf"; }
    : > "$vf"
    echo "# Q10(a) KW-orbit-rank — the DROPPED leg, MEASURED. Two reasons were asserted in prose"
    echo "# (no commanded source; 0 under KW-derived labels); both are checked here, and EMPTY needs both."
    [ -s "$cert" ] || { _n3_q10a_err "no --kc-o3-cert certificate to read" "cert-absent"; return 0; }

    # ---- leg 1: the instrument does not supply a class/orbit rank ------------------------------
    note=$(_n3_json_str "$cert" class_rank_note)
    keys=$(grep -o '^[[:space:]]*"[A-Za-z0-9_]*"[[:space:]]*:' "$cert"); [ $? -le 1 ] || { _n3_q10a_err "the certificate $cert could not be read (grep failed), so no key list exists" "cert-unreadable"; return 0; }; keys=$(sed 's/^[[:space:]]*"//; s/".*//' <<<"$keys" | sort -u)   # FV2 D1292 (Codex F05-019#5)
    hit=""
    for k in $forbidden; do grep -qx "$k" <<<"$keys" && hit="$hit $k"; done
    printf 'q10a_class_rank_note\t%s\n' "$(case "$note" in *"NOT computed"*) echo "present, says NOT computed" ;; "") echo "ABSENT" ;; *) echo "present, does NOT say NOT computed" ;; esac)"
    printf 'q10a_rank_fields_searched\t%s\n' "$forbidden"
    printf 'q10a_rank_fields_present\t%s\n' "$(printf '%s' "${hit:-NONE}" | sed 's/^ //')"
    if [ -n "$hit" ]; then
        printf 'q10a_verdict\tCOMPUTABLE\n'
        printf '# The certificate now supplies a class/orbit rank, so "not computed" is no longer true\n'
        printf '# and this leg must be RE-SPECIFIED rather than reported as an empty result.\n'
        printf 'TR12_Q10A_KWRANK=COMPUTABLE:cert-supplies%s\n' "$(printf '%s' "$hit" | tr ' ' '-')" > "$vf"
        return 0
    fi
    case "$note" in
        *"NOT computed"*) : ;;
        "") _n3_q10a_err "the certificate carries no class_rank_note, so its own statement about class-rank cannot be read" "class-rank-note-absent"; return 0 ;;
        *)  _n3_q10a_err "class_rank_note no longer says 'NOT computed' (reads: $note)" "class-rank-note-changed"; return 0 ;;
    esac

    # ---- leg 2: the rank is FORCED to 0 by the labelling ---------------------------------------
    r=$(_n3_json_str "$cert" rank3); c=$(_n3_json_str "$cert" class_first_rank3)
    o=$(_n3_json_num "$cert" orient_idx); prev=$(_n3_json_str "$cert" neighbor_prev_rank)
    _n3_is_dec "$r" || { _n3_q10a_err "no decimal rank3 in the certificate (got '${r:-}')" "rank3-unparsed"; return 0; }
    _n3_is_dec "$c" || { _n3_q10a_err "no decimal class_first_rank3 in the certificate (got '${c:-}')" "class-first-rank3-unparsed"; return 0; }
    _n3_is_dec "$o" || { _n3_q10a_err "no decimal orient_idx in the certificate (got '${o:-}')" "orient-idx-unparsed"; return 0; }
    printf 'q10a_rank3\t%s\nq10a_class_first_rank3\t%s\nq10a_orient_idx\t%s\n' "$r" "$c" "$o"
    sum=$(echo "$c + $o" | bc 2>/dev/null)
    if [ "$sum" != "$r" ]; then
        printf 'q10a_decomposition\tBROKEN\n'
        _n3_q10a_err "rank3 != class_first_rank3 + orient_idx ($r != $c + $o); the certificate is internally inconsistent and nothing may be concluded from it" "cert-decomposition-broken"; return 0
    fi
    printf 'q10a_decomposition\tOK\t(rank3 == class_first_rank3 + orient_idx)\n'
    printf 'q10a_neighbor_prev_rank\t%s\n' "${prev:-<absent>}"
    if [ "$r" = "0" ]; then
        if [ "$c" != "0" ] || [ "$o" != "0" ] || [ "${prev:-}" != "NONE" ]; then
            _n3_q10a_err "rank3 is 0 but the certificate does not agree it is the least object (class_first_rank3=$c orient_idx=$o neighbor_prev_rank='${prev:-<absent>}')" "least-object-witnesses-disagree"; return 0
        fi
        printf 'q10a_forced_zero_under_kw_labels\tYES\n'
        printf '# The anchor is the O3-least object, so its 24-orbit contains the global minimum and no\n'
        printf '# orbit precedes it: the orbit rank is 0 by construction of the labels, and a producer\n'
        printf '# for it could only recover the same 0. The quantity is not missing; it is vacuous.\n'
        printf 'TR12_Q10A_KWRANK=EMPTY:class-rank-uncomputable-under-kw-labels\n' > "$vf"
    else
        printf 'q10a_forced_zero_under_kw_labels\tNO\n'
        printf '# The anchor is NOT the O3-least object here, so the labelling does not force the orbit\n'
        printf '# rank to 0 and the quantity is a real unanswered question, not an empty one. Refusing\n'
        printf '# to call it vacuous is the whole point of measuring instead of asserting.\n'
        printf 'TR12_Q10A_KWRANK=NONVACUOUS:anchor-is-not-the-o3-least-object\n' > "$vf"
    fi
    return 0
}
# <<< N3-PRODUCERS-END

# ================================================================================================
# RUN HEADER
# ================================================================================================
say "TR-12 REPRODUCTION BATTERY  (TR12_QUERY_PROGRAM §R step 6 / §8 item 13)"
say "  universe        n=$N_PAIRS   N=$N_TOTAL   N mod 24 = $N_MOD24   N/24 = $N_DIV24"
say "  fdir            $FDIR"
say "  gdir            $GDIR"
say "  tdir            ${TDIR:-<none>}"
say "  solve           $SOLVE"; TR12_HDR_SRC=$( [ -f "$REPO_ROOT/solve.c" ] && sha256sum "$REPO_ROOT/solve.c" | cut -c1-64 ); TR12_HDR_EMBED=no; [ -n "$TR12_HDR_SRC" ] && grep -a -F -q -e "$TR12_HDR_SRC" "$SOLVE" 2>/dev/null && TR12_HDR_EMBED=yes; say "  solve sha256    $(sha256sum "$SOLVE" 2>/dev/null | cut -c1-64)"; say "  solve.c sha256  ${TR12_HDR_SRC:-<no solve.c at $REPO_ROOT>}   (binary embeds it: $TR12_HDR_EMBED)"; say "  git             $(git -C "$REPO_ROOT" rev-parse HEAD 2>/dev/null || echo unknown)   (modified tracked files: $(git -C "$REPO_ROOT" status --porcelain --untracked-files=no 2>/dev/null | wc -l))"  # Q-320 item (5), 2026-10-01: norm() strips git=/source_sha=/engine_git/engine_source_sha as "recorded separately in the run header", which recorded only the binary PATH while --solve accepts any binary; the header now records the binary sha256, the solve.c sha256 and whether the binary embeds it, and the git identity. Log only: no golden or verdict line moves. One line, so no line cited elsewhere in this file moves.
say "  expected blocks $EXPECTDIR$( [ "$REGEN" -eq 1 ] && echo '   (REGEN — writing, not diffing)')"
say "  artifacts       $OUTDIR"
say "  knobs           C3MAX=$C3MAX SEED=$SEED Q8_K=$Q8K Q4AC_M=$Q4ACM Q1C_M=$Q1CM V3_K=$V3K"
say ""
if [ "$N_MOD24" != "0" ]; then
    say "  🔴 N mod 24 = $N_MOD24, not 0 — the divisibility invariant (paper-proved free order-48 action on sequences; Lean covers the record level) is violated."
    say "     Refusing to run a battery whose universe is already known to be wrong."
    printf 'TR12_REPRO=FAIL\n' | tee -a "$VERD" >/dev/null
    say "TR12_REPRO=FAIL"; exit 1
fi
if [ "$MINT_MISSING" -eq 1 ]; then
    mkdir -p "$EXPECTDIR"
    say "  --mint-missing: $(ls "$EXPECTDIR"/*.txt 2>/dev/null | grep -vc '/_' ) expected block(s) present will be DIFFED; every other row is MINTED and reported in TR12_REPRO_MINTED"
fi
[ -n "$ATLAS_IN" ] && say "  --atlas: Group B will NOT scan; $ATLAS_IN is validated and Group C runs against it"
if [ "$REGEN" -eq 0 ] && [ ! -d "$EXPECTDIR" ]; then
    say "  🔴 No expected-block directory for n=$N_PAIRS at:"
    say "         $EXPECTDIR"
    say "     A battery with nothing to diff against cannot pass. Mint the blocks with --regen"
    say "     (and review them before they are committed), or point --expect at the right set."
    printf 'TR12_REPRO=FAIL\n' >> "$VERD"
    printf 'TR12_REPRO_REASON=no-expected-block-set-for-n%s\n' "$N_PAIRS" >> "$VERD"
    say ""; say "TR12_REPRO=FAIL"; exit 1
fi

# ================================================================================================
# GROUP A0 — PRE-SCAN, NO LADDER.  Bank everything free first.  (QUERY_INVENTORY §5 Group A0)
# ================================================================================================
group "GROUP A0 — no ladder, \$0"

# ---- A0.0  the build anchor: --selftest must still produce the canonical enumeration sha ------
row_begin a0_build
( "$SOLVE" --selftest ) >>"$RAW" 2>&1; rc=$?
{ printf 'SELFTEST_EXPECTED_EQ_ACTUAL='
  e=$(sed -n 's/.*Expected sha256: *\([0-9a-f]*\).*/\1/p' "$RAW" | head -1)
  a=$(sed -n 's/.*Actual sha256: *\([0-9a-f]*\).*/\1/p'   "$RAW" | head -1)
  if [ -n "$e" ] && [ "$e" = "$a" ]; then echo YES; else echo NO; fi
} >>"$RAW"
# 🔴 Q-483 (2026-09-11). The line above was PRINTED AND ASSERTED NOTHING. The enumeration sha
# itself IS carried by rc -- solve.c returns 40 when --selftest mismatches -- but this DERIVED
# line is not: if either sed matched nothing (a renamed banner, a truncated transcript, a binary
# that prints neither line) the row published `SELFTEST_EXPECTED_EQ_ACTUAL=NO` and STILL EXITED 0,
# so the one line a reader would grep for could say NO in a passing battery. Both shas must be
# present, 64 hex, and equal. `e` and `a` are already set by the group above, which runs in this
# shell, so nothing is re-parsed. Success output is UNCHANGED -- only a failure prints -- so
# scripts/tr12_expected/n9/a0_build.txt does not move.
if [ "${#e}" -ne 64 ] || [ "${#a}" -ne 64 ] || [ "$e" != "$a" ]; then
    printf 'BUILD_FAIL\t--selftest sha lines: expected=%s actual=%s -- SELFTEST_EXPECTED_EQ_ACTUAL is DERIVED from both, and an absent line publishes NO at rc 0\n' \
        "${e:-<absent>}" "${a:-<absent>}" >>"$RAW"
    [ "$rc" -ne 0 ] || rc=1
fi
row_end TR12_BUILD $rc

# ---- A0.1  every free brute-force gate.  Exit status is the contract (VERIFY.md);  the four
#            newest gates also emit a KEY=value token, which is matched with grep -qx. ---------
row_begin a0_gates
(
  fails=0
  for g in --check-arrangement-selftest --kc-selftest --kc-o3-selftest --kc-g-selftest \
           --kc-t-selftest --kc-cert-selftest --kc-ladder-selftest --kc-ar2-selftest \
           --kc-oracle-selftest --kc-scan-selftest --f1c5-gzip-selftest; do
      if "$SOLVE" "$g" >/dev/null 2>&1; then echo "GATE $g rc=0"; else echo "GATE $g rc=NONZERO"; fails=1; fi
  done
  # gates that carry a real verdict token — decided by grep -qx on the token, not by output shape
  for pair in "--kc-enum-desc-selftest:KC_ENUM_DESC_SELFTEST=PASS" \
              "--kc-profile-selftest:KC_PROFILE_SELFTEST=PASS" \
              "--kc-layers-selftest:KC_LAYERS_SELFTEST=PASS" \
              "--kc-extremal-selftest:KC_EXTREMAL_SELFTEST=PASS"; do
      g="${pair%%:*}"; want="${pair#*:}"
      out=$("$SOLVE" "$g" 2>&1); grc=$?
      if [ "$grc" -eq 0 ] && grep -qx "$want" <<<"$out"; then
          echo "GATE $g rc=0 token=$want"
      else
          echo "GATE $g rc=$grc token=MISSING($want)"; fails=1
      fi
  done
  exit $fails
) >>"$RAW" 2>&1; rc=$?
row_end TR12_GATES $rc

# ---- A0.x  the OUT-OF-CORE reader, which is the ONLY read path at n=31 ------------------------
# 🔴 Q-492. `KC_MEM_MAX_PAIRS` is 22 (solve.c:19918) and `kc_resolve_pairs` sends anything larger
# down the out-of-core loader -- a DIFFERENT loader, a v2 zlib-blocked layer format and an LRU block cache.
# So EVERY `--kc-*` query at n=31 reads through code that no n<=13 execution touches: measured, the
# n=9 `--kc-build` writes `F1C5LAY1` magic, so the in-memory path is taken and the OOC reader is
# never entered. The battery had no row for it and `--kc-ooc` appears nowhere in scripts/.
#
# A VERIFIER FOR IT ALREADY EXISTED AND NOTHING RAN IT. `--kc-oocverify` cross-checks the OOC
# reader against the in-memory reader on the same universe -- rank order, seeded sampling and an
# enumeration prefix -- and passes in 0.1 s. Repo-wide it had THREE mentions and ZERO invokers,
# all three in documentation.
# ⚠ AND THE DOCUMENTED WAY TO RUN IT DOES NOT WORK, which is likely why: with its default cache it
# exits 71, and `--kc-cache-mb 64` is SILENTLY IGNORED by this subcommand (measured: rc 71 both
# ways). Only the environment variable takes effect. Anyone who tried it would have concluded the
# gate was broken rather than that the flag was.
#
# SCOPE, so this is not read as more than it is: it proves the OOC reader AGREES WITH the in-memory
# reader on a universe where both exist. It cannot be run at n=31, because at n=31 there is no
# in-memory reference to compare against -- that is the whole reason the OOC path is taken. This is
# the strongest available evidence for the n=31 read path, and it is not proof of it.
# ⚠ TWO LINES OF THIS OUTPUT ARE NON-DETERMINISTIC and are normalised below, or the row could
# NEVER match its golden -- the mirror image of the "can only ever fail" class, and caught here by
# the reproduction gate on the very first run after minting. Measured across two identical runs,
# exactly two fields move: the per-roundtrip microseconds and `rss_peak`. The counters that carry
# the actual information -- `hits`, `misses`, `read` and every PASS leg -- are deterministic and
# are NOT touched, so the row still fails if the OOC reader disagrees with the in-memory one.
# ⚠ TWO FIELDS OF THIS OUTPUT MOVE BETWEEN IDENTICAL RUNS -- the per-roundtrip microseconds and
# `rss_peak` -- so without normalisation this row could NEVER match its golden, the mirror image of
# the "can only ever fail" class. Both are now handled by the CENTRAL scrubber above rather than by
# a sed here, because this file documents that scrubber as THE normalisation mechanism and a second
# row-local one is how the two drift apart.
# 🔴 THE SCRUBBER ALREADY HAD BOTH QUANTITIES UNDER DIFFERENT SPELLINGS: `peak_rss_mb=` against the
# engine's `rss_peak=`, and `us/` against the engine's `us each`. Two near-misses on the same two
# facts, which is why a row could still be non-deterministic in a file that has scrubbed timings
# for months. Adding the spellings is the fix; noticing that a rule set can be near-miss-complete
# is the lesson.
# 🔴 KCP3 F1 (2026-09-11): this row ran UNCONDITIONALLY, and kc_resolve_pairs refuses npairs==31 (rc 2):
# --kc-oocverify builds an in-memory reference ladder, capped at KC_MEM_MAX_PAIRS=22. At n=31 that was
# FAIL:nonzero-exit(2) -> TR12_REPRO=FAIL -> the driver's pre-scan stop-gate refuses to scan, AFTER the
# pre-scan battery has run its hours of point rows. Q-492 wrote "It CANNOT run at n=31" and shipped the
# row unguarded. A SKIP is the honest token: there is no n=31 reference to verify against.
if [ "$N_PAIRS" -le 22 ]; then
    row_begin a0_oocverify
    ( SOLVE_KC_CACHE_MB="${SOLVE_KC_CACHE_MB:-64}" "$SOLVE" --kc-oocverify "$N_PAIRS" ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_OOCVERIFY $rc
else
    row_skip a0_oocverify TR12_OOCVERIFY "SKIP:no-in-memory-reference-above-n22" \
      "--kc-oocverify needs an in-memory reference ladder, which kc_resolve_pairs refuses above KC_MEM_MAX_PAIRS=22 (rc 2); the n=31 OOC read path is attested by H-1 parity (n=12/13) and KCP3 F7 (v2 format, n=9)"
fi

# ---- A0.2  XA(iii): the t-unit accounting-convention pin.  No atlas number ships before it. ---
row_begin a0_xa_iii
( "$SOLVE" --kc-t-cert "$ARTDIR/xa_node_convention.json" && cat "$ARTDIR/xa_node_convention.json" ) >>"$RAW" 2>&1; rc=$?
row_end TR12_XA_III $rc

# ---- A0.3  Q7 leg 1: King Wen through the independent first-principles checker (no ladder) ----
row_begin a0_q7_kw
( "$SOLVE" --check-arrangement KW --cert-out "$ARTDIR/q7_kw.json" && cat "$ARTDIR/q7_kw.json" ) >>"$RAW" 2>&1; rc=$?
row_end TR12_Q7_KW $rc

# ---- A0.3b Q7 leg 2: the three historical arrangements.  Their hexagram lists live in the
#            repo's existing solve.py; there is no --check-arrangement name lookup, so this is
#            a python3 call (QUERY_INVENTORY §2 row Q7).  It was the ONLY one until the Q5
#            two-language re-check landed in row a1_q5, 2026-09-10. ---------------------------
_PYS_Q7H=$(py_import_state solve); if command -v python3 >/dev/null 2>&1 && [ -f "$REPO_ROOT/solve.py" ] \
   && [ "$_PYS_Q7H" = PRESENT ]; then   # FV2 D1295 (Codex F05-002#1): probed ONCE (on the `if` line above); the elif reads the same answer
    row_begin a0_q7_hist
    (
      hrc=0
      for fn in _r7_mawangdui _r7_fuxi _r7_jingfang; do
          A=$(cd "$REPO_ROOT" && PYTHONPATH="$REPO_ROOT" python3 -c \
              "import solve;print(','.join(map(str,solve.$fn())))" 2>/dev/null)
          if [ -z "$A" ]; then echo "ARRANGEMENT $fn UNAVAILABLE"; hrc=1; continue; fi
          echo "### $fn"
          "$SOLVE" --check-arrangement "$A" --cert-out "$ARTDIR/q7_${fn#_r7_}.json" > "$WORK/q7_hist.out" 2>&1
          crc=$?
          cat "$WORK/q7_hist.out"
          # a historical arrangement is EXPECTED to be OUT; the row diffs the verdict either way,
          # so a non-zero exit here is information, not a failure — record it and continue.
          echo "### $fn checker_rc=$crc"
          # 🔴 F-5 D11 (2026-09-08): until this date the row had NO in-row check -- at n=9 the golden
          # diff caught a wrong verdict, at n=31 (no golden) a checker printing IN, or nothing at
          # all, still ended in TR12_Q7_HIST=PASS. TR-12 §Q7 PUBLISHES that the three historical
          # arrangements are OUT of SUPER (they fail C1 at slot 0; 64-hexagram objects, n-independent),
          # so that is what the row asserts. Success output is unchanged; only a failure prints.
          if ! grep -q 'verdict SUPER (C1&C2&C4&C5):     OUT' "$WORK/q7_hist.out"; then
              echo "Q7_HIST_FAIL	$fn: no 'verdict SUPER ... OUT' line (checker rc=$crc) -- either the checker did not run or a historical arrangement is IN SUPER, which contradicts TR-12 §Q7"
              hrc=1
          fi
      done
      exit $hrc
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_Q7_HIST $rc
elif [ -f "$REPO_ROOT/solve.py" ] && [ "$_PYS_Q7H" = BROKEN ]; then row_broken a0_q7_hist TR12_Q7_HIST "import solve"; else   # Q-983
    row_skip a0_q7_hist TR12_Q7_HIST "SKIP:python3-unavailable" \
      "python3+solve.py unavailable — the 3 historical arrangements (_r7_mawangdui/_r7_fuxi/_r7_jingfang) could not be materialised"
fi

# ---- A0.3c Q7 leg 3: the SAT witnesses (TR-1/TR-2's moore-strict / grand-strict).  D5-04 (2026-09-05).
#            TR-12 section Q7 promised "the SAT witnesses are IN C15 ... they get ranks (post-O3) -- the
#            only non-KW named sequences in this report with serial numbers", and QUERY_INVENTORY row Q7
#            commands `python3 sat.py --witness moore-strict|grand-strict` followed by --check-arrangement.
#            This driver never invoked sat.py, so a2_q7_ranks iterated only q7_kw / q7_<historical>.json
#            -- of which only KW is IN -- and at full-31 the "ranks of IN members" leg would have reduced
#            to rank_O3(KW) = 0 while TR12_Q7 read PASS. The witnesses need kissat on PATH
#            (QUERY_INVENTORY section 3.4); and even with it the row is unbuilt, because a solver-chosen
#            witness has no reproducibility contract (which IN sequence kissat returns is build-dependent,
#            so there is no expected block to diff until the witness bytes are pinned). Named skip,
#            aggregated into TR12_Q7 below: the parent can never read PASS without this leg.
#            2026-09-25 (CX-93, Fable): THE WITNESS BYTES ARE PINNED and the row is real. Each witness
#            was produced ONCE with kissat 4.0.4 and committed as reports/evidence/q7_witnesses/<target>.txt
#            (one `SEQ=` line of 64 hexagram values; the README beside it records the kissat version, the
#            exact commands, and the CNF and model sha256s). This row needs NO solver: it verifies the
#            PINNED sequence, so its output is byte-identical with and without kissat on PATH (the
#            Q-714 skip-pin dependence on `command -v kissat` is gone with the skip). Per target:
#              (1) the file exists and carries exactly one SEQ= line of 64 integers (sha256 printed);
#              (2) $SOLVE --check-arrangement -- the independent first-principles C1..C5 checker --
#                  says IN SUPER and IN C15 (C3 <= 776), and its certificate is written to
#                  $ARTDIR/q7_<target>.json, which a2_q7_ranks consumes at n>=31 for the serial number;
#              (3) the sequence is NOT King Wen: compared as a string with the arrangement in the
#                  battery's own q7_kw.json (from leg 1), and by solve.py (positions differing,
#                  pair-slot layout);
#              (4) every literature rule the target enforces re-scores 0 through solve.py's scorers
#                  (sat.target_verdict: Moore-2005 parity + Moore-1989 rhythm for moore-strict, plus
#                  Schulz gender for grand-strict), and Schulz gender is ALSO recounted by verify.py's
#                  independent re-implementation, which must agree with solve.py.
#            WHAT THIS ROW DOES NOT CLAIM: that a solver would return THESE bytes. The pinned sequence
#            is one member of a (possibly large) satisfying set; the live re-solve is row a0_q7_resolve
#            below, opt-in (--q7-resolve), and it never compares bytes. A rule the encoder enforces
#            that solve.py cannot score is impossible by construction (sat.py asserts the scorer set
#            equals FIVE_RULES at import), so a rule silently unchecked here would fail the import.
#            2026-10-09 (CX-321, Fable; Q-431): THE WITNESS PROPERTY CONTRACT, attacked and then
#            completed. (1)-(4) above check that the pinned sequence is SOME member of the target's
#            satisfying set; they did not check the three things the reports CLAIM of this member, and
#            at n = 31 (no golden) nothing else did either: TR-12 section Q7 and LRPT result 6 say
#            C3 = 776 (an equality; the row accepted c3 <= 776), LRPT result 7 says the witness is
#            exactly 3 slot-edits from KW at slots 7, 21, 22 (printed, never asserted), and the rule
#            SET each target enforces was read from sat.target_rules -- the module under test -- so a
#            target that silently dropped a rule would have re-scored fewer rules and still passed.
#            Now, in MODE=pinned: the published rule set per target is written in the row and
#            sat.target_rules must agree; C3 is asserted == 776 from BOTH the C checker's value line
#            and solve.py; the slot-edit locus is asserted == 7,21,22 with the published decomposition
#            (slot 7 flipped; pairs 21/22 swapped, slot 22 flipped) and 6 differing positions; parity,
#            rhythm and gender are re-tallied in a SECOND LANGUAGE (solve.c --r11-verify fields 1..3,
#            parsed, never its exit status) and must agree with solve.py --r11-verify and read 0 on
#            every enforced rule; and two in-row CONTROLS must fire (KW violates the target's rules;
#            KW with slot 1 flipped is OUT of SUPER) -- a control that passes is a dead instrument
#            and fails the row. MODE=resolve (a0_q7_resolve) measures the same quantities but asserts
#            nothing the pinned constant alone owes (C3 value, locus): a solver-returned member of the
#            satisfying set is not the published constant. No solver is needed in either mode; the
#            opt-in re-solve row stays the only place kissat is run. ------------------------------------
Q7WIT_DIR="$REPO_ROOT/reports/evidence/q7_witnesses"
q7wit_props(){ # q7wit_props TARGET SEQ [MODE]  -> property lines via solve.py/sat.py/verify.py; rc 0 iff every checked property holds.
    #   MODE=pinned (default) also asserts the PUBLISHED claims of the pinned constant: the rule set, C3 = 776,
    #   the 3-slot edit locus. MODE=resolve measures and prints those but asserts only membership (CX-321).
    (cd "$REPO_ROOT" && PYTHONPATH="$REPO_ROOT" Q7T="$1" Q7S="$2" Q7M="${3:-pinned}" python3 - <<'PY'
import os, sys
import solve, sat, verify
t = os.environ["Q7T"]; seq = [int(x) for x in os.environ["Q7S"].split(",")]; mode = os.environ["Q7M"]
kw = list(solve._r7_kw())
# CX-321: the witness property contract. The CLAIMS live HERE, in the row, not in the module under test:
# the rule set each target enforces (TR-12 section Q7; SAT_CLI.md), the C3 value (TR-12 section Q7 and
# LITERATURE_RULES_POPULATION_TESTS.md result 6: "C3 = 776", an equality) and the slot-edit locus (result
# 7: an orientation flip at slot 7, pairs 21/22 swapped with slot 22 flipped). sat.target_rules is what
# the ENCODER enforces; if it drifts from the published set the row fails by name rather than re-scoring
# whatever the encoder now says.
CLAIM_RULES = {"moore-strict": {"parity", "rhythm"}, "grand-strict": {"gender", "parity", "rhythm"}}
CLAIM_C3 = 776
CLAIM_SLOTS = [7, 21, 22]
pinned = (mode == "pinned")
rules = sorted(sat.target_rules(t))
v = sat.target_verdict(seq, t)
bad = 0
print("rules_enforced\t%s" % " ".join(rules))
if t not in CLAIM_RULES:
    print("Q7WIT_FAIL\t%s: no published rule set for this target -- the contract covers moore-strict and grand-strict only" % t); bad = 1
elif set(rules) != CLAIM_RULES[t]:
    print("Q7WIT_FAIL\t%s: sat.target_rules enforces {%s} but the published target enforces {%s} -- the rule set moved under the claim"
          % (t, " ".join(rules), " ".join(sorted(CLAIM_RULES[t])))); bad = 1
else:
    print("rules_claimed\t%s\t(the published rule set; sat.target_rules agrees)" % " ".join(sorted(CLAIM_RULES[t])))
print("target_verdict\tbase=%s c3=%s %s ok=%s" % (v["base"], v["c3"], v["c3_label"], v["ok"]))
if v["scores"] is None:
    print("Q7WIT_FAIL\t%s: base C1/C2/C5 re-verification failed in solve.py, no rule can be scored" % t); bad = 1
else:
    print("rule_scores\t" + " ".join("%s=%d" % (r, v["scores"][r]) for r in sat.FIVE_RULES))
    print("rule_violations\t%s" % (" ".join("%s=%d" % kv for kv in sorted(v["rule_viol"].items())) or "NONE"))
    if v["rule_viol"]:
        print("Q7WIT_FAIL\t%s: the pinned sequence violates a rule the target enforces (%s)"
              % (t, " ".join("%s=%d" % kv for kv in sorted(v["rule_viol"].items())))); bad = 1
    g_indep, _ = verify._rc4_violations_indep(seq)
    agree = "YES" if g_indep == v["scores"]["gender"] else "NO"
    print("gender_indep\t%d\t(verify.py _rc4_violations_indep; agrees with solve.py: %s)" % (g_indep, agree))
    if agree != "YES":
        print("Q7WIT_FAIL\t%s: verify.py and solve.py disagree on Schulz gender violations (%d vs %d)"
              % (t, g_indep, v["scores"]["gender"])); bad = 1
if not v["ok"]:
    print("Q7WIT_FAIL\t%s: sat.target_verdict says not ok (base=%s rules=%s c3=%s)" % (t, v["base"], v["rule_viol"], v["c3_label"])); bad = 1
if pinned and v["c3"] is None: print("Q7WIT_FAIL\t%s: the certificate carries no C3 measurement, so the published equality C3 = %d is unchecked" % (t, CLAIM_C3)); bad = 1   # FV2 D1267 (Codex F05-002#5). CX-321: C3 is a published EQUALITY; c3 <= 776 is membership in C15
if v["c3"] is not None:
    print("c3_value\t%d\t(published claim: C3 = %d)" % (v["c3"], CLAIM_C3))
    if pinned and v["c3"] != CLAIM_C3:
        print("Q7WIT_FAIL\t%s: C3 is %d, the published claim is C3 = %d -- IN C15 (c3 <= 776) is not the claim" % (t, v["c3"], CLAIM_C3)); bad = 1
# CX-321 in-row control: King Wen must VIOLATE the rules this target enforces (parity 2, rhythm 2, gender 2).
# If it does not, the re-score cannot fail anything and the instrument is dead.
ctl = sat.target_verdict(kw, t)
if ctl["rule_viol"]:
    print("ctl_kw_rules\tVIOLATED\t(%s)" % " ".join("%s=%d" % kv for kv in sorted(ctl["rule_viol"].items())))
else:
    print("Q7WIT_FAIL\t%s: dead control -- King Wen scores 0 violations on every rule the target enforces, so the rule re-score can fail nothing" % t); bad = 1
diff = sum(1 for a, b in zip(seq, kw) if a != b)
lay = lambda s: [frozenset(s[i:i + 2]) for i in range(0, 64, 2)]
print("kw_identical\t%s\t(positions differing from KW: %d; pair-slot layout differs from KW: %s)"
      % ("YES" if seq == kw else "NO", diff, "YES" if lay(seq) != lay(kw) else "NO"))
if seq == kw:
    print("Q7WIT_FAIL\t%s: the sequence IS King Wen -- a witness must be a non-KW member" % t); bad = 1
# CX-321: the slot-edit locus. A slot differs when its (pair, orientation) content differs from KW's.
pair = lambda s, k: s[2 * k:2 * k + 2]
slots = [k for k in range(32) if pair(seq, k) != pair(kw, k)]
print("kw_slot_edits\t%s\t(published locus: %s; positions differing: %d, published: 6)"
      % (",".join(map(str, slots)) or "NONE", ",".join(map(str, CLAIM_SLOTS)), diff))
if pinned:
    shape = (pair(seq, 7) == pair(kw, 7)[::-1] and pair(seq, 21) == pair(kw, 22) and pair(seq, 22) == pair(kw, 21)[::-1])
    if slots != CLAIM_SLOTS:
        print("Q7WIT_FAIL\t%s: the sequence differs from KW at slots %s, the published 3-slot-edit locus is %s"
              % (t, ",".join(map(str, slots)) or "NONE", ",".join(map(str, CLAIM_SLOTS)))); bad = 1
    elif not shape:
        print("Q7WIT_FAIL\t%s: slots 7,21,22 differ from KW but not as published (slot 7 flipped; pairs 21/22 swapped, slot 22 flipped)" % t); bad = 1
    elif diff != 6:
        print("Q7WIT_FAIL\t%s: %d positions differ from KW, the published count is 6" % (t, diff)); bad = 1
    else:
        print("kw_edit_decomposition\tslot 7 flipped; pairs 21/22 swapped, slot 22 flipped\t(as published)")
sys.exit(bad)
PY
    )
}
q7wit_check(){ # q7wit_check TARGET SEQ CERT_JSON [MODE]  -> the solver-free property check shared by both Q7 witness rows; rc 0 iff all hold
    local t="$1" seq="$2" cert="$3" mode="${4:-pinned}" frc=0 nv kwarr c3v r11c r11py ctl f1 f2 f3 got need crc r11crc r11pyrc
    nv=$(printf '%s\n' "$seq" | tr ',' '\n' | grep -c .)
    if [ "$nv" -ne 64 ]; then echo "Q7WIT_FAIL	$t: the sequence has $nv values, not 64"; return 1; fi
    "$SOLVE" --check-arrangement "$seq" --cert-out "$cert" --label "$t" > "$WORK/q7wit_$t.out" 2>&1 < /dev/null; crc=$?   # Q-795: label = target; a2_q7_ranks keys on it
    echo "### $t checker_rc=$crc"
    # The checker prints its verdicts BEFORE it writes the certificate, so a failed write (exit 2) left
    # every verdict line in place; its status and the certificate now count (Codex, gpt-6-astra, F04-020#1).
    [ "$crc" -eq 0 ] || { echo "Q7WIT_FAIL	$t: --check-arrangement exited $crc -- its verdict lines are not a completed check"; frc=1; }
    [ -s "$cert" ] || { echo "Q7WIT_FAIL	$t: no certificate was written at $cert"; frc=1; }
    cat "$WORK/q7wit_$t.out"
    grep -q 'verdict SUPER (C1&C2&C4&C5):     IN' "$WORK/q7wit_$t.out" || { echo "Q7WIT_FAIL	$t: --check-arrangement does not say IN SUPER"; frc=1; }
    grep -q 'verdict C15  (C1-C5, C3<=776):   IN' "$WORK/q7wit_$t.out" || { echo "Q7WIT_FAIL	$t: --check-arrangement does not say IN C15 (C3 <= 776)"; frc=1; }
    # CX-321: the C checker's C3 VALUE, not only its <= 776 verdict (the published claim is C3 = 776)
    c3v=$(sed -n 's/.*C3 complement distance: *[A-Za-z]* (value \([0-9][0-9]*\), ceiling [0-9]*).*/\1/p' "$WORK/q7wit_$t.out" | head -1)
    if [ -z "$c3v" ]; then echo "Q7WIT_FAIL	$t: --check-arrangement printed no C3 value line"; frc=1
    else
        echo "c3_checker	$c3v"
        if [ "$mode" = pinned ] && [ "$c3v" != 776 ]; then echo "Q7WIT_FAIL	$t: --check-arrangement measures C3 = $c3v, the published claim is C3 = 776"; frc=1; fi
    fi
    # not King Wen, by the battery's OWN KW certificate (leg 1, the independent checker's KW table)
    kwarr=$(sed -n 's/.*"arrangement": "\([^"]*\)".*/\1/p' "$ARTDIR/q7_kw.json" 2>/dev/null | head -1)
    if [ -z "$kwarr" ]; then echo "Q7WIT_FAIL	$t: no arrangement in $ARTDIR/q7_kw.json -- KW-distinctness cannot be established"; frc=1
    elif [ "$seq" = "$kwarr" ]; then echo "Q7WIT_FAIL	$t: the sequence is byte-identical to the KW arrangement of q7_kw.json"; frc=1
    else echo "kw_string_identical	NO"; fi
    # CX-321 in-row control: the checker must say OUT for a known non-member -- King Wen with slot 1
    # flipped (C5 breaks; measured 2026-10-09). A control that passes is a dead instrument.
    if [ -n "$kwarr" ]; then
        ctl=$(printf '%s' "$kwarr" | awk -F, -v OFS=, '{x=$3; $3=$4; $4=x; print}')
        "$SOLVE" --check-arrangement "$ctl" > "$WORK/q7wit_ctl.out" 2>&1 < /dev/null
        if grep -q 'verdict SUPER (C1&C2&C4&C5):     OUT' "$WORK/q7wit_ctl.out"; then echo "ctl_slot1flip	OUT"
        else echo "Q7WIT_FAIL	$t: dead control -- --check-arrangement does not say OUT for King Wen with slot 1 flipped"; frc=1; fi
    fi
    # CX-321: a SECOND LANGUAGE for the rule tallies. solve.c --r11-verify SEQ prints the R11 8-axis
    # vector (fields 1..3 = Moore-2005 parity, Moore-1989 rhythm, Schulz gender; KW = 2,2,2,...); solve.py
    # --r11-verify is its Python twin. The C form exits 0 whatever the values, so the FIELDS are parsed
    # and the exit status is never trusted. The enforced rules must read 0 in C as well as in Python.
    "$SOLVE" --r11-verify "$seq" > "$WORK/q7wit_r11c_$t.out" 2>/dev/null < /dev/null; r11crc=$?; r11c=$(grep -E '^[0-9]+(,[0-9]+){7}$' "$WORK/q7wit_r11c_$t.out"); [ "$r11crc" -eq 0 ] || { echo "Q7WIT_FAIL	$t: solve.c --r11-verify exited $r11crc"; frc=1; r11c=""; }; [ "$(grep -c . <<<"$r11c")" -le 1 ] || { echo "Q7WIT_FAIL	$t: solve.c --r11-verify printed $(grep -c . <<<"$r11c") 8-field vectors, not one"; frc=1; r11c=""; }   # FV2 D1268/D1269 (Codex F05-002#6/#4): status read; exactly one vector
    (cd "$REPO_ROOT" && PYTHONPATH="$REPO_ROOT" python3 solve.py --r11-verify "$seq") > "$WORK/q7wit_r11py_$t.out" 2>/dev/null < /dev/null; r11pyrc=$?; r11py=$(grep -E '^[0-9]+(,[0-9]+){7}$' "$WORK/q7wit_r11py_$t.out"); [ "$r11pyrc" -eq 0 ] || { echo "Q7WIT_FAIL	$t: solve.py --r11-verify exited $r11pyrc"; frc=1; r11py=""; }; [ "$(grep -c . <<<"$r11py")" -le 1 ] || { echo "Q7WIT_FAIL	$t: solve.py --r11-verify printed $(grep -c . <<<"$r11py") 8-field vectors, not one"; frc=1; r11py=""; }
    echo "r11_c	${r11c:-NONE}"
    echo "r11_py	${r11py:-NONE}"
    if [ -z "$r11c" ] || [ -z "$r11py" ]; then echo "Q7WIT_FAIL	$t: --r11-verify did not print an 8-field vector in both languages (C: ${r11c:-NONE}; py: ${r11py:-NONE})"; frc=1
    elif [ "$r11c" != "$r11py" ]; then echo "Q7WIT_FAIL	$t: solve.c and solve.py disagree on the R11 rule vector ($r11c vs $r11py)"; frc=1
    else
        echo "r11_agree	YES"
        f1=${r11c%%,*}; f2=$(printf '%s' "$r11c" | cut -d, -f2); f3=$(printf '%s' "$r11c" | cut -d, -f3)
        case "$t" in grand-strict) got="$f1,$f2,$f3"; need="0,0,0";; *) got="$f1,$f2"; need="0,0";; esac
        if [ "$got" != "$need" ]; then echo "Q7WIT_FAIL	$t: the C re-tally of the enforced rules (parity,rhythm[,gender]) is $got, not $need"; frc=1
        else echo "r11_enforced_zero	YES	($got)"; fi
    fi
    q7wit_props "$t" "$seq" "$mode" || frc=1
    return $frc
}
# The PINNED SAT witnesses (the same two the rows below loop over by name): a2_q7_ranks must publish a
# serial number for each (Codex, gpt-6-astra, F04-020#1). Set here, outside the rows, so a harness
# that extracts a row alone does not inherit it.
Q7_PINNED_WITNESSES="moore-strict grand-strict"
_PYS_Q7W=$(py_import_state solve sat verify); if command -v python3 >/dev/null 2>&1 && [ -f "$REPO_ROOT/solve.py" ] \
   && [ "$_PYS_Q7W" = PRESENT ]; then   # FV2 D1295
    row_begin a0_q7_witnesses
    (
      wrc=0
      echo "# Q7 leg 3: the PINNED SAT witnesses (CX-93). Solver-free: each pinned sequence is re-verified by"
      echo "# --check-arrangement (C1..C5, independent checker), compared with KW, and re-scored on every rule"
      echo "# its target enforces (solve.py; Schulz gender also by verify.py). No byte is trusted because a"
      echo "# solver once produced it. Provenance: reports/evidence/q7_witnesses/README.md"
      echo "# CX-321: the witness property contract -- the published rule set, C3 = 776 (equality, C and Python),"
      echo "# the 3-slot edit locus 7,21,22, a second-language rule tally (solve.c --r11-verify) and live controls."
      seqs=""
      for t in moore-strict grand-strict; do
          f="$Q7WIT_DIR/$t.txt"
          echo "### $t"
          echo "witness_file	reports/evidence/q7_witnesses/$t.txt"
          if [ ! -f "$f" ]; then echo "Q7WIT_FAIL	$t: pinned witness file is MISSING (reports/evidence/q7_witnesses/$t.txt)"; wrc=1; continue; fi
          echo "witness_sha256	$(sha256sum < "$f" | cut -d' ' -f1)"
          nseq=$(grep -c '^SEQ=' "$f")
          if [ "$nseq" -ne 1 ]; then echo "Q7WIT_FAIL	$t: expected exactly one SEQ= line, found $nseq"; wrc=1; continue; fi
          seq=$(sed -n 's/^SEQ=//p' "$f" | tr -d ' \r')
          echo "witness_seq	$seq"
          seqs="$seqs $seq"
          q7wit_check "$t" "$seq" "$ARTDIR/q7_$t.json" pinned || { wrc=1; continue; }
          echo "Q7WIT_OK	$t"
      done
      # CX-321 / Q-796: the two pinned files carry ONE sequence (TR-12 section Q7: recorded as produced, not
      # curated into two; Q7_DISTINCT_WITNESSES=NO). Printed and golden-pinned, not asserted -- a re-pin that
      # yields two sequences is a documented change to TR-12, not a broken witness.
      set -- $seqs
      if [ "$#" -eq 2 ]; then [ "$1" = "$2" ] && echo "pins_identical	YES" || echo "pins_identical	NO"; else echo "pins_identical	UNMEASURED	($# of 2 witnesses read)"; fi
      echo "Q7WIT_CONTRACT	$([ "$wrc" -eq 0 ] && echo HOLDS || echo BROKEN)	rules=published c3==776 locus=7,21,22 r11=C+py gender=verify.py controls=live"
      exit $wrc
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_Q7_WITNESSES $rc
elif [ -f "$REPO_ROOT/solve.py" ] && [ "$_PYS_Q7W" = BROKEN ]; then row_broken a0_q7_witnesses TR12_Q7_WITNESSES "import solve, sat, verify"; else   # Q-983
    row_skip a0_q7_witnesses TR12_Q7_WITNESSES "SKIP:python3-unavailable" \
      "python3+solve.py/sat.py/verify.py unavailable — the pinned witnesses' literature rules (Moore parity/rhythm, Schulz gender) are defined only in solve.py, so the rule re-score cannot run"
fi

# ---- A0.3d Q7 leg 3b: the OPTIONAL live re-solve (--q7-resolve; needs kissat on PATH).  CX-93.
#            Runs the inventory's own command, `python3 sat.py --witness <target>`, and asserts
#            ONLY (a) the whole-line WITNESS_RESULT=WITNESS token (SAT, decoded, re-verified by sat.py)
#            and (b) the same solver-free property check as above on whatever sequence came back.
#            It NEVER compares the returned bytes with the pinned witness: which member of the
#            satisfying set a solver returns is build-dependent, so byte-equality is not a contract.
#            Nothing build-dependent is printed to the diffed output (no sequence, no attempt count);
#            the full transcript goes to $ARTDIR/q7resolve_<target>.txt. Opt-in rather than
#            `command -v kissat`, so the n=9 skip pin does not depend on what is on PATH (Q-714); with
#            --q7-resolve and no kissat the row FAILS loudly instead of skipping. ----------------------
if [ "$Q7_RESOLVE" -eq 1 ]; then
    row_begin a0_q7_resolve
    (
      rrc=0
      echo "# Q7 leg 3b: live re-solve of the witness targets with the solver on PATH. Asserts SAT status and"
      echo "# re-verifies the returned sequence; never asserts byte-equality with the pinned witness."
      for t in moore-strict grand-strict; do
          echo "### $t"
          if ! command -v kissat >/dev/null 2>&1; then echo "Q7RESOLVE_FAIL	$t: --q7-resolve given but kissat is not on PATH"; rrc=1; continue; fi
          (cd "$REPO_ROOT" && PYTHONPATH="$REPO_ROOT" python3 sat.py --witness "$t") > "$WORK/q7res_$t.out" 2>&1 < /dev/null
          src=$?
          cp "$WORK/q7res_$t.out" "$ARTDIR/q7resolve_$t.txt"
          res=$(grep -x 'WITNESS_RESULT=[A-Z_]*' "$WORK/q7res_$t.out" | head -1)
          echo "sat_witness_exit	$src"
          echo "witness_result	${res:-NONE}"
          if [ "$res" != "WITNESS_RESULT=WITNESS" ] || [ "$src" -ne 0 ]; then
              echo "Q7RESOLVE_FAIL	$t: sat.py --witness did not end in WITNESS_RESULT=WITNESS with exit 0 (see artifacts/q7resolve_$t.txt)"; rrc=1; continue
          fi
          rseq=$(sed -n 's/^WITNESS: \[\(.*\)\]$/\1/p' "$WORK/q7res_$t.out" | head -1 | tr -d ' ')
          if [ -z "$rseq" ]; then echo "Q7RESOLVE_FAIL	$t: no WITNESS: line to re-verify"; rrc=1; continue; fi
          # property check only; the certificate name is q7resolve_* so the q7_*.json glob of
          # a2_q7_ranks does not pick up a solver-chosen sequence
          q7wit_check "$t" "$rseq" "$ARTDIR/q7resolve_$t.json" resolve > "$WORK/q7res_props_$t.out" 2>&1; prc=$?   # CX-321: MODE=resolve -- membership only; C3 value and locus are measured, not asserted, of a solver-chosen member
          cp "$WORK/q7res_props_$t.out" "$ARTDIR/q7resolve_${t}_props.txt"
          grep -E '^(Q7WIT_FAIL|rules_enforced|rule_violations|kw_string_identical|kw_identical|gender_indep)	' "$WORK/q7res_props_$t.out" | sed 's/^kw_identical\t\([A-Z]*\)\t.*/kw_identical\t\1/; s/^gender_indep\t[0-9]*\t(verify.py _rc4_violations_indep; agrees with solve.py: \([A-Z]*\))$/gender_indep_agrees\t\1/'
          grep -q 'verdict SUPER (C1&C2&C4&C5):     IN' "$WORK/q7res_props_$t.out" && echo "resolve_super	IN" || echo "resolve_super	NOT-IN"
          grep -q 'verdict C15  (C1-C5, C3<=776):   IN' "$WORK/q7res_props_$t.out" && echo "resolve_c15	IN" || echo "resolve_c15	NOT-IN"
          [ "$prc" -eq 0 ] || { echo "Q7RESOLVE_FAIL	$t: the returned witness fails the solver-free property check (see artifacts/q7resolve_${t}_props.txt)"; rrc=1; continue; }
          echo "Q7RESOLVE_OK	$t"
      done
      exit $rrc
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_Q7_RESOLVE $rc
else
    row_skip a0_q7_resolve TR12_Q7_RESOLVE "SKIP:opt-in" \
      "the live re-solve of the Q7 witness targets runs only with --q7-resolve (kissat on PATH); it asserts SAT status and re-verifies whatever sequence comes back, never byte-equality with the pinned witness. The pinned witnesses themselves are verified solver-free in a0_q7_witnesses"
fi

# ---- A0.4  LS-w0: TR-8's pair-only null, EXACT.  D5-03 (2026-09-05).  TR-12 section 4(a)(5) names
#            "TR-8's pair-only null (10^-4 from 10^5 seeded samples)" -- that is P(rc4_violations <= 2 | C1),
#            made exact in TR-8 v1.6 (reports/TR8_REORDERING_REVISITED.md, 2026-07-21):
#            solve.pair_null_gender_le2_exact() = 47/445740 = 1.054426e-4, two-way verified there.
#            Until this date the row ran `--null-pair-constrained 1000000`, whose output is the C2|C1 and
#            C3|C1 conditional pass rates over random pair-permutations -- a different null quantity --
#            so TR12_LS_W0=PASS attested a computation other than the one the prose names. The MC is
#            kept below under its own name (a0_ls_w0_mc) and labelled as what it is. No ladder; both
#            rows are 64-hexagram objects and n-independent, which is what Group A0 is for. ------------
_PYS_LSW=$(py_import_state solve); if command -v python3 >/dev/null 2>&1 && [ -f "$REPO_ROOT/solve.py" ] \
   && [ "$_PYS_LSW" = PRESENT ]; then   # FV2 D1295
    row_begin a0_ls_w0
    ( cd "$REPO_ROOT" && PYTHONPATH="$REPO_ROOT" python3 -c '
import solve
v = solve.pair_null_gender_le2_exact()
kw = solve.rc4_violations(solve.binary_hexagrams)[0]
print("# LS-w0 -- TR-8 pair-only (C1) null, EXACT: P(rc4_violations <= 2) over uniformly random")
print("# C1-preserving orderings (TR-8 v1.6, 2026-07-21; two-way verified there). No ladder; n-independent.")
print("quantity\tP(rc4_violations <= 2 | C1)")
print("pair_null_gender_le2_exact\t%d/%d" % (v.numerator, v.denominator))
print("decimal\t%.6e" % float(v))
print("kw_rc4_violations\t%d" % kw)
print("event_is_kw_level\t%s" % ("YES" if kw == 2 else "NO"))
# F-5 D15 (2026-09-08): two labels travel with the number. The tail is taken AT the level KW itself realises (TR-8 is the authority that rc4 was not read off KW); a 1e-4 tail is read against its suite-wide family, not 0.05.
# Q-1161 F2 (Fable ruling Q1161_F2=DERIVE_ARITHMETIC_PLUS_DOC_BINDING): the two family sizes are named constants, 91 (TR-8 F-32, frozen) and 1452 (the CRITIQUE.md roster total;
# doc_gates.sh family-constants, GATE 96, binds both to their documents). Both bars, both factors and both verdict words are computed from them and v. No apostrophes here (single-quoted shell string).
import fractions; FAM_FROZEN, FAM_ROSTER = 91, 1452
def reading(n): b = fractions.Fraction(1, 20) / n; m, e = ("%.1e" % float(b)).split("e"); return "bar 0.05/%d = %se%d, " % (n, m, int(e)) + ("cleared (%.1fx below)" % float(b / v) if v < b else "NOT cleared (%.1fx above)" % float(v / b))
print("threshold_label\tKW-anchored: the event level 2 is the rc4_violations value of KW itself (tail at the observed value)")
print("correction_family\tfrozen %d-observable ledger (TR-8 F-32; METHODS.md Global observable ledger): Bonferroni %s; registered family now %s (the observable roster in documentation/CRITIQUE.md, Q-1007): %s" % (FAM_FROZEN, reading(FAM_FROZEN), format(FAM_ROSTER, ","), reading(FAM_ROSTER)))
' ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_LS_W0 $rc
elif [ -f "$REPO_ROOT/solve.py" ] && [ "$_PYS_LSW" = BROKEN ]; then row_broken a0_ls_w0 TR12_LS_W0 "import solve"; else   # Q-983
    row_skip a0_ls_w0 TR12_LS_W0 "SKIP:python3-unavailable" \
      "python3+solve.py unavailable — pair_null_gender_le2_exact() could not be evaluated"
fi

# ---- A0.4b the C2|C1 / C3|C1 conditional Monte-Carlo.  NOT the TR-8 pair-null (D5-03): it measures
#            how often a random C1-preserving pair-ordering also passes C2 / C3, at 10^6 draws under the
#            engine's fixed seed. Kept as its own row because it is reproducible and already cited
#            (documentation/HISTORY.md, at 10^9); labelled so nobody reads TR12_LS_W0 off it again. -----
row_begin a0_ls_w0_mc
( echo "# NOT the TR-8 pair-only null (that is row a0_ls_w0 / TR12_LS_W0). This is the C2|C1 and C3|C1"
  echo "# conditional pass-rate Monte-Carlo over random pair-permutations, 10^6 draws, engine seed."
  "$SOLVE" --null-pair-constrained 1000000 > "$WORK/ls_w0_mc.out" 2>&1; _mcrc=$?; cat "$WORK/ls_w0_mc.out"; awk '/%\)/ { r = $0; got = 0; stray = 0; while (match(r, /(^|[^0-9,.+-])[0-9]+ \/ [0-9]+ +\([0-9]+\.[0-9]+%\)/)) { if (substr(r, 1, RSTART) ~ /%\)/) stray = 1; s = substr(r, RSTART, RLENGTH); r = substr(r, RSTART + RLENGTH); got = 1; sub(/^[^0-9]/, "", s); gsub(/[\/()%]/, " ", s); split(s, a, " "); k = index(a[3], "."); w = sprintf("%." (length(a[3]) - k) "f", (a[2] > 0 ? 100 * a[1] / a[2] : -1)); nm++; if (w != a[3]) { printf "MC_PCT_FAIL\t%s / %s is printed as %s%%, recomputed %s%%\n", a[1], a[2], a[3], w; bad = 1 } } if (!got || stray || r ~ /%\)/) { printf "MC_PCT_FAIL\ta percentage line is not unsigned <int> / <int> (<d>.<d>%%) measurements only: %s\n", $0; bad = 1 } } END { if (nm != 3) { printf "MC_PCT_FAIL\t%d well-formed rate line(s); the C1, C2|C1 and C3|C1 rates are 3\n", nm; bad = 1 } exit bad }' "$WORK/ls_w0_mc.out" || _mcrc=1; exit $_mcrc ) >>"$RAW" 2>&1; rc=$?   # FV2 D1272 (Codex F05-020#10): every printed percentage is re-derived from its numerator/denominator (round 2, Codex Q1161-F #13: every one on a line, and a line may hold nothing else in parentheses-percent form). Q-1161 (Codex gpt-6-astra Q835-U5 #7): and every %) line must BE one (a signed, comma-grouped or bare percentage fails), and there must be exactly the three rates. Q-1161 also: the row's status flag is _mcrc, a failure-flag name row_assertion_gate.sh reads (as _r the analyser saw no failure path, and ROW_ASSERTION was FAIL on 8582a11c)
row_end TR12_LS_W0_COND_MC $rc

# ---- A0.5  Q4(b): ANSWERED 2026-09-05, not pending. -------------------------------------------
# 🔴 THIS ROW ADVERTISED WORK THE PROJECT HAD ALREADY RULED UNNECESSARY. It emitted
# PENDING:sat-c3min-driver on BOTH branches -- toolchain present or absent -- while
# QUERY_INVENTORY 9.2 (2026-09-05) records min{C3(w) : w in SUPER} = 112, witness published
# 2026-07-24, G >= 12 structural and achieved, and the SAT bisection therefore NOT NEEDED for the
# minimum. A harness telling a reader a solver is required, for a question already closed, is a
# claim the harness has no business making.
#
# What CAN be checked here with no solver: the certificate states its own relation, C3 = 16 + 8*G.
# That is 42 rungs of internal consistency and catches transcription error.
#
# 🔴 F-5 D10 (2026-09-08): THE "NO VALIDATOR" REASON WAS FALSE. Until this date this block ended
# in a SKIP whose reason said each SEQ's C1&C2&C4&C5 status was "unchecked, for want of a 64-int
# sequence validator" -- while `--check-arrangement "h0,...,h63"` is exactly that validator, and
# row a0_q7_hist above calls it on three 64-int sequences. So the row now RUNS it: every certificate
# line is checked (SUPER verdict + the C3 value against the line's stated C3), the G=12 witness in
# full with its own certificate JSON, and TR12_Q4B is PASS on a computed fact or FAIL. The floor
# G >= 12 is `c3slot_ge_12` (lean/C3Decomposition.lean); a witness achieving it closes the bracket at
# its floor, which is why the SAT bisection is not needed for the MINIMUM (QUERY_INVENTORY 9.2).
# Independently re-derived 2026-09-08 with no repo import (pure Python): the G=12 line is a
# permutation of 0..63 starting 63,0, has no Hamming-5 step, its slot pairs are inverse-partners,
# its step-distance histogram d1..d6 is 2,20,13,19,0,9 (= KW's), and sum_h |pos(h)-pos(h^63)| = 112.
{
  _certrel=reports/certificates/c3_positional_witnesses.txt
  _cert="$REPO_ROOT/$_certrel"       # was cwd-relative: run from anywhere but the repo root, the row saw "MISSING"
  if [ ! -r "$_cert" ]; then
      row_skip a0_q4b TR12_Q4B "SKIP:answered-2026-09-05" "ANSWERED (QUERY_INVENTORY 9.2): min C3 over SUPER = 112. WARNING: the witness certificate $_certrel is MISSING from this tree, so nothing about it could be re-checked"
  else
      row_begin a0_q4b
      (
        bad=$(awk 'match($0,/G=[0-9]+[ \t]+C3=[0-9]+/){g=$0; sub(/.*G=/,"",g); sub(/[ \t].*/,"",g); c=$0; sub(/.*C3=/,"",c); sub(/[ \t].*/,"",c); if (c+0 != 16+8*(g+0)) n++} END{print n+0}' "$_cert")
        rows=$(grep -cE 'G=[0-9]+[ \t]+C3=[0-9]+' "$_cert")
        echo "# Q4(b): min{C3(w) : w in SUPER} = 112 -- ANSWERED 2026-09-05 (QUERY_INVENTORY 9.2, row Q4b). The floor"
        echo "# G >= 12 is the Lean theorem c3slot_ge_12 (lean/C3Decomposition.lean); this row VERIFIES the published"
        echo "# witnesses with the battery's own 64-int validator (--check-arrangement), so PASS is a computed fact."
        echo "certificate	$_certrel"
        echo "certificate_rows	$rows"
        echo "certificate_relation_violations	$bad	(C3 = 16 + 8*G, the file's own stated relation)"
        fails=0
        [ "${bad:-1}" -eq 0 ] && [ "${rows:-0}" -ge 40 ] || { echo "Q4B_FAIL	certificate arithmetic: $rows rows, $bad violate C3 = 16 + 8*G"; fails=1; }
        # every line: SEQ= follows its G=/C3= header line. Checked: SUPER verdict IN and the checker's
        # C3 value equals the line's stated C3 (C3 > 776 lines are legitimately C15-OUT, still SUPER-IN).
        echo "G	C3_stated	verdict_super	c3_checked	ok"
        seen=0; g12seq=""
        while IFS= read -r hdr; do
            case "$hdr" in G=*C3=*) ;; *) continue ;; esac
            g=${hdr#G=}; g=${g%% *}; c=${hdr#*C3=}; c=${c%% *}
            IFS= read -r sq || sq=""
            case "$sq" in SEQ=*) sq=${sq#SEQ=} ;; *) echo "Q4B_FAIL	G=$g: no SEQ= line follows the header"; fails=1; continue ;; esac
            nv=$(printf '%s\n' "$sq" | tr -s ' ' '\n' | grep -c .)
            if [ "$nv" -ne 64 ]; then echo "Q4B_FAIL	G=$g: SEQ has $nv values, not 64"; fails=1; continue; fi
            arr=$(printf '%s' "$sq" | tr -s ' ' ',')
            "$SOLVE" --check-arrangement "$arr" > "$WORK/q4b_line.out" 2>&1 < /dev/null   # never let the checker read the certificate off stdin
            vs=$(sed -n 's/.*verdict SUPER (C1&C2&C4&C5): *\([A-Z]*\).*/\1/p' "$WORK/q4b_line.out" | head -1)
            cv=$(sed -n 's/.*C3 complement distance: *[A-Z]* (value \([0-9]*\), ceiling 776).*/\1/p' "$WORK/q4b_line.out" | head -1)
            ok=NO; [ "$vs" = IN ] && [ -n "$cv" ] && [ "$cv" -eq "$c" ] && ok=YES
            echo "$g	$c	${vs:-NONE}	${cv:-NONE}	$ok"
            [ "$ok" = YES ] || fails=1
            seen=$((seen+1))
            [ "$g" -eq 12 ] && g12seq="$arr"
        done < "$_cert"
        echo "lines_checked	$seen"
        [ "$seen" -eq "$rows" ] || { echo "Q4B_FAIL	checked $seen lines but the certificate has $rows header rows"; fails=1; }
        [ -n "$g12seq" ] || { echo "Q4B_FAIL	no G=12 line in the certificate -- the floor witness is missing"; fails=1; }
        if [ -n "$g12seq" ]; then
            echo "### G=12 witness, full checker output"
            "$SOLVE" --check-arrangement "$g12seq" --cert-out "$ARTDIR/q4b_g12_witness.json" > "$WORK/q4b_g12.out" 2>&1 < /dev/null
            crc=$?
            cat "$WORK/q4b_g12.out"
            echo "### G=12 witness checker_rc=$crc"
            grep -q 'verdict SUPER (C1&C2&C4&C5):     IN' "$WORK/q4b_g12.out" || { echo "Q4B_FAIL	the G=12 witness is not IN SUPER"; fails=1; }
            grep -Eq 'C3 complement distance: +HOLD \(value 112, ceiling 776\)' "$WORK/q4b_g12.out" || { echo "Q4B_FAIL	the G=12 witness does not have C3 = 112"; fails=1; }
            grep -q 'hist d1..d6 = 2,20,13,19,0,9' "$WORK/q4b_g12.out" || { echo "Q4B_FAIL	the G=12 witness step-distance histogram is not KW's (2,20,13,19,0,9)"; fails=1; }
        fi
        [ "$fails" -eq 0 ] && echo "Q4B_MIN_C3_OVER_SUPER	112	floor c3slot_ge_12 + witness verified by --check-arrangement"
        exit $fails
      ) >>"$RAW" 2>&1; rc=$?
      row_end TR12_Q4B $rc
  fi
}

# ---- A0.6  the writing-only rows.  They have no command, so this driver cannot attest them.
#            Reported as skipped with the reason, never folded into a PASS. --------------------
# 🔴 N3, 2026-09-10. TR12_Q1C USED TO BE DECLARED HERE, as a row_skip carrying the hand-typed
# value "SKIP:merged-into-Q4AC" and the sentence "the interval [0, rank_O3(KW)) is EMPTY at
# full-31". That sentence was TRUE and NOTHING CHECKED IT: a program was emitting an
# absence-claim about a quantity it had never looked at, which is this project's dominant
# defect wearing the word SKIP. The claim now belongs to row a2_q1c, which MEASURES the
# interval from two engine subcommands and a bracket witness and emits
# EMPTY:interval-degenerate-at-n31 only when the measurement says so -- and ERROR when it
# cannot say. It is not declared in A0 any more because A0 has no ladder and therefore no
# certificate to read, and a verdict has to be produced where its evidence lives.
row_skip a0_q9        TR12_Q9        "SKIP:doc-only" "DOC-only: Q9 is a certified restatement of the reportable negatives; no executable command exists to diff. CORRECTED 2026-09-22 (Q-683, Codex KCR1-T3): this reason used to name a deliverable at tr12/q9_negatives.md. NO SUCH FILE HAS EVER EXISTED -- git ls-files matches zero paths against q9_neg -- so the reason advertised an output path nobody can open. The restatement lives in documentation/QUERY_INVENTORY.md row Q9 and in the reportable-negative readings of TR-12 sections 12.4 and 12.5, which is where a reader should be sent"
# F-5 D13 (2026-09-08): this reason used to assert that lean/C1RuleConstants.lean is NOT an ancestor of
# this branch. It has been on main since e9490e16 (QUERY_INVENTORY §3.3, corrected 2026-09-05), so the
# skip reason was stale for three days of runs. It now reports what THIS tree actually holds.
if [ -f "$REPO_ROOT/lean/C1RuleConstants.lean" ]; then
    _c1rc="lean/C1RuleConstants.lean IS present in this tree (on main since e9490e16; QUERY_INVENTORY §3.3 corrected 2026-09-05) — cite by theorem name and commit sha"
else
    _c1rc="lean/C1RuleConstants.lean is NOT present in this tree — cite by commit sha with the branch stated (QUERY_INVENTORY §3.3)"
fi
row_skip a0_ls_forced8 TR12_LS_FORCED8 "SKIP:doc-only" "DOC-only: citation row; $_c1rc"
row_skip a0_ls_cite   TR12_LS_CITE   "SKIP:doc-only" "DOC-only: the sweep cites, it does not recompute"
row_skip a0_ls_audit  TR12_LS_AUDIT  "SKIP:doc-only" "DOC-only: the D-B1 circularity audit is a review protocol, not a computation"
row_skip a0_q4_gexact TR12_Q4_GEXACT "SKIP:doc-only" "DOC-only: transcription of the already-derived exact C1∩C4 null law of G (C3_CONDITIONAL_VS_NULL_LAW_20260812.md)"
row_skip a0_ew_gov    TR12_EW_GOV    "SKIP:doc-only" "DOC-only: pre-registration + content hash into PREREG_LOCK_LEDGER.txt happens before any tail computation"
row_skip a0_ls_exact  TR12_LS_EXACT  "SKIP:wave3-not-budgeted" "wave3-not-budgeted (§7 operator ruling) AND blocked on the --kc-oracle property-channel grammar, which does not exist"

# ================================================================================================
# THE ANCHOR WALK
# ================================================================================================
# TR-12's Q1/Q1b/Q1c/Q3/EW-1/V4 are all "…of KW".  KW only exists in the full-31 universe, so the
# reduced universes need a *stated* stand-in rather than a silent one:
#
#   n = 31   ANCHOR = KW.  The literal string "KW" is resolved by --kc-o3-cert / --kc-ar2 /
#            --kc-profile ONLY; --kc-o3-rank / --kc-rank / --kc-member call kc_parse_walk and
#            REJECT it (QUERY_INVENTORY §0.4(3)).  So the driver materialises the 62-value walk
#            once — dropping the C4-anchored pair (63,0), which is slot 0 and not part of the
#            walk (§0.4(2)) — and passes the string everywhere except --kc-o3-cert.
#   n < 31   ANCHOR = unrank_O3(floor(N/2)).  Deterministic, mid-space (so the Q1 neighbour
#            bracket is non-trivial in both directions), and its O3 rank is known a priori, which
#            makes Q1 a rank/unrank roundtrip certificate for free.  Labelled as a stand-in in
#            every artifact; nothing in the reduced run is ever reported as a KW result.
# ================================================================================================
ANCHOR=""; ANCHOR_LABEL=""; ANCHOR_SRC=""
if [ "$N_PAIRS" -ge 31 ]; then
    ANCHOR_LABEL="KW"
    if command -v python3 >/dev/null 2>&1 && [ -f "$REPO_ROOT/solve.py" ]; then
        ANCHOR=$(cd "$REPO_ROOT" && PYTHONPATH="$REPO_ROOT" python3 -c \
                 "import solve;print(','.join(map(str,solve._r7_kw()[2:])))" 2>/dev/null || true)
        [ -n "$ANCHOR" ] && ANCHOR_SRC="solve.py:_r7_kw()[2:]"
    fi
    if [ -z "$ANCHOR" ]; then
        # shell-only fallback: --kc-profile resolves "KW" itself and prints entry/exit per step,
        # which reassembles the walk string exactly.
        "$SOLVE" --kc-profile "$FDIR" "$GDIR" KW > "$WORK/anchor_profile.out" 2>/dev/null < /dev/null || die "--kc-profile KW failed for the anchor (FV2 D1280)"
        ANCHOR=$(awk -F'\t' '$1 ~ /^[0-9]+$/ {printf "%s%s,%s", (n++?",":""), $3, $4} END{print ""}' "$WORK/anchor_profile.out")
        [ -n "$ANCHOR" ] && ANCHOR_SRC="--kc-profile FDIR GDIR KW (entry/exit columns)"
    fi
else
    ANCHOR_LABEL="O3-MIDPOINT(unrank_O3(floor(N/2)))"
    "$SOLVE" --kc-o3-unrank "$FDIR" "$GDIR" "$N_HALF" > "$WORK/anchor_unrank.out" 2>/dev/null < /dev/null || die "--kc-o3-unrank failed for the anchor (FV2 D1280, Codex F05-002#12: the producer's status, not the pipeline's)"
    ANCHOR=$(grep -E '^[0-9]+(,[0-9]+)+$' "$WORK/anchor_unrank.out" | head -1)
    ANCHOR_SRC="--kc-o3-unrank FDIR GDIR $N_HALF"
fi
[ -n "$ANCHOR" ] || die "could not materialise the anchor walk for n=$N_PAIRS"

row_begin a0_anchor
(
  echo "universe_n=$N_PAIRS"
  echo "N_total=$N_TOTAL"
  echo "N_minus_1=$N_MINUS_1"
  echo "N_half=$N_HALF"
  echo "N_mod_24=$N_MOD24"
  echo "N_div_24=$N_DIV24"
  echo "anchor_label=$ANCHOR_LABEL"
  echo "anchor_source=$ANCHOR_SRC"
  echo "anchor_values=$(printf '%s' "$ANCHOR" | tr ',' '\n' | grep -c .)"
  echo "anchor_walk=$ANCHOR"
  echo "c3_max_used=$C3MAX"
  [ "$N_PAIRS" -ge 31 ] && [ "$C3MAX" != "387" ] && echo "🔴 WARNING: at n=31 the C3 walk-functional gate is 387, NEVER 776 — got $C3MAX"
  # 🔴 F-5 D11 (2026-09-08): `... | tail -1` returned tail's rc, so a NON-MEMBER anchor (or a binary
  # that printed nothing) still ended in TR12_ANCHOR=PASS at n=31, where no golden diffs the line.
  # --kc-member prints exactly MEMBER or NON-MEMBER and exits 1 on the latter (solve.c --kc-member
  # arm); the printed word is now the row's exit test. Success output is byte-identical to before.
  "$SOLVE" --kc-member "$FDIR" "$ANCHOR" > "$WORK/anchor_member.out" 2>&1 < /dev/null; mrc=$?
  m=$(tail -1 "$WORK/anchor_member.out")
  echo "anchor_is_member=$m"
  # MEMBER and exit 0 together (sibling of F04-016#2: a MEMBER line followed by a crash is not an answer)
  { [ "$m" = MEMBER ] && [ "$mrc" -eq 0 ]; } || { echo "ANCHOR_FAIL	the anchor walk is not a member of this f-ladder universe (--kc-member said '${m:-<nothing>}')"; exit 1; }
) >>"$RAW" 2>&1; rc=$?
row_end TR12_ANCHOR $rc

# ================================================================================================
# GROUP A1 — f-ladder only.   (QUERY_INVENTORY §5 Group A1)
# ================================================================================================
group "GROUP A1 — f-ladder mounted"

# ---- A1.1  the 32 f-layer decompressed-stream shas, before trusting any number ----------------
# 🔴 F-5 R2 (2026-09-09). Until today the three ladder-sha rows (a1_fsha, a2_gsha, b_tsha) printed
# --f1c5-layer-sha and diffed the print against scripts/tr12_expected/n<N>/ -- which at n=31 does
# not exist, so under --mint-missing each row was MINTED from the very run it was meant to check:
# a PASS that compared to nothing. The a2_q2 comment below records that the bracket cannot stand
# in ("rank and unrank read the same wrong g and agree with each other") and --kc-g-check is
# cost-gated off at n=31, so a wrong layer reached every O3 rank, the profile, EW-1 and the atlas
# under TR12_REPRO=PASS. Now each layer's tool digest is compared, IN THE ROW, against what the
# BUILDER recorded at build time: the sidecar's own_sha256_decompressed, which solve.c
# (f1c5_sidecar_emit_impl) documents as "the IDENTICAL digest --f1c5-layer-sha registers -- same
# code path, f1c5_layer_sha_hex". The row FAILS (rc=1, whole-line LADDER_SHA_CHECK=FAIL) on any
# digest mismatch, any missing sidecar, any sidecar without the field, a layer count other than
# n+1, or a non-zero tool rc. No n31 golden is needed; it works at every n; and it is red-testable
# at n=9 (the n=9 builders write the same sidecars): flip one byte of one layer, or one hex digit
# of one sidecar, and that row goes red. Measured 2026-09-09 (F5_R2_R3_2026_09_09.md).
# WHAT IT DOES NOT PROVE: the sidecar sits beside the layer, so a layer REBUILT wrong together
# with a fresh sidecar agrees with itself. Identity with the PUBLISHED n=31 build is a different
# question, answered by runs/20260906_kc_ladders_n31/STAGE_{F,G,T}_LAYERSHA.txt (the archived
# ladders' --f1c5-layer-sha rows, 32 per stage, taken from these same sidecars); at n=9 the
# committed golden pins the values.
# 🔴 Q-782 (2026-09-25, found and reproduced by Opus RR): THE ROW CHECKED LAYER COUNT, NOT LAYER
# IDENTITY. It passed when layers == n+1 and each digested layer matched the sidecar beside it, and
# never asked WHICH layers those were. At n=9, deleting g_layer_09 and adding a g_layer_10 (a copy of
# 08 with its sidecar) printed LADDER_SHA_CHECK=OK, and so did g_layer_05 at mode 000 plus a stray
# 10, because the DIR form of --f1c5-layer-sha skipped an unreadable layer with rc 0 (fixed in
# solve.c the same day: an existing unreadable layer is now "ERROR: cannot open" and rc 2). Now,
# for k = 0..n, <LAYER_PREFIX>_kk.bin (f1c5_layer_kk / g_layer_kk / t_layer_kk) must be present,
# readable, digested and MATCHED, and any other *_layer_NN.bin in DIR is a named STRAY failure. These lines print ONLY on a failure, so a healthy
# ladder's transcript -- and the committed n=9 goldens -- are byte-identical to before.
ladder_sha_row(){ # ladder_sha_row ROWID TOKEN DIR LAYER_PREFIX
    local id="$1" token="$2" dir="$3" pfx="$4"
    row_begin "$id"
    (
      "$SOLVE" --f1c5-layer-sha "$dir" > "$WORK/lsha.$id" 2>&1; trc=$?
      cat "$WORK/lsha.$id"
      echo "### sidecar cross-check: tool digest vs the own_sha256_decompressed the builder recorded"
      layers=0; ok=0; bad=0; matched=""
      # The PATH is everything between the digest and the trailing "  (kind=...)" the producer prints
      # (solve.c --f1c5-layer-sha), not one whitespace field (Codex, gpt-6-astra, F04-020#9): a ladder
      # dir with a space in it was cut at the space and read MISSING/NOT-MATCHED.
      while IFS= read -r _line; do
          case "$_line" in "sha256(decompressed) "*) ;; *) continue ;; esac
          _rest=${_line#"sha256(decompressed) "}; hex=${_rest%% *}; _rest=${_rest#"$hex"}
          _rest=${_rest#"${_rest%%[! ]*}"}; path=${_rest%"  (kind="*}
          layers=$((layers+1))
          base=${path##*/}; stem=${base%.bin}                      # <pfx>_layer_NN
          sc="${path%/*}/${stem%_layer_*}_layer_stats_${stem##*_layer_}.json"
          if [ ! -f "$sc" ]; then
              echo "sidecar ${sc##*/}  MISSING"; bad=$((bad+1)); continue
          fi
          own=$(sed -n 's/^ *"own_sha256_decompressed": *"\([0-9a-f]\{64\}\)".*/\1/p' "$sc" | head -1)
          if [ -z "$own" ]; then
              echo "sidecar ${sc##*/}  NO-FIELD own_sha256_decompressed"; bad=$((bad+1))
          elif [ "$own" = "$hex" ]; then
              echo "sidecar ${sc##*/}  own_sha256_decompressed=$own  MATCH"; ok=$((ok+1))
              matched="$matched$path"$'\n'
          else
              echo "sidecar ${sc##*/}  own_sha256_decompressed=$own  MISMATCH tool=$hex"; bad=$((bad+1))
          fi
      done < "$WORK/lsha.$id"
      want=$((N_PAIRS+1))
      # Q-782: layer IDENTITY -- exactly <LAYER_PREFIX>_00..NN, each present, readable and MATCHED.
      # Q-782 (2026-09-25, Opus AY): a MATCHED slot must also be the RIGHT layer. Renaming the
      # 03 and 04 pairs (bin + sidecar) into each other's slots leaves the count right, every index
      # present and every layer matching the sidecar beside it, so the loop above passed it. Each
      # sidecar names its slot ("k", "layer_file") and the layer it was built from
      # ("input_layer_k", "input_sha256_decompressed"), so the slot must be named and every link
      # must land on the own_sha256_decompressed at the index it names. Editing the slot fields of
      # a moved sidecar does not survive the chain: its neighbour's link still points at the bytes
      # that used to be there.
      idbad=0; k=0; own_at=(); ink_at=(); in_at=()
      while [ "$k" -lt "$want" ]; do
          kk=$(printf '%02d' "$k"); lp="$dir/${pfx}_$kk.bin"; sc="$dir/${pfx%_layer}_layer_stats_$kk.json"
          if   [ ! -e "$lp" ]; then echo "layer ${lp##*/}  MISSING"; idbad=$((idbad+1))
          elif [ ! -r "$lp" ]; then echo "layer ${lp##*/}  UNREADABLE"; idbad=$((idbad+1))
          else case $'\n'"$matched" in
                   *$'\n'"$lp"$'\n'*)
                       sk=$(sed -n 's/^ *"k": *\(-\{0,1\}[0-9]\{1,\}\),.*/\1/p' "$sc" | head -1)
                       sf=$(sed -n 's/^ *"layer_file": *"\([^"]*\)".*/\1/p' "$sc" | head -1)
                       if [ "$sk" != "$k" ] || [ "$sf" != "${lp##*/}" ]; then
                           echo "layer ${lp##*/}  WRONG-SLOT sidecar k=${sk:-none} layer_file=${sf:-none}"; idbad=$((idbad+1))
                       fi
                       own_at[$k]=$(sed -n 's/^ *"own_sha256_decompressed": *"\([0-9a-f]\{64\}\)".*/\1/p' "$sc" | head -1)
                       ink_at[$k]=$(sed -n 's/^ *"input_layer_k": *\(-\{0,1\}[0-9]\{1,\}\),.*/\1/p' "$sc" | head -1)
                       in_at[$k]=$(sed -n 's/^ *"input_sha256_decompressed": *"\([0-9a-f]\{64\}\|genesis\)".*/\1/p' "$sc" | head -1) ;;
                   *) echo "layer ${lp##*/}  NOT-MATCHED"; idbad=$((idbad+1)) ;; esac
          fi
          k=$((k+1))
      done
      case "$pfx" in f1c5_layer) gen_k=0; step=-1 ;; *) gen_k=$N_PAIRS; step=1 ;; esac; genesis_count=0; for k in "${!own_at[@]}"; do   # KCV R12 (2026-09-29): the builder links f's k to k-1 and g's/t's to k+1; genesis (-1) only at the chain's first layer (f 0; g, t n), exactly once
          kk=$(printf '%02d' "$k"); j=${ink_at[$k]}; in=${in_at[$k]}
          if [ -z "$j" ] || [ -z "$in" ]; then
              echo "layer ${pfx}_$kk.bin  NO-FIELD input_layer_k/input_sha256_decompressed"; idbad=$((idbad+1))
          elif [ "$j" = "-1" ]; then genesis_count=$((genesis_count+1))
              { [ "$in" = genesis ] && [ "$k" -eq "$gen_k" ]; } || { echo "layer ${pfx}_$kk.bin  CHAIN-BROKEN input_layer_k=-1 input=$in (genesis belongs at $(printf '%02d' "$gen_k") only)"; idbad=$((idbad+1)); }
          elif [ "$j" -ne $((k+step)) ]; then
              echo "layer ${pfx}_$kk.bin  CHAIN-BROKEN input_layer_k=$j (the builder links $kk to $(printf '%02d' $((k+step))))"; idbad=$((idbad+1))
          elif [ -n "${own_at[$j]+x}" ] && [ "${own_at[$j]}" != "$in" ]; then
              echo "layer ${pfx}_$kk.bin  CHAIN-BROKEN input_layer_k=$j input=$in own[$j]=${own_at[$j]}"; idbad=$((idbad+1))
          fi   # an unset own_at[j] is a slot that already failed above, and is counted there
      done; if [ "$genesis_count" -gt 1 ] || { [ "$genesis_count" -eq 0 ] && [ -n "${own_at[$gen_k]+x}" ]; }; then echo "layer ${pfx}  CHAIN-BROKEN genesis_count=$genesis_count (exactly one layer, $(printf '%02d' "$gen_k"), starts the chain)"; idbad=$((idbad+1)); fi   # zero genesis with that slot already failed above is counted there
      for lp in "$dir"/*_layer_[0-9][0-9].bin; do
          [ -e "$lp" ] || continue
          case "${lp##*/}" in "${pfx}"_[0-9][0-9].bin)
              [ "$((10#${lp: -6:2}))" -lt "$want" ] && continue ;; esac
          echo "layer ${lp##*/}  STRAY (not ${pfx}_00..$(printf '%02d' "$N_PAIRS"))"; idbad=$((idbad+1))
      done
      [ "$idbad" -eq 0 ] || echo "layer_identity_bad=$idbad"
      echo "layers=$layers expected=$want sidecar_match=$ok sidecar_bad=$bad tool_rc=$trc"
      if [ "$trc" -eq 0 ] && [ "$bad" -eq 0 ] && [ "$idbad" -eq 0 ] && [ "$layers" -eq "$want" ] && [ "$ok" -eq "$want" ]; then
          echo "LADDER_SHA_CHECK=OK"
      else
          echo "LADDER_SHA_CHECK=FAIL"; exit 1
      fi
    ) >>"$RAW" 2>&1; rc=$?
    row_end "$token" $rc
}

# ---- A1.1b  LADDER IDENTITY WITHOUT A FULL PASS: the BUILDER's recorded digest vs the PUBLISHED
#             n=31 registry. Reads sidecars only -- no layer bytes -- and costs 0.00 s. ----------
#
# WHY. ladder_sha_row RECOMPUTES every layer's decompressed-stream digest from the bytes and
# compares it to the sidecar beside it. That is the only check binding BYTES -> the builder's
# record, and at n=31 it costs f 38 h + g 94 h + t 40 h, each DOUBLED because the post-scan
# --atlas run re-executes Group A and the t rows (MEASURED 2026-09-14 on a 64-core storage-optimised VM).
# This row answers the DIFFERENT question a1_fsha's own comment names: identity with the
# PUBLISHED build, via runs/20260906_kc_ladders_n31/STAGE_{F,G,T}_LAYERSHA.txt -- "the archived
# ladders' --f1c5-layer-sha rows, 32 per stage, taken from these same sidecars".
#
# WHAT IT PROVES, AND WHAT IT DOES NOT. It pins sidecar own_sha256_decompressed == the published
# LOGICAL digest, per layer, BY LAYER INDEX (a set comparison would pass on transposed layers).
# It does NOT re-derive the digest from the bytes, so a layer rebuilt wrong together with a fresh
# sidecar still agrees with itself. On Path C that gap is largely closed from the other side: the
# copy-in drops the page cache and re-hashes every copied file ON the NVMe with O_DIRECT against
# digests extracted BY FILENAME from the committed tables (130/130, VERIFY_FAILURES=0). For the
# bytes to be wrong while BOTH checks pass you would need a sha256 collision.
# 🔴 THE COPY-IN COVERS f AND g ONLY -- t is not covered by the copy-in; its bytes were verified separately (STAGE_T_RAW_VERIFY.md in the n31 KC-ladders run folder, named without its path so this comment adds no fingerprint member, Q-613: 65/65 container, 32/32 logical digests), which this battery's inline pass does not repeat. (Was "t rests on this row alone"; Codex F04-020#10, FV2 D1274.)
#
# MEASURED 2026-09-14 against the live n=31 ladders: 96/96 match, position by position, 0.00 s.
ladder_identity_row(){ # ladder_identity_row ROWID TOKEN DIR LAYER_PREFIX STAGE_LETTER
    local id="$1" token="$2" dir="$3" pfx="$4" stage="$5"
    local reg="$REPO_ROOT/runs/20260906_kc_ladders_n31/STAGE_${stage}_LAYERSHA.txt"
    row_begin "$id"
    (
      echo "### ladder identity: builder sidecar own_sha256_decompressed vs the PUBLISHED n=31 registry"
      echo "### registry: $reg"
      [ -r "$reg" ] || { echo "LADDER_IDENTITY=FAIL no-registry"; exit 1; }
      want=$((N_PAIRS+1)); ok=0; bad=0; k=0
      while [ "$k" -lt "$want" ]; do
        kk=$(printf '%02d' "$k")
        sc="$dir/${pfx}_stats_${kk}.json"
        pub=$(sed -n "s|^\([0-9a-f]\{64\}\)  .*/${pfx}_${kk}\.bin\$|\1|p" "$reg" | head -1)
        own=$(sed -n 's/^ *"own_sha256_decompressed": *"\([0-9a-f]\{64\}\)".*/\1/p' "$sc" 2>/dev/null | head -1)
        if   [ ! -f "$sc" ];      then echo "layer $kk  SIDECAR-MISSING ${sc##*/}"; bad=$((bad+1))
        elif [ -z "$own" ];       then echo "layer $kk  NO-FIELD own_sha256_decompressed"; bad=$((bad+1))
        elif [ -z "$pub" ];       then echo "layer $kk  NOT-IN-REGISTRY"; bad=$((bad+1))
        elif [ "$own" = "$pub" ]; then echo "layer $kk  MATCH $own"; ok=$((ok+1))
        else echo "layer $kk  MISMATCH sidecar=$own published=$pub"; bad=$((bad+1))
        fi
        k=$((k+1))
      done
      echo "layers=$want identity_match=$ok identity_bad=$bad"
      if [ "$bad" -eq 0 ] && [ "$ok" -eq "$want" ]; then echo "LADDER_IDENTITY=OK"
      else echo "LADDER_IDENTITY=FAIL"; exit 1; fi
    ) >>"$RAW" 2>&1; rc=$?
    row_end "$token" $rc
}

# ladder_row ROWID TOKEN IDENT_ID IDENT_TOKEN DIR PREFIX STAGE -- choose the cheap or the full check.
# 🔴 THE n>=31 GATE IS ON N_PAIRS, NOT ON WHETHER THE REGISTRY EXISTS. The n=31 registry ships in
# every checkout, so "skip if absent" would have compared n=9 sidecars against n=31 digests and
# failed every layer. At n<31 the full pass is cheap and runs, and the identity row stands down.
ladder_row(){
    local id="$1" tok="$2" iid="$3" itok="$4" dir="$5" pfx="$6" stage="$7"
    # An EXPLICIT --with-laddersha is honoured under --atlas too (Codex, gpt-6-astra, F04-020#6): the
    # supplied atlas used to stand both rows down even when the reader asked for the full pass.
    if [ -n "$ATLAS_IN" ] && [ "$WITH_LADDERSHA" -eq 0 ]; then
        # 🔴 REASON STRING CORRECTED 2026-09-22 (KCR1-1b). It said the pre-scan run "already took
        # this ladder's digests". It did not: the pre-scan receipts carry
        # TR12_FSHA/GSHA/TSHA=SKIP:cost-gated, so the layer digests were NEVER computed, by any
        # run. What the pre-scan genuinely banked is the IDENTITY rows (FIDENT/GIDENT/TIDENT=PASS).
        # A skip reason that asserts work the record shows was not done is worse than no reason.
        row_skip "$id" "$tok" "SKIP:banked-pre-scan" "NOT TAKEN, here or in the pre-scan: the pre-scan (--no-scan) run stood this same row down with SKIP:cost-gated, so these layer digests have never been computed by any run. What the pre-scan DID bank is this ladder's IDENTITY ($iid=PASS against the published registry), which is the row below. Re-running the multi-day full-digest pass in the post-scan --atlas run remains declined on cost (PD-4); the cost gate is the real reason and is documented at the cost-gated branch below."
        row_skip "$iid" "$itok" "SKIP:banked-pre-scan" "ladder identity was pinned in the pre-scan run (its receipt records $itok=PASS against the published registry); this --atlas run does not re-examine that receipt. Pass --with-laddersha to take the full pass and the identity row here"
    elif [ "$N_PAIRS" -ge 31 ] && [ "$WITH_LADDERSHA" -eq 0 ]; then
        row_skip "$id" "$tok" "SKIP:cost-gated" "--f1c5-layer-sha over this ladder at n=31 is a multi-hour single-threaded decompress-and-hash pass, not a point query (MEASURED 2026-09-14: f 38 h, g 94 h, t 40 h, run serially by this script; the limit is per PROCESS, not global -- 40 concurrent processes did all 96 layers in 7 h 11 m, MEASURED 2026-09-17). Identity is pinned by $iid against the published registry instead. Pass --with-laddersha to run the full pass."
        ladder_identity_row "$iid" "$itok" "$dir" "$pfx" "$stage"
    else
        ladder_sha_row "$id" "$tok" "$dir" "$pfx"
        # 🔴 Q-683 STRONGER FIX, TAKEN 2026-09-25 (Q-782). At n>=31 under --with-laddersha the
        # identity row used to be SKIPPED with a reason admitting the registry comparison went
        # unmade. The two rows bind different things (bytes->sidecar, sidecar->PUBLISHED registry),
        # and the identity row reads sidecars only (0.00 s), so it now RUNS here too. At n<31 there
        # is no published registry for that n -- the one that ships is n=31's -- so it still stands
        # down, and the committed n=9 goldens pin the digests instead.
        if [ "$N_PAIRS" -ge 31 ]; then
            ladder_identity_row "$iid" "$itok" "$dir" "$pfx" "$stage"
        else
            row_skip "$iid" "$itok" "SKIP:full-pass-ran" "$id recomputed every layer digest from the bytes and bound each to its sidecar, and to exactly the indices 00..n (Q-782). The registry comparison this row makes is against the PUBLISHED n=31 registry, which has no rows for n=$N_PAIRS; at this n the committed golden for $id pins the digests instead. At n>=31 this row RUNS beside the full pass (Q-683, 2026-09-25); the old SKIP there, and its CORRECTED 2026-09-22 reason (Codex KCR1-1a: the full pass does NOT subsume the registry comparison), are retired."
        fi
    fi
}
ladder_row a1_fsha TR12_FSHA a1_fident TR12_FIDENT "$FDIR" f1c5_layer F

# ---- A1.0  the INDEPENDENT reading-(B) extremes oracle ------------------------------
# Q6's per-(state,choice) argmax/argmin leg is SKIPPED by the engine (the atlas schema does not
# serve it). This row exists anyway, and it is not decoration: the oracle below is the
# operational DEFINITION of reading (B), and it has already REJECTED TWO implementations
# written from the prose (2026-08-22 and 2026-08-24), which produced two different wrong
# answers. Until 2026-08-24 it existed only inside a chat transcript -- a load-bearing gate one
# lost scrollback from being unreproducible.
#
# The walk list is REGENERATED here by --kc-enum-desc, never committed: it is 1.3 MB at n=9 and
# a data file is the wrong artifact. n>9 is refused rather than attempted -- the walk count at
# n=13 is 2.06e12.
if [ "$N_PAIRS" -le 9 ] && command -v python3 >/dev/null 2>&1 && [ -f "$REPO_ROOT/verify.py" ]; then
    row_begin a1_q6_oracle
    (
      "$SOLVE" --kc-enum-desc "$FDIR" 2>/dev/null \
        | grep -E '^[0-9]+(,[0-9]+)+$' > "$WORK/q6_walks.txt"
      nw=$(wc -l < "$WORK/q6_walks.txt")
      echo "# walks regenerated by --kc-enum-desc: $nw"
      # 🔴 Q-483 (2026-09-11). That count was PRINTED AND COMPARED TO NOTHING, and the row's rc was
      # verify.py's alone -- so an --kc-enum-desc that emitted a PREFIX of the universe (or nothing
      # at all) would hand the oracle a short list, and the oracle, which only ever sees the list it
      # is given, would certify extremes over it and the row would pass. The universe size is known
      # INDEPENDENTLY of this enumeration: N_TOTAL comes from `--kc-count` on the f ladder (:283-286),
      # which counts by DP and never walks. Compared as strings -- both are canonical decimals and
      # N is 192-bit at full-31, where shell arithmetic would silently wrap. Also: an enumeration
      # that repeats a walk has the right length and the wrong content, so distinctness is checked
      # too, and every line must carry 2n hexagrams. Success output is UNCHANGED.
      fails=0
      [ "$nw" = "$N_TOTAL" ] \
        || { echo "Q6_ORACLE_FAIL	--kc-enum-desc emitted $nw walks; the f ladder counts N=$N_TOTAL -- the oracle would rule over a subset"; fails=1; }
      nu=$(sort -u "$WORK/q6_walks.txt" | grep -c .)
      [ "$nu" = "$nw" ] \
        || { echo "Q6_ORACLE_FAIL	$nw walks but only $nu distinct -- an enumeration that repeats a walk is not the universe"; fails=1; }
      nbad=$(awk -F',' -v w="$((2 * N_PAIRS))" 'NF != w {n++} END{print n+0}' "$WORK/q6_walks.txt")
      [ "$nbad" -eq 0 ] \
        || { echo "Q6_ORACLE_FAIL	$nbad walk(s) do not carry 2n=$((2 * N_PAIRS)) hexagrams"; fails=1; }
      python3 "$REPO_ROOT/verify.py" --q6-extremes-oracle "$WORK/q6_walks.txt" || fails=1
      exit $fails
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_Q6_ORACLE $rc
elif [ "$N_PAIRS" -gt 9 ]; then
    row_skip a1_q6_oracle TR12_Q6_ORACLE "SKIP:universe-too-large" \
      "the oracle enumerates every walk; that is 26,112 at n=9 and 2.06e12 at n=13 — refused, not attempted"
else
    row_skip a1_q6_oracle TR12_Q6_ORACLE "SKIP:python3-unavailable" \
      "python3 or verify.py unavailable — the independent reading-(B) oracle could not be run"
fi

# ---- A1.2  Q8 the exemplar gallery: exact-uniform draws under the pinned seed -----------------
row_begin a1_q8_super
( "$SOLVE" --kc-sample "$FDIR" "$Q8K" "$SEED" --kc-record ) >>"$RAW" 2>&1; rc=$?
cp "$RAW" "$ARTDIR/q8_super.tsv"
row_end TR12_Q8_SUPER $rc

row_begin a1_q8_c15   # Q-715: solve.c refuses an empty C15 (rc 2); the 6 h wall is the backstop for the rest
( timeout "${TR12_Q8_C15_TIMEOUT:-21600}" "$SOLVE" --kc-sample "$FDIR" "$Q8K" "$SEED" --kc-c3-max "$C3MAX" --kc-record ) >>"$RAW" 2>&1; rc=$?; [ "$rc" -eq 124 ] && echo "Q8_C15_FAIL	--kc-sample did not finish within TR12_Q8_C15_TIMEOUT=${TR12_Q8_C15_TIMEOUT:-21600}s" >>"$RAW"
cp "$RAW" "$ARTDIR/q8_c15.tsv"
row_end TR12_Q8_C15 $rc

# ---- A1.2b membership re-check of EVERY gallery draw through the independent membership path --
row_begin a1_q8_member
(
  bad=0; n=0
  while IFS=$'\t' read -r _rank _cd walk; do
      case "$_rank" in ''|*[!0-9]*) continue ;; esac
      n=$((n+1))
      # MEMBER and exit 0, both (Codex, gpt-6-astra, F04-016#2): the substitution used to discard the
      # producer's status, so MEMBER followed by a crash counted as a re-checked member.
      _m=$("$SOLVE" --kc-member "$FDIR" "$walk" 2>/dev/null); _mrc=$?
      if [ "$_mrc" -ne 0 ] || ! grep -qx 'MEMBER' <<<"$_m" || [ "$(grep -cxE 'MEMBER|NON-MEMBER' <<<"$_m")" != 1 ]; then   # Q-1161 (Codex gpt-6-astra Q835-U5 #8): and ONE verdict line; MEMBER beside NON-MEMBER is a contradiction, not a member (the a1_q2c/a1_q2d rule)
          echo "NON-MEMBER draw rank=$_rank walk=$walk (rc=$_mrc)"; bad=$((bad+1))
      fi
  done < "$ARTDIR/q8_super.tsv"
  echo "q8_member_rechecked=$n"
  echo "q8_member_failures=$bad"
  # 🔴 F-5 D11 (2026-09-08): an empty or malformed q8_super.tsv gave n=0, bad=0 and PASS -- a
  # membership re-check of nothing. The row now requires exactly Q8K draws to have been re-checked.
  short=0
  [ "$n" -eq "$Q8K" ] || { echo "Q8_MEMBER_FAIL	re-checked $n draws; the gallery must hold exactly Q8K=$Q8K"; short=1; }
  exit $(( (bad || short) ? 1 : 0 ))
) >>"$RAW" 2>&1; rc=$?
row_end TR12_Q8_MEMBER $rc

# ---- A1.2c Q8 the chi-square uniformity gate OVER THE GALLERY.  D5-02 (2026-09-05).  TR-12 section
#            Q8, QUERY_INVENTORY row Q8 and WAVE1_RUNBOOK W1-1 all promise a chi-square over 16 rank
#            buckets of the gallery draws; until this date this row ran `--kc-midn 13 --kc-chi2-samples
#            20000` -- the engine's n=13 sampler self-test on a universe it builds in-process -- whose
#            PASS attests nothing about the draws in q8_super.tsv. This is the pre-registered statistic
#            (PREREG_F_CATALOG_T1_T4 section 4): bucket = floor(16*rank/N) in EXACT integer arithmetic
#            (bc: ranks are 192-bit decimal strings at full-31, and a double bucketing is a 53-bit
#            bucketing -- the two ranks N/16-1 and N/16 straddle a bucket edge exactly and a binary64
#            puts both in bucket 1), 15 dof, bar chi2 < 37.70. chi2 = (16*S - k^2)/k with S the sum of
#            squared bucket counts; the verdict is decided in integers (100*(16S-k^2) < 3770*k), never
#            through a float. The gallery chi2 was computed once before, launcher-side on 2026-08-07
#            (20.22 over the 1000 full-31 draws); this row is the battery's own reproduction of that
#            statistic. Under the prereg's publish-regardless rule chi2 >= 37.70 is a FINDING; for a
#            REPRODUCTION battery a non-uniform exact-uniform sampler is an instrument defect, so the
#            row exits 1 on it. Pinned by scripts/d5_02_q8_chi2_gallery_gate.sh. -----------------------
row_begin a1_q8_chi2
(
  awk -F'\t' '$1 ~ /^[0-9]+$/ && $2 ~ /^cd=/ {print $1}' "$ARTDIR/q8_super.tsv" > "$WORK/q8.ranks"
  k=$(grep -c . "$WORK/q8.ranks")
  echo "# Q8 chi-square uniformity over the GALLERY ranks: 16 equal rank buckets, 15 dof (PREREG_F_CATALOG_T1_T4 §4)"
  echo "bucket_rule	floor(16*rank/N), exact integer arithmetic (bc)"
  echo "gallery_draws	$k"
  echo "requested_k	$Q8K"
  [ "$k" -gt 0 ] || { echo "Q8_CHI2_FAIL	no draw lines in q8_super.tsv"; exit 1; }
  # Every draw-shaped line is a draw (Codex, gpt-6-astra, F05-019#3): a `-1` or otherwise malformed rank
  # used to be dropped by the extraction above, and the statistic ran over the surviving subset.
  nmal=$(awk -F'\t' '$2 ~ /^cd=/ && $1 !~ /^[0-9]+$/' "$ARTDIR/q8_super.tsv" | grep -c .)
  [ "$nmal" -eq 0 ] || { echo "Q8_CHI2_FAIL	$nmal draw line(s) whose rank is not a non-negative integer"; exit 1; }
  [ "$k" = "$Q8K" ] || { echo "Q8_CHI2_FAIL	$k draws parsed, $Q8K requested -- the statistic would be over a different gallery"; exit 1; }
  # one bc process for every bucket index; bc's / at scale=0 is integer division, i.e. floor for r >= 0
  awk -v N="$N_TOTAL" '{print "(16*" $1 ")/" N}' "$WORK/q8.ranks" | BC_LINE_LENGTH=0 bc > "$WORK/q8.buckets"
  # 🔴 THE SUM OF SQUARES IS NOT AN awk INTEGER (RCQ01 F5, CONFIRMED 2026-09-09). This used to
  # accumulate S += c*c inside awk and print it with %d. Under an awk whose %d clamps to int32 --
  # busybox awk on this box, and reportedly some mawk builds -- 200,000 draws all in one bucket
  # give S = 2147483647 instead of 40000000000. Everything downstream is exact bc, so the clamp is
  # invisible: chi2 came out NEGATIVE, about -371,798, and sailed under the "chi2 < 37.70" bar. An
  # overwhelming failure of uniformity was published as PASS. gawk here does not clamp, which is
  # why it survived -- the defect is in which awk runs, and a battery must not depend on that.
  #
  # Counts are bounded by k and stay integers; only their sum of squares overflows. So awk emits
  # the histogram and bc squares and sums it.
  awk '{ b=$1+0; if ($1 !~ /^[0-9]+$/ || b<0 || b>15) bad++; else h[b]++ }
       END{ if (bad) { printf "BAD\t%d\n", bad; exit 1 }
            for (b=0;b<16;b++) printf "%d\t%d\n", b, h[b]+0 }' "$WORK/q8.buckets" > "$WORK/q8.hist" \
    || { echo "Q8_CHI2_FAIL	$(awk '$1=="BAD"{print $2}' "$WORK/q8.hist") rank(s) outside [0,N) (bucket index not in 0..15)"; exit 1; }
  echo "bucket	count"; cat "$WORK/q8.hist"
  # The counts must account for every draw. A histogram that lost or duplicated rows would give a
  # wrong chi2 that is still finite and could still pass; this makes that a FAIL, not a value.
  CSUM=$(awk '{printf "%s+", $2} END{print 0}' "$WORK/q8.hist" | BC_LINE_LENGTH=0 bc)
  [ "$CSUM" = "$k" ] || { echo "Q8_CHI2_FAIL	bucket counts sum to $CSUM, not the $k draws"; exit 1; }
  S=$(awk '{printf "%s*%s+", $2, $2} END{print 0}' "$WORK/q8.hist" | BC_LINE_LENGTH=0 bc)
  case "$S" in ''|*[!0-9]*) echo "Q8_CHI2_FAIL	sum of squared counts did not evaluate"; exit 1;; esac
  NUM=$(echo "16*$S - $k*$k" | bc)
  echo "sum_sq_counts	$S"
  echo "chi2_exact	$NUM/$k"
  # 3-place decimal, rounded half-up in integers (the ratio9 construction), never a float
  R=$(echo "(2*$NUM*1000 + $k) / (2*$k)" | bc)
  echo "chi2	$(echo "scale=3; $R/1000" | bc | sed 's/^\./0./')"
  echo "chi2_crit	37.70 (chi-square 15 dof, 99.9%; the pre-registered bar)"
  if [ "$(echo "100*$NUM < 3770*$k" | bc)" = 1 ]; then echo "Q8_CHI2_GALLERY	PASS"; exit 0; fi
  echo "Q8_CHI2_GALLERY	FINDING (chi2 >= 37.70: the exact-uniform sampler is not uniform over the gallery ranks)"
  exit 1
) >>"$RAW" 2>&1; rc=$?
cp "$RAW" "$ARTDIR/q8_chi2.txt"
row_end TR12_Q8_CHI2 $rc

# ---- A1.2d the engine's sampler self-test on its OWN n=13 universe -- plumbing, separately named
#            (D5-02). It exercises rank/unrank/member/sample on a 2.06e12-walk universe the engine builds
#            in-process, with its own chi-square over 20000 of ITS draws. It says nothing about the
#            gallery above and must never again be read as Q8's uniformity gate. ----------------------
row_begin a1_q8_midn13
( "$SOLVE" --kc-midn 13 --kc-chi2-samples 20000 ) >>"$RAW" 2>&1; rc=$?
row_end TR12_Q8_MIDN13 $rc

# ---- A1.3  Q4(a,c) the C3 census — histogram of the walk-functional cd over exact-uniform draws.
#            ESTIMATE with CI; the exact C15 count is priced and declined (the C3 counting
#            obstruction itself was dissolved 2026-07-21, lean/C3Decomposition.lean) -- D5-16. ----
row_begin a1_q4ac
(
  # --kc-record (V3B-03#9) appends a `record  m=<m>  <repr>` line after each draw. It changes
  # NOTHING about the sample: the rejection loop is not entered, kc_class_repr consumes no
  # randomness, and the draw lines are byte-identical -- the walk-level numbers below are the same
  # numbers as before. `m` is what the record-level HT column needs.
  "$SOLVE" --kc-sample "$FDIR" "$Q4ACM" "$SEED" --kc-record 2>/dev/null > "$WORK/q4.raw" || exit 1
  awk -v M="$Q4ACM" -v T="$C3MAX" '
    /^[0-9]/ { if (match($0,/cd=[0-9]+/)) { v=substr($0,RSTART+3,RLENGTH-3)+0; h[v]++; n++; if (v<=T) le++
                                            lastv=v; have=1 }
               next }
    # The record line owned by the draw above. m(k) counts the oriented walks in the record class
    # of that draw, so a walk-uniform draw hits a record with probability proportional to m and
    # 1/m is its Horvitz-Thompson weight (V4_RECORD_CONVENTION_DECISION_2026_07_14).
    $1=="record" && $2 ~ /^m=/ {
        if (!have) { printf "Q4AC_FAIL\ta record line with no preceding draw -- the sampler output is not draw/record paired\n"; bad=1; next }
        mm = substr($2,3)+0
        if (mm <= 0) { printf "Q4AC_FAIL\tdraw at cd=%d carries m=%s; 1/m is undefined\n", lastv, substr($2,3); bad=1; have=0; next }
        rec++
        if (lastv <= T) { w = 1.0/mm; wden += w; wsq += w*w; if (lastv == T) wnum += w }
        have=0; next }
    END{
      printf "# Q4(a,c) C3 census — ESTIMATE over SUPER, space=C1C2C4C5-SUPERSPACE\n"
      printf "# walk-functional units (cd_true = 2*(walk_cd+1)); threshold used T=%d\n", T
      printf "# population: orientation-explicit WALKS uniform over SUPER; mu_rec is the HT record-level companion\n"
      printf "requested_M\t%d\nrealised_M\t%d\n", M, n
      # 🔴 V3B-03#9. The HT column is only meaningful if EVERY draw was paired with its record
      # line. An unpaired stream would silently reweight a subset, so this is a precondition, not
      # a diagnostic: the row FAILS rather than publishing a fraction over draws it could not see.
      if (bad) { exit 1 }
      if (rec != n) { printf "Q4AC_FAIL\t%d record line(s) for %d draw(s) -- --kc-record did not pair one-to-one\n", rec, n; exit 1 }
      # 🔴 F-5 D11 (2026-09-08): a short or empty sample printed realised_M < requested_M and PASSED --
      # nothing tested n (and at n=0 the Wilson line divided by zero, fatal only under gawk). A census
      # over fewer draws than commanded is a different census: the row FAILS on it.
      if (n != M) { printf "Q4AC_FAIL\trealised_M %d != requested_M %d\n", n, M; exit 1 }
      printf "cd\tcount\tfraction\n"
      k=0; for (v in h) a[k++]=v+0
      for (i=0;i<k;i++) for (j=i+1;j<k;j++) if (a[j]<a[i]) { t=a[i];a[i]=a[j];a[j]=t }
      for (i=0;i<k;i++) printf "%d\t%d\t%.6f\n", a[i], h[a[i]], h[a[i]]/n
      p = (n? le/n : 0)
      # Wilson score interval, 95%
      z=1.959964; d=1+z*z/n; c=(p+z*z/(2*n))/d; hw=z*sqrt(p*(1-p)/n + z*z/(4*n*n))/d
      printf "p_hat_cd_le_T\t%.8f\n", p
      printf "wilson95_lo\t%.8f\nwilson95_hi\t%.8f\n", (c-hw<0?0:c-hw), (c+hw>1?1:c+hw)
      # F-5 D8 (2026-09-08): Q4 deliverable (a) -- mu = P_C15(cd = T) = h[T]/le, the share of the
      # C15-accepted draws sitting exactly AT the ceiling (the level of KW itself; cd_true = 776 at T = 387),
      # with a Wilson interval on le trials; and deliverable (c), a per-bin Wilson interval for the
      # histogram, as a second table so the three-column histogram above keeps its shape.
      if (le > 0) {
        mu = h[T]/le; dl=1+z*z/le; cl=(mu+z*z/(2*le))/dl; hl=z*sqrt(mu*(1-mu)/le + z*z/(4*le*le))/dl
        printf "c15_accepted_draws\t%d\n", le
        printf "mu_hat_P_C15_cd_eq_T\t%.8f\n", mu
        printf "mu_wilson95_lo\t%.8f\nmu_wilson95_hi\t%.8f\n", (cl-hl<0?0:cl-hl), (cl+hl>1?1:cl+hl)
      } else {
        printf "c15_accepted_draws\t0\nmu_hat_P_C15_cd_eq_T\tNA\nmu_wilson95_lo\tNA\nmu_wilson95_hi\tNA\n"
      }
      # 🔴 mu_rec^C15 -- THE PROMISED RECORD-LEVEL COMPANION (V3B-03#9, Fable adjudication
      # 2026-09-11). documentation/QUERY_INVENTORY.md has promised since 2026-09-06 that this row
      # would "Also emit `μ_rec^C15` via the ratified 1/m Horvitz-Thompson reweighting
      # ... and needs only --kc-record on this row -- `m` already ships". It did not: the row
      # sampled without --kc-record and emitted no record-level column at all, so the promise was
      # unimplemented in a battery that ships FROZEN by `git archive`.
      #
      # WHY THE REWEIGHTING. mu_hat above is a WALK fraction: the gallery is uniform over
      # orientation-explicit walks, and a record class k with m(k) walk realisations is therefore
      # over-represented by exactly m(k). Dividing each accepted draw by its own m recovers the
      # record-level census -- the estimand the historical ~10.11% tie share belongs to, and NOT
      # the one mu_hat measures. The two are different quantities over the same draws.
      #
      # THE TARGET THIS COLUMN CAN MISS, stated so it is falsifiable: the exhaustively-measured
      # n=9 shares in QUERY_INVENTORY are walk/C15 66.6% and record/C15 50.0%, and it records
      # that HT "recovers the exact record census to 0.2% at n=9". So mu_rec_C15_HT must land near
      # 0.500 while mu_hat lands near 0.664; a build that drops the 1/m weight reproduces 0.664
      # here and is wrong in a way this line makes visible.
      if (le > 0 && wden > 0) {
        mur = wnum/wden
        neff = (wsq > 0 ? wden*wden/wsq : 0)
        printf "c15_ht_weight_sum\t%.8f\n", wden
        printf "c15_ht_weight_sum_at_T\t%.8f\n", wnum
        printf "mu_rec_C15_HT\t%.8f\n", mur
        printf "mu_rec_ht_n_eff\t%.4f\n", neff
        if (neff > 0) {
          dr=1+z*z/neff; cr=(mur+z*z/(2*neff))/dr
          hr=z*sqrt(mur*(1-mur)/neff + z*z/(4*neff*neff))/dr
          printf "mu_rec_wilson95_lo\t%.8f\nmu_rec_wilson95_hi\t%.8f\n", (cr-hr<0?0:cr-hr), (cr+hr>1?1:cr+hr)
        } else {
          printf "mu_rec_wilson95_lo\tNA\nmu_rec_wilson95_hi\tNA\n"
        }
        printf "label_mu_rec\tESTIMATE (HT 1/m reweighting, V4_RECORD_CONVENTION_DECISION_2026_07_14): the RECORD-level companion to mu_hat above, over the same draws; the interval is Wilson at the EFFECTIVE sample size n_eff = (sum w)^2 / sum w^2, never at the draw count\n"
      } else {
        printf "c15_ht_weight_sum\t0\nc15_ht_weight_sum_at_T\t0\nmu_rec_C15_HT\tNA\nmu_rec_ht_n_eff\tNA\nmu_rec_wilson95_lo\tNA\nmu_rec_wilson95_hi\tNA\n"
        printf "label_mu_rec\tNA (no C15-accepted draw, so the record-level companion is undefined)\n"
      }
      printf "cd\tcount\twilson95_lo\twilson95_hi\n"
      for (i=0;i<k;i++) { q=h[a[i]]/n; dq=1+z*z/n; cq=(q+z*z/(2*n))/dq; hq=z*sqrt(q*(1-q)/n + z*z/(4*n*n))/dq
        printf "%d\t%d\t%.8f\t%.8f\n", a[i], h[a[i]], (cq-hq<0?0:cq-hq), (cq+hq>1?1:cq+hq) }
      printf "label\tESTIMATE-with-CI (exact C15 count PRICED AND DECLINED, TR-12 s9)\n"
    }' "$WORK/q4.raw"
) >>"$RAW" 2>&1; rc=$?
cp "$RAW" "$ARTDIR/q4_c3_hist.tsv"
row_end TR12_Q4AC $rc

# a degenerate C3 threshold would make every C15 leg silently equal to SUPER — say so out loud
FRAC_LE=$(awk -F'\t' '$1=="p_hat_cd_le_T"{print $2}' "$ARTDIR/q4_c3_hist.tsv" 2>/dev/null || echo "")
DEGEN=NO
if [ -n "$FRAC_LE" ]; then
    case "$FRAC_LE" in
        1.00000000|0.00000000) DEGEN=YES ;;
    esac
fi
say "  C3 filter at T=$C3MAX retains p_hat=${FRAC_LE:-?}  (degenerate: $DEGEN)"

# ---- A1.3b Q8's C3-rejection SUBSET, derived -- and the C15 file labelled for what it is (F-5 D9,
#            2026-09-08). QUERY_INVENTORY row Q8 (corrected 2026-09-05) records that q8_c15.tsv is NOT
#            the "~121 subset" of gallery 1: --kc-sample --kc-c3-max T rejects until it has Q8K ACCEPTED
#            draws, so it is a second C15 gallery of exactly Q8K walks, from gallery 1's SAME seeded stream (KCV R7, 2026-09-29). TR-12 §Q8 still
#            describes a subset. This row (i) checks the C15 file against that label (exactly Q8K draws,
#            every one with cd <= T) and (ii) derives the ACTUAL subset for free -- the gallery-1 draws
#            with cd <= T -- printing its size and Wilson interval beside Q4(a,c)'s p_hat. The two estimate
#            the same acceptance probability from the same seeded stream (TR12_SEED), not independently; printed, not gated. ----
row_begin a1_q8_subset
(
  fails=0
  c15n=$(awk -F'\t' '$1 ~ /^[0-9]+$/ && $2 ~ /^cd=/ {n++} END{print n+0}' "$ARTDIR/q8_c15.tsv")
  c15bad=$(awk -F'\t' -v T="$C3MAX" '$1 ~ /^[0-9]+$/ && $2 ~ /^cd=/ {if (substr($2,4)+0 > T) b++} END{print b+0}' "$ARTDIR/q8_c15.tsv")
  echo "q8_c15_label	same-stream-C15-sample	same seed and stream as q8_super.tsv, filtered by --kc-c3-max and extended until Q8K draws are ACCEPTED; its first accepted walks are q8_super's accepted walks, so the two are not independent"
  echo "q8_c15_accepted_draws	$c15n	(requested Q8K=$Q8K)"
  echo "q8_c15_draws_above_T	$c15bad"
  [ "$c15n" -eq "$Q8K" ] || { echo "Q8_SUBSET_FAIL	q8_c15.tsv holds $c15n draws, not Q8K=$Q8K"; fails=1; }
  [ "$c15bad" -eq 0 ] || { echo "Q8_SUBSET_FAIL	$c15bad C15 draws have cd > T=$C3MAX -- the rejection sampler accepted what it should reject"; fails=1; }
  awk -F'\t' -v T="$C3MAX" -v K="$Q8K" '
    $1 ~ /^[0-9]+$/ && $2 ~ /^cd=/ { n++; if (substr($2,4)+0 <= T) le++ }
    END{
      printf "q8_super_draws\t%d\n", n
      printf "q8_super_subset_cd_le_T\t%d\n", le
      if (n != K) { printf "Q8_SUBSET_FAIL\tq8_super.tsv holds %d draws, not Q8K=%d\n", n, K; exit 1 }
      p = le/n; z=1.959964; d=1+z*z/n; c=(p+z*z/(2*n))/d; hw=z*sqrt(p*(1-p)/n + z*z/(4*n*n))/d
      printf "q8_super_subset_fraction\t%.8f\n", p
      printf "q8_subset_wilson95_lo\t%.8f\nq8_subset_wilson95_hi\t%.8f\n", (c-hw<0?0:c-hw), (c+hw>1?1:c+hw)
    }' "$ARTDIR/q8_super.tsv" || fails=1
  echo "q4ac_p_hat_cd_le_T	${FRAC_LE:-NA}	(row a1_q4ac, M=$Q4ACM draws: a further run of the same seeded stream estimating the same acceptance probability; not independent of q8_super)"
  exit $fails
) >>"$RAW" 2>&1; rc=$?
cp "$RAW" "$ARTDIR/q8_c15_subset.tsv"
row_end TR12_Q8_SUBSET $rc

# ---- A1.4  Q2(b) the REL-order endpoints:  0, N-1, floor(N/2) --------------------------------
row_begin a1_q2b
(
  erc=0
  # 🔴 Q-483 (2026-09-11). This row PUBLISHED THREE WALKS AND CHECKED NEITHER. Its only failure
  # flag was the solver's EXIT STATUS, so a --kc-unrank that printed the wrong walk -- or the same
  # walk three times -- passed. The REL rank/unrank pair has an inverse that costs one extra ladder
  # descent per probe: `--kc-rank FDIR <walk>` must return the r that was unranked. That is the
  # same certificate `--kc-bracket` supplies for O3 in row a2_q2 (--kc-bracket is O3-ONLY,
  # solve.c:39061, so it cannot be used here). ⚠ THE PLAIN WALK LINE IS THE ONE THAT ROUND-TRIPS,
  # not the `record` line: measured 2026-09-11 at n=9, r=0 -> the plain line ranks 0 and the
  # `record m=32` line ranks 21, because the record form is a different representative of the
  # orbit. The solver's output is captured and cat'd rather than written straight to the row
  # stream so the walk can be read back; the bytes and their order are unchanged (both streams
  # still share one file description), so scripts/tr12_expected/n9/a1_q2b.txt does not move.
  for R in 0 "$N_MINUS_1" "$N_HALF"; do
      echo "### REL unrank r=$R"
      "$SOLVE" --kc-unrank "$FDIR" "$R" --kc-record > "$WORK/q2b_probe.out" 2>&1 || erc=1
      cat "$WORK/q2b_probe.out"
      w=$(grep -E '^[0-9]+(,[0-9]+)+$' "$WORK/q2b_probe.out" | head -1)
      nf=$(printf '%s' "$w" | awk -F',' '{print NF}')
      if [ -z "$w" ] || [ "${nf:-0}" -ne "$((2 * N_PAIRS))" ]; then
          echo "Q2B_FAIL	r=$R published no walk of 2n=$((2 * N_PAIRS)) hexagrams (got ${nf:-0})"; erc=1
      else
          "$SOLVE" --kc-rank "$FDIR" "$w" > "$WORK/q2b_rank.out" 2>/dev/null || erc=1
          rr=$(grep -E '^[0-9]+$' "$WORK/q2b_rank.out" | tail -1)
          [ "$rr" = "$R" ] \
            || { echo "Q2B_FAIL	rank(unrank($R)) = ${rr:-<none>} -- the REL pair is not an inverse at this rank"; erc=1; }
      fi
  done
  exit $erc
) >>"$RAW" 2>&1; rc=$?
row_end TR12_Q2B $rc

# ---- A1.5/A1.6  the FIRST^C15 / LAST^C15 witness requirement ---------------------------------
# 🔴 Q-487 (2026-09-11, R5 item 4). BOTH ROWS RECORDED PASS ON AN ENUMERATION THAT EMITTED ZERO
# WALKS. Their only failure flag was the solver's EXIT STATUS, and an enumeration that finds
# nothing exits 0. Measured at n=9 against the real binary:
#     --kc-enum      FDIR --kc-c3-max 0 --kc-limit 1  ->  "[kc] enumerated 0 walk(s) (C3 in-path)"  rc 0
#     --kc-enum-desc FDIR --kc-c3-max 0 --kc-limit 1  ->  "... 0 walk(s) ... (descending)"          rc 0
# At n=31 the golden is MINTED from whatever was emitted (--mint-missing), so an n=31-only pruning
# defect that suppresses every candidate -- or a wrong C3 threshold plumbed into the row -- would
# publish an EMPTY FIRST^C15 / LAST^C15 as TR12_Q2C=PASS / TR12_Q2D=PASS. The battery ships FROZEN
# by `git archive` at launch, so this had to land before the run to make the run's own verdict honest.
#
# WHAT THIS CHECKS AND WHAT IT DOES NOT. Extremality is NOT established here. ⚠ IT IS NOT
# UNCHECKABLE -- B32's limit was read too widely and this text said so until 2026-09-11.
# WHAT IS TRUE: extremality IS decidable, and this gate does not decide it. (a) A SUFFICIENT
# certificate, one call: if the emitted walk is in F = {cd <= T} and `--kc-rank` returns 0, it is
# min SUPER and therefore min F. Symmetric at N-1 for LAST. (b) A GENERAL EXACT certificate:
# w = min F iff w is in F and every u with rank(u) < rank(w) has cd(u) > T -- decidable in
# rank(w) `--kc-unrank` + `--kc-profile` calls, and it is a SECOND IMPLEMENTATION of the
# enumerator's claim (unrank+profile against the in-path C3 pruner). MEASURED on the real engine:
# `--kc-enum` emits in `--kc-rank` order and `--kc-enum-desc` in reverse; at n=9, T=31 gives
# rank 0 (0 calls), T=28 gives rank 88 and all 88 predecessors have cd>28 -- CERTIFIED; LAST at
# T=28 certified over 864 successors. At n=31 with T=387 the banked C3 acceptance rate is ~0.121,
# so rank(FIRST^C15) is geometric with mean ~8 and the certificate costs ~8 calls.
# IT IS POST-HOC: the walk and the f ladder are both retained, so it runs AFTER the run and is
# NOT frozen. It is not done here.
# What
# is checked is that a walk was emitted at all, that the structure calls it a member, and that it
# honours the row's own C3 bound. Today none of the three is checked. Do not read this gate as
# evidence that the emitted walk is the least (resp. greatest) one.
#
# THE ABORT BOUND. QUERY_INVENTORY.md:233,433 promised "abort-and-report if >10^6 backtracks";
# `grep -i backtrack` finds no such mechanism in solve.c or in this driver -- the safeguard was
# documented and never built. A backtrack counter is an engine change; the honest equivalent that
# does not re-open solve.c is a WALL-CLOCK bound with a loud token. The row sits in Group A1, which
# runs BEFORE the scan, so the bound costs at most its own budget and never the scan's wall.
# 6 h, chosen ABOVE the 1.0-3.0 h budgeted for the whole of Group A (KC_RUN_COST_PLAN.md) so it can
# never fire on a plan-conforming run. It is a backstop against an unbounded search, NOT a budget
# check: a row running long but finishing is not what this catches. Operator-overridable.
Q2_ENUM_TIMEOUT="${TR12_Q2_ENUM_TIMEOUT:-21600}"

# --- BEGIN kc_first_last_witness (extracted and executed by scripts/q2_witness_gate.sh) ---
kc_first_last_witness() {
    local tok="$1" out="$2" erc=0 w nf cd nw
    # 🔴 KCP2 §4. `head -1` checks the FIRST walk line while the row `cat`s the WHOLE output, so if
    # the engine ever emitted two plain walks both would be PUBLISHED and only one CHECKED.
    # Unreachable from the shipped row today -- `--kc-limit 1` prints exactly one and `--kc-enum`
    # rejects `--kc-record`, both measured -- but "the caller currently passes a flag that makes it
    # safe" is not a property of this function, and this function is what the gate extracts.
    nw=$(grep -cE '^[0-9]+(,[0-9]+)+$' "$out")
    if [ "${nw:-0}" -gt 1 ]; then
        echo "${tok}_FAIL	the enumeration emitted ${nw} walk lines; this row publishes all of them and can check only one"
        return 1
    fi
    w=$(grep -E '^[0-9]+(,[0-9]+)+$' "$out" | head -1)
    nf=$(printf '%s' "$w" | awk -F',' '{print NF}')
    if [ -z "$w" ] || [ "${nf:-0}" -ne "$((2 * N_PAIRS))" ]; then
        echo "${tok}_FAIL	no walk of 2n=$((2 * N_PAIRS)) hexagrams was emitted (got ${nf:-0} field(s)) -- this row cannot publish an extremal walk it did not find"
        return 1
    fi
    local _kcm _kcmrc _kcp _kcprc; _kcm=$("$SOLVE" --kc-member "$FDIR" "$w" 2>/dev/null); _kcmrc=$?; [ "$_kcmrc" -eq 0 ] && grep -qx 'MEMBER' <<<"$_kcm" \
      && [ "$(grep -cxE 'MEMBER|NON-MEMBER' <<<"$_kcm")" = 1 ] || { echo "${tok}_FAIL	--kc-member does not call the emitted walk a member of this f ladder (rc=$_kcmrc; Q-963: MEMBER and rc 0, both)"; erc=1; }
    _kcp=$("$SOLVE" --kc-profile "$FDIR" "$GDIR" "$w" 2>/dev/null); _kcprc=$?; cd=$(printf '%s\n' "$_kcp" \
           | grep -oE '(^|[[:space:]])cd=[^[:space:]]*' | sed 's/^[[:space:]]*cd=//'); [ "$(grep -c . <<<"$cd")" -le 1 ] || cd="several:$(tr '\n' ' ' <<<"$cd")"; [ "$_kcprc" -eq 0 ] || cd="rc=$_kcprc"   # FV2 D1281/D1282 (Codex F05-002#9/#10): one MEMBER verdict; one whole cd=<digits> token   # Q-963 (batch 48; Codex Q835 R7): the profile's status was lost through `sed | head`
    case "${cd:-}" in
        ''|*[!0-9]*) echo "${tok}_FAIL	--kc-profile printed no numeric cd for the emitted walk (got '${cd:-<none>}')"; erc=1 ;;
        *) [ "$cd" -le "$C3MAX" ] \
             || { echo "${tok}_FAIL	cd=$cd exceeds this row's own C3MAX=$C3MAX -- the emitted walk does not satisfy the constraint the row enumerated under"; erc=1; } ;;
    esac
    return $erc
}
# --- END kc_first_last_witness ---

# ---- A1.5  Q2(c) FIRST^C15 — the in-order-least C3-passing walk (REL order) -------------------
# 🔴 SKIPPED BY DEFAULT since 2026-09-16.  Set TR12_RUN_Q2_ENUM=1 to run it anyway.
# MEASURED on the full n=31 f ladder (64-core storage-optimised VM, binary a253828b, 2026-09-16):
#   * --kc-enum emits in --kc-rank order at 125,000 walks/s (500,000 walks in 4 s).
#   * cd is STRONGLY AUTOCORRELATED in rank order.  REL ranks 0..19 are 20 DISTINCT walks
#     (sha-checked distinct) that ALL carry cd=787.  The A1.5 header's "rank(FIRST^C15) is
#     geometric with mean ~8" assumed C3 acceptance is i.i.d. ACROSS RANK.  That assumption is
#     FALSE, and it is why this row was budgeted at minutes and then ran past six hours.
#   * 36 random ranks below 10^18 gave ZERO with cd<=387 (per-bin minima 767 / 739 / 599).
#     The first passing sample appears near rank 5.1e29 (cd=355).
#   * At the measured emission rate, reaching rank 10^18 is ~2.5e5 years; 10^29 is ~1e17 years.
#     No budget reaches it, and neither does more parallelism: kc_enum_rec (solve.c:21415) is a
#     plain recursive DFS with no OpenMP, so 64 idle cores buy exactly nothing.
# ⚠ THIS IS A BOUND, NOT A PROOF OF NON-EXISTENCE, and the row must not be recorded as one.
#   Walks with cd<=387 are COMMON: 30 uniform-random ranks gave 4 (13.3%, min cd 355), agreeing
#   with this run's own measured C3 retention p_hat=0.12093700.  They exist in quantity; they are
#   simply not reachable IN ORDER from rank 0.  A 6 h wall-clock abort is a bound on the search,
#   never evidence about the object.
# 🔴 SCOPED TO n>=31 (2026-09-18). The gate above was UNCONDITIONAL when it landed, and that was
# wrong in a way the n=9 gate catches: at n<31 these rows COMPLETE in seconds and diff against
# scripts/tr12_expected/n9/a1_q2c.txt and a1_q2d.txt, which are committed goldens. An
# unconditional skip orphans both goldens and silently moves the n=9 skip set, without the
# _EXPECTED_SKIPS.txt re-stamp that file's own header requires in the same commit.
# The infeasibility measured below is a property of THE n=31 LADDER, not of the query.
if [ "${TR12_RUN_Q2_ENUM:-0}" = 1 ] || [ "${N_PAIRS:-0}" -lt 31 ]; then
row_begin a1_q2c
(
  erc=0
  # Captured rather than written straight to the row stream so the walk can be read back; the
  # bytes and their order are unchanged (a1_q2c.txt does not move). Same idiom as a1_q2b.
  timeout "$Q2_ENUM_TIMEOUT" "$SOLVE" --kc-enum "$FDIR" --kc-c3-max "$C3MAX" --kc-limit 1 \
      > "$WORK/q2c_probe.out" 2>&1; src=$?
  cat "$WORK/q2c_probe.out"
  if [ "$src" -eq 124 ]; then
      echo "Q2C_FAIL	--kc-enum did not finish within TR12_Q2_ENUM_TIMEOUT=${Q2_ENUM_TIMEOUT}s"; erc=1
  else
      [ "$src" -eq 0 ] || erc=1
      kc_first_last_witness Q2C "$WORK/q2c_probe.out" || erc=1
  fi
  exit $erc
) >>"$RAW" 2>&1; rc=$?
row_end TR12_Q2C $rc
else
    row_skip a1_q2c TR12_Q2C "SKIP:timeout-6h-unbounded-search" "in-order enumeration does not reach a cd<=387 walk: 36 random ranks below 10^18 gave zero, first passing sample near rank 5.1e29, ~2.5e5 years at the measured 125,000 walks/s, and --kc-enum is single-threaded. A BOUND, NOT a proof of non-existence -- such walks are common (13.3% of uniform-random ranks, min cd 355). Set TR12_RUN_Q2_ENUM=1 to attempt it."
fi

# ---- A1.6  Q2(d) LAST^C15 — the in-order-greatest C3-passing walk.  --kc-enum-desc has landed;
#            its n=9 exhaustive gate ran in row a0_gates and carries a KEY=value token. ---------
if { [ "${TR12_RUN_Q2_ENUM:-0}" = 1 ] || [ "${N_PAIRS:-0}" -lt 31 ]; } && "$SOLVE" --kc-enum-desc "$FDIR" --kc-limit 1 >/dev/null 2>&1; then
    row_begin a1_q2d
    (
      erc=0
      timeout "$Q2_ENUM_TIMEOUT" "$SOLVE" --kc-enum-desc "$FDIR" --kc-c3-max "$C3MAX" --kc-limit 1 \
          > "$WORK/q2d_probe.out" 2>&1; src=$?
      cat "$WORK/q2d_probe.out"
      if [ "$src" -eq 124 ]; then
          echo "Q2D_FAIL	--kc-enum-desc did not finish within TR12_Q2_ENUM_TIMEOUT=${Q2_ENUM_TIMEOUT}s"; erc=1
      else
          [ "$src" -eq 0 ] || erc=1
          kc_first_last_witness Q2D "$WORK/q2d_probe.out" || erc=1
      fi
      exit $erc
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_Q2D $rc
else
    # 🔴 TWO DIFFERENT REASONS, AND CONFLATING THEM PUBLISHES A FALSEHOOD (fixed 2026-09-16).
    # This else-branch used to say only "this binary does not accept it". Once A1.5's gate was
    # added above, the branch is ALSO taken when the binary accepts --kc-enum-desc perfectly well
    # and TR12_RUN_Q2_ENUM is simply unset -- which is the DEFAULT. A reviewer who runs
    # `solve --kc-enum-desc` sees it work and catches the row lying about its own reason.
    # 🔴 THE BINARY IS TESTED FIRST, because it is the only cause that is true regardless of n
    # (corrected 2026-09-18). Ordering this the other way round -- gating on TR12_RUN_Q2_ENUM
    # first -- makes a binary that genuinely lacks --kc-enum-desc report the n=31 FEASIBILITY
    # bound instead, which is a capability gap wearing an infeasibility result's clothes. That is
    # the same conflation bc372f3c was written to remove; it must not reappear here.
    if ! "$SOLVE" --kc-enum-desc "$FDIR" --kc-limit 1 >/dev/null 2>&1; then
        row_skip a1_q2d TR12_Q2D "PENDING:--kc-enum-desc" "PENDING:--kc-enum-desc — this binary does not accept it"
    else
        row_skip a1_q2d TR12_Q2D "SKIP:timeout-6h-unbounded-search" "same bound as a1_q2c: at n=$N_PAIRS, in-order enumeration does not reach a cd<=387 walk (36 random ranks below 10^18 gave zero; first passing sample near rank 5.1e29; ~2.5e5 years at the measured 125,000 walks/s; --kc-enum-desc is single-threaded). A BOUND, NOT a proof of non-existence. The binary DOES accept --kc-enum-desc; set TR12_RUN_Q2_ENUM=1 to attempt it."
    fi
fi

# ---- A1.7  Q1(b) the REL-order second coordinate.  A DIFFERENT order from O3; labelled. ------
row_begin a1_q1b
( echo "order=REL (reverse-exit-lex; NOT O3 — never conflate the two)"
  echo -n "rel_rank($ANCHOR_LABEL)="; "$SOLVE" --kc-rank "$FDIR" "$ANCHOR" ) >>"$RAW" 2>&1; rc=$?
row_end TR12_Q1B $rc

# ---- A1.8  V3 the REL rank spectrum on a systematic grid r = i*floor(N/K) ---------------------
#            NOTE at full-31 this is the measured 31.4 min row and each --kc-unrank pays its own
#            cold descent; there is no batch flag, so the loop below IS the inventory's command.
row_begin a1_v3
(
  step=$(echo "$N_TOTAL / $V3K" | bc)
  echo "# V3 REL grid: K=$V3K  step=floor(N/K)=$step"
  echo -e "i\tr\twalk"
  erc=0; i=0
  while [ "$i" -lt "$V3K" ]; do
      R=$(echo "$i * $step" | bc)
      # the PRODUCER's status, not the pipeline's last stage (Codex, gpt-6-astra, F04-020#2): with pipefail
      # off, `| head -1` answered for --kc-unrank, so 32 failing calls that printed their walks matched the golden.
      "$SOLVE" --kc-unrank "$FDIR" "$R" > "$WORK/v3u.out" 2>/dev/null || erc=1
      W=$(grep -E '^[0-9]+(,[0-9]+)+$' "$WORK/v3u.out" | head -1)
      [ -n "$W" ] || { echo "MISSING r=$R"; erc=1; }
      printf '%d\t%s\t%s\n' "$i" "$R" "$W"
      i=$((i+1))
  done
  exit $erc
) >>"$RAW" 2>&1; rc=$?
cp "$RAW" "$ARTDIR/v3_rel_grid.tsv"
row_end TR12_V3_TSV $rc

# ---- A1.9  Q5 functional extremals.  --kc-extremal has landed (in-memory v1, n<=22), so the
#            reduced universes run it for free.  At full-31 it is SCAN-class per functional and
#            §7 rules wave 3 NOT BUDGETED — it stays skipped unless --wave3 is passed. ---------
_PYS_Q5=$(py_import_state solve); if [ "$N_PAIRS" -ge 31 ] && [ "$WAVE3" -eq 0 ]; then
    # 🔴 CODEX R5 FINDING 5 (2026-09-11). This said "Pass --wave3 to run it anyway", which is an
    # instruction that CANNOT WORK at n=31 and it is published in the battery an operator reads.
    # Control-flow proof, verified here: kc_open returns OUT-OF-CORE whenever n > KC_MEM_MAX_PAIRS
    # (solve.c:20994, reached via the kc_open wrapper at :20999), and kc_extremal_main refuses an out-of-core f ladder immediately
    # (solve.c:38231) -- BEFORE the invariance gate, the extremal DP, the null-vs-g check, the
    # witness and the certificate: "v1 is IN-MEMORY ONLY ... the streaming, eviction-resumable OOC
    # extremal builder is a SEPARATE, UNBUILT item ... it is the full-31 enabler". So --wave3 at
    # n=31 exits 2 with that diagnostic and computes nothing. The refusal is correct and loud; the
    # DESCRIPTION was wrong, and "not budgeted" and "cannot run" are different facts about what
    # ships. Budget is an operator decision; an unbuilt builder is not.
    row_skip a1_q5 TR12_Q5 "SKIP:wave3-not-budgeted" "wave3-not-budgeted (§7 operator ruling): one full Stage-F-shaped pass per functional, several machine-hours each. NOTE: --wave3 does NOT enable this at n=31 -- the extremal builder is IN-MEMORY ONLY (the kc_open call and its out-of-core refusal, solve.c:38230-38231) and an n=31 f ladder always opens out-of-core (n > KC_MEM_MAX_PAIRS, :20994), so --wave3 exits 2 and computes nothing. The OOC extremal builder is unbuilt; budget is not the only gate."
elif ! "$SOLVE" --kc-extremal list >/dev/null 2>&1; then
    row_skip a1_q5 TR12_Q5 "PENDING:--kc-extremal" "PENDING:--kc-extremal — this binary does not accept it"
elif [ -f "$REPO_ROOT/solve.py" ] && [ "$_PYS_Q5" = BROKEN ]; then row_broken a1_q5 TR12_Q5 "import solve"   # Q-983; FV2 D1295: one probe for both arms
elif ! command -v python3 >/dev/null 2>&1 || [ ! -f "$REPO_ROOT/solve.py" ] || [ "$_PYS_Q5" != PRESENT ]; then
    # 🔴 THE ROW SKIPS RATHER THAN RUNS WITHOUT THE SECOND LANGUAGE. The KC-X module header makes
    # the solve.py re-check a SHIPPING CONDITION of every Q5 number ("no Q5 number ships without
    # it"), so a run that produces the numbers and cannot re-check them has not reproduced the
    # row -- it has produced an unshippable artifact. Announcing that as a skip is the honest
    # verdict; announcing it as a pass would be the exact defect this battery exists to prevent.
    row_skip a1_q5 TR12_Q5 "SKIP:python3-unavailable" \
      "python3+solve.py unavailable — the TR-12 Q5 two-language obligation (solve.py --kc-x-recheck) cannot be discharged, so the extremal numbers are not shippable and the row is NOT run"
else
    row_begin a1_q5
    (
      erc=0
      # Every run writes a certificate, and solve.py re-evaluates every one of them below. This
      # is the TR-12 §Q5 TWO-LANGUAGE OBLIGATION, landed 2026-09-10 (N2; Codex KCQ03 #1, Fable
      # review 2026-09-09 F2). Before that date the registry's py_ref column named three solve.py
      # functions that did not exist and no artifact in the tree performed the check at all.
      CERTDIR="$WORK/q5certs"; rm -rf "$CERTDIR"; mkdir -p "$CERTDIR" || erc=1
      "$SOLVE" --kc-extremal list || erc=1
      for f in $("$SOLVE" --kc-extremal list 2>/dev/null | awk -F'\t' 'NR>1 && $1 !~ /^#/ && $1 !~ /=/ && $1!="" {print $1}'); do
          for dir in max min; do
              echo "### $f $dir"
              cert="$CERTDIR/$(printf '%s' "$f" | tr -c 'A-Za-z0-9_' '_')_$dir.json"
              "$SOLVE" --kc-extremal "$f" "$FDIR" "$dir" --kc-witness --kc-gdir "$GDIR" \
                       --kc-json "$cert" ; frc=$?
              echo "### $f $dir rc=$frc"
              # posyang0 is the negative control: it MUST trip KC_EXTREMAL_INVARIANT=no and exit
              # non-zero. Any other functional exiting non-zero is a real failure.
              if [ "$f" = "posyang0" ]; then
                  [ "$frc" -eq 0 ] && { echo "CONTROL-DID-NOT-TRIP: posyang0 passed the invariance gate"; erc=1; }
              else
                  [ "$frc" -ne 0 ] && erc=1
              fi
          done
      done
      # The second language. solve.py re-evaluates Phi on each printed witness from its OWN
      # formulas (_dist_multiset / _boundary_distances / _yang_count) and requires it to equal
      # the certificate's extreme_value AND witness_value. KC_X_PYCHECK=ERROR (nothing was
      # re-checked) fails the row exactly like KC_X_PYCHECK=FAIL: a check that measured nothing
      # must never read as agreement.
      echo "### two-language re-check (solve.py --kc-x-recheck)"
      ( cd "$REPO_ROOT" && PYTHONPATH="$REPO_ROOT" python3 solve.py --kc-x-recheck \
            "$CERTDIR"/*.json ) ; prc=$?
      echo "### two-language re-check rc=$prc"
      [ "$prc" -eq 0 ] || erc=1
      exit $erc
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_Q5 $rc
fi

# ================================================================================================
# GROUP A2 — f + g mounted.   Q3 / Q3-reader / EW-1 / V4 are PRE-SCAN (QUERY_INVENTORY §6).
# ================================================================================================
group "GROUP A2 — f + g mounted (still pre-scan)"

# A2.0  the g-layer shas, cross-checked against the builder's sidecars (F-5 R2; see a1_fsha).
ladder_row a2_gsha TR12_GSHA a2_gident TR12_GIDENT "$GDIR" g_layer G

# ---- A2.2  Q1 the H3b rank certificate: rank/unrank roundtrip + the r-1/r/r+1 bracket ---------
row_begin a2_q1
( "$SOLVE" --kc-o3-cert "$FDIR" "$GDIR" "$ANCHOR" --kc-cert-out "$ARTDIR/q1_rank.json" \
  && echo "### certificate JSON" && cat "$ARTDIR/q1_rank.json" ) >>"$RAW" 2>&1; rc=$?
row_end TR12_Q1 $rc

# ---- A2.2b Q1 THE LABELING THEOREM — the engineering gate. Q-394 item (1), QUERY_INVENTORY §9.1.
# rank_O3(KW) is ALGEBRAICALLY FORCED to 0 at full-31: the labels ARE the KW pair table, so KW is
# the smallest object by construction. That makes any rarity or "serial number" statement about KW
# under O3 meaningless — a theorem about the labelling, not a fact about the sequence.
#
# 🔴 SO THE GATE IS AN ENGINEERING ONE, NOT A FINDING. At full-31 the three decomposition fields
# must ALL be 0; anything else is a ranker or pair-table defect and must be caught before any
# number is published. At n=9 the labels are NOT anchor-derived, so the same theorem predicts a
# NON-zero triple — the committed fixture 13056/12960/96. Asserting zeros at n=9 would be asserting
# the theorem where it does not apply.
# Reads the certificate a2_q1 already wrote; no second --kc-o3-cert run.
if [ -s "$ARTDIR/q1_rank.json" ] && command -v python3 >/dev/null 2>&1; then
  row_begin a2_q1_labeling
  ( python3 - "$ARTDIR/q1_rank.json" "$N_PAIRS" "$N_HALF" <<'PYQ1'
import json, sys
d = json.load(open(sys.argv[1])); n = int(sys.argv[2])
r  = int(d["rank3"]); c = int(d["class_first_rank3"]); o = int(d["orient_idx"])
exp = (0, 0, 0) if n >= 31 else {9: (13056, 12960, 96)}.get(n)
print("n\t%d" % n)
print("rank3\t%d\nclass_first_rank3\t%d\norient_idx\t%d" % (r, c, o))
# 🔴 2026-09-11 (H-2): this row used to FAIL at every reduced n except 9 -- "no pinned expectation". But
# below n=31 the anchor IS unrank_O3(floor(N/2)) (the ANCHOR block above), so rank3 == floor(N/2) is known
# a priori at EVERY reduced n: a rank/unrank roundtrip, derived rather than minted. Silent on success, so
# the n=9 golden does not move; class_first_rank3/orient_idx stay pinned only where a fixture exists.
if n < 31:
    nhalf = int(sys.argv[3])
    if r != nhalf:
        print("Q1_LABELING_FAIL\trank3 %d != floor(N/2) %d -- the anchor is unrank_O3(floor(N/2)), so the rank/unrank roundtrip failed" % (r, nhalf)); sys.exit(1)
if exp is None:
    print("expected\trank3 == floor(N/2) == %d\t(n=%d has no class/orient fixture: the roundtrip and the decomposition are checked, class_first_rank3/orient_idx are recorded)" % (r, n))
else:
    print("expected\t%d/%d/%d\t(%s)" % (exp[0], exp[1], exp[2],
      "the labeling theorem: anchor-derived labels force rank 0" if n >= 31
      else "n<31: labels are NOT anchor-derived, so the theorem predicts a non-zero rank"))
if r != c + o:
    print("Q1_LABELING_FAIL\trank3 != class_first_rank3 + orient_idx (%d != %d + %d)" % (r, c, o)); sys.exit(1)
print("decomposition\tOK\trank3 == class_first_rank3 + orient_idx")
if exp is not None and (r, c, o) != exp:
    print("Q1_LABELING_FAIL\tgot %d/%d/%d, expected %d/%d/%d" % (r, c, o, exp[0], exp[1], exp[2])); sys.exit(1)
if n >= 31:
    # F-5 D7 (2026-09-08): the vacuity, STATED in the artifact and CHECKED. rank 0 is a property of the
    # labels (QUERY_INVENTORY 9.1), not a finding about King Wen; the certificate must agree that the
    # anchor has no predecessor, and row a2_q2 checks unrank_O3(0) == the anchor byte-for-byte.
    pr = d.get("neighbor_prev_rank")
    print("neighbor_prev_rank\t%s" % pr)
    if pr != "NONE":
        print("Q1_LABELING_FAIL\trank3 == 0 but neighbor_prev_rank is %r, not NONE" % (pr,)); sys.exit(1)
    print("vacuity\tunrank_O3(0) = King Wen by the labeling theorem: the O3 order is built from KW's own pair table, so rank 0 says nothing about KW's rarity")
print("Q1_LABELING\tOK")
PYQ1
  ) >>"$RAW" 2>&1; rc=$?
  row_end TR12_Q1_LABELING $rc
else
  row_skip a2_q1_labeling TR12_Q1_LABELING "SKIP:no-cert-json" "rides a2_q1's --kc-o3-cert output, which was not produced"
fi

# ---- A2.2c Q1 THE LABELING THEOREM — EXECUTED, not argued. The audit's F1 objected that "a
# verifier that cannot show rank 0 on the relabeled universe has not tested the claim", and until
# 2026-09-06 the public tree had no such verifier: the demonstration lived in a script outside this
# repository, which makes a published theorem unreproducible by its readers.
# The oracle ranks ONE anchor under THREE labelings of the same order family over the fully
# enumerated universe, and fails in BOTH directions — change the fixture triple and O3 fails;
# change the relabeling and O3-KW9 stops being 0.
# n>9 is refused rather than attempted: 26,112 walks at n=9, 2.06e12 at n=13.
# 🔴 Q-461 (2026-09-24): n<9 is refused too, BY NAME. This guard used to read `-le 9`, so a
# `--n9 --pairs 7` run handed verify.py a universe its oracle has no fixture for. The oracle pins
# the universe size (26,112) and the three pre-registered rank triples at n=9 ONLY, and refuses
# anything else ("no pinned universe size for n=7"). That refusal surfaced here as
# TR12_Q1_RELABEL=FAIL, and the pre-scan failure then stood the whole of Groups B and C down. The
# row's reach is now exactly the oracle's: n=9 runs, and any other n is a named SKIP.
if [ "$N_PAIRS" -ne 9 ]; then
  if [ "$N_PAIRS" -gt 9 ]; then
    row_skip a2_q1_relabel TR12_Q1_RELABEL "SKIP:universe-too-large" \
      "the oracle ranks the anchor under three labelings over EVERY walk; that is 26,112 at n=9 and 2.06e12 at n=13 — refused, not attempted. The theorem is about the labels, so a miniature universe demonstrates it."
  else
    row_skip a2_q1_relabel TR12_Q1_RELABEL "SKIP:oracle-pinned-at-n9-only" \
      "verify.py --q1-labeling-oracle pins its universe size (26,112 walks) and its three pre-registered rank triples at n=9 only, and refuses n=$N_PAIRS. There is nothing to diff at this n, so the row is not attempted. The labeling theorem is demonstrated at n=9 (run --n9 without --pairs)."
  fi
elif command -v python3 >/dev/null 2>&1 && [ -f "$REPO_ROOT/verify.py" ] && [ -n "$ANCHOR" ]; then
  row_begin a2_q1_relabel
  (
    "$SOLVE" --kc-enum-desc "$FDIR" 2>/dev/null \
      | grep -E '^[0-9]+(,[0-9]+)+$' > "$WORK/q1_walks.txt"
    python3 "$REPO_ROOT/verify.py" --q1-labeling-oracle "$WORK/q1_walks.txt" --q1-anchor "$ANCHOR"
  ) >>"$RAW" 2>&1; rc=$?
  row_end TR12_Q1_RELABEL $rc
else
  # n=9, but python3, verify.py or the anchor is missing. Until 2026-09-24 this case printed the
  # universe-too-large reason, which is false at n=9.
  row_skip a2_q1_relabel TR12_Q1_RELABEL "SKIP:oracle-unavailable" \
    "the n=9 labeling oracle needs python3, verify.py and the anchor walk; at least one is absent here"
fi

# ---- A2.3  Q3 the 31-step rarity profile via the O3 descent trace + neighbour bracket ---------
row_begin a2_q3
( "$SOLVE" --kc-o3-rank "$FDIR" "$GDIR" "$ANCHOR" --kc-trace --kc-bracket ) >>"$RAW" 2>&1; rc=$?
cp "$RAW" "$ARTDIR/q3_profile.txt"
grep '^#o3-trace' "$ARTDIR/q3_profile.txt" > "$ARTDIR/q3_profile.tsv" 2>/dev/null || true
row_end TR12_Q3 $rc

# ---- A2.3a Q3's C15 companion -- WITHDRAWN, and said so here (F-5 D14, 2026-09-08). TR-12 §Q3 withdrew
#            the "sampled per-step C3-pass corrections" on 2026-09-05 (QSET finding 2): no commanded path
#            produces it, and --kc-profile refuses --kc-c3-max (solve.c: "[kc-profile] --kc-c3-max is not
#            accepted here"). Until this date the battery had no row for it, so VERDICTS.txt could not tell
#            a ruled withdrawal from a forgotten leg. Named skip; NOT aggregated into TR12_Q3, which attests
#            the SUPER trace that IS commanded. -----------------------------------------------------------
row_skip a2_q3_c15 TR12_Q3_C15 "SKIP:withdrawn-2026-09-05" "WITHDRAWN 2026-09-05 (TR-12 §Q3, QSET finding 2): the C15 companion of the rarity profile has no instrument -- --kc-profile refuses --kc-c3-max and no commanded path produces per-step C3-pass corrections; every Q3 number is over the SUPER space"

# ---- A2.3b Q3 cross-instrument: --kc-profile recomputes the same profile by an independent
#            path and emits exact rationals (p_num/p_den) plus the alternatives at each step. ---
if "$SOLVE" --kc-profile "$FDIR" "$GDIR" "$ANCHOR" >/dev/null 2>&1; then
    row_begin a2_q3_profile
    ( "$SOLVE" --kc-profile "$FDIR" "$GDIR" "$ANCHOR" --kc-tsv "$ARTDIR/q3_profile_exact.tsv" --kc-alts ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_Q3_PROFILE $rc
else
    row_skip a2_q3_profile TR12_Q3_PROFILE "PENDING:--kc-profile" "PENDING:--kc-profile — this binary does not accept it"
fi

# ---- A2.4  Q3 READER arithmetic.  QUERY_INVENTORY §3.2: the engine printing
#            "product(p_i)=1/N EXACT" is the ENGINE attesting.  TR-12 §R step 7 wants the READER
#            to redo it.  Prod_i (p_num_i / p_den_i) = 1/N telescopes iff
#                p_den_1 == N,   p_den_i == p_num_{i-1} for i>1,   p_num_n == 1
#            — three exact integer identities, no big-int arithmetic library needed, decided here
#            by string comparison over the emitted columns.  This does not read the engine's own
#            summary line at all; it is checked against the columns.
#
#            🔴 STRING equality is FORCED, not assumed (2026-09-05, Codex MQ1A finding 3).  awk
#            compares two FIELDS -- or a field and a -v variable -- NUMERICALLY whenever both look
#            numeric, and it does so through a binary64.  Above 2^53 that is a 53-bit equality: at
#            full-31, N ~ 1.1e39, `p_den[2]` and `p_num[1]` can differ by 10^20 and still compare
#            equal, so the three identities below were exact only where the battery has run
#            (n=9, N=26112) and NOT at the one size where they matter.  Astra's executed case:
#            +1 and +1e20 on the second row, exit status and transcript unchanged.  Appending ""
#            makes every operand a string; a string comparison of CANONICAL decimals is integer
#            equality, and the canonical-form guard is what makes that sound (two %g-rounded
#            columns would otherwise be equal strings for unequal integers).  The pass-path
#            transcript is byte-identical to before, so scripts/tr12_expected/n9 is untouched.
#            Pinned by scripts/q3_reader_exactness_gate.sh (mutants, closure).
if [ -s "$ARTDIR/q3_profile_exact.tsv" ]; then
    row_begin a2_q3_reader
    (
      awk -F'\t' -v N="$N_TOTAL" -v NP="$N_PAIRS" '
        function canon(s){ return (s ~ /^[1-9][0-9]*$/) }   # POSITIVE only: a 0 cell made 0/0 "telescope" (Q-699, V3A-125#2)
        $1 ~ /^[0-9]+$/ {
            step[++k]=$1; pn[k]=$11 ""; pd[k]=$12 ""; g[k]=$9 ""; gp[k]=$10 ""
        }
        END{
            fails=0
            NS = N ""
            printf "reader_steps\t%d\n", k
            if (k != NP+0) { printf "READER_FAIL\tstep count %d != n %d\n", k, NP; fails++ }
            if (!canon(NS)) { printf "READER_FAIL\tN=%s is not a canonical decimal integer\n", NS; fails++ }
            for (i=1;i<=k;i++) if (!canon(g[i]) || !canon(gp[i]) || !canon(pn[i]) || !canon(pd[i])) { printf "READER_FAIL\tstep %d: non-canonical or non-positive integer column (g,g_parent,p_num,p_den)=(%s,%s,%s,%s)\n", i,g[i],gp[i],pn[i],pd[i]; fails++ }
            if (pd[1] != NS) { printf "READER_FAIL\tp_den[1]=%s != N=%s\n", pd[1], NS; fails++ }
            else printf "reader_p_den_1_eq_N\tOK (%s)\n", pd[1]
            for (i=2;i<=k;i++) if (pd[i] != pn[i-1]) { printf "READER_FAIL\tp_den[%d]=%s != p_num[%d]=%s\n", i, pd[i], i-1, pn[i-1]; fails++ }
            if (fails==0) printf "reader_telescoping\tOK (%d links)\n", k-1
            if (pn[k] != "1") { printf "READER_FAIL\tp_num[%d]=%s != 1\n", k, pn[k]; fails++ }
            else printf "reader_p_num_n_eq_1\tOK\n"
            for (i=1;i<=k;i++) { if (g[i]!=pn[i] || gp[i]!=pd[i]) { printf "READER_FAIL\tstep %d: (g,g_parent)=(%s,%s) != (p_num,p_den)=(%s,%s)\n", i,g[i],gp[i],pn[i],pd[i]; fails++ } }
            # 🔴 THE THREE PRE-KNOWN V4 TAIL CELLS (V3A-041#3, Fable adjudication 2026-09-11).
            # documentation/PREREG_CLASSA_QUERY_SET.md publishes g(s_22)=690,176, g(s_24)=5,624 and
            # g(s_26)=52 and says of them "a descent that disagrees with them is wrong" -- and until
            # today NO instrument compared a descent to any of the three. MEASURED at the tip:
            # `git grep 690176` over scripts/ solve.py solve.c returned NOTHING; the only hits were
            # in documentation/SYMMETRY_SEARCH.md:198-200, which is where these values come from
            # (the 9-free / 7-free / 5-free C1+C2+C4+C5 leaf counts: 690,176 / 5,624 / 52). This row
            # checked telescoping and canonical-decimal shape only, so a full-31 descent carrying
            # g(s_26)=51 passed every token this program emits. The defect is n=31-ONLY and the
            # battery ships FROZEN by `git archive`, so it is uncorrectable once the run starts.
            #
            # The step index is pairs PLACED, so after step k there are (31-k) free pairs left:
            # step 22 <-> 9 free <-> 690,176.  The n=9 golden a2_v4.txt (step 9 -> g=1) is what
            # fixes that convention.  STRING comparison, for the same reason the whole row uses
            # strings: above 2^53 an awk numeric compare is a 53-bit compare.
            # FAILURE-ONLY OUTPUT and NP==31 ONLY -- the n=9 transcript is byte-identical and no
            # golden moves.  Pinned, in both directions, by scripts/q3_reader_exactness_gate.sh.
            if (NP+0 == 31) {
                nanch = split("22:690176 24:5624 26:52", ANCH, " ")
                for (ai=1; ai<=nanch; ai++) {
                    split(ANCH[ai], KV, ":"); si = KV[1]+0; want = KV[2]
                    if (step[si] != si "") { printf "READER_FAIL\trow %d holds step %s, not step %d -- the pre-known tail anchors cannot be located in this table\n", si, step[si], si; fails++ }
                    else if (g[si] != want) { printf "READER_FAIL\tg(s_%d)=%s, but the pre-registered tail anchor is %s (PREREG_CLASSA_QUERY_SET.md; SYMMETRY_SEARCH.md:198-200)\n", si, g[si], want; fails++ }
                }
            }
            if (fails==0) printf "reader_product_p_i\t1/%s EXACT (telescoping, re-derived by the reader from the columns)\n", NS
            else printf "reader_product_p_i\tNOT ESTABLISHED (%d identity failure(s) above)\n", fails
            printf "READER_FAILS\t%d\n", fails
            exit (fails?1:0)
        }' "$ARTDIR/q3_profile_exact.tsv"
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_Q3_READER $rc
else
    row_skip a2_q3_reader TR12_Q3_READER "SKIP:no-profile-tsv" "needs the exact-rational profile TSV from --kc-profile --kc-tsv (row a2_q3_profile); the --kc-trace text carries p as a display fraction only"
fi

# ---- A2.5  EW-1 the surprise-localisation ledger.  Rides Q3; NOT the scan. --------------------
if [ -s "$ARTDIR/q3_profile_exact.tsv" ]; then
    row_begin a2_ew1
    (
      awk -F'\t' -v N="$N_TOTAL" '
        BEGIN{ printf "# EW-1 surprise ledger — bits_i = -log2 p_i, decomposing log2 N\n"
               printf "step\tpair\tdclass\talts\tbits\n" }
        $1 ~ /^[0-9]+$/ { printf "%s\t%s\t%s\t%s\t%s\n", $1,$2,$6,$7,$13; s+=$13; n++
                          if ($13+0>mx){mx=$13+0;mxs=$1} }
        END{
            printf "sum_bits\t%.6f\n", s
            # log2(N) via natural log; N is a decimal string, awk carries it as a double — that is
            # display precision only, which is why the EXACT statement lives in the reader row.
            l2 = log(N)/log(2)
            printf "log2N\t%.6f\n", l2
            d = s-l2; if (d<0) d=-d
            printf "abs_diff\t%.9f\n", d
            printf "max_surprise_step\t%s\nmax_surprise_bits\t%.6f\n", mxs, mx
            printf "concentration_top1_share\t%.6f\n", (s? mx/s : 0)
            # 🔴 THE "BOTH OUTCOMES ARE FINDINGS" CONTRACT WAS RETIRED 2026-09-04 (QUERY_INVENTORY
            # §9.4, Q-394 item 4) because it was non-falsifiable: concentration and near-uniformity
            # were BOTH declared findings, so no observation could disconfirm anything. It is replaced
            # by the three pre-stated outcomes of the calibrated null in row a2_ew1_null. This row
            # reports the SPECTRUM; the VERDICT is emitted by that row as TR12_EW1_NULL.
            printf "interpretation_contract\tPRE-FIXED, calibrated null (QUERY_INVENTORY.md 9.4): top1_share vs the Q8 gallery 1st/99th percentiles, two-sided, once. Outcomes localized-constraint-candidate / typicality-bound / anti-concentration. Verdict token TR12_EW1_NULL, emitted by row a2_ew1_null.\n"
            if (d > 1e-4) { printf "EW1_FAIL\tsum_bits != log2N within 1e-4\n"; exit 1 }
            printf "EW1_SUM_EQ_LOG2N\tOK\n"
        }' "$ARTDIR/q3_profile_exact.tsv"
    ) >>"$RAW" 2>&1; rc=$?
    cp "$RAW" "$ARTDIR/ew1_spectrum.tsv"
    row_end TR12_EW1 $rc
else
    row_skip a2_ew1 TR12_EW1 "SKIP:no-profile-tsv" "rides Q3's exact-rational profile TSV, which was not produced"
fi

# ---- A2.5b EW-1 the CALIBRATED NULL.  QUERY_INVENTORY §9.4 / Q-394 item (4). -------------------
# The contract this replaces was NON-FALSIFIABLE as written: concentration and near-uniform
# typicality were BOTH declared findings, so no observation could have disconfirmed anything.
# Codex A09 raised it, the audit's P3 proposed the calibrated null, §9.4 ADOPTED it 2026-09-04 --
# in the documentation only. The battery kept printing the retired contract and emitted no verdict
# until this row landed. That gap is why QUERY_INVENTORY promised a token the tree did not have.
#
# 🔴 THE THRESHOLDS ARE PRE-STATED AND THE TEST RUNS ONCE, TWO-SIDED. The statistic is
#       top1_share = max_i(bits_i) / sum_i(bits_i)
# for the anchor, placed against the empirical 1st/99th percentiles of the SAME statistic over the
# Q8 gallery walks. Three outcomes, fixed before any full-31 trace existed:
#       anchor > p99  -> localized-constraint-candidate
#       anchor < p01  -> anti-concentration
#       otherwise     -> typicality-bound
# "Two-sided" is the point: a one-sided test would have made anti-concentration unreportable, which
# is the same defect as the contract it replaces, merely narrower.
#
# 🔴 THE BAND IS 1,000 PROFILE RUNS AT n=31 (200 at n=9). EW-1 is listed DERIVED/no-compute in the
# inventory; that is true of the spectrum and FALSE of this null. Priced honestly: one --kc-profile
# descent per gallery walk.
#
# 🔴 q8_super.tsv WAS THE PHANTOM BAND. The original spec drew the band from a `bits` column of
# q8_super.tsv that does not exist. The gallery supplies WALKS here, and each walk's bits come from
# its own --kc-profile descent.
# 🔴 A MISSING DEPENDENCY IS A SKIP; A MISSING ANSWER IS A FAILURE. The first draft of this row
# conflated them. If the Q8 gallery was never produced — no ladder, or a1_q8 itself skipped — the
# null has no band and never could have. That is a SKIP with a stated reason, exactly as a2_ew1
# treats its missing profile TSV; failing there would report a defect in this row for a condition
# upstream of it. What must never be a skip is the null RUNNING and declining to produce a verdict,
# and that is still an exit 1 inside.
if [ -s "$ARTDIR/q8_super.tsv" ] && [ -n "$ANCHOR" ]; then
row_begin a2_ew1_null
(
  GAL="$ARTDIR/q8_super.tsv"

  # draw lines only: `<rank>\tcd=..\t<walk>`. The `record  m=..` lines are extremal exemplars,
  # not uniform draws, and including them would bias the band toward its own tail.
  awk -F'\t' '$1 ~ /^[0-9]+$/ && $2 ~ /^cd=/ {print $3}' "$GAL" > "$WORK/ew1_walks.txt"
  NW=$(wc -l < "$WORK/ew1_walks.txt")
  [ "$NW" -gt 0 ] || { echo "EW1_NULL_FAIL	gallery parsed to ZERO draw walks"; exit 1; }

  # 🔴 A PARTIAL DESCENT IS NOT A DESCENT (RCQ01 F1, CONFIRMED by execution 2026-09-09).
  # This used to pipe the solver into awk and accept ANY positive row count. Under a pipe the
  # solver's exit status is unreachable (pipefail is off here by design), so a --kc-profile that
  # printed KC_PROFILE=FAIL and exited 1 after ONE of nine rows returned a clean-looking
  # "1.000000000  3.462972000" -- against a true sum_bits of 14.672425 -- and the classifier
  # published TR12_EW1_NULL typicality-bound at rc 0 from it. With --mint-missing that becomes a
  # committed golden. At n=31 the band is 1,000 descents against the g-disk, where a walk that dies
  # mid-descent (I/O error, an eviction-resume, a bad layer) is exactly what this must catch.
  #
  # Three conditions, all required: the solver exited 0, it said so on its own line, and it produced
  # the number of steps this universe has. Anything else prints ERR, and the NG -ne NW check below
  # already fails the row on an ERR.
  top1_of(){ # $1=walk -> "<top1_share>\t<sum_bits>", or "ERR"
    if ! "$SOLVE" --kc-profile "$FDIR" "$GDIR" "$1" > "$WORK/ew1_prof.one" 2>/dev/null; then
      printf 'ERR\tERR\n'; return
    fi
    grep -qx 'KC_PROFILE=OK' "$WORK/ew1_prof.one" || { printf 'ERR\tERR\n'; return; }
    awk -F'\t' -v np="$N_PAIRS" '
      $1 ~ /^[0-9]+$/ { s += $13; if ($13+0 > mx) mx = $13+0; n++ }
      END { if (n == np+0 && n>0 && s>0) printf "%.9f\t%.9f\n", mx/s, s; else print "ERR\tERR" }
    ' "$WORK/ew1_prof.one"
  }

  : > "$WORK/ew1_top1.txt"
  while IFS= read -r w; do top1_of "$w"; done < "$WORK/ew1_walks.txt" >> "$WORK/ew1_top1.txt"

  NG=$(grep -cv '^ERR' "$WORK/ew1_top1.txt")
  if [ "$NG" -ne "$NW" ]; then
    echo "EW1_NULL_FAIL	$((NW-NG)) of $NW gallery profiles produced no bits — band incomplete"; exit 1
  fi

  read -r ANCHOR_T ANCHOR_S <<EOF2
$(top1_of "$ANCHOR")
EOF2
  [ "$ANCHOR_T" != "ERR" ] || { echo "EW1_NULL_FAIL	anchor profile produced no bits"; exit 1; }

  echo "# EW-1 calibrated null — pre-stated, two-sided, run once. QUERY_INVENTORY.md §9.4."
  echo "statistic	top1_share = max_i(bits_i) / sum_i(bits_i)"
  echo "band_source	Q8 gallery draws, one --kc-profile descent each"
  echo "gallery_walks	$NG"

  # 🔴 awk FUNCTIONS ARE TOP-LEVEL ONLY. Defining pct() inside END is a syntax error, and awk
  # reports it only when the program is parsed at RUN time -- after 200 profile descents have
  # already been spent building the band. Declared before the rules, where it belongs.
  sort -g "$WORK/ew1_top1.txt" | awk -F'\t' -v a="$ANCHOR_T" -v as="$ANCHOR_S" -v n="$NG" '
    # percentile: index ceil(q*n) into a 1-based sorted array, clamped. Spelled out because an
    # off-by-one here silently moves a threshold, and a moved threshold changes a published verdict.
    function pct(q,   i){ i=int(q*n+0.999999); if(i<1)i=1; if(i>n)i=n; return v[i] }
    { v[NR]=$1+0; s[NR]=$2+0 }
    END{
      p01=pct(0.01); p50=pct(0.50); p99=pct(0.99)
      # every walk telescopes to the same sum_bits = log2 N; a band whose walks disagree on the
      # denominator is not measuring one statistic
      smin=s[1]; smax=s[1]; for(i=1;i<=n;i++){ if(s[i]<smin)smin=s[i]; if(s[i]>smax)smax=s[i] }
      printf "sum_bits_min\t%.6f\nsum_bits_max\t%.6f\n", smin, smax
      if (smax-smin > 1e-4) { printf "EW1_NULL_FAIL\tgallery sum_bits spread %.9f exceeds 1e-4 — walks disagree on log2N\n", smax-smin; exit 1 }
      printf "top1_share_p01\t%.6f\ntop1_share_p50\t%.6f\ntop1_share_p99\t%.6f\n", p01, p50, p99
      printf "top1_share_min\t%.6f\ntop1_share_max\t%.6f\n", v[1], v[n]
      printf "anchor_top1_share\t%.6f\nanchor_sum_bits\t%.6f\n", a+0, as+0
      below=0; eq=0; for(i=1;i<=n;i++){ if(v[i]<a+0) below++; else if(v[i]==a+0) eq++ }
      printf "gallery_below\t%d\ngallery_equal\t%d\n", below, eq
      printf "empirical_two_sided_position\t%.4f\n", (below+eq/2)/n
      verdict = (a+0 > p99) ? "localized-constraint-candidate" \
              : ((a+0 < p01) ? "anti-concentration" : "typicality-bound")
      printf "TR12_EW1_NULL\t%s\n", verdict
    }' || exit 1
) >>"$RAW" 2>&1; rc=$?
cp "$RAW" "$ARTDIR/ew1_null.tsv"
# 🔴 THE TOKEN CARRIES THE VERDICT, NOT "PASS". QUERY_INVENTORY.md specifies
# TR12_EW1_NULL=<verdict>, so a reader greps `grep -qx 'TR12_EW1_NULL=typicality-bound'`. Recording
# PASS here would make the token say only that the row ran — which is exactly the information a
# calibrated null does not exist to provide. row_end_val keeps the golden diff and swaps the
# recorded value; if the verdict cannot be extracted it records FAIL rather than an empty string.
EW1_VERDICT=$(awk -F'\t' '$1=="TR12_EW1_NULL"{print $2; exit}' "$RAW")
row_end_val TR12_EW1_NULL "$rc" "$EW1_VERDICT"
else
  row_skip a2_ew1_null TR12_EW1_NULL "SKIP:no-q8-gallery" "the calibrated null places the anchor against a band of one --kc-profile descent per Q8 gallery walk; the gallery (or the anchor) was not produced, so there is no band"
fi

# ---- A2.6  V4 the shells series g(prefix_k) vs k.  The TSV; the FIGURE is PENDING:viz. --------
if [ -s "$ARTDIR/q3_profile_exact.tsv" ]; then
    row_begin a2_v4
    (
      awk -F'\t' 'BEGIN{print "k\tg\tg_parent\tf"} $1 ~ /^[0-9]+$/ {printf "%s\t%s\t%s\t%s\n",$1,$9,$10,$8}' \
        "$ARTDIR/q3_profile_exact.tsv" | tee "$WORK/v4_rows.tsv"
      arc=${PIPESTATUS[0]}
      # 🔴 Q-483 (2026-09-11). THE EXACT D11 SHAPE, on a PUBLISHED surface. This was a bare awk
      # re-projection of Q3's exact-rational TSV with no row count, no identity, and no comparison
      # to row a2_q3_reader next door, which validates the very columns this table republishes. A
      # profile TSV that was absent, truncated, or written with a shifted column layout yielded a
      # header-only (or short, or wrong) table at rc 0.
      #
      # THREE CHECKS, in increasing strength:
      #  (1) the emitted table must carry one data row per source data row, and n of them, in
      #      step order 1..n -- that is what kills the header-only table;
      #  (2) THE TIE TO a2_q3_reader: that row asserts g == p_num and g_parent == p_den on the
      #      source columns (:2450) after proving them canonical decimals and telescoping. This
      #      row therefore checks its OWN published cells against those same source columns, so a
      #      projection that read the wrong column cannot publish a plausible table. String
      #      comparison of canonical decimals is exact integer equality, which is why both sides
      #      are forced to strings with `""` -- awk would otherwise carry 192-bit g values through
      #      a double and two unequal integers would compare equal;
      #  (3) the telescoping identity of the shells series itself, IN bc, never awk:
      #      g_parent[1] == N, g_parent[k] == g[k-1], g[n] == 1, and the product form
      #      N * prod(g) == prod(g_parent) -- which is Pi p_i = 1/N with the denominators cleared.
      #      At full-31 those products run to thousands of bits; bc is exact and awk is not.
      # NOT CHECKED, deliberately: f is monotone non-decreasing in every profile measured here,
      # and the DP argument for it (every prefix reaching s_k extends by the walk's own next
      # transition) does NOT survive f being a QUOTIENT count -- orbit merging could break the
      # injectivity. An assertion I cannot defend at n=31 is worse than none, so f is tied to its
      # source column in (2) and nothing further is claimed about it.
      # Success output is UNCHANGED -- only a failure prints -- so the n=9 golden does not move.
      fails=0
      [ "$arc" -eq 0 ] || { echo "V4_FAIL	the awk projection of q3_profile_exact.tsv exited $arc"; fails=1; }
      nsrc=$(awk -F'\t' '$1 ~ /^[0-9]+$/' "$ARTDIR/q3_profile_exact.tsv" | grep -c .)
      k=0; prev_g=""; last_g=""; gprod="1"; gpprod="1"
      while IFS=$'\t' read -r kk gg gp ff; do
          case "$kk" in ''|*[!0-9]*) continue ;; esac          # the header line
          k=$((k+1))
          [ "$kk" = "$k" ] || { echo "V4_FAIL	emitted row $k carries step=$kk -- V4 must follow the walk in order"; fails=1; }
          ok=1
          for v in "$gg" "$gp" "$ff"; do
              case "$v" in ''|0|*[!0-9]*) ok=0 ;; esac
          done
          if [ "$ok" -ne 1 ]; then
              echo "V4_FAIL	step $kk: (g,g_parent,f)=($gg,$gp,$ff) is not three positive canonical decimal integers"; fails=1
              continue
          fi
          if [ "$k" -eq 1 ]; then
              [ "$gp" = "$N_TOTAL" ] || { echo "V4_FAIL	g_parent[1]=$gp != N=$N_TOTAL"; fails=1; }
          else
              [ "$gp" = "$prev_g" ] || { echo "V4_FAIL	g_parent[$kk]=$gp != g[$((k-1))]=$prev_g -- the shells series does not telescope"; fails=1; }
          fi
          gprod="$gprod*$gg"; gpprod="$gpprod*$gp"; prev_g="$gg"; last_g="$gg"
      done < "$WORK/v4_rows.tsv"
      [ "$k" -gt 0 ] && [ "$k" -eq "$nsrc" ] && [ "$k" -eq "$N_PAIRS" ] \
        || { echo "V4_FAIL	emitted $k data rows, source carries $nsrc, n=$N_PAIRS -- a header-only or short table is not the shells series"; fails=1; }
      [ "$last_g" = "1" ] \
        || { echo "V4_FAIL	g[n]=${last_g:-<none>} != 1 -- the last shell must hold exactly the walk itself"; fails=1; }
      lhs=$(BC_LINE_LENGTH=0 bc <<< "$N_TOTAL*($gprod)"); rhs=$(BC_LINE_LENGTH=0 bc <<< "$gpprod")
      [ -n "$lhs" ] && [ "$lhs" = "$rhs" ] \
        || { echo "V4_FAIL	N*prod(g) != prod(g_parent) -- the product form of Pi p_i = 1/N does not hold over the published cells"; fails=1; }
      awk -F'\t' '
        NR==FNR { if ($1 ~ /^[0-9]+$/) { pn[$1]=$11 ""; pd[$1]=$12 ""; sf[$1]=$8 "" } ; next }
        $1 ~ /^[0-9]+$/ {
            if (!($1 in pn)) { printf "V4_FAIL\tstep %s has no counterpart in q3_profile_exact.tsv\n", $1; bad=1; next }
            if ($2 "" != pn[$1]) { printf "V4_FAIL\tstep %s: published g=%s but the source p_num=%s\n", $1,$2,pn[$1]; bad=1 }
            if ($3 "" != pd[$1]) { printf "V4_FAIL\tstep %s: published g_parent=%s but the source p_den=%s\n", $1,$3,pd[$1]; bad=1 }
            if ($4 "" != sf[$1]) { printf "V4_FAIL\tstep %s: published f=%s but the source f=%s\n", $1,$4,sf[$1]; bad=1 }
        }
        END{ exit bad?1:0 }' "$ARTDIR/q3_profile_exact.tsv" "$WORK/v4_rows.tsv" || fails=1
      exit $fails
    ) >>"$RAW" 2>&1; rc=$?
    cp "$RAW" "$ARTDIR/v4_shells.tsv"
    row_end TR12_V4_TSV $rc
else
    row_skip a2_v4 TR12_V4_TSV "SKIP:no-profile-tsv" "rides Q3's exact-rational profile TSV, which was not produced"
fi

# ---- A2.7  Q2 the O3-order endpoints:  0, N-1, floor(N/2) ------------------------------------
row_begin a2_q2
(
  erc=0
  # B7: --kc-bracket makes each probe a VERIFICATION, not just an output. It unranks r-1, r, r+1,
  # ranks all three back, checks strict O3 order with the independent comparator, prints
  # CERTIFICATE PASS|FAIL and returns rc=1 on any failure. At the two endpoints the "r-1: NONE" /
  # "r+1: NONE" lines ARE the endpoint certificate, which a shell round-trip cannot produce.
  # ⚠ SCOPE: this certifies the rank/unrank PAIR, not the ladder. Measured: with a g ladder
  # corrupted at 3 of 12 probed offsets, --kc-g-check fails rc=70 while the bracket still
  # certifies PASS -- rank and unrank read the same wrong g and agree with each other. The
  # ladder-sensitive checks are a2_gcheck and a2_gsha, and Q2 completion requires those too.
  for R in 0 "$N_MINUS_1" "$N_HALF"; do
      echo "### O3 unrank r=$R (two endpoints + midpoint)"
      "$SOLVE" --kc-o3-unrank "$FDIR" "$GDIR" "$R" --kc-bracket > "$WORK/q2_probe.out" 2>&1 < /dev/null || erc=1
      cat "$WORK/q2_probe.out"
      if [ "$R" = 0 ] && [ "$N_PAIRS" -ge 31 ]; then
          # F-5 D7 (2026-09-08): at full-31 the r=0 probe is VACUOUS as a finding -- the labeling theorem
          # (QUERY_INVENTORY 9.1) makes unrank_O3(0) = King Wen by construction -- and it is the ONE
          # external anchor of the O3 machinery (inventory row Q2, B32): the ranker never took KW as an
          # input, so the byte-identity of its rank-0 output with KW's walk is CHECKED here, not assumed.
          # n=9 output is untouched (there the anchor is the midpoint and the theorem does not apply).
          w0=$(grep -E '^[0-9]+(,[0-9]+)+$' "$WORK/q2_probe.out" | head -1)
          echo "# unrank_O3(0) = King Wen is a THEOREM about the labels (QUERY_INVENTORY 9.1), not a finding about KW;"
          echo "# it is also the only external anchor for the O3 rank/unrank pair at full-31, checked byte-for-byte here."
          if [ -n "$w0" ] && [ "$w0" = "$ANCHOR" ]; then
              echo "Q2_R0_IS_ANCHOR	YES"
          else
              echo "Q2_R0_IS_ANCHOR	NO	unrank_O3(0)=${w0:-<no walk line>}	anchor=$ANCHOR"; erc=1
          fi
      fi
  done
  exit $erc
) >>"$RAW" 2>&1; rc=$?
row_end TR12_Q2 $rc

# ---- A2.8  Q7 ranks: the O3 rank of each arrangement that is IN.  The §0.4(2) adapter drops the
#            C4-anchored pair (63,0).  Only meaningful in the full-31 universe. -----------------
if [ "$N_PAIRS" -ge 31 ]; then
    row_begin a2_q7_ranks
    (
      erc=0; processed=0; ranked=0; serials=""   # LSD R18c (2026-09-29): count the certificates actually read; Q-957: and the ones actually ranked
      echo "# inputs: every q7_*.json written by the Q7 legs above: KW (IN; rank_O3(KW) = 0 is a labeling theorem),"
      echo "# the three historical arrangements (OUT; no rank), and -- since CX-93, 2026-09-25 -- the two PINNED"
      echo "# SAT witnesses q7_moore-strict.json / q7_grand-strict.json (IN; each gets its rank_O3, the witness"
      echo "# serial number TR-12 section Q7 promised). A witness rank is a serial number in the KW-derived O3"
      echo "# coordinate (D5-14), not a rarity statement; it is required to be present and NON-zero, because"
      echo "# rank 0 is the anchor walk itself and a0_q7_witnesses has already established the witness != KW."
      for j in "$ARTDIR"/q7_*.json; do
          [ -f "$j" ] || continue; processed=$((processed+1))
          v=$(sed -n 's/.*"verdict_super"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$j" | head -1)   # Q-983 (batch 42; Codex gpt-6-astra, Q964-D08#1): any JSON whitespace at the colon (a compact certificate read v="" and went unranked); v must be IN or OUT
          lab=$(sed -n 's/.*"label"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$j" | head -1); id=${lab:-explicit}; [ "$id" = explicit ] && id=$(basename "$j" .json)   # Q-795: a witness is named by its label; the filename is only the fallback for a pre---label ("explicit") certificate
          arr=$(sed -n 's/.*"arrangement"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$j" | head -1)
          echo "### $(basename "$j") label=$lab verdict_super=$v"
          if [ "$v" != "IN" ] && [ "$v" != "OUT" ]; then echo "Q7RANKS_FAIL	$(basename "$j"): verdict_super is '$v', neither IN nor OUT -- an unreadable verdict is not a non-member (Q-983)"; erc=1; elif [ "$v" = "IN" ] && [ -n "$arr" ]; then
              # §0.4(2): drop the first two values (the C4-anchored pair 63,0), pass the rest
              w=$(printf '%s' "$arr" | cut -d, -f3-)
              ranked=$((ranked+1))
              "$SOLVE" --kc-o3-rank "$FDIR" "$GDIR" "$w" > "$WORK/q7rank.out" 2>&1 || erc=1
              cat "$WORK/q7rank.out"
              # 🔴 F-5 ROUND 4 B3 (2026-09-11). This row took the solver's EXIT STATUS and nothing
              # else, so a stub printing `rank3=5` for a walk that is not the anchor passed it
              # (measured by the reviewer). The row is n>=31-ONLY, so no n=9 golden can ever cover
              # it and no rehearsal has exercised it -- its FIRST execution is the full-31 run, and
              # it publishes King Wen's "serial number". Two things are asserted, and both are
              # forced rather than expected:
              #   (i)  rank_O3(KW) = 0 is a LABELING THEOREM -- the O3 order is built from KW's own
              #        pair table, so KW is the least object by construction (QUERY_INVENTORY §9.1).
              #        A nonzero rank here is not a surprising result; it means the labels moved.
              #   (ii) the walk this row ranks is reached by `cut -d, -f3-` of q7_kw.json, a SECOND
              #        derivation of King Wen's walk, and nothing compared it to $ANCHOR. That is
              #        the two-arms-never-compared defect that tests.py::TestKingWenTableAgrees...
              #        pins one level down, still open at this level until now.
              # 🔴 F-5 ROUND 5 B1(r5) (2026-09-11). This read `\brank3=([0-9]+)`. THE ENGINE PRINTS
              # A TAB: solve.c's --kc-o3-rank driver does printf("rank3\t%s\n", tdec), verified by
              # execution -- `cat -A` shows `rank3^I0$`. The only `rank3=` in solve.c is
              # `class_first_rank3=`, which the \b deliberately did not match because `_` is a word
              # character. So the pattern avoided the false positive and never matched the true one:
              # the row could ONLY EVER FAIL, reporting TR12_Q7_RANKS=FAIL for a correct
              # rank_O3(KW)=0 -- a check with no producer, in the row carrying the labeling theorem.
              # It is n>=31-ONLY, so no golden, no rehearsal and no gate had ever run it against the
              # engine; and the battery ships by `git archive` at launch, so a mid-run fix could not
              # reach the run's VERDICTS.txt.
              # HOW IT SURVIVED ITS OWN RED TEST: the test drove four STUBS printing `rank3=0` and
              # `rank3=5` -- the regex was validated against fixtures written to match the regex.
              # That is verifier closure: the check was handed its witness by the thing it checks.
              # Both the round-4 prescription and this implementation wrote that stub format without
              # running --kc-o3-rank once. Keyed on the FIELD now, not on a punctuation guess.
              r3=$(awk -F'\t' '$1=="rank3"{print $2; exit}' "$WORK/q7rank.out")
              if [ -z "$r3" ] || ! [[ "$r3" =~ ^(0|[1-9][0-9]*)$ ]] || { [ -n "$N_TOTAL" ] && [ "$(echo "$r3 < $N_TOTAL" | bc 2>/dev/null)" != 1 ]; }; then   # FV2 D1286 (Codex F05-002#8): a decimal in [0, N), not any string
                  echo "Q7RANKS_FAIL	$(basename "$j"): no rank3 in [0, N=$N_TOTAL) was printed (got '${r3:-}') -- an unmeasured rank is not a rank"; erc=1
              elif [ "$lab" = "KW" ] && [ "$r3" != "0" ]; then
                  echo "Q7RANKS_FAIL	$(basename "$j"): rank3=$r3, but rank_O3 of an anchor-derived labeling is FORCED to 0"; erc=1
              elif [ "$lab" != "KW" ] && [ "$r3" = "0" ]; then
                  # CX-93 (2026-09-25): a non-KW IN input (a pinned SAT witness) ranks 0 only if its
                  # walk IS the anchor walk, which contradicts the KW-distinctness a0_q7_witnesses
                  # established -- so a 0 here means the wrong walk was ranked, not a witness.
                  echo "Q7RANKS_FAIL	$(basename "$j"): rank3=0 for a non-KW input -- the walk ranked is the anchor walk, so this is not a witness"; erc=1
              elif [ "$lab" != "KW" ]; then
                  echo "witness_serial	$id	rank3=$r3	(rank_O3 in the KW-derived coordinate; D5-14)"
                  serials="$serials $id"
              fi
              if [ "$lab" = "KW" ] && [ "$w" != "$ANCHOR" ]; then
                  echo "Q7RANKS_FAIL	$(basename "$j"): the walk ranked here is not \$ANCHOR -- two derivations of King Wen's walk disagree"; erc=1
              fi
          elif [ "$v" = "IN" ]; then
              # Q-957 (2026-10-03, Codex Q835 P-10): an IN certificate with no arrangement fell into
              # the branch below, printed "(not IN ...)" and was never ranked, while the floor
              # counted it as processed. An IN member that cannot be ranked is a broken certificate.
              echo "Q7RANKS_FAIL	$(basename "$j"): verdict_super=IN but no arrangement -- an IN certificate that cannot be ranked is not ranked (Q-957)"; erc=1
          else
              echo "(not IN — no rank; a rank of a non-member is not defined)"
          fi
      done
      [ "$processed" -ge 2 ] || { echo "Q7RANKS_FAIL	witnesses_processed=$processed<2 -- the row read fewer than two q7_*.json certificates, so it ranked nothing (LSD R18c)"; erc=1; }
      [ "$ranked" -ge 1 ] || { echo "Q7RANKS_FAIL	ranked=$ranked<1 -- no IN certificate was ranked, so King Wen's rank_O3 = 0 was never measured (Q-957)"; erc=1; }
      # The PINNED witnesses' serial numbers are what TR-12 section Q7 promised; KW plus any one other
      # certificate used to satisfy the floors above without either (Codex, gpt-6-astra, F04-020#1).
      # Q7_PINNED_WITNESSES is set by the battery; a harness that runs this block alone with only the
      # certificates it is testing leaves it unset and measures the floors above.
      for pw in ${Q7_PINNED_WITNESSES-}; do
          case " $serials " in *" $pw "*) : ;; *) echo "Q7RANKS_FAIL	the pinned witness $pw was not ranked -- its promised serial number is missing"; erc=1 ;; esac
      done
      echo "q7_ranks_counts	processed=$processed	ranked=$ranked"; exit $erc
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_Q7_RANKS $rc
else
    row_skip a2_q7_ranks TR12_Q7_RANKS "SKIP:reduced-universe" "the historical arrangements are 64-hexagram objects; they have no image in the reduced n=$N_PAIRS universe"
fi

# ---- A2.9  Q1(c).  QUERY_INVENTORY §3.5: --kc-sample draws over ALL of SUPER and has no
#            rank-range argument, so the "[0, rank_O3(anchor))" restriction is post-filter
#            arithmetic here.  The REALISED M is reported, never the requested M.  Note
#            --kc-sample --kc-c3-max returns exactly M accepted draws and does NOT report its
#            rejection rate, so p-hat is taken from the UNFILTERED draws' cd column.
#
# 🔴 N3, 2026-09-10 — THE INTERVAL IS MEASURED FIRST, AND THAT MEASUREMENT IS THE VERDICT.
# Until today this row was guarded by `[ "$N_PAIRS" -ge 31 ]` and, above that threshold, emitted
# the hand-typed token SKIP:merged-into-Q4AC. The guard was right about the COST -- at n>=31 the
# awk keep-test `a < RANCH` can never hold, so the row could only reach Q1C_FAIL after burning the
# 3-5 h descent loop (D5-01, 2026-09-05) -- but it was a PROXY for the real reason, and it
# published that reason as a claim no program had checked.
#
# The real reason is a number: rank_O3(anchor). O3 is a bijection onto [0, N), so the cardinality
# of the conditioning interval [0, rank_O3(anchor)) IS that rank, and the interval is empty
# exactly when the anchor is the O3-least object. At n=31 the O3 labels are King Wen's own pair
# table, which forces rank 0 (QUERY_INVENTORY §9.1) -- so the answer to Q1c at full-31 is not
# "we did not run it", it is "we ran it and the conditioning set is empty". q1c_interval_measure
# establishes that from --kc-o3-cert, --kc-o3-rank and the neighbour bracket, all three already
# on disk, and the expensive draw loop runs only when the interval it draws from has been
# measured to be non-empty. n<31 is unchanged: there the anchor is not O3-least, the interval
# has 13056 elements at n=9, and the estimate runs exactly as before -- which is also this row's
# standing negative control, executed on every n=9 run of the battery.
row_begin a2_q1c
Q1C_VF="$WORK/q1c_verdict.txt"
q1c_interval_measure "$ARTDIR/q1_rank.json" "$ARTDIR/q3_profile.txt" "$Q1C_VF" >>"$RAW" 2>&1
Q1C_VAL=$(sed -n 's/^TR12_Q1C=//p' "$Q1C_VF" | head -1)
case "${Q1C_VAL:-}" in
  NONEMPTY:*)
    (
      RANCH=$(awk -F'\t' '$1=="Q1C_CARD"{print $2; exit}' "$RAW")
      # 🔴 V3A-148#1 (Fable adjudication 2026-09-11). This line read "Space: C15 rank is NOT exactly
      # computable." The obstruction it names was dissolved on 2026-07-21 by
      # lean/C3Decomposition.lean (TR-11 §10(ii)); what stands is a PRICE, not an impossibility, and
      # a2_q1.txt:24,53 already say so. Not run-published at n=31 (the EMPTY:* branch takes over
      # there), but it is published at every reduced n and it is frozen at launch.
      echo "# Q1(c) — labelled ESTIMATE with binomial CI over the C1&C2&C4&C5 superspace; the exact C15 rank was PRICED AND DECLINED (TR-12 s9), not 'not computable' (TR-11 s10(ii) obstruction dissolved by lean/C3Decomposition.lean)."
      echo "rank_O3_anchor	$RANCH"
      echo "requested_M	$Q1CM"
      "$SOLVE" --kc-sample "$FDIR" "$Q1CM" "$SEED" 2>/dev/null > "$WORK/q1c.raw" || exit 1
      : > "$WORK/q1c.ranks"
      # EVERY sampled walk is ranked, or the row fails (Codex, gpt-6-astra, F04-020#3): a draw whose rank
      # command failed used to be dropped, and the estimate and its CI ran over the survivors.
      nsamp=0; nfail=0
      while IFS=$'\t' read -r _r _cd walk; do
          case "$_r" in ''|*[!0-9]*) continue ;; esac
          nsamp=$((nsamp+1))
          cd_v=${_cd#cd=}
          "$SOLVE" --kc-o3-rank "$FDIR" "$GDIR" "$walk" > "$WORK/q1c_rank.out" 2>/dev/null; orc=$?
          o3=$(awk -F'\t' '$1=="rank3"{print $2}' "$WORK/q1c_rank.out")
          if [ "$orc" -ne 0 ] || [ -z "$o3" ] || [ -n "${o3//[0-9]/}" ]; then nfail=$((nfail+1)); continue; fi
          printf '%s\t%s\n' "$o3" "$cd_v" >> "$WORK/q1c.ranks"
      done < "$WORK/q1c.raw"
      if [ "$nfail" -gt 0 ] || [ "$nsamp" != "$Q1CM" ]; then
          echo "Q1C_FAIL	$nsamp draw(s) sampled for $Q1CM requested, $nfail of them not ranked -- the estimate would be over a different population"
          exit 1
      fi
      awk -F'\t' -v R="$RANCH" -v T="$C3MAX" '
        { drawn++
          # decimal-string compare: shorter is smaller; equal length falls back to lexicographic
          a=$1 ""; r=R ""
          keep = (length(a)<length(r)) || (length(a)==length(r) && a<r)
          if (keep) { m++; if ($2+0<=T) le++ } }
        END{
          printf "drawn_M\t%d\n", drawn
          printf "realised_M_in_rank_prefix\t%d\n", m
          if (m==0) { printf "Q1C_FAIL\tno draw fell below the anchor rank; CI undefined\n"; exit 1 }
          p=le/m; z=1.959964; d=1+z*z/m; c=(p+z*z/(2*m))/d
          hw=z*sqrt(p*(1-p)/m + z*z/(4*m*m))/d
          printf "p_hat_C15_given_rank_lt_anchor\t%.8f\n", p
          printf "wilson95_lo\t%.8f\nwilson95_hi\t%.8f\n", (c-hw<0?0:c-hw), (c+hw>1?1:c+hw)
          printf "label\tESTIMATE +- binomial CI at the REALISED M (never the requested M)\n"
        }' "$WORK/q1c.ranks"
    ) >>"$RAW" 2>&1; rc=$?
    Q1C_VAL="PASS" ;;
  EMPTY:*|ERROR:*)
    rc=0 ;;
  *)
    # The producer wrote nothing matchable. That is itself an unmeasured state, not a pass.
    echo "q1c_error	q1c_interval_measure produced no TR12_Q1C= line" >>"$RAW"
    Q1C_VAL="ERROR:producer-emitted-no-verdict"; rc=0 ;;
esac
cp "$RAW" "$ARTDIR/q1_c15_estimate.tsv"
row_end_val TR12_Q1C $rc "$Q1C_VAL"

# ---- the INDEPENDENT g/t ladder verifier: verify.c --check-g-ladder / --check-t-ladder ---------
# Added 2026-09-26 (lane EG). verify.c is one of the project's two independent verifiers (with
# verify.py): it reads the g and t layer files against documentation/GT_LADDER_FORMAT.md and
# re-derives the f.g cut identity and the f.t node identity with no solve.c code. Both modes existed,
# and both already fail on a missing layer, but NO shipped script ran either one: the battery's only
# g/t identity rows were solve.c's own --kc-g-check / --kc-t-check, i.e. the engine checking itself.
# These rows run the second instrument on the SAME ladders the battery built (n=9) or was handed.
# Built with verify.c's documented line (its header; documentation/VERIFY.md), no -fopenmp: verify.c
# uses no OpenMP. The verdict is whole-line: rc 0 AND <MODE>_RESULT=PASS AND IDENTITIES_CHECKED=n+1
# (one identity per layer k=0..n) AND IDENTITIES_SKIPPED=0 -> INDEP_LADDER_CHECK=OK; the full output is
# also golden-diffed like every other row.
VERIFY_C_BIN=""
indep_ladder_row(){ # indep_ladder_row ROWID TOKEN g|t LADDERDIR
    local id="$1" token="$2" kind="$3" ldir="$4" mode rkey want
    case "$kind" in
        g) mode=--check-g-ladder; rkey=GLADDER_RESULT ;;
        t) mode=--check-t-ladder; rkey=TLADDER_RESULT ;;
        *) die "indep_ladder_row: kind '$kind' is neither g nor t" ;;
    esac
    if [ -z "$VERIFY_C_BIN" ] && [ -f "$REPO_ROOT/verify.c" ] \
       && cc -O2 -o "$WORK/verify" "$REPO_ROOT/verify.c" -lz -lpthread -lm 2>"$WORK/verify_build.err"; then
        VERIFY_C_BIN="$WORK/verify"
    fi
    want=$((N_PAIRS+1))
    row_begin "$id"
    (
      echo "### independent $kind-ladder verifier: verify.c $mode (build: cc -O2 -o verify verify.c -lz -lpthread -lm)"
      if [ -z "$VERIFY_C_BIN" ]; then
          echo "verify.c did not build:"; cat "$WORK/verify_build.err" 2>/dev/null
          echo "INDEP_LADDER_CHECK=FAIL"; exit 1
      fi
      out="$("$VERIFY_C_BIN" "$mode" "$FDIR" "$ldir" 2>&1)"; vrc=$?
      printf '%s\n' "$out"
      echo "verify_rc=$vrc identities_wanted=$want"
      if [ "$vrc" -eq 0 ] && grep -qx "$rkey=PASS" <<<"$out" \
         && grep -qx "IDENTITIES_CHECKED=$want" <<<"$out" && grep -qx 'IDENTITIES_SKIPPED=0' <<<"$out"; then
          echo "INDEP_LADDER_CHECK=OK"
      else
          echo "INDEP_LADDER_CHECK=FAIL"; exit 1
      fi
    ) >>"$RAW" 2>&1; rc=$?
    row_end "$token" $rc
}

# ---- A2.10 the f.g cut identity at every layer.  At full-31 this is a ~24 h single-threaded
#            FULL LADDER PASS, not a point query — it stays behind --with-gcheck. --------------
if [ "$N_PAIRS" -ge 31 ] && [ "$WITH_GCHECK" -eq 0 ]; then
    row_skip a2_gcheck TR12_GCHECK "SKIP:cost-gated" "--kc-g-check at n=31 is a ~24 h single-threaded full ladder pass, not a point query. Pass --with-gcheck to run it here. The f.g cut identity DID execute at every layer k=0..31 during the Stage G build (rc 0 after 90,141 s, each layer printing the 40-digit N), so the identity itself is not unevidenced -- but two things travel with that: the KCG_CHECK=PASS token came from a VM-side wrapper that was never committed (solve.c prints the output shape KC-G CHECK n=%d PASS, which is verdict-by-output-shape), and F2_GCHECK_DETECTS=NO -- the check passes on ladders corrupted through the adopt path. Ladder soundness rests on PROVENANCE, not on this check."
else
    row_begin a2_gcheck
    ( "$SOLVE" --kc-g-check "$FDIR" "$GDIR" ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_GCHECK $rc
fi
# ---- A2.10b the SAME identity by the independent verifier (verify.c --check-g-ladder). Same cost
#             class as A2.10 at full-31, so the same --with-gcheck opt-in. -------------------------
if [ "$N_PAIRS" -ge 31 ] && [ "$WITH_GCHECK" -eq 0 ]; then
    row_skip a2_gcheck_indep TR12_GCHECK_INDEP "SKIP:cost-gated" "verify.c --check-g-ladder at n=31 streams every f and g layer, a full ladder pass in the same class as --kc-g-check; pass --with-gcheck to run it here. A standalone n=31 run of it is recorded in documentation/HISTORY.md (GLADDER_RESULT=PASS, IDENTITIES_CHECKED=32, IDENTITIES_SKIPPED=0); this battery did not produce that verdict."
else
    indep_ladder_row a2_gcheck_indep TR12_GCHECK_INDEP g "$GDIR"
fi

# ================================================================================================
# GROUP B — THE SCAN.  One shot, unresumable: kc_scan_main writes its atlas ONCE, at the end, so
# an interruption at ANY point before the end yields nothing.  Everything above is already banked.
# 🔴 2026-09-05: this comment said "at hour 47 of 48-85".  That wall figure is WITHDRAWN -- it was the
# f+g FOOTPRINT divided by a measured rate, and kc_h_scan_layers does not stream g, it makes
# 2*(31-k) random point lookups into it per f entry at layer k.  The real wall has never been
# measured end to end and is much longer.  documentation/CORRECTIONS.md.
# ================================================================================================
group "GROUP B — the scan"

ATLAS="$ARTDIR/atlas.json"
SCAN_OK=0

row_begin b_scan_selftest
( "$SOLVE" --kc-scan-selftest ) >>"$RAW" 2>&1; rc=$?
row_end TR12_SCAN_SELFTEST $rc

if [ "$HAVE_T" -eq 1 ]; then
    # ---- B.0  the t-layer decompressed-stream shas, before trusting any t-derived number ------
    # The f ladder is pinned by a1_fsha and the g ladder by a2_gsha; without this row the THIRD
    # ladder -- the one Stage T exists to produce -- was the only one whose bytes nothing pinned.
    # sha256 is taken over the DECOMPRESSED stream, so a different zlib level or version changes
    # the file without changing this value: the gate tracks the mathematics, not the container.
    # Cross-checked against the t builder's sidecars (F-5 R2; see a1_fsha).
    ladder_row b_tsha TR12_TSHA b_tident TR12_TIDENT "$TDIR" t_layer T

    # --kc-t-check streams f+t (~6.8 TB at n=31), so both skip arms below stand it down.
    # 🔴 CORRECTED 2026-09-22 (Q-680, CX-67). This comment used to read "The pre-scan run takes it
    # under the same binary and universe, so the post-scan --atlas repeat is pure duplication
    # (PD-4)" -- and the pre-scan run does NOT take it. MEASURED across every receipt in the tree:
    # TR12_TCHECK=SKIP:cost-gated in run1_prescan, battery_pre_20260921, banked/battery_pre,
    # battery_final_20260922 and n31_results_20260918. The only TR12_TCHECK=PASS anywhere is the
    # n=9 rehearsal. The t-check PASS that DOES exist at n=31 came from a standalone run on
    # 2026-09-14/15, published at runs/20260906_kc_ladders_n31/KC_T_CHECK_n31.txt -- which is what
    # the cost-gated arm below correctly cites. Keep the two arms' justifications distinct.
    if [ "$N_PAIRS" -ge 31 ] && [ "$WITH_TCHECK" -eq 0 ]; then
        row_skip b_tcheck TR12_TCHECK "SKIP:cost-gated" "--kc-t-check streams f+t (~6.8 TB at n=31) and is MEASURED at ~20.5 h, uncheckpointed (STAGET_TRUE_COST_2026_08_24.md). Operator decision 2026-09-14: skipped to bring the run inside its deadline. WHAT THIS SKIP DOES AND DOES NOT COST: a KC-T CHECK n=31 PASS verdict HAS been recorded -- 0 failing layers, all k=0..31, produced 2026-09-14 19:31:13 UTC to 2026-09-15 21:17:51 UTC (25 h 47 m, single core) under binary sha256 a253828bfe9e065a82c57f1eec7f00e66f0416822deb1c7521cb7204eb576e59, published in this tree at runs/20260906_kc_ladders_n31/KC_T_CHECK_n31.txt. So this skip does NOT leave the t ladder unverified by the sound instrument; it avoids repeating a 20.5 h pass that buys no new information in THIS run. Scope, per documentation/GT_LADDER_FORMAT.md:297: that PASS constrains the FILES, not the shared transition relation, and the k=0 and k=n endpoints degenerate. Pass --with-tcheck to run it here."
    elif [ -n "$ATLAS_IN" ] && [ "$WITH_TCHECK" -eq 0 ]; then
        # (F04-020#6) an explicit --with-tcheck is honoured under --atlas, as its skip message says
        row_skip b_tcheck TR12_TCHECK "SKIP:banked-pre-scan" "--kc-t-check streams f+t (~6.8 TB at n=31), so this post-scan --atlas run stands it down. CORRECTED 2026-09-22 (Q-680, CX-67): this reason used to assert that the pre-scan run had already run it under the same binary and universe. IT DID NOT. Every n=31 receipt in the tree records TR12_TCHECK=SKIP:cost-gated -- run1_prescan, battery_pre_20260921, banked/battery_pre, battery_final_20260922, n31_results_20260918 -- and the only TR12_TCHECK=PASS anywhere is the n=9 rehearsal. WHAT IS ACTUALLY BANKED, and it is not from a pre-scan battery: a standalone KC-T CHECK n=31 PASS, 0 failing layers over all k=0..31, produced 2026-09-14 19:31:13 UTC to 2026-09-15 21:17:51 UTC under binary sha256 a253828bfe9e065a82c57f1eec7f00e66f0416822deb1c7521cb7204eb576e59, published at runs/20260906_kc_ladders_n31/KC_T_CHECK_n31.txt. Scope per documentation/GT_LADDER_FORMAT.md:297: that PASS constrains the FILES, not the shared transition relation, and the k=0 and k=n endpoints degenerate. Pass --with-tcheck to run it here."
    else
        row_begin b_tcheck
        ( "$SOLVE" --kc-t-check "$FDIR" "$TDIR" ) >>"$RAW" 2>&1; rc=$?
        row_end TR12_TCHECK $rc
    fi
    # the SAME identity by the independent verifier (verify.c --check-t-ladder); --with-tcheck opts in at n=31
    if [ "$N_PAIRS" -ge 31 ] && [ "$WITH_TCHECK" -eq 0 ]; then
        row_skip b_tcheck_indep TR12_TCHECK_INDEP "SKIP:cost-gated" "verify.c --check-t-ladder at n=31 streams every f and t layer, a full ladder pass in the same class as --kc-t-check, and has not been run at n=31 by this battery; pass --with-tcheck to run it here."
    else
        indep_ladder_row b_tcheck_indep TR12_TCHECK_INDEP t "$TDIR"
    fi
else
    row_skip b_tsha TR12_TSHA "SKIP:no-tdir" "no TDIR given — the t-ladder's per-layer shas cannot be taken"
    row_skip b_tcheck TR12_TCHECK "SKIP:no-tdir" "no TDIR given — the t-ladder is REQUIRED for the Exhaustion Atlas and every per-branch number (TR-12 §R.0)"
    row_skip b_tcheck_indep TR12_TCHECK_INDEP "SKIP:no-tdir" "no TDIR given — the independent t-ladder verifier has no t ladder to read"
fi

if [ -n "$ATLAS_IN" ]; then
    # ---- B.S  an atlas handed in by the caller (--atlas). The scan is the caller's; what THIS
    #           battery attests is that the file is a scan atlas of THIS universe, and (through the
    #           expected block derived from b_scan.txt where one exists) that it is byte-identical
    #           to the golden whole-shot atlas. TR12_SCAN is a named SKIP: no scan ran here. --------
    row_begin b_atlas_supplied
    (
      [ -s "$ATLAS_IN" ] || { echo "SUPPLIED_ATLAS_FAIL	$ATLAS_IN is missing or empty"; exit 1; }
      cp -f "$ATLAS_IN" "$ATLAS" || exit 1
      # explicit raises, never `assert` (Codex, gpt-6-astra, F04-020#5): an inherited PYTHONOPTIMIZE=1
      # strips asserts, and the three checks then accepted any JSON as this universe's atlas.
      python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
if d.get("type") != "roae-kc-scan-atlas":
    raise SystemExit("wrong type tag")
if not (d.get("layers") and d.get("branch_atlas")):
    raise SystemExit("layers/branch_atlas missing")
if str(d.get("N_total")) != sys.argv[2]:
    raise SystemExit("atlas N_total %s != ladder N %s" % (d.get("N_total"), sys.argv[2]))
' "$ATLAS" "$N_TOTAL" || { echo "SUPPLIED_ATLAS_FAIL	$ATLAS_IN is not a scan atlas of this universe"; exit 1; }
      echo "### atlas"; cat "$ATLAS"
    ) >>"$RAW" 2>&1; rc=$?
    [ "$rc" -eq 0 ] && SCAN_OK=1
    row_end TR12_SCAN_SUPPLIED $rc
    row_skip b_scan TR12_SCAN "SKIP:atlas-supplied" "--atlas was passed: this battery did NOT run the scan. The supplied atlas was validated in row b_atlas_supplied (TR12_SCAN_SUPPLIED) and Group C ran against it; whoever produced it attests the scan itself"
elif [ "$DO_SCAN" -eq 0 ]; then
    row_skip b_scan TR12_SCAN "SKIP:no-scan-requested" "--no-scan was passed; the atlas was not produced, so every Group C row is skipped too"
elif [ "$NFAIL" -ne 0 ] || [ "${TOKSTATE[TR12_SCAN_SELFTEST]:-MISSING}" != "PASS" ]; then
    # 🔴 THE PUBLIC BATTERY SCANNED BEHIND A FAILING ROW (V3A-044#2, Fable adjudication
    # 2026-09-11). The production driver in roae-private stops -- Stage 1 on --kc-scan-selftest,
    # Stage 2 unless the pre-scan battery reported TR12_REPRO=PASS -- but THIS file run standalone
    # (`--fdir F --gdir G --tdir T`, the published invocation) keyed its scan branch on
    # ATLAS_IN / DO_SCAN / HAVE_T alone. Row b_scan_selftest's own rc was RECORDED and never
    # CONSULTED, and no row's failure stopped anything. QUERY_INVENTORY §5, Group B is explicit
    # about the self-test: "PASS (0 failures) or STOP. Never skip this."
    # A multi-day unresumable pass must not be started behind a red battery, and an operator who
    # runs the public file gets the same protection the private driver has.
    # Placed AFTER the --atlas branch on purpose, so the production post-scan run -- which supplies
    # its own atlas and takes that branch -- is untouched. Silent on the pass path: at n=9 clean,
    # NFAIL is 0 and the self-test PASSes, so no golden moves.
    row_skip b_scan TR12_SCAN "SKIP:pre-scan-failures" "$NFAIL row(s) failed before the scan, or the scan self-test did not PASS (TR12_SCAN_SELFTEST=${TOKSTATE[TR12_SCAN_SELFTEST]:-MISSING}); the multi-day scan is not started behind a failing battery (QUERY_INVENTORY §5 Group B: the self-test is PASS with 0 failures or STOP, never skipped)"
elif [ "$HAVE_T" -eq 0 ]; then
    row_skip b_scan TR12_SCAN "SKIP:no-tdir" "no TDIR: --kc-scan without --kc-tdir yields an atlas with no t_source, and XA-b cannot be gated"
else
    row_begin b_scan
    # --kc-raw is REQUIRED at n=31 or marginal_raw is not emitted and V1 dies. It is automatic at
    # n<=13; passing it always costs nothing and removes the single most expensive mistake in the
    # program (re-running the whole unresumable pass to add a column -- a wall this project no
    # longer puts a number on; the retired "48-85 h" is withdrawn, documentation/CORRECTIONS.md).
    ( "$SOLVE" --kc-scan "$FDIR" "$GDIR" "$ATLAS" --kc-tdir "$TDIR" --kc-raw && echo "### atlas" && cat "$ATLAS" ) >>"$RAW" 2>&1; rc=$?
    [ "$rc" -eq 0 ] && SCAN_OK=1
    row_end TR12_SCAN $rc
fi

# ---- B.4  the chunked-scan identity (WORKSTREAM O-9 option A).  At n=31 this is a SECOND full
#           scan, so it stays behind --with-chunked; in a reduced universe it is free. ----------
if [ "$SCAN_OK" -eq 0 ]; then
    row_skip b_chunked TR12_SCAN_CHUNKED "SKIP:no-atlas" "the whole-atlas scan did not run, so there is nothing to compare a chunked atlas against"
elif [ "$N_PAIRS" -ge 31 ] && [ "$WITH_CHUNKED" -eq 0 ]; then
    row_skip b_chunked TR12_SCAN_CHUNKED "SKIP:cost-gated" "at n=31 the chunked==whole identity costs a second full scan; pass --with-chunked. The identity is gated at n=9 by --kc-layers-selftest (row a0_gates); it is NOT gated at n=31 in this run."
elif ! grep -q 'Usage: solve --kc-scan-merge' <<<"$("$SOLVE" --kc-scan-merge 2>&1)"; then
    row_skip b_chunked TR12_SCAN_CHUNKED "PENDING:--kc-layers" "PENDING:--kc-layers/--kc-scan-merge — this binary does not accept them"
else
    row_begin b_chunked
    (
      half=$(( N_PAIRS / 2 ))
      "$SOLVE" --kc-scan "$FDIR" "$GDIR" "$WORK/chunk0.json" --kc-tdir "$TDIR" --kc-raw --kc-layers 0 "$half" || exit 1
      "$SOLVE" --kc-scan "$FDIR" "$GDIR" "$WORK/chunk1.json" --kc-tdir "$TDIR" --kc-raw --kc-layers "$half" "$N_PAIRS" || exit 1
      # 🔴 CODEX KCP1 FINDING 6 (2026-09-11). Both --kc-scan calls above carry --kc-raw; this
      # merge did not. solve.c:31417 auto-enables want_raw ONLY when n <= 13, and :31528 then
      # REQUIRES the merge's want_raw to agree with each chunk's. So at n=31 the chunks are raw=1
      # and the merge is raw=0, the identity check fails, and the battery REJECTS CORRECT CHUNKS
      # after paying for a second full scan. Invisible at n<=13, where the auto-enable makes them
      # agree -- another n>=31-only defect in a battery that ships frozen by `git archive`.
      "$SOLVE" --kc-scan-merge "$FDIR" "$GDIR" "$WORK/merged.json" "$WORK/chunk0.json" "$WORK/chunk1.json" --kc-tdir "$TDIR" --kc-raw || exit 1
      if cmp -s "$ATLAS" "$WORK/merged.json"; then echo "CHUNKED_ATLAS_EQ_WHOLE=BYTE-IDENTICAL"
      else echo "CHUNKED_ATLAS_EQ_WHOLE=DIFFERS"; diff "$ATLAS" "$WORK/merged.json" | head -20; exit 1; fi
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_SCAN_CHUNKED $rc
fi

# ================================================================================================
# GROUP C — POST-SCAN.  Milliseconds on a tens-of-KB JSON.
#
# QUERY_INVENTORY listed these as PENDING:atlas-consumer (scripts/atlas_queries.py).  No new .py
# may be added (QUERY_BUILD_BRIEF), so the consumer landed inside solve.py instead
# (`--atlas-queries` / `--atlas-selftest`, documented in documentation/SOLVE_PY_CLI.md).  The
# numeric legs below stay computed HERE in awk + bc — bc because every count in the atlas is a
# 192-bit decimal STRING and a 64-bit or double parse loses it silently — and row c_consumer runs
# the solve.py consumer over the same atlas, so the two independent implementations can be diffed.
# The FIGURE legs are rendered by viz/report_figures.py from these TSVs (row c_viz).
# ================================================================================================
group "GROUP C — atlas-derived"

sum_bc(){ # sum a stream of decimal integers, exactly
    awk 'BEGIN{s=""} {s = (s=="" ? $0 : s "+" $0)} END{print (s==""?"0":s)}' | bc | tr -d '\\\n'
}

if [ "$SCAN_OK" -eq 0 ] || [ ! -s "$ATLAS" ]; then
    for pair in "c_atlas:TR12_ATLAS" "c_xa_ab:TR12_XA_AB" "c_xa_mod24:TR12_XA_MOD24" \
                "c_q10a:TR12_Q10A" "c_q6:TR12_Q6" "c_v1:TR12_V1_TSV" "c_v2:TR12_V2_TSV" "c_v5:TR12_V5_TSV"; do
        row_skip "${pair%%:*}" "${pair#*:}" "SKIP:no-atlas" "no atlas.json — Group B did not produce one"
    done
else
    # ---- C.1 atlas integrity re-read -----------------------------------------------------------
    row_begin c_atlas
    (
      fails=0
      nt=$(sed -n 's/.*"N_total": "\([0-9]*\)".*/\1/p' "$ATLAS" | head -1)
      echo "atlas_N_total	$nt"; echo "ladder_N_total	$N_TOTAL"
      [ "$nt" = "$N_TOTAL" ] || { echo "ATLAS_FAIL	N_total != the f-ladder's N"; fails=1; }
      for g in per_layer_flow_eq_N raw_marginal_sums_eq_N branch_masses_sum_eq_N; do
          v=$(sed -n "s/.*\"$g\": \([a-z]*\).*/\1/p" "$ATLAS" | head -1)
          echo "gate_$g	$v"; [ "$v" = "true" ] || { echo "ATLAS_FAIL	gate $g is not true"; fails=1; }
      done
      f=$(sed -n 's/.*"fails": \([0-9]*\).*/\1/p' "$ATLAS" | head -1)
      echo "gate_fails	$f"; [ "$f" = "0" ] || { echo "ATLAS_FAIL	fails != 0"; fails=1; }
      nb=$(grep -c '"global_pair"' "$ATLAS"); echo "branches	$nb"
      nl=$(grep -c '"marginal_quotient"' "$ATLAS"); echo "layers	$nl"
      bad=$(grep -o '"t_source": "[^"]*"' "$ATLAS" | grep -vc '"t-ladder"' || true)
      echo "branches_with_t_source_not_t_ladder	$bad"
      [ "$bad" = "0" ] || { echo "ATLAS_FAIL	some branch t_source is not \"t-ladder\""; fails=1; }
      echo "ATLAS_FAILS	$fails"
      exit $fails
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_ATLAS $rc

    # ---- C.2 XA-a / XA-b: the branch table and its two sum gates --------------------------------
    row_begin c_xa_ab
    (
      fails=0
      grep -o '{"global_pair":[^}]*}' "$ATLAS" \
        | sed -e 's/.*"global_pair": *\([0-9]*\).*"entry": *\([0-9]*\).*"exit": *\([0-9]*\).*"solutions": *"\([0-9]*\)".*"prefixes_t_units": *"\([0-9]*\)".*"t_source": *"\([^"]*\)".*/\1\t\2\t\3\t\4\t\5\t\6/' \
        > "$WORK/xa.tsv"
      echo "# XA-a/XA-b branch atlas"
      echo -e "global_pair\tentry\texit\tsolutions\tprefixes_t_units\tt_source"
      cat "$WORK/xa.tsv"
      SS=$(cut -f4 "$WORK/xa.tsv" | sum_bc)
      SP=$(cut -f5 "$WORK/xa.tsv" | sum_bc)
      TR=$(sed -n 's/.*"t_root_t_units": "\([0-9]*\)".*/\1/p' "$ATLAS" | head -1)
      echo "sum_solutions	$SS"
      echo "N_total	$N_TOTAL"
      [ "$SS" = "$N_TOTAL" ] && echo "XA_A_GATE	Sum_b solutions(b) == N  OK" || { echo "XA_A_FAIL	Sum_b solutions(b) != N"; fails=1; }
      echo "sum_prefixes_t_units	$SP"
      echo "t_root_t_units	$TR"
      TRUNK=$(echo "$TR - $SP" | bc)
      echo "shared_trunk_t_units	$TRUNK   # = t(root) - Sum_b prefixes(b); the root node above the branch fan"
      [ "$TRUNK" = "1" ] && echo "XA_B_GATE	Sum_b prefixes(b) + trunk == t(root), trunk == 1 (the root)  OK" \
                         || { echo "XA_B_FAIL	trunk = $TRUNK, expected exactly 1 (the root node)"; fails=1; }
      exit $fails
    ) >>"$RAW" 2>&1; rc=$?
    cp "$RAW" "$ARTDIR/xa_branches.tsv"
    row_end TR12_XA_AB $rc

    # ---- C.4 XA-24: the mod-24 integrity gate on EVERY headline count ---------------------------
    row_begin c_xa_mod24
    (
      fails=0
      echo "# XA-24 — the (mod 24) divisibility gate, paper-proved free order-48 action on sequences; Lean twenty_four_dvd_solution_count covers the record level"
      echo -e "quantity\tvalue\tmod24"
      chk(){ local name="$1" v="$2" m; m=$(echo "$v % 24" | bc); printf '%s\t%s\t%s\n' "$name" "$v" "$m"
             [ "$m" = "0" ] || { echo "MOD24_FAIL	$name is not divisible by 24"; fails=1; }; }
      chk "N_total" "$N_TOTAL"
      i=0
      while read -r fl; do chk "layer${i}_flow" "$fl"; i=$((i+1)); done < <(grep -o '"flow": "[0-9]*"' "$ATLAS" | sed 's/.*"\([0-9]*\)"$/\1/')
      # Per-branch counts are REPORTED, not gated: the order-24 group moves walks BETWEEN
      # top-level branches, so solutions(b) has no reason to be divisible by 24 and at n=9 it
      # demonstrably is not (2368 = 24*98.67).  Gating it would be a wrong invariant that fails
      # on a correct atlas; the divisibility theorem is about the TOTAL and about each cut, both
      # of which are gated above.
      j=0
      while read -r b; do
          m=$(echo "$b % 24" | bc); printf 'branch%d_solutions\t%s\t%s\t(reported, not gated)\n' "$j" "$b" "$m"
          j=$((j+1))
      done < <(cut -f4 "$WORK/xa.tsv")
      echo "MOD24_FAILS	$fails"
      exit $fails
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_XA_MOD24 $rc

    # ---- C.5 Q10(a): RE-SPECIFIED 2026-09-04 (Q-394 section 5; landed here 2026-09-05 as D5-08). ----
    #      As first written this row printed layer_flow/24 for every layer as an "orbit census" -- but
    #      the atlas gate per_layer_flow_eq_N forces flow == N, so the "census" was N/24 printed n times
    #      (n=9: 1088 x 9) -- and the promised "KW's orbit's rank" had no commanded source (the o3-cert's
    #      own line: class-rank NOT computed) and, AT n=31 ONLY, is 0 under KW-derived labels. (Q-478,
    #      2026-09-24: this said "is 0 under KW-derived labels anyway" with no scope. It is FALSE at n=9,
    #      where the labels are not anchor-derived: row c_q10a_kwrank measures rank3=13056 there and
    #      emits TR12_Q10A_KWRANK=NONVACUOUS -- see scripts/tr12_expected/n9/c_q10a_kwrank.txt.) Now:
    #        (i)   N/24 stated ONCE, as the identity it is (the free order-24 action on solutions);
    #        (ii)  the mod-24 gate on every layer flow (kept; paper-proved free action, Lean at record level);
    #        (iii) the census CONTENT: the per-layer MASK census by G-orbit-size class (entry counts per class) and the branching
    #              histogram, transcribed from the f-ladder sidecars f1c5_layer_stats_XX.json that
    #              --kc-build already wrote (orbit_size_census = [orbit_size, n_masks, n_entries] triples;
    #              branching.hist = [children, n_states] pairs; sidecar schema v2). Read, not computed:
    #              this is a transcription of Stage F's own sidecars (D5-15; where an f sidecar is schema v1, the
    #              census column alone comes from the same layer's t sidecar, Q-857 -- see the fallback below). A missing or unparseable
    #              sidecar FAILS the row, and the last layer's mass_total must equal N (the f-ladder's own
    #              count agreeing with --kc-count), so a transcription cannot silently skip a layer;
    #        (iv)  the KW-orbit-rank leg is NOT dropped any more: row c_q10a_kwrank below MEASURES it
    #              (N3, 2026-09-10). It is uncommanded everywhere, but vacuous only where the labels are
    #              anchor-derived (n=31); at n=9 it is measured NON-vacuous (Q-478 scope fix, 2026-09-24).
    #      Pinned by scripts/d5_08_q6_q10a_shell_gate.sh.
    row_begin c_q10a
    (
      echo "# Q10(a) — (i) the N/24 identity, stated once; (ii) the per-layer mod-24 gate; (iii) the per-layer"
      echo "# MASK census by G-orbit-size class (with per-class DP-entry counts) + branching histogram, transcribed from the f-ladder sidecars."
      echo "# (iv) KW-orbit-rank: MEASURED separately as TR12_Q10A_KWRANK (row c_q10a_kwrank, N3 2026-09-10);"
      echo "# this line used to ASSERT it was dropped. Q-394 §5 / D5-08."
      echo "N_div_24	$N_DIV24	# = N/24, the exact integer that 24 | N guarantees. Not an orbit count at any level (a record-level orbit count cannot exceed 31!/24 — TR-11 Q-642 note). NOT the number of walk-orbits: 24 is the record-level divisor, and at the orientation-explicit sequence level orbits have size 48, so N/24 is 2x the sequence-orbit count (TR-11 sec2 precision note; measured n=9: 544 walk-orbits, N/24 = 1088). Identical at every layer because every layer flow == N (gated in c_atlas)"
      echo "## per-layer flow mod-24 gate (atlas layers[k].flow)"
      echo -e "k\tflow\tflow_mod_24"
      fails=0; i=0
      while read -r fl; do
          m=$(echo "$fl % 24" | bc)
          printf '%d\t%s\t%s\n' "$i" "$fl" "$m"
          [ "$m" = "0" ] || fails=1
          i=$((i+1))
      done < <(grep -o '"flow": "[0-9]*"' "$ATLAS" | sed 's/.*"\([0-9]*\)"$/\1/')
      # the loop must have READ the layers (Codex, gpt-6-astra, F05-017#4): a missing atlas fails the
      # process substitution, which nothing propagates, and zero layers read as zero mod-24 failures.
      [ "$i" -eq "$N_PAIRS" ] || { echo "Q10A_FAIL	$i atlas layer flow(s) read from '$ATLAS', want $N_PAIRS"; fails=1; }
      echo "Q10A_LAYER_MOD24_FAILS	$fails"
      echo "## per-layer state census, transcribed from f1c5_layer_stats_XX.json (frame: canonical quotient, orbit-unweighted; mass_total = f-prefix mass)"
      echo -e "k\tn_masks\tn_entries\tmass_total\torbit_size_census[size,n_masks,n_entries]\tbranching_hist[children,n_states]"
      k=0; miss=0; last_mt=""; nv1=0; nt=0; noc=0; ntc=0
      while [ "$k" -le "$N_PAIRS" ]; do
          sc=$(printf '%s/f1c5_layer_stats_%02d.json' "$FDIR" "$k")
          if [ ! -s "$sc" ]; then printf '%d\tMISSING-SIDECAR\n' "$k"; miss=$((miss+1)); k=$((k+1)); continue; fi
          # every field read here is a top-level scalar or array on its own line in the v2 sidecar
          nm=$(sed -n 's/^  "n_masks": \([0-9]*\),*$/\1/p' "$sc" | head -1)
          ne=$(sed -n 's/^  "n_entries": \([0-9]*\),*$/\1/p' "$sc" | head -1)
          mt=$(sed -n 's/^  "mass_total": "\([0-9]*\)",*$/\1/p' "$sc" | head -1)
          oc=$(sed -n 's/^  "orbit_size_census": \(\[.*\]\),*$/\1/p' "$sc" | head -1)
          bh=$(grep -o '"branching": {[^}]*}' "$sc" | sed -n 's/.*"hist": \(\[.*\]\)}.*/\1/p' | head -1)
          if [ -z "$nm" ] || [ -z "$ne" ] || [ -z "$mt" ] || [ -z "$bh" ]; then
              printf '%d\tUNPARSED-SIDECAR\n' "$k"; miss=$((miss+1)); k=$((k+1)); continue
          fi
          # 🔴 PD-1 (Fable, 2026-09-11): the n=31 f ladder was built at befd4e1b (2026-07-17), one day before
          # orbit_size_census entered the sidecar schema (317dda34). Requiring it made this row a guaranteed FAIL
          # on the production data that no rehearsal could reach (rehearsal ladders are built by the current
          # binary). A schema-v1 sidecar has every other field; its census column is NA, not a failure.
          # Fable Q505-b: decide "schema v1" from the sidecar's OWN version tag, not from the census line's absence --
          # otherwise a v2 sidecar with a truncated or deleted census line would be labelled v1 and pass.
          sv=$(sed -n 's/^  "sidecar": "f1c5_layer_stats_v\([0-9]*\)",*$/\1/p' "$sc" | head -1)
          if [ -z "$oc" ]; then
              if [ "$sv" = 1 ]; then
                  # Q-857(b): a schema-v1 f sidecar has no census. The t sidecar of the same layer (schema v2,
                  # written by --kc-t-build over f's state set) carries one. COLUMN-SCOPED fallback: only the
                  # census column comes from t; n_masks/n_entries/mass_total/branching stay f's (t's mass_total
                  # is in t-units, not N). Preconditions MEASURED per layer, never assumed: t tagged v2, same
                  # n_masks, same n_entries, and the census's own column sums equal them. Any miss is a row FAIL
                  # (T-CENSUS-MISMATCH), never a silent NA. Without $TDIR or a t sidecar: NA, as before.
                  tc=""; [ -n "$TDIR" ] && tc=$(printf '%s/t_layer_stats_%02d.json' "$TDIR" "$k")
                  if [ -n "$tc" ] && [ -s "$tc" ]; then
                      tnm=$(sed -n 's/^  "n_masks": \([0-9]*\),*$/\1/p' "$tc" | head -1)
                      tne=$(sed -n 's/^  "n_entries": \([0-9]*\),*$/\1/p' "$tc" | head -1)
                      toc=$(sed -n 's/^  "orbit_size_census": \(\[.*\]\),*$/\1/p' "$tc" | head -1)
                      tsv=$(sed -n 's/^  "sidecar": "f1c5_layer_stats_v\([0-9]*\)",*$/\1/p' "$tc" | head -1)
                      # %.0f, not %d (Codex, gpt-6-astra, F04-020#7): a 32-bit-%d awk (mawk) printed the k=16
                      # entry sum 83,585,570,784 as 2147483647 and the row read T-CENSUS-MISMATCH on correct sidecars.
                      csm=$(printf '%s' "$toc" | tr -d '[]' | tr ',' '\n' | awk 'NR%3==2{a+=$1} NR%3==0{b+=$1} END{printf "%.0f %.0f", a, b}')
                      # Q-904 (CX-246; Codex LSD R18d). The checks above cannot see the orbit-size column:
                      # a census with one row's size key changed (8 -> 12) still matches every count. K28
                      # (CX-241) makes verify.c require, on every layer, mask count == the Burnside count of
                      # G-orbits of k-subsets of the N_PAIRS pairs, so every orbit is present and
                      # sum(size * n_masks) over the census must equal C(N_PAIRS, k). MEASURED before adoption
                      # (2026-10-01): true on all 10 n=9 golden layers and on all 32 published n=31 t sidecars.
                      # It needs no mask list (the mask lists are not in the published tree), and it is a
                      # count identity, NOT a proof that t's masks are f's masks. Also compared: the branching
                      # histogram (t's equals f's on all 32 published n=31 layers, measured the same day).
                      osm=$(printf '%s' "$toc" | tr -d '[]' | tr ',' '\n' | awk 'NR%3==1{s=$1} NR%3==2{a+=s*$1} END{printf "%.0f", a}')
                      csub=$(awk -v n="$N_PAIRS" -v k="$k" 'BEGIN{c=1; for(i=1;i<=k;i++) c=c*(n-k+i)/i; printf "%.0f", c}')
                      tbh=$(grep -o '"branching": {[^}]*}' "$tc" | sed -n 's/.*"hist": \(\[.*\]\)}.*/\1/p' | head -1)
                      ntc=$((ntc+1)); [ -n "$toc" ] && [ "$osm" != "$csub" ] && noc=$((noc+1))
                      if [ "$tsv" = 2 ] && [ -n "$toc" ] && [ "$tnm" = "$nm" ] && [ "$tne" = "$ne" ] && [ "$csm" = "$nm $ne" ] && [ "$osm" = "$csub" ] && [ -n "$tbh" ] && [ "$tbh" = "$bh" ]; then
                          oc="$toc"; nt=$((nt+1))
                      else
                          printf '%d\tT-CENSUS-MISMATCH\tf(n_masks=%s,n_entries=%s) t(v%s,n_masks=%s,n_entries=%s,census_sums=%s,size_weighted_masks=%s,C(%s,%d)=%s,branching_hist_equal=%s)\n' "$k" "$nm" "$ne" "${tsv:-?}" "${tnm:-?}" "${tne:-?}" "${csm:-?}" "${osm:-?}" "$N_PAIRS" "$k" "$csub" "$([ -n "$tbh" ] && [ "$tbh" = "$bh" ] && echo yes || echo no)"
                          miss=$((miss+1)); k=$((k+1)); continue
                      fi
                  else oc="NA:schema-v1-sidecar"; nv1=$((nv1+1)); fi
              else printf '%d\tUNPARSED-SIDECAR\n' "$k"; miss=$((miss+1)); k=$((k+1)); continue; fi
          fi
          printf '%d\t%s\t%s\t%s\t%s\t%s\n' "$k" "$nm" "$ne" "$mt" "$oc" "$bh"
          [ "$k" -eq "$N_PAIRS" ] && last_mt="$mt"
          k=$((k+1))
      done
      # silent when every sidecar is schema v2, so the n=9 golden does not move
      [ "$nv1" -gt 0 ] && echo "Q10A_SIDECAR_SCHEMA	v1 on $nv1 layer(s): no orbit_size_census (built before sidecar schema v2, 317dda34); that column is NA there, every other field is read and gated"
      [ "$nt" -gt 0 ] && echo "Q10A_CENSUS_SOURCE	t_layer_stats_XX.json (kind=t, schema v2) on $nt layer(s): the f sidecar is schema v1 there; on each such layer the t sidecar's n_masks, n_entries and branching histogram equal f's, its census sums to n_masks and n_entries, and its orbit-size-weighted mask count equals C($N_PAIRS,k). These are count checks, not a mask-by-mask comparison of the two state sets. All other columns are f's (Q-857, Q-904)"
      # Q-904: silent unless a t census was consulted, so the n=9 golden (all f sidecars v2) does not move
      if [ "$ntc" -gt 0 ]; then
          if [ "$noc" -eq 0 ]; then echo "TR12_Q10_CENSUS_ORBITCHECK=PASS"
          else echo "Q10A_CENSUS_ORBITCHECK_MISSES	$noc layer(s): orbit-size-weighted mask count != C($N_PAIRS,k)"; echo "TR12_Q10_CENSUS_ORBITCHECK=FAIL"; fi
      fi
      echo "Q10A_SIDECARS_MISSING	$miss"
      if [ "$last_mt" = "$N_TOTAL" ]; then echo "Q10A_LAST_LAYER_MASS_EQ_N	YES ($last_mt)"
      else echo "Q10A_LAST_LAYER_MASS_EQ_N	NO (sidecar k=$N_PAIRS mass_total='$last_mt', N=$N_TOTAL)"; fails=1; fi
      exit $(( (fails || miss) ? 1 : 0 ))
    ) >>"$RAW" 2>&1; rc=$?
    cp "$RAW" "$ARTDIR/q10_orbit_census.tsv"
    row_end TR12_Q10A $rc

    # ---- C.5b Q10(a) KW-ORBIT-RANK — the dropped leg, given a token and a producer (N3, 2026-09-10).
    #      Line (iv) of the row above used to be the whole treatment: a comment reading "KW-orbit-rank:
    #      DROPPED (no commanded source; 0 under KW-derived labels)". Neither half was checked, and the
    #      second was only HALF true: it holds at n=31, where the labels are anchor-derived, and is
    #      measured FALSE at n=9 (rank3=13056, TR12_Q10A_KWRANK=NONVACUOUS in the n=9 golden). This
    #      comment said "Both halves of that were true" until 2026-09-24 (Q-478). Prose in a golden is
    #      not a verdict a reader can grep -- so from
    #      outside, "dropped" was indistinguishable from "forgotten". It now has its own whole-line
    #      token, and the token is EMPTY only when both halves are MEASURED to hold:
    #        (1) the o3-cert supplies no class/orbit rank (checked by field name, so a future producer
    #            ENDS the null instead of aging it into a lie), and
    #        (2) rank_O3(anchor) = 0, which forces the orbit rank to 0 whatever a producer computed.
    #      TR12_Q10A itself is deliberately NOT relabelled: that row measures four live things (N/24,
    #      the per-layer mod-24 gate, the sidecar state census, the last-layer mass identity) and is
    #      pinned PASS/FAIL by scripts/a2_slot_verdict_gate.sh. Calling it EMPTY would be a worse
    #      conflation than the one this change exists to remove.
    #      Zero marginal cost: it re-reads a2_q1's certificate and runs nothing.
    row_begin c_q10a_kwrank
    Q10AKW_VF="$WORK/q10a_kwrank_verdict.txt"
    q10a_kwrank_measure "$ARTDIR/q1_rank.json" "$Q10AKW_VF" >>"$RAW" 2>&1
    Q10AKW_VAL=$(sed -n 's/^TR12_Q10A_KWRANK=//p' "$Q10AKW_VF" | head -1)
    if [ -z "${Q10AKW_VAL:-}" ]; then
        echo "q10a_error	q10a_kwrank_measure produced no TR12_Q10A_KWRANK= line" >>"$RAW"
        Q10AKW_VAL="ERROR:producer-emitted-no-verdict"
    fi
    cp "$RAW" "$ARTDIR/q10_kwrank.tsv"
    row_end_val TR12_Q10A_KWRANK 0 "$Q10AKW_VAL"

    # ---- C.6 Q6 (REDUCED FORM, QUERY_INVENTORY §3.1) + the anchor's per-layer class statistics -----
    #      The atlas carries per-layer per-DISTANCE-CLASS mass, not per-(state,choice) mass.  The
    #      spec's per-choice argmax/argmin needs a new emitter.  This ships the reduced table and
    #      SAYS SO in the artifact; it is never presented as the spec's table.
    #
    #      D5-08 (2026-09-05; Q-394 section 3 / Codex A09 f3 / Q-48). Until this date the last two
    #      columns were anchor_mass_below / anchor_percentile, read from the --kc-trace mass_below
    #      column. mass_below is the O3 rank-block contribution at that step (n=9 k=1: 2720, beside a
    #      g_parent of 2368 -- it is not bounded by anything a percentile is bounded by), and at full-31
    #      it is identically 0 for KW by the labeling theorem. Replaced by the two statistics Q-394
    #      defines, computed for the anchor walk from the atlas by_class masses and the anchor's own
    #      transition class per step (the dclass column of --kc-profile --kc-tsv; O3-independent):
    #        anchor_class_mass_k = m_k(d_k)             the mass of the anchor's class at layer k
    #        anchor_p_k          = m_k(d_k) / N         P(a uniform SUPER walk takes the anchor's class at k)
    #        anchor_class_pct_k  = sum_{d : m_k(d) <= m_k(d_k)} m_k(d) / N
    #                              the share of walks whose step-k class is no heavier than the anchor's
    #                              (== 1 when the anchor's class is the layer argmax)
    #      Both are defined for every walk and need no Q3 join. The consumer (solve.py atlas_emit_q6)
    #      emits the same two for KW at n=31 and -1 below it; this leg computes them for the reduced-n
    #      anchor as well, so the fixture is live at n=9 -- Q-394 section 3 pre-registered the n=9 values
    #      (anchor classes 1,2,2,4,2,2,1,4,2; anchor_p .544118 ...; anchor_class_pct 1 1 1 .419118 1 1 1
    #      .209559 1), and c_q6.txt carries them. Pinned by scripts/d5_08_q6_q10a_shell_gate.sh.
    row_begin c_q6
    (
      echo "# Q6 — REDUCED FORM (QUERY_INVENTORY §3.1): per-layer per-DISTANCE-CLASS mass."
      echo "# The spec's per-(state,choice) argmax/argmin is NOT served by this atlas schema."
      echo "# §9 already rules the per-layer argmin 'loneliest corridor' figure fodder, not a headline."
      echo "# anchor_* (Q-394 §3): the anchor's transition class d_k at layer k (profile dclass, step k+1), its class"
      echo "# mass m_k(d_k), anchor_p = m_k(d_k)/N, anchor_class_pct = sum_{d: m_k(d) <= m_k(d_k)} m_k(d)/N. Label-free."
      echo -e "k\tflow\td1\td2\td3\td4\td6\tanchor_d\tanchor_class_mass\tanchor_p\tanchor_class_pct"
      # the anchor's class per step from --kc-profile --kc-tsv (column 6 = dclass); step s = layer s-1
      awk -F'\t' '$1 ~ /^[0-9]+$/ { print $1-1 "\t" $6 }' "$ARTDIR/q3_profile_exact.tsv" > "$WORK/q6_ad.tsv" 2>/dev/null || true
      i=0; fails=0
      while read -r line; do
          fl=$(printf '%s' "$line" | sed -n 's/.*"flow": "\([0-9]*\)".*/\1/p')
          d1=$(printf '%s' "$line" | sed -n 's/.*"d1": "\([0-9]*\)".*/\1/p')
          d2=$(printf '%s' "$line" | sed -n 's/.*"d2": "\([0-9]*\)".*/\1/p')
          d3=$(printf '%s' "$line" | sed -n 's/.*"d3": "\([0-9]*\)".*/\1/p')
          d4=$(printf '%s' "$line" | sed -n 's/.*"d4": "\([0-9]*\)".*/\1/p')
          d6=$(printf '%s' "$line" | sed -n 's/.*"d6": "\([0-9]*\)".*/\1/p')
          ad=$(awk -F'\t' -v k="$i" '$1==k{print $2}' "$WORK/q6_ad.tsv"); ad=${ad:-NA}
          am=NA; ap=NA; pc=NA; for _f in "$fl" "$d1" "$d2" "$d3" "$d4" "$d6"; do [ -n "$_f" ] || { echo "Q6_FAIL	layer $i: a flow/d-class field is missing or not a quoted integer in this atlas record (FV2 D1289)"; fails=1; break; }; done
          if [ "$ad" != "NA" ] && [ -n "$fl" ]; then
              case "$ad" in 1) am=$d1 ;; 2) am=$d2 ;; 3) am=$d3 ;; 4) am=$d4 ;; 6) am=$d6 ;; *) am="" ;; esac
              if [ -z "$am" ]; then
                  echo "Q6_FAIL	layer $i: anchor class '$ad' is not one of the atlas classes {1,2,3,4,6}"; am=NA; fails=1
              else
                  ap=$(ratio9 "$am" "$N_TOTAL")
                  le=0
                  for m in "$d1" "$d2" "$d3" "$d4" "$d6"; do
                      [ "$(echo "$m <= $am" | bc)" = 1 ] && le=$(echo "$le + $m" | bc)
                  done
                  pc=$(ratio9 "$le" "$N_TOTAL")
              fi
          fi
          printf '%d\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$i" "$fl" "$d1" "$d2" "$d3" "$d4" "$d6" "$ad" "$am" "$ap" "$pc"
          i=$((i+1))
      done < <(grep '"marginal_quotient"' "$ATLAS")
      # (Codex, gpt-6-astra, F05-017#4) zero layers read from a missing atlas is not a clean table
      [ "$i" -eq "$N_PAIRS" ] || { echo "Q6_FAIL	$i atlas layer(s) read from '$ATLAS', want $N_PAIRS"; fails=1; }
      exit $fails
    ) >>"$RAW" 2>&1; rc=$?
    cp "$RAW" "$ARTDIR/q6_layer_mass.tsv"
    row_end TR12_Q6 $rc

    # ---- C.7 V1 / V2 / V5 source tables (figures are PENDING:viz) ------------------------------
    row_begin c_v1
    (
      echo "# V1 positional-marginal field — source: atlas.layers[k].marginal_raw (RAW frame)"
      echo -e "k\tpair\tmass"
      i=0
      while read -r line; do
          printf '%s' "$line" | grep -o '"pair[0-9]*": "[0-9]*"' \
            | sed -e "s/\"pair\([0-9]*\)\": \"\([0-9]*\)\"/$i\t\1\t\2/"
          i=$((i+1))
      done < <(grep -o '"marginal_raw": {[^}]*}' "$ATLAS") > "$WORK/v1_rows.tsv"
      cat "$WORK/v1_rows.tsv"
      # 🔴 F-5 D11 (2026-09-08): an atlas with every marginal_raw block stripped produced a header-only
      # table and PASSED (mutant E4). The table is now checked against the atlas it came from: one raw
      # block per layer row (every layer row carries marginal_quotient; the count must equal N_PAIRS),
      # and each layer's raw marginal must sum to N exactly -- in bc, the masses are 192-bit at full-31.
      # Success output is unchanged; only a failure prints.
      fails=0
      nblk=$(grep -c '"marginal_raw"' "$ATLAS"); nlay=$(grep -c '"marginal_quotient"' "$ATLAS")
      [ "$nblk" -gt 0 ] && [ "$nblk" -eq "$nlay" ] && [ "$nlay" -eq "$N_PAIRS" ] \
        || { echo "V1_FAIL	marginal_raw blocks=$nblk layer rows=$nlay N_PAIRS=$N_PAIRS -- every layer must carry a raw marginal"; fails=1; }
      k=0
      while [ "$k" -lt "$nblk" ]; do
          s=$(awk -F'\t' -v k="$k" '$1==k {printf "%s+", $3} END{print "0"}' "$WORK/v1_rows.tsv" | BC_LINE_LENGTH=0 bc)
          [ "$s" = "$N_TOTAL" ] || { echo "V1_FAIL	layer k=$k raw marginal sums to $s, not N=$N_TOTAL"; fails=1; }
          k=$((k+1))
      done
      exit $fails
    ) >>"$RAW" 2>&1; rc=$?
    cp "$RAW" "$ARTDIR/v1_field.tsv"
    row_end TR12_V1_TSV $rc

    row_begin c_v2
    (
      echo "# V2 mass river — REDUCED FORM (§3.1): split by distance class of the k-th transition,"
      echo "# which is the spec's own parenthetical alternative. branch_atlas[] carries per-branch"
      echo "# TOTALS only, so a per-layer-per-branch split is NOT available from this schema."
      echo -e "k\td1\td2\td3\td4\td6"
      # 🔴 F-5 ROUND 4 B2 (2026-09-11). This row had NO assertion of any kind. An atlas with every
      # `by_class` object stripped drives the loop zero times, prints a header-only table, and exits
      # 0 -- and an atlas with ONE CELL DELETED prints a short row and exits 0. Both measured by the
      # reviewer. This is round 1's D11 class, which was fixed for `c_v1` next door (:3464) and never
      # swept to its siblings -- fix the class, not the instance. Checked against the atlas the table
      # came from, in bc, because the masses are 192-bit at full-31. Success output is UNCHANGED;
      # only a failure prints, so no golden moves.
      i=0
      while read -r line; do
          printf '%d\t%s\t%s\t%s\t%s\t%s\n' "$i" \
            "$(printf '%s' "$line" | sed -n 's/.*"d1": "\([0-9]*\)".*/\1/p')" \
            "$(printf '%s' "$line" | sed -n 's/.*"d2": "\([0-9]*\)".*/\1/p')" \
            "$(printf '%s' "$line" | sed -n 's/.*"d3": "\([0-9]*\)".*/\1/p')" \
            "$(printf '%s' "$line" | sed -n 's/.*"d4": "\([0-9]*\)".*/\1/p')" \
            "$(printf '%s' "$line" | sed -n 's/.*"d6": "\([0-9]*\)".*/\1/p')"
          i=$((i+1))
      done < <(grep -o '"by_class": {[^}]*}' "$ATLAS") | tee "$WORK/v2_rows.tsv"
      fails=0
      nbc=$(grep -c '"by_class"' "$ATLAS"); nlay=$(grep -c '"marginal_quotient"' "$ATLAS")
      nrow=$(grep -c . "$WORK/v2_rows.tsv")
      [ "$nbc" -gt 0 ] && [ "$nbc" -eq "$nlay" ] && [ "$nlay" -eq "$N_PAIRS" ] && [ "$nrow" -eq "$N_PAIRS" ] \
        || { echo "V2_FAIL	by_class blocks=$nbc layer rows=$nlay emitted rows=$nrow N_PAIRS=$N_PAIRS -- every layer must carry a class split and emit one row"; fails=1; }
      # MEASURED on the n=9 atlas before this was written, not assumed: at every layer the five class
      # masses sum to N_total exactly (and the layer flow equals N_total). A deleted or altered cell
      # breaks this sum; a whole-row permutation does NOT, and that limit is stated in QUERY_INVENTORY.
      while IFS=$'\t' read -r k a b c d e; do
          [ -n "$k" ] || continue
          for v in "$a" "$b" "$c" "$d" "$e"; do
              case "$v" in ''|*[!0-9]*) echo "V2_FAIL	layer k=$k has a non-numeric or missing class mass"; fails=1 ;; esac
          done
          s=$(printf '%s+%s+%s+%s+%s\n' "${a:-0}" "${b:-0}" "${c:-0}" "${d:-0}" "${e:-0}" | BC_LINE_LENGTH=0 bc)
          [ "$s" = "$N_TOTAL" ] || { echo "V2_FAIL	layer k=$k class masses sum to $s, not N=$N_TOTAL"; fails=1; }
      done < "$WORK/v2_rows.tsv"
      exit $fails
    ) >>"$RAW" 2>&1; rc=$?
    cp "$RAW" "$ARTDIR/v2_river.tsv"
    row_end TR12_V2_TSV $rc

    row_begin c_v5
    (
      echo "# V5 transition grammar — REDUCED FORM (§3.1): P(distance class | layer k)."
      echo "# The spec's second dimension (new-pair category) is ABSENT from this atlas schema."
      echo -e "k\tclass\tmass\tp"
      i=0
      while read -r line; do
          fl=$(printf '%s' "$line" | sed -n 's/.*"flow": "\([0-9]*\)".*/\1/p')
          for c in d1 d2 d3 d4 d6; do
              m=$(printf '%s' "$line" | sed -n "s/.*\"$c\": \"\([0-9]*\)\".*/\1/p")
              p=$(ratio9 "$m" "$fl")
              printf '%d\t%s\t%s\t%s\n' "$i" "$c" "$m" "$p"
          done
          i=$((i+1))
      done < <(grep '"marginal_quotient"' "$ATLAS") | tee "$WORK/v5_rows.tsv"
      # 🔴 F-5 ROUND 4 B2 (2026-09-11), the sibling of the c_v2 fix above and the same D11 class.
      # This row also had no assertion: a stripped atlas printed a header and exited 0.
      fails=0
      nrow=$(grep -c . "$WORK/v5_rows.tsv")
      [ "$nrow" -eq $((5 * N_PAIRS)) ] \
        || { echo "V5_FAIL	emitted $nrow rows, expected 5 x N_PAIRS = $((5 * N_PAIRS))"; fails=1; }
      # 🔴 F-5 ROUND 5 O2(r5) (2026-09-11). The row count alone does NOT catch a deleted cell: the
      # emitter loops over the FIXED list d1..d6, so a missing `"d2": "N"` in the atlas yields an
      # EMPTY mass in a row that still counts. Measured by the reviewer: c_v5 exited 0 publishing an
      # empty mass and p=NA. The V2 cross-check below does not catch it either, because BOTH readers
      # see the same absence and AGREE -- two instruments agreeing about nothing is not corroboration,
      # the same shape as a gate passing when its subject is absent. c_v2 has this guard; c_v5 was
      # given the count and the cross-check and not this one. No published number escapes today
      # (c_v2's per-layer sum catches the atlas) but c_v5 must not report PASS over a table it
      # cannot vouch for.
      awk -F'\t' '$1 ~ /^[0-9]+$/ {
             if ($3 == "" || $3 !~ /^[0-9]+$/) { printf "V5_FAIL\t(k=%s,%s) mass is empty or non-numeric: %s\n", $1, $2, ($3==""?"<empty>":$3); bad=1 }
             if ($4 == "" || $4 == "NA")       { printf "V5_FAIL\t(k=%s,%s) p is %s -- a probability was not computed\n", $1, $2, ($4==""?"<empty>":$4); bad=1 }
           } END { exit bad?1:0 }' "$WORK/v5_rows.tsv" || fails=1
      # CROSS-INSTRUMENT: V5's mass column is the same quantity V2 prints, reached by a different
      # extraction (per-class sed inside a flow loop vs one by_class object). They must agree cell
      # for cell. Two readers of one field disagreeing is the defect; agreeing is the check.
      if [ -s "$WORK/v2_rows.tsv" ]; then
          # 🔴 CODEX KCP1 FINDING 3 (2026-09-11), and it is MY defect from the night before.
          # This stored numeric-looking fields WITHOUT forcing strings, so `m[key] != $3` compared
          # them as awk DOUBLES. Measured: 1000 vs 1001 -> FAIL (correct); 10^39 vs 10^39+1 -> rc 0,
          # SILENT; 10^39 vs 10^39+10^20 -> rc 0, SILENT. n=9 masses are small enough that doubles
          # are exact, which is precisely why the n=9 battery could never catch it -- and full-31
          # masses are 192-bit, where it is blind to a difference of 10^20.
          # I wrote "never awk -- the masses are 192-bit at full-31 and awk will silently round"
          # into the brief for the lane that built the c_v2 guard beside this one, and then wrote
          # this. Forcing both sides to strings ("" concatenation) makes the comparison lexical and
          # exact, which is what a 40-digit decimal needs.
          awk -F'\t' 'NR==FNR{n=split("d1 d2 d3 d4 d6",C," ");for(j=1;j<=n;j++)m[$1"\t"C[j]]=($(j+1) "");next}
                       {key=$1"\t"$2; v=($3 "");
                        if(!(key in m)){printf "V5_FAIL\t(k=%s,%s) has no V2 counterpart\n",$1,$2;bad=1}
                        else if(m[key] != v){printf "V5_FAIL\t(k=%s,%s) mass %s != V2 mass %s\n",$1,$2,$3,m[key];bad=1}}
                       END{exit bad?1:0}' "$WORK/v2_rows.tsv" "$WORK/v5_rows.tsv" || fails=1
      else
          echo "V5_FAIL	V2's row file is absent or empty -- the cross-check could not run, which is not agreement"; fails=1
      fi
      exit $fails
    ) >>"$RAW" 2>&1; rc=$?
    cp "$RAW" "$ARTDIR/v5_grammar.tsv"
    row_end TR12_V5_TSV $rc
fi

# ---- the rows that remain genuinely blocked -----------------------------------------------------
row_skip c_xa_cd  TR12_XA_CD  "SKIP:xa-throughput-anchors" "needs the R-1 orbit-engine throughput anchors (36.14x work factor, 19.8x wall at 1T, nodes/sec hedged x2) — they are campaign measurements, not atlas fields, so the EXHAUSTIBLE/INFEASIBLE verdict cannot be derived from atlas.json alone"
row_skip c_q10b   TR12_Q10B   "PENDING:--kc-coset-census" "PENDING:--kc-coset-census — the (Z/2)^6 coset labelling of the transversal is not aggregated by any subcommand"
# The atlas consumer LANDED 2026-08-22 — in solve.py, not scripts/atlas_queries.py (the single-file
# rule: all Python lives in solve.py).  It writes the same tables this driver computes in awk+bc.
# ⚠ THIS COMMENT USED TO END "so running both is a genuine two-implementation cross-check of every
# atlas-derived number." IT WAS AN OVERSTATEMENT AND R5 (item 1a) CAUGHT IT: measured, `grep -n
# 'consumer/'` outside comments returned 0 hits, so each side was diffed only against ITS OWN
# golden and never against the other. Two implementations existed; the cross-check did not.
# It does now, but only over the part that is genuinely comparable: row c_xcheck below compares
# per-layer per-distance-class MASS, as integers, across all six emitted tables. The `p` columns
# and every table without a (k, d, mass) shape are still NOT cross-checked, so do not read this
# paragraph as covering "every atlas-derived number" either. (Q-615, 2026-09-26: each side's `p` cells are now re-derived from its own integers -- xcheck_shell_ratios, TR12_RATIO_COLUMNS -- and the shell anchor is compared with the consumer's King Wen at n=31; the two sides' `p` TEXTS are still never compared.)
if [ "$SCAN_OK" -eq 0 ] || [ ! -s "$ATLAS" ]; then
    row_skip c_consumer TR12_ATLAS_CONSUMER "SKIP:no-atlas" "no atlas.json — Group B did not produce one, so there is nothing for the consumer to read"
elif _PYS_CON=$(py_import_state solve); [ "$_PYS_CON" = BROKEN ]; then row_broken c_consumer TR12_ATLAS_CONSUMER "import solve"; elif [ "$_PYS_CON" = PRESENT ] && { _aq=$(PYTHONPATH="$REPO_ROOT" python3 -c 'import solve; print("ATLAS_QUERIES=" + ("YES" if hasattr(solve, "atlas_queries") else "NO"))' 2>/dev/null); _aqrc=$?; [ "$_aqrc" -ne 0 ] || [ "$(grep -c '^ATLAS_QUERIES=' <<<"$_aq")" != 1 ] || ! grep -qxE 'ATLAS_QUERIES=(YES|NO)' <<<"$_aq"; }; then row_broken c_consumer TR12_ATLAS_CONSUMER "import solve (the atlas_queries probe, rc=$_aqrc)"; elif [ "$_PYS_CON" = PRESENT ] && grep -qx 'ATLAS_QUERIES=YES' <<<"$_aq"; then   # Q-1161 (Codex gpt-6-astra Q835-U5 #9): the attribute probe answers YES or NO in a token (round 2, Codex Q1161-F #1: read as that one token line, so a diagnostic line beside it is not PENDING), and any other end of that second interpreter (a kill, a crash) is BROKEN, not PENDING; ABSENT and NO stay PENDING. Q-987 sibling (the probe CX-316 did not count): a crash in solve.py read as PENDING:atlas-consumer, "a pre-2026-08-22 checkout"; BROKEN now fails the row
    row_begin c_consumer
    (
      crc=0
      # (a) the consumer's OWN reduced-n brute-force gate, over the very atlas just produced.
      #     It needs the explicit enumeration to check against, which only exists at reduced n.
      # 🔴 2026-09-11: was `-le 13`. The explicit enumeration is 26,112 walks at n=9 and 2.06e12 at
      # n=13; a1_q6_oracle refuses n>9 for exactly that reason and this row disagreed with it. At n=13
      # it filled the orchestrator's disk. Same bound as the oracle; n=31 takes the skip branch as before.
      if [ "$N_PAIRS" -le 9 ]; then
          "$SOLVE" --kc-enum "$FDIR" > "$WORK/walks.txt" 2>/dev/null || crc=1
          ( cd "$REPO_ROOT" && python3 solve.py --atlas-selftest "$ATLAS" \
              --atlas-walks "$WORK/walks.txt" --atlas-q3-trace "$ARTDIR/q3_profile.txt" ) || crc=1
      else
          echo "[consumer] --atlas-selftest SKIPPED: it needs an explicit --kc-enum of the whole"
          echo "[consumer] universe, which is only possible at reduced n (here n=$N_PAIRS)."
      fi
      # (b) the tables themselves, cross-checkable against the awk+bc legs above.
      ( cd "$REPO_ROOT" && python3 solve.py --atlas-queries "$ATLAS" \
          --atlas-out "$ARTDIR/consumer" --atlas-q3-trace "$ARTDIR/q3_profile.txt" ) || crc=1
      exit $crc
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_ATLAS_CONSUMER $rc
else
    row_skip c_consumer TR12_ATLAS_CONSUMER "PENDING:atlas-consumer" "solve.py on this tree has no atlas_queries entry point (pre-2026-08-22 checkout). The numeric legs (XA-a/b, XA-24, Q10a, Q6, V1, V2, V5) were computed by this driver in awk+bc instead."
fi

# ---- C.x  the two-implementation cross-check, which did not exist until now -------------------
# 🔴 R5 item 1a (ACCEPTED, 2026-09-11). The comment below row c_consumer claimed that running both
# implementations was "a genuine two-implementation cross-check of every atlas-derived number."
# MEASURED: `grep -n 'consumer/'` outside comments returned 0 hits. Each side was diffed only
# against ITS OWN golden, and at n=31 those goldens are minted by the run itself. Two
# implementations existed; the cross-check did not. R5 offered a reword or this row, and preferred
# this row, because it is a real n-INDEPENDENT gate on the EMITTERS: it would have caught
# `v2-class-swap` at n=31 without waiting for the RCQ04 F1 lift.
# ⚠ THIS SENTENCE ALSO CLAIMED `ratio-zero`, AND THAT WAS WRONG. Measured (KCP2 §5): `ratio-zero`
# blanks only `_atlas_f` output (`solve.py:12446`), i.e. the DERIVED ratio columns; this row
# compares per-class MASS as integers and never reads a ratio, so `--atlas-fault ratio-zero`
# against the committed n=9 atlas gives `c_xcheck` rc 0. `ratio-zero` is caught by
# `TR12_Q6_EXTREMES`, not here. An overclaim about what a gate covers is the same defect class as
# a gate that does not run -- both make a reader stop looking.
#
# WHAT IS COMPARED. Both sides publish per-layer per-distance-class mass, but in DIFFERENT SHAPES --
# the shell rows write WIDE tables (k, d1..d6) and the consumer writes LONG ones (k, d, mass, ...) --
# so this is a reshape-and-compare, not a diff, and that is why a naive `diff` was never going to
# work here. Six tables are normalised to (k, d, mass) and every cell must agree across all six:
# shell v2_river / q6_layer_mass / v5_grammar against consumer v2_river / q6_layer_mass / v5_grammar.
# INTEGERS ONLY -- the `p` columns are awk doubles on one side and 17-significant-digit decimals on
# the other, and the c_v5 doubles defect of 2026-09-11 is the precedent for not comparing them here.
#
# WHAT IT DOES NOT SEE, stated so the row is not read as more than it is. A whole-row class
# permutation IN THE ATLAS appears identically on both sides, because both sides read that atlas.
# This gate covers the EMITTERS, not the producer. Item 2's limit is untouched by it.
#
# RED TEST, EXECUTED 2026-09-11 against the real n=9 artifacts, both directions:
#   clean            -> rc 0, silent
#   d1/d2 masses transposed at layer 0 of the consumer's v2_river.tsv (R5's `v2-class-swap` shape):
#     XCHECK_FAIL  layer 0 class d1: shell/v2_river says 14208, cons/v2_river says 9216
#     XCHECK_FAIL  layer 0 class d2: shell/v2_river says 9216, cons/v2_river says 14208
#     rc 1
# ⚠ THE FAIL DIRECTION HAS NO AUTOMATED GATE, deferred with a reason rather than skipped: a gate
# in the q7ranks/q2 extract-and-execute style would have to build a full n=9 atlas AND run the
# consumer to have anything to compare -- roughly 3 minutes inside CORE on every push, against
# ~30 s for the ladder-only gates. The row itself DOES run at n=9 on every battery run, so the
# PASS direction is exercised continuously; only the FAIL direction rests on the measurement above.
# Backlog Q-488.
# ---- the shell's own ratio columns (Q-615, ruled by Fable 2026-09-19) --------------------------
# Row c_xcheck below compares MASSES. Nothing checked the shell's ratio cells -- c_q6's anchor_p
# and anchor_class_pct, c_v5's p -- at n=31; only the n=9 goldens pinned them. And at n=31 the
# anchor IS King Wen, so the shell's anchor_p and the consumer's kw_p are the SAME quantity, yet
# the two were never compared. This function does both, in bc, on the published tables:
#   (1) every shell ratio cell must be its integers' ratio rounded to 9 places, judged by the
#       inequality 2*|T*den - num*10^9| <= den (T = the cell in units of 10^-9). That is not
#       ratio9's formula re-run, so a wrong ratio9 cannot vouch for itself;
#   (2) where the consumer publishes King Wen's class (kw_d >= 0: n=31 only), the shell's anchor
#       class and anchor class mass must equal the consumer's kw_d and kw_class_mass as strings.
#       With (1) here and TR12_Q6_EXTREMES on the consumer side, equal integers mean equal ratios.
# Integer cells are compared as STRINGS ("" concatenation): an awk field that looks numeric is
# compared as a double, blind to a difference of 48 at 39 digits (the KCP2 section 2.1 class).
# Silent on success; every failure is an XCHECK_FAIL line and rc 1. bc output of any kind,
# including a bc error, is a failure. Pinned by tests.py TestQ615ShellRatioLeg.
xcheck_shell_ratios(){  # xcheck_shell_ratios SHELL_Q6 SHELL_V5 CONS_Q6_EXTREMES N_TOTAL
    local q6="$1" v5="$2" q6x="$3" nt="$4" f prog out
    for f in "$q6" "$v5" "$q6x"; do
        [ -r "$f" ] || { echo "XCHECK_FAIL	ratio re-derivation: $f is absent -- a check that cannot read its subject FAILS"; return 1; }
    done
    [[ "$nt" =~ ^[0-9]+$ ]] || { echo "XCHECK_FAIL	ratio re-derivation: N_total '$nt' is not an integer"; return 1; }
    prog=$(awk -F'\t' -v Q6="$q6" -v V5="$v5" -v N="$nt" '
      function units(t,  a, fp, u) {
          if (t !~ /^[0-9]+(\.[0-9]+)?$/) return ""
          split(t, a, "."); fp = a[2]
          if (length(fp) > 9) return ""
          while (length(fp) < 9) fp = fp "0"
          u = a[1] fp; sub(/^0+/, "", u); return (u == "") ? "0" : u }
      function bad(msg) { gsub(/["\\]/, "", msg); printf "print \"BAD %s\\n\"\n", msg }
      function chk(lab, t, num, den,  u) {
          u = units(t)
          if (u == "") { bad(lab " = " t " is not a ratio of at most 9 places"); return }
          printf "s=%s; x=%s*%s-s*1000000000; if (x<0) x=-x; if (2*x>%s) print \"BAD %s = %s is not its integers rounded to 9 places\\n\"\n", num, u, den, den, lab, t }
      FNR == 1 { split("", h); hdr = 0 }
      /^#/ || /^[[:space:]]*$/ { next }
      !hdr { hdr = 1; for (i = 1; i <= NF; i++) h[$i] = i; next }
      $1 !~ /^[0-9]+$/ { next }
      FILENAME == Q6 {
          k = $h["k"]; nq6++; flow[k] = $h["flow"]; ad = $h["anchor_d"]; am = $h["anchor_class_mass"]
          anc[k] = ad SUBSEP am
          if (ad == "NA") {
              if ($h["anchor_p"] != "NA" || $h["anchor_class_pct"] != "NA") bad("q6 k=" k ": no anchor class but anchor_p/anchor_class_pct are not NA")
              next }
          if (!(("d" ad) in h) || ($h["d" ad] "") != (am "")) { bad("q6 k=" k ": anchor_class_mass " am " is not the d" ad " column"); next }
          chk("q6 k=" k " anchor_p", $h["anchor_p"], am, N)
          s = "0"; for (c = 1; c <= 6; c++) if (("d" c) in h) s = s "+(" $h["d" c] "<=" am ")*" $h["d" c]
          chk("q6 k=" k " anchor_class_pct", $h["anchor_class_pct"], s, N)
          next }
      FILENAME == V5 {
          k = $h["k"]; nv5++
          if (!(k in flow)) { bad("v5 k=" k ": the shell Q6 table has no flow for this layer"); next }
          chk("v5 k=" k " " $h["class"] " p", $h["p"], $h["mass"], flow[k])
          next }
      {   k = $h["k"]; kd = $h["kw_d"]
          if (kd == "-1") next
          nkw++
          if (!(k in anc)) { bad("layer " k ": the consumer publishes King Wen class d" kd " but the shell Q6 table has no such layer"); next }
          split(anc[k], sa, SUBSEP)
          if ((sa[1] "") != (kd "") || (sa[2] "") != ($h["kw_class_mass"] "")) bad("layer " k ": shell anchor (d" sa[1] ", " sa[2] ") != consumer King Wen (d" kd ", " $h["kw_class_mass"] ")") }
      END { if (!nq6) bad("the shell Q6 table contributed no rows")
            if (!nv5) bad("the shell V5 table contributed no rows") }
    ' "$q6" "$v5" "$q6x") || { echo "XCHECK_FAIL	ratio re-derivation: the program generator failed"; return 1; }
    out=$(printf '%s\n' "$prog" | BC_LINE_LENGTH=0 bc 2>&1) || out="${out}
bc exited non-zero"
    [ -z "$out" ] && return 0
    printf '%s\n' "$out" | sed -e 's/^BAD /XCHECK_FAIL	/' -e '/^XCHECK_FAIL	/!s/^/XCHECK_FAIL	bc: /'
    return 1
}

if [ -d "$ARTDIR/consumer/scan" ]; then
    row_begin c_xcheck
    (
      erc=0
      : > "$WORK/xnorm.tsv"
      for f in v2_river q6_layer_mass v5_grammar; do
          for side in shell cons; do
              [ "$side" = shell ] && src="$ARTDIR/$f.tsv" || src="$ARTDIR/consumer/scan/$f.tsv"
              if [ ! -r "$src" ]; then
                  echo "XCHECK_FAIL	$side/$f is absent or unreadable -- a comparator that silently drops a side is not a comparator"
                  erc=1; continue
              fi
              awk -v SRC="$side/$f" '
                BEGIN { FS="\t"; OFS="\t"; rows=0 }
                /^#/ { next }
                /^[[:space:]]*$/ { next }
                !hdr { hdr=1
                       for (i=1; i<=NF; i++) { idx[$i]=i; if ($i ~ /^d[0-9]+$/) wide[i]=substr($i,2) }
                       for (i in wide) iswide=1
                       if (!iswide) { dcol=(("d" in idx)?idx["d"]:(("class" in idx)?idx["class"]:0))
                                      mcol=("mass" in idx)?idx["mass"]:0 }
                       kcol=("k" in idx)?idx["k"]:0
                       next }
                { if (!kcol) next
                  k=$kcol; if (k !~ /^[0-9]+$/) next
                  if (iswide) { for (i in wide) { v=$i; if (v ~ /^[0-9]+$/) { print SRC, k, wide[i], v; rows++ } } }
                  else { if (!dcol || !mcol) next
                         d=$dcol; sub(/^d/,"",d); v=$mcol
                         if (d ~ /^[0-9]+$/ && v ~ /^[0-9]+$/) { print SRC, k, d, v; rows++ } } }
                END { if (rows==0) print "ZERO_ROWS", SRC, "-", "-" }
              ' "$src" >> "$WORK/xnorm.tsv"
          done
      done
      # 🔴 AGGREGATE PER SOURCE FIRST, then compare across sources. The consumer's v5_grammar
      # carries a SECOND dimension `w` (the new-pair-category axis). It is a -1 placeholder today
      # -- TR12_V5 says PASS:REDUCED-NO-CROSSTAB -- but the axis is PENDING, not impossible, and if
      # it ever lands then (k,d) gains several rows and a row-by-row comparator would report the
      # SAME source disagreeing with itself. That is a FALSE FAIL at n=31 in a battery that ships
      # FROZEN by `git archive`, i.e. uncorrectable for the whole run. Summing over the extra
      # dimension is also the arithmetically correct reduction of a mass decomposition, and it
      # still catches a duplicated row, which would double the total.
      awk -F'\t' '
        $1=="ZERO_ROWS" { print "XCHECK_FAIL\t" $2 " produced no comparable (k,d,mass) cell -- it was read and it said nothing"; f=1; next }
        # 🔴 KCP2 §2.1 / Q-491. THIS LINE READ `agg[...] += $4` AND THAT IS AWK ARITHMETIC, i.e.
        # a DOUBLE -- in the one row whose own text three lines up says "INTEGERS ONLY". At n=31 a
        # mass is a 39-digit decimal, so the comparison silently degraded to ~16 significant digits
        # under gawk and, because mawk renders non-integer doubles with CONVFMT=%.6g, to SIX under
        # the Ubuntu default awk. MEASURED against real full-31 masses: a +48/-48 perturbation of
        # one source is a SILENT PASS (rc 0) under gawk, mawk and awk, while the same perturbation
        # at n=9 scale is caught. Under mawk even a delta of 10^30 passes. The n=9 rehearsal cannot
        # see it (masses <= 26112 < 2^53): the n>=31-ONLY class exactly, in a row frozen at launch.
        # ⚠ THE DEFECT WAS INTRODUCED BY THE FIX ABOVE. The `+=` exists because the comparator has
        # to sum over a pending second dimension; correcting one n=31 defect created another on the
        # same line. The p columns were deliberately excluded from this row because awk doubles are
        # untrustworthy, and that same reasoning was simply not carried to the accumulator.
        # String addition is exact and the inputs are already ^[0-9]+$-validated by the normaliser.
        function badd(a,b,   i,j,c,s,r,da,db){ i=length(a); j=length(b); c=0; r=""
          while (i>0 || j>0 || c) { da=(i>0)?substr(a,i,1)+0:0; db=(j>0)?substr(b,j,1)+0:0
            s=da+db+c; r=(s%10) r; c=int(s/10); i--; j-- }
          return (r=="")?"0":r }
        { k=$1 SUBSEP $2 SUBSEP $3; agg[k]=(k in agg)?badd(agg[k],$4):$4; cell[$2 SUBSEP $3]=1; seen[$1]=1 }
        END { ns=0; for (s in seen) ns++
              for (c in cell) {
                  split(c, kd, SUBSEP); first=""; fsrc=""
                  for (s in seen) {
                      key = s SUBSEP kd[1] SUBSEP kd[2]
                      if (!(key in agg)) { print "XCHECK_FAIL\tlayer " kd[1] " class d" kd[2] ": " s " publishes no such cell, the others do"; f=1; continue }
                      v = agg[key] ""
                      if (first == "") { first=v; fsrc=s; n++ }
                      else if (first != v) { print "XCHECK_FAIL\tlayer " kd[1] " class d" kd[2] ": " fsrc " says " first ", " s " says " v; f=1 }
                  } }
              if (ns < 6) { print "XCHECK_FAIL\tonly " ns " of the 6 emitted tables were read -- the cross-check did not cross-check"; f=1 }
              if (n < 1)  { print "XCHECK_FAIL\tno cells were compared at all"; f=1 }
              exit f?1:0 }' "$WORK/xnorm.tsv" || erc=1

      # ---- V1, as its own comparison (V3A-055#3, Fable adjudication 2026-09-11) ----------------
      # The block above normalises (k, distance-class, mass). V1 is keyed (k, PAIR, mass), a
      # different namespace entirely, so folding it into that block would compare a pair index
      # against a distance class and report a disagreement between tables that publish different
      # objects. It gets its own pass.
      # ⚠ THE TWO SIDES HAVE DIFFERENT SHAPES and a naive cell union is WRONG here: the shell row
      # prints only the pairs the atlas's marginal_raw block carries (57 rows at n=9), while the
      # consumer emits all 32 pairs per layer including the zeros (288 rows). Measured, both.
      # So the comparison is TWO-DIRECTIONAL and closed: every shell cell must equal the
      # consumer's, and every NONZERO consumer cell must appear in the shell table with the same
      # value. A zeroed consumer cell that the shell says is non-zero fails the first leg; a
      # consumer cell invented where the shell has none fails the second.
      : > "$WORK/xv1.tsv"
      for side in shell cons; do
          [ "$side" = shell ] && src="$ARTDIR/v1_field.tsv" || src="$ARTDIR/consumer/scan/v1_field.tsv"
          if [ ! -r "$src" ]; then
              echo "XCHECK_FAIL	$side/v1_field is absent or unreadable -- a comparator that silently drops a side is not a comparator"
              erc=1; continue
          fi
          awk -F'\t' -v SIDE="$side" '
            BEGIN { OFS="\t" }
            /^#/ { next }
            /^[[:space:]]*$/ { next }
            !hdr { hdr=1; for (i=1;i<=NF;i++) idx[$i]=i
                   kc=("k" in idx)?idx["k"]:0; pc=("pair" in idx)?idx["pair"]:0
                   mc=("mass" in idx)?idx["mass"]:0; next }
            { if (!kc || !pc || !mc) next
              if ($kc ~ /^[0-9]+$/ && $pc ~ /^[0-9]+$/ && $mc ~ /^[0-9]+$/) { print SIDE, $kc, $pc, $mc; rows++ } }
            END { if (rows==0) print "ZERO_ROWS", SIDE, "-", "-" }' "$src" >> "$WORK/xv1.tsv"
      done
      awk -F'\t' '
        $1=="ZERO_ROWS" { print "XCHECK_FAIL\tv1_field/" $2 " produced no comparable (k,pair,mass) cell -- it was read and it said nothing"; f=1; next }
        # 🔴 Q835-A13 P-01 (Codex gpt-6-astra, 2026-10-03). This stored $4 as a strnum, so the
        # `v[ck] != v[key]` below was a DOUBLE compare: 943 of the 992 published n=31 mass cells
        # exceed 2^53, and 10^39 vs 10^39+48 compared EQUAL (gawk, mawk). The mass is forced to a
        # string here ("" concatenation, after the ^[0-9]+$ filter of the reader above), so every
        # comparison of v[] is exact and lexical. Equal decimals compare equal exactly as before.
        { v[$1 SUBSEP $2 SUBSEP $3] = ($4 ""); seen[$1]=1; if ($1=="shell") ns++; else nc++ }
        END {
            if (!("shell" in seen) || !("cons" in seen)) { print "XCHECK_FAIL\tv1_field: only one side was read -- the cross-check did not cross-check"; exit 1 }
            if (ns==0 || nc==0) { print "XCHECK_FAIL\tv1_field: a side contributed no cells"; f=1 }
            for (key in v) {
                split(key, kk, SUBSEP)
                if (kk[1] != "shell") continue
                ck = "cons" SUBSEP kk[2] SUBSEP kk[3]
                if (!(ck in v)) { print "XCHECK_FAIL\tv1_field layer " kk[2] " pair " kk[3] ": shell publishes " v[key] ", the consumer publishes no such cell"; f=1; continue }
                if ((v[ck] "") != (v[key] "")) { print "XCHECK_FAIL\tv1_field layer " kk[2] " pair " kk[3] ": shell says " v[key] ", consumer says " v[ck]; f=1 }
            }
            for (key in v) {
                split(key, kk, SUBSEP)
                if (kk[1] != "cons" || v[key] == "0") continue
                sk = "shell" SUBSEP kk[2] SUBSEP kk[3]
                if (!(sk in v)) { print "XCHECK_FAIL\tv1_field layer " kk[2] " pair " kk[3] ": consumer publishes " v[key] ", the shell table has no such cell"; f=1 }
            }
            exit f?1:0 }' "$WORK/xv1.tsv" || erc=1

      # ---- Q3, the consumer's table against the profile a2_q3_reader already validated ---------
      # V3A-129#1 (Fable adjudication 2026-09-11). scripts/tr12_expected/README.md says "Every
      # count ... is diffed verbatim", but the consumer's TSVs are written under $ARTDIR/consumer
      # and enter NO expected block. c_xcheck covered v2_river, q6_layer_mass and v5_grammar -- and
      # not the consumer's Q3 table, which viz/report_figures.py renders as V4. Its `g` column is
      # protected by atlas_q3_reader_check (g == p_num, telescoping); its `f` column was checked by
      # NOTHING, and a zeroed `f` is a real, measured mutant.
      # The source side is $ARTDIR/q3_profile_exact.tsv -- the very columns row a2_q3_reader
      # validated -- so this compares the figure's input against an already-gated table, as
      # integers, string-equal per step.
      CQ3=""
      for c in "$ARTDIR/consumer/q3_profile_kw.tsv" "$ARTDIR/consumer/q3_profile.tsv"; do
          [ -r "$c" ] && { CQ3="$c"; break; }
      done
      if [ -z "$CQ3" ] || [ ! -r "$ARTDIR/q3_profile_exact.tsv" ]; then
          echo "XCHECK_FAIL	the consumer Q3 table or the validated exact profile is missing -- the Q3 cross-check did not run, which is not the same as passing"
          erc=1
      else
          awk -F'\t' '
            # pass 1: the validated exact profile. Columns are fixed by --kc-profile --kc-tsv:
            #   1 step  8 f  9 g  10 g_parent  11 p_num  12 p_den
            FNR==NR { if ($1 ~ /^[0-9]+$/) { if (($1 SUBSEP "g") in s) { printf "XCHECK_FAIL\tvalidated profile step %s appears twice\n", $1; f=1 }; s[$1 SUBSEP "f"]=$8 ""; s[$1 SUBSEP "g"]=$9 ""
                                             s[$1 SUBSEP "g_parent"]=$10 ""; s[$1 SUBSEP "p_num"]=$11 ""
                                             s[$1 SUBSEP "p_den"]=$12 ""; ns++ }
                      next }
            # pass 2: the consumer table, read BY HEADER NAME (its column order is its own).
            FNR==1 { for (i=1;i<=NF;i++) idx[$i]=i; next }
            $1 ~ /^[0-9]+$/ {
                st=$(idx["step"]); nc++; if (st in seen) { printf "XCHECK_FAIL\tconsumer Q3 step %s appears twice -- a duplicate can hide a missing step (Q-969)\n", st; f=1; next }; seen[st]=1
                if (!((st SUBSEP "g") in s)) { printf "XCHECK_FAIL\tconsumer Q3 step %s has no row in the validated exact profile\n", st; f=1; next }
                ncol=split("g g_parent f p_num p_den", C, " ")
                for (ci=1; ci<=ncol; ci++) {
                    cn=C[ci]
                    if (!(cn in idx)) { printf "XCHECK_FAIL\tconsumer Q3 table publishes no %s column\n", cn; f=1; continue }
                    got=$(idx[cn]) ""; want=s[st SUBSEP cn]
                    if (got != want) { printf "XCHECK_FAIL\tstep %s: consumer %s=%s, source %s=%s\n", st, cn, got, cn, want; f=1 }
                }
            }
            END {
                if (ns==0) { print "XCHECK_FAIL\tthe validated exact profile contributed no step rows"; f=1 }
                if (nc==0) { print "XCHECK_FAIL\tthe consumer Q3 table contributed no step rows"; f=1 }
                if (ns != nc) { printf "XCHECK_FAIL\tthe consumer Q3 table has %d step(s), the validated profile has %d\n", nc, ns; f=1 }; for (k in s) { split(k, KP, SUBSEP); if (KP[2]=="g" && !(KP[1] in seen)) { printf "XCHECK_FAIL\tvalidated profile step %s has no row in the consumer Q3 table (Q-969: steps are compared as a SET)\n", KP[1]; f=1 } }
                exit f?1:0 }' "$ARTDIR/q3_profile_exact.tsv" "$CQ3" || erc=1
      fi
      # ---- the shell's own ratio cells, and its anchor against the consumer's King Wen (Q-615) --
      xcheck_shell_ratios "$ARTDIR/q6_layer_mass.tsv" "$ARTDIR/v5_grammar.tsv" \
          "$ARTDIR/consumer/scan/q6_layer_extremes.tsv" "$N_TOTAL" || erc=1
      exit $erc
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_XCHECK $rc
else
    row_skip c_xcheck TR12_XCHECK "SKIP:no-consumer" "the consumer wrote no scan/ directory, so there is no second implementation to cross-check against"
fi

# ---- C.y  the consumer's own verdicts, which the run's VERDICTS.txt never showed ---------------
# 🔴 Q-490. SIX of the consumer's seventeen TR12_* verdicts never reached the run's own
# VERDICTS.txt: TR12_A2_SLOT, TR12_A3_EXTERNAL, TR12_A5_ORBIT_COLUMNS, TR12_A5_ORBIT_MEMBERSHIP,
# TR12_Q3_KW and TR12_Q6_EXTREMES. TR12_A5_ORBIT_COLUMNS is emitted AT n=31 (SOLVE_PY_CLI.md), so
# an n=31-ONLY consumer verdict was invisible in the run's own verdict file.
#
# HOW IT WAS FOUND, because the method matters more than the instance: I added TWO verdict tokens
# and the rehearsal's TR12_* count moved by ONE. Checking that arithmetic instead of assuming it is
# the whole finding.
#
# WHY NEITHER OBVIOUS FIX WORKS, established by reading the code rather than by trying them:
#   * `agg` reads TOKSTATE[], which only row_end/row_skip populate. `agg TR12_Q6 TR12_Q6_EXTREMES`
#     would score the leg MISSING and FALSELY DOWNGRADE a PASSING parent to SKIP:leg-not-reached.
#   * Re-emitting the consumer's tokens into this stream collides: six of the seventeen share a
#     name with a battery row token (TR12_Q6, TR12_V1, TR12_Q3_READER and siblings) and a duplicate
#     KEY=value with a different value makes `grep -qx` ambiguous. Note the battery's
#     TR12_Q3_READER is an INDEPENDENT shell re-derivation that merely shares a name.
# So this row carries its OWN token and ASSERTS rather than re-emitting. The NAMES are printed and
# therefore pinned by the golden, so a verdict that silently stops being emitted moves the golden;
# the VALUES are asserted here.
if [ -d "$ARTDIR/consumer" ]; then
    row_begin c_consumer_verdicts
    (
      erc=0
      f="$ARTDIR/consumer/VERDICTS.txt"
      if [ ! -r "$f" ]; then
          echo "CONSVERD_FAIL	the consumer wrote no VERDICTS.txt -- a row that cannot read its subject FAILS, it does not agree"
          exit 1
      fi
      n=$(grep -cE '^TR12_[A-Z0-9_]+=' "$f")
      if [ "${n:-0}" -lt 1 ]; then
          echo "CONSVERD_FAIL	the consumer's VERDICTS.txt carries no TR12_* verdict at all -- it ran and said nothing"
          exit 1
      fi
      printf 'consumer_verdict_count\t%s\n' "$n"
      grep -oE '^TR12_[A-Z0-9_]+' "$f" | sort | sed 's/^/consumer_verdict\t/'
      bad=$(grep -E '^TR12_[A-Z0-9_]+=' "$f" \
            | grep -vE '^TR12_[A-Z0-9_]+=(PASS|PASS:[!-~]+|SKIP:[!-~]+|PENDING:[!-~]+)$' || true)
      if [ -n "$bad" ]; then
          printf '%s\n' "$bad" | while IFS= read -r l; do
              echo "CONSVERD_FAIL	consumer verdict is not PASS/SKIP/PENDING-shaped: $l"
          done
          erc=1
      fi
      exit $erc
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_CONSUMER_VERDICTS $rc
else
    row_skip c_consumer_verdicts TR12_CONSUMER_VERDICTS "SKIP:no-consumer" "the consumer wrote no output directory, so it published no verdicts to check"
fi
# ---- C.V3  the V3 join: rank grid (row a1_v3) -> <consumer>/spectrum/v3_spectrum.tsv ---------
# Q-430, 2026-09-25. The join has existed since 2026-09-23 as `solve.py --v3-spectrum`, and row
# a1_v3 has always produced its input, but no row ran it, so TR12_V3_FIG could only read PENDING.
# It runs here, BEFORE c_viz, because c_viz renders V3 from exactly this path
# (report_figures.tr12_figures reads <root>/spectrum/v3_spectrum.tsv). The join's verdict is the
# first leg of TR12_V3_FIG; the rendered figure is the second (after c_viz, below).
#
# FULL-31 ONLY. --v3-spectrum evaluates the frozen --compute-stats battery, which is defined on
# 64-hexagram records (a 62-integer walk plus the C4-pinned pair), and it checks every grid rank
# against the n=31 superspace size. A reduced-universe walk has neither, so at n<31 the join is
# not attempted and the figure leg is a named SKIP, not a FAIL.
#
# It writes under <consumer>/ only when the consumer already made that directory. Creating the
# directory here would make c_viz believe the consumer ran.
v3_join_row(){   # v3_join_row GRID_TSV CONSUMER_DIR
    local grid="$1" out="$2/spectrum/v3_spectrum.tsv" rc
    row_begin c_v3_join
    python3 "$REPO_ROOT/solve.py" --v3-spectrum "$grid" "$out" >>"$RAW" 2>&1; rc=$?
    if [ "$rc" -eq 0 ] && ! grep -qx 'V3_SPECTRUM=PASS' "$RAW"; then
        echo "V3 join: rc 0 without a bare V3_SPECTRUM=PASS line" >>"$RAW"; rc=1
    fi
    if [ "$rc" -eq 0 ] && [ ! -s "$out" ]; then
        echo "V3 join: V3_SPECTRUM=PASS but the spectrum TSV is empty or absent" >>"$RAW"; rc=1
    fi
    row_end TR12_V3_FIG "$rc"
}
if [ "$N_PAIRS" -ge 31 ] && [ -d "$ARTDIR/consumer" ] && [ "${TOKSTATE[TR12_V3_TSV]:-MISSING}" = PASS ] \
   && command -v python3 >/dev/null 2>&1 && [ -f "$REPO_ROOT/solve.py" ] \
   && case "$(py_import_state numpy)" in PRESENT) true;; BROKEN) row_broken c_v3_join TR12_V3_FIG "import numpy"; false;; *) false;; esac; then   # Q-987 (Fable batch-42 prepub, the Q-983 residual): the last bare probe; ABSENT skips (SKIP:no-v3-join), a crash fails the row
    v3_join_row "$ARTDIR/v3_rel_grid.tsv" "$ARTDIR/consumer"
fi
# The V1/V2/V4/V5 generators landed in viz/report_figures.py (TSV -> figure, no analysis logic).
# They need matplotlib + numpy, which are deliberately NOT project dependencies, so a box without
# them skips the row rather than failing it.
_PYS_VIZ=$(py_import_state matplotlib numpy); if [ -d "$ARTDIR/consumer" ] && [ "$_PYS_VIZ" = BROKEN ]; then row_broken c_viz TR12_VIZ "import matplotlib, numpy"; elif [ -d "$ARTDIR/consumer" ] && [ "$_PYS_VIZ" = PRESENT ]; then   # Q-983
    row_begin c_viz
    mkdir -p "$ARTDIR/figures"
    #   V4 (shells) renders only if row c_consumer wrote a q3_profile TSV, i.e. only if the
    #   --atlas-q3-trace file it was given held exactly this atlas's n '#o3-trace' rows.
    ( cd "$ARTDIR/figures" && python3 -c "import sys
sys.path.insert(0, sys.argv[1] + '/viz')
import report_figures as R
R.tr12_figures(sys.argv[2])" "$REPO_ROOT" "$ARTDIR/consumer" ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_VIZ $rc
elif [ -d "$ARTDIR/consumer" ]; then
    row_skip c_viz TR12_VIZ "SKIP:matplotlib-absent" "matplotlib/numpy absent on this box (they are not project dependencies); the SOURCE TSVs are produced above and under $ARTDIR/consumer, so the figures render anywhere those two packages exist"
else
    row_skip c_viz TR12_VIZ "SKIP:no-consumer-output" "the atlas consumer did not run, so there is no TSV tree to render from"
fi

# The V3 spectrum figure has its own input, <consumer>/spectrum/v3_spectrum.tsv, which row
# c_v3_join writes (above) and the consumer does not. If it did not render, that is a SKIP with a
# name, not a silent hole inside c_viz's PASS. The match is on the line save() prints for the
# rendered file. A bare mention of the function name also appears in refusal messages.
v3_fig_verdict(){
    if [ -s "$RAWDIR/c_viz.txt" ] && _v3h=$(sha256sum "$ARTDIR/consumer/spectrum/v3_spectrum.tsv" 2>/dev/null | cut -c1-12) && [ -n "$_v3h" ] && grep -q "^Saved fig_tr12_kc_spectrum\.png .* v3_spectrum\.tsv@$_v3h " "$RAWDIR/c_viz.txt"; then  # Q-893: the Saved line must carry the digest of THIS run's joined table, not any v3_spectrum.tsv
        tok_record TR12_V3_FIG PASS c_viz
    elif [ "$N_PAIRS" -lt 31 ]; then
        row_skip c_v3_fig TR12_V3_FIG "SKIP:reduced-universe" \
          "the V3 join (solve.py --v3-spectrum) evaluates the 64-hexagram --compute-stats battery and checks every rank against the n=31 superspace size; a reduced n=$N_PAIRS walk has no image in it. The rank grid itself IS produced (row a1_v3 -> v3_rel_grid.tsv)"
    elif [ -z "${TOKSTATE[TR12_V3_FIG]+x}" ]; then
        row_skip c_v3_fig TR12_V3_FIG "SKIP:no-v3-join" \
          "row c_v3_join did not run: it needs row a1_v3 to PASS (TR12_V3_TSV=${TOKSTATE[TR12_V3_TSV]:-MISSING}), the consumer's output directory, and python3 with numpy"
    else
        row_skip c_v3_fig TR12_V3_FIG "SKIP:figure-not-rendered" \
          "row c_v3_join ran (its verdict is the first leg of this token); c_viz did not render fig_tr12_kc_spectrum from <consumer>/spectrum/v3_spectrum.tsv"
    fi
}
v3_fig_verdict

# ================================================================================================
# AGGREGATION + VERDICTS
# ================================================================================================
# A parent token PASSes only if every one of its legs passed.  A skipped leg downgrades the parent
# to SKIP — it is never allowed to read PASS with a hole in it.  That is the whole point of this
# script: "the query ran and matched" and "the query did not run" must not look alike.
#
# 🔴 Q-631, 2026-09-19: ERROR* joins FAIL* HERE TOO. `tok_record` has treated ERROR* as a failure
# since N3 (see its FAIL*|ERROR* arms), but `agg` enumerated PASS / MISSING / FAIL* / SKIP*|PENDING*
# and had no ERROR* arm — so an ERROR leg fell through the case untouched, `st` stayed "PASS", and
# the PARENT READ PASS. The two halves of the harness disagreed, and `agg` is the half that reports.
# Measured by executing this function's own text against a synthetic ERROR leg: the parent came back
# PASS, where a FAIL leg gave FAIL:leg-* and a SKIP leg gave SKIP:leg-*. It was latent only because
# the two ERROR-capable tokens (TR12_Q1C, TR12_Q10A_KWRANK) are named in no agg line; it would have
# gone live the moment an ERROR-emitting leg joined one. A measured-null producer that cannot take
# its measurement says ERROR:<why> — "I cannot tell" — and that must never aggregate to PASS.
agg(){
    local parent="$1"; shift
    local st="PASS" c
    for c in "$@"; do
        case "${TOKSTATE[$c]:-MISSING}" in
            PASS)           : ;;
            MISSING)        st="SKIP:leg-$c-not-reached" ;;
            FAIL*|ERROR*)   st="FAIL:leg-$c"; break ;;
            SKIP*|PENDING*) [ "${st#FAIL}" = "$st" ] && st="SKIP:leg-$c" ;;
        esac
    done
    TOKSTATE[$parent]="$st"; TOKORDER+=("$parent")
}

agg TR12_Q7 TR12_Q7_KW TR12_Q7_HIST TR12_Q7_WITNESSES TR12_Q7_RANKS   # D5-04: the witness leg is a NAMED skip; the parent never reads PASS without it
agg TR12_Q8 TR12_Q8_SUPER TR12_Q8_C15 TR12_Q8_MEMBER TR12_Q8_CHI2 TR12_Q8_MIDN13 TR12_Q8_SUBSET   # D5-02: CHI2 is the GALLERY statistic; MIDN13 is the engine self-test; SUBSET (F-5 D9) labels the C15 file and derives the real subset
agg TR12_XA_A TR12_XA_AB
agg TR12_XA_B TR12_XA_AB
agg TR12_V1 TR12_V1_TSV TR12_VIZ
agg TR12_V3 TR12_V3_TSV TR12_V3_FIG
agg TR12_V2 TR12_V2_TSV TR12_VIZ
agg TR12_V4 TR12_V4_TSV TR12_VIZ
agg TR12_V5 TR12_V5_TSV TR12_VIZ

# 🔴 Q2's PUBLISHED completion contract, now ENFORCED (KCR1-1c, 2026-09-22).
# QUERY_INVENTORY.md row Q2 defines completion as the bracket certificate AND TR12_GCHECK AND
# TR12_GSHA -- because the bracket "certifies the rank/unrank PAIR, not the ladder" (measured: a g
# ladder corrupted at 3 of 12 probed offsets still certifies PASS, since rank and unrank read the
# same wrong g). `row_end TR12_Q2` takes only its own rc, so at n=31 TR12_Q2=PASS printed beside
# TR12_GCHECK=SKIP:cost-gated and TR12_GSHA=SKIP:cost-gated -- the harness asserting a completion
# the published contract does not grant.
# THE CONTRACT WAS PUBLISHED FIRST, SO THE HARNESS IS WHAT MOVES. Listing TR12_Q2 as its own first
# leg folds in its own verdict, so a genuine Q2 failure still dominates (FAIL beats SKIP in agg).
# At n<31 both legs actually run and PASS, so the n=9 battery and its _EXPECTED_SKIPS are
# unchanged; at n=31 the honest value becomes SKIP:leg-TR12_GSHA -- agg's SKIP arm does not break,
# so the LAST skipped leg names the token. Verified by executing agg in all three shapes
# (2026-09-22): n=31 -> SKIP:leg-TR12_GSHA, n=9 -> PASS, and a genuine Q2 rc!=0 -> FAIL:leg-TR12_Q2,
# i.e. a real failure still dominates a skip.
agg TR12_Q2 TR12_Q2 TR12_GCHECK TR12_GSHA

# ---- A0.9  MIDJOIN: the S5 mid-ladder per-state marginals (--kc-midjoin), Q-1005 -------------------
# Deferred by the S5 M2 build (Fable's S5 M2 review, deviation 9; HISTORY 2026-10-15) and added here.
# PLACED AFTER THE AGGREGATION on purpose: it is a leg of no parent token, and inserting it among the A0 rows
# would move every line cited below them (QUERY_INVENTORY.md cites :4075/:4080 above). It runs after Group C,
# which changes nothing it reads: it reads only the f/g/t ladders.
# At n <= 13 it runs --kc-midjoin on this battery's ladders with the anchor walk and the t ladder, and at n = 9
# a second leg on n = 13 ladders it builds itself (the selftest's anchor walk W13). Each leg is re-checked by
# verify.py --check-midjoin (the independent Python recomputation). The n = 9 record is the full JSON of every
# layer minus the five run-describing lines the selftest also leaves out (resume_key, inputs, provenance,
# masks_dump, summary_row); the n = 13 record is one sha256 per layer of that same gated JSON. Both print the
# summary table with its two timing columns (wall_s, MB_s) masked. Above n = 13 the row is a named skip: the
# full-31 pass is a separate run (estimated at roughly 30 h; not yet made), never a battery row.
a0_midjoin_leg(){   # a0_midjoin_leg LABEL FDIR GDIR TDIR WALK OUT FULL -> the record; rc 0 iff MIDJOIN=OK and MIDJOIN_CHECK=PASS
    local lbl="$1" f="$2" g="$3" t="$4" w="$5" o="$6" full="$7" mrc vrc j
    echo "### $lbl"
    "$SOLVE" --kc-midjoin "$f" "$g" "$o" --kc-walk "$w" --kc-tdir "$t" > "$WORK/mj_$lbl.out" 2>&1 < /dev/null; mrc=$?
    grep -E '^MIDJOIN(_LAYER|_CUT_IDENTITY|_KW_F_PIN)?=' "$WORK/mj_$lbl.out"
    echo "midjoin_rc=$mrc"
    for j in "$o"/midjoin_layer_*.json; do
        [ -f "$j" ] || { echo "MIDJOIN_ROW_FAIL	$lbl: no layer JSON was written"; return 1; }
        if [ "$full" = 1 ]; then echo "## $(basename "$j")"; grep -v -E '^  "(resume_key|inputs|provenance|masks_dump|summary_row)"' "$j"
        else printf '%s\t%s\n' "$(basename "$j")" "$(grep -v -E '^  "(resume_key|inputs|provenance|masks_dump|summary_row)"' "$j" | sha256sum | cut -c1-64)"; fi
    done
    echo "## midjoin_summary.tsv (wall_s and MB_s masked)"
    awk -F'\t' 'BEGIN{OFS="\t"} /^#/ || $1=="k" {print; next} NF>=2 {$(NF-1)="-"; $NF="-"} {print}' "$o/midjoin_summary.tsv" || return 1
    python3 "$REPO_ROOT/verify.py" --check-midjoin "$f" "$g" "$o" --midjoin-tdir "$t" > "$WORK/mjv_$lbl.out" 2>&1 < /dev/null; vrc=$?
    grep -E '^MIDJOIN_CHECK(_LAYERS|_BRUTE)?=' "$WORK/mjv_$lbl.out"
    echo "verify_rc=$vrc"
    [ "$mrc" -eq 0 ] && grep -qx 'MIDJOIN=OK' "$WORK/mj_$lbl.out" && [ "$vrc" -eq 0 ] && grep -qx 'MIDJOIN_CHECK=PASS' "$WORK/mjv_$lbl.out"
}
if [ "$N_PAIRS" -le 13 ]; then
    row_begin a0_midjoin
    (
      [ -n "$TDIR" ] || { echo "MIDJOIN_ROW_FAIL	no t ladder (--tdir): the row checks the f*t marginal too"; exit 1; }
      command -v python3 >/dev/null 2>&1 && [ -f "$REPO_ROOT/verify.py" ] || { echo "MIDJOIN_ROW_FAIL	python3 and verify.py are required (the independent leg)"; exit 1; }
      a0_midjoin_leg "n$N_PAIRS" "$FDIR" "$GDIR" "$TDIR" "$ANCHOR" "$WORK/mj_out" 1 || exit 1
      if [ "$N_PAIRS" -eq 9 ]; then
          M13="$WORK/mj13"; mkdir -p "$M13" || exit 1
          { "$SOLVE" --kc-build "$M13/f" --f1-pairs 13 && "$SOLVE" --kc-g-build "$M13/g" --f1-pairs 13 \
            && "$SOLVE" --kc-t-build "$M13/f" "$M13/t"; } > "$WORK/mj13_build.out" 2>&1 < /dev/null \
            || { echo "MIDJOIN_ROW_FAIL	the n=13 f/g/t build failed"; exit 1; }
          a0_midjoin_leg n13 "$M13/f" "$M13/g" "$M13/t" \
            "8,4,49,35,16,2,25,38,13,44,41,37,42,21,7,56,32,1,19,50,11,52,22,26,28,14" "$M13/out" 0 || exit 1
      fi
    ) >>"$RAW" 2>&1; rc=$?
    row_end TR12_MIDJOIN $rc
else
    row_skip a0_midjoin TR12_MIDJOIN "SKIP:full-pass-is-a-separate-run" \
      "--kc-midjoin over full-31 ladders is a separate pass, estimated at roughly 30 h, never inside this battery; the mode is gated at n=9 and n=13 by this row, --kc-midjoin-selftest and verify.py --check-midjoin"
fi

{
  echo "# TR-12 reproduction battery verdicts — one KEY=value line per row, matched with grep -qx."
  echo "# universe n=$N_PAIRS  N=$N_TOTAL  expected-blocks=$EXPECTDIR"
} > "$VERD.hdr" || VHW=1   # FV2 D1291 (Codex F04-020#5, F05-002#13): every write of the verdict file is checked

for t in "${TOKORDER[@]}"; do
    printf '%s=%s\n' "$t" "${TOKSTATE[$t]}"
    [ -n "${TOKREASON[$t]:-}" ] && printf '%s_REASON=%s\n' "$t" "${TOKREASON[$t]}"
done | awk '!seen[$0]++' > "$VERD.body" || VHW=1

cat "$VERD.hdr" "$VERD.body" > "$VERD" || VHW=1; rm -f "$VERD.hdr" "$VERD.body"; [ "$(grep -v '^#' "$VERD" 2>/dev/null | grep -v '_REASON=' | cut -d= -f1 | sort -u | grep -c .)" = "$(printf '%s\n' "${TOKORDER[@]}" | sort -u | grep -c .)" ] || VHW=1

# ================================================================================================
# THE SKIPPED REPORT — printed even on success, because a silent skip reading as a pass is the
# exact failure mode this workflow exists to prevent.
# ================================================================================================
say ""
say "================================================================================"
if [ "${#SKIPPED[@]}" -eq 0 ]; then
    say "SKIPPED: none. Every row in the battery executed."
else
    say "SKIPPED — ${#SKIPPED[@]} row(s) did NOT run. A skip is NOT a pass. Read every line."
    say "================================================================================"
    for s in "${SKIPPED[@]}"; do
        printf '  %-22s %-26s %s\n      reason: %s\n' \
               "$(printf '%s' "$s" | cut -d'|' -f1)" \
               "$(printf '%s' "$s" | cut -d'|' -f2)" \
               "$(printf '%s' "$s" | cut -d'|' -f3)" \
               "$(printf '%s' "$s" | cut -d'|' -f4-)" | tee -a "$LOG"
    done
fi
say "================================================================================"

if [ "${#FAILED[@]}" -ne 0 ]; then
    say ""
    say "FAILED — ${#FAILED[@]} row(s):"
    for f in "${FAILED[@]}"; do say "  $f"; done
    say "  full diffs: $DIFFDIR"
fi

say ""
say "rows=$NROWS  pass=$NPASS  fail=$NFAIL  skip=$NSKIP"
say "verdicts:  $VERD"
say "artifacts: $ARTDIR"
[ "$KEEP" -eq 1 ] && say "work dir kept: $WORK"

# ------------------------------------------------------------------------------- the verdict ---
{   # Q-1161 (Codex gpt-6-astra Q835-U5 #10): each metadata write, and the append that opens the file, sets VHW (D1291), which VWF inherits below
  printf 'TR12_REPRO_ROWS=%d\n' "$NROWS" || VHW=1
  printf 'TR12_REPRO_SKIPPED=%d\n' "$NSKIP" || VHW=1
  if [ "$NSKIP" -eq 0 ]; then printf 'TR12_REPRO_COMPLETE=YES\n' || VHW=1; else printf 'TR12_REPRO_COMPLETE=NO\n' || VHW=1; fi
  printf 'TR12_REPRO_MINTED=%d\n' "${#MINTED[@]}" || VHW=1
  if [ "${#MINTED[@]}" -gt 0 ]; then printf 'TR12_REPRO_MINTED_ROWS=%s\n' "${MINTED[*]}" || VHW=1; fi
  printf 'TR12_C3_FILTER_DEGENERATE=%s\n' "$DEGEN" || VHW=1
} >> "$VERD" || VHW=1
if [ "${#MINTED[@]}" -gt 0 ]; then
    say ""
    say "MINTED — ${#MINTED[@]} row(s) had NO expected block and were WRITTEN, not diffed: ${MINTED[*]}"
    say "         Their PASS attests exit status and in-row gates only. Review them before they are committed."
fi

# >>> TR12_MINT_STATE_BLOCK_BEGIN — extracted and EXECUTED by scripts/tr12_mint_state_gate.sh.
# Do not reflow or re-indent between the markers without re-running that gate: it runs THIS TEXT,
# not a copy of it, so that a mutation here goes red there instead of passing against a fixture.
#
# 🔴 THE MINT STATE IS LOAD-BEARING IN THE VERDICT (2026-09-13). Until today a MINTED run and a
# DIFFED run printed the SAME STRING — `TR12_REPRO=PASS` — and so did the program-level aggregate.
# At n=31 there is no committed golden (scripts/tr12_expected/n31/ does not exist), so the driver's
# --mint-missing MINTS EVERY ROW and the golden-diff leg contributes ZERO information for every
# row: each row's expected block is written FROM THE VERY RUN it was meant to check. The verdict
# file was nevertheless byte-indistinguishable, in its verdict line, from one that had diffed 50
# rows against a committed set. `TR12_REPRO_MINTED=<n>` was already printed beside it and the
# driver already copied it verbatim — so the fact was PRESENT but NOT LOAD-BEARING, because every
# consumer keyed on `grep -qx 'TR12_REPRO=PASS'` and nothing read the count.
#
# This is the cure tr12_n31_golden_gate.sh applied one level down when it split OK into
# OK | MINTED-UNVERIFIED; its header: "a merely PRESENT golden and a CHECKED one were the same
# string". The VALUE now carries the state, so a consumer that has not been taught the difference
# FAILS CLOSED (its whole-line match simply stops matching) rather than reading a minted run as a
# reproduced one. A separate advisory token alone could not do that: it would help only consumers
# that had already been updated, which is exactly the set that does not need help.
#
# MINTED is never partially meaningful here: the count IS the payload, so it rides in the token.
if [ "${#MINTED[@]}" -gt 0 ]; then
    GOLDSTATE="MINTED-UNVERIFIED"; PASSTOK="PASS:MINTED-${#MINTED[@]}"
else
    GOLDSTATE="DIFFED";           PASSTOK="PASS"
fi

# §0.3: the aggregate is emitted when NO row FAILed -- SKIP and PENDING rows alike do not block it.
# (Corrected 2026-09-13, V3A-044#1. This comment used to read "only if every non-SKIP token in scope
# is PASS", which says a PENDING -- a non-SKIP token -- withholds the aggregate. It does not. What a
# PENDING withholds is TR12_REPRO_COMPLETE: row_skip counts PENDING into NSKIP, and COMPLETE=YES is
# emitted only at NSKIP == 0, so one PENDING already forces TR12_REPRO_COMPLETE=NO. The driver was
# right and the comment was wrong. COMMENT ONLY -- not one executable line changed.)
AGG_OK=1; VWF=$VHW   # VWF: Q-963 (batch 48), set when a verdict or manifest write fails
for t in "${TOKORDER[@]}"; do
    case "${TOKSTATE[$t]}" in FAIL*|ERROR*) AGG_OK=0 ;; esac
done
if [ "$NFAIL" -eq 0 ] && [ "$AGG_OK" -eq 1 ]; then
    # The program-level token is emitted only when Group C actually ran (SCAN_OK=1: this battery
    # scanned, or validated a supplied atlas). A --no-scan run is a PASSING BATTERY of the rows it
    # ran (TR12_REPRO=PASS) and must not read as a passing PROGRAM -- added 2026-09-08 (F-5 D1),
    # when the production driver started running this file pre-scan with --no-scan.
    if [ "$N_PAIRS" -ge 31 ]; then AGGKEY=QUERY_PROGRAM; else AGGKEY=QUERY_DRYRUN; fi
    if [ "$SCAN_OK" -eq 1 ]; then printf '%s=%s\n' "$AGGKEY" "$PASSTOK" >> "$VERD" || VWF=1
    else                          printf '%s=SKIP:no-atlas\n' "$AGGKEY" >> "$VERD" || VWF=1; fi
    printf 'TR12_REPRO=%s\n' "$PASSTOK" >> "$VERD" || VWF=1   # Q-963 (batch 48; Codex Q835 A13#5): each write is checked; see the exit below
    printf 'TR12_REPRO_GOLDEN_STATE=%s\n' "$GOLDSTATE" >> "$VERD" || VWF=1
    say ""
    # 🔴 KCP1 SIDE FINDING S1 (Fable, 2026-09-11). This was `if [ "$REGEN" -eq 1 ]`, so
    # --mint-missing wrote expected blocks and NO _MANIFEST.txt. At n=31 MINTING IS THE PATH --
    # there is nothing to regenerate on a first run -- so the n=31 golden set would have arrived
    # with no manifest at all, the golden gate's Tier 0 would refuse it for having no parseable
    # digest rows, and the obvious human response is to write the manifest BY HAND. That
    # hand-written path is exactly what KCP1 finding 2 was about: a manifest whose names are not
    # the names that get verified. Mint now writes the manifest the same way regen does, so the
    # n=31 set is self-hashing from the moment it exists and nobody is tempted to author one.
    if [ "$REGEN" -eq 1 ] || [ "$MINT_MISSING" -eq 1 ]; then
        {
          echo "# Expected-output blocks for the TR-12 reproduction battery, universe n=$N_PAIRS."
          echo "# Written by --regen or --mint-missing; both produce the same self-hash."
          echo "# Regenerate with:  scripts/tr12_repro.sh --n9 --regen   (then REVIEW the diff)"
          echo "# universe n=$N_PAIRS  N=$N_TOTAL  N/24=$N_DIV24"
          echo "# knobs C3MAX=$C3MAX SEED=$SEED Q8_K=$Q8K Q4AC_M=$Q4ACM Q1C_M=$Q1CM V3_K=$V3K"
          echo "# anchor $ANCHOR_LABEL = $ANCHOR"
          echo "#"
          echo "# sha256(block)                                                     block"
          ( set -o pipefail; cd "$EXPECTDIR" && ls *.txt | grep -v '^_' | sort | xargs sha256sum | sed 's/^/  /' )   # F05-002#12: pipefail, so a failed sha256sum fails the group
        } > "$EXPECTDIR/_MANIFEST.txt" || VWF=1
        say "expected blocks WRITTEN to $EXPECTDIR — review them before they are committed."
        say "manifest: $EXPECTDIR/_MANIFEST.txt"
    fi
    [ "$VWF" = 0 ] || { say "tr12_repro: 🔴 the verdict file $VERD or the manifest could not be written -- NO verdict, exit 2 (Q-963)"; exit 2; }; say "TR12_REPRO=$PASSTOK"
    [ "$GOLDSTATE" = DIFFED ] || say "         ^ NOT a reproduction: ${#MINTED[@]} row(s) were WRITTEN by this run, not diffed."
    exit 0
else
    printf 'TR12_REPRO=FAIL\n' >> "$VERD"
    say ""
    say "TR12_REPRO=FAIL"
    exit 1
fi
# <<< TR12_MINT_STATE_BLOCK_END
