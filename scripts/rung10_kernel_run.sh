#!/usr/bin/env bash
# rung10_kernel_run.sh — the OPT-IN Lean kernel check of the n = 10 rung count, 123,677,568
# (lean/RungAnchors10.lean.optin). It is not part of reports/certificates/verify_all.sh: the file
# imports lean/RungAnchors.lean, and that script checks each module alone.
#
#   usage: bash scripts/rung10_kernel_run.sh [--n12] [workdir]      (run from the repository root)
#
# The last line is the verdict line. It starts with the token and carries fields after it (match the prefix):
#   RUNG10_KERNEL=PASS count=123677568 constants=<n> ...     exit 0
#   RUNG10_KERNEL=FAIL leg=<leg> ...                         exit 1
#   RUNG10_KERNEL=SKIP reason=<why>                          exit 2   (a skip is not a pass)
# The two skip reasons are no_lean (no lean binary found) and memory.
# With --n12 the n = 12 rung count, 133,118,976 (lean/RungAnchors12.lean.optin, about 21 GB), is checked
# after the n = 10 legs pass. The RUNG10_KERNEL=PASS line is printed before the n = 12 legs start, and the
# last line is then
#   RUNG12_KERNEL=PASS count=133118976 constants=<n> ...     exit 0
#   RUNG12_KERNEL=FAIL leg=<leg> ...                         exit 1
#   RUNG12_KERNEL=SKIP reason=memory ...                     exit 2
# If an n = 10 leg fails or skips, the run ends there with the RUNG10_KERNEL line.
#
# Legs (PASS needs every one):
#   USAGE      at most one work directory; the only option is --n12; anything else is refused.
#   TOOLCHAIN  `lean --version` exits 0 and prints one line on standard output, naming the version pinned in
#              lean/lean-toolchain, a file of one line. (Standard error is kept in version.err, not judged.)
#   MEMORY     MemAvailable is at least RUNG10_MIN_GB (default 8, a whole number of at most four digits).
#              RUNG10_FORCE=1 runs anyway.
#   BASE       lean/RungAnchors.lean has the sha256 pinned below (the text the opt-in file was checked against;
#              if that module changes, this leg fails until the opt-in file is re-checked and the pin updated),
#              compiles (exit 0, warnings are errors), and its output is exactly the pinned number of in-file
#              `#print axioms` reports, all within [propext, Classical.choice, Quot.sound].
#   MODULE     the opt-in file, copied as RungAnchors10.lean, compiles against it (exit 0, warnings are errors)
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
#              comment, a changed hypothesis, a changed budget or a changed pair list does not pass. The same file
#              then counts every constant of the compiled module, internal names included: the number is
#              pinned, and none may be an axiom.
#   CENSUS     lean/AxiomCensus.lean.in has the sha256 pinned below (checked before anything is compiled). Run
#              over every non-internal constant of RungAnchors10: the pinned number of whole-line AXSCAN_OK
#              reports with distinct names, then one final AXSCAN_COMPLETE line with that number and hits=0,
#              and nothing else. Compiler-generated internal names are not census roots; they are covered
#              only as dependencies of the roots. The STATEMENTS leg also counts every constant of the module,
#              internal names included, and requires that none is an axiom.
#
#   N12        (--n12 only) MemAvailable is at least RUNG12_MIN_GB (default 24, a whole number of at most four
#              digits; RUNG12_FORCE=1 runs anyway); then the MODULE, STATEMENTS and CENSUS legs for RungAnchors12.
#
# What a PASS does not say: nothing here runs solve.c or sat.py. The file is about sequences and their count.
# The memory leg reads the host's MemAvailable; inside a memory-limited container that can overstate what the
# process may use. The leg only avoids a predictable out-of-memory kill, and a kill is a FAIL, never a PASS.
#
# The work directory (default: a fresh mktemp directory, removed on PASS) keeps the outputs:
#   base.out  module.out  module.time  statements.out  census.out  version.out  version.err
#   (and module12.out  module12.time  statements12.out  census12.out)
# A work directory given on the command line must be new, empty, or one an earlier run of these scripts made
# (it holds the marker file .roae_kernel_run_workdir). Its path must not hold a colon: LEAN_PATH is a
# colon-separated list. In such a directory the files this script writes (copied sources, compiled modules and
# outputs of an earlier run) are removed first. Nothing is ever removed from any other directory.
# LEAN=/path/to/lean overrides the binary (default: lean on PATH, else $HOME/.elan/bin/lean).
set -u
# Q-1574: bash's [0-9] follows the locale; in C it is the ten ASCII digits (see MEMORY below).
export LC_ALL=C
EXPECT_COUNT=123677568
EXPECT_BASE_SHA256=1203c02f00a33d2a04c46581f3c7094c6840c87ea500c3f7e68672514a748ecf
EXPECT_BASE_LINES=144
EXPECT_CENSUS_SHA256=8f0129aa1a4e1bc7b7562ee0b190687e1cb71328ebc16e5974e4e4e04c68566c
EXPECT_MODULE_LINES=22
EXPECT_STATEMENT_LINES=28
EXPECT_CONSTANTS=36
EXPECT_MODULE_CONSTANTS=60
AX='(propext|Classical\.choice|Quot\.sound)'
ALLOW_RE="^'[^']+' (does not depend on any axioms|depends on axioms: \[$AX(, $AX)*\])\$"
CENSUS_OK_RE="^AXSCAN_OK [^ ]+ :: \[($AX(, $AX)*)?\]\$"
T=RUNG10_KERNEL
verdict() { echo "$1"; exit "$2"; }

