#!/usr/bin/env bash
# Q326_QUERY_SURFACE=PASS|FAIL|ERROR
#
# Q-326 items (3), (4) and (5): three ways the --kc-* query surface answered a DIFFERENT question
# than the one asked, and said nothing about it.
#
#  (3) ACCEPT-AND-IGNORE. `--kc-count DIR --kc-c3-max 387` returned the C1&C2&C4&C5 SUPERSPACE
#      count at rc=0. --kc-count/--kc-rank/--kc-member parsed --kc-c3-max and dropped it, and set
#      no emitted_record, so not even the #provenance trailer named the scope. Nothing rejected an
#      unknown option either, so a typo'd --kc-c3max was a silent no-op.
#  (4) `--kc-c3-max` was long long at the CLI and int inside kc_enum. MEASURED at n=9: T = 2^32
#      truncated to 0 and enumerated 0 walks instead of 26112, at rc=0.
#  (5) kc_parse_walk validated each SLOT and never checked the pairs form a PERMUTATION.
#      MEASURED on the pre-fix binary: 11 of 28 duplicate-pair vectors returned a POSITIVE
#      multiplicity and a repr line at rc=0, under a #provenance trailer stamping the ratified
#      convention -- a class representative for an object that is not a walk.
#  Q-765 (RCQ02 F4, fixed 2026-09-24): item (3)'s table let `--kc-unrank DIR R --kc-c3-max T`
#      through WITHOUT --kc-record, and --kc-unrank reads c3max only inside its --kc-record arm,
#      so the flag was accepted and ignored at rc=0. L12 is the red leg (exit 2, no walk, the
#      refusal names the fix), L13 the green one (with --kc-record a filtering T is honoured),
#      and mutant M5 restores the unconditional `KO_RECORD | KO_C3`.
#
# THE POINT OF LEGS 6, 7 AND 10 is that refusing everything is not a fix. THE POINT OF LEG 11 is
# that item (5) belongs in kc_parse_walk, which all four walk-taking queries share: a fix in the
# --kc-repr branch alone passes every other leg and leaves --kc-o3-rank exposed.
set -uo pipefail
cd "$(dirname "$0")/.." || { echo "Q326_QUERY_SURFACE=ERROR cannot reach repo root"; exit 2; }
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
fail(){ echo "  [ERROR] $*"; echo "Q326_QUERY_SURFACE=ERROR"; exit 2; }
[ -f solve.c ] || fail "missing solve.c"
BUILD=$(grep -m1 -E '^gcc .*solve\.c' documentation/VERIFY.md 2>/dev/null)
[ -n "$BUILD" ] || fail "no published 'gcc ... solve.c' build line in documentation/VERIFY.md"

# Compile the source AS solve.c in its own dir: rewriting the filename in the published line hits
# the `sha256sum solve.c` argument first and silently compiles the pristine file.
build(){ local src="$1" tag="$2"; local d="$WORK/b_$tag"
  rm -rf "$d"; mkdir -p "$d" || return 2; cp "$src" "$d/solve.c" || return 2
  ( cd "$d" && eval "nice -n 10 ${BUILD/-o solve/-o $d/bin}" ) >"$WORK/build_$tag.log" 2>&1; }

