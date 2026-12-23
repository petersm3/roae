#!/usr/bin/env bash
# group_c_n9_rehearsal_gate.sh — run every post-scan consumer at n=9 BEFORE the full-31 scan.
#
# 🔴 WHY. Group C is nine query families of pure post-processing on a tens-of-KB JSON: milliseconds,
# no VM. It runs AFTER a scan whose wall is 7-14 days on a fast SSD-backed disk or 16-33 days on a slower one. If one
# family needs a field the scan did not emit, the remedy is ANOTHER FULL SCAN. QUERY_INVENTORY has
# said "and it should be" rehearsed since it was written; it had never been done, and the fixture
# path it names (fixtures/kc_n9/) does not exist, so nobody could have followed the instruction.
#
# 🔴 GATE 3 IS THE ONE WITH TEETH. A green n=9 rehearsal does NOT prove the full-31 run works --
# some verdicts only exist at n == 31. Measured 2026-09-09: `if "a5" in sel and n == 31:`
# (solve.py) skips the branch AND EMITS NOTHING at smaller n, so a reader of the n=9 VERDICTS.txt
# sees fourteen tokens with no way to know a fifteenth exists and has never run. atlas_orbit_columns
# and atlas_orbit_membership have 0 references in tests.py. This gate therefore RATCHETS the n==31
# guards in the consumer against a declared manifest (Q-1221): a NEW one fails until it is declared
# here with its coverage.
#
# Usage:  group_c_n9_rehearsal_gate.sh                       the n=9 rehearsal and the ratchet
#         group_c_n9_rehearsal_gate.sh --ratchet-only <root>  only the ratchet, on <root>/solve.py (<root> absolute)
# --ratchet-only builds nothing and runs no consumer: it extracts the region with the same command,
# checks its anchors, compares the guards with the manifest, prints its lines and exits. It is what
# lets a test run this gate's own shell command on a stub tree (Q-1221).
#
# Verdict, whole line:  GROUPC_REHEARSAL=PASS|FAIL|ERROR
# ERROR is not a pass. A rehearsal that could not build an atlas measured nothing.
set -uo pipefail
cd "$(dirname "$0")/.." || { echo "GROUPC_REHEARSAL=ERROR"; exit 2; }
ROOT=$(pwd -P)
RATCHET_ONLY=0
if [ "${1:-}" = "--ratchet-only" ]; then
  # <root> must be absolute: this script has already changed directory to its own checkout, so a
  # relative <root> would name a directory there, and `.` would scan this checkout's own solve.py.
  if [ "$#" -ne 2 ] || [ "${2#/}" = "$2" ] || [ ! -d "$2" ]; then
    echo "  [ERROR] usage: $0 --ratchet-only <root>  (<root> must be an absolute path to a directory holding solve.py)"
    echo "GROUPC_REHEARSAL=ERROR"; exit 2
  fi
  ROOT=$(cd "$2" && pwd -P) || { echo "GROUPC_REHEARSAL=ERROR"; exit 2; }
  RATCHET_ONLY=1
fi
WORK=$(mktemp -d "${TMPDIR:-/tmp}/gcreh.XXXXXX") || { echo "GROUPC_REHEARSAL=ERROR"; exit 2; }
trap 'rm -rf "$WORK"' EXIT
fails=0
say(){ printf '  %s\n' "$*"; }
die(){ printf '  [ERROR] %s\n' "$*"; echo "GROUPC_REHEARSAL=ERROR"; exit 2; }

# Under --ratchet-only, Gates 1-3 are skipped: everything from here to the RATCHET is the n=9 run.
if [ "$RATCHET_ONLY" -eq 0 ]; then
# ---- GATE 1: can the rehearsal run at all -------------------------------------------------------
SOLVE=${SOLVE:-}
if [ -z "$SOLVE" ]; then
  SS=$(sha256sum "$ROOT/solve.c" | cut -d' ' -f1) || die "cannot digest solve.c"
  SOLVE=$WORK/solve
  gcc -O2 -pthread -fopenmp -DGIT_HASH='"groupc-gate"' -DGIT_BRANCH='"HEAD"' \
      -DSOURCE_SHA="\"$SS\"" -o "$SOLVE" "$ROOT/solve.c" -lm -lz 2>"$WORK/build.err" \
      || { sed 's/^/        /' "$WORK/build.err" >&2; die "solve.c did not compile"; }