N12=0; W_ARG=; dirs=0
for a in "$@"; do
  case $a in
    --n12) N12=1 ;;
    -*) verdict "$T=FAIL leg=USAGE unknown option" 1 ;;
    *) dirs=$((dirs + 1)); W_ARG=$a ;;
  esac
done
[ "$dirs" -le 1 ] || verdict "$T=FAIL leg=USAGE at most one work directory" 1
[ -f lean/RungAnchors10.lean.optin ] && [ -f lean/RungAnchors.lean ] \
  && [ -f lean/AxiomCensus.lean.in ] && [ -f lean/lean-toolchain ] || verdict "$T=FAIL leg=LAYOUT run from the repository root" 1
[ "$N12" != 1 ] || [ -f lean/RungAnchors12.lean.optin ] || verdict "$T=FAIL leg=LAYOUT --n12 needs lean/RungAnchors12.lean.optin" 1

LEAN_BIN=${LEAN:-}
if [ -z "$LEAN_BIN" ]; then
  if command -v lean >/dev/null 2>&1; then LEAN_BIN=lean
  elif [ -x "${HOME:-}/.elan/bin/lean" ]; then LEAN_BIN="${HOME:-}/.elan/bin/lean"
  else verdict "$T=SKIP reason=no_lean" 2; fi
fi

FILES="RungAnchors.lean RungAnchors.olean lean-toolchain RungAnchors10.lean RungAnchors10.olean
  AxiomCensus_RungAnchors10.lean Statements_RungAnchors10.lean base.out module.expect module.out module.time
  statements.expect statements.out census.out version.out version.err"
MARK=.roae_kernel_run_workdir
FILES="$FILES RungAnchors12.lean RungAnchors12.olean AxiomCensus_RungAnchors12.lean Statements_RungAnchors12.lean
  module12.expect module12.out module12.time statements12.expect statements12.out census12.out"
if [ -n "$W_ARG" ]; then W=$W_ARG; KEEP=1
  case $W in *:*|*'
'*) verdict "$T=FAIL leg=WORKDIR the path of the work directory holds a colon or a newline (LEAN_PATH is a colon-separated list)" 1 ;; esac
  mkdir -p "$W" || verdict "$T=FAIL leg=WORKDIR" 1
