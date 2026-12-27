#!/usr/bin/env bash
#
# tr12_repro_gate.sh — does the COMMITTED tree still reproduce its own published battery?
#
# WHY THIS EXISTS. On 2026-08-24 a clean checkout was found to be failing its own flagship
# reproduction battery — TR12_REPRO=FAIL, 13 of 56 rows — and had been for two days. Nothing
# noticed, because nothing ever RAN it. The repo's own checks verify that working trees are
# COMMITTED; none verified that the committed tree REPRODUCES. An engine commit can therefore
# silently invalidate the published reproduction path while every instrument reports green.
#
# The specific failure was instructive and is the reason this gate builds the way it does: the
# provenance trailer had just been correctly changed to report the branch actually built, but the
# build line PUBLISHED in documentation/VERIFY.md defines no branch, so a reproducer's binary
# emitted `branch=unknown` against expected blocks that diffed the field verbatim. The defect was
# only visible to someone building the way a STRANGER builds.
#
# So this gate does not use its own build line. It EXTRACTS the one published in
# documentation/VERIFY.md and runs that, verbatim. If the doc's line rots — a missing -lm, a
# renamed flag — this gate fails on it, which is the GAP-1 class the execution lane was built for.
# A curated copy of the build line here would rebuild exactly the blind spot being closed.
#
# Verdict token:  TR12_REPRO_GATE=PASS|FAIL   (grep -qx it; never gate on output shape)
# --check token:  TR12_REPRO_GATE_CURRENT=YES|NO|UNKNOWN  (grep -qx it too, since 2026-09-08:
#                 NO and UNKNOWN used to carry their explanation on the verdict line, so only the
#                 YES form was ever whole-line matchable. The explanation now prints above it.)
#
# Usage:
#   scripts/tr12_repro_gate.sh            # build + run the n=9 battery, print the verdict
#   scripts/tr12_repro_gate.sh --stamp    # ...and on PASS, record the input fingerprint
#   scripts/tr12_repro_gate.sh --check    # fingerprint only: has anything changed since that PASS?
#   scripts/tr12_repro_gate.sh --selftest-stamp-guard   # Q-546's comparator, on fixtures, no build
#
# --stamp REFUSES rather than writing when a fingerprinted input changed while the battery ran, or
# when a newer stamp appeared meanwhile: TR12_STAMP_REFUSED=INPUT-CHANGED-MID-RUN |
# NEWER-STAMP-PRESENT | ERROR-CANNOT-MEASURE, whole-line, beside TR12_REPRO_GATE=FAIL|ERROR.
# It also refuses when ANOTHER --stamp already holds the writer lock (Q-544, below):
# TR12_STAMP_REFUSED=LOCKED | ERROR-NO-LOCK, beside TR12_REPRO_GATE=ERROR. Skip pin (Q-712): EMPTY-SKIP-SET | ERROR-PIN-WRITE. Q-1350: ENV-SKIP (below).
#
# --check is the cheap leg (milliseconds, no build) that other checks call on every run. The full
# gate is about 7 minutes on two cores (Q-1350: measured 391 s and 431 s on 2 vCPU) and needs no ladder data, no disk and no network.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2
STAMP=scripts/tr12_expected/_GATE_STAMP.txt
MODE=${1:-run}; if [ "$MODE" = "--stamp" ]; then if [ -z "${ROAE_HEAVY_LOCK_HELD:-}" ] && command -v flock >/dev/null 2>&1; then _rhl=${ROAE_HEAVY_LOCK:-${HOME:-/tmp}/.roae_heavy_gate.lock}; if { exec 9>>"$_rhl"; } 2>/dev/null; then flock -n 9 || { echo "tr12_repro_gate.sh --stamp: waiting for the heavy-gate lock $_rhl -- another gate chain or full test run holds it (Q-1032)" >&2; flock 9; }; export ROAE_HEAVY_LOCK_HELD=$$; else echo "tr12_repro_gate.sh --stamp: [warn] cannot open the heavy-gate lock $_rhl; running unserialised (Q-1032)" >&2; fi; fi; fi   # Q-1032: the heavy-gate lock (explained on the `set` line of the doc-gate entry script)

# ---- THE STAMP WRITER LOCK (Q-544) --------------------------------------------------------------
# 🔴 UNTIL 2026-09-24 THIS GATE TOOK NO LOCK. Measured 2026-09-12: flock occurred zero times in this
# file, while the cron canary ran `--stamp` on its own schedule and people ran it by hand; eight
# concurrent tr12_repro processes were observed that day, a manual --stamp overlapping a canary run,
# and the fingerprint on disk written by an undetermined one of them. Q-546's newer-stamp check
# (stamp_guard, below) narrows that race but does not close it: two writers can both pass the check
# before either writes, two writers finishing inside the same second compare equal on a
# one-second mtime, and $SKIPPIN is rewritten with no check at all.
#
# So --stamp holds an exclusive, NON-BLOCKING flock for its WHOLE run -- the skip-pin write, the
# guard and the stamp write -- and a second --stamp that reaches it while it is held refuses at once
# (TR12_STAMP_REFUSED=LOCKED); it may first QUEUE on the heavy-gate lock above (Q-1183, foot of this file). The lock is taken on the DIRECTORY that holds the stamp: it exists in every
# checkout (git clone, worktree or `git archive` tarball), it is per-tree exactly as the stamp is,
# and locking it creates no file -- a lock file under scripts/tr12_expected would itself be hashed
# by fingerprint(). Every caller respects it because the gate takes it itself; no caller has to.
# fd 8 is inherited by the battery's children, so a child that outlived the gate would keep the
# lock held; that fails CLOSED (the next --stamp refuses LOCKED), which is the safe side.
if [ "$MODE" = "--stamp" ]; then
  if ! command -v flock >/dev/null 2>&1; then
    echo "  [ERROR] flock(1) is not installed; --stamp will not write without the writer lock (Q-544)"
    echo "TR12_STAMP_REFUSED=ERROR-NO-LOCK"; echo "TR12_REPRO_GATE=ERROR"; exit 2
  fi
  STAMP_LOCK_ON=$(dirname "$STAMP")
  if ! exec 8<"$STAMP_LOCK_ON"; then
    echo "  [ERROR] cannot open $STAMP_LOCK_ON to lock it; --stamp will not write unlocked (Q-544)"
    echo "TR12_STAMP_REFUSED=ERROR-NO-LOCK"; echo "TR12_REPRO_GATE=ERROR"; exit 2
  fi
  if ! flock -n 8; then
    echo "  [FAIL] another --stamp holds the writer lock on $STAMP_LOCK_ON. Two writers must never"
    echo "         race on $STAMP; wait for that run to finish, then re-run --stamp if still needed."
    echo "TR12_STAMP_REFUSED=LOCKED"; echo "TR12_REPRO_GATE=ERROR"; exit 2
  fi
fi

