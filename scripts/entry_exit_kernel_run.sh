#!/usr/bin/env bash
# entry_exit_kernel_run.sh — the OPT-IN Lean kernel check of lean/RungEntryExit.lean.optin: the number of valid
# orderings of a list of reversal pairs cannot tell whether a boundary distance is read to the entry or to the
# exit of the next pair (proved for every size and budget), and the two rules differ at rung 9 with budget
# (2,3,2,1,1): 200,064 against 191,616. It is not part of reports/certificates/verify_all.sh: the file imports
# lean/RungAnchors.lean, and that script checks each module alone.
#
#   usage: bash scripts/entry_exit_kernel_run.sh [workdir]      (run from the repository root)
#
# The last line is the verdict line. It starts with the token and carries fields after it (match the prefix):
#   ENTRY_EXIT_KERNEL=PASS entry=200064 exit=191616 blind=26112 constants=<n> ...   exit 0
#   ENTRY_EXIT_KERNEL=FAIL leg=<leg> ...                                            exit 1
#   ENTRY_EXIT_KERNEL=SKIP reason=<why>                                             exit 2   (a skip is not a pass)
# The two skip reasons are no_lean (no lean binary found) and memory.
#
# Legs (PASS needs every one):
#   USAGE      at most one argument, the work directory; no options.
#   TOOLCHAIN  `lean --version` exits 0 and prints one line on standard output, naming the version pinned in
#              lean/lean-toolchain, a file of one line. (Standard error is kept in version.err, not judged.)
#   MEMORY     MemAvailable is at least ENTRY_EXIT_MIN_GB (default 8, a whole number of at most four digits).
#              ENTRY_EXIT_FORCE=1 runs anyway.
#   BASE       lean/RungAnchors.lean has the sha256 pinned below (the text the opt-in file was checked against;
#              if that module changes, this leg fails until the opt-in file is re-checked and the pin updated),
#              compiles (exit 0, warnings are errors), and its output is exactly the pinned number of in-file
#              `#print axioms` reports, all within [propext, Classical.choice, Quot.sound].
#   MODULE     the opt-in file, copied as RungEntryExit.lean, compiles against it (exit 0, warnings are errors)
#              and its output is EXACTLY the expected `#print axioms` lines. The number of lines is pinned, and
#              every `theorem` of the file must have its `#print axioms` directive.
#   STATEMENTS a Lean file written by this script imports the compiled module and, for each theorem listed in
#              it, elaborates the expected statement and requires the theorem's type to be that same expression
#              (not merely provably equal; what is identified is said below). Likewise for the listed definitions. Listed:
#              every theorem of the file, and every definition (by its value, or by its unfolding equation
#              `<name>.eq_def` when it is made by pattern matching). Two expressions are equal here if they are
#              the same up to bound-variable names once the auxiliary constants of each `match` are replaced by
#              their definitions, annotations are dropped and beta-redexes are reduced (`(fun x => x) 5` and `5`
#              compare equal); no other constant is unfolded. No name may be listed twice. A statement in a
#              comment, a changed hypothesis, a changed budget or a changed rule does not pass. The same file
#              then counts every constant of the compiled module, internal names included: the number is
#              pinned, and none may be an axiom.
#   CENSUS     lean/AxiomCensus.lean.in has the sha256 pinned below (checked before anything is compiled). Run
#              over every non-internal constant of RungEntryExit: the pinned number of whole-line AXSCAN_OK
#              reports with distinct names, then one final AXSCAN_COMPLETE line with that number and hits=0,
#              and nothing else. Compiler-generated internal names are not census roots; they are covered
#              only as dependencies of the roots. The STATEMENTS leg also counts every constant of the module,
#              internal names included, and requires that none is an axiom.
#
# What a PASS does not say: nothing here runs solve.c. The file is about sequences and their counts.
# The memory leg reads the host's MemAvailable; inside a memory-limited container that can overstate what the
# process may use. The leg only avoids a predictable out-of-memory kill, and a kill is a FAIL, never a PASS.
#
# The work directory (default: a fresh mktemp directory, removed on PASS) keeps the outputs:
#   base.out  module.out  module.time  statements.out  census.out  version.out  version.err
# A work directory given on the command line must be new, empty, or one an earlier run of these scripts made
# (it holds the marker file .roae_kernel_run_workdir). Its path must not hold a colon: LEAN_PATH is a
# colon-separated list. In such a directory the files this script writes (copied sources, compiled modules and
# outputs of an earlier run) are removed first. Nothing is ever removed from any other directory.
# LEAN=/path/to/lean overrides the binary (default: lean on PATH, else $HOME/.elan/bin/lean).
set -u
# Q-1574: bash's [0-9] follows the locale; in C it is the ten ASCII digits (see MEMORY below).
export LC_ALL=C
EXPECT_ENTRY=200064
EXPECT_EXIT=191616
EXPECT_BLIND=26112
EXPECT_BASE_SHA256=1203c02f00a33d2a04c46581f3c7094c6840c87ea500c3f7e68672514a748ecf
EXPECT_BASE_LINES=144
EXPECT_CENSUS_SHA256=8f0129aa1a4e1bc7b7562ee0b190687e1cb71328ebc16e5974e4e4e04c68566c
EXPECT_MODULE_LINES=89
EXPECT_STATEMENT_LINES=108
EXPECT_CONSTANTS=141
EXPECT_MODULE_CONSTANTS=214
AX='(propext|Classical\.choice|Quot\.sound)'
ALLOW_RE="^'[^']+' (does not depend on any axioms|depends on axioms: \[$AX(, $AX)*\])\$"
CENSUS_OK_RE="^AXSCAN_OK [^ ]+ :: \[($AX(, $AX)*)?\]\$"
T=ENTRY_EXIT_KERNEL
verdict() { echo "$1"; exit "$2"; }

[ $# -le 1 ] || verdict "$T=FAIL leg=USAGE at most one argument, the work directory" 1
case ${1:-} in -*) verdict "$T=FAIL leg=USAGE unknown option" 1 ;; esac
[ -f lean/RungEntryExit.lean.optin ] && [ -f lean/RungAnchors.lean ] && [ -f lean/AxiomCensus.lean.in ] \
  && [ -f lean/lean-toolchain ] || verdict "$T=FAIL leg=LAYOUT run from the repository root" 1

LEAN_BIN=${LEAN:-}
if [ -z "$LEAN_BIN" ]; then
  if command -v lean >/dev/null 2>&1; then LEAN_BIN=lean
  elif [ -x "${HOME:-}/.elan/bin/lean" ]; then LEAN_BIN="${HOME:-}/.elan/bin/lean"
  else verdict "$T=SKIP reason=no_lean" 2; fi
fi

FILES="RungAnchors.lean RungAnchors.olean lean-toolchain RungEntryExit.lean RungEntryExit.olean
  AxiomCensus_RungEntryExit.lean Statements_RungEntryExit.lean base.out module.expect module.out module.time
  statements.expect statements.out census.out version.out version.err"