else W=$(mktemp -d "${TMPDIR:-/tmp}/rung10_kernel.XXXXXX") || verdict "$T=FAIL leg=WORKDIR" 1; KEEP=0; fi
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
cp lean/RungAnchors.lean lean/lean-toolchain "$W/" && cp lean/RungAnchors10.lean.optin "$W/RungAnchors10.lean" \
  && sed 's/MODNAME/RungAnchors10/g' lean/AxiomCensus.lean.in > "$W/AxiomCensus_RungAnchors10.lean" \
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
# RUNG10_MIN_GB=1٣ passed this case (RUNG12_MIN_GB at the n = 12 leg the same), the memory test errored,
# the SKIP was not taken and the Lean run started. LC_ALL=C is now exported at the top, both cases list the
# ten ASCII digits, and each SKIP is taken unless its `-ge` test succeeds.
min_gb=${RUNG10_MIN_GB:-8}
case $min_gb in ''|*[!0123456789]*|?????*) verdict "$T=FAIL leg=MEMORY RUNG10_MIN_GB must be a whole number of GB of at most four digits" 1 ;; esac
avail_kb=$(sed -n 's/^MemAvailable:[[:space:]]*\([0-9]*\) kB$/\1/p' /proc/meminfo 2>/dev/null | head -n 1)
case $avail_kb in ''|*[!0-9]*) avail_kb=0 ;; esac
if ! [ "$((avail_kb / 1048576))" -ge "$min_gb" ] && [ "${RUNG10_FORCE:-0}" != 1 ]; then   # Q-1574: an error skips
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
'RungAnchors.tryQ_eq' depends on axioms: [propext, Quot.sound]
'RungAnchors.hexOf_cons' does not depend on any axioms
'RungAnchors.mem_hexOf' depends on axioms: [propext, Quot.sound]
'RungAnchors.sum_hexOf' does not depend on any axioms
'RungAnchors.hexOf_erase' depends on axioms: [propext, Quot.sound]
'RungAnchors.cntZ_succ' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.cntZ_close' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.cntZ_enter' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.cntZ_pairs' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.cntValid_eq_cntQ' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.b010_total' does not depend on any axioms
'RungAnchors.deriveB0_rung10_b010' depends on axioms: [propext]
'RungAnchors.rung10_hex' depends on axioms: [propext]
'RungAnchors.rung10_len' depends on axioms: [propext]
'RungAnchors.rung10_codes' depends on axioms: [propext]
'RungAnchors.rung10_hexOf' depends on axioms: [propext]
'RungAnchors.rung10_cntQ' depends on axioms: [propext]
'RungAnchors.rung10_cnt' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung10_card' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung6_cntQ' depends on axioms: [propext]
'RungAnchors.rung7_cntQ' depends on axioms: [propext]
'RungAnchors.rung9_cntQ' depends on axioms: [propext]
EXPECT
expect_lines=$(grep -c '' "$W/module.expect")
directives=$(grep -c '^#print axioms ' "$W/RungAnchors10.lean")
theorems=$(sed -n 's/^theorem \([^ :]*\).*/\1/p' "$W/RungAnchors10.lean" | sort)
reported=$(sed -n 's/^#print axioms \([^ ]*\)$/\1/p' "$W/RungAnchors10.lean" | sort)
if [ "$expect_lines" != "$EXPECT_MODULE_LINES" ] || [ "$directives" != "$EXPECT_MODULE_LINES" ] || [ "$theorems" != "$reported" ]; then
  verdict "$T=FAIL leg=MODULE report count: expected=$EXPECT_MODULE_LINES expect_list=$expect_lines directives=$directives theorems_all_reported=$([ "$theorems" = "$reported" ] && echo yes || echo no) workdir=$W" 1
fi
if [ -x /usr/bin/time ]; then
  (cd "$W" && LEAN_PATH=$W /usr/bin/time -v -o module.time "$LEAN_BIN" -DwarningAsError=true -o RungAnchors10.olean RungAnchors10.lean) > "$W/module.out" 2>&1; rc=$?
else
  (cd "$W" && LEAN_PATH=$W "$LEAN_BIN" -DwarningAsError=true -o RungAnchors10.olean RungAnchors10.lean) > "$W/module.out" 2>&1; rc=$?
  : > "$W/module.time"
fi
if [ "$rc" -ne 0 ] || [ ! -s "$W/RungAnchors10.olean" ] || ! cmp -s "$W/module.out" "$W/module.expect"; then
  cat "$W/module.out"
  verdict "$T=FAIL leg=MODULE rc=$rc output_is_expected=$(cmp -s "$W/module.out" "$W/module.expect" && echo yes || echo no) workdir=$W" 1
fi
peak_kb=$(sed -n 's/^[[:space:]]*Maximum resident set size (kbytes): \([0-9]*\)$/\1/p' "$W/module.time" | head -n 1)
wall=$(sed -n 's/^[[:space:]]*Elapsed (wall clock) time (h:mm:ss or m:ss): \(.*\)$/\1/p' "$W/module.time" | head -n 1)

