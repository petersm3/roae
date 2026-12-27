#!/usr/bin/env bash
# gate_published_consistency.sh — the three classes that dominated v3 lens B's surviving yield.
#
# WHY THIS EXISTS. Two independent Fable adjudications of Codex lens-B transcripts measured the same
# thing on documents at opposite ends of the maturity range:
#   TR-12 (a July spec patched through September, 1,198 lines, 43 findings) -> 17 survived (40%)
#   TR-6  (a settled report, 15 findings)                                   ->  6 survived (40%)
# Survival did NOT fall with maturity, and 0 of 58 findings were factually wrong about their
# document. What survived was overwhelmingly CROSS-DOCUMENT DRIFT: a claim that stopped being true
# when a sibling moved. Both adjudicators concluded, independently, that buying a consistency gate
# beats buying a 158-target adversarial pass that would rediscover these same classes 158 times.
#
# Verdict token: PUBLISHED_CONSISTENCY=PASS|FAIL — grep -qx it, never gate on output shape.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2
PIN="$(dirname "$0")/gate_published_consistency.pin"
fail=0
# gpc_q GREP-ARGS... -- grep run ONCE with its output discarded; returns 0 (a match), 1 (no match) or 2
# (grep FAILED: an unreadable file, a directory, a bad regex). FV2-G3a (Codex gpt-6-astra F05-005#16):
# G8-G15 used `if grep -q ...` / `! grep -q ...` / `grep ... || true`, so a grep that failed (rc 2)
# took the "no match" branch and printed [ok]; `[ -r ]` guards only the open, and a directory passes
# it. Every leg whose PASS is the ABSENCE of a match now branches on all three values.
gpc_q() { grep "$@" >/dev/null 2>&1; local r=$?; [ "$r" -le 1 ] && return "$r"; return 2; }
# gpc_n PATTERN FILE [grep flags] -- the count `grep -c` gives, or -1 when grep cannot read FILE (Q-963,
# batch 48). `[ "$(grep -c ...)" -eq 0 ]` on an unreadable file is `[ "" -eq 0 ]`, an ERROR that `if`
# reads as false, so a FAIL arm keyed on "count is 0" or "count > 0" was skipped. Every caller compares
# so that -1 lands in its FAIL arm (`-le 0` for "must be present", `-ne 0` for "must be absent").
gpc_n() { local c r; c=$(grep "${@:3}" -c -- "$1" "$2" 2>/dev/null); r=$?
  if [ "$r" -le 1 ] && [[ "$c" =~ ^[0-9]+$ ]]; then printf '%s' "$c"; else printf '%s' -1; fi; }
# Q-966: the shared word/token matcher of doc_gates.sh (exact ids in G4, exact KEY=value in G11).
. scripts/doc_gates.d/word_match.sh 2>/dev/null && declare -F _wm_prelude >/dev/null \
  || { echo "   [FAIL] scripts/doc_gates.d/word_match.sh could not be loaded -- NOTHING was checked"; echo "PUBLISHED_CONSISTENCY=FAIL"; exit 1; }