fi
[ -x "$SOLVE" ] || die "no engine at $SOLVE"

F=$WORK/f; G=$WORK/g; T=$WORK/t; mkdir -p "$F" "$G" "$T"
"$SOLVE" --kc-build   "$F" --f1-pairs 9 >"$WORK/bf.log" 2>&1 || die "--kc-build failed"
"$SOLVE" --kc-g-build "$G" --f1-pairs 9 >"$WORK/bg.log" 2>&1 || die "--kc-g-build failed"
"$SOLVE" --kc-t-build "$F" "$T"         >"$WORK/bt.log" 2>&1 || die "--kc-t-build failed"

# --kc-raw and --kc-tdir are BOTH required: without --kc-raw marginal_raw is absent and V1 dies at
# n=31, and without --kc-tdir the t-identity is skipped while the scan still says KC_SCAN=OK.
# Rehearsing without them would rehearse a different run than the one that will happen.
"$SOLVE" --kc-scan "$F" "$G" "$WORK/atlas_n9.json" --kc-tdir "$T" --kc-raw >"$WORK/scan.log" 2>&1 \
  || die "--kc-scan failed at n=9"
grep -qx 'KC_SCAN=OK' "$WORK/scan.log" || die "n=9 scan did not report KC_SCAN=OK"
grep -qx 'KC_SCAN_TIDENTITY=VERIFIED' "$WORK/scan.log" \
  || die "n=9 scan did not VERIFY the t-identity -- rehearsing a weaker run than the real one"
[ -s "$WORK/atlas_n9.json" ] || die "no atlas was written"

W="1,32,16,2,8,4,55,59,62,31,47,61,45,18,51,12,33,30"
"$SOLVE" --kc-o3-rank "$F" "$G" "$W" --kc-trace --kc-bracket >"$WORK/q3_trace.txt" 2>&1 \
  || die "--kc-o3-rank trace failed (Q3/V4 have no input without it)"

# ---- GATE 2: every family that CAN run at n=9 does ----------------------------------------------
OUT=$WORK/out
python3 "$ROOT/solve.py" --atlas-queries "$WORK/atlas_n9.json" --atlas-out "$OUT" \
        --atlas-q3-trace "$WORK/q3_trace.txt" >"$WORK/consumer.log" 2>&1 \
  || { sed 's/^/        /' "$WORK/consumer.log" >&2; die "the atlas consumer exited non-zero"; }
V=$OUT/VERDICTS.txt
[ -s "$V" ] || die "the consumer wrote no VERDICTS.txt -- nothing was measured"

# 🔴 A COUNT, not just a scan for FAIL. A family that silently stops emitting leaves every
# remaining verdict green, and only the count sees it. 14 measured 2026-09-09.
# Q-959 (Codex push-path review Q835, P-12): DISTINCT keys, and the floor AT the population. The
# floor was 16 against 18 verdicts measured 2026-10-03, so two families could go silent green;
# and a raw line count let one family printing twice stand in for one that stopped.
NV=$(grep -oE '^TR12_[A-Z0-9_]+=' "$V" | sort -u | grep -c . || true)
MINV=${GROUPC_MIN_VERDICTS:-18}   # 18 distinct verdicts measured 2026-10-03 (14 before A5 announced its skip)
if [ "$NV" -lt "$MINV" ]; then
  say "[FAIL] only $NV verdict(s); expected at least $MINV. A family stopped emitting."
  fails=$((fails+1))
else
  say "[ok]   $NV verdicts emitted (floor $MINV)"
fi
# Q-983 (batch 42; Codex gpt-6-astra, Q964-D09#3): the EXPECTED SET, not only its size. A distinct-key
# count lets an unrelated new key stand in for a family that stopped emitting (18 distinct either
# way). Every key below must appear EXACTLY ONCE, and a key not below is a FAIL until it is added
# here deliberately. The set is the n=9 consumer's, measured on the batch-42 tree; it is the same 18
# keys the floor counts.
GC_EXPECTED="TR12_A2_SLOT TR12_A3_EXTERNAL TR12_A5_ORBIT_COLUMNS TR12_A5_ORBIT_MEMBERSHIP TR12_Q10A
TR12_Q3 TR12_Q3_KW TR12_Q3_READER TR12_Q6 TR12_Q6_EXTREMES TR12_RATIO_COLUMNS TR12_V1 TR12_V2 TR12_V5
TR12_XA_A TR12_XA_B TR12_XA_CD TR12_XA_MOD24"
_gk=$(grep -oE '^TR12_[A-Z0-9_]+=' "$V" | sed 's/=$//' | sort || true)
_gmiss=""; _gdup=""; _gextra=""
for _k in $GC_EXPECTED; do
  _c=$(grep -cxF "$_k" <<<"$_gk" || true)
  [ "${_c:-0}" -eq 0 ] && _gmiss="$_gmiss $_k"
  [ "${_c:-0}" -gt 1 ] && _gdup="$_gdup $_k"