# STATEMENTS
cat > "$W/Statements_RungAnchors10.lean" <<'STATEMENTS' || verdict "$T=FAIL leg=WORKDIR cannot write the statements file" 1
import Lean
import RungAnchors10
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

#defn hexOf :=
    fun (cs : List Nat) =>
    cs.flatMap fun q => [q / 64, q % 64]
#defn pairCodes :=
    fun (pl : List Nat) =>
    (kwPairs pl).map fun q => q.1 * 64 + q.2
#defn goodCodes :=
    fun (cs : List Nat) =>
    cs.all fun q => partner (q / 64) == q % 64 && partner (q % 64) == q / 64 && q / 64 != q % 64
#defn b010 :=
    [1, 6, 0, 3, 0]
#stmt tryQ.eq_def :
  ∀ {β : Type} (bstep : Nat → β → Option β) (normB : β → (β → Nat) → Nat)
    (rec : Nat → β → List Nat → Nat) (d x : Nat) (b : β) (r : List Nat),
    tryQ bstep normB rec d x b r =
    match bstep d b with
    | some b' => force x fun x' => normB b' fun b'' => forceL r fun r' => rec x' b'' r'
    | none => 0
#stmt cntQ.eq_def :
  ∀ {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool) (normB : β → (β → Nat) → Nat)
    (x1 : Nat) (x2 : Nat) (x3 : β) (x4 : List Nat),
    cntQ bstep bfin normB x1 x2 x3 x4 =
    match x1, x2, x3, x4 with
    | 0, _, b, _ => if bfin b then 1 else 0
    | k+1, last, b, rem =>
        goZ (fun q r => tryQ bstep normB (cntQ bstep bfin normB k) (ham last (q / 64)) (q % 64) b r
                      + tryQ bstep normB (cntQ bstep bfin normB k) (ham last (q % 64)) (q / 64) b r)
          [] rem
#stmt tryQ_eq :
  ∀ {β : Type} (bstep : Nat → β → Option β) (normB : β → (β → Nat) → Nat)
    (hB : ∀ b f, normB b f = f b) (rec : Nat → β → List Nat → Nat) (d x : Nat) (b : β)
    (r : List Nat),
    tryQ bstep normB rec d x b r =
    match bstep d b with
    | some b' => rec x b' r
    | none => 0
#stmt hexOf_cons :
  ∀ (c : Nat) (t : List Nat),
    hexOf (c :: t) = c / 64 :: c % 64 :: hexOf t
#stmt mem_hexOf :
  ∀ (cs : List Nat) (q : Nat) (h : q ∈ cs),
    q / 64 ∈ hexOf cs ∧ q % 64 ∈ hexOf cs
#stmt sum_hexOf :
  ∀ (G : Nat → Nat),
    ∀ cs : List Nat,
    ((hexOf cs).map G).sum = (cs.map fun q => G (q / 64) + G (q % 64)).sum
#stmt hexOf_erase :
    ∀ (cs : List Nat) (q : Nat), q ∈ cs → (hexOf cs).Nodup →
    q / 64 ≠ q % 64 →
    ((hexOf cs).erase (q / 64)).erase (q % 64) = hexOf (cs.erase q) ∧
    ((hexOf cs).erase (q % 64)).erase (q / 64) = hexOf (cs.erase q)
#stmt cntZ_succ :
  ∀ {σ : Type} (step : σ → Nat → σ) (fin alive : σ → Bool) (norm : σ → (σ → Nat) → Nat)
    (hnorm : ∀ s f, norm s f = f s) (k : Nat) (s : σ) (rem : List Nat) (hnd : rem.Nodup),
    cntZ step fin alive norm (k+1) s rem =
    (rem.map fun x => if alive (step s x) = true
    then cntZ step fin alive norm k (step s x) (rem.erase x) else 0).sum
#stmt cntZ_close :
  ∀ {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool)
    (norm : WSt β → (WSt β → Nat) → Nat) (hnorm : ∀ s f, norm s f = f s) (j a last : Nat)
    (b : β) (rem : List Nat) (hnd : rem.Nodup) (hp : partner a ∈ rem),
    cntZ (stepW bstep) (finW bfin) aliveW norm (j+1) (some (some a, last, b)) rem =
    cntZ (stepW bstep) (finW bfin) aliveW norm j (some (none, partner a, b))
    (rem.erase (partner a))