# ---- G1: unfilled placeholder tokens in PUBLISHED text -----------------------------------------
# A reader following `[REPRO-TAG]` gets nothing: the document's own resolver command returns no
# match against any of the repository's tags. Three lens-B findings collapsed to this one grep. Q-883 (2026-09-27, Fable E4 FIX-2): the grep ran as `2>/dev/null || true`, so with reports/ absent it printed `[ok] no unfilled placeholders` over nothing; it now branches on grep's rc (0 hits, 1 none, >= 2 FAIL), checks both roots exist, prints G1_FILES_SCANNED=N and fails below G1_FLOOR (200 against 290 measured 2026-09-27: 289 files under reports/ plus README.md), and any of those failures forces PUBLISHED_CONSISTENCY=FAIL through G1_ERR at the ratchet. G1_ROOT overrides the directory scanned (default the repo root), for the red tests, the way G19_DOC does for G19.
echo "== G1: unfilled placeholders in published reports =="
_G1R=${G1_ROOT:-.}; G1_ERR=0; G1_FLOOR=200; G1_SCANNED=0; G1=""; _g1rc=0; [ "$_G1R" = . ] || echo "   [note] G1: G1_ROOT overrides the scanned root to $_G1R"; if [ -d "$_G1R/reports" ] && [ -r "$_G1R/README.md" ]; then G1_SCANNED=$(( $(find "$_G1R/reports" -type f | wc -l) + 1 )); G1=$(cd "$_G1R" || exit 2; grep -rnoE "\[(REPRO-TAG|EXPECTED-[A-Z0-9]+|STAGE-[FGT]-SHA-REGISTRY)\]" reports/ README.md); _g1rc=$?; else echo "   [FAIL] G1: $_G1R/reports/ or $_G1R/README.md is missing or unreadable -- this leg measured NOTHING"; G1_ERR=1; fi; echo "G1_FILES_SCANNED=$G1_SCANNED"; [ "$_g1rc" -le 1 ] || { echo "   [FAIL] G1: the placeholder grep failed (rc $_g1rc) -- its population is UNMEASURED, so no [ok] can be printed"; G1_ERR=1; }; [ "$G1_SCANNED" -ge "$G1_FLOOR" ] || { echo "   [FAIL] G1: $G1_SCANNED file(s) scanned, below the floor $G1_FLOOR -- a moved, emptied or narrowed reports/ tree is a broken scan, not a clean one"; G1_ERR=1; }
# FV2-G3a (Codex gpt-6-astra F06-012#5): a token inside a backtick code span (a dated correction note
# that QUOTES the historical placeholder name) or on a dated revision/correction row (the citation gate's
# dated-row shape) is not an unfilled placeholder. Measured at 4d9cc323: the four pinned hits were exactly
# those -- TR12_QUERY_PROGRAM.md:1598 (three names in one code span) and :2832 at 4d9cc323 (a v1.11 revision row, two lines further down since Q1056 added two rows above it) --
# and they let four real placeholders hide behind the pin. The hits are read back per line and only an
# occurrence OUTSIDE every code span, on a line that is not a dated row, is counted. The filter's own
# failure is G1_ERR (measured NOTHING), never an empty [ok].
if [ "$_g1rc" -eq 0 ] && [ -n "$G1" ]; then
  G1=$(printf '%s\n' "$G1" | (cd "$_G1R" && python3 -c '
import re, sys
DATED = re.compile(r"^\s*\|\s*\**\s*(?:v\d+(?:\.\d+)+|\d{4}-\d{2}-\d{2})\b")
# Q-1161 (Codex gpt-6-astra Q835-U5 #1): code spans as CommonMark reads them -- a run of N backticks closed by
# the next run of exactly N, and a backslash-escaped backtick outside a span opens none. And a span exempts
# only a QUOTATION of placeholder names: once its placeholders are removed it holds no letter or digit
# (`[EXPECTED-Q1]..[EXPECTED-Q9], [EXPECTED-XA], …`). A span with words around the placeholder is a
# command or an instruction a reader follows (`git checkout [REPRO-TAG]`), and its placeholder counts.
PH = re.compile(r"\[(?:REPRO-TAG|EXPECTED-[A-Z0-9]+|STAGE-[FGT]-SHA-REGISTRY)\]")
def code_spans(line):
    out, i, n = [], 0, len(line)
    while i < n:
        c = line[i]
        if c == "\\" and i + 1 < n: i += 2; continue
        if c != "`": i += 1; continue
        j = i
        while j < n and line[j] == "`": j += 1
        k = j; close = -1
        while k < n:
            if line[k] != "`": k += 1; continue
            e = k
            while e < n and line[e] == "`": e += 1
            if e - k == j - i: close = e; break
            k = e
        if close < 0: i = j; continue
        out.append((i, close, line[j:close - (j - i)])); i = close
    return out
def quoting(body):
    return not re.search(r"[A-Za-z0-9]", PH.sub("", body))
cache = {}
for raw in sys.stdin.read().split("\n"):
    if not raw: continue
    f, ln, tok = raw.split(":", 2)
    if f not in cache:
        cache[f] = open(f, encoding="utf-8", errors="replace").read().split("\n")
    line = cache[f][int(ln) - 1]
    if DATED.match(line): continue
    spans = [(a, b) for a, b, body in code_spans(line) if quoting(body)]
    outside = [m.start() for m in re.finditer(re.escape(tok), line) if not any(a <= m.start() < b for a, b in spans)]
    key = (f, ln, tok)
    cache.setdefault(key, 0); cache[key] += 1
    if cache[key] <= len(outside): print(raw)
')) || { echo "   [FAIL] G1: the placeholder post-filter failed -- its population is UNMEASURED, so no [ok] can be printed"; G1_ERR=1; }
fi
G1_N=$( [ -n "$G1" ] && echo "$G1" | grep -c . || echo 0 )
if [ -n "$G1" ]; then
  echo "$G1" | sed 's/^/   [FAIL] /'
  echo "   $G1_N unfilled placeholder(s) in published text"
  fail=1
else
  [ "$G1_ERR" -eq 0 ] && echo "   [ok]   no unfilled placeholders"
fi

# ---- G2: sampled-figure commands with no thread pin --------------------------------------------
# METHODS.md requires every reproduction command for a SAMPLED figure to carry its thread count;
# a sampled draw does not reproduce without it. Only real commands are checked -- a line must
# invoke ./solve, so prose ABOUT the estimator does not trip it.
echo "== G2: sampled-figure commands missing SOLVE_THREADS =="
# 🔴 NARROWED, and the first draft is why. Written broadly it fired on CORRECTIONS.md and
# CORRECTIONS_INVENTORY.tsv -- which MUST quote superseded commands verbatim, that being what a
# corrections ledger is for -- and on template forms (`<probes>`, `--estimate-knuth ...`) that are
# not runnable commands at all. That is the "gate correct data fails" class this project has hit
# five times, reproduced here in a gate written to stop a different one. A command only counts if
# it names a CONCRETE probe count.
# ZERO-PROBE RUNS ARE EXCLUDED, and that is not a loophole: `--estimate-knuth 0 <prefix>` performs
# no sampling at all -- it walks the prefix ladder deterministically -- so its output does not depend
# on thread count and METHODS' pin requirement, which exists for SAMPLED draws, does not apply.
# Second false-positive class found while red-testing this gate, after the corrections-ledger one.
# Q-887 (2026-10-01, the Q-883 sibling): the producer grep headed a pipeline closed by `|| true` with
# its stderr discarded, so a grep that FAILED (rc >= 2: a missing root, an unreadable file, a broken
# grep) read as zero hits; a PATH grep shim refusing only this pattern made the ratchet print "G2 fell
# to 0 ... TIGHTEN THE PIN" while the verdict stayed PASS-AT-PIN. G2 now takes G1's cure: both roots
# must exist, the producer grep runs ALONE so its rc is captured and branched on (0 hits, 1 none,
# >= 2 FAIL "population UNMEASURED"), G2_FILES_SCANNED=N is printed and must reach G2_FLOOR (250
# against 375 measured 2026-10-01 on public main: files under reports/ plus documentation/), and any
# of those failures forces PUBLISHED_CONSISTENCY=FAIL through G2_ERR at the ratchet. G2_ROOT
# overrides the directory scanned (default the repo root), for the red tests, the way G1_ROOT does.
_G2R=${G2_ROOT:-.}; G2_ERR=0; G2_FLOOR=250; G2_SCANNED=0; G2=""; _g2raw=""; _g2rc=0
[ "$_G2R" = . ] || echo "   [note] G2: G2_ROOT overrides the scanned root to $_G2R"
if [ -d "$_G2R/reports" ] && [ -r "$_G2R/reports" ] && [ -d "$_G2R/documentation" ] && [ -r "$_G2R/documentation" ]; then
  G2_SCANNED=$(find "$_G2R/reports" "$_G2R/documentation" -type f | wc -l)
  _g2raw=$(cd "$_G2R" || exit 2; grep -rnE '`[^`]*\./solve --estimate-knuth +[1-9][0-9]*[^`]*`' reports/ documentation/); _g2rc=$?
else
  echo "   [FAIL] G2: $_G2R/reports/ or $_G2R/documentation/ is missing or unreadable -- this leg measured NOTHING"; G2_ERR=1
fi
echo "G2_FILES_SCANNED=$G2_SCANNED"
[ "$_g2rc" -le 1 ] || { echo "   [FAIL] G2: the sampled-command grep failed (rc $_g2rc) -- its population is UNMEASURED, so no [ok] can be printed"; G2_ERR=1; }
[ "$G2_SCANNED" -ge "$G2_FLOOR" ] || { echo "   [FAIL] G2: $G2_SCANNED file(s) scanned, below the floor $G2_FLOOR -- a moved, emptied or narrowed reports/ or documentation/ tree is a broken scan, not a clean one"; G2_ERR=1; }
if [ "$_g2rc" -eq 0 ]; then
  G2=$(printf '%s\n' "$_g2raw" | grep -v 'SOLVE_THREADS' | grep -vE '^documentation/CORRECTIONS(_INVENTORY)?\.(md|tsv):')
fi
G2_N=$( [ -n "$G2" ] && echo "$G2" | grep -c . || echo 0 )
# Q-1411 (Fable sweep_gate2 F2): the known-open hits are pinned BY NAME, as G4's are, not by a count.
# A count pin let a NEW unpinned command hide behind a pinned one cured in the same change (measured:
# one cure plus one new command gave `G2 at its pinned 4` and PASS-AT-PIN). A row is
# `G2_EXEMPT=<file>|<key>|<reason>`; the key is the first 12 hex of sha256 over the line's unpinned
# command spans, so it is stable under line drift. Each row pins ONE hit: a second hit with the same
# key (the pinned command copied to another line of the same file) is new. A row that pins nothing is
# reported for removal. G2_N is recounted below over the hits that are NOT pinned.
_g2ex=$(sed -n 's/^G2_EXEMPT=//p' "$PIN"); _g2new=""; _g2pin=0; _g2seen=""
while IFS= read -r _h; do
  [ -n "$_h" ] || continue
  _hf=${_h%%:*}
  _hk=$(printf '%s\n' "$_h" | grep -oE '`[^`]*\./solve --estimate-knuth +[1-9][0-9]*[^`]*`' | grep -v SOLVE_THREADS | sha256sum | cut -c1-12)
  if [[ "$_hk" =~ ^[0-9a-f]{12}$ ]] && ! grep -qxF -- "${_hf}|${_hk}|" <<<"$_g2seen" \
     && awk -v k="${_hf}|${_hk}|" 'index($0, k) == 1 { f = 1 } END { exit f ? 0 : 1 }' <<<"$_g2ex"; then
    printf '   [pinned] %s\n' "$(printf '%s' "$_h" | cut -c1-120)"; _g2pin=$((_g2pin+1)); _g2seen="${_g2seen}${_hf}|${_hk}|"$'\n'
  else _g2new="${_g2new}[key ${_hf}|${_hk}] ${_h}"$'\n'; fi
done <<<"$G2"
G2_EXEMPT_STALE=0
while IFS='|' read -r _ef _ek _er; do
  [ -n "$_ef" ] || continue
  grep -qxF -- "${_ef}|${_ek}|" <<<"$_g2seen" || { echo "   [ok]   G2 exemption ${_ef}|${_ek} no longer hits -- REMOVE THAT ROW from the pin in this same commit"; G2_EXEMPT_STALE=$((G2_EXEMPT_STALE+1)); }
done <<<"$_g2ex"
G2=$(printf '%s' "$_g2new")
G2_N=$( [ -n "$G2" ] && echo "$G2" | grep -c . || echo 0 )
if [ -n "$G2" ]; then
  echo "$G2" | cut -c1-140 | sed 's/^/   [FAIL] /'
  echo "   $G2_N sampled-figure command(s) with no thread pin (plus $_g2pin pinned by name in $PIN)"
  fail=1
else
  [ "$G2_ERR" -eq 0 ] && echo "   [ok]   every published --estimate-knuth command carries a thread pin, bar $_g2pin known-open hit(s) pinned by name in $PIN"
fi

# ---- G3: disclosures that have become FALSE ----------------------------------------------------
# 🔴 THIS GATE FIRES WHEN THE ARTIFACT EXISTS. A "no public artifact" disclosure is a claim about
# the repository, and it expires silently the moment the artifact ships. Registry:
# documentation/DISCLOSURE_CHECKS.tsv, one row per disclosure with the test that proves it.
echo "== G3: published disclosures that are now stale =="
# 🔴 G3_N WAS READ AND NEVER ASSIGNED (found 2026-09-08). This leg printed [FAIL] lines while
# its ratchet compared a default 0 against a pinned 0 and could not fail, and `G3_N=7 bash …` from
# the environment reached the ratchet unchallenged. That is the exact mirror of the "G5–G16 assigned
# and never read" defect fixed the day before, whose comment sits at the ratchet below. Like G1/G2/G4,
# this leg now COUNTS ITS OWN FINDINGS: one per stale row, one per fired artifact, and one for each
# structural failure (registry unreadable, registry empty) so a leg that measured nothing is never
# indistinguishable from a leg that measured clean.
# 🔴 Q-955 (Codex Q835 P-08, A02#19; 2026-10-03): the probe's rc was read as two-valued, 0 = the
# artifact exists and ANYTHING ELSE = "[ok] still true", and both rows carried the probe `false`.
# Neither row could ever fire, and a probe that broke (a missing file, a git that failed, rc 2 or
# 128) read as the disclosure being true. The probe contract is now three-valued, like grep's:
# rc 0 = the artifact EXISTS (FAIL, the disclosure is stale), rc 1 = still true ([ok]), any other
# rc = the probe could not answer (FAIL, counted). A probe that is a constant (`false`, `true`,
# `:`, `exit N`, empty) can answer only one way and is refused as vacuous before it is run.
# G3_REG overrides the registry path, for the red tests, the way G1_ROOT does for G1.
G3_N=0
REG=${G3_REG:-documentation/DISCLOSURE_CHECKS.tsv}
[ "$REG" = documentation/DISCLOSURE_CHECKS.tsv ] || echo "   [note] G3: G3_REG overrides the registry to $REG"
if [ ! -r "$REG" ]; then
  echo "   [FAIL] $REG missing — the gate cannot run, which is a FAILURE, not a pass"; fail=1; G3_N=$((G3_N+1))
else
  n=0
  while IFS=$'\t' read -r f claim test_cmd; do
    case "$f" in ''|'#'*) continue;; esac
    n=$((n+1))
    if ! grep -qF -- "$claim" "$f" 2>/dev/null; then
      echo "   [FAIL] $f no longer contains \"$claim\" — registry row is stale; remove it"; fail=1; G3_N=$((G3_N+1)); continue
    fi
    # Q-986 (batch 44; Codex gpt-6-astra Q964-D08#8): refused by its FIRST COMMAND WORD, not by its whole
    # text with spaces removed -- `false;`, `false # no artifact yet`, `! true`, `(exit 1)` and `true &&`
    # are the same constants. Leading `!`, `(`, `{` and blanks are dropped; a comment or nothing left is
    # an empty probe; the word ends at a blank or a shell operator character.
    # FV2-G3a (Codex gpt-6-astra F05-005#13): `"true"`, `'true'`, `command true`, `env true`, `exec true`,
    # `builtin true`, `sh -c true` and `bash -c true` are the same constants; the quotes and those
    # prefixes are stripped before the word is read (hardening: no row of the registry has that shape).
    # Q-1161 (Codex gpt-6-astra Q835-U5 #2): the prefix is peeled to a FIXED POINT, and with it the words a
    # wrapper takes before its command that are options with no operand (`command -- false`, `env -i false`),
    # `NAME=value` words with no blank in the value (`env X=1 false`), and quotes opening a `sh -c` string
    # (`sh -c 'command false'`). One pass left `--`, `-i` or `command` as the first word, and the constant ran
    # as a live probe. NOT peeled (round 2, Codex Q1161-F #10): an option's operand (`env -u NAME`, `exec -a
    # NAME`) and a quoted value with a blank (`env X='a b'`); such a probe is read by its remaining first word.
    _g3w=$test_cmd
    while :; do
      _g3p=$_g3w
      _g3w=$(printf '%s' "$_g3w" | sed -E 's/^[[:space:]!({"'"'"']+//; s/^#.*//; s/^(command|env|exec|builtin)([[:space:]]+|$)//; s/^(sh|bash|dash)[[:space:]]+-[A-Za-z]*c[A-Za-z]*([[:space:]]+|$)//; s/^-[^[:space:]]*([[:space:]]+|$)//; s/^[A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*([[:space:]]+|$)//')
      [ "$_g3w" = "$_g3p" ] && break
    done
    _g3w=$(printf '%s' "$_g3w" | sed -E 's/[[:space:];&|()<>#"'"'"'].*//')
    case "$_g3w" in
      ''|false|true|:|exit|return)
        echo "   [FAIL] $f: \"$claim\" — its probe is the constant '${test_cmd}', which can never"
        echo "          fire, so this row watches nothing (Q-955). Give it a probe of the artifact."
        fail=1; G3_N=$((G3_N+1)); continue ;;
    esac
    ( eval "$test_cmd" ) >/dev/null 2>&1; _g3rc=$?
    if [ "$_g3rc" -eq 0 ]; then
      echo "   [FAIL] $f says \"$claim\" but the artifact EXISTS — the disclosure understates what"
      echo "          this repository can prove. Test that fired: $test_cmd"; fail=1; G3_N=$((G3_N+1))
    elif [ "$_g3rc" -eq 1 ]; then
      echo "   [ok]   $f: \"$claim\" still true"
    else
      echo "   [FAIL] $f: \"$claim\" — the probe could not answer (rc $_g3rc), so whether the"
      echo "          disclosure is still true is UNMEASURED (Q-955). Probe: $test_cmd"; fail=1; G3_N=$((G3_N+1))
    fi
  done < "$REG"
  [ "$n" -gt 0 ] || { echo "   [FAIL] registry has zero rows — a vacuous gate is not a passing one"; fail=1; G3_N=$((G3_N+1)); }