if [ -n "${Q326_QS_SOLVE:-}" ]; then
  SOLVE="$Q326_QS_SOLVE"; [ -x "$SOLVE" ] || fail "Q326_QS_SOLVE=$SOLVE is not executable"
  # 🔴 EXECUTABLE IS NOT CURRENT -- STAGE 1 OF 2 (the image check; stage 2 is below, once
  # the ladder exists). The else-arm compiles the committed solve.c seconds before use and is safe
  # by construction. This arm is not: Q326_QS_SOLVE names a PATH and only its +x bit was checked.
  # tr12_repro_gate.sh hands in a binary it just built; a hand run does not.
  #
  # Added 2026-09-08 after scripts/resume_budget_infinity_gate.sh -- same shape -- reported FAIL,
  # an UNDERCOUNT PRESENTED AS A COMPLETE ENUMERATION, against a ./solve two days older than the
  # commit that fixed it (779fff4c). Stale -> FAIL, HEAD -> PASS, same tree, same night.
  #
  # ERROR, NEVER FAIL: an unestablished subject is not a defect. fail() emits
  # Q326_QUERY_SURFACE=ERROR / exit 2, which is what a reader should see.
  #
  # Called INSIDE an `if`: lib_binary_currency.sh's foreign-sha arm ends in a `grep -vxF` that
  # exits 1 in the NORMAL case, so a bare call under this file's pipefail would abort mid-function
  # with an empty signal.
  #
  # The five mutants below are NOT checked and must not be: they are compiled here from a
  # deliberately mutated solve.c, so a differing SOURCE_SHA is the point of them.
  . "$(cd "$(dirname "$0")" && pwd)/lib_binary_currency.sh"
  # cwd is the repo root (cd at the top of this file), so bare `solve.c` is unambiguous.
  if [ "${Q326_QS_ALLOW_STALE-}" != "1" ] && ! solve_binary_currency_strict "$SOLVE" solve.c; then
    echo "  [ERROR] $BINCUR_MSG" >&2
    echo "          (set Q326_QS_ALLOW_STALE=1 to override, deliberately.)" >&2
    echo "Q326_QUERY_SURFACE=ERROR"; exit 2
  fi
else
  # THE ELSE-ARM the comment above describes. 14efc27f replaced it instead of inserting
  # beside it, so from 2026-09-08 a hand run with Q326_QS_SOLVE unset died on `set -u`
  # ("SOLVE: unbound variable", rc 1) with NO verdict token; only tr12_repro_gate.sh, which
  # always sets the variable, could run this gate at all. Restored 2026-09-24 (Q-765 lane).
  build solve.c base || fail "published build line failed on the committed solve.c"
  SOLVE="$WORK/b_base/bin"
fi
"$SOLVE" --kc-build   "$WORK/f" --f1-pairs 9 >"$WORK/bf.log" 2>&1 || fail "--kc-build failed"
"$SOLVE" --kc-g-build "$WORK/g" --f1-pairs 9 >"$WORK/bg.log" 2>&1 || fail "--kc-g-build failed"

# 🔴 STAGE 2 OF 2 -- ASK THE BINARY, do not merely read its image. The near-twin
# scripts/q326_kc_unrank_m0_gate.sh:62-68 compares solve.c's sha against the `source_sha=` the
# binary PRINTS in its --kc-record provenance trailer (solve.c emits it from -DSOURCE_SHA). That is
# a stronger signal than lib_binary_currency.sh's image grep, because it is what the engine
# BELIEVES about itself rather than a byte sequence that happens to be present somewhere in the
# file. This gate's whole subject IS the --kc-* query surface, and the ladder it needs already
# exists two lines up, so the run is free.
#
# WHY BOTH AND NOT JUST THIS ONE. The runtime report alone has a false-ERROR arm the library
# does not: a binary built by a bare `gcc -O2 ... -o solve solve.c` passes no -DSOURCE_SHA, so it
# reports the "unknown" default (solve.c:396) and is CURRENT BY CONSTRUCTION all the same -- see
# the `gcc -O2 ... -o ./solve_167 solve.c` line in pre_push_gate.sh's "CONDITIONAL #167 zero-yield
# resume leg", which builds exactly that way. Erroring on it would be the same disease in
# the other direction. So the ladder is: the library decides (and is the one that runs BEFORE any
# binary is executed, catching a stale or foreign binary at zero cost), and this check is a STRICT
# ADDITION that fires only on a POSITIVE disagreement -- a binary that names a source and names
# the wrong one. Absence of a report is never treated as evidence here.
#
# `awk NR==1`, never `head -1`: head closes the pipe at line 1 and SIGPIPEs sed, which under this
# file's pipefail makes the pipeline report failure. Only the VALUE is consulted, but the idiom is
# the one lib_binary_currency.sh documents and there is no reason to write the trap into a new file.
if [ "${Q326_QS_ALLOW_STALE-}" != "1" ]; then
  _QS_WANT=$(sha256sum solve.c 2>/dev/null | cut -d' ' -f1)
  _QS_GOT=$("$SOLVE" --kc-unrank "$WORK/f" 0 --kc-record 2>/dev/null \
            | sed -n 's/.*source_sha=\([0-9a-f]*\).*/\1/p' | awk 'NR==1{print}')
  # A HANDED-IN binary must NAME this source (Codex, gpt-6-astra, F05-017#13): "unknown" or no
  # report is absence, and absence establishes nothing about a binary this gate did not build.
  if [ -n "${Q326_QS_SOLVE:-}" ] && [ "$_QS_GOT" != "$_QS_WANT" ]; then
    echo "  [ERROR] the handed-in binary reports source_sha="$_QS_GOT" (empty if none; solve.c hashes to ${_QS_WANT:0:12}…)" >&2
    echo "          -- only a binary that names this source can attest anything about it." >&2
    echo "          (set Q326_QS_ALLOW_STALE=1 to override, deliberately.)" >&2
    echo "Q326_QUERY_SURFACE=ERROR"; exit 2
  fi
  if [ -n "$_QS_GOT" ] && [ "$_QS_GOT" != "unknown" ] && [ "$_QS_GOT" != "$_QS_WANT" ]; then
    echo "  [ERROR] the binary REPORTS source_sha=${_QS_GOT:0:12}… but solve.c hashes to ${_QS_WANT:0:12}…" >&2
    echo "          -- it was built from a different source and cannot attest anything about this one." >&2
    echo "          (set Q326_QS_ALLOW_STALE=1 to override, deliberately.)" >&2
    echo "Q326_QUERY_SURFACE=ERROR"; exit 2
  fi