done
for _k in $(sort -u <<<"$_gk"); do
  case " $(echo $GC_EXPECTED) " in *" $_k "*) ;; *) _gextra="$_gextra $_k" ;; esac
done
if [ -n "$_gmiss$_gdup$_gextra" ]; then
  [ -n "$_gmiss" ]  && say "[FAIL] expected verdict(s) missing (a family stopped emitting):$_gmiss"
  [ -n "$_gdup" ]   && say "[FAIL] verdict(s) emitted more than once:$_gdup"
  [ -n "$_gextra" ] && say "[FAIL] verdict(s) not in the expected set (add a new family here deliberately):$_gextra"
  fails=$((fails+1))
else
  say "[ok]   the verdict keys are exactly the expected set of $(echo $GC_EXPECTED | wc -w), each once"
fi
# Q-959: ANCHORED at the key. Unanchored, `=(PASS|...)` matched anywhere in the line, so
# `TR12_X=ERROR:expected=PASS` read as green. The value must BE `PASS` or start with a qualifier.
BAD=$(grep -E '^TR12_[A-Z0-9_]+=' "$V" | grep -vE '^TR12_[A-Z0-9_]+=(PASS|(PASS|SKIP|PENDING):.+)$' || true)
if [ -n "$BAD" ]; then
  say "[FAIL] verdict(s) that are neither PASS, a qualified PASS:, a SKIP: nor a PENDING::"
  printf '%s\n' "$BAD" | sed 's/^/         /'
  fails=$((fails+1))
else
  say "[ok]   every verdict is PASS / PASS: / SKIP: / PENDING:"
fi

# ---- GATE 3: every n==31-only path is NAMED ------------------------------------------------------
# Declared: the verdict, and WHY it is acceptable that n=9 cannot exercise it.
#   TR12_Q3_KW        SKIP:n=9 emitted  AND tests.py drives atlas_q3_name(...,31) on synthetic steps
#   TR12_A2_SLOT      SKIP:n=9 emitted
#   TR12_A3_EXTERNAL  SKIP:n=9 emitted
#   TR12_A5_ORBIT_COLUMNS  🔴 NEITHER -- emits nothing at n<31 and has 0 tests.py references
for v in TR12_Q3_KW TR12_A2_SLOT TR12_A3_EXTERNAL; do
  if grep -qE "^${v}=SKIP:n=" "$V"; then
    say "[ok]   $v announces itself as SKIP:n=9"
  else
    say "[FAIL] $v neither ran nor announced a SKIP at n=9 -- an unrehearsed path that is also invisible"
    fails=$((fails+1))
  fi
done
for v in TR12_A5_ORBIT_COLUMNS TR12_A5_ORBIT_MEMBERSHIP; do
  if grep -qE "^${v}=SKIP:n=" "$V"; then
    say "[ok]   $v announces itself as SKIP:n=9"
  else
    say "[FAIL] $v emits nothing at n=9. A reader of VERDICTS.txt cannot tell it exists."
    fails=$((fails+1))
  fi
done