fi

echo
# ---- G4: a correction that names the files it propagated to, and did not ------------------------
# 🔴 THE DEFECT THIS EXISTS FOR, FOUND 2026-09-06 BY A TWO-LENS REVIEW OF README.md.
# Four of five surviving findings were ONE class: front-page bullets written 2026-07-03/26 still
# presenting results their own sources had withdrawn -- CX-26's Bayes factor, CX-27/TR-8 v1.16's
# "is decided", TR-7's "partially overlapping replicate, not an independent draw". Each correction
# updated the TR and named a propagation list; README.md was not on any of those lists, so the most
# read page in the project kept advertising withdrawn results for six weeks.
#
# Nobody was careless. The process HAS a propagation list and the list was incomplete, which is a
# thing a person forgets and a script does not. So: every file a correction NAMES must carry that
# correction's id. That is the promise the ledger makes in writing, and until now nothing checked it.
#
# 🔴 THIS IS THE WEAKER HALF OF THE PROBLEM AND SAYS SO. It catches a BROKEN promise, not a MISSING
# one -- a file that should have been on the list and never was still slips through. That half is
# not mechanically decidable (it needs "does this file repeat the withdrawn result", a semantic
# question). Fixing the checkable half is not the same as fixing the class, and pretending otherwise
# would be the exact defect this gate is named after.
#
# 🔴 Q-1411 (Fable sweep_gate2 F1): WHAT IT READS IS THE `- **Documents:**` FIELD, AND ONLY THAT. An entry
# with no such bullet names its files in prose, and this leg reads none of them. Measured 2026-12-23 on
# 97c1aa71: 669 ledger entries, 34 with the field (CX-01 to CX-35; the field was last used at CX-35).
# So this is a check on the entries that carry a target list, not on the whole ledger, and it now says
# so: it prints G4_ENTRIES_WITH_DOCUMENTS=<n>, and fewer than G4_FLOOR such entries is a FAIL (a
# re-spelled or deleted field used to give `[ok]` over nothing). The floor sits below the measurement.
# The id is read whole (`CX-36W-A`, not `CX-36`), so a suffixed entry that gains the field is checked
# against its own id.
echo "== G4: corrections that name a propagation target which lacks the correction id =="
G4_N=0; G4_FLOOR=30
if [ -r documentation/CORRECTIONS.md ]; then
  G4_OUT=$( { _wm_prelude; cat <<'PYG4'
import re, os
try: s = open("documentation/CORRECTIONS.md", errors="replace").read()
except Exception as _e: raise SystemExit('G4: cannot read documentation/CORRECTIONS.md: %s' % _e)   # F05-005#3: was SystemExit(0), an empty [ok]
bad = []; npop = 0
for e in re.split(r'\n(?=#{2,4} *CX-\d+)', s):
    m = re.match(r'#{2,4} *(CX-\d+(?:[A-Z0-9]*(?:-[A-Z0-9]+)*)?)', e)   # Q-1411 F1: the whole id, CX-36W-A not CX-36
    if not m: continue
    cx = m.group(1)
    # Q-969 (A02#22): the field ends at the next `- **Field:**` bullet, a blank line, or the END of the
    # entry -- a Documents bullet that was the entry's last field matched nothing and was skipped.
    # Q-986 (batch 44; Codex gpt-6-astra Q964-D08#9): the field is the Documents LIST ITEM, read by
    # indentation as CommonMark reads it: the bullet's line, its lazy continuation lines, and, past a
    # blank line, every line indented to the item's content column. A blank line ended the field
    # before, so `  [target](X.md)` under a blank line inside the item was never checked.
    # FV2-G3a (Codex gpt-6-astra F05-005#15): indentation is measured after tabs are expanded to the
    # CommonMark 4-column stop; a tab-indented continuation after a blank line read as lead 0 and ended
    # the field, so the links on it were never propagation-checked.
    el = [l.expandtabs(4) for l in e.split('\n')]
    dk = next((k for k, l in enumerate(el) if re.match(r'[ \t]*[-*+][ \t]+\*\*Documents:\*\*', l)), None)
    if dk is None: continue
    npop += 1
    _ind = len(el[dk]) - len(el[dk].lstrip(' '))
    _col = _ind + 2
    field, blank = [el[dk].split('**Documents:**', 1)[1]], False
    for l in el[dk + 1:]:
        if not l.strip():
            blank = True; continue
        lead = len(l) - len(l.lstrip(' '))
        if lead >= _col or (not blank and lead <= _ind + 3 and not re.match(r'[ \t]*(?:[-*+][ \t]|\d+[.)][ \t]|#{1,6}[ \t]|>|```|~~~)', l)):
            field.append(l); blank = False; continue
        break
    seen = set()
    for link in re.findall(r'\]\(([^)]+)\)', '\n'.join(field)):
        # Q-967 (Q-835 A02#20): a link is resolved RELATIVE TO THE LEDGER (documentation/), the way
        # a reader's renderer resolves it. This read `lstrip('./')`, which strips CHARACTERS: it
        # turned `../README.md` into `README.md` and then prefixed `documentation/`, so a correction
        # naming the ROOT README was checked against documentation/README.md (the CX-28 entry in the
        # ledger links that way). A root-relative spelling (`reports/X.md` written without `../`) is still
        # accepted, but only when the relative target does not exist.
        # FV2-G3a (Codex gpt-6-astra F05-005#14): the DESTINATION is the first token of the link target --
        # `[x](../README.md "lead")` carries a title, which made isfile() fail and the target skip silently.
        # An `.md` destination that resolves to no file is a finding, not a skip.
        # Q-1161 (Codex gpt-6-astra Q835-U5 #4): an <angle-bracket> destination may hold spaces
        # (`<../reports/missing result.md>`); it runs to its `>`, and only a bare destination ends at a blank.
        _l = link.strip()
        _am = re.match(r'<([^<>\n]*)>', _l)
        p = _am.group(1) if _am else (_l.split()[0] if _l else '')
        p = p.split('#')[0].strip()
        if not p or re.match(r'[a-z]+:', p): continue
        q = os.path.normpath(os.path.join('documentation', p))
        if not os.path.isfile(q) and p.startswith(('reports/','documentation/','lean/')):
            q = os.path.normpath(p)
        if q.endswith('.md') and not os.path.isfile(q) and q not in seen:
            seen.add(q); bad.append(f"{cx} names {p}, which resolves to no file")
        if q.endswith('.md') and os.path.isfile(q) and q not in seen:
            seen.add(q)
            # Q-966 (A02#21): the id as an EXACT token -- CX-999 is not found inside CX-9990.
            if not wm_tok(open(q, errors='replace').read(), cx):
                bad.append(f"{cx} names {q}, which does not carry {cx}")
for b in bad: print(b)
print('G4POP %d' % npop)
PYG4
} | python3 - ); _g4rc=$?
  # Q-1411 (Fable sweep_gate2 F1): the population is printed, and a floor makes a vanished field loud.
  _g4pop=$(sed -n 's/^G4POP //p' <<<"$G4_OUT"); G4_OUT=$(grep -v '^G4POP ' <<<"$G4_OUT"); echo "G4_ENTRIES_WITH_DOCUMENTS=${_g4pop:-none}"
  if [ "$_g4rc" -eq 0 ] && { ! [[ "${_g4pop:-}" =~ ^[0-9]+$ ]] || [ "$_g4pop" -lt "$G4_FLOOR" ]; }; then
    echo "   [FAIL] G4: ${_g4pop:-no} ledger entries carry a Documents field, below the floor $G4_FLOOR -- the propagation check measured (almost) NOTHING"; _g4rc=97; fi
  # FV2-G3a (Codex gpt-6-astra F06-012#8): the known-open misses are pinned PER (correction, target),
  # with a reason each, in `G4_EXEMPT=<CX>|<path>|<reason>` rows of the pin file -- not as a count. A
  # count pin let a NEW miss hide behind a pinned one that was cured in the same change; a named row
  # cannot. G4_N counts the misses that are NOT exempt; an exemption that no longer misses is reported
  # as a row to remove (tighten), the way a count that fell is.
  G4_EXEMPT_STALE=0
  if [ "$_g4rc" -ne 0 ]; then echo "   [FAIL] G4: the propagation scan failed (rc $_g4rc) -- NOTHING was checked (F05-005#3)"; fail=1; G4_N=999; else
    _g4new=""; _g4pin=0
    # Q-1161 (Codex gpt-6-astra Q835-U5 #3): an exemption is a pin line that BEGINS `G4_EXEMPT=` --
    # the one reading the stale-row loop below uses. The lookup was an unanchored substring, so a
    # commented-out `# G4_EXEMPT=...` row still exempted its miss. Both now read this one list, and a
    # key matches only at the start of a row (CX|path|, so CX-2 is not CX-28 and a path is not a suffix).
    _g4ex=$(sed -n 's/^G4_EXEMPT=//p' "$PIN")
    while IFS= read -r _b; do
      [ -n "$_b" ] || continue
      _bcx=${_b%% *}; _bq=$(printf '%s' "$_b" | sed -E 's/^[^ ]+ names ([^,]+),.*/\1/')
      _g4why=$(awk -v k="${_bcx}|${_bq}|" 'index($0, k) == 1 { print substr($0, length(k) + 1); f = 1; exit } END { exit f ? 0 : 1 }' <<<"$_g4ex")
      if [ $? -eq 0 ]; then
        printf '   [pinned] %s -- %s\n' "$_b" "$_g4why"; _g4pin=$((_g4pin+1))
      else _g4new="${_g4new}${_b}"$'\n'; fi
    done <<<"$G4_OUT"
    while IFS='|' read -r _ecx _eq _er; do
      [ -n "$_ecx" ] || continue
      grep -qF -- "${_ecx} names ${_eq}," <<<"$G4_OUT" \
        || { echo "   [ok]   G4 exemption ${_ecx}|${_eq} no longer misses -- REMOVE THAT ROW from the pin in this same commit"; G4_EXEMPT_STALE=$((G4_EXEMPT_STALE+1)); }
    done <<<"$_g4ex"
    if [ -n "$_g4new" ]; then
      printf '%s' "$_g4new" | sed 's/^/   [FAIL] /'
      G4_N=$(printf '%s' "$_g4new" | grep -c .)
      echo "   $G4_N correction(s) naming a target that lacks the id (plus $_g4pin pinned by name in $PIN)"
      fail=1
    else
      echo "   [ok]   every file a correction names carries that correction's id (read from the Documents field, which $_g4pop of the ledger's entries carry; $_g4pin known-open miss(es) pinned by name in $PIN)"
    fi
  fi