MARK=.roae_kernel_run_workdir
if [ $# -ge 1 ]; then W=$1; KEEP=1
  case $W in *:*|*'
'*) verdict "$T=FAIL leg=WORKDIR the path of the work directory holds a colon or a newline (LEAN_PATH is a colon-separated list)" 1 ;; esac
  mkdir -p "$W" || verdict "$T=FAIL leg=WORKDIR" 1
else W=$(mktemp -d "${TMPDIR:-/tmp}/entry_exit_kernel.XXXXXX") || verdict "$T=FAIL leg=WORKDIR" 1; KEEP=0; fi
W=$(cd "$W" && pwd) || verdict "$T=FAIL leg=WORKDIR" 1
[ -n "$W" ] && [ "$W" != / ] || verdict "$T=FAIL leg=WORKDIR" 1
case $W in *:*|*'
'*) [ "$KEEP" = 1 ] || rmdir "$W" 2>/dev/null
    verdict "$T=FAIL leg=WORKDIR the path of the work directory holds a colon or a newline (LEAN_PATH is a colon-separated list)" 1 ;; esac
if [ ! -f "$W/$MARK" ]; then
  listing=$(ls -A "$W" 2>/dev/null) && [ -z "$listing" ] \
    || verdict "$T=FAIL leg=WORKDIR $W is not empty, cannot be listed, or was not made by this script; nothing was removed" 1
  : > "$W/$MARK" || verdict "$T=FAIL leg=WORKDIR cannot write the marker" 1
fi
for f in $FILES; do
  rm -f "${W:?}/$f" && [ ! -e "$W/$f" ] && [ ! -L "$W/$f" ] || verdict "$T=FAIL leg=WORKDIR cannot clear $f in $W" 1
done
cp lean/RungAnchors.lean lean/lean-toolchain "$W/" && cp lean/RungEntryExit.lean.optin "$W/RungEntryExit.lean" \
  && sed 's/MODNAME/RungEntryExit/g' lean/AxiomCensus.lean.in > "$W/AxiomCensus_RungEntryExit.lean" \
  || verdict "$T=FAIL leg=WORKDIR copy failed" 1

# TOOLCHAIN (the commands below run inside the work directory, which holds a copy of the pin)
pin_lines=$(grep -c '' lean/lean-toolchain)
pin=$(sed -n 's/^leanprover\/lean4:v\([0-9.]*\)$/\1/p' lean/lean-toolchain); [ "$pin_lines" = 1 ] || pin=
(cd "$W" && "$LEAN_BIN" --version) > "$W/version.out" 2> "$W/version.err"; ver_rc=$?
ver_lines=$(grep -c '' "$W/version.out")
have=$(sed -n 's/^Lean (version \([0-9.]*\),.*/\1/p' "$W/version.out"); [ "$ver_lines" = 1 ] || have=
[ "$ver_rc" -eq 0 ] && [ "$ver_lines" = 1 ] && [ "$pin_lines" = 1 ] && [ -n "$pin" ] && [ "$pin" = "$have" ] \
  || verdict "$T=FAIL leg=TOOLCHAIN pinned=${pin:-unreadable} have=${have:-unreadable} rc=$ver_rc lines=$ver_lines toolchain_file_lines=$pin_lines" 1

# MEMORY
# Q-1574 (2026-12-26): under en_US.utf8 bash's [!0-9] also passed digits such as `٣` and `⁴`, so
# ENTRY_EXIT_MIN_GB=1٣ passed this case, the memory test errored, the SKIP was not taken and the Lean run
# started. LC_ALL=C is now exported at the top, the case lists the ten ASCII digits, and the SKIP is taken
# unless the `-ge` test succeeds.
min_gb=${ENTRY_EXIT_MIN_GB:-8}
case $min_gb in ''|*[!0123456789]*|?????*) verdict "$T=FAIL leg=MEMORY ENTRY_EXIT_MIN_GB must be a whole number of GB of at most four digits" 1 ;; esac
avail_kb=$(sed -n 's/^MemAvailable:[[:space:]]*\([0-9]*\) kB$/\1/p' /proc/meminfo 2>/dev/null | head -n 1)
case $avail_kb in ''|*[!0-9]*) avail_kb=0 ;; esac
if ! [ "$((avail_kb / 1048576))" -ge "$min_gb" ] && [ "${ENTRY_EXIT_FORCE:-0}" != 1 ]; then   # Q-1574: an error skips
  verdict "$T=SKIP reason=memory available_gb=$((avail_kb / 1048576)) needed_gb=$min_gb" 2
fi

# BASE
base_sha=$( (sha256sum "$W/RungAnchors.lean" 2>/dev/null || shasum -a 256 "$W/RungAnchors.lean" 2>/dev/null) | cut -c1-64)
[ "$base_sha" = "$EXPECT_BASE_SHA256" ] \
  || verdict "$T=FAIL leg=BASE lean/RungAnchors.lean is not the text this check is pinned to sha256=${base_sha:-unreadable}" 1
census_sha=$( (sha256sum lean/AxiomCensus.lean.in 2>/dev/null || shasum -a 256 lean/AxiomCensus.lean.in 2>/dev/null) | cut -c1-64)
[ "$census_sha" = "$EXPECT_CENSUS_SHA256" ] \
  || verdict "$T=FAIL leg=CENSUS lean/AxiomCensus.lean.in is not the text this check is pinned to sha256=${census_sha:-unreadable}" 1
(cd "$W" && "$LEAN_BIN" -DwarningAsError=true -o RungAnchors.olean RungAnchors.lean) > "$W/base.out" 2>&1; rc=$?
base_lines=$(grep -c '' "$W/base.out")
base_bad=$(grep -c -v -E -- "$ALLOW_RE" "$W/base.out")
if [ "$rc" -ne 0 ] || [ ! -s "$W/RungAnchors.olean" ] || [ "$base_lines" != "$EXPECT_BASE_LINES" ] || [ "$base_bad" != 0 ]; then
  verdict "$T=FAIL leg=BASE rc=$rc lines=$base_lines expected_lines=$EXPECT_BASE_LINES non_allowlisted_lines=$base_bad workdir=$W" 1
fi