fi
WALK=$("$SOLVE" --kc-unrank "$WORK/f" 0 2>/dev/null | grep -E '^[0-9]+(,[0-9]+)+$' | head -1)
[ "$(printf '%s' "$WALK" | tr ',' '\n' | grep -c .)" = 18 ] \
  || fail "could not obtain an 18-number n=9 walk -- every leg below would have compared nothing"
# Malformed vectors DERIVED from that walk, never hardcoded: slot j takes slot 0's pair, so pair 0
# repeats and pair j goes missing.
for j in 1 2 3 4 5 6 7 8; do
  python3 -c "
f='$WALK'.split(',')
f[2*$j], f[2*$j+1] = f[0], f[1]
print(','.join(f))" >> "$WORK/bad.txt"
done
[ "$(grep -c . "$WORK/bad.txt")" = 8 ] || fail "expected 8 malformed vectors, got $(grep -c . "$WORK/bad.txt")"

legs(){ # legs <solve> -> L1..L13
  local S="$1" rc out n
  q(){ "$S" "$@" >"$WORK/o" 2>"$WORK/e"; echo $?; }
  rc=$(q --kc-count "$WORK/f" --kc-c3-max 387)
  { [ "$rc" = 2 ] && [ "$(grep -c 'KC COUNT' "$WORK/o")" -eq 0 ]; } && echo "L1=OK" || echo "L1=BAD(rc=$rc)"
  rc=$(q --kc-rank "$WORK/f" "$WALK" --kc-limit 5);   [ "$rc" = 2 ] && echo "L2=OK" || echo "L2=BAD(rc=$rc)"
  rc=$(q --kc-member "$WORK/f" "$WALK" --kc-record);  [ "$rc" = 2 ] && echo "L3=OK" || echo "L3=BAD(rc=$rc)"
  rc=$(q --kc-count "$WORK/f" --kc-c3max 387)
  { [ "$rc" = 2 ] && [ "$(grep -c 'unknown option' "$WORK/e")" -gt 0 ]; } && echo "L4=OK" || echo "L4=BAD(rc=$rc)"
  rc=$(q --kc-enum "$WORK/f" --kc-c3-max abc)
  { [ "$rc" = 2 ] && [ "$(grep -c 'not a decimal integer' "$WORK/e")" -gt 0 ]; } && echo "L5=OK" || echo "L5=BAD(rc=$rc)"
  rc=$(q --kc-count "$WORK/f")
  { [ "$rc" = 0 ] && [ "$(grep -c '^KC COUNT n=9 = 26112$' "$WORK/o")" -eq 1 ]; } && echo "L6=OK" || echo "L6=BAD(rc=$rc)"
  rc=$(q --kc-unrank "$WORK/f" 0 --kc-record --kc-c3-max 0)
  { [ "$rc" = 1 ] && [ "$(grep -c 'class has no valid orientation completion' "$WORK/o")" -eq 1 ]; } \
      && echo "L7=OK" || echo "L7=BAD(rc=$rc)"
  # item (4): T = 2^32 truncated to int 0 and enumerated NOTHING. T = 2^31 does NOT discriminate
  # at n=9 -- it truncates to INT_MIN, which reads as "no filter", and no filter and an enormous
  # T are the same answer here. Measured, not assumed.
  # The producer's own status is part of the verdict (Codex, gpt-6-astra, F05-017#11): a run that
  # prints its summary and then exits nonzero (2, 124, 137, 143) is not a count.
  local l8rc
  "$S" --kc-enum "$WORK/f" --kc-c3-max 4294967296 >"$WORK/l8.out" 2>&1; l8rc=$?
  n=$(grep -oE 'enumerated [0-9]+' "$WORK/l8.out" | grep -oE '[0-9]+')
  { [ "$l8rc" = 0 ] && [ -n "$n" ] && [ "$n" = 26112 ]; } && echo "L8=OK" || echo "L8=BAD(walks=${n:-none},rc=$l8rc)"
  # item (5): every malformed vector refused, with the message naming the repeat
  local bad5=0 seen5=0
  while read -r B; do
    [ -n "$B" ] || continue
    seen5=$((seen5+1))
    rc=$(q --kc-repr "$WORK/f" "$B")
    { [ "$rc" != 0 ] && [ "$(grep -c 'repeats pair index' "$WORK/e")" -gt 0 ] \
      && [ "$(grep -cE '^m=[1-9]' "$WORK/o")" -eq 0 ]; } || bad5=$((bad5+1))
  done < "$WORK/bad.txt"
  { [ "$seen5" = 8 ] && [ "$bad5" = 0 ]; } && echo "L9=OK" || echo "L9=BAD($bad5/$seen5 not refused)"
  rc=$(q --kc-repr "$WORK/f" "$WALK")
  { [ "$rc" = 0 ] && [ "$(grep -cE '^m=[1-9][0-9]*	repr	' "$WORK/o")" -eq 1 ]; } \
      && echo "L10=OK" || echo "L10=BAD(rc=$rc)"
  # THE CLASS LEG: the permutation check must live in kc_parse_walk, which --kc-o3-rank shares.
  # A fix in the --kc-repr branch alone passes L9 and fails here.
  rc=$(q --kc-o3-rank "$WORK/f" "$WORK/g" "$(head -1 "$WORK/bad.txt")")
  { [ "$rc" != 0 ] && [ "$(grep -c 'repeats pair index' "$WORK/e")" -gt 0 ]; } \
      && echo "L11=OK" || echo "L11=BAD(rc=$rc)"
  # Q-765 red leg: --kc-c3-max without --kc-record is REFUSED, nothing is computed, and the
  # refusal says what is missing. T = 0 is the value that would change the answer if it were
  # honoured (L7), so an accept-and-ignore here is a wrong answer, not a harmless no-op.
  rc=$(q --kc-unrank "$WORK/f" 0 --kc-c3-max 0)
  { [ "$rc" = 2 ] && [ "$(grep -cE '^[0-9]+(,[0-9]+)+$' "$WORK/o")" -eq 0 ] \
    && [ "$(grep -c 'kc-c3-max needs --kc-record' "$WORK/e")" -gt 0 ]; } \
      && echo "L12=OK" || echo "L12=BAD(rc=$rc)"
  # Q-765 green leg: WITH --kc-record the same flag is still accepted and still acts. rank 0's
  # class under the no-filter bound T = -1 has a completion (rc 0, m >= 1); L7 is the same
  # command at T = 0, where it has none -- so the pair shows the value reaching kc_class_repr.
  rc=$(q --kc-unrank "$WORK/f" 0 --kc-record --kc-c3-max -1)
  { [ "$rc" = 0 ] && [ "$(grep -cE '^record	m=[1-9][0-9]*	' "$WORK/o")" -eq 1 ]; } \
      && echo "L13=OK" || echo "L13=BAD(rc=$rc)"
  # G5a (Codex F05-017#12): --kc-c3-max was tested on --kc-count only; rank and member were tested with
  # other options, so admitting KO_C3 for those two alone restored the accept-and-ignore unseen.
  rc=$(q --kc-rank "$WORK/f" "$WALK" --kc-c3-max 387);   [ "$rc" = 2 ] && echo "L14=OK" || echo "L14=BAD(rc=$rc)"
  rc=$(q --kc-member "$WORK/f" "$WALK" --kc-c3-max 387); [ "$rc" = 2 ] && echo "L15=OK" || echo "L15=BAD(rc=$rc)"
}