else
  echo "   [FAIL] documentation/CORRECTIONS.md unreadable — cannot check propagation"; fail=1; G4_N=999
fi

# ---- G5: a published histogram figure must come from the section it cites ----------------------
# 🔴 LB-A4, 2026-09-07. LEADERBOARD published distance-3 = 6, drawn from section [24] -- a
# nearest-neighbour catalog CAPPED AT THE TOP 50. The true count is in section [28], the full
# histogram, IN THE SAME FILE, and it is 50. A cutoff was published as a count. The same note also
# said the full distribution "has not yet been computed", which that file refutes on its own.
# This leg re-reads the artifact and compares, so the table cannot drift from its own source again.
G5=0
_ART=enumeration/analyze_sec25fix_742M.txt
_LB=enumeration/LEADERBOARD.md
if [ -r "$_ART" ] && [ -r "$_LB" ]; then
  for d in 0 2 3; do
    want=$(awk -v D="$d" '/^\[28\] Edit-distance/,0 { if ($1==D && $2=="|") { gsub(",","",$3); print $3; exit } }' "$_ART")
    # anchor to the distance table -- "| 2 |" occurs in other tables earlier in the file, and the
    # first match anywhere was reading the wrong row (measured: distance-2 read as 34, not 44).
    got=$(awk -v D="$d" -F'|' '/Positions different/{t=1} t && $0 ~ /^\| *'"$d"' *\|/ { gsub(/[^0-9]/,"",$3); print $3; exit }' "$_LB")
    # Q-963 (batch 48; Codex Q835 R7, the G5 leg): a row that could not be read on
    # EITHER side used to be skipped (`|| continue`), so an emptied artifact or a moved table compared
    # nothing and printed [ok]. Both sides of all three rows must be read, as integers.
    if ! [[ "$want" =~ ^[0-9]+$ ]] || ! [[ "$got" =~ ^[0-9]+$ ]]; then
      echo "  [FAIL] G5: could not read distance-$d from both $_ART section [28] ('$want') and $_LB ('$got') -- that row was NOT compared"
      G5=$((G5+1)); continue
    fi
    if [ "$want" != "$got" ]; then
      echo "  [FAIL] G5: LEADERBOARD publishes distance-$d = $got; $_ART section [28] says $want"
      G5=$((G5+1))
    fi
  done
  [ "$G5" -eq 0 ] && echo "  [ok]   G5: published distance counts match section [28] of the artifact they cite"
else
  echo "  [FAIL] G5: cannot read $_ART or $_LB -- this leg measured NOTHING"
  G5=1
fi

# ---- G6: a magnitude called "canonical" must fit the canonical ceiling ------------------------
# 🔴 SSS-A2, 2026-09-07. SEARCH_SPACE_SIZE published per-cell tree sizes as "canonical" at min
# 5.9e31. A depth-3 cell fixes four pairs, leaving at most 28! = 3.05e29 canonical pair orderings --
# so the figure exceeded its own ceiling by 194x, and even the e*28! tree bound by 71x. The numbers
# were right for the ORIENTATION-EXPLICIT space the estimator walks; the word named a smaller one.
# A count cannot exceed the size of the set it counts, which makes this checkable without judgement.
# 🔴 A TARGETED INVARIANT, NOT A HEURISTIC -- and that is a deliberate retreat. Three broader forms
# were tried and each failed honestly: superscript character RANGES match nothing in ERE (multibyte);
# sentence-splitting on '.' breaks on the decimal in "5.9x10^31"; and flagging any canonical magnitude
# >= 10^30 false-positived on "the space is ~10^38", which is CORRECT -- the whole C1-C5 space really
# is that size canonically. The defect is specific: a PER-CELL tree size at depth 3, where 28! =
# 3.05e29 is the ceiling and the published minimum was 194x it. So the check is specific too.
G6=0
_SSS=${G6_FILE:-documentation/SEARCH_SPACE_SIZE.md}
if [ -r "$_SSS" ]; then
  _line=$(grep -n 'un-budgeted' "$_SSS" | grep -i 'tree size per cell' | head -1)
  if [ -z "$_line" ]; then
    echo "  [FAIL] G6: the per-cell tree-size sentence is gone from $_SSS -- this leg measured NOTHING"
    G6=1
  elif grep -qi 'orientation-explicit' <<<"$_line"; then
    echo "  [ok]   G6: the per-cell tree-size figures are labelled orientation-explicit, not canonical"
  else
    echo "  [FAIL] G6: per-cell tree sizes are not labelled orientation-explicit."
    echo "         A depth-3 cell fixes four pairs, so at most 28! = 3.05e29 CANONICAL orderings remain;"
    echo "         the published minimum 5.9e31 is 194x that ceiling and 71x even the e*28! tree bound."
    G6=1
  fi
else
  echo "  [FAIL] G6: cannot read $_SSS -- this leg measured NOTHING"; G6=1
fi

# ---- G7: the per-position entropy table must match the artifact it cites --------------------------
# 🔴 LB-A1, 2026-09-07. LEADERBOARD's table named analyze_sec25fix_742M.txt as its source and
# disagreed with it in 29 of 32 rows -- position 2 published 16 pairs against 28, position 14 three
# against four, and the entropy column differed almost everywhere. The note beside it disclosed the
# numbers as STALE, which reads as "old but from there"; they were not from there at all. A stale
# disclosure is not a provenance check, and only a re-read is.
G7=0
_A2=${G7_ART:-enumeration/analyze_sec25fix_742M.txt}
_L2=${G7_TBL:-enumeration/LEADERBOARD.md}
if [ -r "$_A2" ] && [ -r "$_L2" ]; then
  _bad=$(awk '
    FILENAME==ARGV[1] && /^\[2\]/ {inb=1; next}
    FILENAME==ARGV[1] && inb && /^\[/ {inb=0}
    FILENAME==ARGV[1] && inb && $1 ~ /^[0-9]+$/ {h[$1]=$2; n[$1]=$3; if (!($1 in hh)) nh++; hh[$1]=1; next}
    # anchor to the entropy table: other tables in this file also start rows with "| N |"
    # (the edit-distance table did, and the first version compared against those). Same trap as G5.
    FILENAME==ARGV[2] && /Pairs observed/ {t=1}
    FILENAME==ARGV[2] && t && /^\| *[0-9]+ *\|/ {
      nf=split($0,c,"|");
      # the entropy table has 7 pipe-fields; the edit-distance table later in the file has 5 and was
      # being compared with empty columns, because the "Pairs observed" anchor stays set to EOF.
      if (nf < 7) next;
      p=c[2]+0; gsub(/ /,"",c[5]); gsub(/ /,"",c[6]);
      if (p in h) { cmp++; if (!(p in seen)) nd++; seen[p]=1 } else miss++; if (p in h && (c[5]!=n[p] || (c[6]+0) - h[p] > 0.0005 || h[p] - (c[6]+0) > 0.0005)) bad++
    }
    END{print bad+0, cmp+0, miss+0, nh+0, nd+0}' "$_A2" "$_L2"); _g7rc=$?; read -r _bad _g7c _g7m _g7h _g7d <<<"$_bad"
  if [ "$_g7rc" -ne 0 ] || ! [[ "${_g7c:-}" =~ ^[1-9][0-9]*$ ]] || [ "${_g7m:-1}" != 0 ]; then echo "  [FAIL] G7: compared ${_g7c:-?} row(s); ${_g7m:-?} table row(s) had no section-[2] counterpart (awk rc $_g7rc) -- a row not compared is not a match (F05-005#4)"; G7=1
  # F07-009#3: every section-[2] position must be compared exactly once -- a table that drops (or
  # repeats) rows compared what it kept, and a partial comparison is not the table matching.
  elif [ "${_g7h:-0}" -lt 1 ] || [ "${_g7c:-0}" != "${_g7h:-x}" ] || [ "${_g7d:-0}" != "${_g7h:-x}" ]; then echo "  [FAIL] G7: section [2] has ${_g7h:-?} position(s); the table compared ${_g7c:-?} row(s) covering ${_g7d:-?} distinct position(s) -- every position must appear exactly once (F07-009#3)"; G7=1; elif [ "${_bad:-0}" -gt 0 ]; then
    echo "  [FAIL] G7: $_bad LEADERBOARD row(s) disagree with section [2] of $_A2"
    G7=$_bad
  else
    echo "  [ok]   G7: the per-position entropy table matches section [2] of the artifact it cites"
  fi
else
  echo "  [FAIL] G7: cannot read $_A2 or $_L2 -- this leg measured NOTHING"; G7=1
fi

# ---- G8: no claim that a fixed position range is constrained "across all three datasets" --------
# 🔴 LB-A3, 2026-09-07. LEADERBOARD asserted "pos 3-19 constrained ... holds across all three
# datasets". Re-read from the archived logs: position 4 is H=0.2803 over 3 pairs at 742M but
# H=4.5029 over 31 pairs at d3 10T -- near-MAXIMAL, the opposite of constrained -- and position 3 is
# unconstrained in both. The shape is real; the fixed numbers were read off one dataset and asserted
# of all of them. This leg refuses the phrasing, because the boundaries provably move.
G8=0
_L8=${G8_FILE:-enumeration/LEADERBOARD.md}
if [ -r "$_L8" ]; then
  gpc_q -E 'pos [0-9]+-[0-9]+ constrained.{0,40}(all three|every) dataset' "$_L8"; _r8=$?
  case "$_r8" in
    0) echo "  [FAIL] G8: a FIXED position range is claimed constrained across all datasets;"
       echo "         measured, position 4 is H=0.2803/3 pairs at 742M and H=4.5029/31 at d3 10T."
       G8=1 ;;
    1) echo "  [ok]   G8: no fixed constrained-position range is asserted across datasets" ;;
    *) echo "  [FAIL] G8: grep could not read $_L8 (rc $_r8) -- this leg measured NOTHING"; G8=1 ;;
  esac
else
  echo "  [FAIL] G8: cannot read $_L8 -- this leg measured NOTHING"; G8=1
fi