#stmt cntZ_enter :
  ∀ {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool)
    (norm : WSt β → (WSt β → Nat) → Nat) (hnorm : ∀ s f, norm s f = f s) (j e x last : Nat)
    (b : β) (H : List Nat) (hnd : H.Nodup) (hx : x ∈ H) (hex : x ≠ e) (hp : partner e = x),
    (if aliveW (stepW bstep (some (none, last, b)) e) = true
    then cntZ (stepW bstep) (finW bfin) aliveW norm (j+1)
          (stepW bstep (some (none, last, b)) e) (H.erase e) else 0) =
    match bstep (ham last e) b with
    | some b' => cntZ (stepW bstep) (finW bfin) aliveW norm j (some (none, x, b'))
                    ((H.erase e).erase x)
    | none => 0
#stmt cntZ_pairs :
  ∀ {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool)
    (norm : WSt β → (WSt β → Nat) → Nat) (hnorm : ∀ s f, norm s f = f s)
    (normB : β → (β → Nat) → Nat) (hB : ∀ b f, normB b f = f b),
    ∀ (k last : Nat) (b : β) (cs : List Nat), cs.Nodup → (hexOf cs).Nodup →
    goodCodes cs = true →
    cntZ (stepW bstep) (finW bfin) aliveW norm (2*k) (some (none, last, b)) (hexOf cs)
    = cntQ bstep bfin normB k last b cs
#stmt cntValid_eq_cntQ :
  ∀ (b : B5) (n : Nat) (cs : List Nat) (hnd : cs.Nodup) (hh : (hexOf cs).Nodup)
    (hg : goodCodes cs = true) (hlen : (hexOf cs).length = 2*n),
    cntValid b (hexOf cs) = cntQ bC5 bZero norm5 n 0 b cs
#stmt b010_total :
    b010.sum = 10
#stmt deriveB0_rung10_b010 :
    deriveB0 pl10 = some b010
#stmt rung10_hex :
    rungHex pl10 =
    [2, 16, 4, 8, 32, 1, 55, 59, 61, 47, 31, 62, 7, 56, 25, 38, 52, 11, 21, 42]
#stmt rung10_len :
    (seqHex pl10).length = 2*10+2
#stmt rung10_codes :
    pairCodes pl10 = [144, 264, 2049, 3579, 3951, 2046, 504, 1638, 3339, 1386]
#stmt rung10_hexOf :
    hexOf (pairCodes pl10) = rungHex pl10
#stmt rung10_cntQ :
    cntQ bC5 bZero norm5 10 0 (1, 6, 0, 3, 0) (pairCodes pl10) = 123677568
#stmt rung10_cnt :
    cntValid (1, 6, 0, 3, 0) (rungHex pl10) = 123677568
#stmt rung10_card :
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl10) ∧ validSeq 10 b010 l = true)) ∧
    L.length = 123677568
#stmt rung6_cntQ :
    cntQ bC5 bZero norm5 6 0 (1, 4, 0, 1, 0) (pairCodes pl6) = 1920
#stmt rung7_cntQ :
    cntQ bC5 bZero norm5 7 0 (1, 5, 0, 1, 0) (pairCodes pl7) = 38016
#stmt rung9_cntQ :
    cntQ bC5 bZero norm5 9 0 (2, 5, 0, 2, 0) (pairCodes pl9) = 26112