# MODULE
cat > "$W/module.expect" <<'EXPECT' || verdict "$T=FAIL leg=WORKDIR cannot write module.expect" 1
'RungAnchors.boundariesX_cons2' depends on axioms: [propext, Quot.sound]
'RungAnchors.boundariesX_eq_bdFromX' depends on axioms: [propext, Quot.sound]
'RungAnchors.validSeq_open_acc' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.validSeqX_open_acc' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.validSeqX_c4' depends on axioms: [propext]
'RungAnchors.validSeqX_c1_c4' depends on axioms: [propext]
'RungAnchors.hintX_sound' depends on axioms: [propext, Quot.sound]
'RungAnchors.stepX_alive' depends on axioms: [propext]
'RungAnchors.foldl_stepX_none' depends on axioms: [propext]
'RungAnchors.finX_foldl' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.card_of_cntX' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.validSeqX_open' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.validX_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.stepT_id' depends on axioms: [propext, Quot.sound]
'RungAnchors.stepT_partner' depends on axioms: [propext, Quot.sound]
'RungAnchors.tryT_eq' depends on axioms: [propext, Quot.sound]
'RungAnchors.hexOfC_cons' does not depend on any axioms
'RungAnchors.mem_hexOfC' depends on axioms: [propext, Quot.sound]
'RungAnchors.sum_hexOfC' does not depend on any axioms
'RungAnchors.hexOfC_erase' depends on axioms: [propext, Quot.sound]
'RungAnchors.cntZ_step' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.cntT_close' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.cntT_enter' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.cntZ_pairsT' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.cntValid_eq_cntT' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.cntValidX_eq_cntT' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rev6_rev6' does not depend on any axioms
'RungAnchors.ham_rev6' depends on axioms: [propext]
'RungAnchors.partner_rev' depends on axioms: [propext]
'RungAnchors.flipP_flipP' depends on axioms: [propext]
'RungAnchors.flipP_perm' depends on axioms: [propext]
'RungAnchors.flipP_c1l' depends on axioms: [propext, Quot.sound]
'RungAnchors.flipP_bd' depends on axioms: [propext, Quot.sound]
'RungAnchors.flip_fwd' depends on axioms: [propext, Quot.sound]
'RungAnchors.flip_bwd' depends on axioms: [propext, Quot.sound]
'RungAnchors.nodup_map_inv' depends on axioms: [propext, Quot.sound]
'RungAnchors.card_transfer' depends on axioms: [propext, Quot.sound]
'RungAnchors.exit_blind_completions' depends on axioms: [propext, Quot.sound]
'RungAnchors.flipS_flipS' depends on axioms: [propext]
'RungAnchors.flipS_entry_to_exit' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.flipS_exit_to_entry' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.exit_blind_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.entry_blind_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.exit_blind_equal' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.kw_pair_kinds' depends on axioms: [propext]
'RungAnchors.non_reversal_pairs' depends on axioms: [propext]
'RungAnchors.reversal_pair_facts' depends on axioms: [propext]
'RungAnchors.mem_rungHex' depends on axioms: [propext, Quot.sound]
'RungAnchors.reversal_only_of_pairs' depends on axioms: [propext, Quot.sound]
'RungAnchors.exit_blind_pairs' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung10_reversal_only' depends on axioms: [propext, Quot.sound]
'RungAnchors.rung12_reversal_only' depends on axioms: [propext, Quot.sound]
'RungAnchors.rung3_reversal_only' depends on axioms: [propext]
'RungAnchors.rung4_reversal_only' depends on axioms: [propext]
'RungAnchors.rung6_reversal_only' depends on axioms: [propext]
'RungAnchors.rung7_reversal_only' depends on axioms: [propext]
'RungAnchors.rung9_non_reversal_hex' depends on axioms: [propext]
'RungAnchors.rung3_exit_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung4_exit_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung6_exit_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung7_exit_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung6_exit_cnt' depends on axioms: [propext]
'RungAnchors.small_hex' depends on axioms: [propext]
'RungAnchors.small_entry_cnt' depends on axioms: [propext]
'RungAnchors.small_exit_cnt' depends on axioms: [propext]
'RungAnchors.small_entry_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.small_exit_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.small_witness' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.b09alt_total' does not depend on any axioms
'RungAnchors.rung9_codes' depends on axioms: [propext]
'RungAnchors.rung9_hexOfC' depends on axioms: [propext]
'RungAnchors.rung9_codes_ok' depends on axioms: [propext]
'RungAnchors.rung9_alt_cntT' depends on axioms: [propext]
'RungAnchors.rung9_alt_exit_cntT' depends on axioms: [propext]
'RungAnchors.rung9_alt_cnt' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung9_alt_exit_cnt' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung9_alt_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung9_alt_exit_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung9_exit_cntT' depends on axioms: [propext]
'RungAnchors.rung9_exit_cnt' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung9_exit_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung9_witness' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung9_entry_cntT' depends on axioms: [propext]
'RungAnchors.pairs13_14_hex' depends on axioms: [propext]
'RungAnchors.pairs13_14_len' depends on axioms: [propext]
'RungAnchors.pairs13_14_entry_cnt' depends on axioms: [propext]
'RungAnchors.pairs13_14_entry_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.pairs13_14_cands_agree' depends on axioms: [propext]
'RungAnchors.pairs13_14_same_orderings' depends on axioms: [propext, Classical.choice, Quot.sound]
EXPECT
expect_lines=$(grep -c '' "$W/module.expect")
directives=$(grep -c '^#print axioms ' "$W/RungEntryExit.lean")
theorems=$(sed -n 's/^theorem \([^ :]*\).*/\1/p' "$W/RungEntryExit.lean" | sort)
reported=$(sed -n 's/^#print axioms \([^ ]*\)$/\1/p' "$W/RungEntryExit.lean" | sort)
if [ "$expect_lines" != "$EXPECT_MODULE_LINES" ] || [ "$directives" != "$EXPECT_MODULE_LINES" ] || [ "$theorems" != "$reported" ]; then
  verdict "$T=FAIL leg=MODULE report count: expected=$EXPECT_MODULE_LINES expect_list=$expect_lines directives=$directives theorems_all_reported=$([ "$theorems" = "$reported" ] && echo yes || echo no) workdir=$W" 1
fi
if [ -x /usr/bin/time ]; then
  (cd "$W" && LEAN_PATH=$W /usr/bin/time -v -o module.time "$LEAN_BIN" -DwarningAsError=true -o RungEntryExit.olean RungEntryExit.lean) > "$W/module.out" 2>&1; rc=$?
else
  (cd "$W" && LEAN_PATH=$W "$LEAN_BIN" -DwarningAsError=true -o RungEntryExit.olean RungEntryExit.lean) > "$W/module.out" 2>&1; rc=$?
  : > "$W/module.time"
fi
if [ "$rc" -ne 0 ] || [ ! -s "$W/RungEntryExit.olean" ] || ! cmp -s "$W/module.out" "$W/module.expect"; then
  cat "$W/module.out"
  verdict "$T=FAIL leg=MODULE rc=$rc output_is_expected=$(cmp -s "$W/module.out" "$W/module.expect" && echo yes || echo no) workdir=$W" 1
fi
peak_kb=$(sed -n 's/^[[:space:]]*Maximum resident set size (kbytes): \([0-9]*\)$/\1/p' "$W/module.time" | head -n 1)
wall=$(sed -n 's/^[[:space:]]*Elapsed (wall clock) time (h:mm:ss or m:ss): \(.*\)$/\1/p' "$W/module.time" | head -n 1)

