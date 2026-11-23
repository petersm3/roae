#!/usr/bin/env bash
# HISTORY_CURRENCY=PASS|FAIL|ERROR
#
# documentation/HISTORY.md is the outward-facing narrative log, and NOTHING checked that it keeps
# up. MEASURED 2026-09-07: 2026-09-03 is a whole uncovered day — 29 commits, no heading, and the
# only "2026-09-03" string in the published file is a FILENAME citation inside another day's entry.
# No private draft covers it either. Separately, 42 of 48 commits on 2026-09-07 are unnarrated,
# because that day's entry was written at commit #43 of 48 — the file is written in same-day
# batches, so its failure mode is a day skipped entirely, or a day still in progress when its own
# entry is written.
#
# 🔴 THE RANGE-HEADING TRAP, which is why this is not a five-line script. The file uses THREE
# heading grammars, and a parser taking only the leading ISO date would read `## 2026-08-08/08-30`
# as covering 08-08 alone and MANUFACTURE 21 phantom gaps across August. A gate that cries about
# 21 days that are in fact covered gets switched off in a week, and then the one real gap goes
# unnoticed too. All three grammars are parsed here:
#     ## 2026-09-07              a single day
#     ## 2026-07-04/05           bare DD after the slash, same month
#     ## 2026-08-08/08-30        full MM-DD after the slash
# Any of the three may carry ONE leading emoji/symbol token before the date (2026-09-26):
#     ## 🛑 2026-08-16: ...       a symbol run, then whitespace, then the ISO date
# MEASURED 2026-09-26: `## 🛑 2026-08-16: a PUBLICATION FREEZE, ...` (HISTORY.md:6621) was the one
# ISO-dated H2 this grammar missed. 2026-08-16 still read as covered, but only because two range headings
# (the `2026-08-08/08-30` and `2026-08-15/16` sections) span it, and scripts/history_index.sh, which reads this pattern, filed it as `embedded`. The
# token must be symbols only (no letter, digit or `_`) and be followed by whitespace, so a WORD
# before the date (`## Infrastructure (2026-04-22)`) is still not parsed: that is prose.
# Non-ISO headings (e.g. "## Phase B cascade ... (2026-05-13/14 PT)") are deliberately NOT parsed:
# guessing at prose is how a gate starts inventing coverage.
set -uo pipefail
cd "$(dirname "$0")/.." || { echo "HISTORY_CURRENCY=ERROR cannot reach repo root"; exit 2; }
DAYS=${HISTORY_WINDOW_DAYS:-14}
REF=${HISTORY_REF:-origin/main}
# Days known-open and deliberately not yet written. A gap listed here is DEBT, not absence of a
# defect — the count is printed so it cannot quietly grow.
# 🔴 `${VAR-default}`, NOT `${VAR:-default}`. With the colon, an EMPTY value falls back to the
# default, so `HISTORY_KNOWN_GAPS= ` cannot express "no recorded debt" — and the red test that
# clears the list silently keeps it, reporting PASS. Measured here on the first attempt; the same
# trap was found in citation_line_gate.sh's allow-list the same day. A gate whose red test cannot
# be armed has not been red-tested.
# 🔴 2026-09-08: THE DEFAULT IS NOW EMPTY, and it must stay empty until a day is genuinely left
# open on purpose. It carried `2026-09-03` from the day this gate was written; that day was
# narrated on 2026-09-08 (`## 2026-09-03 — a sweep through the checks themselves…`), so the entry
# had become an allowance for something already fixed — a clause that can never fail, which is the
# verifier-closure class this repo refuses elsewhere. MEASURED before removing it: against the
# narrated file the gate reaches PASS on COVERAGE ALONE (0 gaps, so no other day was leaning on
# this list), and against a copy with the 2026-09-03 section deleted it read PASS with the old
# default and FAIL with the empty one. Do not re-add a date here to quiet a failure; write the day.
KNOWN=${HISTORY_KNOWN_GAPS-}