/- every constant of the module, internal names included: how many, and how many are axioms -/
run_cmd liftTermElabM do
  let env ← getEnv
  let some i := env.header.moduleNames.findIdx? (· == `RungAnchors10) | throwError "MODSCAN_ERROR module not found"
  let data := env.header.moduleData[i]!
  let ax := data.constants.filter (fun c => c matches .axiomInfo _)
  logInfo m!"MODSCAN RungAnchors10 constants={data.constants.size} axioms={ax.size}"

end RungAnchors
STATEMENTS
sed -n -e 's/^#stmt \([^ ]*\) :$/STMT_OK RungAnchors.\1/p' -e 's/^#defn \([^ ]*\) :=$/DEFN_OK RungAnchors.\1/p' \
  "$W/Statements_RungAnchors10.lean" > "$W/statements.expect" || verdict "$T=FAIL leg=WORKDIR cannot write statements.expect" 1
[ -z "$(sort "$W/statements.expect" | uniq -d)" ] || verdict "$T=FAIL leg=STATEMENTS a statement is pinned twice workdir=$W" 1
stmt_lines=$(grep -c '' "$W/statements.expect")
echo "MODSCAN RungAnchors10 constants=$EXPECT_MODULE_CONSTANTS axioms=0" >> "$W/statements.expect" || verdict "$T=FAIL leg=WORKDIR cannot write statements.expect" 1
(cd "$W" && LEAN_PATH=$W "$LEAN_BIN" -DwarningAsError=true Statements_RungAnchors10.lean) > "$W/statements.out" 2>&1; rc=$?
if [ "$rc" -ne 0 ] || [ "$stmt_lines" != "$EXPECT_STATEMENT_LINES" ] || ! cmp -s "$W/statements.out" "$W/statements.expect"; then
  cat "$W/statements.out"
  verdict "$T=FAIL leg=STATEMENTS rc=$rc pinned=$stmt_lines expected_pinned=$EXPECT_STATEMENT_LINES output_is_expected=$(cmp -s "$W/statements.out" "$W/statements.expect" && echo yes || echo no) workdir=$W" 1
fi

# CENSUS
(cd "$W" && LEAN_PATH=$W "$LEAN_BIN" AxiomCensus_RungAnchors10.lean) > "$W/census.out" 2>&1; rc=$?
total=$(grep -c '' "$W/census.out")
ok=$(grep -c -E -- "$CENSUS_OK_RE" "$W/census.out")
names=$(sed -n 's/^AXSCAN_OK \([^ ]*\) :: .*/\1/p' "$W/census.out" | sort -u | grep -c '')
complete=$(grep -c '^AXSCAN_COMPLETE' "$W/census.out")
last=$(tail -n 1 "$W/census.out")
if [ "$rc" -ne 0 ] || [ "$last" != "AXSCAN_COMPLETE RungAnchors10 constants=$EXPECT_CONSTANTS hits=0" ] || [ "$complete" != 1 ] \
   || [ "$ok" != "$EXPECT_CONSTANTS" ] || [ "$names" != "$EXPECT_CONSTANTS" ] || [ "$total" != "$((EXPECT_CONSTANTS + 1))" ]; then
  cat "$W/census.out"
  verdict "$T=FAIL leg=CENSUS rc=$rc expected_constants=$EXPECT_CONSTANTS ok_lines=$ok distinct_names=$names complete_lines=$complete total_lines=$total workdir=$W" 1
fi

cleanup() { [ "$KEEP" = 1 ] || { for f in $FILES $MARK; do rm -f "${W:?}/$f"; done; rmdir "${W:?}" 2>/dev/null; }; }
PASS10="$T=PASS count=$EXPECT_COUNT base_axiom_lines=$base_lines module_axiom_lines=$EXPECT_MODULE_LINES statements=$EXPECT_STATEMENT_LINES constants=$EXPECT_CONSTANTS peak_kb=${peak_kb:-unmeasured} wall=${wall:-unmeasured}"
if [ "$N12" != 1 ]; then
  cleanup
  verdict "$PASS10" 0
fi
echo "$PASS10"

# N12
T=RUNG12_KERNEL
EXPECT_COUNT12=133118976
EXPECT_MODULE_LINES12=9
EXPECT_STATEMENT_LINES12=10
EXPECT_CONSTANTS12=10
EXPECT_MODULE_CONSTANTS12=20
cp lean/RungAnchors12.lean.optin "$W/RungAnchors12.lean" \
  && sed 's/MODNAME/RungAnchors12/g' lean/AxiomCensus.lean.in > "$W/AxiomCensus_RungAnchors12.lean" \
  || verdict "$T=FAIL leg=WORKDIR copy failed" 1
min_gb=${RUNG12_MIN_GB:-24}
case $min_gb in ''|*[!0123456789]*|?????*) verdict "$T=FAIL leg=MEMORY RUNG12_MIN_GB must be a whole number of GB of at most four digits" 1 ;; esac
avail_kb=$(sed -n 's/^MemAvailable:[[:space:]]*\([0-9]*\) kB$/\1/p' /proc/meminfo 2>/dev/null | head -n 1)
case $avail_kb in ''|*[!0-9]*) avail_kb=0 ;; esac
if ! [ "$((avail_kb / 1048576))" -ge "$min_gb" ] && [ "${RUNG12_FORCE:-0}" != 1 ]; then   # Q-1574: an error skips
  verdict "$T=SKIP reason=memory available_gb=$((avail_kb / 1048576)) needed_gb=$min_gb" 2
fi
cat > "$W/module12.expect" <<'EXPECT' || verdict "$T=FAIL leg=WORKDIR cannot write module12.expect" 1
'RungAnchors.b012_total' does not depend on any axioms
'RungAnchors.deriveB0_rung12_b012' depends on axioms: [propext]
'RungAnchors.rung12_hex' depends on axioms: [propext]
'RungAnchors.rung12_len' depends on axioms: [propext]
'RungAnchors.rung12_codes' depends on axioms: [propext]
'RungAnchors.rung12_hexOf' depends on axioms: [propext]
'RungAnchors.rung12_cntQ' depends on axioms: [propext]
'RungAnchors.rung12_cnt' depends on axioms: [propext, Classical.choice, Quot.sound]
'RungAnchors.rung12_card' depends on axioms: [propext, Classical.choice, Quot.sound]
EXPECT
expect_lines=$(grep -c '' "$W/module12.expect")
directives=$(grep -c '^#print axioms ' "$W/RungAnchors12.lean")
theorems=$(sed -n 's/^theorem \([^ :]*\).*/\1/p' "$W/RungAnchors12.lean" | sort)
reported=$(sed -n 's/^#print axioms \([^ ]*\)$/\1/p' "$W/RungAnchors12.lean" | sort)
if [ "$expect_lines" != "$EXPECT_MODULE_LINES12" ] || [ "$directives" != "$EXPECT_MODULE_LINES12" ] || [ "$theorems" != "$reported" ]; then
  verdict "$T=FAIL leg=MODULE report count: expected=$EXPECT_MODULE_LINES12 expect_list=$expect_lines directives=$directives theorems_all_reported=$([ "$theorems" = "$reported" ] && echo yes || echo no) workdir=$W" 1
fi
if [ -x /usr/bin/time ]; then
  (cd "$W" && LEAN_PATH=$W /usr/bin/time -v -o module12.time "$LEAN_BIN" -DwarningAsError=true -o RungAnchors12.olean RungAnchors12.lean) > "$W/module12.out" 2>&1; rc=$?
else
  (cd "$W" && LEAN_PATH=$W "$LEAN_BIN" -DwarningAsError=true -o RungAnchors12.olean RungAnchors12.lean) > "$W/module12.out" 2>&1; rc=$?
  : > "$W/module12.time"
fi
if [ "$rc" -ne 0 ] || [ ! -s "$W/RungAnchors12.olean" ] || ! cmp -s "$W/module12.out" "$W/module12.expect"; then
  cat "$W/module12.out"
  verdict "$T=FAIL leg=MODULE rc=$rc output_is_expected=$(cmp -s "$W/module12.out" "$W/module12.expect" && echo yes || echo no) workdir=$W" 1
fi
peak_kb=$(sed -n 's/^[[:space:]]*Maximum resident set size (kbytes): \([0-9]*\)$/\1/p' "$W/module12.time" | head -n 1)
wall=$(sed -n 's/^[[:space:]]*Elapsed (wall clock) time (h:mm:ss or m:ss): \(.*\)$/\1/p' "$W/module12.time" | head -n 1)
cat > "$W/Statements_RungAnchors12.lean" <<'STATEMENTS' || verdict "$T=FAIL leg=WORKDIR cannot write the statements file" 1
import Lean
import RungAnchors12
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

#defn b012 :=
    [1, 8, 1, 2, 0]
#stmt b012_total :
    b012.sum = 12
#stmt deriveB0_rung12_b012 :
    deriveB0 pl12 = some b012
#stmt rung12_hex :
    rungHex pl12 =
    [2, 16, 4, 8, 32, 1, 55, 59, 61, 47, 31, 62, 17, 34, 3, 48, 40, 5, 20, 10, 24, 6, 9, 36]
#stmt rung12_len :
    (seqHex pl12).length = 2*12+2
#stmt rung12_codes :
    pairCodes pl12 = [144, 264, 2049, 3579, 3951, 2046, 1122, 240, 2565, 1290, 1542, 612]
#stmt rung12_hexOf :
    hexOf (pairCodes pl12) = rungHex pl12
#stmt rung12_cntQ :
    cntQ bC5 bZero norm5 12 0 (1, 8, 1, 2, 0) (pairCodes pl12) = 133118976
#stmt rung12_cnt :
    cntValid (1, 8, 1, 2, 0) (rungHex pl12) = 133118976
#stmt rung12_card :
    ∃ L : List (List Nat), L.Nodup ∧
    (∀ l, l ∈ L ↔ (l.Perm (seqHex pl12) ∧ validSeq 12 b012 l = true)) ∧
    L.length = 133118976

/- every constant of the module, internal names included: how many, and how many are axioms -/
run_cmd liftTermElabM do
  let env ← getEnv
  let some i := env.header.moduleNames.findIdx? (· == `RungAnchors12) | throwError "MODSCAN_ERROR module not found"
  let data := env.header.moduleData[i]!
  let ax := data.constants.filter (fun c => c matches .axiomInfo _)
  logInfo m!"MODSCAN RungAnchors12 constants={data.constants.size} axioms={ax.size}"