# STATEMENTS
cat > "$W/Statements_RungEntryExit.lean" <<'STATEMENTS' || verdict "$T=FAIL leg=WORKDIR cannot write the statements file" 1
import Lean
import RungEntryExit
open Lean Elab Command Term Meta
set_option linter.unusedVariables false
namespace RungAnchors

/-- the auxiliary constants a `match` elaborates to (the matcher and its `_sparseCasesOn_` helpers) replaced by
    their definitions, annotations removed, beta-reduced: two elaborations of one `match` then compare equal,
    although each elaboration makes its own auxiliary constants. Nothing else is unfolded. -/
def isMatchAux (env : Environment) (n : Name) : Bool :=
  Lean.Meta.isMatcherCore env n ||
    (match n with | .str _ s => s.startsWith "_sparseCasesOn_" | _ => false)
def expandMatchers (e : Expr) : MetaM Expr := do
  let env ← getEnv
  let e ← Meta.deltaExpand e (isMatchAux env)
  let e ← Core.transform e (pre := fun e => match e with | .mdata _ b => return .visit b | _ => return .continue)
  Core.betaReduce e

/- `#stmt c :` then a statement: passes only if `c` is a theorem whose type is the expression the statement
   elaborates to (equal up to bound-variable names, after `expandMatchers` on both sides). `#defn c :=` then a
   term: the same for the value of `c`. -/
elab "#stmt " id:ident " :" t:term : command => liftTermElabM do
  let n ← realizeGlobalConstNoOverloadWithInfo id
  let info ← getConstInfo n
  unless info matches .thmInfo _ do throwError "STMT_NOT_A_THEOREM {n}"
  let e ← Term.withDeclName `RungAnchors._pinned do instantiateMVars (← withSynthesize (elabType t))
  if e.hasMVar then throwError "STMT_UNRESOLVED {n}"
  if (← expandMatchers info.type) == (← expandMatchers e) then logInfo m!"STMT_OK {n}"
  else throwError "STMT_DIFFERS {n}"

elab "#defn " id:ident " :=" t:term : command => liftTermElabM do
  let n ← realizeGlobalConstNoOverloadWithInfo id
  let info ← getConstInfo n
  let some v := info.value? | throwError "DEFN_NO_VALUE {n}"
  let e ← Term.withDeclName `RungAnchors._pinned do instantiateMVars (← withSynthesize (elabTerm t (some info.type)))
  if e.hasMVar then throwError "DEFN_UNRESOLVED {n}"
  if (← expandMatchers v) == (← expandMatchers e) then logInfo m!"DEFN_OK {n}" else throwError "DEFN_DIFFERS {n}"

#defn boundariesX :=
    fun (n : Nat) (l : List Nat) =>
    (List.range n).map fun i => ham (l.getD (2*i+1) 99) (l.getD (2*i+3) 99)
#defn validSeqX :=
    fun (n : Nat) (b0 : List Nat) (l : List Nat) =>
    c1ok n l && c4ok l && (boundariesX n l).all (· != 5) && classCounts (boundariesX n l) == b0
#defn acc5 :=
    fun (b0 : List Nat) (t : List Nat) =>
    t.all (· != 5) && classCounts t == b0
#defn walkSeqsX :=
    fun {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool) (b : β) (xs : List Nat) =>
    ((sel (fun p => aliveW (p.foldl (stepX bstep) (some (none, 0, b)))) xs.length [] xs).filter fun p => finW bfin (p.foldl (stepX bstep) (some (none, 0, b)))).map fun w => 63 :: 0 :: w
#defn cntX :=
    fun {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool) (norm : WSt β → (WSt β → Nat) → Nat) (b : β) (xs : List Nat) =>
    cntH (stepX bstep) (finW bfin) aliveW norm hintW xs.length (some (none, 0, b)) xs
#defn cntValidX :=
    fun (b : B5) (xs : List Nat) =>
    cntX bC5 bZero (normW norm5) b xs
#defn hexOfC :=
    fun (cs : List Nat) =>
    cs.flatMap fun q => [q / 64, q % 64]
#defn codesOf :=
    fun (pl : List Nat) =>
    (kwPairs pl).map fun q => q.1 * 64 + q.2
#defn goodC :=
    fun (cs : List Nat) =>
    cs.all fun q => partner (q / 64) == q % 64 && partner (q % 64) == q / 64 && q / 64 != q % 64
#defn plSmall :=
    [1, 2, 13]
#defn b09alt :=
    [2, 3, 2, 1, 1]
#defn pl1314 :=
    [13, 14]
#stmt bdFromX.eq_def :
  ∀ (x1 : Nat) (x2 : List Nat),
    bdFromX x1 x2 =
    match x1, x2 with
    | e, _ :: d :: t => ham e d :: bdFromX d t
    | _, _ => []
#stmt stepX.eq_def :
  ∀ {β : Type} (bstep : Nat → β → Option β) (s : WSt β) (x : Nat),
    stepX bstep s x =
    match s with
    | none => none
    | some (none, last, b) =>
        match bstep (ham last (partner x)) b with
        | some b' => some (some x, last, b')
        | none => none
    | some (some a, _, b) => if x == partner a then some (none, x, b) else none
#stmt stepT.eq_def :
  ∀ {β : Type} (τ : Nat → Nat) (bstep : Nat → β → Option β) (s : WSt β) (x : Nat),
    stepT τ bstep s x =
    match s with
    | none => none
    | some (none, last, b) =>
        match bstep (ham last (τ x)) b with
        | some b' => some (some x, last, b')
        | none => none
    | some (some a, _, b) => if x == partner a then some (none, x, b) else none
#stmt tryT.eq_def :
  ∀ {β : Type} (bstep : Nat → β → Option β) (normB : β → (β → Nat) → Nat)
    (rec : Nat → β → List Nat → Nat) (d x : Nat) (b : β) (r : List Nat),
    tryT bstep normB rec d x b r =
    match bstep d b with
    | some b' => force x fun x' => normB b' fun b'' => forceL r fun r' => rec x' b'' r'
    | none => 0
#stmt cntT.eq_def :
  ∀ {β : Type} (τ : Nat → Nat) (bstep : Nat → β → Option β) (bfin : β → Bool)
    (normB : β → (β → Nat) → Nat) (x1 : Nat) (x2 : Nat) (x3 : β) (x4 : List Nat),
    cntT τ bstep bfin normB x1 x2 x3 x4 =
    match x1, x2, x3, x4 with
    | 0, _, b, _ => if bfin b then 1 else 0
    | k+1, last, b, rem =>
        goZ (fun q r =>
              tryT bstep normB (cntT τ bstep bfin normB k) (ham last (τ (q / 64))) (q % 64) b r
            + tryT bstep normB (cntT τ bstep bfin normB k) (ham last (τ (q % 64))) (q / 64) b r)
          [] rem
#stmt flipP.eq_def :
  ∀ (x1 : Bool) (x2 : List Nat),
    flipP x1 x2 =
    match x1, x2 with
    | true, a :: b :: t => b :: a :: flipP false t
    | false, a :: b :: t => a :: b :: flipP true t
    | _, l => l