# ---- G9: a published --branch recipe must carry a budget, and --validate a real path ----------
# 🔴 LB-A6/LB-A7, 2026-09-07. LEADERBOARD published `./solve --branch 24 0 0` with no budget: run as
# printed it prints "No time limit - running to completion" and does not return (measured -- killed
# at 20 s). And `--validate solutions_merged.bin` named a file --merge has NEVER written; --merge
# writes solutions.bin in the CURRENT directory (solve.c:40534-40536; --merge-layers is the mode that
# writes <layer_root>/_merged_/solutions.bin; corrected 2026-11-06, CX-36W-A). A reader who pastes the
# block gets a hang and then a missing file. exec_lane runs commands but checks neither, so this is
# a static leg over the published text.
G9=0
_G9F=${G9_FILE:-enumeration/LEADERBOARD.md}
if [ -r "$_G9F" ]; then
  _nbraw=$(grep -nE '^\s*(SOLVE_[A-Z_]+=[^ ]+ +)*\./solve --(sub-)?branch ' "$_G9F" 2>/dev/null); _r9=$?
  if [ "$_r9" -ge 2 ]; then
    echo "  [FAIL] G9: grep could not read $_G9F (rc $_r9) -- this leg measured NOTHING"; G9=$((G9+1))
  else
    # Q-1161 (Codex gpt-6-astra Q835-U5 #5): the budget filter's own status is read too -- rc 1 is "every
    # recipe carries a budget", rc >= 2 is a filter that measured nothing, never an empty clean scan.
    _nb=$(printf '%s\n' "$_nbraw" | grep -v 'SOLVE_NODE_LIMIT\|SOLVE_PER_SUB_BRANCH_LIMIT\|REQUIRED'); _r9v=$?
    _nb=$(printf '%s\n' "$_nb" | sed '/^$/d'); _r9s=$?   # round 2 (Codex Q1161-F #5): this filter's status too
    if [ "$_r9v" -ge 2 ]; then
      echo "  [FAIL] G9: the budget filter failed (rc $_r9v) -- this leg measured NOTHING"; G9=$((G9+1))
    elif [ "$_r9s" -ne 0 ]; then
      echo "  [FAIL] G9: the budget filter's blank-line pass failed (sed rc $_r9s) -- this leg measured NOTHING"; G9=$((G9+1))
    elif [ -n "$_nb" ]; then
      echo "  [FAIL] G9: a published --branch recipe carries no budget; it will not return:"
      printf '%s\n' "$_nb" | head -3 | sed 's/^/         /'
      G9=$((G9+1))
    fi
  fi
  gpc_q -E '\-\-validate +solutions_merged\.bin' "$_G9F"; _r9=$?
  if [ "$_r9" -eq 0 ]; then
    gpc_q -E 'never written' "$_G9F"; _r9b=$?
    if [ "$_r9b" -eq 1 ]; then
      echo "  [FAIL] G9: --validate names solutions_merged.bin, which --merge does not write"
      G9=$((G9+1))
    elif [ "$_r9b" -ge 2 ]; then echo "  [FAIL] G9: grep could not read $_G9F (rc $_r9b) -- this leg measured NOTHING"; G9=$((G9+1)); fi
  elif [ "$_r9" -ge 2 ]; then echo "  [FAIL] G9: grep could not read $_G9F (rc $_r9) -- this leg measured NOTHING"; G9=$((G9+1)); fi
  [ "$G9" -eq 0 ] && echo "  [ok]   G9: published --branch recipes carry a budget and --validate names a real path"
else
  echo "  [FAIL] G9: cannot read $_G9F -- this leg measured NOTHING"; G9=1
fi

# ---- G10: a TR revision row that RE-SCOPES must reach the corrections ledger --------------------
# 🔴 CD-A1, 2026-09-07. G4 walks only the ledger entries that carry a Documents field (it prints
# G4_ENTRIES_WITH_DOCUMENTS), so a correction recorded ONLY in a TR's
# revision table is outside its universe and G4 reports PASS by construction. Measured: TR-8 v1.16
# (2026-08-30) re-scoped its Gray-code theorem -- "It does not refute their construction, and
# versions v1.0-v1.15 of this report said that it did" -- and CLAIMS_DECIDED still graded the claim
# REFUTED (proven) seven days later, with CITATIONS carrying the same wording in two places.
# A revision row is where a correction is EASIEST to record and HARDEST to propagate.
G10=0
_ledger=documentation/CORRECTIONS.md
if [ -r "$_ledger" ]; then
  # Q-1411 (Fable sweep_gate2 F7): an unmatched glob or an unreadable report was skipped in silence, and
  # the leg printed [ok] over no reports at all. Each report read is counted; an unreadable one is a
  # finding, and fewer than G10_FLOOR reports read is a leg that measured (almost) NOTHING. Measured
  # 2026-12-23 on 97c1aa71: 12 reports match reports/TR*.md. The floor sits below the measurement.
  _g10n=0; G10_FLOOR=10
  for _tr in reports/TR*.md; do
    [ -r "$_tr" ] || { echo "  [FAIL] G10: cannot read $_tr -- that report was NOT checked"; G10=$((G10+1)); continue; }
    _g10n=$((_g10n+1))
    _id=$(basename "$_tr" | grep -oE '^TR[0-9]+')
    _n=$(printf '%s' "$_id" | grep -oE '[0-9]+')
    _rows10=$(grep -E '^\|.*20[0-9]{2}-[0-9]{2}-[0-9]{2}' "$_tr" 2>/dev/null); _r10=$?
    [ "$_r10" -le 1 ] || { echo "  [FAIL] G10: grep could not read $_tr (rc $_r10) -- this leg measured NOTHING"; G10=$((G10+1)); continue; }
    # Q-1161 (Codex gpt-6-astra Q835-U5 #5): the re-scope filter runs here, not in a process substitution,
    # so its status is read: rc 1 is "no re-scoping row", rc >= 2 measured nothing.
    _rs10=$(printf '%s\n' "$_rows10" | grep -iE 're-scoped|rescoped|withdrawn|retracted'); _r10b=$?
    [ "$_r10b" -le 1 ] || { echo "  [FAIL] G10: the re-scope filter failed on $_tr (rc $_r10b) -- this leg measured NOTHING"; G10=$((G10+1)); continue; }
    while IFS= read -r _row; do
      _d=$(printf '%s' "$_row" | grep -oE '20[0-9]{2}-[0-9]{2}-[0-9]{2}' | head -1)
      [ -n "$_d" ] || continue
      # the ledger must mention that date AND that TR somewhere
      # 🔴 BOTH IN THE SAME ENTRY. The first version asked whether the date and the TR id each
      # appeared ANYWHERE in the ledger; both did, in unrelated entries, so it passed on the very
      # case it was written for -- a check that could not fail. Require one "## " block to carry both.
      if ! awk -v d="$_d" -v n="$_n" '
             /^## /{blk=""}
             {blk=blk"\n"$0}
             {if (blk ~ d && blk ~ ("TR-?" n "[^0-9]")) found=1}
             END{exit found?0:1}' "$_ledger" 2>/dev/null; then
        echo "  [FAIL] G10: $_id revision row dated $_d re-scopes/withdraws, with no ledger entry naming both"
        G10=$((G10+1))
      fi
    done <<<"$_rs10"
  done
  [ "$_g10n" -ge "$G10_FLOOR" ] || { echo "  [FAIL] G10: $_g10n report(s) read from reports/TR*.md, below the floor $G10_FLOOR -- this leg measured (almost) NOTHING"; G10=$((G10+1)); }
  [ "$G10" -eq 0 ] && echo "  [ok]   G10: every re-scoping revision row of the $_g10n reports/TR*.md reports is named in the corrections ledger"
else
  echo "  [FAIL] G10: cannot read $_ledger -- this leg measured NOTHING"; G10=1
fi

# ---- G11: a published gain series must name the chain the archived run actually picked -----------
# 🔴 SSS-A3, 2026-09-07. SEARCH_SPACE_SIZE published a five-step gain series ending 10.13 bits and
# attributed it to a chain ending in boundary 1. The archived run says "round 5 PICK=2" and pins
# ...,20,21,1,2 -- boundary 2. Recomputed from that file's own candidates, boundary 2 gives 10.11
# bits and boundary 1 gives 5.64. The figure was right and the chain was not, which no numeric check
# would have caught: both numbers are real, they just belong to different steps.
G11=0
_SK=${G11_RUN:-reports/evidence/sk/sk5_7_rounds.out}
_SS=${G11_DOC:-documentation/SEARCH_SPACE_SIZE.md}
if [ -r "$_SK" ] && [ -r "$_SS" ]; then
  _pick=$(grep -oE 'round 5 PICK=[0-9]+' "$_SK" 2>/dev/null | grep -oE '[0-9]+$' | head -1)
  if [ -z "$_pick" ]; then
    echo "  [FAIL] G11: no 'round 5 PICK=' in $_SK -- this leg measured NOTHING"; G11=1
  elif grep -qE "$(_wm_tok_ere "PICK=$_pick")" "$_SS" 2>/dev/null; then   # Q-966 (A02#24): PICK=2 is not PICK=20
    echo "  [ok]   G11: the published gain series names the boundary the archived run picked (PICK=$_pick)"
  else
    echo "  [FAIL] G11: the archived run picked boundary $_pick at round 5; the document does not say so"
    G11=1
  fi
else
  echo "  [FAIL] G11: cannot read $_SK or $_SS -- this leg measured NOTHING"; G11=1
fi

# ---- G12: a pre-registered gate must be quoted with ITS OWN threshold ---------------------------
# 🔴 RF-A1, 2026-09-07. TR-2 described a result as "inside its pre-committed 2σ gate" and listed all
# three convergence gates together as though they shared that threshold. As pre-registered
# (reports/evidence/r11/PHASE2_README.md:67-71) gate 1 is a chi-square p-test, gate 2 is 2σ and gate
# 3 is 2.5σ. The 1.9σ figure belongs to gate 3. Every gate still passes on its own criterion, so no
# verdict moved -- what was wrong is the threshold each number was measured against, which is exactly
# the kind of error a numeric check cannot see because every number involved is real.
G12=0
_PH=${G12_PRE:-reports/evidence/r11/PHASE2_README.md}
_T2=${G12_DOC:-reports/TR2_THE_RULES_CONFLICT.md}
if [ -r "$_PH" ] && [ -r "$_T2" ]; then
  # the pre-registration names 2.5σ for gate 3; if TR-2 quotes 1.9σ it must not call it a 2σ gate
  gpc_q -E 'within 2\.5σ' "$_PH"; _r12=$?
  if [ "$_r12" -eq 0 ]; then
    gpc_q -F '1.9σ' "$_T2"; _r12a=$?; gpc_q -F 'do NOT share one threshold' "$_T2"; _r12b=$?
    if [ "$_r12a" -ge 2 ] || [ "$_r12b" -ge 2 ]; then
      echo "  [FAIL] G12: grep could not read $_T2 (rc $_r12a/$_r12b) -- this leg measured NOTHING"; G12=1
    elif [ "$_r12a" -eq 0 ] && [ "$_r12b" -eq 1 ]; then
      echo "  [FAIL] G12: TR-2 quotes 1.9σ without recording that its pre-registered gate is 2.5σ"
      G12=1
    else
      echo "  [ok]   G12: the pre-registered gate thresholds are quoted with the figures they bound"
    fi
  elif [ "$_r12" -eq 1 ]; then
    echo "  [FAIL] G12: $_PH no longer states a 2.5σ criterion -- this leg measured NOTHING"; G12=1
  else
    echo "  [FAIL] G12: grep could not read $_PH (rc $_r12) -- this leg measured NOTHING"; G12=1
  fi