# 🔴 VISIBILITY IS NOT COVERAGE, AND A GATE NOBODY RUNS IS NOT COVERAGE EITHER.
# Announcing SKIP:n=9 makes a path visible; it does not make it exercised. Every n==31-only path
# must ALSO name something that drives it at n=31 with synthetic input, and if that something is a
# gate it must have an invoker -- on 2026-09-09 A5's only coverage was a correct gate that nothing
# ran, which is a coverage claim worth exactly nothing.
#
# 🔴 AND THE CLAIM IS CHECKED, NOT WRITTEN DOWN. This began as a prose note in
# TASK_GATED_GROUP_C_N9_REHEARSAL.md asserting that A2 and A3 had no named coverage. That was
# WRONG -- both have a dedicated tests.py class driving them against synthetic n=31 atlases with
# shown-able-to-fail perturbations, and a2_slot_verdict_gate.sh was already wired. A prose claim
# about coverage is exactly the kind of thing that rots; this table is executable.
#
#   <function> <fn-symbol> <covering-file>   -- the covering file must EXIST, must reference the
#   symbol, and if it is a .sh gate must have an invoker.
fi   # Gates 1-3 pause here so that gcount and check_cov are defined in both modes (the ratchet uses gcount)
# gcount PATTERN FILE -- grep -c that FAILS (rc 2, nothing printed) when grep cannot read FILE.
# Q-963 (batch 48; Codex Q835 A01#10): `[ "$(grep -c ...)" -eq 0 ]` on an unreadable file is
# `[ "" -eq 0 ]`, an ERROR (rc 2) that `if` reads as "false", so the [FAIL] arm was skipped and the
# coverage read as real.
gcount(){ local c rc; c=$(grep -c -- "$1" "$2" 2>/dev/null); rc=$?
  [ "$rc" -le 1 ] && [[ "$c" =~ ^[0-9]+$ ]] || return 2; printf '%s' "$c"; }
check_cov(){ # check_cov LABEL SYMBOL FILE
  local label="$1" sym="$2" f="$3" _nc
  if [ ! -e "$ROOT/$f" ]; then
    say "[FAIL] $label: named coverage $f does not exist"; fails=$((fails+1)); return
  fi
  if ! _nc=$(gcount "$sym" "$ROOT/$f"); then
    say "[FAIL] $label: named coverage $f cannot be read -- the coverage is unchecked"
    fails=$((fails+1)); return
  fi
  if [ "$_nc" -eq 0 ]; then
    say "[FAIL] $label: $f exists but never mentions $sym -- the coverage is named, not real"
    fails=$((fails+1)); return
  fi
  case "$f" in
    *.sh)
      local inv
      # 🔴 THIS GATE IS NOT AN INVOKER OF THE GATES IT NAMES. The check_cov table below mentions
      # a5_orbit_membership_gate.sh by name, so `grep -rl` found THIS FILE and counted it as an
      # invoker -- the leg could never reach 0 and could never fail. Found by the F-5 re-review,
      # 2026-09-09: a gate that cannot fail, written the same night, in the check added to catch
      # exactly that. Excluding the covering file alone was not enough; the searcher must exclude
      # itself too, for the same reason gate_wiring_gate.sh excludes itself from its own corpus.
      inv=$(grep -rl -- "${f##*/}" "$ROOT/scripts" "$ROOT/.git/hooks" 2>/dev/null \
            | grep -v "/${f##*/}\$" | grep -v "/$(basename "$0")\$" | grep -c . || true)
      if [ "${inv:-0}" -eq 0 ]; then
        say "[FAIL] $label: $f drives $sym but NOTHING INVOKES IT -- the path first runs after the scan"
        fails=$((fails+1)); return
      fi
      say "[ok]   $label: $f drives $sym, $inv invoker(s)" ;;
    *)
      say "[ok]   $label: $f drives $sym" ;;
  esac
}
if [ "$RATCHET_ONLY" -eq 0 ]; then   # the rest of Gate 3, skipped under --ratchet-only
check_cov TR12_Q3_KW          atlas_q3_trace_is_king_wen tests.py
check_cov TR12_A2_SLOT        atlas_a2_slot_check        tests.py
check_cov TR12_A2_SLOT        atlas_a2_slot_check        scripts/a2_slot_verdict_gate.sh
check_cov TR12_A3_EXTERNAL    atlas_a3_external_check    tests.py
check_cov TR12_A5_ORBIT_COLS  atlas_orbit_columns        scripts/a5_orbit_membership_gate.sh
check_cov TR12_A5_ORBIT_MEMB  atlas_orbit_membership     scripts/a5_orbit_membership_gate.sh
# Q-1221: the n == 31 label of MARGINAL_RAW_MOD16_BASIS (see the manifest's note below). This row checks
# only that tests.py names the test; tests.py's TestQ1221GroupCGuardManifest checks that the test's
# whole-line match rejects a suffixed basis line.
check_cov MARGINAL_RAW_MOD16_BASIS test_the_committed_n31_atlas_passes_the_probe tests.py
fi   # end of the n=9 run (Gates 1-3), skipped under --ratchet-only