#stmt flipS.eq_def :
  ∀ (x1 : List Nat),
    flipS x1 =
    match x1 with
    | a :: b :: w => a :: b :: flipP true w
    | l => l
#stmt boundariesX_cons2 :
  ∀ (n a b c d : Nat) (t : List Nat),
    boundariesX (n+1) (a :: b :: c :: d :: t) = ham b d :: boundariesX n (c :: d :: t)
#stmt boundariesX_eq_bdFromX :
    ∀ (n a b : Nat) (w : List Nat), w.length = 2*n →
    boundariesX n (a :: b :: w) = bdFromX b w
#stmt validSeq_open_acc :
  ∀ (n : Nat) (b0 w : List Nat) (h : w.length = 2*n),
    validSeq n b0 (63 :: 0 :: w) = (c1l w && acc5 b0 (bdFrom 0 w))
#stmt validSeqX_open_acc :
  ∀ (n : Nat) (b0 w : List Nat) (h : w.length = 2*n),
    validSeqX n b0 (63 :: 0 :: w) = (c1l w && acc5 b0 (bdFromX 0 w))
#stmt validSeqX_c4 :
  ∀ (n : Nat) (b0 l : List Nat) (h : validSeqX n b0 l = true),
    c4ok l = true
#stmt validSeqX_c1_c4 :
  ∀ (n : Nat) (b0 l : List Nat) (h : validSeqX n b0 l = true),
    c1ok n l = true ∧ c4ok l = true
#stmt hintX_sound :
  ∀ {β : Type} (bstep : Nat → β → Option β) (s : WSt β) (p x : Nat) (h : hintW s = some p)
    (hx : x ≠ p),
    aliveW (stepX bstep s x) = false
#stmt stepX_alive :
  ∀ {β : Type} (bstep : Nat → β → Option β) (s : WSt β) (x : Nat)
    (h : aliveW (stepX bstep s x) = true),
    aliveW s = true
#stmt foldl_stepX_none :
  ∀ {β : Type} (bstep : Nat → β → Option β),
    ∀ l : List Nat, l.foldl (stepX bstep) none = none
#stmt finX_foldl :
  ∀ {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool),
    ∀ (m : Nat) (w : List Nat) (last : Nat) (b : β), w.length = 2*m →
    finW bfin (w.foldl (stepX bstep) (some (none, last, b)))
    = (c1l w && bacc bstep bfin b (bdFromX last w))
#stmt card_of_cntX :
  ∀ {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool)
    (norm : WSt β → (WSt β → Nat) → Nat) (hnorm : ∀ s f, norm s f = f s) (b : β) (n : Nat)
    (pl : List Nat) (P : List Nat → Bool)
    (hP : ∀ w, w.length = 2*n → P (63 :: 0 :: w) = (c1l w && bacc bstep bfin b (bdFromX 0 w)))
    (hP4 : ∀ l, P l = true → c4ok l = true) (hlen : (rungHex pl).length = 2*n)
    (hnd : (rungHex pl).Nodup) (N : Nat) (hc : cntX bstep bfin norm b (rungHex pl) = N),
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ P l = true)) ∧ L.length = N
#stmt validSeqX_open :
  ∀ (n : Nat) (b1 b2 b3 b4 b6 : Nat) (w : List Nat) (h : w.length = 2*n),
    validSeqX n [b1, b2, b3, b4, b6] (63 :: 0 :: w)
    = (c1l w && bacc bC5 bZero (b1, b2, b3, b4, b6) (bdFromX 0 w))
#stmt validX_card :
  ∀ (n : Nat) (pl : List Nat) (b1 b2 b3 b4 b6 N : Nat) (hlen : (rungHex pl).length = 2*n)
    (hnd : (rungHex pl).Nodup) (hc : cntValidX (b1, b2, b3, b4, b6) (rungHex pl) = N),
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ validSeqX n [b1, b2, b3, b4, b6] l = true)) ∧
    L.length = N
#stmt stepT_id :
  ∀ {β : Type} (bstep : Nat → β → Option β),
    stepT (fun x => x) bstep = stepW bstep
#stmt stepT_partner :
  ∀ {β : Type} (bstep : Nat → β → Option β),
    stepT partner bstep = stepX bstep
#stmt tryT_eq :
  ∀ {β : Type} (bstep : Nat → β → Option β) (normB : β → (β → Nat) → Nat)
    (hB : ∀ b f, normB b f = f b) (rec : Nat → β → List Nat → Nat) (d x : Nat) (b : β)
    (r : List Nat),
    tryT bstep normB rec d x b r =
    match bstep d b with
    | some b' => rec x b' r
    | none => 0
#stmt hexOfC_cons :
  ∀ (c : Nat) (t : List Nat),
    hexOfC (c :: t) = c / 64 :: c % 64 :: hexOfC t
#stmt mem_hexOfC :
  ∀ (cs : List Nat) (q : Nat) (h : q ∈ cs),
    q / 64 ∈ hexOfC cs ∧ q % 64 ∈ hexOfC cs
#stmt sum_hexOfC :
  ∀ (G : Nat → Nat),
    ∀ cs : List Nat,
    ((hexOfC cs).map G).sum = (cs.map fun q => G (q / 64) + G (q % 64)).sum
#stmt hexOfC_erase :
    ∀ (cs : List Nat) (q : Nat), q ∈ cs → (hexOfC cs).Nodup →
    q / 64 ≠ q % 64 →
    ((hexOfC cs).erase (q / 64)).erase (q % 64) = hexOfC (cs.erase q) ∧
    ((hexOfC cs).erase (q % 64)).erase (q / 64) = hexOfC (cs.erase q)
#stmt cntZ_step :
  ∀ {σ : Type} (step : σ → Nat → σ) (fin alive : σ → Bool) (norm : σ → (σ → Nat) → Nat)
    (hnorm : ∀ s f, norm s f = f s) (k : Nat) (s : σ) (rem : List Nat) (hnd : rem.Nodup),
    cntZ step fin alive norm (k+1) s rem =
    (rem.map fun x => if alive (step s x) = true
    then cntZ step fin alive norm k (step s x) (rem.erase x) else 0).sum
#stmt cntT_close :
  ∀ {β : Type} (τ : Nat → Nat) (bstep : Nat → β → Option β) (bfin : β → Bool)
    (norm : WSt β → (WSt β → Nat) → Nat) (hnorm : ∀ s f, norm s f = f s) (j a last : Nat)
    (b : β) (rem : List Nat) (hnd : rem.Nodup) (hp : partner a ∈ rem),
    cntZ (stepT τ bstep) (finW bfin) aliveW norm (j+1) (some (some a, last, b)) rem =
    cntZ (stepT τ bstep) (finW bfin) aliveW norm j (some (none, partner a, b))
    (rem.erase (partner a))