else
  echo "  [FAIL] G12: cannot read $_PH or $_T2 -- this leg measured NOTHING"; G12=1
fi

# ---- G13: "his exception is forced" must not outrun the fiber measurement ----------------------
# 🔴 CD-A2, 2026-09-07. CITATIONS said Van den Berghe's DECLARED exception (pair 3/4) is forced. What
# the fiber sweep shows is weaker and more interesting: reports/evidence/f5/f5_modec_fiber.out
# records "X >= 30: 0" against 12 vectors at X = 29, so AN exception is forced -- no vector orients
# all 30 pairs -- but across those 12 the single miss falls at six different pairs, and only 2 miss
# at #3/4. A general result was being read as a vindication of one author's particular choice.
G13=0
_FB=${G13_FIBER:-reports/evidence/f5/f5_modec_fiber.out}
_CT=${G13_DOC:-documentation/CITATIONS.md}
if [ -r "$_FB" ] && [ -r "$_CT" ]; then
  gpc_q -E 'X >= 30: 0' "$_FB"; _r13=$?; gpc_q -F 'his declared exception is forced' "$_CT"; _r13b=$?
  if [ "$_r13" -ge 2 ] || [ "$_r13b" -ge 2 ]; then
    echo "  [FAIL] G13: grep could not read $_FB or $_CT (rc $_r13/$_r13b) -- this leg measured NOTHING"; G13=1
  elif [ "$_r13" -eq 1 ]; then
    echo "  [FAIL] G13: $_FB no longer records X >= 30: 0 -- this leg measured NOTHING"; G13=1
  elif [ "$_r13b" -eq 0 ]; then
    echo "  [FAIL] G13: the declared (pair 3/4) exception is published as forced; the fiber sweep"
    echo "         forces only THAT an exception exists -- the miss falls at six different pairs."
    G13=1
  else
    echo "  [ok]   G13: the forced-exception claim is stated at the scope the fiber sweep supports"
  fi
else
  echo "  [FAIL] G13: cannot read $_FB or $_CT -- this leg measured NOTHING"; G13=1
fi

# ---- G14: a boundary-count projection must not imply ORIENTED uniqueness ------------------------
# 🔴 SSS-A1, 2026-09-07. SEARCH_SPACE_SIZE projected ~15-20 boundaries to full-space uniqueness. A
# boundary fixes pair IDENTITY and leaves the orientation bit alone: with all 31 pinnable steps
# pinned, 1,720,320 orientations survive -- the C4-oriented fiber already published at
# TR1_EIGHT_CENTURIES_MEASURED.md:346, and log2 of it is 20.71 bits no boundary count can close.
# The projection is fine for the pair-ordering object; it must not read as a route to a unique
# oriented sequence.
G14=0
_S14=${G14_DOC:-documentation/SEARCH_SPACE_SIZE.md}
_T14=${G14_TR1:-reports/TR1_EIGHT_CENTURIES_MEASURED.md}
if [ -r "$_S14" ] && [ -r "$_T14" ]; then
  gpc_q -F '1,720,320' "$_T14"; _r14a=$?; gpc_q -F 'reached no sooner than k ≈ 14' "$_S14"; _r14b=$?
  gpc_q -E 'projection (up )?to ~15(–|-)20' "$_S14"; _r14c=$?; gpc_q -F '31 pinnable steps pinned' "$_S14"; _r14d=$?
  if [ "$_r14a" -ge 2 ] || [ "$_r14b" -ge 2 ] || [ "$_r14c" -ge 2 ] || [ "$_r14d" -ge 2 ]; then
    echo "  [FAIL] G14: grep could not read $_T14 or $_S14 (rc $_r14a/$_r14b/$_r14c/$_r14d) -- this leg measured NOTHING"; G14=1
  elif [ "$_r14a" -eq 1 ]; then
    echo "  [FAIL] G14: TR-1 no longer publishes the 1,720,320 fiber -- this leg measured NOTHING"; G14=1
  # Re-keyed 2026-09-26 (Q-842, Fable's Q-827 ruling): the ~15-20 band this leg used to key on is
  # WITHDRAWN, so keying on it would leave the leg green by absence. It now keys on the statement
  # that replaced it -- the conditional k ~ 14 marker -- and is red when that marker is gone
  # (nothing measured), when the withdrawn band is republished as a projection, or when the marker
  # stands without the oriented-fiber floor.
  elif [ "$_r14b" -eq 1 ]; then
    echo "  [FAIL] G14: $_S14 no longer states the conditional k ≈ 14 marker -- this leg measured NOTHING"; G14=1
  elif [ "$_r14c" -eq 0 ]; then
    echo "  [FAIL] G14: the ~15–20 boundary band (withdrawn 2026-09-26, Q-827) is published as a projection again"; G14=1
  elif [ "$_r14d" -eq 1 ]; then
    echo "  [FAIL] G14: a boundary-count projection is published without the oriented-fiber floor;"
    echo "         1,720,320 orientations survive all 31 pins = 20.71 bits no boundary count closes."
    G14=1
  else
    echo "  [ok]   G14: the boundary projection records the oriented-fiber floor it cannot cross"
  fi
else
  echo "  [FAIL] G14: cannot read $_S14 or $_T14 -- this leg measured NOTHING"; G14=1
fi

# ---- G15: a DATA-LIKE registry row must not be counted as source-stated ------------------------
# 🔴 CTA-A1, 2026-09-07. CLAIM_TO_ARTIFACT published "27 of 31 reproduce a source-stated KW value;
# 4 are KW-measured". d7 was in the 27. Its eight slots are hard-coded from King Wen's own twelve
# xiaoxi positions, so KW's 8/8 is guaranteed by construction -- shift the window by 1-5 and KW
# scores 4, 0, 1, 2, 1. LITERATURE_RULES_POPULATION_TESTS.md classifies it DATA-LIKE. Counting a
# row derived FROM King Wen as independent corroboration OF King Wen is the circularity this
# project has a standing rule about.
G15=0
_LR=${G15_POP:-documentation/LITERATURE_RULES_POPULATION_TESTS.md}
_CA=${G15_DOC:-documentation/CLAIM_TO_ARTIFACT.md}
if [ -r "$_LR" ] && [ -r "$_CA" ]; then
  gpc_q -F 'is DATA-LIKE' "$_LR"; _r15=$?; gpc_q -E '\*\*27 of 31\*\* reproduce a source-stated' "$_CA"; _r15b=$?
  if [ "$_r15" -ge 2 ] || [ "$_r15b" -ge 2 ]; then
    echo "  [FAIL] G15: grep could not read $_LR or $_CA (rc $_r15/$_r15b) -- this leg measured NOTHING"; G15=1
  elif [ "$_r15" -eq 1 ]; then
    echo "  [FAIL] G15: $_LR no longer classifies any row DATA-LIKE -- this leg measured NOTHING"; G15=1
  elif [ "$_r15b" -eq 0 ]; then
    echo "  [FAIL] G15: 27 of 31 counted as source-stated, but d7 is classified DATA-LIKE"
    echo "         (its slots are King Wen's own; the split is 26 source-stated / 5 KW-derived)"
    G15=1
  else
    echo "  [ok]   G15: no DATA-LIKE registry row is counted as source-stated corroboration"
  fi
else
  echo "  [FAIL] G15: cannot read $_LR or $_CA -- this leg measured NOTHING"; G15=1
fi

# ---- G16: under an EXACT label, "=" may not carry an abbreviated magnitude --------------------
# 🔴 CTA-A4, 2026-09-07. CLAIM_TO_ARTIFACT defines EXACT as "computed to the last digit; a
# disagreement is a defect, not noise" -- then wrote "|C1∩C2∩C4| = 7.5706×10⁴¹", asserting
# last-digit equality for a 5-significant-figure rounding. TR-11 already had the convention right:
# "= 757,058,601,340,255,440,651,419,713,405,330,315,358,208 ≈ 7.5706×10⁴¹". Under a label whose
# whole point is that a mismatch is a DEFECT, the operator has to mean what it says.
G16=0
_CA16=${G16_DOC:-documentation/CLAIM_TO_ARTIFACT.md}
if [ -r "$_CA16" ]; then
  if ! grep -q 'computed to the last digit' "$_CA16" 2>/dev/null; then
    echo "  [FAIL] G16: $_CA16 no longer defines EXACT -- this leg measured NOTHING"; G16=1
  else
    # Q-1411 (Fable sweep_gate2 F5): every spelling of an abbreviated magnitude after "=", not one. The
    # pattern was `= d.ddd×10`; `=7.5706×10⁴¹`, `= 7.5706 × 10⁴¹`, `= 7.5706e41`, `= ~7.5706×10⁴¹`,
    # `= 7.5706·10⁴¹`, `= **7.5706×10⁴¹**` and `= 757×10³⁹` all printed [ok], and the page writes `≈` both
    # with and without a space. `≈ 7.5706×10⁴¹` and a full integer after "=" still count 0.
    _hits=$(grep -cE '=[ ~*]*[0-9]+(\.[0-9]+)?[ ]*(×|x|·|\*)[ ]*10|=[ ~*]*[0-9]+\.[0-9]+[eE][+-]?[0-9]' "$_CA16" 2>/dev/null); _g16rc=$?   # Q-963 (batch 48): rc 2 is not zero rows
    if [ "$_g16rc" -gt 1 ] || ! [[ "$_hits" =~ ^[0-9]+$ ]]; then
      echo "  [FAIL] G16: could not count over $_CA16 (grep rc $_g16rc) -- this leg measured NOTHING"; G16=1
    elif [ "${_hits:-0}" -gt 0 ]; then
      echo "  [FAIL] G16: $_hits row(s) assert '=' against an abbreviated magnitude under the EXACT label"
      G16=$_hits
    else
      echo "  [ok]   G16: abbreviated magnitudes use ≈; = is reserved for the full integer"
    fi
  fi
else
  echo "  [FAIL] G16: cannot read $_CA16 -- this leg measured NOTHING"; G16=1
fi