# RATCHET: a NEW n==31 guard in the consumer is a NEW unrehearsed path, and must be declared above.
#
# 🔴 MATERIALISE THE REGION, THEN GREP OVER THE FILE, AND CHECK IT EXISTS FIRST.
# The first version did `sed -n '...' solve.py | grep -q atlas_queries` to prove the region was
# found. Under `set -o pipefail` grep -q exits at its first match and SIGPIPEs sed, pipefail takes
# sed's 141, and A MATCH REPORTS AS NO MATCH -- so the check written to prevent a false zero
# produced a false ERROR on a perfectly good tree. Same shape the repo already carries a rule for.
sed -n '/^_ATLAS_SELECTORS/,/^def atlas_selftest/p' "$ROOT/solve.py" > "$WORK/consumer_region.py" \
  || die "the sed extraction of the atlas-consumer region failed (rc $?) -- the ratchet would measure nothing"
# FV2-G3a (Codex gpt-6-astra F05-009#16): a partial extraction that kept the `def atlas_queries` anchor but
# lost the tail would run the ratchet over a truncated region; the region must END at its closing anchor.
case "$(tail -1 "$WORK/consumer_region.py")" in "def atlas_selftest("*) ;;
  *) die "the extracted atlas-consumer region does not end at 'def atlas_selftest(' (got '$(tail -1 "$WORK/consumer_region.py" | cut -c1-60)') -- a truncated region is not the region" ;; esac
grep -c 'def atlas_queries' "$WORK/consumer_region.py" >/dev/null 2>&1 || true
_nq=$(gcount 'def atlas_queries' "$WORK/consumer_region.py") || die "could not read the extracted atlas-consumer region -- the ratchet would measure nothing"
if [ "$_nq" -eq 0 ]; then
  die "could not locate the atlas-consumer region in solve.py -- the ratchet would measure nothing"