#stmt cntT_enter :
  ∀ {β : Type} (τ : Nat → Nat) (bstep : Nat → β → Option β) (bfin : β → Bool)
    (norm : WSt β → (WSt β → Nat) → Nat) (hnorm : ∀ s f, norm s f = f s) (j e x last : Nat)
    (b : β) (H : List Nat) (hnd : H.Nodup) (hx : x ∈ H) (hex : x ≠ e) (hp : partner e = x),
    (if aliveW (stepT τ bstep (some (none, last, b)) e) = true
    then cntZ (stepT τ bstep) (finW bfin) aliveW norm (j+1)
          (stepT τ bstep (some (none, last, b)) e) (H.erase e) else 0) =
    match bstep (ham last (τ e)) b with
    | some b' => cntZ (stepT τ bstep) (finW bfin) aliveW norm j (some (none, x, b'))
                    ((H.erase e).erase x)
    | none => 0
#stmt cntZ_pairsT :
  ∀ {β : Type} (τ : Nat → Nat) (bstep : Nat → β → Option β) (bfin : β → Bool)
    (norm : WSt β → (WSt β → Nat) → Nat) (hnorm : ∀ s f, norm s f = f s)
    (normB : β → (β → Nat) → Nat) (hB : ∀ b f, normB b f = f b),
    ∀ (k last : Nat) (b : β) (cs : List Nat), cs.Nodup → (hexOfC cs).Nodup →
    goodC cs = true →
    cntZ (stepT τ bstep) (finW bfin) aliveW norm (2*k) (some (none, last, b)) (hexOfC cs)
    = cntT τ bstep bfin normB k last b cs
#stmt cntValid_eq_cntT :
  ∀ (b : B5) (n : Nat) (cs : List Nat) (hnd : cs.Nodup) (hh : (hexOfC cs).Nodup)
    (hg : goodC cs = true) (hlen : (hexOfC cs).length = 2*n),
    cntValid b (hexOfC cs) = cntT (fun x => x) bC5 bZero norm5 n 0 b cs
#stmt cntValidX_eq_cntT :
  ∀ (b : B5) (n : Nat) (cs : List Nat) (hnd : cs.Nodup) (hh : (hexOfC cs).Nodup)
    (hg : goodC cs = true) (hlen : (hexOfC cs).length = 2*n),
    cntValidX b (hexOfC cs) = cntT partner bC5 bZero norm5 n 0 b cs
#stmt rev6_rev6 :
    ∀ a, a < 64 → rev6 (rev6 a) = a
#stmt ham_rev6 :
    ∀ a, a < 64 → ∀ b, b < 64 → ham (rev6 a) (rev6 b) = ham a b
#stmt partner_rev :
  ∀ (a : Nat) (h : rev6 a ≠ a),
    partner a = rev6 a
#stmt flipP_flipP :
    ∀ (w : List Nat) (f : Bool), flipP f (flipP f w) = w
#stmt flipP_perm :
    ∀ (w : List Nat) (f : Bool), (flipP f w).Perm w
#stmt flipP_c1l :
    ∀ (w : List Nat) (f : Bool), (∀ x, x ∈ w → x < 64 ∧ rev6 x ≠ x) →
    c1l (flipP f w) = c1l w
#stmt flipP_bd :
    ∀ (w : List Nat), (∀ x, x ∈ w → x < 64 ∧ rev6 x ≠ x) → c1l w = true →
    (∀ e, bdFrom e (flipP true w) = bdFromX e w) ∧
    (∀ c, c < 64 → bdFrom c (flipP false w) = bdFromX (rev6 c) w)
#stmt flip_fwd :
  ∀ (w : List Nat) (hx : ∀ x, x ∈ w → x < 64 ∧ rev6 x ≠ x) (hc : c1l w = true) (e : Nat),
    c1l (flipP true w) = true ∧ bdFromX e (flipP true w) = bdFrom e w
#stmt flip_bwd :
  ∀ (w : List Nat) (hx : ∀ x, x ∈ w → x < 64 ∧ rev6 x ≠ x) (hc : c1l w = true) (e : Nat),
    c1l (flipP true w) = true ∧ bdFrom e (flipP true w) = bdFromX e w
#stmt nodup_map_inv :
  ∀ (φ : List Nat → List Nat) (hinv : ∀ l, φ (φ l) = l),
    ∀ (L : List (List Nat)), L.Nodup → (L.map φ).Nodup
#stmt card_transfer :
  ∀ (φ : List Nat → List Nat) (P Q : List Nat → Prop) (hinv : ∀ l, φ (φ l) = l)
    (hPQ : ∀ l, P l → Q (φ l)) (hQP : ∀ l, Q l → P (φ l)) (N : Nat)
    (h : ∃ L : List (List Nat), L.Nodup ∧ (∀ l, l ∈ L ↔ P l) ∧ L.length = N),
    ∃ L : List (List Nat), L.Nodup ∧ (∀ l, l ∈ L ↔ Q l) ∧ L.length = N
#stmt exit_blind_completions :
  ∀ (xs : List Nat) (hrev : ∀ x, x ∈ xs → x < 64 ∧ rev6 x ≠ x) (e : Nat) (acc : List Nat → Bool)
    (N : Nat)
    (h : ∃ L : List (List Nat), L.Nodup ∧ (∀ w, w ∈ L ↔ (w.Perm xs ∧ c1l w = true ∧ acc (bdFrom e w) = true)) ∧ L.length = N),
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ w, w ∈ L ↔ (w.Perm xs ∧ c1l w = true ∧ acc (bdFromX e w) = true)) ∧ L.length = N
#stmt flipS_flipS :
    ∀ l : List Nat, flipS (flipS l) = l
#stmt flipS_entry_to_exit :
  ∀ (n : Nat) (pl b0 : List Nat) (hlen : (rungHex pl).length = 2*n)
    (hrev : ∀ x, x ∈ rungHex pl → x < 64 ∧ rev6 x ≠ x) (l : List Nat)
    (h : l.Perm (seqHex pl) ∧ validSeq n b0 l = true),
    (flipS l).Perm (seqHex pl) ∧ validSeqX n b0 (flipS l) = true
#stmt flipS_exit_to_entry :
  ∀ (n : Nat) (pl b0 : List Nat) (hlen : (rungHex pl).length = 2*n)
    (hrev : ∀ x, x ∈ rungHex pl → x < 64 ∧ rev6 x ≠ x) (l : List Nat)
    (h : l.Perm (seqHex pl) ∧ validSeqX n b0 l = true),
    (flipS l).Perm (seqHex pl) ∧ validSeq n b0 (flipS l) = true
