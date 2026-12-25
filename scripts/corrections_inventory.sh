#!/usr/bin/env bash
# corrections_inventory.sh — mechanical inventory of CORRECTION EVENTS in this repo.
#
# WHAT IT IS
#   The raw feedstock for documentation/CORRECTIONS.md. It sweeps three independent
#   sources, classifies every candidate line, and writes an 8-column TSV:
#
#     id  date  class  matched  source  document  line  text
#
#   CORRECTIONS.md is the CURATED ledger written from this inventory by hand; this file
#   is the UNCURATED evidence the ledger is answerable to. Neither replaces the other:
#   a hand ledger with no sweep behind it cannot be shown to be complete, and a sweep
#   with no ledger in front of it is 600 grep hits nobody will read.
#
# WHY THE `matched` COLUMN IS REQUIRED (and is not a nicety)
#   An earlier build of this inventory recorded only <class> and a TRUNCATED <text>.
#   When a row was classified C1 the evidence for that verdict had usually been cut off
#   by the truncation, so auditing "why is this a retraction?" meant re-deriving the
#   classifier by hand — one full debugging cycle, 2026-08-01. `matched` records the
#   exact keyword that DROVE the class. A classifier that reports its verdict without
#   its reason is not auditable, and an unauditable classifier is the defect class that
#   dominated 2026-08-01: the checker, not the fix, was where the errors lived.
#
# WHY C1 REQUIRES A HARD TOKEN
#   C1 was first keyed on soft prose ("that claim is false", "was wrong", "refuted").
#   That produced 21 false positives — every counterexample discussion, every null-model
#   caveat, and every sentence describing someone ELSE's refuted claim scored as one of
#   OUR retractions. C1 now requires an explicit retraction verb (retract / withdraw /
#   rescind). Soft prose is deliberately NOT a C1 token; it is left to the other classes
#   or dropped. Under-firing on a real retraction is caught by GATE 11 (completeness
#   against RETRACTED_PHRASES.tsv), which is registry-driven and does not depend on
#   this classifier at all — that is the point of having both.
#
# HOW A ROW IS DATED, AND WHY A GIT ROW'S DATE IS OFTEN NOT ITS COMMIT DATE (Q-1122, Q-1147)
#   An ISO date in a row's text wins: the date bound to the row's marker ("WITHDRAWN 2026-08-24",
#   "[CORRECTED 2026-09-02 ...") when there is one, otherwise the FIRST ISO date in the text. A
#   changelog row (a revision-table row) is not marker-bound: it keeps its first date, which is its
#   table's date column. Two kinds of text take another date: one with no ISO date at all, and one
#   whose chosen date opens a range ("2026-04-06..2026-07-05", Q-763). A git row then takes its
#   commit date, which in this script is git's author date (`%ad`); any other row takes "-", or a
#   range's end date (the rule and its history are in classify(), below). A git row's
#   text is its WHOLE commit message, so a git row whose message mentions any date and binds none
#   to its marker is dated by the first date the message mentions, which is often a date the
#   message refers to (an earlier run, push or decision), not the day of the commit. Example:
#   GIT-dcecdb0 (commit 37cb645f, committed 2026-11-16) is dated 2026-05-17, the date of the probe
#   whose paragraph that commit extends. Measured 2026-11-17 on the history to 7cf76a53: 223 of 854
#   git rows carry such a body date that differs from their commit date. The rule is KEPT by
#   operator decision (2026-11-12) so that no published row date moves; for a git row, the commit
#   date is one command away: `git log -1 --date=short --format=%ad <document column>`. Switching
#   git rows to the commit date would re-date those rows and needs a dated note in CORRECTIONS.md.
#   A ROW WHOSE MARKER HAS NO BOUND DATE (Q-1200, CX-37K-P). When no date is bound to the marker, the
#   row takes the FIRST date on its line, so a dated note inserted AHEAD of the marker later re-dates
#   the row. Example: TR-12 Open Problems row 5 (INL-2b339272) is dated by the
#   `[heading qualified 2026-12-02, …]` note placed at the front of its line; the sentence that
#   withdraws carries no date, so no rule can read the true date from that line (the line's oldest
#   date is a run date, and its "(retitled" date was not the withdrawal date either). The rule is KEPT:
#   measured on 5a94b8d1, 330 inline rows are dated by the first of two or more different dates on
#   their line, and an oldest-date rule would move 179 of them. To keep a row's date, give the
#   correction sentence its own bound date ("withdrawn 2026-09-24"). Selftest anchor 26 pins it.
#
# USAGE
#   scripts/corrections_inventory.sh            # write documentation/CORRECTIONS_INVENTORY.tsv
#   scripts/corrections_inventory.sh --stdout   # write to stdout instead
#   scripts/corrections_inventory.sh --summary  # counts per class/source, no file written
#   scripts/corrections_inventory.sh --selftest # known-answer anchors (see below)
#   scripts/corrections_inventory.sh --check    # is the COMMITTED inventory current for HEAD? (Q-994)
#
# --check (Q-994, batch 47). The right inventory depends on the exact parent COMMIT, not on its tree:
#   every correction-bearing commit in `git log` is a GIT-<sha8> row. A tree regenerated on a
#   stand-in parent (same tree as the real parent, different commit) lacks the real parent's row,
#   and before this mode nothing at push time read the file, so such a tree passed every gate
#   (review_2026_09_27 stand-in parent audit, 2026-10-10). --check rebuilds the inventory exactly as
#   --stdout does, from this clone's real history, drops HEAD's OWN git row (a commit cannot contain
#   its own sha, so that one row is always missing by construction; it is matched by the first
#   GIT_SHA_W characters of HEAD's full sha, the width src_git writes) and compares the result
#   byte-for-byte with `git show HEAD:documentation/CORRECTIONS_INVENTORY.tsv`. It prints exactly one
#   stdout line, `CORRECTIONS_INVENTORY_CHECK=MATCH|STALE|ERROR` (gate with `grep -qx`), exit 0/1/2;
#   the reason and the first differing rows go to stderr. ERROR, never a pass: a shallow clone (its
#   log is truncated), no HEAD or no committed inventory, a working tree whose inputs (*.md, the
#   inventory, the redaction registry) differ from HEAD (the sweep reads the working tree, so the
#   answer would describe another tree), a failed sweep, a population under the floor, or a git row
#   whose document cell is not GIT_SHA_W characters wide, or no locale in which awk counts characters (Q-1338 PIN below). It writes nothing. pre_push_gate.sh runs it
#   as a blocking leg (PREPUSH_LEG_CORRECTIONS_INVENTORY) in a checkout of EVERY commit the push adds,
#   oldest first (Q-999). refs/replace/* is ignored here as in the hook (GIT_NO_REPLACE_OBJECTS=1).
#
# ERRORS: every refusal prints one `CORRECTIONS_INVENTORY=ERROR <cause> ...` line and exits 2
# without touching the published TSV. Causes: source-failed:markdown | source-failed:git |
# shallow-repository | mktemp-failed | sweep-failed (incl. id-collision) | population-collapsed |
# redact-registry-unreadable | redact-list-failed (2026-09-26, see REDACTED FIGURES below) | no-utf8-locale (2026-12-23, Q-1338, see Q-1338 PIN below; this one line goes to stderr in every mode).
# (Same one-line shape as the pre-existing population-collapsed line; splitting the cause onto a
# separate whole-line cause token needs a DEVELOPMENT.md token-table row first.)
#
# SAFETY (2-core orchestrator)
#   Index-based `git grep` / `git log` only. No `find` over trees. NO bounded-repetition
#   regex (`.{0,N}`) anywhere — a pathological one hung this box on a 381-byte input.
#   Exactly one pass per source and exactly one awk process does all classification. The
#   redaction list (redact_list) adds one grep, one sort, one sha256sum and two awks per sweep.

set -uo pipefail
cd "$(dirname "$0")/.." || exit 2
# Q-999 (batch 52): the REAL objects, never a refs/replace/* substitute. pre_push_gate.sh exports
# GIT_NO_REPLACE_OBJECTS=1 before it runs --check, and a direct run honoured refs/replace/*, so the
# two could read different histories and disagree about the same commit (a replaced parent drops or
# adds its git row). Script-wide, so the writer, --stdout and --check all read what a push sends.
export GIT_NO_REPLACE_OBJECTS=1

# Q-1338 PIN BEGIN (2026-12-23): ONE CHARACTER MODEL, WHATEVER LOCALE THE CALLER HAS.
# classify() works in CHARACTERS: the row id hashes the text one character at a time, the text
# column is cut at MAXTEXT characters, and tolower() folds letters. awk does that per character
# only in a UTF-8 locale; in the C locale it does it per byte, so every row whose text holds a
# non-ASCII character (a dash, an arrow, a Greek letter) got another id, and --check said STALE on
# a correct tree. Measured at 56cd278d with GNU awk: MATCH under LANG=C.UTF-8 and LANG=en_US.UTF-8;
# STALE with no LANG, under LANG=C, under LC_ALL=C (also with LANG=C.UTF-8 beside it) and under a
# LANG that names no installed locale. The pre-push hook's leg ran this script in whatever locale
# the pushing shell had.
# The script now picks the locale itself and exports it as LC_ALL, which outranks LANG and every
# LC_* the caller set. A candidate is taken only if awk, run under it, counts the two-character
# probe below as 2. The NAME of a locale proves nothing (a locale that is not installed falls back
# to C in silence), so the probe measures the one behaviour the ids depend on. The commands further
# down that say LC_ALL=C on their own command line keep doing so; they read bytes on purpose.
# If no candidate passes (no UTF-8 locale installed, or an awk that counts bytes in every locale,
# as mawk does), CI_LOCALE stays empty and every mode refuses with `no-utf8-locale`, just above the
# mode dispatch at the end of this file. A refusal, never a row id computed per byte.
CI_PROBE='é—'      # two characters; five bytes in UTF-8
CI_LOCALE=""
for ci_l in C.UTF-8 C.utf8 en_US.UTF-8 en_US.utf8; do
  if [ "$(CI_PROBE="$CI_PROBE" LC_ALL="$ci_l" awk 'BEGIN { print length(ENVIRON["CI_PROBE"]) }' 2>/dev/null)" = "2" ]; then
    CI_LOCALE=$ci_l; break
  fi
done
unset ci_l
if [ -n "$CI_LOCALE" ]; then export LC_ALL="$CI_LOCALE"; fi
# Q-1338 PIN END

OUT="documentation/CORRECTIONS_INVENTORY.tsv"
# Width of a git row's `document` cell (column 6): src_git cuts %H to it, and --check drops HEAD's
# own row by it (Q-994). One constant, so the writer and the check cannot disagree about the width.
GIT_SHA_W=8
LEDGER="documentation/CORRECTIONS.md"