# The fingerprint covers everything that can invalidate a PASS: the engine (solve.c), the two
# Python files the battery CALLS as second implementations (verify.py, solve.py), the driver, the
# expected blocks, and THIS GATE ITSELF. Including the gate is deliberate -- a weakened gate still
# reporting its old PASS is the silent failure this whole exercise is about.
#
# verify.py and solve.py were MISSING from this list until 2026-08-24, found the same day by
# landing the Q6 reading-(B) oracle INTO verify.py: the battery began depending on a file whose
# change the gate could not see. A fingerprint is only as good as its enumeration of inputs, and
# the way that goes wrong is a new input, not a changed one. The stamp is excluded or it could
# never be stable.
# 🔴 Q-94, 2026-09-07: the set is DERIVED, not curated. The comment above already knew the failure
# mode -- "the way that goes wrong is a NEW input, not a changed one" -- and then went on enumerating
# by hand, which is the same bet that lost in August. Now the gate reads tr12_repro.sh for the repo
# files it actually references and FAILS if any of them is outside the hashed set. A curated list
# cannot notice its own omission; a derived one can.
# 🔴 DERIVED TO A FIXED POINT, FROM BOTH ENTRY POINTS (RCQ01 F6, 2026-09-09).
# This used to grep scripts/tr12_repro.sh alone. But THIS gate invokes gates of its own --
# q326_kc_query_surface_gate.sh, q433_xa_cert_gate.sh, kc_writer_devfull_gate.sh -- and executes the
# build command published in documentation/VERIFY.md. None of those were in the fingerprint, so
# after a successful --stamp, changing an omitted gate until it FAILED still left --check reporting
# CURRENT=YES. The currency stamp certified a state that no longer produced the result it certified.
# Fixed point rather than one extra level: a gate that invokes a gate is not a special case, and
# pinning the depth would just move the blind spot down one.
# `derived_inputs code` (Q-613) runs the same fixed point over the scripts with comment text
# removed -- whole-line `#` comments and ` #` trailing ones -- so comment_membership_check can tell
# a file the scripts reach in CODE from one they reach only in PROSE. The default (no argument)
# output is unchanged: it is still what fingerprint() hashes.
derived_inputs(){   # repo-relative files the battery and this gate reference, transitively
  local seeds="scripts/tr12_repro.sh scripts/tr12_repro_gate.sh" acc="" prev="" i=0 view=${1:-all}
  acc=$(printf '%s\n' $seeds)
  while [ "$acc" != "$prev" ] && [ "$i" -lt 8 ]; do
    prev=$acc; i=$((i+1))
    acc=$( { printf '%s\n' "$acc"
             printf '%s\n' "$acc" | while read -r src; do
               case "$src" in *.sh) [ -f "$src" ] || continue
                 if [ "$view" = code ]; then
                   sed -e 's/^[[:space:]]*#.*//' -e 's/[[:space:]]#.*$//' "$src" 2>/dev/null \
                     | grep -ohE '(scripts/|lean/|viz/|documentation/)?[A-Za-z0-9_./-]+\.(c|py|sh|md)\b'
                 else
                   grep -ohE '(scripts/|lean/|viz/|documentation/)?[A-Za-z0-9_./-]+\.(c|py|sh|md)\b' "$src" 2>/dev/null
                 fi;;
               esac
             done
           } | sed 's|^\./||' | sort -u | while read -r f; do
               # 🔴 RESOLVE A BARE NAME AGAINST scripts/ BEFORE DISCARDING IT. tr12_repro.sh sources
               # `. "$SCRIPT_DIR/lib_binary_currency.sh"`; the grep recovers the basename, but a
               # bare `lib_binary_currency.sh` does not exist at the repo root, so the existence
               # filter dropped it and the fingerprint was blind to a file the battery EXECUTES.
               # Found by the F-5 re-review 2026-09-09, which measured the fingerprint byte-identical
               # when that file was mutated -- the exact failure F6 was supposed to have closed.
               [ -f "$f" ] && printf '%s\n' "$f"
             done )
  done
  printf '%s\n' "$acc" | sort -u | grep -v '^$'
}
# VERIFY.md is CORE because this gate EXECUTES the build command published in it: if that command
# changes, this gate builds something else, and the stamp must not survive that.
# 🔴 lib_binary_currency.sh is CORE because the battery SOURCES it:
# `. "$SCRIPT_DIR/lib_binary_currency.sh"` (tr12_repro.sh:261). The derivation recovers only
# "/lib_binary_currency.sh" from that -- a path that exists nowhere as written -- so the existence
# filter dropped it and the fingerprint was blind to a file the battery EXECUTES. Measured by the
# F-5 re-review 2026-09-09: mutate it and the fingerprint is byte-identical.
# Named here rather than resolved generically ON PURPOSE. Resolving bare .sh names against scripts/
# inside the fixed point cascaded 28 -> 108 files, sweeping in 37 documentation/*.md, which would
# invalidate the stamp on any doc edit -- a currency check nobody can keep green is one people learn
# to bypass. The general case (the NEXT library sourced through a variable) is a real gap and is
# queued, not silently closed by over-widening this.
# reports/certificates/c3_positional_witnesses.txt is CORE for the same reason the sourced library
# is: row a0_q4b READS it and GRADES ON ITS CONTENT (tr12_repro.sh:1332), and the derivation cannot
# see it -- the regex covers .c/.py/.sh/.md, and widening it to .txt was MEASURED to sweep in
# _GATE_STAMP.txt itself plus two enumeration artefacts. Naming the one file that matters is the
# narrow fix; widening the grammar was the broad one that makes the stamp churn.
# 🔴 Q-664, 2026-09-20. verify.c was OUTSIDE this fingerprint. It is one of exactly TWO
# independent verifiers -- the INDEPENDENCE exception exists so a second opinion is not
# compiled into the file it verifies -- and the METHODS report rests its two-instrument
# exact counts on it (6 mentions there). Measured before the fix: verify.c occurred 0 in
# this gate and 0 in tr12_repro.sh, while the control verify.py occurred 5 times here, so
# derived_inputs() could never pull it in. A silent edit to verify.c therefore changed what
# "two-instrument verified" means while this gate still reported CURRENT=YES -- and Q-657
# had just found a heap overflow and a fail-open in that same file, which is what made an
# unfingerprinted verifier more than theoretical. Cost, accepted deliberately: every future
# verify.c edit now forces a re-stamp.
#
# ⚠ THIS CURES THE INSTANCE, NOT THE CLASS. Q-664 names the real defect: membership here is
# an ACCIDENT OF TEXTUAL REFERENCE, not a declared contract -- Q-613 is the exact inverse,
# where the report-figures generator is INSIDE only because comments mention it, so
# a comment rewrite would silently drop it. A manifest the gate READS, rather than a set it
# DERIVES by grep, is the structural fix and is NOT done here.
# 🔴 Q-613, 2026-09-24: viz/report_figures.py is CORE. The battery EXECUTES it (tr12_repro.sh
# `import report_figures as R`), but the harvesting regex cannot see an import, so until today it was
# a member only because four COMMENT lines in tr12_repro.sh happened to name it: delete those comments
# and it left the fingerprint with nothing going red (Fable ruling E15, the open half of V3A-132).
# 🔴 CX-93, 2026-09-25: the two PINNED Q7 witnesses are CORE for the same reason
# c3_positional_witnesses.txt is -- row a0_q7_witnesses READS them and GRADES ON THEIR CONTENT, and
# the derivation cannot see a .txt. Their README is not: the battery does not read it.
CORE="solve.c verify.py verify.c solve.py documentation/VERIFY.md scripts/lib_binary_currency.sh reports/certificates/c3_positional_witnesses.txt reports/evidence/q7_witnesses/moore-strict.txt reports/evidence/q7_witnesses/grand-strict.txt scripts/tr12_repro.sh scripts/tr12_repro_gate.sh scripts/q7ranks_parse_gate.sh scripts/q2_witness_gate.sh viz/report_figures.py"
# 🔴 Q-613, the CLASS: the explicit membership list for every file that was in the fingerprint ONLY
# because a comment named it. Measured 2026-09-24 at public 5c296837 with `derived_inputs` vs
# `derived_inputs code`: 43 derived members, 31 reached in code, and exactly these 12 reached only
# through comments (viz/report_figures.py, the executed one, is promoted to CORE above; the other 11
# are listed here). Declaring them keeps the fingerprint set BYTE-IDENTICAL to what it was -- this
# row changes no membership, it only makes the membership that already existed a stated contract
# instead of a side effect of prose. Whether the five documentation files belong in a reproduction
# fingerprint at all is a separate question and is NOT decided here. (Decided 2026-10-03 by Q-695,
# below: none of the six documents is an input; they moved to REFERENCED_NOT_INPUTS.)
# comment_membership_check (below) keeps it that way: a file reached only by a comment and named
# in neither list makes the gate ERROR, so membership can no longer be created -- or silently
# destroyed -- by rewording a comment.
# 🔴 Q-695, 2026-10-03: THE SIX DOCUMENTATION FILES ARE OUT. Each was a member only because prose
# names it, and none is an INPUT: measured on the batch-38 tree, no line of any derived script, nor of
# solve.py / verify.py / sat.py / viz/report_figures.py, opens, greps, sources or hashes any of them
# (their code-view hits are two message strings, tr12_repro.sh row_skip a2_gcheck_indep and the
# READER_FAIL printf, plus this gate's own list). So no TR12 verdict or golden depends on their bytes:
# editing one moved --check to NO and the re-stamp re-ran a battery that could not see the edit.
# The one case that looks like a dependency is not one: the three V4 tail anchors that
# PREREG_CLASSA_QUERY_SET.md publishes (690,176 / 5,624 / 52, from SYMMETRY_SEARCH.md:198-200) are
# HARDCODED in tr12_repro.sh ("22:690176 24:5624 26:52"), which IS hashed; the PREREG's own bytes are
# pinned by digest in PREREGISTRATION_ESCROW.md, which doc_gates checks, not by this fingerprint.
# REFERENCED_NOT_INPUTS names them so they are subtracted from the fingerprint and can never be
# re-added by a comment or a message string. not_input_read_check (below) fails the gate if a script
# ever starts READING one of them, so the exclusion cannot hide a real input. The five files still in
# DECLARED are kept exactly as Q-613 listed them: they are comment-reached too, but they are scripts
# and harness, not documents, and Q-695 was scoped to the six documents, so it decides nothing here.
# CX-321 (2026-10-10): the LRPT document that d5_04 leg 17 READS is a member by CODE reference -- that gate
# names its repo-relative path on the assignment that opens it -- not by declaration, so DECLARED stays exactly
# as Q-613 listed it (Q-695 pins both lists); a comment rewrite can neither add nor drop it.
DECLARED="scripts/manifest_zero_entry_gate.sh scripts/resume_budget_infinity_gate.sh scripts/tr12_expected/README.md scripts/tr12_mint_state_gate.sh tests.py"
REFERENCED_NOT_INPUTS="documentation/CORRECTIONS.md documentation/HISTORY.md documentation/PREREG_CLASSA_QUERY_SET.md documentation/SOLVE_PY_CLI.md documentation/SYMMETRY_SEARCH.md reports/TR8_REORDERING_REVISITED.md"
fingerprint_files(){ { printf '%s\n' $CORE $DECLARED; derived_inputs; } | sort -u | grep -vxF -f <(printf '%s\n' $REFERENCED_NOT_INPUTS | grep .); }

# 🔴 MY FIRST VERSION OF THIS CHECK WAS TAUTOLOGICAL. It asserted that every derived input was in
# a set BUILT FROM the derived inputs -- true by construction, and therefore worthless: the exact
# defect class this gate exists to catch, reintroduced while fixing it. Deriving the set makes
# coverage automatic; what can still go wrong is the DERIVATION ITSELF returning nothing (a changed
# grep, a moved battery), which would silently fall back to hashing CORE alone and read green.
# So the check is on the derivation, and it fails when the derivation stops working.
# 🔴 F-5 ROUND 5 condition 1b (2026-09-11). B1(r5) was an n>=31-ONLY row whose PARSE of engine
# output no n<=13 execution ever exercised, so nothing in this gate, the battery or the rehearsal
# could see it. row_assertion_gate.sh proves a row ASSERTS; it cannot prove the assertion's parse
# MATCHES ITS PRODUCER. This runs that check against a freshly built binary and real ladders.
q7ranks_parse_leg(){
  # Paths are relative to the repo root, matching this file's own idiom (:248, :252).
  # The first draft used "$ROOT", which is pre_push_gate.sh's variable and is unset here --
  # under `set -u` that aborted the gate AFTER the battery passed and BEFORE the stamp was
  # written. Loud and in the right direction (no stamp on an unmeasured tree), but a defect.
  # 🔴 F-5 ROUND 6, sibling finding: this returned 0 when the gate script was ABSENT, so
  # `rm scripts/q7ranks_parse_gate.sh` made the whole reproduction gate PASS -- deleting the
  # check made everything green. A missing subject is ERROR, never agreement; the leg's own
  # ERROR branch four lines below already said so and this line contradicted it.
  [ -x ./scripts/q7ranks_parse_gate.sh ] || {
      echo "  [ERROR] scripts/q7ranks_parse_gate.sh is absent or not executable -- the n>=31-only"
      echo "          parse class is UNMEASURED. That is not the same as passing."
      return 2; }
  local out orc n; if declare -F tr12_pf_take >/dev/null && tr12_pf_take bash ./scripts/q7ranks_parse_gate.sh; then out=$TR12_PF_OUT; orc=$TR12_PF_RC; else out=$(bash ./scripts/q7ranks_parse_gate.sh 2>&1); orc=$?; fi; n=$(grep -c '^Q7RANKS_PARSE=' <<<"$out")
  printf '%s\n' "$out" | sed 's/^/  /'
  if [ "$n" = 1 ] && [ "$orc" -eq 0 ] && grep -qx 'Q7RANKS_PARSE=PASS' <<<"$out"; then return 0; fi   # Q-952: rc 0 + ONE token
  if [ "$n" != 1 ] || [ "$orc" -eq 124 ] || [ "$orc" -ge 128 ] || grep -qxE 'Q7RANKS_PARSE=(ERROR|PASS)' <<<"$out"; then
    echo "  [ERROR] Q7RANKS_PARSE could not be measured -- NOT the same as PASS"; return 2; fi
  echo "  [FAIL] Q7RANKS_PARSE=FAIL -- an n>=31-only row's parse does not match its producer"; return 1
}

# R5 item 4 / Q-487: rows a1_q2c and a1_q2d took the solver's EXIT STATUS as their only failure
# flag, and an enumeration that finds NOTHING exits 0 -- measured, not argued. At n=31 those goldens
# are minted from whatever the run emits, so an empty FIRST^C15 would have published as PASS and the
# battery ships frozen by `git archive`. The gate EXTRACTS the witness helper and both rows from the
# battery and EXECUTES them. Absence is ERROR, never agreement -- the F-5 round 6 lesson, where
# deleting the check made the whole reproduction gate green.
q2_witness_leg(){
  [ -x ./scripts/q2_witness_gate.sh ] || {
      echo "  [ERROR] scripts/q2_witness_gate.sh is absent or not executable -- the FIRST^C15 /"
      echo "          LAST^C15 witness requirement is UNMEASURED. That is not the same as passing."
      return 2; }; local _pfrc=""; if declare -F tr12_pf_take >/dev/null && tr12_pf_take bash ./scripts/q2_witness_gate.sh; then local out=$TR12_PF_OUT; _pfrc=$TR12_PF_RC; else   # SPEEDGEN: a prefetched run (lib_tr12_prefetch.sh), else the run below
  local out; out=$(bash ./scripts/q2_witness_gate.sh 2>&1)
  fi; local orc=$? n; [ -z "$_pfrc" ] || orc=$_pfrc; n=$(grep -c '^Q2_WITNESS=' <<<"$out"); printf '%s\n' "$out" | sed 's/^/  /'   # orc: the gate's rc
  if [ "$n" = 1 ] && [ "$orc" -eq 0 ] && grep -qx 'Q2_WITNESS=PASS' <<<"$out"; then return 0; fi   # Q-952: rc 0 + ONE token
  if [ "$n" != 1 ] || [ "$orc" -eq 124 ] || [ "$orc" -ge 128 ] || grep -qxE 'Q2_WITNESS=(ERROR|PASS)' <<<"$out"; then
    echo "  [ERROR] Q2_WITNESS could not be measured -- NOT the same as PASS"; return 2; fi
  echo "  [FAIL] Q2_WITNESS=FAIL -- an extremal row can publish an enumeration that found nothing"; return 1
}