# --selftest (2026-09-26): the heading grammar, judged on throwaway git repos, never this one.
# Each case is a one-heading HISTORY.md committed today; the verdict it must give is fixed below.
# Then each MUTANT of this script's own pattern is run over the same cases and must disagree with
# at least one expectation, or the case table could not tell it from the real grammar:
#   MU1 the leading-symbol clause removed (the pre-2026-09-26 grammar)   caught by S1/S2
#   MU2 the clause widened to any prefix `.*?`                           caught by W1/W2
#   MU3 the clause widened to any non-space token `\S+\s+`               caught by W2
# Verdict: HISTORY_CURRENCY_SELFTEST=PASS|FAIL, rc 0/1.
if [ "${1-}" = --selftest ]; then
  T=$(mktemp -d) || { echo "HISTORY_CURRENCY_SELFTEST=FAIL"; exit 1; }
  trap 'rm -rf "$T"' EXIT
  today=$(date +%F) fails=0
  r3from=$(date -d "$(date +%Y-%m-01) -1 month" +%F)   # the first of last month, outside the CASES array: a quoted $(...) inside a record is a bare-split hazard (Q-525)
  CASES=( "P1|PASS|## $today — a plain ISO heading"
          "S1|PASS|## 🛑 $today: a symbol-led heading"
          "S2|PASS|## ⚠️ $today — a symbol with a variation selector"
          "W1|FAIL|## Infrastructure ($today)"
          "W2|FAIL|## Recovered $today — a word-led heading"
          "O1|FAIL|## 🛑 2001-01-01: a symbol-led heading for another day"
          "R1|PASS|## $(date -d yesterday +%F)/$(date +%m-%d) — a range ending today"
          "R2|FAIL|## $(date -d '2 days ago' +%F)/$(date -d yesterday +%m-%d) — a range ending yesterday"
          "R3|PASS|## $r3from/$(date +%m-%d) — a cross-month range covering today"
          "R4|FAIL|## $(date -d tomorrow +%F)/$(date -d '2 days' +%m-%d) — a range starting tomorrow" )
  # R1-R4 (FV2-G3a; Codex gpt-6-astra F05-017#9): the range arithmetic at the covered-days loop was untested;
  # a regression that shrinks or extends coverage past an endpoint (MU4 below) passed the table.
  verdict() {  # verdict GATE_SCRIPT HEADING -> prints the HISTORY_CURRENCY value
    local r; r=$(mktemp -d "$T/r.XXXXXX") || return 1
    mkdir -p "$r/scripts" "$r/documentation" && cp "$1" "$r/scripts/history_currency_gate.sh"
    # A second, plain heading for a day with no commits, so every case parses >= 1 heading and a
    # case the grammar rejects reads FAIL (a gap), not ERROR (no headings at all).
    printf '# History\n\n## 2001-01-02 — an anchor heading\n\n%s\n\ntext\n' "$2" > "$r/documentation/HISTORY.md"
    git -C "$r" init -q && git -C "$r" add -A \
      && git -C "$r" -c user.email=selftest@local -c user.name=selftest commit -q -m selftest || return 1
    # F05-017#9: the child's exit status is returned with its token, so a child that prints the
    # expected verdict and then fails (rc 137) is not a case "as expected".
    local o rc; o=$(HISTORY_REF=HEAD HISTORY_KNOWN_GAPS= bash "$r/scripts/history_currency_gate.sh" 2>&1); rc=$?
    printf '%s\n' "$o" | sed -n 's/^HISTORY_CURRENCY=//p'
    return "$rc"
  }
  table() {  # table GATE_SCRIPT QUIET -> number of cases that disagree with their expectation
    local c id want head got grc wrc bad=0
    for c in "${CASES[@]}"; do
      id=${c%%|*}; want=${c#*|}; want=${want%%|*}; head=${c#*|*|}
      got=$(verdict "$1" "$head"); grc=$?
      case "$want" in PASS) wrc=0 ;; FAIL) wrc=1 ;; *) wrc=2 ;; esac
      if [ "$got" = "$want" ] && [ "$grc" -eq "$wrc" ]; then [ "$2" = quiet ] || echo "  [ok]   $id -> $want: $head"
      else bad=$((bad+1)); [ "$2" = quiet ] || echo "  [FAIL] $id: expected $want rc $wrc, got '${got:-no verdict}' rc $grc: $head"; fi
    done
    return $bad
  }
  SELF="$(pwd)/scripts/history_currency_gate.sh"
  table "$SELF" loud || fails=$((fails+1))
  CLAUSE='(?:[^\w\s]+[ \t]+)?'
  for mu in "MU1|" 'MU2|.*?' 'MU3|(?:\S+\s+)?'; do
    id=${mu%%|*}; rep=${mu#*|}
    python3 - "$SELF" "$T/$id.sh" "$CLAUSE" "$rep" <<'MUT' || { echo "  [FAIL] $id: could not build the mutant"; fails=$((fails+1)); continue; }
import sys
s = open(sys.argv[1], encoding="utf-8").read()
pat = "re.finditer(r'^##[ \\t]+" + sys.argv[3]
if s.count(pat) != 1:
    sys.exit(1)
open(sys.argv[2], "w", encoding="utf-8").write(s.replace(pat, "re.finditer(r'^##[ \\t]+" + sys.argv[4]))
MUT
    if table "$T/$id.sh" quiet; then echo "  [FAIL] $id: the mutant grammar agrees with every case -- the table cannot see it"; fails=$((fails+1))
    else echo "  [ok]   $id: the mutant grammar is caught"; fi
  done
  # MU4 (FV2-G3a): the range's last day dropped (`cur <= end` -> `cur < end`); caught by R1 and R3
  python3 - "$SELF" "$T/MU4.sh" <<'MUT' || { echo "  [FAIL] MU4: could not build the mutant"; fails=$((fails+1)); }
import sys
s = open(sys.argv[1], encoding="utf-8").read()
needle = "    while cur " + "<= end:"          # assembled, so this builder's own text is not a second match
if s.count(needle) != 1:
    sys.exit(1)
open(sys.argv[2], "w", encoding="utf-8").write(s.replace(needle, "    while cur " + "< end:"))
MUT
  if [ -s "$T/MU4.sh" ]; then
    if table "$T/MU4.sh" quiet; then echo "  [FAIL] MU4: a range whose last day is dropped agrees with every case -- the table cannot see it"; fails=$((fails+1))
    else echo "  [ok]   MU4: the range endpoint mutant is caught"; fi
  fi
  if [ "$fails" -eq 0 ]; then echo "HISTORY_CURRENCY_SELFTEST=PASS"; exit 0; fi
  echo "HISTORY_CURRENCY_SELFTEST=FAIL"; exit 1
fi

python3 - "$DAYS" "$REF" "$KNOWN" <<'PY'
import re, subprocess, sys, datetime
days, ref, known = int(sys.argv[1]), sys.argv[2], set(x for x in sys.argv[3].split(',') if x)

def sh(*a):
    r = subprocess.run(a, capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else None

# F05-017#10: the ref is resolved ONCE, to a commit, and the document and the log both read that
# commit -- two reads of a symbolic ref could straddle an update and mix an old document with a new
# commit population.
sym = ref
ref = (sh('git', 'rev-parse', '--verify', '-q', '%s^{commit}' % sym) or '').strip()
if not re.fullmatch(r'[0-9a-f]{40,64}', ref):
    print("  [ERROR] cannot resolve %s to a commit — nothing was checked" % sym)
    print("HISTORY_CURRENCY=ERROR"); sys.exit(2)
print("  [info] measured %s at %s" % (sym, ref))
doc = sh('git', 'show', '%s:documentation/HISTORY.md' % ref)
if doc is None:
    print("  [ERROR] cannot read %s:documentation/HISTORY.md — nothing was checked" % ref)
    print("HISTORY_CURRENCY=ERROR"); sys.exit(2)
# F05-017#8: a heading inside a fenced block or an HTML comment is an example, not a narrated
# section, and `\s+` crossed a newline (a bare `##` then a date on the next line). Fenced and
# commented lines are blanked (line count kept) and the separator is spaces or tabs only.
# Q-1161 (Codex gpt-6-astra Q835-U4b #11): a comment opens only at a `<!--` OUTSIDE every inline code
# span. HISTORY.md quotes markup in backticks, and a quoted `<!--` ... `-->` pair used to blank the real
# sections between them. A code span is a run of N backticks closed by the next run of exactly N on the
# same line (CommonMark; spans that cross lines are not modelled, a run with no closer is literal, and a
# backslash-escaped backtick or `<` outside a span opens nothing).
# Inside a comment backticks mean nothing, so the closing `-->` is found raw. A line may hold several
# comments; each one is cut out.
def _open_at(s, start=0):
    i, n = start, len(s)
    while i < n:
        if s[i] == '\\': i += 2; continue   # Q-1161 round 2 (Codex Q1161-F #4): an escaped character opens no span
        if s[i] == '`':
            j = i
            while j < n and s[j] == '`': j += 1
            run, k = j - i, j
            while True:
                c = s.find('`' * run, k)
                if c < 0: k = -1; break
                e = c
                while e < n and s[e] == '`': e += 1
                if e - c == run: k = e; break
                k = e
            if k < 0: i = j; continue
            i = k; continue
        if s.startswith('<!--', i): return i
        i += 1
    return -1
def _blank_comments(l, in_cmt):
    out, pos = [], 0
    while True:
        if in_cmt:
            c = l.find('-->', pos)
            if c < 0: return ''.join(out), True
            pos = c + 3; in_cmt = False
        o = _open_at(l, pos)
        if o < 0: out.append(l[pos:]); return ''.join(out), False
        out.append(l[pos:o]); pos = o + 4; in_cmt = True
_out, _fence, _cmt = [], None, False
for _l in doc.split('\n'):
    _keep = _l
    if _fence is None and not _cmt:
        _fm = re.match(r'^\s{0,3}(`{3,}|~{3,})', _l)
        if _fm:
            _fence = _fm.group(1); _keep = ''
        elif _open_at(_l) >= 0:
            _keep, _cmt = _blank_comments(_l, False)
    elif _fence is not None:
        # CommonMark: the closer is the opener's character, at least as long, then only spaces or tabs
        # (Codex CX-35W-J, Fable triage G5c #9: a ``` line used to close a ```` fence early).
        if re.match(r'^\s{0,3}' + re.escape(_fence[0]) + '{%d,}[ \t]*$' % len(_fence), _l):
            _fence = None
        _keep = ''
    else:
        _keep, _cmt = _blank_comments(_l, True)
    _out.append(_keep)
doc = '\n'.join(_out)

covered, headings = set(), 0
for m in re.finditer(r'^##[ \t]+(?:[^\w\s]+[ \t]+)?(\d{4})-(\d{2})-(\d{2})(?:/(?:(\d{2})-)?(\d{2}))?\b', doc, re.M):
    headings += 1
    y, mo, d = int(m.group(1)), int(m.group(2)), int(m.group(3))
    start = datetime.date(y, mo, d)
    if m.group(5) is None:
        covered.add(start); continue
    end_mo = int(m.group(4)) if m.group(4) else mo          # bare DD means "same month"
    end_y = y + (1 if end_mo < mo else 0)                   # a range may cross a year boundary
    end = datetime.date(end_y, end_mo, int(m.group(5)))
    cur = start
    while cur <= end:
        covered.add(cur); cur += datetime.timedelta(days=1)

log = sh('git', 'log', '--since=%d days ago' % days, '--date=short', '--format=%ad', ref)
if log is None:
    print("  [ERROR] cannot read the commit log for %s — nothing was checked" % ref)
    print("HISTORY_CURRENCY=ERROR"); sys.exit(2)
commit_days = {}
for line in log.split('\n'):
    line = line.strip()
    if line:
        commit_days[line] = commit_days.get(line, 0) + 1

# 🔴 CLOSURE, both directions. Zero headings means the grammar changed under this gate; zero
# commit days means the ref or window is wrong. Either way it measured nothing, and nothing must
# never read as "the history is current".
if headings == 0:
    print("  [ERROR] parsed 0 dated headings from HISTORY.md — the heading grammar changed under "
          "this gate, so no day could be marked covered. Nothing was checked.")
    print("HISTORY_CURRENCY=ERROR"); sys.exit(2)
if not commit_days:
    print("  [ERROR] %s has no commits in the last %d days — wrong ref or window; nothing checked"
          % (sym, days))
    print("HISTORY_CURRENCY=ERROR"); sys.exit(2)

gaps = []
for d, n in sorted(commit_days.items()):
    if datetime.date(*map(int, d.split('-'))) not in covered:
        gaps.append((d, n))
new = [g for g in gaps if g[0] not in known]
still = [g for g in gaps if g[0] in known]

print("  [info] %d dated heading(s), %d day(s) covered, %d commit-day(s) in the last %d"
      % (headings, len(covered), len(commit_days), days))
for d, n in still:
    print("  [known-open] %s has %d commit(s) and no entry — recorded debt, not a new gap" % (d, n))
if new:
    for d, n in new:
        print("  [FAIL] %s has %d commit(s) on %s and NO HISTORY.md entry" % (d, n, sym))
    print("  %d unnarrated day(s) beyond the recorded debt" % len(new))
    print("HISTORY_CURRENCY=FAIL"); sys.exit(1)
print("  [ok] every commit-day in the window is narrated, or recorded as known-open debt")
print("HISTORY_CURRENCY=PASS")
PY