fi
# The guards, one by one. Until Q-1221 this was a count of matching lines held at a pin; the pin was
# raised 4 -> 5 on 2026-09-10. Five guards, ALL of them visible:
#   `if "a5" in sel and n != 31:`  -> emits TR12_A5_ORBIT_COLUMNS/_MEMBERSHIP = SKIP:n=<n>
#   `if "a5" in sel and n == 31:`  -> the real A5 work
#   two `if n != 31:` that `return ("SKIP:n=%s", ...)`  -> A2 slot, A3 external
#   `if n != 31: return None` in `_a5_inventory_defect`  -> the A-5 COMPLETE-INVENTORY rule
#     (RCQ04 finding 5, 2026-09-10). A-5 graded whatever subset of pairs the field happened to
#     carry and never asked whether it was complete: {pair3, pair7, pair11} alone passed both
#     checks. The union over layers must be exactly pair1..pair31 -- but ONLY at full-31, because
#     at reduced n the free-pair subset is a proper subset by construction (the real n=9 atlas's
#     union is nine pairs, three whole orbits), so requiring it there would be a gate with no
#     producer. That is precisely a path n=9 cannot rehearse, which is what this ratchet counts.
#     The guard is deliberately written `n != 31` rather than `atlas.get("n") != 31` so the
#     ratchet can see it; a guard the ratchet cannot count is a guard the ratchet does not hold.
# It went 3 -> 4 when the a5 skip branch was added, and this ratchet FAILED until the pin was
# raised in the same change -- which is the ratchet working on its own author, not against them.
#   Raised 5 -> 7 on 2026-09-22, in the same change that the ratchet caught. Both new guards
#   arrived with §12's atlas probe (public 5dbe08ac) and both are declared here with their
#   coverage, which is what this ratchet exists to force:
#   `if n == 31:` -> REF_WALK_IS_KING_WEN. The real check compares the reference walk against
#     `binary_hexagrams` -- the literal King Wen sequence, which is a 64-hexagram object and
#     therefore only meaningful when the universe IS the full 31 pairs. At reduced n the walk
#     the atlas tracks is a different object, so the else branch emits SKIP:n=<n> rather than
#     a false negative. n=9 CANNOT rehearse the PASS side: there is no n=9 King Wen.
#   `if n == 31:` -> KW_PAIR_SHARE_AT_OWN_SLOT_MIN_MAX_INTERIOR. Reads marginal_raw["pair<k+1>"]
#     for each interior layer k -- i.e. it asks how much mass King Wen's OWN pair carries at
#     the slot King Wen puts it in. The pair->slot identification is a property of the King Wen
#     ordering at full-31; at reduced n the free-pair subset is a proper subset by construction
#     and "pair k+1" names a different pair, so the guard emits SKIP:n=<n>. Same shape as the
#     _a5_inventory_defect rule below: a gate with no producer at n=9 is worse than no gate.
#   Both are written `n == 31` with an explicit else that EMITS -- a guard whose else branch is
#   silent is the defect this gate was built for (the a5 case, measured 2026-09-09).
#   Raised 7 -> 8 on 2026-12-06 (Q-1220). NOT in the same change as the guard. The guard arrived
#   on 2026-11-14 with the mod-16 basis label (public bf17a553, Q-1128) and was not declared here,
#   so the count was 8 against the pin 7 at every commit from that one to e28da49b, which this
#   gate reports as FAIL. The push hook runs this gate as an advisory leg: it printed the FAIL
#   and stopped no push.
#   `else "THEOREM:Q735_N31" if n == 31 and ...` -> MARGINAL_RAW_MOD16_BASIS, in atlas_probe. It
#     is the second of three label choices, and the token is printed whichever one is taken:
#     THEOREM:G48_STABILISER when the atlas has raw cells and every placed pair's stabiliser
#     order (48 / orbit size) is a multiple of 16, which is the n=9 atlas; THEOREM:Q735_N31 at
#     n == 31 with the budget 2,8,13,7,1 in the C1C2C4C5 superspace; EMPIRICAL otherwise. n=9
#     CANNOT reach the n == 31 label, because the first choice is taken there.
#     Coverage at n=31: tests.py test_the_committed_n31_atlas_passes_the_probe runs the probe on
#     the committed n=31 atlas and requires the whole line
#     MARGINAL_RAW_MOD16_BASIS=THEOREM:Q735_N31. Since Q-1221 the check_cov row
#     MARGINAL_RAW_MOD16_BASIS in Gate 3 requires that tests.py names that test (a name check,
#     not a run), and tests.py TestQ1221GroupCGuardManifest checks that the test's whole-line
#     match rejects a suffixed basis line and that the probe prints EMPIRICAL for an n == 31
#     atlas outside the C1C2C4C5 superspace.
#
# 🔴 THE MANIFEST (Q-1221, 2026-12-22). The count pin above was replaced by GUARDS_DECLARED below.
# The region is read by the embedded Python as bytes split on LF only (the same lines sed and tail
# see), parsed with `ast`, and every comparison that holds the integer 31 is listed: `n == 31` and
# `n != 31` (a bare name n on the left, one operator) by enclosing function and operator, with a
# count; anything else that compares with 31 (`31 == n`, `n >= 31`, a chain) is an ODD line and a
# FAIL. Comments, strings and `version == 310` are not comparisons with 31, so they are not counted.
# The list must EQUAL the manifest, line for line: a guard added, removed, moved to another function
# or flipped between == and != is a FAIL that names the lines that are new and the lines that are
# gone, and a count below the manifest fails as a count above it does.
# What it does NOT see: a guard replaced by another with the same operator in the same function,
# and any edit to a guard's body or to this note. Nor does it see a full-31-only test written
# without the integer literal 31: a named constant (n == N31), an expression (n == 30 + 1), a
# float (n == 31.0), a match case, or arithmetic such as `not n - 31`. Write a guard as `n == 31`
# or `n != 31`, as the eight are. It shows that the set of guards is the declared
# one, not that the guards are correct, and an n=9 rehearsal plus this manifest does not cover the
# n == 31 paths. The push hook runs this gate as an ADVISORY leg (it prints a FAIL and stops no
# push), and tests.py is not on the push path. A new guard goes into GUARDS_DECLARED and into the
# list above, in the same change.
GUARDS_DECLARED=$(printf '%s\t%s\t%s\n' \
  _a5_inventory_defect    NotEq 1 \
  atlas_a2_slot_check     NotEq 1 \
  atlas_a3_external_check NotEq 1 \
  atlas_probe             Eq    3 \
  atlas_queries           Eq    1 \
  atlas_queries           NotEq 1)