# ---- G17: a dead-branch claim must be scoped to its dataset and budget ------------------------
# 🔴 LB-A2, 2026-09-07 (W1/Q-434). LEADERBOARD.md labels 12 position-2 pairs "Estimated dead" on the
# pre-bugfix 10T run its table was built from, which reached no ordering for them. §[11] of
# enumeration/analyze_sec25fix_742M.txt gives ALL 12 of those pairs positive first-level record
# counts. §[11]'s pair index is 0-based (§[21]: position 1 is p0, King Wen's position-2 pair #3/#4 is
# p1), so pair i is hexagrams #(2i+1)/#(2i+2), and its zero set {4, 6, 21} is #9/#10, #13/#14,
# #43/#44 -- three pairs the table does not list at all. The two datasets therefore do not disagree
# about any pair the table shows; the defect was an unqualified label that read as globally dead.
# GATE 53 could not see this: its universe is LARGE_SCALE_CAMPAIGNS.md, and the defect lives in
# LEADERBOARD.md.
# 🔴 CORRECTED 2026-09-24 (Q-764). This comment said §[11] gave 11 of the 12 pairs positive counts
# and that the two slices measure different things -- the 2026-09-07 qualifier's 1-based misreading
# of §[11] (Q-753, CX-78), copied here. And the leg only asked for the string "{4, 6, 21}", which
# the mis-mapped 2026-09-07 wording ALSO carried, so it was green on the defect and on the cure
# alike. Three assertions now tell them apart (the same three as the proposed private LB-A2 leg,
# Opus DD 2026-09-24): the correct hexagram mapping of the zero set is stated, the 1-based mapping
# is gone, and the "11 carry positive record counts" count is gone. Measured: RED on the 5c296837
# LEADERBOARD, GREEN on the Q-753 re-mapped one.
G17=0
_LB17=${G17_DOC:-enumeration/LEADERBOARD.md}
if [ -r "$_LB17" ]; then
  if ! grep -q 'Estimated dead' "$_LB17" 2>/dev/null; then
    echo "  [FAIL] G17: $_LB17 no longer uses the 'Estimated dead' label -- this leg measured NOTHING"
    G17=1
  else
    _g17=0
    if ! grep -qF '{4, 6, 21}' "$_LB17" 2>/dev/null; then
      echo "  [FAIL] G17: the 'Estimated dead' label stands with no {4, 6, 21} zero-set qualifier"
      _g17=$((_g17+1))
    fi
    _unq=$(grep -cF 'choices lead to dead branches' "$_LB17" 2>/dev/null); _g17rc=$?   # Q-963 (batch 48): rc 2 is not zero claims
    if [ "$_g17rc" -gt 1 ] || ! [[ "$_unq" =~ ^[0-9]+$ ]]; then
      echo "  [FAIL] G17: could not count over $_LB17 (grep rc $_g17rc)"; _g17=$((_g17+1))
    elif [ "${_unq:-0}" -gt 0 ]; then
      echo "  [FAIL] G17: $_unq unqualified 'choices lead to dead branches' claim(s) survive"
      _g17=$((_g17+_unq))
    fi
    # Q-764: the three discriminating assertions. grep -c, never grep -q (see the note in G18).
    if [ "$(gpc_n '#9/#10, #13/#14, #43/#44' "$_LB17" -iF)" -le 0 ]; then
      echo "  [FAIL] G17: the {4, 6, 21} zero set is not mapped to #9/#10, #13/#14, #43/#44 (0-based pair index)"
      _g17=$((_g17+1))
    fi
    if [ "$(gpc_n '#7/#8, #11/#12, #41/#42' "$_LB17" -iF)" -ne 0 ]; then
      echo "  [FAIL] G17: the 1-based mapping of the zero set (#7/#8, #11/#12, #41/#42) is still published"
      _g17=$((_g17+1))
    fi
    if [ "$(gpc_n '11 carry positive record counts' "$_LB17" -iF)" -ne 0 ]; then
      echo "  [FAIL] G17: the 1-based count '11 carry positive record counts' is still published (all 12 do)"
      _g17=$((_g17+1))
    fi
    if [ "$_g17" -eq 0 ]; then
      echo "  [ok]   G17: dead-branch claims are scoped, and the {4, 6, 21} zero set is stated and mapped 0-based"
    fi
    G17=$_g17
  fi
else
  echo "  [FAIL] G17: cannot read $_LB17 -- this leg measured NOTHING"; G17=1
fi

# ---- RATCHET ------------------------------------------------------------------------------------
# 🔴 A GATE THAT PRINTS FAIL ON EVERY RUN IS A GATE NOBODY READS. This one had 15 standing defects on
# the day it was written, and it was wired into nothing for exactly that reason -- which made it
# strictly worse than useless: a check that exists, cannot fail usefully, and is therefore never run.
# (grep -rn gate_published_consistency scripts/ returned only this file, 2026-09-06.)
#
# So the verdict is a ratchet against pinned counts, not an absolute. A count that RISES fails: a new
# published-consistency defect can no longer be introduced silently. A count that FALLS is announced
# so the pin tightens in the same commit as the fix. The standing 15 stay visible in the pin file,
# with a written reason each, instead of being waved through by an alarm everyone learned to ignore.
# 🔴 `G3_N="${G3_N:-0}"` STOOD HERE and is deliberately gone. It was the only thing making the
# read-but-never-assigned G3 count LOOK wired: it manufactured a 0 for a leg that never set one, and
# it let the environment set the count instead. Do not re-add a default for any G<n> here or in the
# ratchet -- an unassigned count must abort under `set -u`, not read as clean. See the ratchet below.
if [ ! -r "$PIN" ]; then
  echo "  [FAIL] no pin file at $PIN — an UNPINNED ratchet certifies nothing"
  echo "PUBLISHED_CONSISTENCY=FAIL"; exit 1
fi
# ---- G18: a conditional margin must not be quoted as if it were unconditional --------------------
# 🔴 RF-A2, 2026-09-07. METHODS and RETRACTED_FIGURES stated the BH margin as a supported floor,
# "≥~10×", while TR-8 -- the report they cite -- holds that BH reading CONDITIONAL on the rarity
# counting as a ledger member and names the ~5× Bonferroni margin "the firmer of the two". Every
# number is real and reproduces; what was dropped is the qualifier, so no arithmetic check could
# see it. The leg anchors on TR-8 still SAYING that, so it cannot pass by tautology if the source
# changes underneath it.
G18=0
_T8=${G18_SRC:-reports/TR8_REORDERING_REVISITED.md}
_ASSERTERS=${G18_DOCS:-"reports/METHODS.md documentation/RETRACTED_FIGURES.tsv"}
if [ -r "$_T8" ]; then
  if grep -q 'conditional' "$_T8" 2>/dev/null && grep -q 'the firmer' "$_T8" 2>/dev/null; then
    for _f in $_ASSERTERS; do
      if [ ! -r "$_f" ]; then
        echo "  [FAIL] G18: cannot read $_f -- this leg measured NOTHING"; G18=$((G18+1)); continue
      fi
      # grep -c, never grep -q on a pipe: -q exits on first match and a producer dies of SIGPIPE,
      # which under `set -o pipefail` turns a MATCH into a failed pipeline.
      _c10=$(gpc_n '≥~10×' "$_f"); _cf=$(gpc_n 'firmer of the two' "$_f")   # F05-005#5: a -1 in EITHER count is a FAIL
      if [ "$_c10" -lt 0 ] || [ "$_cf" -lt 0 ]; then echo "  [FAIL] G18: a count could not be read in $_f (grep failed) -- NOT checked"; G18=$((G18+1))
      elif [ "$_c10" -ne 0 ] && [ "$_cf" -le 0 ]; then
        echo "  [FAIL] G18: $_f quotes the ≥~10× BH floor without TR-8's conditional"; G18=$((G18+1))
      fi
    done
    [ "$G18" -eq 0 ] && echo "  [ok]   G18: the BH floor is quoted with its conditional wherever it is asserted"
  else
    echo "  [FAIL] G18: $_T8 no longer states the conditional/firmer wording -- this leg measured NOTHING"
    G18=1
  fi
else
  echo "  [FAIL] G18: cannot read $_T8 -- this leg measured NOTHING"; G18=1
fi

# ---- G19: an estimate with a confidence interval must say WHY it is not exact -------------------
# \U0001f534 Q-153, 2026-09-07. METHODS' canonical-quantities table carried C1-C5 at 1.3287e38 and
# |C1-C7| at 5.21e31 as bare **estimate** rows with confidence intervals and no explanation. A
# reader could reasonably infer that no exact method exists. The opposite is true: an exact
# instrument for C3 is BUILT (the Lean theorem c3_slot_decomposition, C3 = 16 + 8*G) and the run
# was priced and DELIBERATELY DECLINED. The intervals are there because the computation
# was costed and rejected, not because the answer is unknown -- and saying so is the stronger
# claim. Conflating cost with capability is the exact defect the Q-159 sweep found twice.
#
# The fix lived only in a DANGLING COMMIT (8dc7f348, on no branch, one `git gc` from gone) and was
# never published; it is tagged recovered/q153-priced-and-declined. This leg is why it cannot go
# missing again. It is deliberately shaped so no arithmetic check could substitute for it: every
# number in those rows is correct, and what was absent was a sentence.
#
# \U0001f534 REWORDED 2026-09-26, and the leg now also guards the other direction. Until then it REQUIRED
# the METHODS phrase "priced at roughly", which carried a dollar band for the run. TR-12 s9 redacts
# that band rather than restating it, on its own rule that a correction which requotes a number
# publishes it, and the engine string and n=9 goldens had already dropped it (CX-148). So the gate
# was demanding the very figure s9 suppresses. It now requires the redacted wording, "PRICED AND
# DECLINED", in METHODS and in TR-12 s"Open Problems" row 1 (the other published site of the band),
# and it fails if a dollar figure comes back: on any METHODS line that says "price", or on that row.
# The decision stays required; only the number is barred. G19_DOC and G19_TR12 override the two
# paths so the mutants in tests.py can point the leg at a doctored copy.
G19=0
_M=${G19_DOC:-reports/METHODS.md}
_T12=${G19_TR12:-reports/TR12_QUERY_PROGRAM.md}
if [ -r "$_M" ] && [ -r "$_T12" ]; then
  # grep -c, never grep -q on a pipe -- see the note in G18.
  _est=$(gpc_n '95% CI' "$_M")
  # Lines that talk about a price AND carry a dollar figure. awk counts, so nothing is piped into grep.
  # FV2-G3a (Codex gpt-6-astra F05-005#17): awk's status is kept -- on a file it cannot read awk still
  # runs END and prints a well-formed "0"; a failed awk now leaves ERR, which the integer check refuses.
  _m_usd=$(awk 'tolower($0) ~ /price/ && /[$] ?[0-9]/ {n++} END {print n+0}' "$_M" 2>/dev/null) || _m_usd=ERR
  _row=$(gpc_n '^| 1 | \*\*Exact `\\|C15\\|`\*\*' "$_T12")
  _row_ok=$(awk '/^\| 1 \| \*\*Exact `\\\|C15\\\|`\*\*/ && /PRICED AND DECLINED/ && !/[$] ?[0-9]/ {n++} END {print n+0}' "$_T12" 2>/dev/null) || _row_ok=ERR
  if ! [[ "${_m_usd:-}" =~ ^[0-9]+$ ]] || ! [[ "${_row_ok:-}" =~ ^[0-9]+$ ]]; then echo "  [FAIL] G19: an awk count failed (price lines '${_m_usd:-}', row-1 '${_row_ok:-}') -- NOT measured (F05-005#6)"; G19=1
  elif [ "$_est" -le 0 ]; then
    echo "  [FAIL] G19: no confidence-interval row found in $_M -- this leg measured NOTHING"; G19=1
  elif [ "$(gpc_n 'costed and rejected' "$_M")" -le 0 ] \
       || [ "$(gpc_n 'PRICED AND DECLINED' "$_M")" -le 0 ]; then
    echo "  [FAIL] G19: $_M reports $_est interval-bearing estimate(s) without saying the exact"
    echo "         computation was PRICED AND DECLINED -- a reader is left to infer no method exists"
    G19=1
  elif [ "$_m_usd" -ne 0 ]; then
    echo "  [FAIL] G19: $_M has $_m_usd line(s) that speak of a price and carry a dollar figure;"
    echo "         TR-12 s9 redacts the exact-run price rather than restating it"
    G19=1
  elif [ "$_row" -ne 1 ]; then
    echo "  [FAIL] G19: expected exactly one Open Problems row 1 (Exact |C15|) in $_T12, found $_row"
    echo "         -- this leg measured NOTHING there"
    G19=1
  elif [ "$_row_ok" -ne 1 ]; then
    echo "  [FAIL] G19: $_T12 Open Problems row 1 must say PRICED AND DECLINED and carry no dollar"
    echo "         figure -- TR-12 s9 redacts the exact-run price rather than restating it"
    G19=1
  else
    echo "  [ok]   G19: the interval-bearing estimates ($_est) say the exact run was PRICED AND DECLINED,"
    echo "         with no dollar figure in METHODS or in TR-12 Open Problems row 1"
  fi