fingerprint_coverage_check(){
  # 🔴 CAPTURE ONCE. This called derived_inputs FOUR times and piped each into `grep -q`, which
  # closes the pipe on first match and SIGPIPEs the producer mid-loop. The result was an
  # INTERMITTENT failure -- "no longer sees: solve.py" on one run, "sat.py" on the next, both while
  # the derivation was demonstrably fine when run alone. A flaky gate is worse than no gate: it
  # teaches people to re-run until green, which is how a real failure gets waved through.
  local n known_missing="" _derived
  _derived=$(derived_inputs)
  n=$(printf '%s\n' "$_derived" | grep -c .)
  if [ "$n" -lt 5 ]; then
    echo "  [FAIL] the input derivation returned $n file(s); it found 9 on 2026-09-07."
    echo "         A derivation that stops working degrades SILENTLY to hashing the curated core,"
    echo "         which is the hand-maintained list this replaced. Fix the derivation, do not pin it."
    return 1
  fi
  # the battery demonstrably calls these; if the derivation cannot see them it is broken
  # The must-see list is the point of this check: a derivation that silently narrows still returns
  # plenty of files. The three gates THIS file invokes are named here for the same reason the
  # battery's own dependencies are -- if the fingerprint stops seeing them, --check goes back to
  # certifying a tree whose gates it no longer tracks.
  for f in solve.py verify.py sat.py documentation/VERIFY.md \
           scripts/q326_kc_query_surface_gate.sh scripts/q433_xa_cert_gate.sh \
           scripts/kc_writer_devfull_gate.sh scripts/a5_orbit_membership_gate.sh; do
    grep -qx "$f" <<<"$_derived" || known_missing="$known_missing $f"
  done
  if [ -n "$known_missing" ]; then
    echo "  [FAIL] the derivation no longer sees:$known_missing — the battery calls these"
    return 1
  fi
  comment_membership_check || return 1
  not_input_read_check || return 1
  return 0
}

# 🔴 Q-613: NO FINGERPRINT MEMBER MAY HANG ON A COMMENT. A file the derivation reaches only through
# comment text is one a comment rewrite would silently drop (or a new comment silently add). Every
# such file must be named in CORE or DECLARED, which are read here directly rather than derived, so
# its membership survives any rewording. rc 1 names each offender; it never passes on an empty
# code-view derivation, because then EVERY member would be listed.
comment_membership_check(){
  local all code declared only
  all=$(derived_inputs); code=$(derived_inputs code)
  declared=$(printf '%s\n' $CORE $DECLARED $REFERENCED_NOT_INPUTS | sort -u)
  local _cmA _cmB; _cmA=$(mktemp) && _cmB=$(mktemp) || { echo "  [FAIL] comment-membership: mktemp failed"; return 1; }; printf '%s\n' "$all" | LC_ALL=C sort -u > "$_cmA" && { printf '%s\n' "$code"; printf '%s\n' "$declared"; } | LC_ALL=C sort -u > "$_cmB" || { rm -f "$_cmA" "$_cmB"; echo "  [FAIL] comment-membership: a sort of the member sets failed -- an empty set is not a match"; return 1; }   # FV2-G3b (CX-36G-A; Codex F05-008#11; FV2 D1296): the two sets land in files and each sort's status is read (a failing sort in a process substitution fed comm an empty stream, read as "no comment-only member")
  only=$(LC_ALL=C comm -23 "$_cmA" "$_cmB") || { rm -f "$_cmA" "$_cmB"; echo "  [FAIL] comment-membership: comm could not compare the member sets (F05-008#12) -- an empty difference is not a match"; return 1; }; rm -f "$_cmA" "$_cmB"; only=$(printf '%s\n' "$only" | grep -v '^$')
  if [ -n "$only" ]; then
    echo "  [FAIL] these fingerprint members are reached ONLY through comment text, so rewording a"
    echo "         comment would drop them from the fingerprint with nothing going red (Q-613):"
    printf '%s\n' "$only" | sed 's/^/           /'
    echo "         Add each to CORE (the battery executes it) or DECLARED in scripts/tr12_repro_gate.sh."
    return 1
  fi
  return 0
}

# 🔴 Q-695: AN EXCLUDED FILE MAY BE NAMED, NEVER READ. REFERENCED_NOT_INPUTS is subtracted from the
# fingerprint, so if a script ever began to read one of those files the fingerprint would be blind to a
# real input -- the exact Q-94 failure. This fails the gate when (1) an excluded path is also listed in
# CORE or DECLARED, or (2) a CODE line (comments stripped, this gate's own REFERENCED_NOT_INPUTS= line
# dropped) of any derived script, or of the four Python files the battery runs, names an excluded
# file's basename together with a read shape: cat/grep/sed/awk/head/tail/cut/wc/diff/cmp/sort, a hash
# tool, source/., mapfile/readarray IN COMMAND POSITION (line start, or after | ; & ( { ` $( ), an
# input redirect, or Python open( / Path( / .read_text(. Measured 2026-10-03: a first draft matched
# those words anywhere and fired on the READER_FAIL printf's prose "pre-registered tail anchor". A message string
# that merely NAMES the file (row_skip a2_gcheck_indep, the READER_FAIL printf) is not a read and
# passes. A read that hides the path in a variable is not seen: that is the derivation's own limit
# (Q-613), not one this check adds.
not_input_read_check(){   # Q-983 (batch 42; Codex gpt-6-astra, Q964-D08#2): the command-position prefixes include a bare `VAR=val` (LC_ALL=C grep … FILE was not seen), exec/builtin/nohup/xargs/ionice/stdbuf and env options
  local p b hit="" f srcs
  for p in $REFERENCED_NOT_INPUTS; do
    if grep -qxF "$p" <<<"$(printf '%s\n' $CORE $DECLARED)"; then   # here-string, not a pipe (Q-799)
      echo "  [FAIL] $p is in REFERENCED_NOT_INPUTS and also in CORE/DECLARED; it cannot be both (Q-695)"
      return 1
    fi
  done
  srcs=$( { derived_inputs code | grep '\.sh$'; printf '%s\n' solve.py verify.py sat.py viz/report_figures.py; } | sort -u)
  for p in $REFERENCED_NOT_INPUTS; do
    b=$(basename "$p")
    for f in $srcs; do
      [ -f "$f" ] || continue   # FV2-G3b (CX-36G-A; Codex F05-008#10; FV2 D1297): continuations are joined first (`cat \` + newline + path is one line) and every wrapper word may carry options (`command -p cat FILE`)
      hit=$(sed -e ':a' -e '/\\$/{N;s/\\\n//;ba' -e '}' -e '/^REFERENCED_NOT_INPUTS=/d' -e 's/^[[:space:]]*#.*//' -e 's/[[:space:]]#.*$//' "$f" 2>/dev/null \
        | grep -nF "$b" \
        | grep -E '^[0-9]+:(.*([|;&({`]|\$\())?[[:space:]]*((if|elif|while|until|then|do|else|!|time|command|exec|builtin|nohup|xargs([[:space:]]+-[^[:space:]]+)*|nice([[:space:]]+-n[[:space:]]*-?[0-9]+)?|ionice([[:space:]]+-[^[:space:]]+)*|stdbuf([[:space:]]+-[^[:space:]]+)*|env([[:space:]]+-[^[:space:]]+)*([[:space:]]+[A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*)*|[A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*|timeout([[:space:]]+-[^[:space:]]+)*[[:space:]]+[0-9.]+[smhd]?)([[:space:]]+-[^[:space:]]+)*[[:space:]]+)*(cat|grep|egrep|fgrep|sed|awk|head|tail|cut|wc|diff|cmp|sort|sha256sum|sha1sum|md5sum|cksum|source|\.|mapfile|readarray)([[:space:]]|$)|(^|[^A-Za-z_.])(open|Path)\(|\.read_(text|bytes)\(|(^|[^<])<[[:space:]]*["$./A-Za-z]' \
        | head -1)
      if [ -n "$hit" ]; then
        echo "  [FAIL] $f READS $p, which REFERENCED_NOT_INPUTS keeps out of the fingerprint (Q-695):"
        echo "           $f:$hit" | cut -c1-240
        echo "         If the battery now depends on its bytes, move it to CORE or DECLARED and re-stamp."
        return 1
      fi
    done
  done
  return 0
}

fingerprint(){   # Q-963 (batch 48): a member that cannot be hashed makes this FAIL (awk exit 1 under pipefail); the digest of a readable tree is unchanged
  { fingerprint_files | xargs sha256sum 2>/dev/null || echo '!FP-READ-FAILED'
    find scripts/tr12_expected -type f ! -name '_GATE_STAMP.txt' -print0 2>/dev/null \
      | sort -z | xargs -0 sha256sum 2>/dev/null || echo '!FP-READ-FAILED'; for _fpm in $(fingerprint_files); do [ -x "$_fpm" ] && printf '+x %s\n' "$_fpm"; done; :   # FV2-G3b (CX-36G-A; Codex F05-016#11; FV2 D1298): each member's owner +x bit (what git records) is hashed too; `chmod -x` used to leave the digest byte-identical
  } | awk '/^!FP-READ-FAILED$/ {bad=1} {print} END {exit bad}' | sha256sum | cut -d' ' -f1
}

# ---- THE STAMP GUARD (Q-546) -------------------------------------------------------------------
# 🔴 THE FINGERPRINT IS MEASURED MINUTES BEFORE IT IS WRITTEN, AND NOTHING COMPARED THE TWO.
# `FP=$(fingerprint)` is captured below, the battery and every wired leg then run -- the two cc1
# compiles alone are about 7.5 minutes on a 2-core box -- and only afterwards is a stamp written.
# Until 2026-09-21 the ONLY comparison of a fingerprint anywhere in this file was inside `--check`;
# `--stamp` recomputed and wrote, with no compare and no refusal. So any of the inputs edited
# INSIDE that window was attested without having been exercised: the stamp said "this tree
# reproduced" about a tree whose bytes the battery never saw. Reverting the edit afterwards makes
# a later `--check` recompute over the reverted tree and report CURRENT=YES, so the discrepancy
# self-conceals. That is Q-546, and it is an INTRA-PROCESS TOCTOU: one process is enough, so the
# two-writer lock Q-544 asks for would leave it fully open.
#
# NOT THE SAME DEFECT AS Q-587, whose fix sits at the stamp write below. Q-587 was an ORDERING
# bug -- the value written was captured before `$SKIPPIN` was rewritten, so it described the
# pre-rewrite tree -- and it was fixed by RECOMPUTING at the write. Recomputing fixes "the value
# is stale"; it cannot detect "the tree moved under the battery", because the fresh value it
# writes is exactly the moved tree's. The recompute and this comparison are complementary, and
# the file now carries both.
#
# TWO HALVES, COMPARED DIFFERENTLY, BECAUSE --stamp LEGITIMATELY WRITES ONE OF THEM.
#   SOURCE half   -- `fingerprint_files`, i.e. $CORE plus derived_inputs (44 files on 2026-09-21).
#                    This run NEVER writes any of them, so ANY difference is an outside edit and
#                    is refused outright.
#   EXPECTED half -- everything under scripts/tr12_expected. `--stamp` rewrites $SKIPPIN there by
#                    design, so that ONE path is allowed to move and every other path is refused.
#                    Measured 2026-09-21: neither q7ranks_parse_gate.sh nor q2_witness_gate.sh
#                    references scripts/tr12_expected at all (`grep -n tr12_expected` rc 1 on
#                    both), so the allowance needs no further members today; if a leg later writes
#                    one, this refuses LOUDLY and names the path rather than certifying it.
#
# Per-file manifests rather than a single digest, so a refusal can NAME the file that moved. A
# digest can only say "something changed", which is the report that sends someone hunting.
source_manifest(){   fingerprint_files | xargs sha256sum 2>/dev/null; local _r=$? _sm _x; _x=$(printf '+x' | sha256sum | cut -c1-64); for _sm in $(fingerprint_files); do [ ! -x "$_sm" ] || printf '%s  %s (+x)\n' "$_x" "$_sm"; done; return "$_r"; }   # Q-1156 (U2-3): each member's +x bit is a row too, as in fingerprint(); a `chmod -x` during --stamp left this manifest unchanged and the stamp certified it
expected_manifest(){ find scripts/tr12_expected -type f ! -name '_GATE_STAMP.txt' -print0 2>/dev/null \
                       | sort -z | xargs -0 sha256sum 2>/dev/null; }