_dtotal=$(printf '%s\n' "$GUARDS_DECLARED" | awk -F '\t' '{s += $3} END {print s + 0}')
_scan=$(python3 -I - "$WORK/consumer_region.py" <<'PYSCAN'
import ast, sys, collections
raw = open(sys.argv[1], "rb").read().decode("utf-8")       # bytes in: no newline translation (LF-only handling)
lines = raw.split("\n")
if lines and lines[-1] == "": lines.pop()
if not lines or not lines[-1].startswith("def atlas_selftest("):
    print("ERROR\tthe region does not end at its anchor"); sys.exit(0)
try: tree = ast.parse("\n".join(lines[:-1]) + "\n")
except SyntaxError as e:
    print("ERROR\tthe region does not parse: %s" % e); sys.exit(0)
found = collections.Counter(); odd = []
def is31(x): return isinstance(x, ast.Constant) and type(x.value) is int and x.value == 31
def has31(x): return any(is31(y) for y in ast.walk(x))
def walk(node, fn):
    for ch in ast.iter_child_nodes(node):
        name = ch.name if isinstance(ch, (ast.FunctionDef, ast.AsyncFunctionDef)) else fn
        if isinstance(ch, ast.Compare) and any(has31(s) for s in [ch.left] + ch.comparators):
            ok = (len(ch.ops) == 1 and isinstance(ch.ops[0], (ast.Eq, ast.NotEq))
                  and isinstance(ch.left, ast.Name) and ch.left.id == "n" and is31(ch.comparators[0]))
            if ok: found[(name, type(ch.ops[0]).__name__)] += 1
            else: odd.append("%s:%d" % (name, ch.lineno))
        walk(ch, name)
walk(tree, "<module>")
for o in odd: print("ODD\t%s" % o)
for (fn, op), c in sorted(found.items()): print("%s\t%s\t%d" % (fn, op, c))
PYSCAN
) || die "the guard scan of the atlas-consumer region did not run (rc $?) -- the ratchet would measure nothing"
_err=$(printf '%s\n' "$_scan" | grep '^ERROR' || true)
[ -z "$_err" ] || die "guard scan: $(printf '%s' "$_err" | cut -f2- | head -1)"
_odd=$(printf '%s\n' "$_scan" | grep '^ODD' || true)
_found=$(printf '%s\n' "$_scan" | grep -v '^ODD' | grep -v '^$' || true)
NG=$(printf '%s\n' "$_found" | awk -F '\t' '{s += $3} END {print s + 0}')
if [ -n "$_odd" ]; then
  say "[FAIL] a comparison with 31 that is not \`n == 31\` or \`n != 31\`: write it in that form or declare it"
  printf '%s\n' "$_odd" | cut -f2 | sed 's/^/         at (function:line of the extracted region) /'
  fails=$((fails+1))
fi
if [ "$_found" != "$GUARDS_DECLARED" ]; then
  say "[FAIL] the n == 31 guards in the atlas consumer ($NG) are not the declared set ($_dtotal). A new guard"
  say "       is a new path n=9 cannot rehearse: declare it in Gate 3 and in GUARDS_DECLARED IN THE SAME CHANGE."
  _new=$(LC_ALL=C comm -13 <(printf '%s\n' "$GUARDS_DECLARED" | LC_ALL=C sort) <(printf '%s\n' "$_found" | LC_ALL=C sort) | grep -v '^$' || true)
  _gone=$(LC_ALL=C comm -23 <(printf '%s\n' "$GUARDS_DECLARED" | LC_ALL=C sort) <(printf '%s\n' "$_found" | LC_ALL=C sort) | grep -v '^$' || true)
  [ -z "$_new" ]  || printf '%s\n' "$_new"  | sed 's/^/         new (found, not declared): /'
  [ -z "$_gone" ] || printf '%s\n' "$_gone" | sed 's/^/         gone (declared, not found): /'
  say "       found:";    printf '%s\n' "$_found"           | sed 's/^/           /'
  say "       declared:"; printf '%s\n' "$GUARDS_DECLARED" | sed 's/^/           /'
  fails=$((fails+1))
else
  say "[ok]   $NG n==31 guard(s) in the consumer, exactly the declared set by function and operator"
fi
if [ "$RATCHET_ONLY" -eq 1 ]; then
  echo "GROUPC_REHEARSAL_N31_GUARDS=$NG"
  [ "$fails" -eq 0 ] && { echo "GROUPC_REHEARSAL=PASS"; exit 0; }
  echo "GROUPC_REHEARSAL=FAIL"; exit 1
fi
echo "GROUPC_REHEARSAL_VERDICTS=$NV"
echo "GROUPC_REHEARSAL_N31_GUARDS=$NG"
[ "$fails" -eq 0 ] && { echo "GROUPC_REHEARSAL=PASS"; exit 0; }
echo "GROUPC_REHEARSAL=FAIL"; exit 1