#stmt exit_blind_card :
  ∀ (n : Nat) (pl b0 : List Nat) (N : Nat) (hlen : (rungHex pl).length = 2*n)
    (hrev : ∀ x, x ∈ rungHex pl → x < 64 ∧ rev6 x ≠ x)
    (h : ∃ L : List (List Nat), L.Nodup ∧ (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ validSeq n b0 l = true)) ∧ L.length = N),
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ validSeqX n b0 l = true)) ∧ L.length = N
#stmt entry_blind_card :
  ∀ (n : Nat) (pl b0 : List Nat) (N : Nat) (hlen : (rungHex pl).length = 2*n)
    (hrev : ∀ x, x ∈ rungHex pl → x < 64 ∧ rev6 x ≠ x)
    (h : ∃ L : List (List Nat), L.Nodup ∧ (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ validSeqX n b0 l = true)) ∧ L.length = N),
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ validSeq n b0 l = true)) ∧ L.length = N
#stmt exit_blind_equal :
  ∀ (n : Nat) (pl b0 : List Nat) (hlen : (rungHex pl).length = 2*n) (hnd : (rungHex pl).Nodup)
    (hrev : ∀ x, x ∈ rungHex pl → x < 64 ∧ rev6 x ≠ x),
    ∃ L LX : List (List Nat),
    (L.Nodup ∧ ∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ validSeq n b0 l = true)) ∧
    (LX.Nodup ∧ ∀ l, l ∈ LX ↔ (l.Perm (seqHex pl) ∧ validSeqX n b0 l = true)) ∧
    L.length = LX.length
#stmt kw_pair_kinds :
    ∀ p, p < 32 →
    ((p = 0 ∨ p = 13 ∨ p = 14 ∨ p = 30) →
    rev6 (KW.getD (2*p) 99) = KW.getD (2*p) 99 ∧
    KW.getD (2*p+1) 99 = KW.getD (2*p) 99 ^^^ 63) ∧
    (¬ (p = 0 ∨ p = 13 ∨ p = 14 ∨ p = 30) →
    rev6 (KW.getD (2*p) 99) ≠ KW.getD (2*p) 99 ∧
    KW.getD (2*p+1) 99 = rev6 (KW.getD (2*p) 99))
#stmt non_reversal_pairs :
    ((List.range 32).filter fun p => rev6 (KW.getD (2*p) 99) == KW.getD (2*p) 99)
    = [0, 13, 14, 30]
#stmt reversal_pair_facts :
    ∀ p, p < 32 → (p = 0 ∨ p = 13 ∨ p = 14 ∨ p = 30) ∨
    ((KW.getD (2*p) 99 < 64 ∧ rev6 (KW.getD (2*p) 99) ≠ KW.getD (2*p) 99) ∧
    (KW.getD (2*p+1) 99 < 64 ∧ rev6 (KW.getD (2*p+1) 99) ≠ KW.getD (2*p+1) 99))
#stmt mem_rungHex :
  ∀ (pl : List Nat) (x : Nat) (h : x ∈ rungHex pl),
    ∃ p, p ∈ pl ∧ (x = KW.getD (2*p) 99 ∨ x = KW.getD (2*p+1) 99)
#stmt reversal_only_of_pairs :
  ∀ (pl : List Nat) (h : ∀ p, p ∈ pl → p < 32 ∧ p ≠ 0 ∧ p ≠ 13 ∧ p ≠ 14 ∧ p ≠ 30),
    ∀ x, x ∈ rungHex pl → x < 64 ∧ rev6 x ≠ x
#stmt exit_blind_pairs :
  ∀ (n : Nat) (pl b0 : List Nat) (N : Nat) (hlen : (rungHex pl).length = 2*n)
    (hp : ∀ p, p ∈ pl → p < 32 ∧ p ≠ 0 ∧ p ≠ 13 ∧ p ≠ 14 ∧ p ≠ 30)
    (h : ∃ L : List (List Nat), L.Nodup ∧ (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ validSeq n b0 l = true)) ∧ L.length = N),
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ validSeqX n b0 l = true)) ∧ L.length = N
#stmt rung10_reversal_only :
    ∀ x, x ∈ rungHex pl10 → x < 64 ∧ rev6 x ≠ x
#stmt rung12_reversal_only :
    ∀ x, x ∈ rungHex pl12 → x < 64 ∧ rev6 x ≠ x
#stmt rung3_reversal_only :
    ∀ x, x ∈ rungHex pl3 → x < 64 ∧ rev6 x ≠ x
#stmt rung4_reversal_only :
    ∀ x, x ∈ rungHex pl4 → x < 64 ∧ rev6 x ≠ x
#stmt rung6_reversal_only :
    ∀ x, x ∈ rungHex pl6 → x < 64 ∧ rev6 x ≠ x
#stmt rung7_reversal_only :
    ∀ x, x ∈ rungHex pl7 → x < 64 ∧ rev6 x ≠ x
#stmt rung9_non_reversal_hex :
    (rungHex pl9).filter (fun x => rev6 x == x) = [33, 30, 18, 45, 51, 12]
#stmt rung3_exit_card :
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl3) ∧ validSeqX 3 b03 l = true)) ∧ L.length = 48
#stmt rung4_exit_card :
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl4) ∧ validSeqX 4 b04 l = true)) ∧ L.length = 144
#stmt rung6_exit_card :
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl6) ∧ validSeqX 6 b06 l = true)) ∧ L.length = 1920
#stmt rung7_exit_card :
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl7) ∧ validSeqX 7 b07 l = true)) ∧ L.length = 38016
#stmt rung6_exit_cnt :
    cntValidX (1, 4, 0, 1, 0) (rungHex pl6) = 1920
#stmt small_hex :
    rungHex plSmall = [17, 34, 23, 58, 33, 30]
#stmt small_entry_cnt :
    cntValid (0, 0, 0, 3, 0) (rungHex plSmall) = 8
#stmt small_exit_cnt :
    cntValidX (0, 0, 0, 3, 0) (rungHex plSmall) = 4
#stmt small_entry_card :
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex plSmall) ∧ validSeq 3 [0, 0, 0, 3, 0] l = true)) ∧
    L.length = 8
#stmt small_exit_card :
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex plSmall) ∧ validSeqX 3 [0, 0, 0, 3, 0] l = true)) ∧
    L.length = 4
#stmt small_witness :
    [63, 0, 23, 58, 17, 34, 30, 33].Perm (seqHex plSmall) ∧
    validSeq 3 [0, 0, 0, 3, 0] [63, 0, 23, 58, 17, 34, 30, 33] = true ∧
    validSeqX 3 [0, 0, 0, 3, 0] [63, 0, 23, 58, 17, 34, 30, 33] = false
#stmt b09alt_total :
    b09alt.sum = 9
#stmt rung9_codes :
    codesOf pl9 = [144, 264, 2049, 3579, 3951, 2046, 2142, 1197, 3276]
#stmt rung9_hexOfC :
    hexOfC (codesOf pl9) = rungHex pl9
#stmt rung9_codes_ok :
    (codesOf pl9).Nodup ∧ (hexOfC (codesOf pl9)).Nodup ∧ goodC (codesOf pl9) = true ∧
    (hexOfC (codesOf pl9)).length = 2*9