# manifest_diff PRE POST [allowed-path…] — rc 0 unchanged (modulo allowed), 1 changed, 2 cannot measure.
# Pure: it reads two files and nothing else, so --selftest-stamp-guard can drive it on fixtures.
manifest_diff(){
  local pre="$1" post="$2"; shift 2
  [ -r "$pre" ]  || { echo "  [ERROR] stamp guard: pre-battery manifest unreadable ($pre)";  return 2; }
  [ -r "$post" ] || { echo "  [ERROR] stamp guard: post-battery manifest unreadable ($post)"; return 2; }
  local npre npost
  npre=$(grep -c . "$pre"); npost=$(grep -c . "$post")
  # 🔴 EMPTY IS NOT AGREEMENT. Two empty manifests compare equal, so a broken derivation or a
  # vanished tree would read as "nothing moved" and certify anything. That is the same shape as
  # fingerprint_coverage_check's reason for existing, one level down.
  if [ "${npre:-0}" -eq 0 ] || [ "${npost:-0}" -eq 0 ]; then
    echo "  [ERROR] stamp guard: a manifest is EMPTY ($npre rows before, $npost after) — an empty"
    echo "          manifest agrees with every other empty one; that is not a measurement."
    return 2
  fi
  local changed; changed=$(sort "$pre" "$post" | uniq -u | sed 's/^[0-9a-f]\{64\}  //' | sort -u) || { echo "  [ERROR] stamp guard: the manifests could not be compared (sort/uniq/sed failed) -- Q-963"; return 2; }
  local a keep
  for a in "$@"; do
    keep=$(printf '%s\n' "$changed" | grep -vxF "$a"); [ $? -le 1 ] || { echo "  [ERROR] stamp guard: the allowed-path filter failed (F05-008#11)"; return 2; }; changed=$keep
  done
  changed=$(printf '%s\n' "$changed" | grep -v '^$'); [ $? -le 1 ] || { echo "  [ERROR] stamp guard: the blank-line filter failed (F05-008#11)"; return 2; }
  [ -z "$changed" ] && return 0
  echo "  [FAIL] these fingerprinted inputs CHANGED while the battery was running:"
  printf '%s\n' "$changed" | sed 's/^/           /'
  return 1
}
# stamp_guard — the wiring. Refuses when the tree the battery ran against is not the tree on disk,
# or when another writer stamped during this run. Consumes $SRC_PRE/$EXP_PRE/$_RUN_T0, captured
# beside `FP=$(fingerprint)` below.
stamp_guard(){
  local post_src post_exp rc
  post_src=$(mktemp) || { echo "  [ERROR] stamp guard: mktemp failed"; return 2; }
  post_exp=$(mktemp) || { rm -f "$post_src"; echo "  [ERROR] stamp guard: mktemp failed"; return 2; }
  source_manifest   > "$post_src"
  expected_manifest > "$post_exp"
  manifest_diff "$SRC_PRE" "$post_src"; rc=$?
  if [ "$rc" -eq 0 ]; then manifest_diff "$EXP_PRE" "$post_exp" "$SKIPPIN"; rc=$?; fi
  rm -f "$post_src" "$post_exp"
  if [ "$rc" -ne 0 ]; then
    echo "  the battery PASSED, but it passed against DIFFERENT BYTES than are on disk now."
    echo "  Refusing to record a fingerprint this run never measured. Re-run the gate on a quiet"
    echo "  tree: scripts/tr12_repro_gate.sh --stamp"
    [ "$rc" -eq 2 ] && { echo "TR12_STAMP_REFUSED=ERROR-CANNOT-MEASURE"; return 2; }
    echo "TR12_STAMP_REFUSED=INPUT-CHANGED-MID-RUN"; return 1
  fi
  # A stamp written by SOMEONE ELSE while we ran. This is NOT the lock -- that is Q-544's writer
  # lock at the top of this file, held for the whole --stamp run -- it is the second line behind
  # it: refuse to overwrite a stamp that is newer than this process, e.g. one written by a writer
  # that does not go through this gate at all.
  if [ -f "$STAMP" ]; then
    local mt; mt=$(stat -c %Y "$STAMP" 2>/dev/null)
    case "${mt:-}" in
      ''|*[!0-9]*) echo "  [ERROR] stamp guard: cannot read the mtime of $STAMP"
                   echo "TR12_STAMP_REFUSED=ERROR-CANNOT-MEASURE"; return 2;;
    esac
    if [ "$mt" -gt "$_RUN_T0" ]; then
      echo "  [FAIL] $STAMP was written at $(date -u -d "@$mt" +%FT%TZ), AFTER this run started"
      echo "         at $(date -u -d "@$_RUN_T0" +%FT%TZ) — another writer stamped while we ran."
      echo "         Refusing to overwrite a stamp newer than this run's measurement."
      echo "TR12_STAMP_REFUSED=NEWER-STAMP-PRESENT"; return 1
    fi
  fi
  echo "  [ok] stamp guard: every fingerprinted input is byte-identical to the battery's view"
  return 0
}