end RungAnchors
STATEMENTS
sed -n -e 's/^#stmt \([^ ]*\) :$/STMT_OK RungAnchors.\1/p' -e 's/^#defn \([^ ]*\) :=$/DEFN_OK RungAnchors.\1/p' \
  "$W/Statements_RungAnchors12.lean" > "$W/statements12.expect" || verdict "$T=FAIL leg=WORKDIR cannot write statements12.expect" 1
[ -z "$(sort "$W/statements12.expect" | uniq -d)" ] || verdict "$T=FAIL leg=STATEMENTS a statement is pinned twice workdir=$W" 1
stmt_lines=$(grep -c '' "$W/statements12.expect")
echo "MODSCAN RungAnchors12 constants=$EXPECT_MODULE_CONSTANTS12 axioms=0" >> "$W/statements12.expect" || verdict "$T=FAIL leg=WORKDIR cannot write statements12.expect" 1
(cd "$W" && LEAN_PATH=$W "$LEAN_BIN" -DwarningAsError=true Statements_RungAnchors12.lean) > "$W/statements12.out" 2>&1; rc=$?
if [ "$rc" -ne 0 ] || [ "$stmt_lines" != "$EXPECT_STATEMENT_LINES12" ] || ! cmp -s "$W/statements12.out" "$W/statements12.expect"; then
  cat "$W/statements12.out"
  verdict "$T=FAIL leg=STATEMENTS rc=$rc pinned=$stmt_lines expected_pinned=$EXPECT_STATEMENT_LINES12 output_is_expected=$(cmp -s "$W/statements12.out" "$W/statements12.expect" && echo yes || echo no) workdir=$W" 1