#stmt rung9_alt_cntT :
    cntT (fun x => x) bC5 bZero norm5 9 0 (2, 3, 2, 1, 1) (codesOf pl9) = 200064
#stmt rung9_alt_exit_cntT :
    cntT partner bC5 bZero norm5 9 0 (2, 3, 2, 1, 1) (codesOf pl9) = 191616
#stmt rung9_alt_cnt :
    cntValid (2, 3, 2, 1, 1) (rungHex pl9) = 200064
#stmt rung9_alt_exit_cnt :
    cntValidX (2, 3, 2, 1, 1) (rungHex pl9) = 191616
#stmt rung9_alt_card :
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl9) ∧ validSeq 9 b09alt l = true)) ∧
    L.length = 200064
#stmt rung9_alt_exit_card :
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl9) ∧ validSeqX 9 b09alt l = true)) ∧
    L.length = 191616
#stmt rung9_exit_cntT :
    cntT partner bC5 bZero norm5 9 0 (2, 5, 0, 2, 0) (codesOf pl9) = 26112
#stmt rung9_exit_cnt :
    cntValidX (2, 5, 0, 2, 0) (rungHex pl9) = 26112
#stmt rung9_entry_cntT :
    cntT (fun x => x) bC5 bZero norm5 9 0 (2, 5, 0, 2, 0) (codesOf pl9) = 26112
#stmt rung9_exit_card :
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl9) ∧ validSeqX 9 b09 l = true)) ∧ L.length = 26112
#stmt rung9_witness :
    [63, 0, 2, 16, 4, 8, 32, 1, 55, 59, 61, 47, 31, 62, 30, 33, 18, 45, 12, 51].Perm (seqHex pl9) ∧
    validSeq 9 b09 [63, 0, 2, 16, 4, 8, 32, 1, 55, 59, 61, 47, 31, 62, 30, 33, 18, 45, 12, 51] = true ∧
    validSeqX 9 b09 [63, 0, 2, 16, 4, 8, 32, 1, 55, 59, 61, 47, 31, 62, 30, 33, 18, 45, 12, 51] = false
#stmt pairs13_14_hex :
    rungHex pl1314 = [33, 30, 18, 45]
#stmt pairs13_14_len :
    (seqHex pl1314).length = 2*2+2
#stmt pairs13_14_entry_cnt :
    cntValid (0, 1, 0, 1, 0) (rungHex pl1314) = 4
#stmt pairs13_14_entry_card :
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl1314) ∧ validSeq 2 [0, 1, 0, 1, 0] l = true)) ∧
    L.length = 4
#stmt pairs13_14_cands_agree :
    (cands pl1314).all
    (fun l => validSeq 2 [0, 1, 0, 1, 0] l == validSeqX 2 [0, 1, 0, 1, 0] l) = true
#stmt pairs13_14_same_orderings :
  ∀ (l : List Nat) (hp : l.Perm (seqHex pl1314)),
    validSeq 2 [0, 1, 0, 1, 0] l = validSeqX 2 [0, 1, 0, 1, 0] l

/- every constant of the module, internal names included: how many, and how many are axioms -/
run_cmd liftTermElabM do
  let env ← getEnv
  let some i := env.header.moduleNames.findIdx? (· == `RungEntryExit) | throwError "MODSCAN_ERROR module not found"
  let data := env.header.moduleData[i]!
  let ax := data.constants.filter (fun c => c matches .axiomInfo _)
  logInfo m!"MODSCAN RungEntryExit constants={data.constants.size} axioms={ax.size}"

end RungAnchors
STATEMENTS
sed -n -e 's/^#stmt \([^ ]*\) :$/STMT_OK RungAnchors.\1/p' -e 's/^#defn \([^ ]*\) :=$/DEFN_OK RungAnchors.\1/p' \
  "$W/Statements_RungEntryExit.lean" > "$W/statements.expect" || verdict "$T=FAIL leg=WORKDIR cannot write statements.expect" 1
[ -z "$(sort "$W/statements.expect" | uniq -d)" ] || verdict "$T=FAIL leg=STATEMENTS a statement is pinned twice workdir=$W" 1
stmt_lines=$(grep -c '' "$W/statements.expect")
echo "MODSCAN RungEntryExit constants=$EXPECT_MODULE_CONSTANTS axioms=0" >> "$W/statements.expect" || verdict "$T=FAIL leg=WORKDIR cannot write statements.expect" 1
(cd "$W" && LEAN_PATH=$W "$LEAN_BIN" -DwarningAsError=true Statements_RungEntryExit.lean) > "$W/statements.out" 2>&1; rc=$?
if [ "$rc" -ne 0 ] || [ "$stmt_lines" != "$EXPECT_STATEMENT_LINES" ] || ! cmp -s "$W/statements.out" "$W/statements.expect"; then
  cat "$W/statements.out"
  verdict "$T=FAIL leg=STATEMENTS rc=$rc pinned=$stmt_lines expected_pinned=$EXPECT_STATEMENT_LINES output_is_expected=$(cmp -s "$W/statements.out" "$W/statements.expect" && echo yes || echo no) workdir=$W" 1
fi

# CENSUS
(cd "$W" && LEAN_PATH=$W "$LEAN_BIN" AxiomCensus_RungEntryExit.lean) > "$W/census.out" 2>&1; rc=$?
total=$(grep -c '' "$W/census.out")
ok=$(grep -c -E -- "$CENSUS_OK_RE" "$W/census.out")
names=$(sed -n 's/^AXSCAN_OK \([^ ]*\) :: .*/\1/p' "$W/census.out" | sort -u | grep -c '')
complete=$(grep -c '^AXSCAN_COMPLETE' "$W/census.out")
last=$(tail -n 1 "$W/census.out")
if [ "$rc" -ne 0 ] || [ "$last" != "AXSCAN_COMPLETE RungEntryExit constants=$EXPECT_CONSTANTS hits=0" ] || [ "$complete" != 1 ] \
   || [ "$ok" != "$EXPECT_CONSTANTS" ] || [ "$names" != "$EXPECT_CONSTANTS" ] || [ "$total" != "$((EXPECT_CONSTANTS + 1))" ]; then
  cat "$W/census.out"
  verdict "$T=FAIL leg=CENSUS rc=$rc expected_constants=$EXPECT_CONSTANTS ok_lines=$ok distinct_names=$names complete_lines=$complete total_lines=$total workdir=$W" 1
fi

if [ "$KEEP" != 1 ]; then
  for f in $FILES $MARK; do rm -f "${W:?}/$f"; done
  rmdir "${W:?}" 2>/dev/null
fi
verdict "$T=PASS entry=$EXPECT_ENTRY exit=$EXPECT_EXIT blind=$EXPECT_BLIND base_axiom_lines=$base_lines module_axiom_lines=$EXPECT_MODULE_LINES statements=$EXPECT_STATEMENT_LINES constants=$EXPECT_CONSTANTS peak_kb=${peak_kb:-unmeasured} wall=${wall:-unmeasured}" 0