# ---- THE GOLDEN MANIFEST MUST DESCRIBE THE GOLDENS ---------------------------------------------
# 🔴 UNTIL 2026-09-06 _MANIFEST.txt WAS WRITTEN BY THE BATTERY AND READ BY NOTHING.
# tr12_repro.sh --regen emits it; no gate, script or test ever compared it to the files it names.
# So it rotted silently: commit accc1ac7 changed c_consumer.txt without re-stamping, and the
# manifest carried a wrong hash for that golden through two further commits. Nobody noticed,
# because noticing required a check that did not exist.
#
# The fingerprint above does NOT cover this. It hashes every file under scripts/tr12_expected,
# _MANIFEST.txt included, so it detects that the tree CHANGED -- it cannot detect that the tree is
# internally INCONSISTENT. A manifest nothing verifies is decoration.
#
# Both directions are checked. A listed file that is missing or mis-hashed is the obvious failure;
# a golden present but UNLISTED is the one that matters more, because that is how a new expected
# block gets committed without ever entering the manifest.
manifest_check(){
  local md=scripts/tr12_expected/n9 mf=scripts/tr12_expected/n9/_MANIFEST.txt
  [ -r "$mf" ] || { echo "  [FAIL] $mf missing — the golden manifest cannot be verified"; return 1; }
  local rows=0 bad=0 h f a
  local listed; listed=$(mktemp)
  while read -r h f; do
    case "$h" in ''|'#'*) continue;; esac
    case "$h" in *[!0-9a-f]*|"") continue;; esac
    [ ${#h} -eq 64 ] || continue
    rows=$((rows+1)); printf '%s\n' "$f" >> "$listed"
    if [ ! -f "$md/$f" ]; then echo "  [FAIL] manifest lists $f, which is not present"; bad=$((bad+1)); continue; fi
    a=$(sha256sum "$md/$f" | cut -d' ' -f1)
    [ "$a" = "$h" ] || { echo "  [FAIL] $f: manifest says ${h:0:16}…, file hashes to ${a:0:16}…"; bad=$((bad+1)); }
  done < "$mf"
  if [ "$rows" -eq 0 ]; then
    echo "  [FAIL] $mf parsed to ZERO rows — an empty manifest verifies vacuously"; rm -f "$listed"; return 1
  fi
  # the mirror: every golden must be listed. _-prefixed files are the manifest and the skip pin.
  local unlisted=0 g
  for g in "$md"/*; do
    g=$(basename "$g"); case "$g" in _*) continue;; esac
    grep -qxF "$g" "$listed" || { echo "  [FAIL] golden $g exists but is NOT in _MANIFEST.txt"; unlisted=$((unlisted+1)); }
  done
  rm -f "$listed"
  if [ "$bad" -eq 0 ] && [ "$unlisted" -eq 0 ]; then
    echo "  [ok] golden manifest describes all $rows golden(s), and every golden is listed"
    return 0
  fi
  echo "  [FAIL] golden manifest: $bad mis-hashed/absent, $unlisted unlisted"
  echo "         Re-stamp with: ./scripts/tr12_repro.sh --n9 --regen --solve <solve> --out <dir>"
  return 1
}
if ! manifest_check; then echo "TR12_REPRO_GATE=FAIL"; exit 1; fi

# 🔴 INVOKE IT. A coverage check nobody calls is the defect this gate is named after.
fingerprint_coverage_check || { echo "TR12_REPRO_GATE=ERROR"; exit 2; }
FP=$(fingerprint); _fprc=$?; [ "$_fprc" -eq 0 ] && [[ "$FP" =~ ^[0-9a-f]{64}$ ]] || { echo "  [ERROR] the fingerprint could not be computed (rc $_fprc, got '$FP'), so nothing can be compared or stamped (F05-008#10)"; echo "TR12_REPRO_GATE=ERROR"; exit 2; }
# 🔴 Q-546: the battery's VIEW of the tree, recorded at the same instant as $FP, so the stamp
# written minutes from now can be refused if the bytes moved underneath it. Per-file, so the
# refusal can name the file. $_RUN_T0 is this run's start, for the newer-stamp check.
_RUN_T0=$(date +%s)
SRC_PRE=$(mktemp) || { echo "  [ERROR] could not create the pre-battery manifest"; echo "TR12_REPRO_GATE=ERROR"; exit 2; }
EXP_PRE=$(mktemp) || { rm -f "$SRC_PRE"; echo "  [ERROR] could not create the pre-battery manifest"; echo "TR12_REPRO_GATE=ERROR"; exit 2; }
trap 'rm -f "$SRC_PRE" "$EXP_PRE"' EXIT
source_manifest   > "$SRC_PRE"
expected_manifest > "$EXP_PRE"

# 🔴 THE PINNED SKIP SET (2026-09-05 fail-open class sweep, S-06). tr12_repro.sh emits
# TR12_REPRO=PASS whenever no executed row FAILED — rows that SKIP or report PENDING do not
# count against it, and it says so beside the token (TR12_REPRO_COMPLETE=NO). Several skips are
# keyed on capability discovery: `PENDING:--kc-profile — this binary does not accept it`,
# `SKIP:no-profile-tsv` (three rows ride Q3's TSV), `SKIP:python3-unavailable`. So a regression that
# DROPS a flag from solve.c, or a Q3 leg that silently stops writing its TSV, turns rows that used
# to run into skips — and this gate, which until today grepped only TR12_REPRO=PASS, still said
# TR12_REPRO_GATE=PASS. The battery's contract is fine (it reports completeness); the CONSUMER
# has to hold it to the set of skips it was stamped with. Mechanism: --stamp records every
# `TR12_<ROW>=SKIP:…|PENDING:…` line into $SKIPPIN; a run FAILS on any skip not in the pin (a row
# that used to run now skips) AND on any pinned skip that vanished (a row now runs — progress, but
# the pin must move with it, same discipline as the fingerprint stamp). No pin file = FAIL: an
# unpinned skip set is exactly the state this leg exists to refuse.
#   SEED (2026-09-05): $SKIPPIN was seeded from the 2026-09-04 evidence run (roae-private
#   evidence_q257_2026_09_04/VERDICTS.txt, 57 rows / 12 skips, same --n9 mode) because the box
#   refused the battery during the sweep. The next `--stamp` on a quiet box confirms or corrects
#   it; if the seed is wrong the gate fails LOUDLY with the diff, which is the safe side.
#   `--selftest-skip-pin` exercises the comparison on synthetic files, no battery needed.
SKIPPIN=scripts/tr12_expected/n9/_EXPECTED_SKIPS.txt   # Q-983 (Codex Q964-D08#3): below, a <TOKEN>_REASON line is dropped by its KEY, not by `_REASON=` anywhere (that hid TR12_D=SKIP:failed_REASON=missing)
observed_skips(){ # $1 = VERDICTS.txt -> sorted TOKEN=VALUE lines, one per skipped/pending row   FV2-G3b (CX-36G-A; Codex F05-008#12; FV2 D1300): a read error (grep rc > 1) is rc 2 here, not an empty set
  local _o _r; _o=$(grep -E '^TR12_[A-Z0-9_]+=(SKIP|PENDING)[:A-Za-z0-9_.-]*$' "$1"); _r=$?; [ "$_r" -le 1 ] || return 2; printf '%s\n' "$_o" | grep -vE '^TR12_[A-Z0-9_]*_REASON=|^$' | LC_ALL=C sort -u; local _ps=("${PIPESTATUS[@]}"); [ "${_ps[1]}" -le 1 ] && [ "${_ps[2]}" -eq 0 ]
}; malformed_skips(){ local _a _b _r; _a=$(grep -E '^[[:space:]]*TR12_[^=]*=[[:space:]]*(SKIP|PENDING)' "$1"); _r=$?; [ "$_r" -le 1 ] || return 2; _b=$(grep -vE '^[[:space:]]*(#|$)' "$2"); _r=$?; [ "$_r" -le 1 ] || return 2; _a=$(printf '%s\n' "$_a" | grep -vE '^[[:space:]]*TR12_[A-Z0-9_]*_REASON='); _r=$?; [ "$_r" -le 1 ] || return 2; { printf '%s\n' "$_a"; printf '%s\n' "$_b"; } | grep -v '^$' | grep -vxE 'TR12_[A-Z0-9_]+=(SKIP|PENDING)[:A-Za-z0-9_.-]*' | sort -u; local _ps=("${PIPESTATUS[@]}"); [ "${_ps[1]}" -le 1 ] && [ "${_ps[2]}" -le 1 ] && [ "${_ps[3]}" -eq 0 ]; }  # Q-969 (A13#8): observed_skips reads only WELL-FORMED values, so `TR12_X=SKIP:failed check` was invisible and the set still matched; $1 VERDICTS + $2 pin -> every skip/pending-shaped line that is NOT well-formed (one line, so no cited line below moves)
skip_pin_compare(){ # $1 = VERDICTS.txt  $2 = pin file ; prints findings; rc 0 same / 1 differs / 2 cannot
  local v="$1" pin="$2" obs exp new gone
  [ -r "$v" ]   || { echo "  [FAIL] skip pin: VERDICTS file unreadable: $v"; return 2; }
  [ -r "$pin" ] || { echo "  [FAIL] skip pin: no pinned skip set at $pin — run scripts/tr12_repro_gate.sh --stamp on a quiet box; an UNPINNED skip set cannot be certified"; return 2; }
  obs=$(observed_skips "$v") || { echo "  [FAIL] skip pin: could not read $v (grep error) -- an unread file is not an empty skip set"; return 2; }; exp=$(grep -vE '^[[:space:]]*(#|$)' "$pin"); [ "$?" -le 1 ] && exp=$(printf '%s\n' "$exp" | LC_ALL=C sort -u) || { echo "  [FAIL] skip pin: could not read $pin (grep or sort error) -- a part-read pin is not the pinned set (Q-1156 U2-7)"; return 2; }
  [ -n "$exp" ] || { echo "  [FAIL] skip pin: $pin has zero rows — an empty pin certifies nothing; re-stamp"; return 2; }; local mal; mal=$(malformed_skips "$v" "$pin") || { echo "  [FAIL] skip pin: could not scan $v / $pin for malformed lines (grep error)"; return 2; }; [ -z "$mal" ] || { echo "  [FAIL] skip pin: malformed skip/pending line(s), not TR12_<ROW>=SKIP|PENDING:<code>:"; printf '%s\n' "$mal" | sed 's/^/           /'; return 1; }
  new=$(LC_ALL=C comm -23 <(printf '%s\n' "$obs") <(printf '%s\n' "$exp")) || { echo "  [FAIL] skip pin: comm could not compare the skip sets -- Q-963 (an empty diff is not a match)"; return 2; }  # Q-1542 (CX-37Q-P): sort and comm both in byte order (LC_ALL=C); a byte-comparing comm refused a locale-sorted file
  gone=$(LC_ALL=C comm -13 <(printf '%s\n' "$obs") <(printf '%s\n' "$exp")) || { echo "  [FAIL] skip pin: comm could not compare the skip sets -- Q-963"; return 2; }
  if [ -z "$new" ] && [ -z "$gone" ]; then
    echo "  [ok] skip set matches the pin ($(printf '%s\n' "$exp" | grep -c .) pinned skip/pending rows)"; return 0
  fi
  [ -n "$new" ]  && { echo "  [FAIL] rows that used to RUN now SKIP (a capability or input silently went away):"; printf '%s\n' "$new"  | sed 's/^/           /'; }
  [ -n "$gone" ] && { echo "  [FAIL] pinned skips that no longer occur (rows now run — re-stamp so the pin moves with them):"; printf '%s\n' "$gone" | sed 's/^/           /'; }
  return 1
}
if [ "$MODE" = "--selftest-skip-pin" ]; then
  T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; f=0
  printf 'TR12_A=PASS\nTR12_B=SKIP:doc-only\nTR12_C=PENDING:--kc-x\nTR12_C_REASON=PENDING:--kc-x long text\nTR12_REPRO=PASS\n' > "$T/v"
  printf '# pin\nTR12_B=SKIP:doc-only\nTR12_C=PENDING:--kc-x\n' > "$T/pin"
  skip_pin_compare "$T/v" "$T/pin" >/dev/null; r=$?; [ "$r" -eq 0 ] && echo "  [ok] identical set -> 0" || { echo "  [FAIL] identical set -> $r"; f=1; }
  printf 'TR12_A=SKIP:no-profile-tsv\nTR12_B=SKIP:doc-only\nTR12_C=PENDING:--kc-x\nTR12_REPRO=PASS\n' > "$T/v2"
  o=$(skip_pin_compare "$T/v2" "$T/pin"); r=$?; [ "$r" -eq 1 ] && grep -q 'TR12_A=SKIP:no-profile-tsv' <<<"$o" && echo "  [ok] a NEW skip -> 1, named" || { echo "  [FAIL] new skip -> $r"; f=1; }
  printf 'TR12_A=PASS\nTR12_B=SKIP:doc-only\nTR12_C=PASS\nTR12_REPRO=PASS\n' > "$T/v3"
  o=$(skip_pin_compare "$T/v3" "$T/pin"); r=$?; [ "$r" -eq 1 ] && grep -q 'TR12_C=PENDING:--kc-x' <<<"$o" && echo "  [ok] a VANISHED skip -> 1, named" || { echo "  [FAIL] vanished skip -> $r"; f=1; }
  skip_pin_compare "$T/v" "$T/nopin" >/dev/null; r=$?; [ "$r" -eq 2 ] && echo "  [ok] missing pin -> 2" || { echo "  [FAIL] missing pin -> $r"; f=1; }
  : > "$T/empty"; skip_pin_compare "$T/v" "$T/empty" >/dev/null; r=$?; [ "$r" -eq 2 ] && echo "  [ok] empty pin -> 2" || { echo "  [FAIL] empty pin -> $r"; f=1; }
  skip_pin_compare "$T/absent" "$T/pin" >/dev/null; r=$?; [ "$r" -eq 2 ] && echo "  [ok] missing VERDICTS -> 2" || { echo "  [FAIL] missing VERDICTS -> $r"; f=1; }; { cat "$T/v"; printf 'TR12_D=SKIP:failed check\n'; } > "$T/v4"; o=$(skip_pin_compare "$T/v4" "$T/pin"); r=$?; [ "$r" -eq 1 ] && grep -q 'TR12_D=SKIP:failed check' <<<"$o" && echo "  [ok] a MALFORMED skip -> 1, named (Q-969)" || { echo "  [FAIL] malformed skip -> $r"; f=1; }
  n=$(grep -cvE '^[[:space:]]*(#|$)' "$SKIPPIN" 2>/dev/null); [ "${n:-0}" -ge 1 ] && echo "  [ok] live pin $SKIPPIN has $n rows" || { echo "  [FAIL] live pin unreadable or empty"; f=1; }
  [ "$f" -eq 0 ] && { echo "TR12_SKIP_PIN_SELFTEST=PASS"; exit 0; } || { echo "TR12_SKIP_PIN_SELFTEST=FAIL"; exit 1; }
fi

if [ "$MODE" = "--selftest-stamp-guard" ]; then
  # Q-546's comparator on synthetic manifests — no battery, no build, milliseconds. This proves the
  # COMPARISON; the WIRING is proven by running --stamp for real with an input edited mid-run
  # (roae-private scripts/q546_stamp_guard_redtest.sh), because a selftest of a pure function can
  # never show that the function is called.
  T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; f=0
  h(){ printf '%064d  %s\n' "$1" "$2"; }
  { h 1 solve.c; h 2 solve.py; h 3 scripts/tr12_expected/n9/_EXPECTED_SKIPS.txt; } > "$T/pre"
  cp "$T/pre" "$T/same"
  { h 1 solve.c; h 9 solve.py; h 3 scripts/tr12_expected/n9/_EXPECTED_SKIPS.txt; } > "$T/edited"
  { h 1 solve.c; h 2 solve.py; h 9 scripts/tr12_expected/n9/_EXPECTED_SKIPS.txt; } > "$T/pinmoved"
  { h 1 solve.c; h 2 solve.py; } > "$T/dropped"
  { h 1 solve.c; h 2 solve.py; h 3 scripts/tr12_expected/n9/_EXPECTED_SKIPS.txt; h 4 scripts/tr12_expected/n9/new_golden.txt; } > "$T/added"
  : > "$T/empty"
  manifest_diff "$T/pre" "$T/same" >/dev/null; r=$?
  [ "$r" -eq 0 ] && echo "  [ok] identical manifests -> 0" || { echo "  [FAIL] identical -> $r"; f=1; }
  o=$(manifest_diff "$T/pre" "$T/edited"); r=$?
  [ "$r" -eq 1 ] && grep -q 'solve.py' <<<"$o" && echo "  [ok] an EDITED input -> 1, named" || { echo "  [FAIL] edited input -> $r"; f=1; }
  o=$(manifest_diff "$T/pre" "$T/dropped"); r=$?
  [ "$r" -eq 1 ] && grep -q '_EXPECTED_SKIPS' <<<"$o" && echo "  [ok] a REMOVED input -> 1, named" || { echo "  [FAIL] removed input -> $r"; f=1; }
  o=$(manifest_diff "$T/pre" "$T/added"); r=$?
  [ "$r" -eq 1 ] && grep -q 'new_golden' <<<"$o" && echo "  [ok] an ADDED input -> 1, named" || { echo "  [FAIL] added input -> $r"; f=1; }
  # the allowance, in both directions: allowed for the pin, and NOT a blanket pass
  manifest_diff "$T/pre" "$T/pinmoved" scripts/tr12_expected/n9/_EXPECTED_SKIPS.txt >/dev/null; r=$?
  [ "$r" -eq 0 ] && echo "  [ok] the pin moving is ALLOWED (--stamp rewrites it) -> 0" || { echo "  [FAIL] allowed pin -> $r"; f=1; }
  o=$(manifest_diff "$T/pre" "$T/edited" scripts/tr12_expected/n9/_EXPECTED_SKIPS.txt); r=$?
  [ "$r" -eq 1 ] && grep -q 'solve.py' <<<"$o" && echo "  [ok] the allowance does NOT excuse solve.py -> 1" || { echo "  [FAIL] allowance over-broad -> $r"; f=1; }
  manifest_diff "$T/empty" "$T/pre" >/dev/null; r=$?
  [ "$r" -eq 2 ] && echo "  [ok] an EMPTY pre manifest -> 2 (never 0)" || { echo "  [FAIL] empty pre -> $r"; f=1; }
  manifest_diff "$T/pre" "$T/empty" >/dev/null; r=$?
  [ "$r" -eq 2 ] && echo "  [ok] an EMPTY post manifest -> 2 (never 0)" || { echo "  [FAIL] empty post -> $r"; f=1; }
  manifest_diff "$T/absent" "$T/pre" >/dev/null; r=$?
  [ "$r" -eq 2 ] && echo "  [ok] a MISSING manifest -> 2" || { echo "  [FAIL] missing manifest -> $r"; f=1; }
  # the live producers must themselves be non-empty, or the guard measures nothing in production
  n=$(source_manifest | grep -c .);   [ "${n:-0}" -ge 5 ] && echo "  [ok] live source_manifest has $n rows"   || { echo "  [FAIL] live source_manifest has ${n:-0} rows"; f=1; }
  n=$(expected_manifest | grep -c .); [ "${n:-0}" -ge 1 ] && echo "  [ok] live expected_manifest has $n rows" || { echo "  [FAIL] live expected_manifest has ${n:-0} rows"; f=1; }
  [ "$f" -eq 0 ] && { echo "TR12_STAMP_GUARD_SELFTEST=PASS"; exit 0; } || { echo "TR12_STAMP_GUARD_SELFTEST=FAIL"; exit 1; }
fi

if [ "$MODE" = "--check" ]; then
  # Q-956: name the tree this check measured (HEAD's tree when tracked content equals HEAD, else
  # DIRTY, NONE outside a git work tree), so prepush_verdict_record.sh can bind this log to its record.
  _ct=$(git rev-parse -q --verify 'HEAD^{tree}' 2>/dev/null) || _ct=NONE
  [ "$_ct" = NONE ] || { git diff --quiet HEAD -- 2>/dev/null && git diff --cached --quiet HEAD -- 2>/dev/null; } || _ct=DIRTY
  echo "TR12_REPRO_GATE_TREE=$_ct"
  if [ ! -f "$STAMP" ]; then
    echo "  no stamp exists yet — run scripts/tr12_repro_gate.sh --stamp"
    echo "TR12_REPRO_GATE_CURRENT=UNKNOWN"; exit 1
  fi
  WANT=$(awk -F= '/^fingerprint=/{print $2}' "$STAMP"); [[ "$WANT" =~ ^[0-9a-f]{64}$ ]] || { echo "  the stamp carries no well-formed fingerprint= line (got '$WANT') -- re-stamp (F05-008#10)"; echo "TR12_REPRO_GATE_CURRENT=UNKNOWN"; exit 1; }
  if [ "$FP" = "$WANT" ]; then
    echo "TR12_REPRO_GATE_CURRENT=YES"; exit 0
  fi
  echo "  one of the $(fingerprint_files | wc -l | tr -d ' ') DERIVED inputs, this gate, or an"
  echo "  expected block changed since the last recorded PASS"
  echo "TR12_REPRO_GATE_CURRENT=NO"
  exit 1
fi

# ---- extract the PUBLISHED build line, do not invent one -------------------------------------
BUILD=$(grep -m1 -E '^gcc .*solve\.c' documentation/VERIFY.md)
if [ -z "$BUILD" ]; then
  echo "  [FAIL] no 'gcc ... solve.c' line found in documentation/VERIFY.md — the published build line is the input to this gate"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi
WORK=$(mktemp -d); trap 'rm -rf "$WORK"; rm -f "$SRC_PRE" "$EXP_PRE"' EXIT
printf '  build line (from documentation/VERIFY.md): %s\n' "$BUILD"
# run it verbatim, only redirecting the output binary into the scratch dir
if ! ( eval "${BUILD/-o solve/-o $WORK/solve}" ) >"$WORK/build.log" 2>&1; then
  # Show the ERRORS, not the first ten lines. A link failure (-lm dropped) lands at the END of
  # the log behind pages of warnings, and the first negative-control run printed warnings only.
  echo "  [FAIL] the PUBLISHED build line does not build:"
  grep -m10 -E 'error:|undefined reference|collect2|ld returned' "$WORK/build.log" \
    || tail -10 "$WORK/build.log"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi
echo "  [ok] published build line builds"
tr12_pf_take(){ return 1; }; tr12_pf_take_battery(){ return 1; }; [ ! -f scripts/lib_tr12_prefetch.sh ] || { . scripts/lib_tr12_prefetch.sh && tr12_pf_launch_all; }; require_child(){ local tok=$1 want=$2 out orc n; shift 2; if tr12_pf_take "$@"; then out=$TR12_PF_OUT; orc=$TR12_PF_RC; else out=$("$@" 2>&1); orc=$?; fi; printf '%s\n' "$out"; n=$(grep -c "^$tok=" <<<"$out"); [ "$orc" -eq 0 ] && [ "$n" = 1 ] && grep -qx "$tok=$want" <<<"$out" && return 0; echo "  [verdict] $tok: rc $orc, $n $tok= line(s) -- not a clean $tok=$want"; return 1; }   # FV2-G3b (CX-36G-A; Codex F05-017#15; FV2 D1302): each prerequisite leg below was accepted on its exit status alone, so an emptied child (`: > scripts/a5_orbit_membership_gate.sh`), or one printing its FAIL token at rc 0, passed. Now rc 0 AND exactly one TOKEN= line AND it is TOKEN=<want>, verdict_ok()'s rule; the child's output is replayed so "(see message above)" still points at it. SPEEDGEN (2026-12-24): the legs below are started at once by scripts/lib_tr12_prefetch.sh (TR12_JOBS at a time; TR12_JOBS=1 runs each in place as before), and require_child/verdict_ok/the battery/the two post-battery legs take the result of exactly their own command line, else run it here; read in this order, so the output and the first failing leg are the same
# D5-01 leg (2026-09-05). THIS GATE ONLY EVER RUNS --n9, so it can never exercise the full-31 path
# on its own -- and the full-31 path is precisely where a2_q1c was guaranteed to FAIL after burning
# 3-5 h. Wiring the skip guard's own red/green gate in here is the only way an n=9 pre-push check
# protects a full-31 run. Fails the whole gate: a broken or moved guard means the next full-31
# battery is a scheduled 3-5 h failure.
if ! require_child D5_01_Q1C_SKIP_GATE PASS bash ./scripts/d5_01_q1c_skip_gate.sh; then
  echo "  [FAIL] the a2_q1c full-31 skip guard is broken or has moved (see message above)"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi

# N3 leg (2026-09-10). Same reasoning one level down. D5-01 pins the CONTRACT between the interval
# measurement and the spend; this pins the MEASUREMENT -- that q1c_interval_measure and
# q10a_kwrank_measure can say EMPTY, can refuse to say EMPTY, and can say ERROR. An n=9 battery
# only ever exercises the "refuse" direction, because at n=9 the anchor is not the O3-least object;
# the EMPTY direction it will take at n=31 would otherwise be published untested. Fails the whole
# gate: a null that cannot fail is an assertion wearing a token's clothes, which is the exact
# defect these two rows were built to remove.
if ! require_child N3_MEASURED_NULLS_GATE PASS bash ./scripts/n3_measured_nulls_gate.sh; then
  echo "  [FAIL] the Q1c / Q10a measured-null producers can no longer fail, or have moved (see message above)"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi

# MQ1A-3 leg (2026-09-05). Same reasoning: the a2_q3_reader row is exact at n=9 (N < 2^53) and was
# a 53-bit comparison at full-31, so an n=9 battery can never see that defect. The reader's own
# full-31-magnitude red/green gate runs here instead (0.2 s). Fails the whole gate.
if ! require_child Q3_READER_EXACT_GATE PASS bash ./scripts/q3_reader_exactness_gate.sh; then
  echo "  [FAIL] the a2_q3_reader exact-identity row can no longer fail at full-31 magnitude (see message above)"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi

# Q-422 (Codex MQ1 §2c / MQ1A finding 2): the consumer's derived columns -- the ones V1 plots --
# must be gated by the brute-force recount and shown able to fail. Reuses the binary built above.
if ! require_child Q422_RATIO_COLUMNS_GATE PASS env Q422_SOLVE="$WORK/solve" bash ./scripts/q422_ratio_columns_gate.sh; then
  echo "  [FAIL] scripts/q422_ratio_columns_gate.sh did not PASS: the derived-ratio columns are no longer gated by the recount, or a mutant survived (see message above)"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi

# Q-314 item 1: 48-divisibility of N_total and every layer flow, RE-DERIVED rather than read from
# the mod24_ok column, plus the fault that isolates it from the mod-24 gate. Wired here on the day
# it was written -- an unwired gate is a gate that never runs, which is the same defect it exists
# to catch (cf. bcf2a9bc, which wired a gate that had zero invokers).
if ! require_child Q314_MOD48 PASS env Q314_SOLVE="$WORK/solve" bash ./scripts/q314_mod48_gate.sh; then
  echo "  [FAIL] scripts/q314_mod48_gate.sh did not PASS: 48-divisibility is no longer gated, or the"
  echo "         q10-mod48 fault no longer isolates it from the mod-24 gate"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi

# Q-326 items (3)/(4)/(5): three ways the --kc-* surface answered a DIFFERENT question than the
# one asked and said nothing about it. `--kc-count DIR --kc-c3-max 387` returned the SUPERSPACE
# count at rc=0; T = 2^32 truncated to int 0 and enumerated 0 walks instead of 26112; and
# kc_parse_walk never checked the pairs form a permutation -- MEASURED, 11 of 28 duplicate-pair
# vectors got back a POSITIVE multiplicity and a repr line under a #provenance trailer stamping
# the ratified convention. Baseline reuses this gate's binary; the 4 mutants are rebuilt inside,
# because a handed-in binary cannot carry a mutation. ~2m50s.
if ! require_child Q326_QUERY_SURFACE PASS env Q326_QS_SOLVE="$WORK/solve" bash ./scripts/q326_kc_query_surface_gate.sh; then
  echo "  [FAIL] scripts/q326_kc_query_surface_gate.sh did not PASS: the --kc-* query surface no"
  echo "         longer refuses options it cannot honour, or a walk that is not a permutation"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi

# RCQ01 F3 / KC04 #3 (2026-09-02, re-found 2026-09-09). Every KC artifact writer announced success
# on /dev/full: "atlas written", KC_SCAN=OK, rc 0, nothing on disk. One writer was fixed on
# 2026-09-04 and the other six were left. This gate is red on the pre-fix engine with exactly those
# six named and the merge [ok] -- it reproduces the partial fix as a visible pattern -- and green on
# the fixed one. ~40s including its own n=9 build.
if ! require_child KC_WRITER_DEVFULL_GATE PASS env SOLVE="$WORK/solve" bash ./scripts/kc_writer_devfull_gate.sh; then
  echo "  [FAIL] scripts/kc_writer_devfull_gate.sh did not PASS: a KC writer reports success for an"
  echo "         artifact it could not write, or a writer that should work no longer does."
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi

# A-5 orbit membership (Q-421 / Codex MQ1 s2b). MEASURED UNWIRED 2026-09-09: nothing invoked this
# gate, so the ONLY coverage of atlas_orbit_columns / atlas_orbit_membership -- which have 0
# references in tests.py and run only at n == 31 -- never executed. A5 is therefore a path whose
# first real run would have followed a 7-33 day scan, with a safety net nobody switched on.
if ! require_child A5_ORBIT_MEMBERSHIP OK bash ./scripts/a5_orbit_membership_gate.sh; then
  echo "  [FAIL] scripts/a5_orbit_membership_gate.sh did not PASS: the A-5 orbit field no longer"
  echo "         detects a swap between two orbits of the same size, which atlas_orbit_columns"
  echo "         alone is blind to."
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi

# Q-433 sibling: the XA-c/d pricing path refused without a W0-D mapping certificate, but the
# refusal only tested that a PATH STRING was supplied -- the file was never opened, so
# `--xa-node-mapping-cert /nope.json` unblocked a scientific verdict. Pure-python gate, <1s.
if ! require_child Q433_XA_CERT PASS bash ./scripts/q433_xa_cert_gate.sh; then
  echo "  [FAIL] scripts/q433_xa_cert_gate.sh did not PASS: the XA node-mapping certificate is"
  echo "         no longer validated, or a mutant that accepts any path survived"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi

# R12b #8 / Q-286 (wired 2026-09-08). MEASURED INERT: `grep -rn tr8_merge_pool_integrity` over the
# whole public repo returned the gate file and nothing else, so the two defects it certifies —
# `solve.py --tr8-dof-merge` accepting a shard id outside the header's declared range, and merging
# against a bank.json whose recomputed digest no longer matches admitted_bank_sha256 — were guarded
# by an instrument that had never run outside the session that wrote it. An unrun instrument is not
# coverage. Same class and same remedy as the a2/xa sibling sweep below.
# Blocking, like every other leg here: it is GREEN today (measured 3.0 s on the orchestrator), so
# wiring it blocks nothing that exists, and both defects are silent-corruption of a published
# statistic. Pure python, no ladder data, no binary — it does NOT use "$WORK/solve".
if ! require_child TR8_MERGE_POOL_INTEGRITY PASS bash ./scripts/tr8_merge_pool_integrity_gate.sh; then
  echo "  [FAIL] scripts/tr8_merge_pool_integrity_gate.sh did not PASS: --tr8-dof-merge no longer"
  echo "         refuses an undeclared extra shard, or a bank.json mutated since the shards were"
  echo "         drawn, or the three-way control stopped merging cleanly (see message above)"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi

# Q-326 item (1): `--kc-unrank --kc-record` printed the class representative unconditionally, but
# kc_class_repr leaves `repr` UNWRITTEN on every m == 0 exit -- so the record line was uninitialised
# stack, indexing partner[64] with bytes up to 255, shipped under rc = 0 with a #provenance trailer
# stamping it conformant. Reachable at n=9 in under a second via `--kc-c3-max 0`. Wired the day it
# was written; the mutants are rebuilt here because a handed-in binary cannot carry a mutation.
if ! require_child Q326_UNRANK_M0 PASS env Q326_SOLVE="$WORK/solve" bash ./scripts/q326_kc_unrank_m0_gate.sh; then
  echo "  [FAIL] scripts/q326_kc_unrank_m0_gate.sh did not PASS: the m == 0 guard on the unrank"
  echo "         record path is gone, or a mutant that still prints uninitialised repr survived"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi

# D5-02 / D5-03 / D5-04 / D5-08 legs (2026-09-05, roae-private D5_QUERY_PROGRAM_REVIEW_2026_09_04.md).
# Four rows would have emitted PASS at full-31 for a computation other than the one their prose
# names: a1_q8_chi2 (an n=13 self-test in place of the gallery chi-square), a0_ls_w0 (a C2|C1 / C3|C1
# Monte-Carlo in place of TR-8's exact pair-only null), TR12_Q7 (PASS with the SAT-witness leg
# uncommanded) and the c_q6 / c_q10a shell legs (the pre-Q-394 spec). Each fix carries its own
# red/green gate with mutants and a closure check; each is wired here so the n=9 pre-push run
# protects the full-31 run. Any one of them failing fails the whole gate.
# 🔴 LITERAL PATHS, NOT STEMS (RCQ02 F6, 2026-09-09). This loop used to name the four gates
# WITHOUT `.sh` and append it inside. derived_inputs() greps for `…\.(c|py|sh|md)` and so could not
# see them: d5_03 and d5_04 were EXECUTED on every pre-push run and were absent from the
# fingerprint, measured by mirror-mutation (append `exit 1` to either and the fingerprint is
# byte-identical). d5_02 and d5_08 were hashed only by accident, because they happen to be named
# with `.sh` somewhere else in the tree. Writing the path the way the file is actually spelled
# costs nothing and removes a class of invisibility that depends on coincidence.
# CX-93 (2026-09-25): d5_04 now EXECUTES the extracted witness row against a real binary; it takes
# this gate's already-built one via Q7WIT_SOLVE rather than compiling solve.c a second time.
for leg in scripts/d5_02_q8_chi2_gallery_gate.sh scripts/d5_03_ls_w0_exact_gate.sh \
           scripts/d5_04_q7_witnesses_gate.sh scripts/d5_08_q6_q10a_shell_gate.sh; do _tok=$(basename "$leg" .sh); _tok=${_tok^^}   # the leg's token: d5_02_q8_chi2_gallery_gate -> D5_02_Q8_CHI2_GALLERY_GATE
  if ! require_child "$_tok" PASS env Q7WIT_SOLVE="$WORK/solve" bash "./$leg"; then
    echo "  [FAIL] $leg did not PASS (see message above)"
    echo "TR12_REPRO_GATE=FAIL"; exit 1
  fi
done

# Sibling sweep (2026-09-05, MQ1A adjudication): the two other full-31-only verdict gates already in
# the tree were wired into NOTHING -- each could be run by hand and was run by nobody. Same class,
verdict_ok(){ local out orc; if tr12_pf_take bash "$2"; then out=$TR12_PF_OUT; orc=$TR12_PF_RC; else out=$(bash "$2" 2>&1); orc=$?; fi; [ "$orc" -eq 0 ] && [ "$(grep -c "^$1=" <<<"$out")" = 1 ] && grep -qx "$1=OK" <<<"$out" && return 0; echo "  [verdict] $1: rc $orc, $(grep -c "^$1=" <<<"$out") $1= line(s) -- not a clean OK"; return 1; }   # same remedy; 1.1 s and 0.3 s. Q-983 (batch 42; Codex gpt-6-astra, Q964-D08#4): rc 0 + ONE KEY= line + KEY=OK (Q-952); `bash … | grep -cx 'X=OK' >/dev/null` accepted an OK beside a FAIL or before a crash
if ! verdict_ok A2_SLOT_VERDICT ./scripts/a2_slot_verdict_gate.sh; then
  echo "  [FAIL] the A2 slot / verdict-exit gate (MQ1 §2a/§2d) did not report OK"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi
if ! verdict_ok XA_EXACT_VERDICT ./scripts/xa_exact_verdict_gate.sh; then
  echo "  [FAIL] the XA exact-verdict gate (MQ1 §4) did not report OK"
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi
if tr12_pf_take_battery; then _reprorc=$TR12_PF_RC; else   # SPEEDGEN: the battery may already have run (lib_tr12_prefetch.sh); if not, it runs here
./scripts/tr12_repro.sh --n9 --solve "$WORK/solve" --out "$WORK/out" >"$WORK/repro.log" 2>&1; _reprorc=$?
fi  # Non-zero is expected on FAIL. Q-952: but TR12_REPRO=PASS is believed only beside rc 0 and as the ONE
# TR12_REPRO= line of VERDICTS.txt; a battery that wrote PASS and was then killed, or wrote two
# verdicts, is ERROR -- never PASS, and never the plain FAIL below (which would say "does not reproduce").
_repron=$(grep -c '^TR12_REPRO=' "$WORK/out/VERDICTS.txt" 2>/dev/null); _repron=${_repron:-0}
if grep -qE '^TR12_REPRO=PASS' "$WORK/out/VERDICTS.txt" 2>/dev/null && { [ "$_reprorc" -ne 0 ] || [ "$_repron" != 1 ]; }; then
  echo "  [ERROR] the battery wrote a PASS verdict but exited $_reprorc with $_repron TR12_REPRO= line(s):"
  echo "          HARNESS_BROKEN -- nothing it wrote is believed."
  echo "TR12_REPRO_GATE=ERROR"; exit 2
fi
# A MINTED pass is refused BY NAME rather than falling through to the generic FAIL below, which
# would report "the committed tree does not reproduce its own published battery" — true, but it
# would hide WHY. This gate runs --n9, where all 56 expected blocks are committed and nothing can
# legitimately be minted, so `PASS:MINTED-<n>` here means the golden set was not found or not read
# and the battery graded itself against its own output (2026-09-13, with the mint-state change).
if grep -q '^TR12_REPRO=PASS:MINTED-' "$WORK/out/VERDICTS.txt" 2>/dev/null; then
  echo "  [FAIL] the n=9 battery MINTED expected blocks instead of diffing them:"
  grep -E '^TR12_REPRO=|^TR12_REPRO_GOLDEN_STATE=|^TR12_REPRO_MINTED' "$WORK/out/VERDICTS.txt" | sed 's/^/         /'
  echo "         scripts/tr12_expected/n9/ carries every block this run needed, so a minted row"
  echo "         means the golden set was not read — that is not a reproduction."
  echo "TR12_REPRO_GATE=FAIL"; exit 1
fi
# 🔴 Q-712 (2026-09-25). --stamp used to write the skip pin inline and unchecked: the header, then
# observed_skips. On a run with ZERO skips that is a header-only pin, and skip_pin_compare rejects a
# pin with zero rows (rc 2), so the next plain run FAILED against the pin its own --stamp had just
# written. The writer and the reader disagreed about one input. Now the writer refuses that input by
# name and writes nothing, TR12_STAMP_REFUSED=EMPTY-SKIP-SET beside FAIL, and every pin it does write
# is read back through skip_pin_compare against the same VERDICTS before it replaces $SKIPPIN, so a
# pin the compare would reject never reaches disk. A write that fails, or a pin that does not read
# back, is TR12_STAMP_REFUSED=ERROR-PIN-WRITE beside ERROR; the write used to be unchecked. Defined
# here, beside its one caller, rather than with skip_pin_compare above, so no line above moves.
skip_pin_write(){ # $1 = VERDICTS.txt  $2 = pin file ; rc 0 written / 1 refused (empty set) / 2 cannot
  local v="$1" pin="$2" obs tmp
  [ -r "$v" ] || { echo "  [FAIL] skip pin: VERDICTS file unreadable: $v"; return 2; }
  obs=$(observed_skips "$v") || { echo "  [FAIL] skip pin: could not read $v (grep error); no pin written"; return 2; }
  if [ -z "$obs" ]; then
    echo "  [FAIL] skip pin: this run skipped ZERO rows; a zero-row pin is one skip_pin_compare rejects,"
    echo "         so none is written and $pin is left as it was."
    return 1
  fi
  tmp=$(mktemp "${TMPDIR:-/tmp}/tr12_skippin.XXXXXX") || { echo "  [FAIL] skip pin: mktemp failed"; return 2; }
  if ! { echo "# Pinned skip/pending rows of the n=9 battery, recorded by scripts/tr12_repro_gate.sh --stamp."
         echo "# A run whose skip set differs from this list FAILS the gate (see the gate header). Re-stamp"
         echo "# in the SAME commit as any change that legitimately adds or removes a skip."
         printf '%s\n' "$obs"
       } > "$tmp"; then
    rm -f "$tmp"; echo "  [FAIL] skip pin: could not write the candidate pin"; return 2
  fi
  if ! skip_pin_compare "$v" "$tmp" >/dev/null; then
    rm -f "$tmp"; echo "  [FAIL] skip pin: the candidate pin does not read back as this run's skip set"; return 2
  fi
  if ! cat "$tmp" > "$pin"; then
    rm -f "$tmp"; echo "  [FAIL] skip pin: could not write $pin"; return 2
  fi
  rm -f "$tmp"
  echo "  [ok] pinned $(printf '%s\n' "$obs" | grep -c .) skip/pending rows into $pin"
}
# Q-1350 B1 (2026-12-22; Fable's third-party reproduction audit). matplotlib and numpy are not project
# dependencies, and the battery reports their absence as a named skip: TR12_VIZ=SKIP:matplotlib-absent,
# which the figure aggregates V1, V2, V4 and V5 inherit as SKIP:leg-TR12_VIZ. The pin records those five
# rows as run, so on the documented setup this gate ended FAIL ("rows that used to RUN now SKIP") although
# every executed row passed. They are now a named ENVIRONMENT skip with its own token,
# TR12_REPRO_GATE_ENV_SKIP=matplotlib-absent|NONE, on three conditions: the battery printed exactly those
# five lines; this gate's own probe finds that python3 cannot import matplotlib or numpy (a
# ModuleNotFoundError naming one of them; any other failure is not an absence, as in the battery's
# py_import_state); and the mode is not --stamp, which refuses (TR12_STAMP_REFUSED=ENV-SKIP), because a box
# that did not run the figure rows cannot record the skip set. Only those five exact lines leave the
# compared copy; every other skip is still held to the pin. The figure rows did not run, and the token says so.
ENV_SKIP_RE='TR12_VIZ=SKIP:matplotlib-absent|TR12_V[1245]=SKIP:leg-TR12_VIZ'
env_skip_filter(){ # $1 = VERDICTS.txt  $2 = filtered copy ; rc 0 applied (copy written) / 3 not an environment skip / 2 cannot
  local v="$1" out="$2" lines n o st
  [ -r "$v" ] || { echo "  [FAIL] environment skip: VERDICTS file unreadable: $v"; return 2; }
  lines=$(grep -xE "$ENV_SKIP_RE" "$v"); [ "$?" -le 1 ] || { echo "  [FAIL] environment skip: could not read $v"; return 2; }
  grep -qx 'TR12_VIZ=SKIP:matplotlib-absent' <<<"$lines" || return 3
  n=$(printf '%s\n' "$lines" | sort -u | grep -c .)
  if [ "$n" != 5 ] || [ "$(printf '%s\n' "$lines" | grep -c .)" != 5 ]; then
    echo "  [note] not an environment skip: TR12_VIZ skipped as matplotlib-absent, but the five figure lines are not exactly present ($n distinct)"; return 3
  fi
  if ! command -v python3 >/dev/null 2>&1; then st=ABSENT
  else
    o=$(PYTHONPATH="$PWD" python3 -c 'import importlib, sys
m = ["matplotlib", "numpy"]
try:
    [importlib.import_module(x) for x in m]
except ModuleNotFoundError as e:
    if (e.name or "") in m:
        print("PY_IMPORT=ABSENT"); sys.exit(0)
    raise
print("PY_IMPORT=PRESENT")' 2>/dev/null) && [ "$(grep -c '^PY_IMPORT=' <<<"$o")" = 1 ] && st=$(sed -n 's/^PY_IMPORT=//p' <<<"$o") || st=BROKEN
    case "$st" in PRESENT|ABSENT) ;; *) st=BROKEN ;; esac
  fi
  if [ "$st" != ABSENT ]; then
    echo "  [note] not an environment skip: the battery skipped TR12_VIZ as matplotlib-absent, but this gate's import probe reads $st"; return 3
  fi
  grep -vxE "$ENV_SKIP_RE" "$v" > "$out"; [ "$?" -le 1 ] || { echo "  [FAIL] environment skip: could not write $out"; return 2; }
  echo "  [ok] environment skip: python3 cannot import matplotlib or numpy (neither is a project dependency), so these"
  echo "       five figure rows did not run; they are left out of the skip-pin comparison, not passed:"
  printf '%s\n' "$lines" | sed 's/^/           /'
  return 0
}
ENV_SKIP=NONE; ENV_SKIP_VERD="$WORK/out/VERDICTS.txt"
if grep -qx 'TR12_REPRO=PASS' "$WORK/out/VERDICTS.txt" 2>/dev/null; then
  env_skip_filter "$WORK/out/VERDICTS.txt" "$WORK/out/VERDICTS_envskip.txt"; _esrc=$?
  if [ "$_esrc" -eq 0 ]; then ENV_SKIP=matplotlib-absent; ENV_SKIP_VERD="$WORK/out/VERDICTS_envskip.txt"
  elif [ "$_esrc" -ne 3 ]; then echo "TR12_REPRO_GATE=ERROR"; exit 2; fi
  echo "TR12_REPRO_GATE_ENV_SKIP=$ENV_SKIP"
  if [ "$ENV_SKIP" != NONE ] && [ "--stamp" = "$MODE" ]; then
    echo "  [FAIL] --stamp on a box without matplotlib or numpy: the figure rows did not run, so this run cannot record the skip set"
    echo "TR12_STAMP_REFUSED=ENV-SKIP"; echo "TR12_REPRO_GATE=FAIL"; exit 1
  fi
fi
if grep -qx 'TR12_REPRO=PASS' "$WORK/out/VERDICTS.txt" 2>/dev/null; then
  sed -n 's/^rows=/  /p' "$WORK/repro.log" | tail -1
  echo "  [ok] TR12_REPRO=PASS"
  grep -E '^TR12_REPRO_(ROWS|SKIPPED|COMPLETE)=' "$WORK/out/VERDICTS.txt" | sed 's/^/  /'
  if [ "$MODE" = "--stamp" ]; then
    skip_pin_write "$WORK/out/VERDICTS.txt" "$SKIPPIN"; _swrc=$?
    if [ "$_swrc" -eq 1 ]; then echo "TR12_STAMP_REFUSED=EMPTY-SKIP-SET"; echo "TR12_REPRO_GATE=FAIL"; exit 1; fi
    if [ "$_swrc" -ne 0 ]; then echo "TR12_STAMP_REFUSED=ERROR-PIN-WRITE"; echo "TR12_REPRO_GATE=ERROR"; exit 2; fi
  elif ! skip_pin_compare "$ENV_SKIP_VERD" "$SKIPPIN"; then   # Q-1350: the copy without the five environment-skip lines, when ENV_SKIP is not NONE
    echo "  [FAIL] the battery PASSED its executed rows, but its SKIP set is not the pinned one (above)"
    echo "TR12_REPRO_GATE=FAIL"; exit 1
  fi
  # F-5 round 5 condition 1b: the parse-matches-producer leg. Runs BEFORE the stamp is written,
  # so a tree whose n>=31-only parse does not match its engine cannot be stamped as reproducing.
  q7ranks_parse_leg; _q7rc=$?
  if [ "$_q7rc" -eq 1 ]; then echo "TR12_REPRO_GATE=FAIL"; exit 1; fi
  if [ "$_q7rc" -eq 2 ]; then echo "TR12_REPRO_GATE=ERROR"; exit 2; fi
  # Same placement and the same reason: a tree whose extremal rows can pass on an empty
  # enumeration must not be stamped as reproducing.
  q2_witness_leg; _q2rc=$?
  if [ "$_q2rc" -eq 1 ]; then echo "TR12_REPRO_GATE=FAIL"; exit 1; fi
  if [ "$_q2rc" -eq 2 ]; then echo "TR12_REPRO_GATE=ERROR"; exit 2; fi
  # Q-884 GAP-2 (2026-10-01): the golden set must reconcile with the battery's own row list -- no
  # orphan golden, no golden missing from (or extra to) _MANIFEST.txt, and no row without a golden
  # unless it is pinned NOT RUN. Static and cheap; same placement and reason as the two legs above.
  if [ -x ./scripts/tr12_golden_set_gate.sh ]; then
    _gs_out=$(bash ./scripts/tr12_golden_set_gate.sh 2>&1); _gsrc=$?; printf '%s\n' "$_gs_out" | sed 's/^/  /'
    # Q-952: PASS needs rc 0 AND exactly one TR12_GOLDEN_SET= line.
    if [ "$_gsrc" -ne 0 ] || [ "$(grep -c '^TR12_GOLDEN_SET=' <<<"$_gs_out")" != 1 ] \
       || ! grep -qx 'TR12_GOLDEN_SET=PASS' <<<"$_gs_out"; then
      echo "  [FAIL] TR12_GOLDEN_SET is not PASS -- the golden set does not match the battery's rows"
      echo "TR12_REPRO_GATE=FAIL"; exit 1; fi
  else
    echo "  [ERROR] scripts/tr12_golden_set_gate.sh is absent or not executable -- the golden-set"
    echo "          reconciliation is UNMEASURED. That is not the same as passing."
    echo "TR12_REPRO_GATE=ERROR"; exit 2
  fi

  if [ "$MODE" = "--stamp" ]; then
    # 🔴 Q-587. RECOMPUTE HERE. Do NOT reuse the capture from the top of this file.
    #
    # $SKIPPIN was rewritten above (the --stamp branch that pins the observed skip set), and
    # $SKIPPIN lives under scripts/tr12_expected -- which fingerprint() hashes. So the value
    # captured before the battery ran is stale the instant the pin's CONTENT moves, and --stamp
    # would certify a tree state that no longer exists: the stamp says "this tree reproduced"
    # while naming a different tree.
    #
    # MEASURED 2026-09-18. c099a02c shipped fingerprint=b221de43 written exactly this way. The
    # tree's true fingerprint was 7c926c3a -- computed deterministically, with all 42 inputs
    # tracked, none modified against HEAD -- so the published gate was RED at HEAD until e8571948
    # re-stamped it. The recorded workaround for this row was "run --stamp twice", which is what
    # the second run was actually doing: recomputing after the pin had settled.
    #
    # WHY IT SURVIVED SO LONG: it only bites when the pin's content actually CHANGES. A normal
    # --stamp rewrites $SKIPPIN byte-identically, the fingerprint is unaffected, and the stamp is
    # correct by luck. That intermittency is the whole reason this needs to be structural rather
    # than a habit.
    #
    # The capture at the top of the file STAYS: --check compares against it and exits before ever
    # reaching this branch, so recomputing here fixes --stamp without touching --check semantics.
    # This is also the last possible point -- it covers anything q7ranks_parse_leg or
    # q2_witness_leg may have written under scripts/tr12_expected above. $STAMP itself is excluded
    # from fingerprint(), so writing it below cannot invalidate the value being written.
    # 🔴 Q-546. COMPARE BEFORE WRITING. The recompute below answers "what does the tree hash to
    # now"; it cannot answer "is this the tree the battery ran against", and those differ exactly
    # when someone edits a fingerprinted input while the gate is running. Placed BEFORE the
    # recompute so that the refusal costs nothing and no value is computed for a tree we are about
    # to refuse. Fails closed: rc 1 FAIL, rc 2 ERROR, and no stamp is written on either.
    stamp_guard; _sgrc=$?
    if [ "$_sgrc" -eq 1 ]; then echo "TR12_REPRO_GATE=FAIL"; exit 1; fi
    if [ "$_sgrc" -eq 2 ]; then echo "TR12_REPRO_GATE=ERROR"; exit 2; fi
    FP=$(fingerprint) && [[ "$FP" =~ ^[0-9a-f]{64}$ ]] || { echo "  [ERROR] --stamp: the fingerprint could not be computed (got '$FP'), so NOTHING was stamped -- Q-963"; echo "TR12_REPRO_GATE=ERROR"; exit 2; }
    { echo "# Recorded by scripts/tr12_repro_gate.sh --stamp. Proves the committed tree REPRODUCED,"
      echo "# not merely that it was committed. Re-stamp in the SAME commit as any solve.c,"
      echo "# tr12_repro.sh or expected-block change, or --check will correctly report NO."
      echo "fingerprint=$FP"
    } > "$STAMP" || { echo "  [ERROR] --stamp: could not write $STAMP, so NOTHING was stamped -- Q-963 (Codex Q835 A13#10)"; echo "TR12_REPRO_GATE=ERROR"; exit 2; }
    echo "  [ok] stamped $STAMP"
  fi
  echo "TR12_REPRO_GATE=PASS"; exit 0
fi
echo "  [FAIL] the committed tree does not reproduce its own published battery:"
grep -E '^TR12_[A-Z0-9_]*=FAIL' "$WORK/out/VERDICTS.txt" 2>/dev/null | head -15
sed -n 's/^rows=/  /p' "$WORK/repro.log" | tail -1
echo "TR12_REPRO_GATE=FAIL"; exit 1
# Q-1183 (GDELTA-1123 #3, Codex gpt-6-astra), on the writer-lock comment near the top: until 2026-11-23 it said a
# second --stamp "refuses at once rather than queueing". Since 2a502730 (Q-1032) the MODE line first takes the
# heavy-gate lock, and that one BLOCKS. A second --stamp started while the first holds it therefore QUEUES there
# and, once the first has finished, finds the writer lock free and runs; it refuses at once when it does not
# wait on that lock: it skips it (ROAE_HEAVY_LOCK_HELD set, flock missing, or the lock file unopenable), or its
# ROAE_HEAVY_LOCK or HOME names another lock file. Either way two writers
# never race on the stamp. This note sits at the foot so that no line-anchored citation of this file moves.