# ---------------------------------------------------------------------------
# REDACTED FIGURES (2026-09-26). Some cost figures were withdrawn AND redacted by the report that
# published them: TR-12 s9 redacts the exact-C15 price rather than restating it, on its rule that a
# correction which requotes a number publishes it, and TR-11 v1.10 redacted its own withdrawn band.
# A commit message that withdrew such a figure quotes it, and this inventory copied that message
# into its text column, so the published TSV restated a band the reports had removed (row
# GIT-2eebef43). documentation/REDACTED_FIGURES.tsv lists those figures by sha256, never as text.
# redact_list() hashes every dollar-figure token in the swept text and returns the literal tokens
# whose digest is registered; classify() replaces them in the TEXT column only. The id is computed
# from the unredacted text first, so no published id moves. Until 2026-09-29 the rule was narrow: a
# dollar figure that was not registered was printed as before. Since CX-230 every other dollar figure
# is replaced too, with its own marker (COST_MARK below); a registered one keeps REDACT_MARK.
REDACT_REG="documentation/REDACTED_FIGURES.tsv"   # CORRECTIONS_REDACT_REGISTRY overrides it (tests)
REDACT_MARK='[withdrawn figure redacted]'
# CX-230 (2026-09-29): every OTHER dollar figure in the published text column is replaced too, with
# COST_MARK, by classify()'s redmoney(); the operator's decision removed dollar figures from the current
# tree. MONEY_RE ends a figure on a digit (or K/k/M), so a trailing full stop or comma is kept as text.
COST_MARK='[cost redacted]'
MONEY_RE='\$[0-9]([0-9,]*[0-9])?(\.[0-9]+)?[KkM]?((-|–)\$?[0-9]([0-9,]*[0-9])?(\.[0-9]+)?[KkM]?)?'
# a dollar sign, a number, an optional K/M, an optional dash (hyphen or en-dash) and second number
TOK_RE='\$[0-9][0-9.,]*[KkMm]?((-|–)\$?[0-9][0-9.,]*[KkMm]?)?'
# Q-1140 (2026-11-14): the operator decided that machine sizes, regions, disk tiers and resource
# names leave the current tree too. A ledger line is redacted at its source (GATE 10 accepts a
# positional `[cloud detail redacted]` there), but a commit subject cannot be edited, so a commit
# row's published subject is redacted here by classify()'s redcloud(), with the id computed from the
# unredacted text as for redmoney(). CLOUD_RE shapes are replaced wherever they stand as a whole
# token; CLOUD_BARE (a bare size such as a letter and a core count, or the orchestrator's host name)
# only when the same subject also holds a CLOUD_RE shape or a CLOUD_CTX word, so a review id or a
# feature name of the same shape in an ordinary subject is left alone. Selftest anchor 21.
CLOUD_MARK='[cloud detail redacted]'
CLOUD_RE='[Ss]tandard_[A-Za-z0-9_]+|[DEFLMdeflm][0-9]+[a-z]+_v[0-9]+|[DEFL](als|as|ps|ads)v[0-9]+|[DEFL]-als-v[0-9]+|[A-Z](/[A-Z])*-series|([Ww]est|[Ee]ast|[Cc]entral|[Nn]orth|[Ss]outh) ?([Uu][Ss]|[Ee]urope|[Aa]sia)( ?[0-9])?|(solver|merge|temp|spot)-(data|nic|vms?|vnet|nsg|scratch|d[0-9]+)|rg-[a-z0-9][a-z0-9-]*|c[0-9][0-9][0-9]-[a-z][a-z0-9-]*|[a-z0-9]+-(vnet|nic|nsg)|[Pp]remium ?SSD|[Ss]tandard ?SSD|[Ss]tandard ?HDD|[A-Za-z]+_[LZ]RS'   # Q-1156 (U4a-6): and StandardSSD, a region with a space (West Europe), the plural solver-vms -- forms GATE 10 already reads as cloud detail
CLOUD_BARE='[DFdf](2|4|8|16|32|48|64|96|128)'
CLOUD_HOST='claude (orchestrator|VM|host)'
CLOUD_CTX='(^|[^A-Za-z])(VMs?|[Ss]pot|on-demand|host|[Ww]orker|vCPUs?|SKUs?|infra|Azure|orchestrator|analyze)([^A-Za-z]|$)'
# Fable review 2026-11-15 (F4, Q8): "analyze" is a context word (a subject sizing the analyze VM), and
# the purchase type "on-demand" takes the cost-detail marker as a whole token, as in the ledgers.
COSTD_MARK='[cost detail redacted]'
ONDEMAND_RE='[Oo]n-demand'

# ---------------------------------------------------------------------------
# CLASS TOKEN TABLES.
#
# These four strings ARE the classifier. Priority is C1 > C2 > C3 > C4: a line that
# says "retracted ... corrected" is a retraction, not a typo fix. `matched` records
# which token of the WINNING class fired, so the priority decision is visible per row.
#
# C1 RETRACTION — a published claim was withdrawn or its truth value reversed.
#   HARD tokens only. See "WHY C1 REQUIRES A HARD TOKEN" above.
C1_RE='retract(ed|ion|ions|ing)?|withdraw(n|al|als|ing|s)?|rescind(ed|s)?'
#
# C2 CIRCULATED SCOPE-LABEL — the claim survived; the SCOPE or epistemic label attached
#   to it changed after it had already been circulated, so the fix had to be propagated
#   into every document that had repeated the old label. This is its own class because
#   its failure mode is distinct: the claim reads fine locally and is wrong globally.
C2_RE='rescop(e|ed|es|ing)|re-scop(e|ed|ing)|under-scoped|mis-scoped|over-scoped|mis-?label(l?ed|l?ing|s)?|scope note|scope-label|propagat(e|ed|es|ion|ions|ing)'
#
# C3 TYPO / CONSISTENCY — a value, pointer, date, digit or wording was corrected without
#   any claim changing truth value or scope. The bulk class by construction.
C3_RE='corrected|correction(s)?|erratum|errata|typo(s|ed)?|misprint(s)?|off-by|rounding|transcription|consistency|supersed(e|ed|es|ing)|renumber(ed|ing)?'
#
# C4 QUALIFIER — a caveat / hedge / qualifier was added or tightened. EXCLUDED from
#   CORRECTIONS.md: a qualifier is load-bearing SCOPE that is live in the current text,
#   not a historical event. Kept in the inventory (never deleted) so the exclusion is
#   auditable rather than invisible. Lowest priority, so it only wins when nothing else did.
C4_RE='qualifier(s)?|qualif(y|ied|ies|ication(s)?)|hedg(e|ed|es|ing)|caveat(s)?'

ALL_RE="$C1_RE|$C2_RE|$C3_RE|$C4_RE"

# CORRECTIONS.md and this TSV are excluded from the sweep. They are ABOUT corrections,
# so including them makes every regeneration re-ingest its own output and the inventory
# grows without bound. Stated here because a silent exclusion is the container-level
# exemption that let "hard floor k >= 13" survive in TR-4's body (see doc_gates.sh).
PATHSPEC=( -- '*.md' ":!$LEDGER" )

# ---------------------------------------------------------------------------
# SOURCE 1 + 2 — markdown corpus.
#   A line inside a report's Revision-history table (`| v1.7 | 2026-.. | ...`) is a
#   per-report CHANGELOG row; anything else is an INLINE marker. They are separated
#   because they have different reliability: a changelog row is a deliberate record and
#   an inline marker is prose, and TR-2 v1.20 is the standing proof that a changelog row
#   can assert a propagation that never happened.
# 🔴 2026-09-24 (Q-747, Codex v3 E3 V3A-105#1): `2>/dev/null` used to hide this command's
# errors, and its status was lost inside `{ src_markdown; src_git; } | classify` (a brace group's
# status is its LAST command's). A `git grep` that could not run therefore produced 0 markdown rows
# while ~744 git rows cleared the population floor, and the published inventory was overwritten
# with no INL-/CHA- rows at rc 0. stderr is no longer suppressed, and sweep() below reads each
# source's status separately. Under pipefail this function's status is git grep's: 0 = matches,
# 1 = no match at all (itself impossible for this corpus, so also a failure), >1 = error.
src_markdown() {
  git grep -n -I -i -E "$ALL_RE" "${PATHSPEC[@]}" | awk '
    { gsub(/\t/, " ") }
    {
      i = index($0, ":"); if (i == 0) next
      f = substr($0, 1, i-1); r = substr($0, i+1)
      j = index(r, ":");      if (j == 0) next
      ln = substr(r, 1, j-1); t = substr(r, j+1)
      src = (t ~ /^\| *[vV][0-9]/) ? "changelog" : "inline"
      print src "\t" f "\t" ln "\t" t
    }'
}

# ---------------------------------------------------------------------------
# SOURCE 3 — git log.
#   Each commit is flattened to ONE record (subject + body) with \x01 as the record
#   separator, so a multi-line body cannot break the framing. One `git log`, one `tr`
#   chain; no per-commit subprocess.
#
#   🔴 2026-09-24 (Q-747, V3A-105#2): the hash is `%H` cut to a FIXED 8 characters. It was `%h`,
#   whose length is core.abbrev's (7 on a default-config clone, "auto" grows it with the object
#   count), and that string is `doc`, which enters the id's hash key. At core.abbrev=7 none of the
#   562 published GIT- ids reproduced; every published GIT- row carries an 8-character hash, so a
#   fixed 8 reproduces all of them on any clone, whatever its config. `%H` + cut, not
#   `--abbrev=8`: git lengthens an abbreviation that is ambiguous, and the length must not depend
#   on the object store either. A shallow clone is refused in sweep(): it would publish a
#   truncated history as the whole of it.
#
#   2026-09-28: a commit row PUBLISHES THE SUBJECT LINE, not the message. The full message ("%s %b",
#   byte-for-byte what it was) is still what the row is found, classified, dated and id'd by, so no
#   published id, date, class or token moves. The body is not copied into the text column: git log
#   carries it whole, and a 400-character excerpt of it was a partial quote of a record that is
#   complete one command away. src_git emits the subject as a fifth field for classify(); the
#   \x02 separator survives the tr chain (it only rewrites \r, \t, \n and \x01).
src_git() {
  git log --date=short --format='%x01%H%x09%ad%x09%s%x02%s %b' \
    | tr -d '\r' | tr '\t' ' ' | tr '\n' ' ' | tr '\001' '\n' | awk -v RE="$ALL_RE" -v W="$GIT_SHA_W" '
    NF == 0 { next }
    {
      n = split($0, a, " ")
      # fields were joined with a literal space by the format string; recover them
      sha = a[1]; dt = a[2]
      msg = substr($0, length(sha) + length(dt) + 3)
      sha = substr(sha, 1, W)
      j = index(msg, "\002"); subj = substr(msg, 1, j - 1); msg = substr(msg, j + 1)
      if (tolower(msg) ~ RE) print "git\t" sha "\t" dt "\t" msg "\t" subj
    }'
}

# ---------------------------------------------------------------------------
# redact_list FILE... — print, longest first, the literal dollar-figure tokens in FILE... whose
#   sha256 is listed in $REDACT_REG. Trailing full stops and commas are dropped before hashing
#   ("$X," at the end of a clause is the figure $X). One grep, one sha256sum over a directory of
#   token files, one awk join: no per-token subprocess. A registry that cannot be read, or has no
#   rows, is an ERROR: an empty list would silently publish every registered figure.
redact_list() {
  local t g reg="${CORRECTIONS_REDACT_REGISTRY:-$REDACT_REG}"   # read at CALL time: the selftest overrides it
  if [ ! -r "$reg" ] || [ "$(grep -c -v -E '^(#|$)' "$reg")" -eq 0 ]; then
    echo "CORRECTIONS_INVENTORY=ERROR redact-registry-unreadable $reg" >&2; return 2
  fi
  t=$(mktemp -d) || return 2
  LC_ALL=C grep -o -h -E "$TOK_RE" "$@" > "$t/raw"; g=$?
  if [ "$g" -gt 1 ]; then echo "CORRECTIONS_INVENTORY=ERROR redact-list-failed grep rc=$g" >&2; rm -rf "$t"; return 2; fi
  # Q-963 (batch 48; Codex Q835 A13#11): this function's status WAS its final `rm -rf`, so a failed
  # index or join below returned 0 with a short list, and a registered figure went out unredacted.
  # Each stage is now checked (pipefail is set), and the function returns 0 only at its end.
  LC_ALL=C sed 's/[.,]*$//' "$t/raw" | LC_ALL=C sort -u \
    | awk -v D="$t/tok" 'BEGIN { if (system("mkdir -p \"" D "\"") != 0) exit 3 }
        { f = D "/" NR; printf "%s", $0 > f; if (close(f) != 0) exit 3; print NR "\t" $0 }' > "$t/index" \
    || { echo "CORRECTIONS_INVENTORY=ERROR redact-list-failed index" >&2; rm -rf "$t"; return 2; }
  if [ -s "$t/index" ]; then
    ( cd "$t/tok" && sha256sum -- * ) > "$t/sums" \
      || { echo "CORRECTIONS_INVENTORY=ERROR redact-list-failed sha256sum" >&2; rm -rf "$t"; return 2; }
    awk -F'\t' 'FILENAME == ARGV[1] { if ($0 !~ /^#/ && NF >= 1 && $1 != "") reg[$1] = 1; next }
                FILENAME == ARGV[2] { split($0, p, "  "); dig[p[2]] = p[1]; next }
                ($1 in dig) && (dig[$1] in reg) { print length($2) "\t" $2 }' \
      "$reg" "$t/sums" "$t/index" | sort -t "$(printf '\t')" -k1,1nr | cut -f2- \
      || { echo "CORRECTIONS_INVENTORY=ERROR redact-list-failed join" >&2; rm -rf "$t"; return 2; }
  fi
  rm -rf "$t"
  return 0
}