BASE=$(legs "$SOLVE")
[ "$(printf '%s\n' "$BASE" | grep -c '^L[0-9]*=')" = 15 ] \
  || fail "baseline produced $(printf '%s\n' "$BASE" | grep -c '^L[0-9]*=') leg verdicts, not 15 -- the gate measured nothing"
case "$BASE" in *=BAD*)
  printf '%s\n' "$BASE" | grep '=BAD' | sed 's/^/  [FAIL] baseline /'
  echo "Q326_QUERY_SURFACE=FAIL"; exit 1 ;;
esac
echo "  [gate] baseline PASS on 15 legs"

# NEVER `legs | grep -q` under pipefail: grep -q exits at the first match, SIGPIPEs the producer,
# the pipeline reports 141, and a KILLED mutant reads as SURVIVED. Capture, then match.
mutate(){ local name="$1" edit="$2" out
  MUT="$WORK/m.c" python3 - "$edit" <<'PY' || return 2
import os, sys
s = open("solve.c", encoding="utf-8").read()
E = sys.argv[1]
if E == "permissive_table":        # the half-fix: the block exists, the table allows everything
    old = "        int bad = saw & ~allowed;\n"; new = "        int bad = 0; (void)allowed;\n"
elif E == "atoll_not_strtoll":     # garbage silently becomes 0, which rejects the whole tree
    old = "            if (end == v || *end != '\\0' || errno == ERANGE || c3max < -1) {\n"
    new = "            if (0) {\n"
elif E == "int_narrowing":         # item (4) restored
    old = "        uint64_t emitted = kc_enum(kc, c3max, desc, kc_enum_print_cb, &ud);\n"
    new = "        uint64_t emitted = kc_enum(kc, (int)c3max, desc, kc_enum_print_cb, &ud);\n"
elif E == "mask_set_never_tested": # the half-fix: `used` is maintained but never consulted
    old = "        if ((used >> i) & 1) {\n"; new = "        if (0) {\n"
elif E == "unrank_c3_unconditional":  # Q-765 restored: --kc-c3-max admitted without --kc-record
    old = "allowed = KO_RECORD | (want_record ? KO_C3 : 0);\n"
    new = "allowed = KO_RECORD | KO_C3;\n"
elif E == "rank_member_admit_c3":  # G5a: rank and member alone accept-and-ignore --kc-c3-max
    old = '                 strcmp(cmd, "--kc-enum-desc") == 0)                       allowed = KO_C3 | KO_LIMIT;\n'
    new = old + '        else if (strcmp(cmd, "--kc-rank") == 0 || strcmp(cmd, "--kc-member") == 0) allowed = KO_C3;\n'
else: sys.exit(2)
if s.count(old) != 1: sys.exit("mutant anchor drift: " + E)  # not a bare assert: python3 -O must not skip it (Q-373)
open(os.environ["MUT"], "w", encoding="utf-8").write(s.replace(old, new))
PY
  cmp -s solve.c "$WORK/m.c" && { echo "  [ERROR] mutant $name did not change solve.c"; return 2; }
  build "$WORK/m.c" mut || { echo "  [ERROR] mutant $name did not compile"; return 2; }
  out=$(legs "$WORK/b_mut/bin")
  [ "$(printf '%s\n' "$out" | grep -c '^L[0-9]*=')" = 15 ] \
    || { echo "  [ERROR] mutant $name produced no leg verdicts -- nothing was measured"; return 2; }
  case "$out" in *=BAD*) echo "  [gate] mutant $name killed"; return 0 ;; esac
  echo "  [FAIL] mutant $name SURVIVED -- the gate cannot see this fault"; return 1; }