fi
(cd "$W" && LEAN_PATH=$W "$LEAN_BIN" AxiomCensus_RungAnchors12.lean) > "$W/census12.out" 2>&1; rc=$?
total=$(grep -c '' "$W/census12.out")
ok=$(grep -c -E -- "$CENSUS_OK_RE" "$W/census12.out")
names=$(sed -n 's/^AXSCAN_OK \([^ ]*\) :: .*/\1/p' "$W/census12.out" | sort -u | grep -c '')
complete=$(grep -c '^AXSCAN_COMPLETE' "$W/census12.out")
last=$(tail -n 1 "$W/census12.out")
if [ "$rc" -ne 0 ] || [ "$last" != "AXSCAN_COMPLETE RungAnchors12 constants=$EXPECT_CONSTANTS12 hits=0" ] || [ "$complete" != 1 ] \
   || [ "$ok" != "$EXPECT_CONSTANTS12" ] || [ "$names" != "$EXPECT_CONSTANTS12" ] || [ "$total" != "$((EXPECT_CONSTANTS12 + 1))" ]; then
  cat "$W/census12.out"
  verdict "$T=FAIL leg=CENSUS rc=$rc expected_constants=$EXPECT_CONSTANTS12 ok_lines=$ok distinct_names=$names complete_lines=$complete total_lines=$total workdir=$W" 1
fi
cleanup
verdict "$T=PASS count=$EXPECT_COUNT12 module_axiom_lines=$EXPECT_MODULE_LINES12 statements=$EXPECT_STATEMENT_LINES12 constants=$EXPECT_CONSTANTS12 peak_kb=${peak_kb:-unmeasured} wall=${wall:-unmeasured}" 0