# ---------------------------------------------------------------------------
# CLASSIFIER — one awk process for every record from every source.
#   Emits: id  date  class  matched  source  document  line  text
#
#   id is CONTENT-ADDRESSED (source + document + normalised text), not a sequence
#   number. A sequence number renumbers every downstream row the moment one candidate
#   is inserted, which would break CORRECTIONS.md's append-only property by way of its
#   own id column. Hash = polynomial mod 1000000007, printed hex. Collisions are
#   detected and reported, not silently merged.
# reg_adds (Q-1298) -- the commits (hash cut to GIT_SHA_W) that ADD a data row to a withdrawal registry:
#   documentation/RETRACTED_PHRASES.tsv or documentation/RETRACTED_FIGURES.tsv gains more data lines than it
#   loses in that commit. Comment lines (#) and empty lines are not data, so a commit that only rewords notes
#   or edits the header comment is not listed. One `git log -p -U0`; the options keep the patch text free of
#   the caller's git configuration (colour, an external diff, an order file).
reg_adds() {
  git -c diff.orderFile=/dev/null log -p -U0 --no-color --no-ext-diff --no-textconv --no-renames --format='%x01%H' \
      -- documentation/RETRACTED_PHRASES.tsv documentation/RETRACTED_FIGURES.tsv \
    | tr -d '\r' | awk -v W="$GIT_SHA_W" '
    function flush() { if (sha != "" && add > del) print sha; add = 0; del = 0 }
    /^\001/        { flush(); sha = substr($0, 2, W); hunk = 0; next }
    /^diff --git / { hunk = 0; next }
    /^@@ /         { hunk = 1; next }
    hunk && /^[+]/ { c = substr($0, 2); if (c != "" && c !~ /^#/) add++; next }
    hunk && /^-/   { c = substr($0, 2); if (c != "" && c !~ /^#/) del++; next }
    END            { flush() }' | LC_ALL=C sort -u
}
classify() {
  CI_MONEY_RE="$MONEY_RE" CI_CLOUD_RE="$CLOUD_RE" CI_CLOUD_BARE="$CLOUD_BARE" \
  CI_CLOUD_HOST="$CLOUD_HOST" CI_CLOUD_CTX="$CLOUD_CTX" CI_ONDEMAND_RE="$ONDEMAND_RE" CI_COSTD_MARK="$COSTD_MARK" awk -F'\t' \
    -v C1RE="$C1_RE" -v C2RE="$C2_RE" -v C3RE="$C3_RE" -v C4RE="$C4_RE" \
    -v MAXTEXT=400 -v REDACT_FILE="${REDACT_FILE:-}" -v REGADD_FILE="${REGADD_FILE:-}" -v REDMARK="$REDACT_MARK" \
    -v COSTMARK="$COST_MARK" -v CLOUDMARK="$CLOUD_MARK" '
    function repl(s, t, r,   o, i) {   # literal (not regex) replace-all: tokens carry "$" and "."
      o = ""
      while ((i = index(s, t)) > 0) { o = o substr(s, 1, i - 1) r; s = substr(s, i + length(t)) }
      return o s
    }
    # redmoney(s) — CX-230 (2026-09-29): EVERY dollar-figure token in s becomes COSTMARK, not only
    # the registered ones. A token is MONEY_RE (a dollar sign, a number with optional digit-group
    # commas, decimal part and K/k/M, and an optional hyphen or en-dash range).
    # Q-958 (2026-10-03, Codex Q835 P-11): the ONLY token kept is a bare `$N` (digits only) that sits
    # INSIDE A BACKTICK CODE SPAN -- an odd number of backticks before it on the line and at least one
    # after it -- which is how prose quotes an awk or shell field (`$3`, `$8 ~ /x/`, `a[$1]`). The old
    # rule kept a bare `$N` whenever ONE neighbouring character looked like code: a quote, bracket,
    # brace or parenthesis before it, or a quote, `=`, `~`, `+`, `]` or `}` after it. So a `$`
    # amount in parentheses, in quotes or followed by a plus sign was published as "code". A line of
    # a fenced code block carries no backticks of its own, so a field there is redacted too: the
    # cost of that is a marker in place of a field reference, never a published figure.
    # Q-985 (batch 42; Codex gpt-6-astra, Q964-D08#5): "inside a code span" is now the CommonMark rule,
    # not a parity count. The count took EVERY backtick before the amount, escaped ones included, so a
    # prose amount between two escaped backticks (\`x; price <amount>; \`) read as code and was published;
    # the f9b50120 classifier redacted it. codespans() fills SPA/SPB with the CONTENT range of each span
    # (1-based, inclusive): a run of N backticks opens a span that closes at the next run of EXACTLY N,
    # an opener with no such closer is literal, and a backtick after a backslash outside a span is
    # escaped. The same rule as md_code_spans() in scripts/doc_gates.d/md_normalise.sh.
    function codespans(s,   n, i, j, k, m, L, ns, r) {
      delete SPA; delete SPB; ns = 0; n = length(s); i = 1
      while (i <= n) {
        r = match(substr(s, i), /[\\`]/)
        if (r == 0) break
        i += r - 1
        if (substr(s, i, 1) == "\\") { i += 2; continue }
        j = i; while (j <= n && substr(s, j, 1) == "`") j++
        L = j - i; k = j; m = 0
        while (k <= n) {
          if (substr(s, k, 1) != "`") { k++; continue }
          m = k; while (m <= n && substr(s, m, 1) == "`") m++
          if (m - k == L) break
          k = m; m = 0
        }
        if (k > n || m == 0) { i = j; continue }
        ns++; SPA[ns] = j; SPB[ns] = k - 1; i = m
      }
      return ns
    }
    function redmoney(s,   o, t, s0, base, ns, k, a, b, keep, rs, rl) {
      o = ""; s0 = s; base = 0; ns = -1
      while (match(s, MONEY_RE)) {
        rs = RSTART; rl = RLENGTH   # codespans() calls match() too, which resets RSTART/RLENGTH
        t = substr(s, rs, rl); keep = 0
        if (t ~ /^\$[0-9]+$/) {
          if (ns < 0) ns = codespans(s0)
          a = base + rs; b = base + rs + rl - 1
          for (k = 1; k <= ns; k++) if (SPA[k] <= a && b <= SPB[k]) { keep = 1; break }
        }
        if (keep) {
          o = o substr(s, 1, rs + rl - 1)
        } else {
          o = o substr(s, 1, rs - 1) COSTMARK
        }
        base += rs + rl - 1
        s = substr(s, rs + rl)
      }
      return o s
    }
    # redcloud(s) / cloudtok(s, re, keep, lb) -- Q-1140, see CLOUD_RE. cloudtok replaces each match of
    # re that stands as a whole token (no letter, digit or underscore on either side, and with lb set no
    # hyphen before it: a review id such as C-<size> is not a size) by CLOUDMARK, keeping the match from
    # character keep+1 on (keep = 0: the whole match goes). One pass per pattern, left to right; a match
    # that is part of a longer word is kept as text.
    function cloudtok(s, re, keep, lb, mk,   o, rs, rl, bc, ac) {
      if (mk == "") mk = CLOUDMARK
      o = ""
      while (match(s, re)) {
        rs = RSTART; rl = RLENGTH
        bc = (rs > 1) ? substr(s, rs - 1, 1) : substr(o, length(o), 1)
        ac = substr(s, rs + rl, 1)
        if (bc !~ /[A-Za-z0-9_]/ && ac !~ /[A-Za-z0-9_]/ && !(lb && bc == "-")) {
          o = o substr(s, 1, rs - 1) mk (keep ? substr(s, rs + keep, rl - keep) : "")
        } else {
          o = o substr(s, 1, rs + rl - 1)
        }
        s = substr(s, rs + rl)
      }
      return o s
    }
    function redcloud(s,   r) {
      r = cloudtok(s, CLOUD_RE, 0, 0)
      if (r != s || match(s, CLOUD_CTX)) {
        r = cloudtok(r, CLOUD_BARE, 0, 1)
        r = cloudtok(r, CLOUD_HOST, 6, 0)
      }
      return cloudtok(r, ONDEMAND_RE, 0, 0, COSTDMARK)
    }
    function hash(s,   i, h, n) {
      h = 0; n = length(s)
      for (i = 1; i <= n; i++) h = (h * 131 + index(CHARS, substr(s, i, 1))) % 1000000007
      return sprintf("%x", h)
    }
    # Q-1156 round 3 (R3): the "(" at s[i] opens a link destination and title; return the index of the ")" that
    # closes them, or 0 when s[i..] is not one. A destination is `<...>` or a run without spaces whose own
    # parentheses balance; a title is "...", \047...\047 or (...). Brackets and parentheses inside either are text.
    function linkend(s, i,   n, c, pd, q) {
      n = length(s); i++
      while (i <= n && substr(s, i, 1) ~ /[ \t]/) i++
      if (substr(s, i, 1) == "<") {
        for (i++; i <= n; i++) { c = substr(s, i, 1); if (c == "\\") { i++; continue }; if (c == ">") break; if (c == "<") return 0 }
        if (i > n) return 0
        i++
      } else {
        for (pd = 0; i <= n; i++) { c = substr(s, i, 1)
          if (c == "\\") { i++; continue }
          if (c ~ /[ \t]/ || (c == ")" && pd == 0)) break
          if (c == "(") pd++; else if (c == ")") pd--
        }
        if (pd != 0) return 0
      }
      while (i <= n && substr(s, i, 1) ~ /[ \t]/) i++
      c = substr(s, i, 1)
      if (c == "\"" || c == "\047" || c == "(") {
        q = (c == "(") ? ")" : c
        for (i++; i <= n; i++) { c = substr(s, i, 1); if (c == "\\") { i++; continue }; if (c == q) break; if (q == ")" && c == "(") return 0 }
        if (i > n) return 0
        for (i++; i <= n && substr(s, i, 1) ~ /[ \t]/; ) i++
      }
      return (i <= n && substr(s, i, 1) == ")") ? i : 0
    }
    function firsttok(low, re,   m) {
      if (match(low, re) == 0) return ""
      return substr(low, RSTART, RLENGTH)
    }
    # Q-1298 (commit rows): the first C1 token that is NOT part of a file name or an identifier. C1 means a claim
    # was withdrawn, and the registry is called RETRACTED_PHRASES.tsv, so a commit whose message only NAMED that
    # file was filed as a withdrawal. The word a token stands in is the run of [a-z0-9_./-] around it, without
    # the full stops that end a sentence. A token in a word that holds an underscore (retracted_phrases,
    # gate_retract_figures) or ends in a file extension (withdrawn.tsv) is skipped, and the search goes on after
    # it. A slash alone does not make a name: "refuted/corrected/withdrawn" is prose.
    # ONE name still counts: the name of a withdrawal registry, when the commit ADDS a data row to a registry
    # (reg = 1; see reg_adds). Such a commit registers newly retired wording, which is a withdrawal whatever
    # words its message uses; a commit that only rewords registry notes, or only mentions the file, is not.
    # LIMITS, stated. C1 only: the other three classes still match inside a name (a message that names
    # CORRECTIONS.md alone is still C3 by "corrections"). Commit rows only: for a line of a document there is no
    # commit to ask, and the lines whose only C1 token is the registry name include real statements that wording
    # was registered there, so those rows are left as they were (a line that merely points at the registry is
    # still C1 by its name).
    function firsttok_c1(low, re, reg,   off, s, l, a, b, n, w) {
      off = 0; n = length(low)
      while (match(substr(low, off + 1), re) > 0) {
        s = off + RSTART; l = RLENGTH
        a = s; while (a > 1 && substr(low, a - 1, 1) ~ /[a-z0-9_.\/-]/) a--
        b = s + l - 1; while (b < n && substr(low, b + 1, 1) ~ /[a-z0-9_.\/-]/) b++
        w = substr(low, a, b - a + 1); sub(/[.]+$/, "", w)
        if (w !~ /_/ && w !~ /[.](md|tsv|txt|sh|py|c|h|json|lean|csv|log|out|pdf|yml|yaml|toml|cff|html|png|svg|gz|pin)$/)
          return substr(low, s, l)
        if (reg && w ~ /(^|\/)retracted_(phrases|figures)([.]tsv)?$/) return substr(low, s, l)
        off = s + l - 1
      }
      return ""
    }
    BEGIN {
      CHARS = " !\"#$%&'"'"'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"
      OFS = "\t"
      tokre["C1"] = C1RE; tokre["C2"] = C2RE; tokre["C3"] = C3RE; tokre["C4"] = C4RE
      print "id", "date", "class", "matched", "source", "document", "line", "text"
      MONEY_RE = ENVIRON["CI_MONEY_RE"]   # via the environment: -v would eat the backslashes
      CLOUD_RE = ENVIRON["CI_CLOUD_RE"]; CLOUD_BARE = ENVIRON["CI_CLOUD_BARE"]
      CLOUD_HOST = ENVIRON["CI_CLOUD_HOST"]; CLOUD_CTX = ENVIRON["CI_CLOUD_CTX"]
      ONDEMAND_RE = ENVIRON["CI_ONDEMAND_RE"]; COSTDMARK = ENVIRON["CI_COSTD_MARK"]
      nred = 0
      if (REDACT_FILE != "") while ((getline r < REDACT_FILE) > 0) if (r != "") red[++nred] = r
      if (REGADD_FILE != "") while ((getline r < REGADD_FILE) > 0) if (r != "") REGADD[r] = 1   # Q-1298: see reg_adds
    }
    {
      src = $1
      if (src == "git") { doc = $2; ln = "-"; dt = $3; text = $4; subj = $5 }
      else              { doc = $2; ln = $3;  dt = "";  text = $4; subj = "" }
      cdt = dt   # the commit date on a git row, "" otherwise (Q-763, below)

      low = tolower(text)

      cls = ""; tok = ""
      # Q-1298: on a commit row a C1 token inside a name does not count (firsttok_c1); other rows are read as before
      tok = (src == "git") ? firsttok_c1(low, C1RE, (doc in REGADD)) : firsttok(low, C1RE); if (tok != "") { cls = "C1" }
      if (cls == "") { tok = firsttok(low, C2RE); if (tok != "") cls = "C2" }
      if (cls == "") { tok = firsttok(low, C3RE); if (tok != "") cls = "C3" }
      if (cls == "") { tok = firsttok(low, C4RE); if (tok != "") cls = "C4" }
      if (cls == "") next

      # date: an explicit ISO date on the line beats everything (it is the date the
      # correction is ASSERTED to have happened); otherwise the commit date; else "-".
      # 🔴 2026-09-24 (Q-747, V3A-105#4): the date is BOUND TO THE MARKER when the line says so.
      # It used to be the FIRST ISO date on the line, so CANONICAL_HASHES.md:117 -- "... not
      # planned (2026-08-01) ... WITHDRAWN 2026-08-24 -- ..." -- was dated 2026-08-01, a date the
      # line gives for something else. Now, when an occurrence of a token of the winning class is
      # IMMEDIATELY followed by a date (only spaces/punctuation between: "WITHDRAWN 2026-08-24",
      # "(Corrected 2026-07-04:"), that date is the one asserted. Otherwise the first date, as
      # before. Deliberately tight: a looser "first date within 40 characters after the token"
      # was measured against the corpus and mis-dated rows such as "supersedes the 2026-07-03
      # estimator value" and "corrected ... -- a 2026-05-30 doc-pass", where the nearby date is
      # the thing corrected, not the correction. A `changelog` row keeps its row date (column 2 of
      # a revision table, which is also its first date). The date is not part of the id.
      if (match(text, /20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]/)) {
        dt = substr(text, RSTART, RLENGTH)
        if (src != "changelog") {
          # G5a (Codex F06-002#1): the bound date may sit after a short attribution ("**CORRECTED**
          # (self, 2026-07-04)"); and a token that sits INSIDE a bracketed marker ("[CORRECTED
          # 2026-09-02 -- ... That claim is withdrawn; ...]") is dated by that bracket.
          bound = ""; scan = low; off = 0
          while (match(scan, tokre[cls])) {
            tpos = off + RSTART
            rest = substr(text, off + RSTART + RLENGTH)
            adv = RSTART + RLENGTH
            if ((match(rest, /^[^A-Za-z0-9]*20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]/) && RLENGTH <= 14) ||
                (match(rest, /^[^A-Za-z0-9]*[A-Za-z]+, 20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]/) && RLENGTH <= 24)) {
              bound = substr(rest, RLENGTH - 9, 10); break
            }
            # FV2-G3a (Codex gpt-6-astra F06-002#1): the enclosing marker is `[Word date ...` OR `(Word date ...`,
            # and it is still open at the token when its OWN bracket depth has not returned to zero -- a
            # nested Markdown link `[x](y)` inside the marker closes nothing (the first `]` used to end it,
            # so the CITATIONS.md:110 marker "[CORRECTED 2026-09-01 -- ... [SOLVE.md](SOLVE.md) ..." bound
            # to the first date of the line instead). The last such opener before the token is the candidate.
            # A `[` opener takes any word (the ledger marker shape, as before); a `(` opener only one of the
            # correction words scripts/correction_marker_inventory.sh admits for its parenthesised form (Q-935):
            # corrected, correction, superseded, withdrawn, retracted -- "(measured 2026-09-02", "(since
            # 2026-08-21" and "(Updated 2026-10-11" are notes, not markers, and must not re-date a row.
            # Q-1156 (U4a-7, Codex gpt-6-astra Q835 U4a): EVERY opener is a candidate, and the innermost one still
            # open at the token wins. Only the last was tried, so a closed nested link with a dated label
            # (`[CORRECTED 2026-09-02 -- see [Report 2026-08-01](r.md); withdrawn]`) hid the enclosing marker.
            head = substr(text, 1, tpos - 1); bo = 0; bn = 0
            while (match(substr(head, bo + 1), /[[(][A-Za-z]+ 20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]/)) {
              oword = tolower(substr(head, bo + RSTART + 1, RLENGTH - 12)); ochar = substr(head, bo + RSTART, 1)
              if (ochar == "[" || oword ~ /^(corrected|correction|superseded|withdrawn|retracted)$/) {
                bn++; bcd[bn] = substr(head, bo + RSTART + RLENGTH - 10, 10); bco[bn] = ochar; bce[bn] = bo + RSTART + RLENGTH - 1
              }
              bo += RSTART + RLENGTH - 1
            }
            for (bk = bn; bk >= 1 && bound == ""; bk--) {
              bopen = bco[bk]; bclose = (bopen == "[") ? "]" : ")"; depth = 1; rest2 = substr(head, bce[bk] + 1)
              # Q-1156 (N5): an escaped bracket is text, and a link destination `](...)` closes nothing of the marker
              for (ci = 1; ci <= length(rest2) && depth > 0; ci++) { ch = substr(rest2, ci, 1)
                if (ch == "\\") { ci++; continue }
                if (ch == bopen) depth++; else if (ch == bclose) depth--
                if (ch == "]" && depth > 0 && substr(rest2, ci + 1, 1) == "(" && (le = linkend(rest2, ci + 1)) > 0) ci = le   # round 3 (R3): a quoted title or an <...> destination may hold ( ) ] too; a "(" that opens no link is text
              }
              if (depth > 0) bound = bcd[bk]
            }
            if (bound != "") break
            scan = substr(scan, adv); off += adv - 1
          }
          if (bound != "") dt = bound
        }
      }
      else if (dt == "") dt = "-"
      # 2026-09-25 (Q-763, V3A-014#1): a date that OPENS a range ("wrong (2026-04-06..2026-07-05)",
      # "from 2026-04-06 to 2026-07-05") is the start of the period described, not the date of the
      # correction. When the chosen date is such a range start, a git row takes its commit date
      # and any other row the END date of the range.
      if (match(text, /20[0-9][0-9]-[0-9][0-9]-[0-9][0-9](\.\.| to )20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]/) && dt == substr(text, RSTART, 10))
        dt = (cdt != "") ? cdt : substr(text, RSTART + RLENGTH - 10, 10)

      # Truncation marker is explicit. `matched` above already carries the evidence for
      # the verdict, which is the whole reason truncation is survivable here.
      out = text
      if (length(out) > MAXTEXT) out = substr(out, 1, MAXTEXT) "  [...truncated]"
      gsub(/[[:space:]]+/, " ", out)
      sub(/^ /, "", out)

      key = src "|" doc "|" tolower(out)
      id = toupper(substr(src, 1, 3)) "-" hash(key)
      # 🔴 2026-09-24 (Q-747, V3A-105#3): the id is hashed over the TRUNCATED text (kept, so that
      # none of the 1,115 truncated published ids renumbers), but the collision check now compares
      # the FULL normalised text. It compared `key`, so two distinct lines sharing their first
      # MAXTEXT characters -- the same key by construction -- got one id silently (Fable R: a
      # C3 line and a C1 line, one id, rc 0). Identical full text is the same row, not a collision.
      full = text; gsub(/[[:space:]]+/, " ", full); sub(/^ /, "", full)
      fkey = src "|" doc "|" tolower(full)
      if (id in seen && seen[id] != fkey) {
        printf("COLLISION\t%s\t%s\n", id, key) > "/dev/stderr"
        collided = 1
      }
      seen[id] = fkey
      # REDACTED FIGURES (see redact_list): the id above hashes the unredacted text, so it is stable;
      # only the published text column changes. Redact BEFORE truncating, so a figure that
      # straddled the old cut cannot survive as a fragment. Registered figures first (their own
      # marker), then every other dollar figure (CX-230, see redmoney).
      pub = text
      for (k = 1; k <= nred; k++) pub = repl(pub, red[k], REDMARK)
      pub = redmoney(pub)
      if (pub != text) {
        if (length(pub) > MAXTEXT) pub = substr(pub, 1, MAXTEXT) "  [...truncated]"
        gsub(/[[:space:]]+/, " ", pub); sub(/^ /, "", pub)
        out = pub
      }
      # a commit row publishes its SUBJECT (see src_git); everything above used the full message.
      if (src == "git" && subj != "") {
        pub = subj
        for (k = 1; k <= nred; k++) pub = repl(pub, red[k], REDMARK)
        pub = redmoney(pub)
        pub = redcloud(pub)
        if (length(pub) > MAXTEXT) pub = substr(pub, 1, MAXTEXT) "  [...truncated]"
        gsub(/[[:space:]]+/, " ", pub); sub(/^ /, "", pub)
        out = pub
      }
      print id, dt, cls, tok, src, doc, ln, out
    }
    END { if (collided) exit 3 }'
}

# 🔴 2026-09-24 (Q-747, V3A-105#1): each source is captured to its own file and its status read
# BEFORE anything is classified. See src_markdown for the fail-open this replaces. A source that
# fails, or yields nothing, is an ERROR with its name on the line: the population floor below is a
# second net, and it did not catch this case (744 git rows clear a floor of 50 on their own).
sweep() {
  local d rc_md rc_git rc
  d=$(mktemp -d) || { echo "CORRECTIONS_INVENTORY=ERROR mktemp-failed" >&2; return 2; }
  if [ "$(git rev-parse --is-shallow-repository 2>/dev/null)" != "false" ]; then
    echo "CORRECTIONS_INVENTORY=ERROR shallow-repository — git log would see a truncated history" >&2
    rm -rf "$d"; return 2
  fi
  src_markdown > "$d/md";  rc_md=$?
  src_git      > "$d/git"; rc_git=$?
  reg_adds     > "$d/regadds" || { echo "CORRECTIONS_INVENTORY=ERROR source-failed:registry-history" >&2; rm -rf "$d"; return 2; }   # Q-1298
  if [ "$rc_md" -ne 0 ] || [ ! -s "$d/md" ]; then
    echo "CORRECTIONS_INVENTORY=ERROR source-failed:markdown rc=$rc_md rows=$(grep -c . "$d/md")" >&2
    rm -rf "$d"; return 2
  fi
  if [ "$rc_git" -ne 0 ] || [ ! -s "$d/git" ]; then
    echo "CORRECTIONS_INVENTORY=ERROR source-failed:git rc=$rc_git rows=$(grep -c . "$d/git")" >&2
    rm -rf "$d"; return 2
  fi
  redact_list "$d/md" "$d/git" > "$d/redact" || { rm -rf "$d"; return 2; }   # it printed its ERROR
  cat "$d/md" "$d/git" | REDACT_FILE="$d/redact" REGADD_FILE="$d/regadds" classify; rc=$?
  rm -rf "$d"; return "$rc"
}

# ---------------------------------------------------------------------------
# SELF-TEST — known-answer anchors, written before the classifier was trusted.
#
#   Each anchor is a REAL line from this repo (or the exact false-positive shape that
#   motivated a rule) with a hand-computed expected class. If the classifier drifts, the
#   anchor fails and names which rule moved. Anchors are checked against the CLASSIFIER
#   ITSELF via stdin, not against the corpus, so they keep working as the corpus changes.
selftest() {
  local rc=0 tmp
  tmp=$(mktemp) || return 2

  # anchor <label> <expected-class> <expected-matched> <text>
  anchor() {
    local label="$1" ecls="$2" etok="$3" txt="$4" got gcls gtok
    got=$(printf 'inline\tANCHOR.md\t1\t%s\n' "$txt" | classify | tail -n +2)
    gcls=$(printf '%s' "$got" | cut -f3)
    gtok=$(printf '%s' "$got" | cut -f4)
    if [ "$gcls" = "$ecls" ] && [ "$gtok" = "$etok" ]; then
      echo "  [ok]   $label -> $gcls via \"$gtok\""
    else
      echo "  [FAIL] $label -> got ($gcls, \"$gtok\"), expected ($ecls, \"$etok\")"
      rc=1
    fi
  }

  echo "== CORRECTIONS INVENTORY SELF-TEST (known-answer anchors) =="

  # (1) The motivating C1: SPECIFICATION.md's RETRACTED "Theorem (Forced orientation)" paragraph.
  anchor "C1 hard token (SPECIFICATION.md retracted forced-orientation shape)" C1 "retracted" \
    '**RETRACTED (2026-07-26) — former "Theorem (Forced orientation)".** That claim is false.'

  # (2) The 21 false positives. THIS IS THE ANCHOR THAT DEFINES C1: soft prose asserting
  #     falsity, with no retraction verb, must NOT be C1. It carries no other class token
  #     either, so the correct answer is "no row at all" — the classifier must stay silent.
  local softout
  softout=$(printf 'inline\tANCHOR.md\t1\t%s\n' \
    'The claim is false and the premise was wrong; the published result is refuted.' \
    | classify | tail -n +2)
  if [ -z "$softout" ]; then
    echo "  [ok]   C1 soft-prose false positive is NOT classified (the 21-FP anchor)"
  else
    echo "  [FAIL] C1 soft-prose false positive was classified: $softout"
    rc=1
  fi

  # (3) C2, in the exact shape of the 2026-08-01 propagation failure.
  anchor "C2 circulated scope-label (TR-2 v1.20 shape)" C2 "rescoped" \
    'Conflict theorem rescoped 2026-07-30 to C1nC2nC4nC5 scope; propagated 2026-08-01.'

  # (4) C3, the bulk class.
  anchor "C3 typo/consistency (SOLVE.md:334 shape)" C3 "corrected" \
    '*(Corrected 2026-07-04: previously listed as "4".)*'

  # (5) C4, which must be reachable but must NOT outrank anything.
  anchor "C4 qualifier (excluded class, still reachable)" C4 "caveat" \
    'Applying the same methodology adds a critical methodological caveat.'

  # (6) PRIORITY. A line carrying BOTH a C1 and a C3 token must classify C1 and must
  #     say so via `matched`. Without this anchor the priority order is untested and a
  #     retraction narrated as a "correction" would be filed as a typo.
  anchor "priority C1 > C3 on a mixed line" C1 "withdrawn" \
    'Withdrawn 2026-08-01: the hard-floor claim; corrected label is heuristic floor k >= 12.'

  # (Q-1298) on a COMMIT row a C1 token inside a file name or an identifier is not a withdrawal, unless the commit
  # adds a row to a withdrawal registry. ganchor <label> <class> <matched> <message> [list file]: one commit row
  # (hash abc1234) through classify(); class "-" wants no row at all. The text is built from parts so that this
  # script's own lines do not carry the forms they test.
  local _rp="documentation/RETRACTED""_PHRASES.tsv" _sw="STAYS""_WITHDRAWN" _gf="gate_retract""_figures" q1298f q1298g
  ganchor() {
    local label="$1" ecls="$2" etok="$3" txt="$4" got
    got=$(printf 'git\tabc1234\t2026-01-01\t%s\t%s\n' "$txt" "subject" | REGADD_FILE="${5:-}" classify | tail -n +2 | cut -f3,4)
    if [ "$got" = "$ecls	$etok" ] || { [ "$ecls" = "-" ] && [ -z "$got" ]; }; then echo "  [ok]   $label"
    else echo "  [FAIL] $label -> got ($got), expected ($ecls, $etok)"; rc=1; fi
  }
  ganchor "Q-1298 a: commit row: the registry's file name beside a real C3 token is C3" C3 "corrected" \
    "Six notes in $_rp were reworded and one date was corrected."
  ganchor "Q-1298 b: commit row: a message that only names the registry file is not classified" - "" \
    "The phrases are listed in $_rp."
  ganchor "Q-1298 c: commit row: an identifier ($_gf, $_sw) is not a withdrawal" C3 "corrected" \
    "$_gf gains a guard, the status reads $_sw, and one pointer was corrected."
  ganchor "Q-1298 d: commit row: a real token after the file name is C1, by the real token" C1 "withdrawn" \
    "$_rp gains a note: the claim is withdrawn."
  ganchor "Q-1298 e: commit row: a real token before the file name is C1" C1 "retracted" \
    "The figure was retracted; see $_rp."
  ganchor "Q-1298 f: commit row: a slash in prose is not a file name" C1 "withdrawn" \
    'The scorecard sorts claims as refuted/corrected/withdrawn/confirmed.'
  ganchor "Q-1298 g: commit row: a file extension with no underscore" C3 "corrected" \
    'The list is kept in withdrawn.tsv and its count was corrected.'
  ganchor "Q-1298 h: commit row: a file name at the end of a sentence" C3 "corrected" \
    'It is listed in withdrawn.tsv. The count was corrected.'
  ganchor "Q-1298 i: commit row: a sentence end with no space after it is not an extension" C1 "withdrawn" \
    'The claim was withdrawn.Then the label was corrected.'
  ganchor "Q-1298 j: commit row: C1 only -- a message that names CORRECTIONS.md alone is still C3 (stated limit)" C3 "corrections" \
    'See CORRECTIONS.md for the entry.'
  anchor "Q-1298 k: a line of a DOCUMENT that names the registry is C1 as before (stated limit: no commit to ask)" C1 "retracted" \
    "The retired wording is registered in [the registry]($_rp)."
  # the registry exception: the same message on a commit that ADDS a registry row is C1 by the file name
  q1298f=$(mktemp) && {
    printf 'abc1234\n' >"$q1298f"
    ganchor "Q-1298 l: the message of anchor a, on a commit that adds a registry row, is C1 by the registry's name" C1 "retracted" \
      "Six notes in $_rp were reworded and one date was corrected." "$q1298f"
    ganchor "Q-1298 n: on such a commit a name that is not a registry's still does not count" C3 "corrected" \
      "$_gf gains a guard; one pointer was corrected." "$q1298f"
    q1298g=$(printf 'git\tdef5678\t2026-01-01\t%s\t%s\n' "Six notes in $_rp were reworded and one date was corrected." "subject" | REGADD_FILE="$q1298f" classify | tail -n +2 | cut -f3,4)
    if [ "$q1298g" = "C3	corrected" ]; then echo "  [ok]   Q-1298 m: another commit, the same message, the same list: C3"
    else echo "  [FAIL] Q-1298 m: a commit that is not in the list -> got ($q1298g), expected (C3, corrected)"; rc=1; fi
    rm -f "$q1298f"
  } || { echo "  [FAIL] Q-1298 l-n: mktemp failed, so the cases did not run"; rc=1; }
  # reg_adds on the real history. Known answers, each read from its commit: 81f59e06 adds one phrase row, 8f2f292c
  # five, 8178c33d two, 316c6581 two; ba8b2c03 rewords registry notes (as many lines out as in) and 41cad59a edits
  # only comment lines of the figure registry.
  local q1298r q1298bad="" _h q1298s; q1298r=$(reg_adds 2>/dev/null | tr '\n' ' ')
  for _h in 81f59e06 8f2f292c 8178c33d 316c6581; do case " $q1298r" in *" $_h "*) ;; *) q1298bad="$q1298bad missing:$_h" ;; esac; done
  for _h in ba8b2c03 41cad59a; do case " $q1298r" in *" $_h "*) q1298bad="$q1298bad listed:$_h" ;; esac; done
  if [ -z "$q1298bad" ]; then echo "  [ok]   Q-1298 p: reg_adds lists the four commits that add registry rows and neither of the two that only edit notes or comments"
  else echo "  [FAIL] Q-1298 p: reg_adds on the real history:$q1298bad"; rc=1; fi
  # and through sweep() itself, so the wiring is tested: two of the four are C1 in the table, the note-rewording commit is C3
  q1298s=$(sweep 2>/dev/null | awk -F'\t' '$5 == "git" && ($6 == "81f59e06" || $6 == "316c6581" || $6 == "ba8b2c03") { print $6 "=" $3 }' | LC_ALL=C sort | tr '\n' ' ')
  if [ "$q1298s" = "316c6581=C1 81f59e06=C1 ba8b2c03=C3 " ]; then echo "  [ok]   Q-1298 q: in the swept table 81f59e06 and 316c6581 are C1 and ba8b2c03 is C3"
  else echo "  [FAIL] Q-1298 q: the swept table has ($q1298s), expected (316c6581=C1 81f59e06=C1 ba8b2c03=C3)"; rc=1; fi

  # (7) DATE extraction prefers the asserted date over any commit date.
  local dout
  dout=$(printf 'git\tabc1234\t2026-01-01\tCorrected 2026-07-05 per Shaughnessy 2022\n' \
    | classify | tail -n +2 | cut -f2)
  if [ "$dout" = "2026-07-05" ]; then
    echo "  [ok]   date prefers the asserted ISO date (2026-07-05) over the commit date"
  else
    echo "  [FAIL] date extraction: got '$dout', expected 2026-07-05"
    rc=1
  fi

  # (8) SOURCE separation: a revision-history row is `changelog`, not `inline`.
  #     This anchor calls src_markdown ITSELF. The first version re-implemented the
  #     splitter inside the anchor and then `head -400`-ed the corpus, so it tested a
  #     copy of the logic against a truncated input and reported FAIL while the real
  #     splitter was fine — a checker defect, which is the class that dominated
  #     2026-08-01. An anchor that does not run the production code path proves nothing.
  local sc si
  sc=$(src_markdown | awk -F'\t' '$1=="changelog"' | wc -l)
  si=$(src_markdown | awk -F'\t' '$1=="inline"'    | wc -l)
  if [ "${sc:-0}" -gt 0 ] && [ "${si:-0}" -gt 0 ]; then
    echo "  [ok]   src_markdown separates sources (changelog=$sc, inline=$si)"
  else
    echo "  [FAIL] src_markdown split degenerate (changelog=$sc, inline=$si)"
    rc=1
  fi

  # (8b) and it must put a KNOWN revision row on the changelog side. TR-9's v1.16 row is
  #      the anchor: a `| v1.16 | 2026-08-01 | ...corrected...` line that any naive
  #      "line contains 'corrected'" sweep would file as inline prose.
  local kr
  kr=$(src_markdown | awk -F'\t' '$2=="reports/TR9_PRICING_THE_CONSTRAINTS.md" && $1=="changelog"' | wc -l)
  if [ "${kr:-0}" -gt 0 ]; then
    echo "  [ok]   known changelog rows in TR-9 land in the changelog source ($kr)"
  else
    echo "  [FAIL] TR-9 revision rows did not land in the changelog source"
    rc=1
  fi

  # (9) ID STABILITY: the same input twice must produce the same id.
  local i1 i2
  i1=$(printf 'inline\tX.md\t1\tCorrected 2026-07-04: previously listed as 4.\n' | classify | tail -1 | cut -f1)
  i2=$(printf 'inline\tX.md\t9\tCorrected 2026-07-04: previously listed as 4.\n' | classify | tail -1 | cut -f1)
  if [ -n "$i1" ] && [ "$i1" = "$i2" ]; then
    echo "  [ok]   id is content-addressed and line-number independent ($i1)"
  else
    echo "  [FAIL] id instability: '$i1' vs '$i2' (line number leaked into the id)"
    rc=1
  fi

  # (10)-(13) 2026-09-24, Q-747 (Codex v3 E3 V3A-105). Each leg is the red case Fable R executed.
  # (10) GIT- ids do not depend on core.abbrev: every git row's hash is exactly 8 characters at
  #      core.abbrev=7 (the default-config clone that reproduced 0 of 562 published ids).
  local badlen ngit
  ngit=$(GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.abbrev GIT_CONFIG_VALUE_0=7 src_git | grep -c .)
  badlen=$(GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.abbrev GIT_CONFIG_VALUE_0=7 src_git \
             | awk -F'\t' 'length($2) != 8' | grep -c .)
  if [ "${ngit:-0}" -gt 0 ] && [ "${badlen:-1}" -eq 0 ]; then
    echo "  [ok]   GIT- hash column is a fixed 8 characters at core.abbrev=7 ($ngit rows)"
  else
    echo "  [FAIL] GIT- hash column depends on core.abbrev (rows=$ngit, not 8 chars=$badlen)"
    rc=1
  fi

  # (11) two DISTINCT lines sharing their first 400 characters get one id: that must be a loud
  #      COLLISION (exit 3), not a silent merge. Control: the same line twice is one row, rc 0.
  local pfx crc crc2
  pfx=$(printf 'x%.0s' $(seq 1 405))     # > MAXTEXT, so both lines truncate to the same 400
  printf 'inline\tX.md\t1\t%s Corrected tail one\ninline\tX.md\t2\t%s Withdrawn tail two\n' "$pfx" "$pfx" \
    | classify >/dev/null 2>&1; crc=$?
  printf 'inline\tX.md\t1\t%s Corrected tail one\ninline\tX.md\t2\t%s Corrected tail one\n' "$pfx" "$pfx" \
    | classify >/dev/null 2>&1; crc2=$?
  if [ "$crc" -eq 3 ] && [ "$crc2" -eq 0 ]; then
    echo "  [ok]   shared-400-char-prefix lines collide LOUDLY (rc 3); an identical repeat does not"
  else
    echo "  [FAIL] truncated-prefix collision: distinct rc=$crc (want 3), identical rc=$crc2 (want 0)"
    rc=1
  fi

  # (12) the date is the one bound to the marker, not the first on the line (CANONICAL_HASHES:117).
  dout=$(printf 'inline\tX.md\t1\t%s\n' \
    'not planned (2026-08-01). More prose here. **[WITHDRAWN 2026-08-24 — the figure exceeds its own bound' \
    | classify | tail -n +2 | cut -f2)
  if [ "$dout" = "2026-08-24" ]; then
    echo "  [ok]   date bound to the marker (2026-08-24), not the first date on the line"
  else
    echo "  [FAIL] date binding: got '$dout', expected 2026-08-24"
    rc=1
  fi

  # (14) Q-763: a date opening a RANGE is not the correction date (the Mawangdui git row was dated
  #      2026-04-06, the first day the array was wrong). git row -> commit date; inline -> range end.
  local gdt idt
  gdt=$(printf 'git\tabc12345\t2026-07-05\t%s\n' 'ERRATUM: the array was wrong (2026-04-06..2026-07-05); claim withdrawn' \
    | classify | tail -n +2 | cut -f2)
  idt=$(printf 'inline\tX.md\t1\t%s\n' 'The array was wrong from 2026-04-06 to 2026-07-05; the claim is withdrawn.' \
    | classify | tail -n +2 | cut -f2)
  if [ "$gdt" = "2026-07-05" ] && [ "$idt" = "2026-07-05" ]; then
    echo "  [ok]   a range-opening date is not the correction date (git -> commit date, inline -> range end)"
  else
    echo "  [FAIL] range dating: git got '$gdt', inline got '$idt', expected 2026-07-05 for both"
    rc=1
  fi

  # (13) a markdown source that cannot run fails the sweep; it does not publish git rows alone.
  local shim src
  # Q-963 (batch 48; Codex Q835 A13#13): `mktemp && { test }` had no failure arm, so a case that could
  # not be set up did not run and did not fail.
  shim=$(mktemp -d) || { echo "  [FAIL] case (13) could not make its shim directory, so it did NOT run"; rc=1; }
  [ -n "${shim:-}" ] && [ -d "$shim" ] && {
    printf '#!/bin/sh\n[ "$1" = grep ] && { echo "shim: git grep refused" >&2; exit 2; }\nexec %s "$@"\n' \
      "$(command -v git)" > "$shim/git"; chmod +x "$shim/git"
    PATH="$shim:$PATH" sweep >/dev/null 2>&1; src=$?
    rm -rf "$shim"
    if [ "$src" -ne 0 ]; then
      echo "  [ok]   a failing git grep fails the sweep (rc $src)"
    else
      echo "  [FAIL] a failing git grep still returned rc 0 from sweep"
      rc=1
    fi
  }

  # (15) 2026-09-26: REDACTED FIGURES, on a synthetic registry, so this test restates no real figure.
  #      A registered dollar figure is replaced in the text column. Every occurrence is followed by
  #      a comma or a full stop, which the token pattern swallows, so this also proves the trailing-
  #      punctuation strip: without it no token hashes to the registered digest. The id is the one
  #      the unredacted text gets. An UNREGISTERED dollar figure on the same line was printed unchanged
  #      until 2026-09-29; since CX-230 it takes the general marker instead (anchor 19 holds that rule).
  local rreg rin rl rrow rtxt rid0 rid1
  rreg=$(mktemp) && rin=$(mktemp) && rl=$(mktemp) && {
    printf '# synthetic\n%s\tsynthetic test figure\n' \
      "$(printf '%s' '$900-9,900' | sha256sum | cut -c1-64)" > "$rreg"
    printf 'git\tdeadbeef\t2026-01-01\t%s\n' \
      "Withdraw the band \$900-9,900, and its centre \$900-9,900. Keep the \$7.25 figure; band \$900-9,900, gone." > "$rin"
    CORRECTIONS_REDACT_REGISTRY="$rreg" redact_list "$rin" > "$rl"
    rrow=$(REDACT_FILE="$rl" classify < "$rin" | tail -n +2)
    rtxt=$(printf '%s' "$rrow" | cut -f8); rid1=$(printf '%s' "$rrow" | cut -f1)
    rid0=$(classify < "$rin" | tail -n +2 | cut -f1)
    if [ "$(grep -c . "$rl")" -eq 1 ] && [ "${rtxt#*900-9}" = "$rtxt" ] \
       && [ "$(grep -o -F "$REDACT_MARK" <<< "$rtxt" | grep -c .)" -eq 3 ] \
       && [ "${rtxt#*\$7.25}" = "$rtxt" ] && [ "$(grep -o -F "$COST_MARK" <<< "$rtxt" | grep -c .)" -eq 1 ] \
       && [ -n "$rid0" ] && [ "$rid0" = "$rid1" ]; then
      echo "  [ok]   a registered figure is redacted (3 of 3, each punctuation-trailed), id unchanged ($rid1), unregistered \$ takes the general marker"
    else
      echo "  [FAIL] redaction: list=$(grep -c . "$rl") id $rid0 -> $rid1 text: $rtxt"
      rc=1
    fi
    rm -f "$rreg" "$rin" "$rl"
  } || { echo "  [FAIL] case 15: mktemp failed, so the case did not run (FV2-G3a, Codex F05-006#1)"; rc=1; }

  # (16) the REAL registry on REAL bytes, through sweep() itself, so the wiring is tested and not a
  #      copy of it. Precondition: the real git source carries a registered figure (else this leg
  #      proves nothing). Verdict: none survives in sweep's output -- re-running redact_list on the
  #      rows it would publish finds nothing. The known carrier is commit 4059fd5d's message, which
  #      quoted TR-11 v1.9's withdrawn band (published row GIT-2eebef43 until 2026-09-26).
  local gsrc glist gout gleft
  gsrc=$(mktemp) && glist=$(mktemp) && gout=$(mktemp) && {
    src_git > "$gsrc"
    redact_list "$gsrc" > "$glist"
    sweep > "$gout" 2>/dev/null
    gleft=$(redact_list "$gout" | grep -c .)
    # 2026-09-28: no longer also requires a marker in the output. The known carrier's figure sits in
    # its commit BODY, which a commit row no longer publishes (src_git); anchor 15 holds the
    # replacement itself, and anchor 18 below that every commit row is exactly its subject.
    if [ "$(grep -c . "$glist")" -gt 0 ] && [ "${gleft:-1}" -eq 0 ]; then
      echo "  [ok]   real registry, real git log: $(grep -c . "$glist") registered token(s) found, 0 survive the sweep"
    else
      echo "  [FAIL] real registry, real git log: found=$(grep -c . "$glist") surviving=$gleft"
      rc=1
    fi
    rm -f "$gsrc" "$glist" "$gout"
  } || { echo "  [FAIL] case 16: mktemp failed, so the case did not run (FV2-G3a, Codex F05-006#1)"; rc=1; }

  # (17) a registry that cannot be read fails the sweep; it does not publish unredacted rows.
  local nrc
  CORRECTIONS_REDACT_REGISTRY=/nonexistent/REDACTED_FIGURES.tsv sweep >/dev/null 2>&1; nrc=$?
  if [ "$nrc" -ne 0 ]; then
    echo "  [ok]   an unreadable redaction registry fails the sweep (rc $nrc)"
  else
    echo "  [FAIL] an unreadable redaction registry still returned rc 0 from sweep"
    rc=1
  fi

  # (18) a commit row publishes its SUBJECT, on the real git log through sweep(). Precondition: at
  #      least 50 commit rows, and at least one of them has a non-empty body (else "text = subject"
  #      and "text = message" cannot be told apart). Verdict: every commit row's text equals its
  #      commit's subject, normalised as classify() normalises it; rows carrying either redaction
  #      marker are skipped (anchors 15, 19 and 21 cover the replacements; the cost-detail marker
  #      since the 2026-11-15 Fable review, Q8).
  local sout smap nrow nbody nbad
  sout=$(mktemp) && smap=$(mktemp) && {
    sweep > "$sout" 2>/dev/null
    git log --format='%x01%H%x1f%s%x1f%b' | tr -d '\r' | tr '\t' ' ' | tr '\n' ' ' | tr '\001' '\n' | tr '\037' '\t' \
      | awk -F'\t' 'NF >= 2 { b = $3; gsub(/[[:space:]]/, "", b); print substr($1, 1, 8) "\t" (b != "") "\t" $2 }' > "$smap"
    read -r nrow nbody nbad < <(awk -F'\t' -v MAXTEXT=400 -v RM="$REDACT_MARK" -v CM="$COST_MARK" -v LM="$CLOUD_MARK" -v DM="$COSTD_MARK" '
      FILENAME == ARGV[1] { hb[$1] = $2; s = $3; if (length(s) > MAXTEXT) s = substr(s, 1, MAXTEXT) "  [...truncated]"
                            gsub(/[[:space:]]+/, " ", s); sub(/^ /, "", s); sj[$1] = s; next }
      FNR > 1 && $5 == "git" { n++; if (hb[$6]) nb++; if (index($8, RM) == 0 && index($8, CM) == 0 && index($8, LM) == 0 && index($8, DM) == 0 && $8 != sj[$6]) bad++ }
      END { print n + 0, nb + 0, bad + 0 }' "$smap" "$sout")
    if [ "${nrow:-0}" -ge 50 ] && [ "${nbody:-0}" -gt 0 ] && [ "${nbad:-1}" -eq 0 ]; then
      echo "  [ok]   every commit row publishes its subject: $nrow rows ($nbody with a body), 0 differ"
    else
      echo "  [FAIL] commit rows vs subjects: rows=$nrow with-body=$nbody differ=$nbad"
      rc=1
    fi
    rm -f "$sout" "$smap"
  } || { echo "  [FAIL] case 18: mktemp failed, so the case did not run (FV2-G3a, Codex F05-006#1)"; rc=1; }

  # (19) CX-230 (2026-09-29): EVERY dollar figure in the published text column takes COST_MARK, on a
  #      synthetic git row (so this test restates no real figure) whose SUBJECT carries five money
  #      shapes -- a backslash-escaped figure, a bare zero in brackets, a K figure, an en-dash range and
  #      a per-hour price -- plus two awk fields quoted in backticks. Precondition: the unredacted
  #      subject carries all seven tokens (else the verdict is vacuous). Verdict: the text column holds
  #      exactly five COST_MARKs, both awk fields survive and nothing else looks like money. The id is
  #      computed from the UNREDACTED message: two rows whose messages differ only in a dollar figure
  #      publish the same text and still get different ids.
  local ms mrow mtxt mtxt2 mid mid2 mpre D='$'   # the figures are assembled, so this source states none
  ms="HISTORY: corrected a ~\\${D}91 idle entry; awk \`${D}3\` and \`${D}8 ~ /x/\`, (≈ ${D}0), ${D}4.2K, ${D}31–${D}62, ${D}6/h."
  mpre=$(grep -o -E "$MONEY_RE" <<< "$ms" | grep -c .)
  mrow=$(printf 'git\tdeadbeef\t2026-01-01\tCorrected the %s12 band.\t%s\n' "$D" "$ms" | classify | tail -n +2)
  mtxt=$(printf '%s' "$mrow" | cut -f8); mid=$(printf '%s' "$mrow" | cut -f1)
  mrow=$(printf 'git\tdeadbeef\t2026-01-01\tCorrected the %s13 band.\t%s\n' "$D" "$ms" | classify | tail -n +2)
  mtxt2=$(printf '%s' "$mrow" | cut -f8); mid2=$(printf '%s' "$mrow" | cut -f1)
  if [ "$mpre" -eq 7 ] && [ "$(grep -o -F "$COST_MARK" <<< "$mtxt" | grep -c .)" -eq 5 ] \
     && [ "${mtxt#*"\`${D}3\`"}" != "$mtxt" ] && [ "${mtxt#*"\`${D}8 ~"}" != "$mtxt" ] \
     && [ "$(grep -o -E "$MONEY_RE" <<< "$mtxt" | grep -c .)" -eq 2 ] \
     && [ "$mtxt" = "$mtxt2" ] && [ -n "$mid" ] && [ -n "$mid2" ] && [ "$mid" != "$mid2" ]; then
    echo "  [ok]   every unregistered dollar figure takes the general marker (5 of 5), awk fields kept (2), id from the unredacted text"
  else
    echo "  [FAIL] general redaction: precondition tokens=$mpre (want 7) text: $mtxt ids $mid/$mid2"
    rc=1
  fi

  # (20) Q-985 (batch 42; Codex gpt-6-astra, Q964-D08#5): a code span is a CommonMark span, not a
  #      backtick parity. Synthetic subject: a prose amount between two ESCAPED backticks, an awk
  #      field in a real span, one in a double-backtick span, and an amount after an opener that
  #      never closes. Precondition: four money tokens and two escaped backticks in the unredacted
  #      subject. Verdict: exactly two COST_MARKs, both fields kept verbatim, neither amount left.
  #      Red on the parity rule: it counted the escaped backtick and published the prose amount.
  local qs qrow qtxt qpre
  qs="HISTORY: \\\`lit; price ${D}91 today; \\\`lit, field \`${D}8\`, double \`\`${D}7\`\`, open \`${D}6 end."
  qpre=$(grep -o -E "$MONEY_RE" <<< "$qs" | grep -c .)
  qrow=$(printf 'git\tfeedface\t2026-01-01\t%s\t%s\n' "Corrected the band." "$qs" | classify | tail -n +2)
  qtxt=$(printf '%s' "$qrow" | cut -f8)
  if [ "$qpre" -eq 4 ] && [ "$(grep -o -F '\`' <<< "$qs" | grep -c .)" -eq 2 ] \
     && [ "$(grep -o -F "$COST_MARK" <<< "$qtxt" | grep -c .)" -eq 2 ] \
     && [ "${qtxt#*"\`${D}8\`"}" != "$qtxt" ] && [ "${qtxt#*"\`\`${D}7\`\`"}" != "$qtxt" ] \
     && [ "${qtxt#*"${D}91"}" = "$qtxt" ] && [ "${qtxt#*"${D}6 "}" = "$qtxt" ]; then
    echo "  [ok]   escaped backticks open no code span: the prose amount and the unclosed one are redacted, both fields kept"
  else
    echo "  [FAIL] code-span rule (Q-985): precondition tokens=$qpre (want 4) text: $qtxt"
    rc=1
  fi

  # (21) Q-1140 (2026-11-14): a commit row's published SUBJECT takes CLOUD_MARK for each machine size,
  #      region, family name or resource name in it (redcloud), on synthetic git rows, so this source
  #      states no real detail (each is assembled from two pieces or is not a real one). Row A's subject
  #      holds a full size, a region, a family, a resource name, a bare size (A has context: the shapes
  #      and the word VM) and the orchestrator host name; it also holds a review id of bare-size shape
  #      after a hyphen, which must stay. Row B is A with its message's size changed. Row C has a bare
  #      size and no cloud context, so it must stay. Precondition: A's subject holds every shape (else
  #      the verdict is vacuous). Verdict: exactly seven markers in A, the review id kept, " orchestrator"
  #      kept after its marker, no shape left; A and B publish the same text under different ids (the id
  #      is the unredacted text); C is unchanged.
  #      Fable review 2026-11-15: A also holds a bare size glued to a word (nodes_<size>, which must stay:
  #      the whole-token check, mutant I4) and the purchase type on-demand (Q8: the cost-detail marker,
  #      once); row D sizes an analyze VM with two bare sizes and no other context word (F4: two markers).
  local cs crow ctxt ctxt2 cid cid2 cpre cc ccout P='F' Q='rg'
  cs="docs: update the ${P}64 VM, M8qq_v9, northasia7, the ${P}alsv9 family, ${Q}-zz and zz-vnet; claude orchestrator; review C-${P}16 closed; nodes_${P}32 kept; the spot-vs-on-demand mistake"
  cpre=$(grep -o -E "$CLOUD_RE" <<< "$cs" | grep -c .)
  crow=$(printf 'git\tdeadbeef\t2026-01-01\tCorrected the M8qq_v9 note.\t%s\n' "$cs" | classify | tail -n +2)
  ctxt=$(printf '%s' "$crow" | cut -f8); cid=$(printf '%s' "$crow" | cut -f1)
  crow=$(printf 'git\tdeadbeef\t2026-01-01\tCorrected the M8qr_v9 note.\t%s\n' "$cs" | classify | tail -n +2)
  ctxt2=$(printf '%s' "$crow" | cut -f8); cid2=$(printf '%s' "$crow" | cut -f1)
  cc="docs: corrected the ${P}16 feature table"
  ccout=$(printf 'git\tfeedface\t2026-01-01\t%s\t%s\n' "$cc" "$cc" | classify | tail -n +2 | cut -f8)
  local cd cdout
  cd="docs: rule 8 corrected, ${P}64 to ${P}32 for analyze"
  cdout=$(printf 'git\tfacade00\t2026-01-01\t%s\t%s\n' "$cd" "$cd" | classify | tail -n +2 | cut -f8)
  if [ "$cpre" -eq 5 ] && [ "$(grep -o -F "$CLOUD_MARK" <<< "$ctxt" | grep -c .)" -eq 7 ] \
     && [ "${ctxt#*"C-${P}16 closed"}" != "$ctxt" ] && [ "${ctxt#*"$CLOUD_MARK orchestrator"}" != "$ctxt" ] \
     && [ "$(grep -o -E "$CLOUD_RE" <<< "$ctxt" | grep -c .)" -eq 0 ] && [ "${ctxt#*claude}" = "$ctxt" ] \
     && [ "$ctxt" = "$ctxt2" ] && [ -n "$cid" ] && [ -n "$cid2" ] && [ "$cid" != "$cid2" ] && [ "$ccout" = "$cc" ] \
     && [ "${ctxt#*"nodes_${P}32 kept"}" != "$ctxt" ] && [ "${ctxt#*on-demand}" = "$ctxt" ] \
     && [ "$(grep -o -F "$COSTD_MARK" <<< "$ctxt" | grep -c .)" -eq 1 ] \
     && [ "$(grep -o -F "$CLOUD_MARK" <<< "$cdout" | grep -c .)" -eq 2 ]; then
    echo "  [ok]   a commit subject's cloud details take the cloud marker (7 of 7), a review id and a context-free size are kept, id from the unredacted text"
  else
    echo "  [FAIL] cloud redaction (Q-1140): precondition shapes=$cpre (want 5) text: $ctxt | context-free: $ccout | analyze: $cdout | ids $cid/$cid2"
    rc=1
  fi

  # (22) Q-1156 (U4a-6, Codex gpt-6-astra Q835 U4a): three forms GATE 10 already reads as cloud detail take the
  #      marker in a commit subject too: a tier name with no space or underscore, a region written with a space
  #      (a made-up one here), and the plural resource name. Assembled from pieces, as in (21). Verdict: three
  #      markers, none of the three forms left.
  local ce ceout T1=Standard T2=SSD R1=North R2=Asia V1=solver
  ce="docs: corrected the ${T1}${T2} tier note; ${R1} ${R2} 7 moved; ${V1}-vms renamed"
  ceout=$(printf 'git\tbadc0ffe\t2026-01-01\t%s\t%s\n' "$ce" "$ce" | classify | tail -n +2 | cut -f8)
  if [ "$(grep -o -F "$CLOUD_MARK" <<< "$ceout" | grep -c .)" -eq 3 ] && [ "${ceout#*"${T1}${T2}"}" = "$ceout" ] \
     && [ "${ceout#*"${R1} ${R2}"}" = "$ceout" ] && [ "${ceout#*"${V1}-vms"}" = "$ceout" ]; then
    echo "  [ok]   a run-together tier name, a spaced region and a plural resource name take the cloud marker (3 of 3)"
  else
    echo "  [FAIL] cloud redaction (Q-1156 U4a-6): want 3 markers, got: $ceout"
    rc=1
  fi
  # (23) Q-1156 (U4a-7): a closed nested link with a DATED label inside the marker does not hide the marker's
  #      own date; the innermost opener still open at the token is the binding one.
  dout=$(printf 'inline\tX.md\t1\t%s\n' \
    'Earlier note 2026-01-01. [CORRECTED 2026-09-02: the bound in [Audit 2026-08-01](a.md) is retracted.]' \
    | classify | tail -n +2 | cut -f2)
  if [ "$dout" = "2026-09-02" ]; then
    echo "  [ok]   date bound to the enclosing marker (2026-09-02) past a closed, dated nested link"
  else
    echo "  [FAIL] nested dated link: got '$dout', expected 2026-09-02"
    rc=1
  fi

  # (24) Q-1156 (N5): a `]` inside the nested link's destination, and an escaped `\]` in the marker text, close
  #      nothing of the marker; both rows keep the marker's date.
  local d24a d24b
  d24a=$(printf 'inline\tX.md\t1\t%s\n' \
    'Earlier note 2026-01-01. [CORRECTED 2026-09-02: the bound in [Audit 2026-08-01](a]b.md) is retracted.]' \
    | classify | tail -n +2 | cut -f2)
  d24b=$(printf 'inline\tX.md\t1\t%s\n' \
    'Earlier note 2026-01-01. [CORRECTED 2026-09-02: the set \] in [Audit 2026-08-01](a.md) is retracted.]' \
    | classify | tail -n +2 | cut -f2)
  if [ "$d24a" = "2026-09-02" ] && [ "$d24b" = "2026-09-02" ]; then
    echo "  [ok]   date bound to the marker past a ] in a link destination and an escaped \\] (2026-09-02, twice)"
  else
    echo "  [FAIL] bracket in a destination / escaped bracket: got '$d24a' and '$d24b', expected 2026-09-02 twice"
    rc=1
  fi
  # (25) Q-1156 round 3 (R3): ( ) ] inside a quoted link title or an <...> destination are text, so the marker
  #      stays open past them (two rows keep 2026-09-02); and a "(" inside a title does not run the skip past
  #      the marker's own "]", so text after a closed marker keeps the line's first date (2026-01-01).
  local d25a d25b d25c
  d25a=$(printf 'inline\tX.md\t1\t%s\n' \
    'Earlier note 2026-01-01. [CORRECTED 2026-09-02: the bound in [Audit 2026-08-01](a.md "a)b]c") is retracted.]' \
    | classify | tail -n +2 | cut -f2)
  d25b=$(printf 'inline\tX.md\t1\t%s\n' \
    'Earlier note 2026-01-01. [CORRECTED 2026-09-02: the bound in [Audit 2026-08-01](<a)b]c.md>) is retracted.]' \
    | classify | tail -n +2 | cut -f2)
  d25c=$(printf 'inline\tX.md\t1\t%s\n' \
    'Earlier note 2026-01-01. [CORRECTED 2026-09-02: see [Audit 2026-08-01](a.md "a(b") is mentioned.] Outside this marker the claim is retracted.' \
    | classify | tail -n +2 | cut -f2)
  if [ "$d25a" = "2026-09-02" ] && [ "$d25b" = "2026-09-02" ] && [ "$d25c" = "2026-01-01" ]; then
    echo "  [ok]   a link title or <destination> holding ( ) ] neither closes the marker nor runs past it (09-02, 09-02, 01-01)"
  else
    echo "  [FAIL] link title / angle destination: got '$d25a', '$d25b' and '$d25c', expected 2026-09-02, 2026-09-02, 2026-01-01"
    rc=1
  fi

  # (26) Q-1200 (CX-37K-P): a pin of current behaviour. TR-12 Open Problems row 5's shape: a dated note placed at the
  #      front, a `(retitled DATE` note, a run date, an undated `is withdrawn`, and a later date. No date is bound to
  #      the marker, so the row takes the line's FIRST date (2026-12-02). Mutants it catches: the oldest date
  #      (2026-09-22), the last date (2026-10-05), skipping dates inside other dated notes (2026-09-22), and the
  #      nearest date before the token (2026-09-22).
  local r26
  r26=$(printf 'inline\tX.md\t1\t%s\n' '[heading qualified 2026-12-02, v1.48: x] 5. Title (retitled 2026-09-24: old); the run of 2026-09-22 is withdrawn; see the 2026-10-05 note.' \
    | classify | tail -n +2 | cut -f2-4)
  if [ "$r26" = "$(printf '2026-12-02\tC1\twithdrawn')" ]; then
    echo "  [ok]   an unbound marker takes the line's first date (2026-12-02), not the oldest, last or nearest one"
  else
    echo "  [FAIL] first-date rule (Q-1200): got '$r26', expected 2026-12-02 C1 withdrawn"
    rc=1
  fi

  rm -f "$tmp"
  echo
  [ "$rc" -eq 0 ] && echo "CORRECTIONS INVENTORY SELF-TEST: PASS" \
                  || echo "CORRECTIONS INVENTORY SELF-TEST: FAIL"
  return "$rc"
}

# ---------------------------------------------------------------------------
# check — see --check under USAGE (Q-994). One verdict line on stdout; everything else on stderr.
CHECK_TMP=""
check_verdict() {   # $1 = MATCH|STALE|ERROR, $2 = reason (stderr), exit 0/1/2
  [ -n "$CHECK_TMP" ] && rm -rf -- "$CHECK_TMP"
  [ -n "${2:-}" ] && echo "  [check] $2" >&2
  echo "CORRECTIONS_INVENTORY_CHECK=$1"
  case "$1" in MATCH) exit 0 ;; STALE) exit 1 ;; *) exit 2 ;; esac
}
check() {
  local full self n bad drc
  [ "$(git rev-parse --is-shallow-repository 2>/dev/null)" = false ] \
    || check_verdict ERROR "shallow-repository: git log would see a truncated history, so a missing row could not be told from a cut one"
  full=$(git rev-parse --verify -q 'HEAD^{commit}') || check_verdict ERROR "no HEAD commit"
  git cat-file -e "HEAD:$OUT" 2>/dev/null || check_verdict ERROR "HEAD has no $OUT"
  git diff --quiet HEAD -- '*.md' "$OUT" "$REDACT_REG"; drc=$?
  [ "$drc" -eq 0 ] || check_verdict ERROR "the working tree's inputs (*.md, $OUT, $REDACT_REG) differ from HEAD (git diff rc=$drc); the sweep reads the working tree, so commit or stash first"
  CHECK_TMP=$(mktemp -d) || check_verdict ERROR "mktemp-failed"
  trap '[ -n "$CHECK_TMP" ] && rm -rf -- "$CHECK_TMP"' EXIT
  trap '[ -n "$CHECK_TMP" ] && rm -rf -- "$CHECK_TMP"; exit 130' INT
  trap '[ -n "$CHECK_TMP" ] && rm -rf -- "$CHECK_TMP"; exit 143' TERM
  git show "HEAD:$OUT" > "$CHECK_TMP/committed" || check_verdict ERROR "git show HEAD:$OUT failed"
  sweep > "$CHECK_TMP/rebuilt" || check_verdict ERROR "sweep failed rc=$? (its own ERROR line is above)"
  n=$(awk 'NR>1' "$CHECK_TMP/rebuilt" | grep -c .)
  [ "${n:-0}" -ge 50 ] || check_verdict ERROR "population-collapsed rows=${n:-0} (floor 50)"
  bad=$(awk -F'\t' -v W="$GIT_SHA_W" 'NR>1 && $5=="git" && length($6)!=W {c++} END {print c+0}' "$CHECK_TMP/rebuilt")
  [ "$bad" = 0 ] || check_verdict ERROR "$bad git row(s) with a document cell that is not $GIT_SHA_W characters; the self-row filter would miss"
  self=${full:0:$GIT_SHA_W}
  # Q-1142 (2026-11-15): the comparison is a STRING one ($6"" == h""). awk compares two values that both
  # look like numbers as numbers, so a digits-e-digits sha8 such as 9754e750 read as infinity and matched
  # every other row that also overflows (50e46319 among them): the filter dropped those rows too and --check said STALE
  # on a correct file. Concatenating "" makes both sides strings.
  awk -F'\t' -v h="$self" 'NR==1 || !($5=="git" && $6""==h"")' "$CHECK_TMP/rebuilt" > "$CHECK_TMP/expected" || check_verdict ERROR "the self-row filter (awk) failed, so the expected inventory is unknown (F05-006#1)"
  if cmp -s "$CHECK_TMP/committed" "$CHECK_TMP/expected"; then
    check_verdict MATCH "HEAD ${full:0:12}: committed inventory = rebuilt from this history minus HEAD's own row ($(grep -c . "$CHECK_TMP/expected") lines)"
  fi
  { echo "  [check] HEAD ${full:0:12}: committed (<) vs rebuilt minus HEAD's own row (>), first rows:"
    diff "$CHECK_TMP/committed" "$CHECK_TMP/expected" | grep -E '^[<>]' | head -10 | cut -c1-200 | sed 's/^/    /'
    echo "  [check] regenerate with scripts/corrections_inventory.sh ON THE REAL PARENT COMMIT, then commit"; } >&2
  check_verdict STALE
}

# Q-1338 (2026-12-23): no locale in which awk counts characters was found (see Q-1338 PIN near the
# top). Refuse in every mode: --check with its own verdict line, the others with the one-line ERROR.
if [ -z "$CI_LOCALE" ]; then
  CI_NOLOC="no-utf8-locale: awk counts bytes, not characters, under each of C.UTF-8, C.utf8, en_US.UTF-8 and en_US.utf8 (the locale is not installed, or this awk has no multibyte support), so row ids would differ from the published ones"
  [ "${1:-}" = "--check" ] && check_verdict ERROR "$CI_NOLOC"
  echo "CORRECTIONS_INVENTORY=ERROR $CI_NOLOC" >&2
  exit 2
fi

case "${1:-}" in
  --selftest) selftest; exit $? ;;
  --check)    check; exit $? ;;
  --stdout)   sweep; exit $? ;;
  --summary)
    sweep | awk -F'\t' 'NR>1 { c[$3]++; s[$5]++; n++ }
      END { printf "candidates: %d\n", n
            for (k in c) printf "  class %s  %6d\n", k, c[k] | "sort"
            close("sort")
            for (k in s) printf "  source %-10s %6d\n", k, s[k] | "sort" }'
    exit $? ;;
  "") ;;
  *)  echo "usage: $0 [--stdout|--summary|--selftest|--check]"; exit 2 ;;
esac

# Q-963 (batch 48; Codex Q835 A13#15): the staging file is UNIQUE per run (mktemp beside $OUT, so the
# final mv stays a same-directory rename). A fixed "$OUT.new" let two concurrent runs write one file,
# and the mv published whichever bytes were there. A run still publishes a complete file of its own.
NEW=$(mktemp "$OUT.new.XXXXXX") || { echo "CORRECTIONS_INVENTORY=ERROR cannot create a staging file beside $OUT"; exit 2; }
trap 'rm -f "$NEW"' EXIT
sweep > "$NEW"; SRC=$?
if [ "$SRC" -ne 0 ]; then
  rm -f "$NEW"
  # a failed source already said why (stderr); an id collision (classify rc 3) printed COLLISION rows
  echo "CORRECTIONS_INVENTORY=ERROR sweep-failed rc=$SRC$([ "$SRC" -eq 3 ] && echo ' id-collision') — $OUT NOT overwritten"
  exit 2
fi
# 🔴 POPULATION FLOOR (2026-09-05 fail-open class sweep). `src_markdown` runs `git grep … 2>/dev/null`
# and `src_git` runs `git log … 2>/dev/null`; when either cannot run, the sweep is EMPTY and this
# script used to print "wrote 0 candidates", overwrite the published inventory with a header-only
# file, and exit 0. An inventory of a corpus that has carried hundreds of correction sites since
# 2026-07 is never legitimately empty: refuse to overwrite, and say why.
NROWS=$(awk 'NR>1' "$NEW" | grep -c .)
if [ "${NROWS:-0}" -lt 50 ]; then
  echo "CORRECTIONS_INVENTORY=ERROR population-collapsed rows=$NROWS (floor 50) — $OUT NOT overwritten"
  echo "  git grep / git log produced (almost) nothing; this is an unreadable corpus, not a clean one."
  rm -f "$NEW"; exit 2
fi
# Q-963 (batch 48; Codex Q835 A13#14): the publish is CHECKED; an unchecked mv printed "wrote N" and "->"
# below and exited 0 with the old inventory still in place.
chmod 0644 "$NEW" && mv -f "$NEW" "$OUT" || { echo "CORRECTIONS_INVENTORY=ERROR could not publish $NEW as $OUT — $OUT NOT updated"; exit 2; }
awk -F'\t' 'NR>1 { c[$3]++; n++ } END {
  printf "wrote %d candidates\n", n
  for (k in c) printf "  %s %6d\n", k, c[k] | "sort" }' "$OUT"
echo "-> $OUT"