# SPEEDGEN (2026-12-24): the six mutants below are independent (each edits its own copy of solve.c,
# builds it and runs the fifteen legs), and each build takes a core for about fifteen seconds, so they
# run up to Q326_QS_JOBS at a time (default: the number of online CPUs; 0 or 1 = one after another,
# the loop below). Each runs in a subshell with a scratch directory of its own, holding copies of the
# two ladders and the malformed vectors, so no two mutants share a file. The results are then read in
# the loop's order: each mutant's output is printed in turn, and the first mutant that survives or
# errs ends the gate there with the same line and status as the loop below. So the printed lines and
# the verdict are the loop's; only the wall time differs (and a mutant after a failing one has also
# run, which costs CPU and prints nothing).
q326_mutants_parallel(){ local j="${Q326_QS_JOBS:-$(nproc 2>/dev/null || echo 1)}" i m d merge=0 a b r
  [[ "$j" =~ ^[0-9]+$ ]] && [ "$j" -ge 2 ] || return 1
  { a=$(stat -L -c %d:%i /dev/fd/8 2>/dev/null); } 8>&1; { b=$(stat -L -c %d:%i /dev/fd/8 2>/dev/null); } 8>&2   # fd 8: inside $( ) fd 1 is the capture pipe
  [ -n "$a" ] && [ "$a" = "$b" ] && merge=1
  i=0
  for m in M1_permissive_table:permissive_table M2_atoll_not_strtoll:atoll_not_strtoll \
           M3_int_narrowing:int_narrowing M4_mask_set_never_tested:mask_set_never_tested \
           M5_unrank_c3_unconditional:unrank_c3_unconditional M6_rank_member_admit_c3:rank_member_admit_c3; do
    i=$((i+1)); d="$WORK/par$i"
    mkdir "$d" && cp -a "$WORK/f" "$WORK/g" "$WORK/bad.txt" "$d/" || fail "could not prepare a scratch directory for mutant ${m%%:*}"
    while [ "$(jobs -pr | wc -l)" -ge "$j" ]; do wait -n 2>/dev/null; [ "$?" -ne 127 ] || break; done
    if [ "$merge" = 1 ]; then
      ( WORK="$d"; mutate "${m%%:*}" "${m##*:}"; echo $? > "$d.rc" ) > "$d.out" 2>&1 &
    else
      ( WORK="$d"; mutate "${m%%:*}" "${m##*:}"; echo $? > "$d.rc" ) > "$d.out" 2> "$d.err" &
    fi
  done
  wait
  K=0
  for i in 1 2 3 4 5 6; do d="$WORK/par$i"
    cat "$d.out"; [ "$merge" = 1 ] || cat "$d.err" >&2
    r=$(cat "$d.rc" 2>/dev/null)
    case "$r" in 0) K=$((K+1)) ;; 1) echo "Q326_QUERY_SURFACE=FAIL"; exit 1 ;; *) echo "Q326_QUERY_SURFACE=ERROR"; exit 2 ;; esac
  done
  return 0
}
if ! q326_mutants_parallel; then
K=0
for m in M1_permissive_table:permissive_table M2_atoll_not_strtoll:atoll_not_strtoll \
         M3_int_narrowing:int_narrowing M4_mask_set_never_tested:mask_set_never_tested \
         M5_unrank_c3_unconditional:unrank_c3_unconditional M6_rank_member_admit_c3:rank_member_admit_c3; do
  mutate "${m%%:*}" "${m##*:}"
  case $? in 0) K=$((K+1)) ;; 1) echo "Q326_QUERY_SURFACE=FAIL"; exit 1 ;; *) echo "Q326_QUERY_SURFACE=ERROR"; exit 2 ;; esac
done
fi
[ "$K" = 6 ] || fail "evaluated $K mutants, expected 6"
echo "  [gate] baseline PASS on 15 legs; $K/6 mutants killed"
echo "Q326_QUERY_SURFACE=PASS"