else
  echo "  [FAIL] G19: cannot read $_M or $_T12 -- this leg measured NOTHING"; G19=1
fi

# shellcheck disable=SC1090
P_G1=$(awk -F= '/^G1=/{print $2}' "$PIN"); P_G2=$(awk -F= '/^G2=/{print $2}' "$PIN"); P_G3=$(awk -F= '/^G3=/{print $2}' "$PIN"); P_G4=$(awk -F= '/^G4=/{print $2}' "$PIN")
# 🔴 G5..G16 WERE ASSIGNED AND NEVER READ (found 2026-09-07). Twelve legs computed a count that
# reached neither this ratchet nor `fail` nor the verdict: they printed [FAIL] lines while the gate
# emitted PASS-AT-PIN and exit 0. Twelve checks that could not fail. They are pinned and compared now.
# \U0001f534 ONE list, three uses. Adding a leg used to mean editing THREE places in lockstep --
# this loop, the malformed-pin validation, and the ratchet pair list below. G19 was added to the
# first only, on 2026-09-07: P_G19 was populated, nothing compared it, and the leg printed [FAIL]
# while the gate emitted PASS-AT-PIN. That is precisely the "assigned and never read" defect
# recorded above for G5..G16, reproduced by the very structure that was left in place after
# fixing it. A leg cannot now half-land: it is in all three uses or in none.
GLEGS="5 6 7 8 9 10 11 12 13 14 15 16 17 18 19"
for _g in $GLEGS; do
  eval "P_G${_g}=\$(awk -F= '/^G${_g}=/{print \$2}' \"$PIN\")"
done
# Q-1572 (2026-12-26): under en_US.utf8 bash's [!0-9] also passed digits such as `０` and `٠`, so a pin
# written `G4=０` was read as well formed, both ratchet tests below errored, and a new defect printed "at its
# pinned ０" and PUBLISHED_CONSISTENCY=PASS-AT-PIN. The check now lists the ten ASCII digits, which does not
# depend on the locale, and the ratchet's FAIL arm is taken unless `-le` succeeds, so a test that errors fails.
for _g in 1 2 3 4 $GLEGS; do
  eval "_v=\$P_G${_g}"
  case "$_v" in ''|*[!0123456789]*)
    echo "  [FAIL] pin file is malformed or has no G${_g} entry"
    echo "PUBLISHED_CONSISTENCY=FAIL"; exit 1;; esac
done
echo
echo "== RATCHET vs $PIN =="
ratchet=$(( G1_ERR | G2_ERR )); tighten=0; outstanding=0; open_legs=""; [ "$G1_ERR" -eq 0 ] || echo "  [FAIL] G1 measured nothing trustworthy (missing root, grep rc >= 2, or below its file floor; see its [FAIL] above) -- the verdict cannot be PASS or PASS-AT-PIN"  # Q-883: G1_ERR has no default; unset aborts under set -u
[ "$G2_ERR" -eq 0 ] || echo "  [FAIL] G2 measured nothing trustworthy (missing root, grep rc >= 2, or below its file floor; see its [FAIL] above) -- the verdict cannot be PASS or PASS-AT-PIN"  # Q-887: same shape as G1_ERR
# G1..G4 carry their counts in G<n>_N; G5 onward carry them in G<n>. Built from GLEGS so the
# ratchet cannot fall behind the legs that exist.
# 🔴 NO `${…:-0}` DEFAULTS HERE, DELIBERATELY, AND THIS IS THE STRUCTURAL HALF OF THE G3 FIX.
# A default is what made an unwired count invisible: G3_N was never assigned, the default supplied 0,
# and the ratchet compared 0 against a pinned 0 forever. Bare `$G<n>` under `set -u` turns the next
# such omission into an unbound-variable abort with NO verdict token -- which pre_push_gate.sh reads
# as "could not run" and BLOCKS. A leg that forgets to set its count can no longer read as clean.
_PAIRS="G1:$G1_N:$P_G1 G2:$G2_N:$P_G2 G3:$G3_N:$P_G3 G4:$G4_N:$P_G4"
for _g in $GLEGS; do
  eval "_now=\$G${_g}; _pin=\$P_G${_g}"
  _PAIRS="$_PAIRS G${_g}:${_now}:${_pin}"
done
# FV2-G3a: a G4 miss pinned BY NAME is still a known-open defect. It keeps the verdict at PASS-AT-PIN
# and is named on the OUTSTANDING line, so the named pin never reads as a stronger claim than the count did.
if [ "${_g4pin:-0}" -gt 0 ]; then outstanding=$((outstanding+1)); open_legs="${open_legs}${open_legs:+ }G4:${_g4pin}-pinned-by-name"; fi
# Q-1411 (Fable sweep_gate2 F2): G2's named pins, the same way.
if [ "${_g2pin:-0}" -gt 0 ]; then outstanding=$((outstanding+1)); open_legs="${open_legs}${open_legs:+ }G2:${_g2pin}-pinned-by-name"; fi
for pair in $_PAIRS; do
  g=${pair%%:*}; rest=${pair#*:}; now=${rest%%:*}; pin=${rest##*:}
  if [ "$now" -gt 0 ]; then
    outstanding=$((outstanding+1)); open_legs="${open_legs}${open_legs:+ }${g}:${now}"
  fi
  if ! [ "$now" -le "$pin" ]; then
    echo "  [FAIL] $g rose to $now from a pinned $pin — a NEW published-consistency defect"; ratchet=1
  elif [ "$now" -lt "$pin" ]; then
    echo "  [ok]   $g fell to $now from a pinned $pin — TIGHTEN THE PIN in this same commit"; tighten=1
  else
    echo "  [ok]   $g at its pinned $pin (known-open; see the pin file for why each stands)"
  fi
done
[ "${G4_EXEMPT_STALE:-0}" -gt 0 ] && tighten=1
[ "$G2_EXEMPT_STALE" -gt 0 ] && tighten=1
[ "$tighten" -eq 1 ] && echo "  A count fell (or a G2/G4 exemption no longer hits). Leaving the pin loose lets the defect come back unseen."

# ---- WIRING SELF-CHECK: the defect class this file has now produced twice ------------------------
# 🔴 `fail` is raised by a G1–G4 leg that PRINTS a finding; `outstanding` counts the legs whose
# COUNT is non-zero. If a leg printed a finding and every count is nevertheless zero, that leg's
# count is not reaching the ratchet -- which is precisely what G5–G16 did (fixed 2026-09-07) and what
# G3 did (fixed 2026-09-08), each found by an audit rather than by the gate. The gate can now say it
# about itself. It fires as FAIL because a gate that cannot count its own findings certifies nothing.
if [ "$fail" -ne 0 ] && [ "$outstanding" -eq 0 ]; then
  echo "  [FAIL] a leg printed a finding while every leg count is zero — that count is NOT WIRED to"
  echo "         the ratchet. This is the 'read and never assigned' defect, self-detected."
  ratchet=1
fi

echo
# 🔴 THE VERDICT NAMES WHICH LEGS ARE OPEN, so the token can never be read as a stronger claim
# than it makes. Written with colons, not `=`, so these are not mistaken for emitted verdict tokens.
if [ "$outstanding" -gt 0 ]; then
  echo "  OUTSTANDING: $outstanding of 19 leg(s) non-zero — $open_legs"
  echo "               PASS is not available while any of these stands; see $PIN for why each does."
else
  echo "  OUTSTANDING: none — all 19 legs measured zero."
fi
echo
# 🔴 THREE VALUES, BECAUSE TWO WOULD LIE EITHER WAY.
#   FAIL        a count ROSE above its pin — a new defect — or the pin is missing/malformed, or a
#               leg's count is not wired to the ratchet. This is the one that must block.
#   PASS-AT-PIN no count rose, but AT LEAST ONE of the nineteen legs is non-zero. The OUTSTANDING
#               line above names them. Saying PASS here would let known-open defects read as clean;
#               saying FAIL would make every push noisy and the gate would be bypassed in a week.
#   PASS        every one of the nineteen legs measured zero. Nothing outstanding at all.
#
# 🔴 THE BOUNDARY IS "ANY LEG NON-ZERO", NOT "A G1–G4 LEG COMPLAINED" (changed 2026-09-08).
# It used to be the `fail` flag, which only G1–G4 and the disclosure-registry checks ever set, so a
# G5–G19 count sitting at a NON-ZERO PIN did not stop PASS from printing. Measured before the change:
# a tree with G1–G4 clean and G10 at its pinned 1 emitted PASS while fifteen legs printed [FAIL],
# every one of them saying "this leg measured NOTHING". PASS now means what this comment always said
# it meant. This costs nothing at the push gate: pre_push_gate.sh accepts PASS and PASS-AT-PIN
# alike, so the only verdict that can newly appear where PASS stood is the strictly more honest one.
# grep -qx the one you mean. Do not test for "PASS" as a substring: it matches PASS-AT-PIN.
if [ "$ratchet" -ne 0 ]; then
  echo "PUBLISHED_CONSISTENCY=FAIL"
elif [ "$outstanding" -ne 0 ]; then
  echo "PUBLISHED_CONSISTENCY=PASS-AT-PIN"
else
  echo "PUBLISHED_CONSISTENCY=PASS"
fi
exit 0
