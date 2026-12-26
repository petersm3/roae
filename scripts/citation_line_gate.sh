#!/usr/bin/env bash
# citation_line_gate.sh — a `solve.c:NNNNN` citation must LAND on a line that contains the
# flag or symbol the citing sentence names.
#
# WHY. documentation/SOLVE_C_CLI.md carries ~100 hand-maintained `solve.c:NNNNN` line
# citations into a 44,000-line file under continuous edit. A line citation is the one kind of
# cross-reference that goes wrong SILENTLY: nothing in the document changes when solve.c is
# restructured, so a citation that pointed at the right function keeps rendering, keeps looking
# authoritative, and now points at an unrelated statement. MEASURED 2026-09-07 while this gate
# was being written: every one of the 38 citations in the `--kc-*` subcommand tables had drifted,
# with NON-UNIFORM offsets (+3229, +3655, +4749) — i.e. accumulated over several separate
# restructurings, so no single bulk shift could have repaired them and no reviewer reading one
# citation could have inferred the state of the others. They have since been repaired; this gate
# is the reason the repair does not have to happen a fourth time by hand.
#
# WHAT IS CHECKED. For every `solve.c:N` or `solve.c:N-M` in the document, the citing doc LINE is
# mined for DISTINCTIVE identifiers — `--flags`, `SOLVE_*` environment names, and backticked
# C identifiers of length >= 5 containing an underscore or fully upper-case. Generic English and
# bare C keywords are excluded by construction (they carry no underscore and are not flags), and
# so are wildcard stems ending in `_` (`SOLVE_*` rendered as `SOLVE_`). A candidate that does not
# occur ANYWHERE in solve.c is dropped, because it is prose, not a symbol. What remains is the set
# of things the sentence CLAIMS is at that line. The citation LANDS if at least one of them occurs
# within the cited span; it is STALE otherwise. A citation whose line yields no candidate is
# counted and reported as UNCHECKABLE, never as agreement.
#
# HEADING FALLBACK, and why it is most of the gate. The single commonest citation shape in this
# document names its subject in the section heading, not in the sentence: "Dispatched as a
# subcommand at `solve.c:<N>`; takes **none**." under a `### --kc-...` heading. Mining the
# citing line alone leaves those UNCHECKABLE, which is precisely the population that had drifted
# — a gate blind to its own defect class. So when the line yields no candidate, the nearest
# PRECEDING markdown heading is mined instead. MEASURED 2026-09-07: checkable citations go from
# 38/101 to 95/101, uncheckable from 63 to 6, and every one of the repaired `--kc-*` citations
# LANDS, which is the independent confirmation that the fallback resolves to the right symbol.
#
# NO LINE NUMBER IS HARDCODED — both files are read from disk on every run, which is required:
# solve.c is edited continuously, so any pinned line would be wrong within the day. That also
# means a solve.c edit ALONE can turn this gate red, and that is the intended direction: the
# citation really did go stale, and the person moving the code is the person who can fix it.
#
# WHAT IS PINNED (a RATCHET, not a pass mark). Measured on this tree 2026-09-07: 101 citations,
# 95 checkable, 57 STALE. Shipping a hard FAIL at 25 sites would put a red gate in front of every
# push on day one, and the next morning nobody would read it — the Q-199 defect this repo has
# already adopted as policy (see doc_gates.sh, GATE 2 usage-grammar leg). So the 25 are pinned in
# TWO independent ways and BOTH must hold:
#   (1) COUNT budget      — the number of stale citations may never RISE.
#   (2) KEY allow-list    — the SYMBOL of every stale citation must already be known-open.
# (2) exists because (1) alone has the fix-one/break-one hole: repair one citation, introduce
# another, and the count is unchanged. The key is the lexicographically first distinctive
# candidate on the citing line, which is a property of the two files' CONTENT and is therefore
# stable under the line drift in either file that (1) is measuring.
# The budget may only ever be LOWERED. A count that RISES is a FAIL; a count that FALLS is
# ANNOUNCED, loudly, so the pin tightens in the same change — a budget resting on repaired defects
# is headroom for new ones. (A fall is announced rather than failed because solve.c is under
# continuous edit by other lanes: an unrelated edit can make a stale citation land again by
# coincidence, and that must not block their push.)
#
# KNOWN-OPEN, not acceptable: the keys in KNOWN_KEYS below are real stale citations in
# documentation/SOLVE_C_CLI.md. They are pinned rather than bulk-patched because repairing a
# citation requires deciding WHICH of several candidate sites the sentence meant — an editorial
# call per site, and documentation/ is held by another lane.
#
# Verdict: prints exactly one CITATION_LINE_GATE=<PASS|FAIL|ERROR> line. Consume with grep -qx.
# ERROR is distinct from FAIL on purpose: it means the gate MEASURED NOTHING (no citations found,
# or a file unreadable). A gate that measured nothing must never read as agreement.
#
# Self-test: `scripts/citation_line_gate.sh --selftest` runs the red-test in both directions on
# synthetic files (see the leg list in that block). CITGATE_DOC / CITGATE_SRC override the pair
# under test; they exist FOR that self-test.
set -uo pipefail
cd "$(dirname "$0")/.." || { echo "CITATION_LINE_GATE=ERROR"; exit 40; }

DOC="${CITGATE_DOC:-documentation/SOLVE_C_CLI.md}"
SRC="${CITGATE_SRC:-solve.c}"
# THE RATCHET. Lower only, and only in the same change that repairs a citation.
# 🔴 PIN MOVED 57 -> 0 in the same pass that drained it (2026-09-07). A pin left at 57 after the
# work is done is a gate that has stopped gating: it would have tolerated 57 NEW stale citations.
# Measured after the drain: 99 citations, 97 checkable, 0 stale, 2 structurally uncheckable (their
# sentences name only `#include <zlib.h>` and a gcc command line, neither of which yields a
# distinctive identifier). Standing risk, stated rather than discovered later: at 0 this goes RED
# the moment another lane shifts solve.c under those 97 citations -- which happened TWICE today,
# once by a uniform +43. That is the intended direction, but it hard-blocks the pushing lane, so
# the number is a deliberate choice and not an accident of when the drain finished.
BUDGET="${CITGATE_BUDGET:-0}"
# Q-572 content rule (BLOCKING since batch 32; see JUDGE_B_WEAK): its reviewed allowlist is
# CONTENT_PINS, below the --all-targets pin table.
KNOWN_KEYS="${CITGATE_KEYS:-}"

_run() {
  DOC="$1" SRC="$2" BUDGET="$3" KEYS="$4" python3 - <<'PYEOF'
import os, re, sys
doc_p, src_p = os.environ["DOC"], os.environ["SRC"]
budget = int(os.environ["BUDGET"])
known = {k for k in os.environ["KEYS"].split(",") if k}
try:
    src = open(src_p, encoding="utf-8", errors="replace").read().split("\n")
    doc = open(doc_p, encoding="utf-8", errors="replace").read().split("\n")
except OSError as e:
    print("ERROR unreadable: %s" % e); sys.exit(0)

def candidates(line):
    """Distinctive identifiers the citing sentence names. Prose and bare C keywords carry no
    underscore and are not flags, so they never survive; wildcard stems (`SOLVE_`) are dropped."""
    out = set()
    for m in re.finditer(r'`([^`\n]{1,80})`', line):
        for w in re.findall(r'--[a-z0-9][a-z0-9-]{2,}|[A-Za-z_][A-Za-z0-9_]*', m.group(1)):
            if w.startswith("--") or (len(w) >= 5 and ("_" in w or w.isupper())):
                out.add(w)
    out |= set(re.findall(r'\b(SOLVE_[A-Z0-9_]{2,})\b', line))
    out |= set(re.findall(r'(?<![\w-])(--[a-z0-9][a-z0-9-]{2,})', line))
    return {w for w in out if w != "solve" and not w.endswith("_")}

def has(text, c):
    """c occurs in text as a whole identifier / flag, not inside a longer name (F05-011#4)."""
    return re.search(r'(?<![A-Za-z0-9_-])' + re.escape(c) + r'(?![A-Za-z0-9_-])', text) is not None

total = checked = 0
stale = []
heading = ""
for li, line in enumerate(doc, 1):
    if line.startswith("#"):
        heading = line
    for m in re.finditer(r'solve\.c:(\d+)(?:\s*-\s*(\d+))?', line):
        total += 1
        a = int(m.group(1)); b = int(m.group(2) or a)
        lo, hi = min(a, b), max(a, b)
        # The citing sentence first; its section heading only when the sentence names nothing.
        cs = candidates(line) or candidates(heading)
        cs = {c for c in cs if any(has(l, c) for l in src)}
        if not cs:
            continue
        checked += 1
        # G5c (Codex, gpt-6-astra, F05-011#4/#9): the identifier WHOLE (good_anchor is not inside
        # good_anchor_backup), and a span that runs past the end of the file is stale, not a landing.
        if lo < 1 or hi > len(src) or not any(has(l, c) for l in src[lo - 1:hi] for c in cs):
            stale.append((li, m.group(0), sorted(cs)[0], sorted(cs)))

# A gate that measured nothing must ERROR, never PASS.
if total == 0:
    print("ERROR no solve.c:NNNNN citation found in %s" % doc_p); sys.exit(0)
if checked == 0:
    print("ERROR %d citation(s) found but NONE was checkable (no symbol named)" % total); sys.exit(0)

print("COUNT total=%d checked=%d stale=%d uncheckable=%d" % (total, checked, len(stale), total - checked))
seen = set()
for li, cite, key, cs in stale:
    seen.add(key)
    tag = "OPEN" if key in known else "NEW"
    print("%s %s:%d %s names %s" % (tag, doc_p, li, cite, ",".join(cs[:4])))
if len(stale) > budget:
    print("VERDICT FAIL stale count %d EXCEEDS pinned budget %d" % (len(stale), budget))
elif seen - known:
    print("VERDICT FAIL new stale citation key(s): %s" % ", ".join(sorted(seen - known)))
else:
    if len(stale) < budget:
        print("VERDICT-CONT REPIN: stale count %d is BELOW the pinned budget %d -- lower BUDGET in"
              % (len(stale), budget))
        print("VERDICT-CONT the same change, or the headroom becomes room for a new stale citation.")
    print("VERDICT PASS %d stale, all known-open, budget %d" % (len(stale), budget))
PYEOF
}

# ==================================================================================================
# --all-files MODE (Q-786, 2026-09-25). The mode above reads ONE document. MEASURED 2026-09-25: a
# single solve.c change (batch 8, +1,193 lines at 3 points) silently staled 56 `solve.c:N`
# citations in 21 OTHER tracked files, plus 4 in RETRACTED_PHRASES.tsv, none of which this gate
# read; they were found by hand and re-pinned by content (Opus UU). `--all-files` closes that
# population with two legs that fail for different reasons:
#
#   LEG A — SHIFT (content-free, change-scoped). Given a base ref (--base REF, else $CITGATE_BASE,
#     else HEAD), `git diff -U0 BASE -- solve.c` is turned into the old->new line map by hunk
#     arithmetic. Every citation in every tracked TEXT file (git grep --text; binary by content) whose citing line is
#     BYTE-IDENTICAL to a line of the same file at BASE — i.e. a citation this change did not
#     touch — and whose N (or either end of N-M) lies past a hunk, so that map(N) != N, is a FAIL,
#     printed as file:line with map(N). This needs no anchor at all, so it also covers the
#     citations leg B cannot check. Its population is only what the change moved; with the default
#     base on a clean committed tree it is vacuous by design, and says so. A citation whose N falls
#     INSIDE a rewritten hunk has no image; it is printed as [inhunk] for leg B to judge, not failed.
#
#   LEG B — ANCHOR (content, a ratchet). The single-document check above, generalised to every
#     tracked *.md / *.py / *.sh: anchors are mined from the citing line (backticked identifiers
#     and verbatim backticked code fragments, --flags, SOLVE_* names, bare snake_case identifiers,
#     "string literals"; markdown falls back to the nearest heading, as above) and filtered to those
#     that occur somewhere in solve.c. The citation LANDS if one occurs within [N-2, M+2]. The
#     +-2 slack admits "the call is on the next line" prose without admitting a shifted block.
#     Stale citations are pinned PER FILE, by key (the sorted-first anchor, stable under drift),
#     each with a reason, in ALL_PINS below. The pin is EXACT in both directions: a stale key not
#     pinned is a FAIL, and a pinned key that no longer goes stale is ALSO a FAIL ("tighten the
#     pin") — a pin resting on a repaired defect is headroom for a new one.
#
# SHARED EXCLUSIONS (by pattern, both legs). Paths (the three ledgers by their whole path): documentation/CORRECTIONS.md,
# documentation/HISTORY.md, documentation/CORRECTIONS_INVENTORY.tsv, reports/evidence/ — append-only
# or frozen records whose line numbers are true AT THE DATE THEY STATE. Lines: a Codex finding id
# (`Codex v2 solve.c:8073` names Codex's snapshot, not HEAD); a revision pin (`at <hex sha>`,
# `@<hex sha>`, `<sha>:solve.c`, `git show <sha>:solve.c`) -- judged PER CITATION within 40
# characters since Q-791, not per line, and since Q-1299 only inside the citation's own sentence or table
# cell and only with a commit id (HEAD, a branch name or a bare `@` pins nothing); a citation glued to
# `@<commit id>`; a dated
# revision row (a table row whose first cell is a date or a version, or a TSV row carrying a
# `Retracted|Added|Corrected YYYY-MM-DD` provenance note). Every exclusion is COUNTED and printed
# by class, so a pattern that starts swallowing live citations shows up as a moving number.
#
# Verdict: one CITATION_LINE_GATE=<PASS|FAIL|ERROR> line, as above. ERROR = measured nothing
# (no git work tree, an unresolvable explicit --base, or no checkable citation in leg B's scope).
#
# ==================================================================================================
# --all-files --all-targets (Q-791, 2026-09-25). Q-786 closed `solve.c:N` in every file; nothing
# read `<file>:N` for any OTHER target, and those drift the same way. MEASURED on the integrated
# batch 1-8 tree (Opus ZZ): 88 citations into 22 other files left behind by that one staged change
# (leg A), and ~200 leg-B misses, most of them stale since long before it (the tr12_repro.sh line
# cited for the n>=31 rank3 parse was ~500 lines off; the cited SOLVE_C_CLI.md build line had
# moved ~1,500). Every one was repaired BY CONTENT or pinned below with a reason. Same two legs,
# same exclusions, plus:
#   * TARGET RESOLUTION against `git ls-files`: an exact path, else relative to the citing file's
#     directory, else the unique path ending in `/<name>`, else the one in the citing file's own
#     directory. Unresolvable (a private-repo file, host:port) and ambiguous names are COUNTED.
#   * GRAMMAR: a markdown link glued to its number (`[X.md](X.md):N`) and a backticked name glued
#     to it (`` `x.out`:14 ``) are citations. A bare `(:N)`, `` `:N` ``, `at :N` or `see :N` with no `<file>:N` before it
#     on its line is read as the last file NAMED earlier on that line, else the last `<file>:N` in
#     the preceding lines of its paragraph, else the citing file ITSELF -- the self-reference shape
#     (the bare `(:N)` notes in tr12_repro.sh) that no grammar read. CITGATE_PINROWS=1 prints each inference.
#   * A candidate that is a tracked file's NAME is dropped: it is how prose points at a document.
#   * REVISION PINS are judged per citation (40 characters either side), `<file>:N@<sha>` is the
#     compact historical form, and a pinned head carries its `:N` continuations on the same line.
#     Use it for a citation that records a PAST tree ("measured at X", "the pre-fix line") rather
#     than repinning it to whatever holds that line number today.
#   * Codex batch locators `(BATCH A03 row 22, F.md:N)` / `Codex A01 row 32 (F.md:N)` name Codex's
#     snapshot and are excluded, like the `Codex v2 solve.c:N` ids above.
# Pins: ALL_PINS (solve.c) plus TARGET_PINS below, keyed (citing file, target, anchor key, hash).
#
# ==================================================================================================
# REPIN-THEN-RESTALE AND CONTENT-HASHED PINS (the batch 7-10 pre-publication review S1/S3, and
# Q-793; Opus AF, 2026-09-25). MEASURED: batch 9 repinned a `tr12_repro.sh` citation, batch 10
# moved that awk 162 lines and edited the citing line, and with `--base 5c296837` the gate passed:
# leg A reads only BYTE-IDENTICAL citing lines, leg B read no `.tsv`, a common `.sh` word landed in
# the +-2 window by chance, and the 18 + 47 pins were keyed by NAME, so a pinned citation could
# point anywhere. Four changes, each red-tested in --selftest:
#   * LEG A2 (edited citing lines; see the block above `_bsrc` below). A number on a line the range
#     changed must be map(old), or carry the old cited text verbatim, or LAND by anchor, or be
#     vouched for by a content-hashed pin. Otherwise REPIN, a FAIL.
#   * LEG B reads `.tsv`, mining the note cell that carries the citation.
#   * RARITY RULE for `.sh` targets: an anchor on more than 3 lines of the script must be ON the
#     cited span; only a rare one keeps the +-2 slack.
#   * CONTENT-HASHED PINS (Q-793). Every pin row carries the 12-hex sha256 of its cited lines
#     (chash below). A stale citation is OPEN only when (file, target, key, hash) all match, so a pin
#     stops covering its citation the moment the cited content changes -- a shift, an edit of the
#     cited code, a repin -- and the gate reports "PINNED CONTENT CHANGED". Key `-` is an ATTESTED
#     pin: an unanchored citation a person checked by content. It vouches for that citation in leg
#     A2 and is exact like the others: when no citation of that file into that target has that
#     content any more, it FAILs until it is re-checked. CITGATE_PINROWS=1 prints the row, hash
#     included, for every stale or REPIN citation.
# A pin's hash depends only on the cited lines, never on the base, so the tables mean the same thing
# at pre-push (base = the remote tip) as in a local run against HEAD.

# THE --all-files PIN TABLE: <file> TAB <key> TAB <hash> TAB <reason>. One row per pinned citation;
# a file's budget IS its row count. Lines starting with # are comments. Empty = no known-open.
# MEASURED 2026-09-25 (Opus XX, on the integrated batch 1-8 tree): leg B 241 citations in scope,
# 24 stale; leg A 1 shifted. 4 of the 24 were genuinely stale and were FIXED by content, not pinned
# (CRITIQUE.md x2; SOLVE_C_CLI.md x2, both `:N` continuations the document mode never reads), as was
# leg A's one (a comment in solve.c citing solve.c); 2 were tests.py headers that are Codex v2
# finding ids and now say so (their third sibling too). The 18 left are the rows below, each either
# HISTORICAL/SELF-ANNOTATED (the citation means a past tree, by its own words) or LANDS by
# inspection with no anchor the miner can see -- the gate's false positives, listed rather than
# hidden. None is a known-wrong live citation.
# DRAINED 18 -> 2, 2026-09-25 (Opus BA, batch 14), each citation read against its cited line.
# One was WRONG and repinned by content (VERIFY.md, f5_nuc 6269 -> 6816: the self-annotated row).
# Four name a PAST tree and now carry the revision pin this gate's grammar reads (DEVELOPMENT.md
# at d6837944; QUERY_INVENTORY.md x2 at 7b1f7c06; doc_gates.d/90 at ff804bb0^). Eleven LANDED
# with no mineable anchor and now name the symbol on the cited span (`want_raw`, `knuth_pin_mask`,
# `sqrt(var / dn)`, `if (ok[i] == 0)`, `record\tm=%llu\t`, two fprintf formats), so they are CHECKED.
# The gate's matching is unchanged: no anchor rule or window was widened. The two rows left were
# tr12_repro.sh row_skip text (the a1_q5 wave-3 reason).
# DRAINED 2 -> 0, 2026-09-25 (Opus BC, batch 14). That reason now names `kc_open` on the cited span
# solve.c:38230-38231 (the call, then the `fkc->ooc != NULL` refusal) and `KC_MEM_MAX_PAIRS` on
# :20994, so both citations are CHECKED. The row_skip branch runs only at n>=31, so the n=9
# expected blocks do not carry the text. Only the ATTESTED rows below remain in this table.
# A LANDS row still has leg A behind it: a shift under it fails leg A regardless of this pin.
# NOTES (Q-1287): a note says WHAT the pinned text is, never WHERE -- no line number of any kind (not where it
# stands, not where it is cited from, not where it used to be). Run the gate to see where: its PINLOC lines.
ALL_PINS_DEFAULT=$(cat <<'PINS'
# file	key	hash	reason
# ATTESTED (key -): unanchored citations leg A2 met edited in the batch 1-10 range and a person checked by content
documentation/GT_LADDER_FORMAT.md	-	b766f36ff4eb	ATTESTED: the opening of the 'independent forward brute force (the verification oracle)' block the sentence cites (content-checked 2026-09-25, Opus AF) (re-pointed by content for batch 16, 2026-09-26, Opus EU)
documentation/GT_LADDER_FORMAT.md	-	3344cd723ce8	ATTESTED: `static void kc_brute(`, the brute-force list builder the sentence cites (content-checked 2026-09-25, Opus AF) (re-pointed by content for batch 16, 2026-09-26, Opus EU)
solve.c	-	c68b08ebf7c7	ATTESTED: `if (k < 0 || k > fkc->n) {` in kc_g_check_layer_main (CX-89) (content-checked 2026-09-25, Opus AF) (re-pointed by content for batch 16, 2026-09-26, Opus EU)
solve.c	-	4a1c17af8436	ATTESTED: `memset(ts->sol_table, 0, (size_t)ts->ht_size * SOL_RECORD_SIZE);`, the per-thread hash-table memset the comment cites (content-checked 2026-09-25, Opus BM) (re-pointed by content for batch 16, 2026-09-26, Opus EU)
solve.py	-	1e842b067951	ATTESTED: the sub-canonical gate `if (node_limit > 0 && node_limit < 1000000000000LL ...` (content-checked 2026-09-25, Opus AF) (re-pointed by content for batch 16, 2026-09-26, Opus EU)
solve.py	-	c41ad0b2c3ec	ATTESTED: the comment defining alts, the admissible oriented successors with g > 0 (content-checked 2026-09-25, Opus AF) (re-pointed by content for batch 16, 2026-09-26, Opus EU)
verify.py	-	0224b4f4cc0a	ATTESTED: `static inline int f5_nuc(int h)`, the encoding restated (content-checked 2026-09-25, Opus AF) (re-pointed by content for batch 16, 2026-09-26, Opus EU)
PINS
)
ALL_PINS="${CITGATE_ALL_PINS-$ALL_PINS_DEFAULT}"

# THE --all-targets PIN TABLE (Q-791): <citing file> TAB <target> TAB <key> TAB <hash> TAB <reason>, for stale
# citations into files OTHER than solve.c (solve.c's rows are the table above, reused as-is).
# NOTES (Q-1287): a note says WHAT the pinned text is, never WHERE -- no line number of any kind (not where it
# stands, not where it is cited from, not where it used to be). Run the gate to see where: its PINLOC lines.
TARGET_PINS_DEFAULT=$(cat <<'PINS'
# file	target	key	hash	reason
documentation/CRITIQUE.md	documentation/CRITIQUE.md	a few hours	ff409f27a01f	LANDS: the Gray-code C3 rate bound 'scoped to its sampler', the over-reach correction the note refers back to (self-reference; re-hashed 2026-09-26, Opus EU: only that line's two solve.c citations moved, for batch 16's solve.c)
documentation/CAMPAIGN_METHODOLOGY.md	documentation/HISTORY.md	origin/main	f0002261fb9e	LANDS: the HISTORY.md line carrying the 8-hex UUID prefix `3620ba16-…` the sentence describes (re-hashed 2026-11-15, Q-1140 B2c: the cloud-sweep redaction replaced the disk name on that line with a positional marker; the UUID prefix is unchanged)
documentation/CAMPAIGN_METHODOLOGY.md	documentation/HISTORY.md	origin/main	0a6a430f95ad	LANDS: the HISTORY.md line that carries the `d63bb25c…` UUID token the sentence describes
documentation/CAMPAIGN_METHODOLOGY.md	documentation/HISTORY.md	9a968fa2	db73f707cca7	LANDS: the two HISTORY.md lines that carry the old/new pre-merge shard totals (43,876,464,466) the cell names
documentation/CITATIONS.md	documentation/CITATIONS.md	6a3feaaa	c92bc6ec35bf	LANDS: this section's preamble sentence (Suenaga ... initiated counting) that Q-127/Q-263 read; re-pinned by content 2026-09-25 (Q-791)
documentation/DEVELOPMENT.md	scripts/perf_bench.sh	--keep-vm	bd706672e0f3	LANDS: one of the explicit `teardown` call sites in perf_bench.sh that the sentence cites (re-measured 2026-09-25, Q-791: four, not three); the miner's anchors are the teardown function's words
documentation/DEVELOPMENT.md	scripts/perf_bench.sh	--keep-vm	33f0823c95ee	LANDS: one of the explicit `teardown` call sites in perf_bench.sh that the sentence cites (re-measured 2026-09-25, Q-791: four, not three); the miner's anchors are the teardown function's words
documentation/DEVELOPMENT.md	scripts/perf_bench.sh	--keep-vm	33f0823c95ee	LANDS: one of the explicit `teardown` call sites in perf_bench.sh that the sentence cites (re-measured 2026-09-25, Q-791: four, not three); the miner's anchors are the teardown function's words
documentation/DEVELOPMENT.md	scripts/perf_bench.sh	--keep-vm	fa1236b01ff5	LANDS: one of the explicit `teardown` call sites in perf_bench.sh that the sentence cites (re-measured 2026-09-25, Q-791: four, not three); the miner's anchors are the teardown function's words
documentation/QUERY_INVENTORY.md	solve.py	PENDING	ae4bda73379b	LANDS: `def atlas_emit_xa`, the XA consumer the ruling describes (re-pinned by content from an older pointer, which pointed there at a19682b2)
documentation/QUERY_INVENTORY.md	solve.py	extrema	57492d7cc487	LANDS: the Q6 'per-distance-class mass, not per-(state,choice)' comment in solve.py (re-pinned 2026-09-25, Q-791); the anchors mined are the row's other words
documentation/QUERY_INVENTORY.md	solve.py	extrema	7bef2b9d6798	LANDS: the line that opens the 'QUALIFIED, NOT BARE' comment in solve.py, which goes on to say of Q6 that the atlas carries per-distance-class mass, not per-(state,choice) (re-pinned 2026-09-25, Q-791); the anchors mined are the row's other words
documentation/QUERY_INVENTORY.md	viz/viz_kc_grammar.md	(d, w)	fa49f1697728	LANDS: the viz_kc_grammar.md passage where the new-pair category is stated to be undefined in TR-12 section 2 (re-pinned by content, Q-791)
documentation/QUERY_INVENTORY.md	scripts/tr12_repro.sh	TR12_Q7	8cc56d7454e8	LANDS: `agg(){` in tr12_repro.sh, the helper definition the sentence names; the row's anchors are the agg call sites the same sentence cites, which land (re-pinned by content 2026-09-25, Q-430)
documentation/SOLVE_C_CLI.md	solve.py	--books-verify	b91ac445daea	LANDS: the Goldenberg attribution block in solve.py (re-pinned by content, Q-791)
documentation/SOLVE_C_CLI.md	documentation/CITATIONS.md	--books-verify	2b094b79c0be	LANDS: the goldenberg1975 ledger anchor in CITATIONS.md (re-pinned by content, Q-791)
documentation/SOLVE_PY_CLI.md	solve.py	--tr8-dof-pool-draws	0ced75f2076d	LANDS: the solve.py lines that write results.json / RESULTS.md, the results writer the sentence means (re-pinned by content, Q-791)
documentation/SOLVE_PY_CLI.md	solve.py	"timing-probe"	62c3f79731e3	LANDS: the pool-seed use, a text the re-pin note itself names; the results writer, which that note also names, has its own row (Q-791)
documentation/SOLVE_PY_CLI.md	solve.py	"timing-probe"	0ced75f2076d	LANDS: the results writer, a text the re-pin note itself names; the pool-seed use, which that note also names, has its own row (Q-791)
documentation/SOLVE_PY_CLI.md	documentation/DISTRIBUTIONAL_ANALYSIS.md	--joint-density	1a97db3cd038	LANDS: the DISTRIBUTIONAL_ANALYSIS.md line that opens the de-circularized two-dimension re-run the cell points to
documentation/VERIFY.md	documentation/CITATIONS.md	exact count	b1fcd3e28e64	LANDS: in the sentence that claims no originality for the framing, the CITATIONS.md line that names the C1∩C2∩C4 and C1∩C2∩C4∩C5 layers of the exact counts and reads '(with validated estimates for C1–C5 and' (re-pinned by content, Q-791)
documentation/VERIFY.md	documentation/CITATIONS.md	exact count	9a036f732bdb	LANDS: in the sentence that says the surveyed works are not prior art, the CITATIONS.md line that names the exact C1∩C2∩C4 and C1∩C2∩C4∩C5 counts and reads 'C1–C5/C1–C7 remain validated estimates' (re-pinned by content, Q-791)
documentation/VERIFY.md	documentation/DESCRIPTION_LENGTH.md	|C1–C7|	5071a89ad75a	LANDS: the DESCRIPTION_LENGTH.md line '|C1∩C4∩C5| = |C1∩C2∩C4∩C5| exactly. The C3 conditional remains sampled by design.'
reports/TR12_QUERY_PROGRAM.md	viz/viz_kc_grammar.md	(d, w)	fa49f1697728	LANDS: the same viz_kc_grammar.md category-undefined passage as QUERY_INVENTORY.md row V5 (Q-791)
reports/TR9_PRICING_THE_CONSTRAINTS.md	documentation/DESCRIPTION_LENGTH.md	 relaxation** of	924ab4666b2e	LANDS: the '+ C2 (no-5)' table row of DESCRIPTION_LENGTH.md, the sibling cell (re-pinned by content from where it stood at 6ffab778; Q-791)
reports/TR9_PRICING_THE_CONSTRAINTS.md	documentation/DESCRIPTION_LENGTH.md	 relaxation** of	4370fc8a5cfd	LANDS: the 2026-07-10 C2 refinement paragraph of DESCRIPTION_LENGTH.md, the second sibling (re-pinned by content, Q-791)
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	documentation/CORRECTIONS.md	quoted	a624447579f8	LANDS: the ledger's quotation of the retired 'maximum by construction' sentence (re-pinned by content from where it stood at b69f13f1; Q-791) [citing file re-keyed from scripts/doc_gates.sh to its Q-797 module, 2026-09-25; hash unchanged]
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	reports/TR6_PARITY_SKELETON.md	at the time of the SAT work (×11,364),	818de1e7b4fb	LANDS: the two TR-6 lines that carry the qualifier, hard-wrapped across them, so the verbatim fragment is on neither [citing file re-keyed from scripts/doc_gates.sh to its Q-797 module, 2026-09-25; hash unchanged]
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	reports/TR4_SIZE_OF_THE_SPACE.md	sharpens further when S(6..8) land	047717c1306d	LANDS: the TR-4 P34 wording ('sharpened by the 2026-07-05 S(6)–S(8) measurement'); the anchor is the retired wording the red test restores [citing file re-keyed from scripts/doc_gates.sh to its Q-797 module, 2026-09-25; hash unchanged]
scripts/doc_gates.d/90_claim_artifacts.sh	documentation/CLAIM_TO_ARTIFACT.md	canonical	f5e69af0e0ab	LANDS: the n=9 26,112 row of CLAIM_TO_ARTIFACT.md (row 14; re-pinned by content, Q-791); 'canonical' is the word the defect removed [citing file re-keyed from scripts/doc_gates.sh to its Q-797 module, 2026-09-25; hash unchanged] (re-hashed 2026-11-14 by content, CX-37C-U: row 14's Reproduce and Status cells were corrected; it is still the n=9 26,112 row and still does not say 'canonical'; was f37fef14dbf6)
scripts/doc_gates.d/95_derived_figures_scope.sh	documentation/PROJECT_OVERVIEW.md	analyze_output	19b739cabf35	LANDS: the PROJECT_OVERVIEW.md line that attributes 21,794,755 / 152,468,987 to d3 10T; the anchor is the log path, named elsewhere [citing file re-keyed from scripts/doc_gates.sh to its Q-797 module, 2026-09-25; hash unchanged] (re-keyed from `_10T_d3_fresh` when a leading-underscore name became a whole token, CX-35W-F / Fable triage G5c #5)
scripts/doc_gates.d/95_derived_figures_scope.sh	documentation/LARGE_SCALE_CAMPAIGNS.md	sort + dedup	07cecd264fdd	LANDS: the LARGE_SCALE_CAMPAIGNS.md line 'There is no S at which you need code that does not exist' (re-pinned by content, Q-791) [citing file re-keyed from scripts/doc_gates.sh to its Q-797 module, 2026-09-25; hash unchanged]
scripts/exec_lane.sh	documentation/SOLVE_C_CLI.md	./solve	f7fa3e543185	LANDS: the SOLVE_C_CLI.md line that quotes the pre-correction build line (re-pinned by content, Q-791)
scripts/exec_lane.sh	documentation/CORRECTIONS.md	--follow	025e532dcecf	LANDS: the CORRECTIONS.md line that carries the bare `git log -S` fragment (re-pinned by content, Q-791)
scripts/exec_lane_verdict_gate.sh	documentation/BRANCHES_EXPLAINED.md	--branch	a4a6e06c28ce	LANDS: the BRANCHES_EXPLAINED.md line '**All-branch enumeration** (`solve 0 64`)' (re-pinned by content, Q-791)
scripts/pre_commit_generated_gate.sh	roae.py	--seed	9cd17968a666	LANDS: `_global_seed = None` in roae.py, i.e. seeds nothing by default (re-pinned by content, Q-791)
scripts/tr12_repro.sh	documentation/GT_LADDER_FORMAT.md	--kc-t-check	cb9ac715fe11	LANDS: the GT_LADDER_FORMAT.md line 'integrity checks: they constrain the FILES, not the shared'; this text is a row_skip REASON emitted into the goldens, so it is pinned, not reworded
scripts/tr12_repro.sh	documentation/GT_LADDER_FORMAT.md	--kc-t-check	cb9ac715fe11	LANDS: the same GT_LADDER_FORMAT.md sentence, in the sibling row_skip reason (goldens text)
scripts/tr12_repro.sh	scripts/tr12_repro.sh	by_class	d0a7ac7a7790	LANDS: the F-5 D11 fix in row c_v1 (self-reference; re-pinned by content, Q-791)
scripts/tr12_repro_gate.sh	scripts/tr12_repro_gate.sh	, which is pre_push_gate.sh's variable and is unset here --	00d251fa549e	LANDS: the q2_witness leg's `[ -x ./scripts/...` test, a `./scripts/...` repo-relative path, the idiom named (self-reference, re-pinned by content, Q-791)
scripts/tr12_repro_gate.sh	scripts/tr12_repro_gate.sh	, which is pre_push_gate.sh's variable and is unset here --	b923394391cb	LANDS: the q2_witness leg's `bash ./scripts/...` run, a `./scripts/...` repo-relative path, the idiom named (self-reference, re-pinned by content, Q-791)
solve.py	tests.py	--kc-tdir	85890e4eebc6	LANDS: a minimal `"gates": {"fails": 0}` fixture in tests.py (re-pinned by content, Q-791)
solve.py	documentation/SOLVE_C_CLI.md	KC_SCAN	11173c521dec	LANDS: the SOLVE_C_CLI.md line that opens the corrected paragraph, which goes on to quote the claim that this loader closed it (re-pinned by content, Q-791)
solve.py	viz/viz_kc_field.md	layers	77a7b41c3bc3	LANDS: the viz_kc_field.md line 'Index the ordering by its 32 pair-slots', the published convention the comment quotes
tests.py	sat.py	--keep	ac0e6d6eba88	LANDS: the `_run_tool(["d4", ...])` call in sat.py (re-pinned by content, Q-791); 'd4' is too short to mine
tests.py	solve.py	--rules	2e018c376311	LANDS: print_rules' docstring withdrawal plus the retired-banner comment in solve.py (re-pinned by content, Q-791)
documentation/DEVELOPMENT.md	scripts/tr12_repro.sh	--kc-o3-rank	a3c7ef14609e	LANDS (rarity rule): the n>=31 rank3 awk the row names; `--kc-o3-rank` occurs on many lines of tr12_repro.sh and sits on the comment above the awk, not on it
documentation/DEVELOPMENT.md	scripts/tr12_repro.sh	--kc-o3-rank	941b26ee7499	LANDS (rarity rule): the q1c rank3 awk, the first sibling the row names (re-pinned by content, 2026-09-25: the old pointer was one line behind, by CX-93's shift); same common anchor
documentation/RETRACTED_PHRASES.tsv	documentation/DEVELOPMENT.md	Constraint set	a1e7684b2f3b	LANDS: the DEVELOPMENT.md Xugua sentence the note describes (review S3 re-pin by content, 2026-09-25; re-pointed by content since for the Q-737 token rows, Opus AJ; the Q-684 token rows, Opus AS; the Q-739 GATE 90 section, Opus BH; the Q-719 GATE 10 section, Opus BJ; the Q-694 token rows, Opus BK; the Q-755 token rows, Opus BW; the 2026-09-26 provenance field-reference rows, Opus EA; the Q-908 token row, Opus F30A); the mined anchor is the METHODS.md section name the note also quotes
documentation/RETRACTED_PHRASES.tsv	solve.py	--rules	be32b4e7bc0b	HISTORICAL by its own words: the run-time banner title of solve.py 'at the 2026-09-02 HEAD'; print_rules is defined further down
documentation/RETRACTED_PHRASES.tsv	solve.py	--rules	dcdccd4d30ac	HISTORICAL by its own words: the print_rules() comment GATE 6 fired on at the row's 2026-09-02 build
documentation/RETRACTED_PHRASES.tsv	solve.py	--rules	e849e24fe9f9	HISTORICAL by its own words: the 'B2 MEASURED' negation sites at the row's 2026-09-02 build
documentation/RETRACTED_PHRASES.tsv	documentation/SOLVE_PY_CLI.md	--rules	3f83ae6f9546	HISTORICAL by its own words: 'B2 MEASURED' at the row's 2026-09-02 build; the negation still stands in SOLVE_PY_CLI.md
documentation/RETRACTED_PHRASES.tsv	documentation/SOLVE.md	212288d7	25da72ebc42e	LANDS: the SOLVE.md sentence that opens 'The mandatory-{25,27} finding says', which the registry note calls scoped to 4-sets and standing (read by content for Q-1299; the note quotes a `git show` of HEAD, which no longer excludes its citations)
# ATTESTED (key -): unanchored citations leg A2 met edited in the batch 1-10 range and a person checked by content
documentation/CLAIMS.tsv	reports/TR12_QUERY_PROGRAM.md	-	6a83f3ad73e2	ATTESTED: the TR-12 V3 panel sentence giving the c3_total span 464–1576 over the grid, the value row TR12_V3_C3_SPAN publishes; the citing row was edited only in its artifact column (tr12/ -> reports/tr12/, CX-233) and the cited line only in its evidence path (content-checked 2026-09-29, Opus MV27)
documentation/CLAIMS.tsv	reports/TR12_QUERY_PROGRAM.md	-	2f8e9cbdf0bf	ATTESTED: the TR-12 abstract sentence (the label said executive summary; corrected 2026-10-23, G6, Codex FV-FT2A-C1#9) giving the interior total-variation distance 0.0329, the value row TR12_ABS_POSITIONAL_PCT publishes; the row's value and render changed with that sentence (the value 3 rendered as a whole percent became 0.0329, rendered exact; fast-track batch FT2a, CX-369) (content-checked 2026-10-16, Opus FT2a)
documentation/CLAIMS.tsv	README.md	-	c300d30a081b	ATTESTED: the README sentence in the C1-constants bullet giving `python3 solve.py --c1-constants-check` (5,455 C1 orderings, the value row C1_CONSTANTS_ORDERINGS publishes); the row was re-pointed by content when the front-page review cut the bullet (fast-track batch FT2b-1, CX-389) (content-checked 2026-10-17, Opus FT2b-1)
documentation/DOC_GATE_EMITTED_SURFACE_OPEN.tsv	scripts/tr12_repro_gate.sh	-	1e178531ce02	ATTESTED: the `printf 'TR12_A=PASS\n...'` fixture literal the row names (review S1 re-pin) (content-checked 2026-09-25, Opus AF)
documentation/ROAE_PY_CLI.md	roae.py	-	5dd6051f8a32	ATTESTED: `gate_ok = abs(p_le_648 - 0.04789) <= 0.005`, the constant the sentence names (content-checked 2026-09-25, Opus AF; reason re-pinned by content, Fable HH N2)
documentation/SOLVE_C_CLI.md	documentation/DEVELOPMENT.md	-	0b01e2555ffe	ATTESTED: the DEVELOPMENT.md 'Caveat — cross-host reproducibility' paragraph that bounds the tested toolchain class (re-pointed by content as the Q-737, Q-727, Q-684, Q-694, Q-755 and Q-908 token rows, the Q-739 GATE 90 and Q-719 GATE 10 sections and the 2026-09-26 provenance field-reference rows were added above it) (content-checked 2026-09-25, Opus AF) (re-hashed 2026-12-24, CX-37M-P: only the closing pointer sentence changed; the caveat is unchanged, content-checked) (re-hashed 2026-12-24, CX-37M-Q: the dated note was taken off the line; the caveat is unchanged, content-checked)
documentation/VERIFY.md	documentation/CLAIM_TO_ARTIFACT.md	-	4290dbf0b7bf	ATTESTED: row 3 of CLAIM_TO_ARTIFACT.md, |C1∩C2∩C4∩C5| EXACT, the qualification the sentence means (content-checked 2026-09-25, Opus AF) (re-hashed 2026-11-14 by content, CX-37C-U: row 3's method cell was scoped, "independent IE transfer-walk" -> no code or state shared, one lemma shared; the row is still |C1∩C2∩C4∩C5| EXACT; was 8a71d7b9b18c) (re-hashed 2026-11-19 by content, Q-1163 CX-37G-S: row 3 gains a dated note that both instruments read the same King Wen input; the row is still |C1∩C2∩C4∩C5| EXACT; was 76aeda8a90e4)
scripts/doc_gates.d/20_retract_links_status.sh	reports/TR2_THE_RULES_CONFLICT.md	-	75d1d558ef44	ATTESTED: the TR-2 bold label 'Stop-flag resolution (v1.12, 2026-07-13)' the comment quotes (content-checked 2026-09-25, Opus AF) [citing file re-keyed from scripts/doc_gates.sh to its Q-797 module, 2026-09-25; hash unchanged]
scripts/doc_gates.d/70_publication_surfaces.sh	documentation/DESCRIPTION_LENGTH.md	-	01dd010f3e03	ATTESTED: the DESCRIPTION_LENGTH.md line that carries the decimal ×23.325025987… the fixture names (content-checked 2026-09-25, Opus AF) [citing file re-keyed from scripts/doc_gates.sh to its Q-797 module, 2026-09-25; hash unchanged]
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	documentation/CITATIONS.md	-	91ee7e608492	ATTESTED: the CITATIONS.md gender/position-parity bullet with the 'at the time of the SAT work' qualifier (content-checked 2026-09-25, Opus AF) [citing file re-keyed from scripts/doc_gates.sh to its Q-797 module, 2026-09-25; hash unchanged]
scripts/doc_gates.d/95_derived_figures_scope.sh	documentation/DEPLOYMENT.md	-	cd04128961fc	ATTESTED: the DEPLOYMENT.md d3 100T merge bullet, 'external merge streams in chunks' (an affirmation) (content-checked 2026-09-25, Opus AF) [citing file re-keyed from scripts/doc_gates.sh to its Q-797 module, 2026-09-25; hash unchanged] (re-hashed 2026-11-14, Q-1140 cloud sweep B4a: the bullet's machine size and purchase-type words reworded in place; same line, still 'external merge streams in chunks')
scripts/exec_lane.sh	documentation/SOLUTIONS_FORMAT.md	-	1a3f74ef552c	ATTESTED: `env | grep -c '^SOLVE_DEPTH='` returning 0, in SOLUTIONS_FORMAT.md (content-checked 2026-09-25, Opus AF)
scripts/q7ranks_parse_gate.sh	scripts/tr12_repro.sh	-	a3c7ef14609e	ATTESTED: the n>=31 rank3 awk of a2_q7_ranks (review S1 re-pin) (content-checked 2026-09-25, Opus AF)
scripts/q7ranks_parse_gate.sh	scripts/tr12_repro.sh	-	a3c7ef14609e	ATTESTED: the n>=31 rank3 awk of a2_q7_ranks (review S1 re-pin) (content-checked 2026-09-25, Opus AF)
scripts/q7ranks_parse_gate.sh	scripts/tr12_repro.sh	-	941b26ee7499	ATTESTED: the q1c rank3 awk, the first sibling (review S1 re-pin) (content-checked 2026-09-25, Opus AF)
scripts/q7ranks_parse_gate.sh	scripts/tr12_repro.sh	-	f78f141c1c02	ATTESTED: the Q1(c) `--kc-o3-rank` call and its `awk` rank3 parse, the second sibling (re-pointed by content and re-hashed 2026-10-22, G5c: F04-020#3 split the pipeline so the rank call's status is read)
scripts/tr12_repro_gate.sh	scripts/tr12_repro.sh	-	37b8c4bff44f	ATTESTED: `row_begin a0_q4b` (review S1 re-pin) (content-checked 2026-09-25, Opus AF)
solve.c	solve.py	-	a2eec7945003	ATTESTED: `"SOLVE_HASH_LOG2": "16",  # keep RAM use modest on tiny VMs` in solve.py, quoted (content-checked 2026-09-25, Opus AF) (re-pointed by content for batch 16, 2026-09-26, Opus EU)
solve.c	documentation/SOLVE_C_CLI.md	-	13caa29fe0ed	ATTESTED: `set -a; eval "$(./solve --canonical-config 100T)"; set +a` in SOLVE_C_CLI.md (content-checked 2026-09-25, Opus AF) (re-pointed by content for batch 16, 2026-09-26, Opus EU)
solve.c	verify.py	-	e7a7c32b284b	ATTESTED: the two verify.py lines that print KW_PRESENT then KW_REQUIRED, the pair mirrored (content-checked 2026-09-25, Opus AF) (re-pointed by content for batch 16, 2026-09-26, Opus EU) (re-pointed by content for batch FV2-V, 2026-10-29, Fable; hash unchanged, the cited lines are verbatim)
solve.c	documentation/SOLVE_C_CLI.md	-	fc6e90f7a78a	ATTESTED: the SOLVE_C_CLI.md line 'King Wen presence is reported, not enforced' (content-checked 2026-09-25, Opus AF) (re-pointed by content for batch 16, 2026-09-26, Opus EU)
solve.c	verify.py	-	e7a7c32b284b	ATTESTED: the two verify.py lines that print KW_PRESENT then KW_REQUIRED, the pair mirrored (content-checked 2026-09-25, Opus AF) (re-pointed by content for batch 16, 2026-09-26, Opus EU) (re-pointed by content for batch FV2-V, 2026-10-29, Fable; hash unchanged, the cited lines are verbatim)
scripts/doc_gates.d/95_derived_figures_scope.sh	documentation/RETRACTED_PHRASES.tsv	), which is why	7ab898c67148	LANDS: the registered TR-5 summary phrase in RETRACTED_PHRASES.tsv that the comment points at without quoting it (GATE 47 reads that file); the miner's anchors are the neighbouring comment lines' words, and `relabel` no longer matches inside `relabeling` (F05-011#4) (reviewed 2026-10-22, G5c)
# ATTESTED (key -), Q-1141 (2026-11-15): unanchored citations in doc-gate COMMENTS, each read against its cited lines
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	reports/TR4_SIZE_OF_THE_SPACE.md	-	9dfc73f293c6	ATTESTED: the TR-4 sentence that quantifies the maximum over all boundaries and all conditioning contexts, the case SUPREMUM exempts (re-pointed by content, Q-1141) (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/95_derived_figures_scope.sh	documentation/SYMMETRY_SEARCH.md	-	ce08eef07bc1	ATTESTED: the SYMMETRY_SEARCH.md line that names Goldenberg (1975) in running text (re-pointed by content, Q-1141) (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/95_derived_figures_scope.sh	documentation/LARGE_SCALE_CAMPAIGNS.md	-	fcd064a5d17c	ATTESTED: the LARGE_SCALE_CAMPAIGNS.md paragraph that documents the external-sort correction and quotes the refuted wording (re-pointed by content, Q-1141) (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/20_retract_links_status.sh	reports/evidence/f1/F1_ORBIT_QUOTIENT_2026_07.md	-	75df37bd2ebb	ATTESTED: the F1_ORBIT_QUOTIENT_2026_07.md line that prints the estimate 1.3287e38, one of the occurrences the comment counts (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/20_retract_links_status.sh	reports/evidence/f1/FH1_RESIDUAL_DOMINANCE.md	-	0419dcb55b7a	ATTESTED: the FH1_RESIDUAL_DOMINANCE.md line that carries the 1.3287e38 estimator value, the third occurrence the comment counts (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	documentation/SOLVE.md	-	3586e7aaaed0	ATTESTED: the SOLVE.md 32! x 2^32 sentence, 'the number of ways to order 32 pairs and choose an orientation for each' (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	documentation/SOLVE.md	-	20a8c11c3532	ATTESTED: the SOLVE.md line 'the pair-only-C4 fiber is 2,703,360 vectors', the published sum the comment quotes (its addends follow in the same sentence, past the line wrap) (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	documentation/PREREG_CLASSA_QUERY_SET.md	-	67021235000b	ATTESTED: the twenty_four_dvd scope cell of PREREG_CLASSA_QUERY_SET.md, one of the XA-24 sites the leg names (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	reports/TR12_QUERY_PROGRAM.md	-	3fd49fde7beb	ATTESTED: the TR-12 XA row's 24-divisibility self-check cell, one of the XA-24 sites the leg names (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	reports/TR5_SYMMETRY.md	-	2b2484dea3aa	ATTESTED: the TR-5 line that names the four twenty_four_dvd theorems and the DIV-24 gate, one of the XA-24 sites the leg names (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	scripts/tr12_repro.sh	-	5f8ac9f13919	ATTESTED: the tr12_repro.sh line that echoes the XA-24 gate header, the site in the script the leg names (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	documentation/QUERY_INVENTORY.md	-	f70a73dc631f	ATTESTED: the QUERY_INVENTORY.md XA-24 row whose wording the sentence unit does not catch (content-checked 2026-11-15, Opus, Q-1141 comment rule) (re-pointed by content, 2026-11-24, Q-1169: the XA-c/d row above it, broken across seven lines, was joined onto one)
scripts/doc_gates.d/90_claim_artifacts.sh	documentation/CAMPAIGN_METHODOLOGY.md	-	2ea4c7a9631a	ATTESTED: the CAMPAIGN_METHODOLOGY.md line that carries '65,281 cells (41.2 %)', the exempt sentence the comment measured (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/90_claim_artifacts.sh	documentation/CORRECTIONS.md	-	ba2da037759d	ATTESTED: the CORRECTIONS.md **BEFORE.** quotation of the retired all-cells orbit-test wording (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/90_claim_artifacts.sh	reports/METHODS.md	-	9973558dc66b	ATTESTED: the METHODS.md |C1-C7| exact-integer row the queued mechanisation names (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/90_claim_artifacts.sh	documentation/CORRECTIONS.md	-	c5478cb6408d	ATTESTED: the CORRECTIONS.md ledger sentence that opens with MCKENNA.md's old --fft claim, the one real `said` exemption (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/95_derived_figures_scope.sh	reports/TR1_EIGHT_CENTURIES_MEASURED.md	-	35cc0904e106	ATTESTED: the TR-1 wrap-parity 1/16 = 6.25% reference paragraph, the sibling the allowance held (since corrected in place) (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/95_derived_figures_scope.sh	documentation/DEVELOPMENT.md	-	950cf7eac7d5	ATTESTED: the DEVELOPMENT.md python3 >= 3.10 prerequisites bullet with its stdlib-core and P2 scope (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/95_derived_figures_scope.sh	documentation/DEVELOPMENT.md	-	2752984f16fa	ATTESTED: the first line inside that DEVELOPMENT.md bullet that carries `P2` (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/95_derived_figures_scope.sh	documentation/DEVELOPMENT.md	-	231014fe60f6	ATTESTED: the last line of that DEVELOPMENT.md bullet, which carries `P2` again (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/95_derived_figures_scope.sh	documentation/PARTITION_STABILITY_BOUNDARIES.md	-	731f07de757c	ATTESTED: the PARTITION_STABILITY_BOUNDARIES.md scale-bounded 4-set identification paragraph, the site of Codex A05 row 7 (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.d/95_derived_figures_scope.sh	documentation/README.md	-	f0bf6fc01b2b	ATTESTED: the documentation/README.md index entry for PARTITION_STABILITY_BOUNDARIES.md, carrying 'greedy' (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.sh	reports/METHODS.md	-	01e8d5e76dbc	ATTESTED: the METHODS.md C1-C5 space-size row labelled WITHDRAWN 2026-08-24, the GATE 5b candidate fixed that day (content-checked 2026-11-15, Opus, Q-1141 comment rule)
scripts/doc_gates.sh	reports/METHODS.md	-	01e8d5e76dbc	ATTESTED: the same labelled METHODS.md row (content-checked 2026-11-15, Opus, Q-1141 comment rule)
# ATTESTED (key -), Q-1140 cloud sweep D3 follow-up (2026-11-16): SOLVE_C_CLI.md's DEPLOYMENT.md pointers, re-pointed when D3 moved a DEPLOYMENT.md section to the private notes and B3+B4 reworded the cited lines in place; each read against its cited line
documentation/SOLVE_C_CLI.md	documentation/DEPLOYMENT.md	-	5d135ad2265b	ATTESTED: the DEPLOYMENT.md sentence 'The processor underlying the 128-core VM size is AMD EPYC 9V45 (96-core, 128-vCPU)', the processor the architecture correction cites (re-pointed by content after the sweep; the machine-size name reworded to '128-core VM size', B3+B4) (content-checked 2026-11-16, Opus, push batch 1)
documentation/SOLVE_C_CLI.md	documentation/DEPLOYMENT.md	-	133c990c1ed2	ATTESTED: the DEPLOYMENT.md bullet 'A 128-core VM with 256 GB → fits, no thrashing', the 256 GB the sentence cites (same line number as at the base; the machine-size name reworded in place, B3+B4) (content-checked 2026-11-16, Opus, push batch 1)
documentation/SOLVE_C_CLI.md	documentation/DEPLOYMENT.md	-	0653c5dd609b	ATTESTED: the DEPLOYMENT.md machine-size reference row '| **Enumeration VM** | 128 | 256 GB | ...', the 256 GB the sentence cites (re-pointed by content after the D3 section move; the size name reworded, B3+B4) (content-checked 2026-11-16, Opus, push batch 1)
documentation/SOLVE_C_CLI.md	documentation/DEPLOYMENT.md	-	9bec3e3f37b7	ATTESTED: the DEPLOYMENT.md machine-size-to-RAM row '| 128-core | 128 | **256 GB** |', the 256 GB the sentence cites (re-pointed by content after the D3 section move; the size name reworded, B3+B4) (content-checked 2026-11-16, Opus, push batch 1)
PINS
)
TARGET_PINS="${CITGATE_TARGET_PINS-$TARGET_PINS_DEFAULT}"

# THE Q-572 CONTENT PIN TABLE (batch 32): <citing file> TAB <target> TAB <hash> TAB <reason>.
# One row per REVIEWED content-weak landing (see JUDGE_B_WEAK): a citation that lands only on a
# common anchor off its cited span, or on a print argument, and that a person read against its cited
# lines and found CORRECT. Keyed by citing file, target and the 12-hex content hash of the cited span
# (chash), with NO anchor key: the mined anchor set differs between --all-files and --all-targets (a
# tracked file's name is dropped only in the latter), and the same row must hold in both. Exact both ways: an unlisted
# content-weak landing FAILs, and so does a row that no longer matches one (repaired, or its cited
# content changed -- re-read it, then re-hash or drop the row). CITGATE_PINROWS=1 prints a CPINROW
# line per content-weak landing. Each reason says what the cited line IS and why the anchor is off it.
# NOTES (Q-1287): a note says WHAT the pinned text is, never WHERE -- no line number of any kind (not where it
# stands, not where it is cited from, not where it used to be). Run the gate to see where: its PINLOC lines.
CONTENT_PINS_DEFAULT=$(cat <<'PINS'
# file	target	hash	reason
documentation/QUERY_INVENTORY.md	solve.c	26292c76c925	CORRECT: `if (fkc->ooc != NULL) {`, the out-of-core refusal in kc_extremal_main the sentence cites; the mined anchors are the function name and its callees on neighbouring lines (reviewed 2026-10-02, batch 32)
documentation/QUERY_INVENTORY.md	solve.c	29da842d5d58	CORRECT: the line that opens the `"kernel"` object inside `if (want_raw) {`, the block that writes each nonzero `m<a>_<b>` cell; `want_raw` is on the `if (want_raw) {` line that opens the block, not on the cited line (reviewed 2026-10-02, batch 32)
documentation/SOLVE_C_CLI.md	solve.c	a345c87a8e52	CORRECT: the --validate printf of `kw_found_v`; the sentence claims the value is PRINTED, so a print line is the right target (reviewed 2026-10-02, batch 32)
documentation/SOLVE_C_CLI.md	solve.c	686f314dda25	CORRECT: the --verify printf of `kw_found_v`; the sentence claims the value is PRINTED (reviewed 2026-10-02, batch 32)
documentation/SOLVE_C_CLI.md	solve.c	9a2c5780a876	CORRECT: the `snprintf(count_cmd, ..., "wc -l < %s", manifest_path)` the sentence names; `manifest_path` is a print-call argument because the claim is about that formatted command (reviewed 2026-10-02, batch 32)
documentation/SOLVE_PY_CLI.md	solve.c	66e816717890	CORRECT: `kc_print_walk(kc, repr, stdout)`, the record-line emission of repr(k) the sentence describes (reviewed 2026-10-02, batch 32)
lean/README.md	solve.c	8220e36db292	CORRECT: the inline partner check (`expected = (h_rev != h) ? h_rev : (h ^ 63)`); the word `partner` is in the error message the check prints, not on the cited lines (reviewed 2026-10-02, batch 32)
reports/TR12_QUERY_PROGRAM.md	solve.c	29da842d5d58	CORRECT: the same solve.c `"kernel"` block under `if (want_raw) {` as QUERY_INVENTORY.md row V5 (reviewed 2026-10-02, batch 32)
reports/TR5_SYMMETRY.md	verify.py	17d5490d8e25	CORRECT: `def sigma_isomorphism_all48(limit=None):`; the flag is in its docstring (reviewed 2026-10-02, batch 32) (re-pointed by content for batch FV2-V, 2026-10-29, Fable; hash unchanged)
reports/TR5_SYMMETRY.md	verify.py	917054257ea0	CORRECT: `def twins_bisect(path):`; the flag is in its docstring (reviewed 2026-10-02, batch 32) (re-pointed by content for batch FV2-V, 2026-10-29, Fable; hash unchanged)
sat.py	solve.c	769116ea55af	CORRECT: exactly the `if (full31)` branch of f1c5_derive_b0 that takes the full-31 rung from King Wen; the function name is on the function's opening line, not on the cited lines (reviewed 2026-10-02, batch 32)
scripts/build_pgo.sh	solve.c	4e6badeb0ab6	CORRECT: the --branch exit's `printf("ENUM_RUN=%s\n", ...)`, the verdict line the comment cites; the mined anchors are the neighbouring report strings (reviewed 2026-10-02, batch 32)
scripts/corrections_inventory.sh	documentation/SOLVE.md	55d219e805bd	CORRECT: the SOLVE.md line that carries the '(Corrected 2026-07-04: previously listed as "4".)' note this fixture copies; 'corrected' is a common word, so it must be on the span (reviewed 2026-10-02, batch 32)
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	documentation/HISTORY.md	f8b9c58acd28	CORRECT: the HISTORY.md line 'Its divisor was the maximum', the sentence the exemption names; 'unconditional' is in the same sentence, past the line wrap (reviewed 2026-10-02, batch 32)
scripts/tr12_repro.sh	solve.c	26292c76c925	CORRECT: `if (fkc->ooc != NULL) {`, the refusal the comment cites (reviewed 2026-10-02, batch 32)
tests.py	sat.py	db7bca64f2aa	CORRECT: `if k < 0:`, the guard inside `at_most_k` the comment cites; the function name is not on the cited line (reviewed 2026-10-02, batch 32)
viz/report_figures.py	solve.py	77684f824c39	CORRECT: the solve.py line 'Bit 0 = bottom line, bit 5 = top', the bit convention the comment cites; this solve.py comment heads the `binary_hexagrams` list (reviewed 2026-10-02, batch 32; re-hashed 2026-10-08, literature batch: the line lengthened in place, still the bit convention; re-hashed 2026-11-01, FV2-H CX-36J-I: the line's source wording now reads 'Matches OEIS A102241', still the bit convention)
documentation/QUERY_INVENTORY.md	solve.c	103d8d916555	CORRECT: `if (argc < 5) {`, the guard that opens the --kc-profile usage block the row cites; the flag itself is printed in the usage block this guard opens (reviewed 2026-10-22, G5c: surfaced when `--kc-profile` stopped matching inside `--kc-profile-selftest`, F05-011#4)
documentation/SOLVE_C_CLI.md	solve.c	68d79f053232	CORRECT: the snprintf that assembles `layer_root`/`layer_names[li]` into the layer path, which is what 'the target is assembled at' cites; flagged because the assembled names are arguments of a print call wrapped over two lines (reviewed 2026-10-22, G5c, F05-011#14)
documentation/SOLVE_C_CLI.md	solve.c	69965b0f0b04	CORRECT: the --regression-test full-enumeration phase's failure branch, ending in the `return 50` the exit-code row names; `dir_full` is the printf argument naming that phase's directory, so a print line is the right anchor (reviewed 2026-12-02, Q-1186, CX-37H-F)
PINS
)
CONTENT_PINS="${CITGATE_CONTENT_PINS-$CONTENT_PINS_DEFAULT}"

# THE ANCHOR RULE (Q-1288, 2026-12-17), judged only under --all-files --all-targets. A line citation into
# an ANCHOR TARGET moves on any insertion above the cited line, and every such insertion then costs one
# re-pointed number per citation. A new pointer into an anchor target names the entry's anchor instead
# (`[CITATIONS.md](CITATIONS.md#<id>)`), or, for a record of a past tree, a revision pin (`<file>:N@<sha>`).
# The citations kept as line numbers are budgeted per citing file: the live count (the citations this gate
# reads, after all its exclusions) must EQUAL the row's count. More, or a file with no row: FAIL, naming
# each citing line. Fewer, or a row for a file with none: FAIL, lower or drop the row. WHAT IS ENFORCED is
# that equality, on the tree and the table as they stand: the gate keeps no history, so a row raised in the
# same change that adds a citation passes HERE. That a row only ever goes down is review policy, held by
# tests.py (TestQ1288AnchorRule pins every row by exact text, so a raised row is a visible edit there).
# A malformed row (count not a positive integer, empty reason, a target that is not an anchor
# target, a second row for one pair) is an ERROR. A target that is not tracked in the measured tree is not
# judged (the COUNT line says how many are; tests.py pins targets=1 on the real tree).
# KNOWN LIMITS. (1) The rule counts what this gate READS. A citation in a form or a file the gate does not
# read, or one it excludes as a record (a revision pin, a dated row, a Codex locator, an excluded ledger
# path), is not counted: the population and the exclusions are this gate's, with their blind spots.
# (2) A swap inside one file (one citation removed, one added) keeps the count, and so does a single line
# widened to a range; leg B judges a new citation's content only in the file types it reads.
# ANCHOR_TARGETS: one tracked path per line. LINECITE_BUDGET: <citing file> TAB <target> TAB <count> TAB
# <reason>. The reason says what each pointer points at, in words, under the Q-1287 note rule (no line
# number of any kind); the gate's [SHIFT] lines say where. CITGATE_ANCHOR_TARGETS and CITGATE_LINECITE_BUDGET
# override the two (for fixtures). They are read with `-`, so an EMPTY value is a value: BOTH empty switch
# the rule off (the targets alone empty leave the default rows naming no anchor target, a malformed-row
# ERROR; the budget alone empty leaves every counted citation above its row, a FAIL). pre_push_gate.sh
# refuses both names when inherited, empty or not (Q-949; CITGATE_BASE is the one CITGATE_* name it drops
# instead of refusing).
# Under --all-targets, a run that inherits either name, empty or not, prints one `[override]` line that
# names it and says whether it was empty (Q-1367).
ANCHOR_TARGETS_DEFAULT=$(cat <<'BUDGET'
documentation/CITATIONS.md
BUDGET
)
ANCHOR_TARGETS="${CITGATE_ANCHOR_TARGETS-$ANCHOR_TARGETS_DEFAULT}"
LINECITE_BUDGET_DEFAULT=$(cat <<'BUDGET'
# citing file	target	count	reason
documentation/CITATIONS.md	documentation/CITATIONS.md	1	the WITHDRAWN marker's pointer to its section's preamble sentence; a dated note, kept as written
documentation/RETRACTED_PHRASES.tsv	documentation/CITATIONS.md	2	two registry notes' census sites (the Huang Shisheng entry; the C1 pair-structure sentence); records of a registration
documentation/SOLVE_C_CLI.md	documentation/CITATIONS.md	1	the dated correction note's pointer to the goldenberg1975 ledger entry
documentation/VERIFY.md	documentation/CITATIONS.md	2	the dated note's two sites that carry "validated estimates"
scripts/corrections_inventory.sh	documentation/CITATIONS.md	1	the comment on the C3 scope-qualifier marker; keeps that marker gate-anchored in the marker inventory
scripts/doc_gates.d/80_repro_reach_claim_shapes.sh	documentation/CITATIONS.md	2	the two comments on the wrapped "strongest measured literature" bullet the gate guards
tests.py	documentation/CITATIONS.md	4	fixtures and a test that need a marker line (two markers, three citations) or the title line (one); they keep those markers gate-anchored
BUDGET
)
LINECITE_BUDGET="${CITGATE_LINECITE_BUDGET-$LINECITE_BUDGET_DEFAULT}"

_run_all() { # $1 root  $2 base ref  $3 base-explicit (1|"")  $4 pins  $5 all-targets (1|"")  $6 target pins  $7 content pins
  # (Q-1288) the anchor rule's two tables travel as the environment, $ANCHOR_TARGETS and $LINECITE_BUDGET
  ROOT="$1" BASE="$2" BASE_EXPLICIT="$3" PINS="$4" ALLT="${5:-}" TPINS="${6:-}" CPINS="${7:-}" \
    ATGT="${ANCHOR_TARGETS-}" LCB="${LINECITE_BUDGET-}" python3 - <<'PYEOF'
import difflib, hashlib, os, re, subprocess, sys
from collections import Counter, defaultdict
root, base, base_explicit, pins_raw = (os.environ[k] for k in ("ROOT", "BASE", "BASE_EXPLICIT", "PINS"))
allt, tpins_raw = os.environ["ALLT"] == "1", os.environ["TPINS"]
cpins_raw = os.environ.get("CPINS", "")
sys.stdout.reconfigure(line_buffering=True)   # PINROW audit lines go to stderr: keep the two in order
# Q-1312 (found by OpenAI Codex gpt-6.3-astra, Q-1292 round 4; ruled by Fable claude-fable-5-2): this gate splits
# each table on LF alone, so another line break inside a line (`note<CR>more text`) leaves one row here, while a
# reader that converts newlines, or calls str.splitlines(), reads two rows or a cut note. No line of the five
# tables this checker reads (ALL, TARGET, CONTENT, ANCHOR_TARGETS, LINECITE_BUDGET), comment and blank lines
# included, may hold any of the nine characters other than LF that str.splitlines() ends a line on: CR, VT, FF,
# FS, GS, RS, NEL, LS, PS. The scan is on BYTES (os.environb), for their UTF-8 encodings, so it does not depend on
# the locale; UTF-8 is self-synchronising, so those byte strings stand only where a UTF-8 reader sees the
# characters (a lone invalid byte such as 0x85 is no line break to any UTF-8 reader, and is not judged). A hit is
# an ERROR, one line per table line, naming the characters, the table and the line of that table (counted from
# 1), with the line as ascii() prints it; it is judged before anything is measured. The default document mode
# reads no pin table, so it does not judge them.
_BRK = ((b"\r", 0x0D), (b"\x0b", 0x0B), (b"\x0c", 0x0C), (b"\x1c", 0x1C), (b"\x1d", 0x1D), (b"\x1e", 0x1E),
        (b"\xc2\x85", 0x85), (b"\xe2\x80\xa8", 0x2028), (b"\xe2\x80\xa9", 0x2029))
_brk_hits = []
for _tab, _key in (("ALL", b"PINS"), ("TARGET", b"TPINS"), ("CONTENT", b"CPINS"), ("ANCHOR_TARGETS", b"ATGT"),
                   ("LINECITE_BUDGET", b"LCB")):
    for _n, _r in enumerate(os.environb.get(_key, b"").split(b"\n"), 1):
        _hit = sorted(cp for bs, cp in _BRK if bs in _r)
        if _hit:
            _brk_hits.append("ERROR table line holds a line break other than LF (%s; %s table, line %d of the table): %s"
                             % ("+".join("U+%04X" % c for c in _hit), _tab, _n,
                                ascii(_r.decode("utf-8", "backslashreplace"))))
if _brk_hits:
    for _s in _brk_hits:
        print(_s)
    sys.exit(0)
try:
    os.chdir(root)
except OSError as e:
    print("ERROR cannot enter %s: %s" % (root, e)); sys.exit(0)

# (Q-1316) What this run reads from git must not depend on the caller's git configuration. Measured before:
# with diff.interHunkContext set, two -U0 hunks were joined and an unmoved citation between them read as inside
# a rewritten hunk, so leg A did not fail it (a PASS where the answer is FAIL); with a diff.orderFile that names
# no file every diff failed (ERROR); and another diff algorithm, or the indent heuristic switched off, maps a
# line of repeated text to a different new line. These four are set for every call, to git's own defaults.
# (Colour is switched off where it bites: the file list, below.) LIMIT: these are the settings a search found;
# the gate still reads the caller's other configuration, and the repository's own.
_GITC = ["-c", "diff.orderFile=/dev/null", "-c", "diff.interHunkContext=0", "-c", "diff.algorithm=myers",
         "-c", "diff.indentHeuristic=true"]
def git(args):
    r = subprocess.run(["git"] + _GITC + args, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return (r.returncode, r.stdout.decode("utf-8", "replace"))

rc, _ = git(["rev-parse", "--is-inside-work-tree"])
if rc != 0:
    print("ERROR %s is not a git work tree" % root); sys.exit(0)
try:
    open("solve.c", encoding="utf-8", errors="replace").close()
except OSError as e:
    print("ERROR unreadable solve.c: %s" % e); sys.exit(0)

# ---- targets (Q-791) ------------------------------------------------------------------------
# Plain --all-files reads `solve.c:N` only. --all-targets reads `<file>:N` for EVERY tracked file,
# resolving the cited name against `git ls-files`: an exact tracked path; else the path taken
# relative to the citing file's directory; else the unique tracked file whose path ends in
# `/<name>`; else, among several, the one in the citing file's own directory. A name that
# resolves to nothing (a private-repo file, a host:port, `e.g:`) is counted as `unresolved`; one
# that resolves to several is counted as `ambiguous`. Both counts are printed, never silent.
rc, lsf = git(["ls-files", "-z"])
if rc != 0:     # G5c (Codex, gpt-6-astra, F05-011#18): a failed enumeration is not a smaller target set
    print("ERROR git ls-files failed (rc=%d) -- the tracked-file set is unknown" % rc); sys.exit(0)
tracked = [x for x in lsf.split("\0") if x]
# (F05-011#19) every byte this run READS is recorded as a git blob id, so the tree id printed beside
# the verdict is checked against what was measured, not only against the tree before measuring.
_read_blobs = {}
def note_read(path, b):
    _read_blobs[path] = hashlib.sha1(b"blob %d\0" % len(b) + b).hexdigest()
def read_text(path):
    b = open(path, "rb").read()
    note_read(path, b)
    return b.decode("utf-8", "replace")
# (F05-011#8) a tracked file with no extension (SHA256SUMS, lean-toolchain) is a target too.
# The names come from the index AND from BASE (Codex CX-35W-F, Fable triage G5c #7): a file deleted from
# the index (`git rm LICENSE`) is still a citation, and one that now dangles -- counted, not dropped.
_ext_names = set(tracked)
if git(["rev-parse", "--verify", "-q", base + "^{tree}"])[0] == 0:
    _rcb, _lsb = git(["ls-tree", "-r", "--name-only", "-z", base])
    if _rcb != 0:
        print("ERROR git ls-tree %s failed (rc=%d) -- the BASE file set is unknown" % (base, _rcb)); sys.exit(0)
    _ext_names |= set(x for x in _lsb.split("\0") if x)
EXTLESS = sorted({os.path.basename(x) for x in _ext_names if "." not in os.path.basename(x)}, key=len, reverse=True)
tracked_set = set(tracked)
by_base = defaultdict(list)
for x in tracked:
    by_base[os.path.basename(x)].append(x)
# Under --all-targets a mined candidate that is the name of a tracked file (`SOLVE_SUMMARY`,
# `tr12_repro.sh`, `CITATIONS`) is how prose POINTS at a document, never what sits on the cited
# line; left in, it lands on any line that mentions the other file and fails on every other one.
bases = set(by_base)
stems = {os.path.splitext(b)[0] for b in by_base if len(os.path.splitext(b)[0]) >= 5}
_res = {}
def resolve_in(name, citer, tset, bbase):
    n = name[2:] if name.startswith("./") else name
    if n in tset:
        return n
    rel = os.path.normpath(os.path.join(os.path.dirname(citer), n))
    if rel in tset:
        return rel
    c = [x for x in bbase.get(os.path.basename(n), []) if x.endswith("/" + n)]
    if len(c) == 1:
        return c[0]
    if len(c) > 1:
        same = [x for x in c if os.path.dirname(x) == os.path.dirname(citer)]
        return same[0] if len(same) == 1 else "?ambiguous"
    return None
def resolve(name, citer):
    k = (name, os.path.dirname(citer))
    if k not in _res:
        _res[k] = resolve_in(name, citer, tracked_set, by_base)
    return _res[k]
base_tracked, base_by_base = None, defaultdict(list)
dangling, unreadable = [], []

_tsrc = {}
def tsrc(t):
    """(lines, text) of a target, or None when it is unreadable or binary."""
    if t not in _tsrc:
        try:
            b = open(t, "rb").read()
            note_read(t, b)
            _tsrc[t] = None if b"\0" in b[:65536] else (b.decode("utf-8", "replace").split("\n"),
                                                       b.decode("utf-8", "replace"))
        except OSError:
            _tsrc[t] = "UNREADABLE"    # (F05-011#1) a tracked target that cannot be read is a FAILURE
    return None if _tsrc[t] == "UNREADABLE" else _tsrc[t]
def is_unreadable(t):
    tsrc(t)
    return _tsrc.get(t) == "UNREADABLE"

# ---- the citation grammar -------------------------------------------------------------------
# `solve.c:N`, `solve.c:N-M` (en dash too, and the abbreviated `:19133-19151`), and a bare `:N`
# continuation, which belongs to the most recent `<name>.<ext>:N` citation on the same line and
# counts only when that one is solve.c ("(solve.c:39415, :42587)", "solve.c:24147/:24778").
# (F05-011#9) any run of spaces around the range dash; (F05-011#8, --all-targets) an extensionless
# tracked name (SHA256SUMS, lean-toolchain) is a file name too.
_XL = ("|(?:[\\w\\-./]*/)?(?:%s)" % "|".join(re.escape(x) for x in EXTLESS)) if (EXTLESS and os.environ["ALLT"] == "1") else ""
TOK = re.compile(
    r'(?P<file>(?<![\w.\-])(?:[\w\-./]*[\w\-]\.[A-Za-z]{1,5}' + _XL + r')):(?P<a>[0-9]+)(?:\s*[-–]\s*(?P<b>[0-9]+))?(?!\d|\.\d)'
    r'|(?:(?<=[\s(`,/;])|^):(?P<ca>[0-9]+)(?:\s*[-–]\s*(?P<cb>[0-9]+))?(?!\d|\.\d|:)')
# (Q-1299, Codex Q1288-R2-8) the four NUMBER groups are [0-9], not \d: in Python \d also matches a digit of
# another script (U+0661), and the file list below is found with an ASCII-digit search, so such a number was
# read as a line in a file that also held an ASCII citation and not read at all in a file that did not. It is
# now a citation in neither. The look-aheads keep \d: a number glued to ANY digit is not that number.
SHA = r'(?=[0-9a-f]*[a-f])(?=[0-9a-f]*[0-9])[0-9a-f]{7,40}'
REVSTEP = r'(?:[~^][~^0-9]*)?'      # (Q-1299) the ^ and ~ steps that may follow a commit id: ff804bb0^, 5c29683f~2
TGT = r'[\w./-]+\.[A-Za-z]{1,5}' if allt else r'solve\.c'
LINE_EXCL = [
    ("codex-id",  re.compile(r'Codex v\d+\S*\s+`?' + TGT + ':')),
    ("rev-pin",   re.compile(r'(?:\bat|@)\s*`?(?:HEAD\s+)?' + SHA + r'\b')),
    ("dated-row", re.compile(r'^\s*\|\s*\**\s*(?:v\d+(?:\.\d+)+|\d{4}-\d{2}-\d{2})\b'
                             r'|\t[^\t]*\b(?:Retracted|Added|Corrected|Withdrawn)\s+\d{4}-\d{2}-\d{2}')),
]
# (Q-1299, Codex Q1288-R1-5) the three ledgers are matched WHOLE (\Z): as a prefix, a tracked
# documentation/HISTORY.md.example.md or documentation/CORRECTIONS.md.new was skipped unread. reports/evidence/ is a
# directory and stays a prefix.
EXCL_PATH = re.compile(r'^(?:documentation/(?:CORRECTIONS|HISTORY)\.md\Z|documentation/CORRECTIONS_INVENTORY\.tsv\Z|reports/evidence/)')

def span(a, b):
    a = int(a)
    if b is None:
        return a, a
    bs = b; b = int(b)
    if b < a and len(bs) < len(str(a)):          # abbreviated range: 18858-76 -> 18858-18876
        b = int(str(a)[:len(str(a)) - len(bs)] + bs)
    return min(a, b), max(a, b)

excluded = Counter()
implied_n = Counter()      # bare `(:N)` citations whose file was IMPLIED: [True] = self, [False] = context
def is_target(t):
    return t is not None and not t.startswith("?") and (allt or t == "solve.c")
FNAME = re.compile(r'(?<![\w.\-])([\w\-./]*[\w\-]\.(?:c|h|py|sh|md|tsv|txt|json|lean|pin))(?![\w])')
def implied(line, pos, citer, prev):
    """--all-targets only: the file a bare `(:N)` / `` `:N` `` with no `<file>:N` before it on its
    line refers to. The last resolvable file NAME earlier on the same line ("<gate> uses this
    idiom (:N)"); else the last `<file>:N` CITATION in the preceding lines of the same
    paragraph (up to 15, never across a blank line) (a comment block continues a citation chain across its wrap: a file-qualified
    number ends one line and a bare parenthesised one opens the next); else the citing file
    ITSELF -- the self-reference shape ("fixed next door (:N)" in the battery), which Q-791 found
    stale and which no grammar read. A mere file NAME on an earlier line does not count: prose
    names files it is not citing, and measured, that rule mis-assigned self-references."""
    names = [m.group(1) for m in FNAME.finditer(line[:pos])]
    if names:                    # the LAST name wins; if it resolves to nothing, neither does this
        return resolve(names[-1], citer)
    for text in prev:
        # (Q-1299, Codex Q1288-R1-6) the line above is read through the same rewrite as the citing line: a head
        # written as a markdown link or a backticked name is a `<file>:N` citation there too. Read raw, it was
        # not, and the wrapped bare number fell through to the citing file itself.
        files = [m.group("file") for m in TOK.finditer(normalise(text, citer)) if m.group("file") is not None]
        if files:
            return resolve(files[-1], citer)
    return citer
# A revision pin excludes only the citation it is written against (within 40 characters either
# side), not every citation on the line (Q-791): one `solve.py:N@<sha>` inside a long table row
# must not hide that row's live `solve.c:N` citations. MEASURED on the batch 1-8 tree: the plain
# --all-files counts are unchanged by this narrowing (238 / 218 checked / 18 stale / rev-pin 3).
REVPIN = dict(LINE_EXCL)["rev-pin"]
CLAUSE_END = re.compile(r'(?<=[.!?])\s+|\s\|\s')    # (Q-1299) see the window in cites()
# A Codex batch finding locator -- `(BATCH A03 row 22, SPECIFICATION.md:173)`, `(batch 11 row 6,
# DEVELOPMENT.md:47 + ...)`, `Codex A01 row 32 (PROJECT_OVERVIEW.md:96/:105)` -- possibly wrapped onto
# the next line, names the line in CODEX'S snapshot: an identifier, like `Codex v2 solve.c:N` above.
BATCHROW = re.compile(r'(?:\((?:BATCH|batch) A?\d+ row \d+,|\bCodex A\d+ row \d+ \()[^)]*$')
BTFILE = re.compile(r'`([^`\s]+\.[A-Za-z]{1,5})`:(?=\d)')
MDLINK = re.compile(r'\[[^\]\n]*\]\(`?([^)\s#`]+\.[A-Za-z]{1,5})`?\):(?=\d)')
def normalise(line, citer):
    """The link and backtick rewrite, in one place (Q-1299): cites() reads the citing line through it and
    implied() reads the lines above through it, so both see the same citations."""
    if allt:     # a markdown link glued to its line number, `[CITATIONS.md](CITATIONS.md):<N>`, is the
        # same citation: read it as one -- and a link destination is RELATIVE TO THE CITING DOCUMENT
        # (F05-011#16), so it is rewritten to that tracked path when there is one, never left bare for
        # a root-level homonym to win.
        # (Q-1288) the example above is written with <N>, not a number: with digits it is itself a live citation
        # of whatever tracked file bears that name, now or later.
        def _mdl(m):
            rel = os.path.normpath(os.path.join(os.path.dirname(citer), m.group(1)))
            return " " + (rel if rel in tracked_set else m.group(1)) + ":"
        line = MDLINK.sub(_mdl, line)
        line = BTFILE.sub(lambda m: " " + m.group(1) + ":", line)   # so is a backticked name, `x.out`:14
    return line
def cites(line, citer, prev=(), quiet=False):
    """(target, lo, hi, text) for every live citation on the line; exclusions counted."""
    line = normalise(line, citer)
    out, cur, seen, pinned = [], None, False, False; out_pos = []
    # (F05-011#7) `git show <rev>:<path>` on a line pins THAT path's citations on the line to <rev>,
    # and no other target's: a live citation into another file on the same line is still judged.
    _shown = set()
    # (Q-1299, Codex Q1288-R1-7) the revision must be a COMMIT ID, alone or with ^ and ~ steps: `git show HEAD:F`
    # and `git show main:F` name whatever is there today, so they pin nothing and no longer exclude.
    for gm in re.finditer(r'\b' + SHA + REVSTEP + r':([\w./-]+\.[A-Za-z]{1,5})', line):
        _shown.add(resolve(gm.group(1), citer) if allt else
                   ("solve.c" if gm.group(1).endswith("solve.c") else gm.group(1)))
    for m in TOK.finditer(line):
        if m.group("file") is not None:
            seen = True          # a file-qualified number, resolvable or not, owns what follows it
            pinned = False
        elif allt and pinned:    # `HISTORY.md:<N>@<commit id>, :<M>, :<K>` -- the continuations are read
            excluded["rev-inherit"] += 1; continue      # at the revision their head names, not HEAD
        if (allt and not seen and m.group("file") is None
                and (line[max(0, m.start() - 1):m.start()] in ("(", "`")
                     or re.search(r'\b(?:at|see) $', line[max(0, m.start() - 4):m.start()]))):
            cur = implied(line, m.start(), citer, list(prev))
            seen = True
        if m.group("file") is not None:
            f = m.group("file")
            if allt:
                cur = resolve(f, citer)
                if cur is None and base_tracked is not None and \
                        resolve_in(f, citer, base_tracked, base_by_base) not in (None, "?ambiguous"):
                    # (F05-011#2) the name was tracked at BASE and is not now: its citation dangles
                    if not quiet:
                        dangling.append("%s %s" % (citer, m.group(0).strip()))
                    continue
                if cur is None:
                    excluded["unresolved"] += 1
                elif cur == "?ambiguous":
                    excluded["ambiguous"] += 1
            else:
                cur = "solve.c" if (f == "solve.c" or f.endswith("/solve.c")) else f
            if not is_target(cur):
                continue
            if re.search(r'\b' + SHA + REVSTEP + r':$', line[:m.start()]) or cur in _shown:
                excluded["git-show"] += 1; pinned = True; continue
            # A compiler diagnostic quoted verbatim (`solve.c:13150:1: warning: ...`) names the line in
            # the tree THAT build compiled, not HEAD: a record like CORRECTIONS.md, never re-pinned.
            if re.match(r':\d+:\s?(?:fatal error|error|warning|note):', line[m.end():]):
                excluded["compiler-diag"] += 1; continue
            lo, hi = span(m.group("a"), m.group("b"))
        else:
            if not is_target(cur):
                continue
            lo, hi = span(m.group("ca"), m.group("cb"))
        if (BATCHROW.search(line[:m.start()])
                or (prev and BATCHROW.search(prev[0]) and ")" not in line[:m.start()])):
            excluded["codex-batch"] += 1; continue
        # (Q-1299, Codex Q1288-R1-7) the glued form is `<file>:N@<commit id>`. A bare `@`, `@HEAD` or `@main` after
        # the number names no fixed tree and no longer excludes; neither does an `@` before the file name.
        if re.match(r'@`?' + SHA + r'\b', line[m.end():]):
            excluded["at-N"] += 1; pinned = m.group("file") is not None; continue
        if allt and is_unreadable(cur):
            if not quiet:
                unreadable.append("%s %s [%s]" % (citer, m.group(0).strip(), cur))
            continue
        if allt and tsrc(cur) is None:
            excluded["binary-target"] += 1; continue
        # (F05-011#7) a pin GLUED to another citation (`helper.py:1@<sha>`) is that citation's own
        # revision, not a neighbour's: it is removed from the window before the pin is looked for.
        # Stripped on BOTH sides (Codex CX-35W-F, Fable triage G5c #4): a FOLLOWING citation's glued pin
        # (`solve.c:10; helper.py:1@<sha>`) is that citation's revision too, not this one's. This
        # citation's own glued pin was already excluded as at-N above, so the right side cannot touch it.
        # (Q-1299, Codex Q1288-R1-7) and the window stops at the end of the citation's own clause: a sentence end
        # (. ! or ? then a space) or a table-cell bar. A revision named in the NEXT sentence or the next cell is
        # another statement's, and used to exclude a live citation that stood within 40 characters of it.
        _glued = r'\d@`?' + SHA
        _lw = CLAUSE_END.split(re.sub(_glued, '', line[max(0, m.start() - 40):m.start()]))[-1]
        _rw = CLAUSE_END.split(re.sub(_glued, '', line[m.end():m.end() + 40]))[0]
        _win = _lw + line[m.start():m.end()] + _rw
        if REVPIN.search(_win):
            excluded["rev-pin"] += 1; pinned = m.group("file") is not None; continue
        out.append((cur, lo, hi, m.group(0).strip())); out_pos.append(m.start())
        if m.group("file") is None and not re.search(r'[\w\-]\.[A-Za-z]{1,5}:\d', line[:m.start()]):
            implied_n[cur == citer] += 1
            if os.environ.get("CITGATE_PINROWS") == "1" and not quiet:   # audit trail: which file each bare :N was read as
                sys.stderr.write("PINROW\tIMPLIED\t%s -> %s\t%s\n" % (citer, cur, m.group(0).strip()))
    if out:
        for cls, rx in LINE_EXCL:
            if cls == "rev-pin":
                continue         # judged per citation above
            if cls == "codex-id":
                # (FV2-G3a; Codex gpt-6-astra F05-011#4) scoped to the citation the match CONTAINS: a
                # `Codex v3 solve.c:12:` id on a line used to drop every other citation of that line
                # from validation, so a stale `solve.c:999` beside it was never checked. dated-row stays
                # line-wide: it is a property of the row, not of one citation.
                # the id's citation may continue with glued ranges (`Codex v2 solve.c:10395-10461/:27118-:27381`):
                # the excluded span runs to the end of that digit/dash/colon/separator run.
                spans = [(mm.start(), mm.end() + len(re.match(r'[\d\-\u2013:/,; ]*', line[mm.end():]).group(0)))
                         for mm in rx.finditer(line)]
                keep = [k for k, p in enumerate(out_pos) if not any(a <= p <= b for a, b in spans)]
                excluded[cls] += len(out) - len(keep)
                out = [out[k] for k in keep]; out_pos = [out_pos[k] for k in keep]
                if not out:
                    return []
                continue
            if rx.search(line):
                excluded[cls] += len(out); return []
    return out

# ---- the population: tracked text files that carry a solve.c:N ------------------------------
# (F05-011#6) -z: a path git would quote (`"b\303\244d.md"`) is read as the path it is.
_pat = r"\.[A-Za-z]{1,5}`?\)?:[0-9]|[(`]:[0-9]" if allt else r"solve\.c:[0-9]"
if allt and EXTLESS:
    _pat += "|(" + "|".join(re.escape(x) for x in EXTLESS) + "):[0-9]"
# (Q-1299, Codex Q1288-R1-8) --text, and binary judged HERE by content. `git grep -I` also skipped a file that an
# attribute calls binary (`-diff`, `binary`, in .gitattributes or in the caller's own attributes file), so one
# attribute line hid a tracked text file. The content rule is git's own: a NUL byte in the first 8000 bytes.
# (Q-1316) --no-color: with the caller's color.ui=always the names came back wrapped in colour codes (ERROR).
rc, out = git(["grep", "--text", "--no-color", "-l", "-z", "-E", _pat])
if rc not in (0, 1):
    print("ERROR git grep failed (rc=%d)" % rc); sys.exit(0)
files = []
for p in out.split("\0"):
    if not p:
        continue
    if EXCL_PATH.search(p):
        excluded["path"] += 1; continue
    try:
        with open(p, "rb") as _fh:
            if b"\0" in _fh.read(8000):
                excluded["binary-file"] += 1; continue
    except OSError:
        pass                     # left in: the read below names an unreadable citing file as an ERROR
    files.append(p)

# ---- LEG A: the shift map ---------------------------------------------------------------------
# One map per changed TARGET (solve.c alone without --all-targets). `thunks[t]` is t's hunk list.
thunks, legA_note, changed = {}, "", set()
# A TREE is accepted as well as a commit (Q-793 lane, 2026-09-25): assembly checks each batch against the previous
# batch's `git write-tree`, which is a tree with no commit around it. `git diff` and `git show
# <tree>:<path>` both take one.
rc, _ = git(["rev-parse", "--verify", "-q", base + "^{tree}"])
based = rc == 0
if rc != 0:
    if base_explicit:
        print("ERROR base ref %r does not resolve to a commit or a tree" % base); sys.exit(0)
    legA_note = "base %s unresolvable -- leg A measured nothing" % base
else:
    rc, names = git(["diff", "--name-only", "-z", "--no-renames", base])
    if rc != 0:
        print("ERROR git diff --name-only %s failed" % base); sys.exit(0)
    changed = set(x for x in names.split("\0") if x)
    rc, bl = git(["ls-tree", "-r", "-z", "--name-only", base])
    if rc != 0:
        print("ERROR git ls-tree %s failed" % base); sys.exit(0)
    base_tracked = set(x for x in bl.split("\0") if x)
    for x in base_tracked:
        base_by_base[os.path.basename(x)].append(x)
    for t in sorted(changed if allt else {"solve.c"} & changed):
        # --text (F05-011#10): a `-diff` attribute must not turn a changed text target into
        # "Binary files differ" with no hunks, which read as "nothing moved"
        rc, d = git(["diff", "--text", "-U0", "--no-color", "--no-ext-diff", "--no-renames", base, "--", t])
        if rc != 0:
            print("ERROR git diff %s -- %s failed" % (base, t)); sys.exit(0)
        h = [tuple(int(x) if x != '' else 1 for x in hh) for hh in
             re.findall(r'^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@', d, re.M)]
        if h:
            thunks[t] = h
    if not thunks:
        legA_note = ("no tracked file is" if allt else "solve.c is not") + \
                    " changed against %s -- nothing moved, leg A vacuous" % base
hunks = bool(thunks)

def lmap(n, t):
    """old line n of target t -> new line, or None when n lies inside a rewritten hunk."""
    delta = 0
    for os_, ol, ns, nl in thunks.get(t, ()):
        if ol == 0:                      # pure insertion AFTER old line os_
            if n <= os_: return n + delta
            delta += nl
        else:
            if n < os_: return n + delta
            if n < os_ + ol: return None
            delta += nl - ol
    return n + delta

def candidates(line, tname="solve.c"):
    out = set()
    for m in re.finditer(r'`([^`\n]{1,120})`', line):
        frag = m.group(1)
        for w in re.findall(r'--[a-z0-9][a-z0-9-]{2,}|[A-Za-z_][A-Za-z0-9_]*', frag):
            if w.startswith("--") or (len(w) >= 5 and ("_" in w or w.isupper()
                                                      or re.search(r'[a-z][A-Z]', w))):
                out.add(w)
        f = frag.strip()
        if (len(f) >= 6 and not re.search(r'solve\.c:\d', f) and not re.fullmatch(r'[:\d\s,\-–]+', f)
                and not re.fullmatch(r'[\w./-]+\.(?:c|h|md|py|sh|tsv|txt|json)', f)):   # not a bare file name
            out.add(f)                   # a verbatim code fragment: `argc < 5`, `total_fail == 0`
    out |= set(re.findall(r'"([^"\n]{6,80})"', line))
    out |= set(re.findall(r'"([^"\n]{12,80})$', line, re.M))    # a quoted literal the line wrap cut open
    out |= set(re.findall(r'\b(SOLVE_[A-Z0-9_]{2,})\b', line))
    out |= set(re.findall(r'(?<![\w-])(--[a-z0-9][a-z0-9-]{2,})', line))
    out |= {w for w in re.findall(r'\b([A-Za-z][A-Za-z0-9]*_[A-Za-z0-9_]+)\b', line) if len(w) >= 5}
    out |= set(re.findall(r'(?<![\w])(_[a-z][a-z0-9]*(?:_[a-z0-9]+)*_)(?![\w])', line))   # `_merged_`
    out |= set(re.findall(r'\b((?=[0-9a-f]*[a-f])(?=[0-9a-f]*\d)[0-9a-f]{8,64})\b', line))  # a sha literal
    # A trailing `_` marks a wildcard stem (`SOLVE_` for SOLVE_*), never a symbol -- unless the name
    # also STARTS with one, which is the `_merged_` directory-name shape.
    stem = os.path.splitext(os.path.basename(tname))[0]
    # (F05-011#15) a basename is a pointer, never an anchor; a bare STEM is dropped only where the
    # text uses it AS a file name (with an extension or a path separator after it), so adding an
    # unrelated `widget_total.py` cannot erase the identifier `widget_total`.
    def _as_file(w):
        return re.search(r'(?<![\w.-])' + re.escape(w) + r'(?:\.[A-Za-z]{1,5}\b|/)', line) is not None
    _code = re.search(r'\.(?:c|h|py|sh|lean)$', tname) is not None
    return {w for w in out if w != stem and w != "solve" and "solve.c:" not in w
            and not (allt and (w in bases or (w in stems and (_as_file(w) or not _code))))
            and not re.search(re.escape(os.path.basename(tname)) + r':\d', w)
            and (not w.endswith("_") or w.startswith("_"))}

def context(lines, li, ismd):
    """The citing line plus its paragraph neighbours (<= 3 lines each way, never across a blank
    line). Hard-wrapped prose puts the symbol on the line BEFORE the number as often as on the
    same line (`...\n  `long long fail_c1 ...` (`solve.c:44432-44433`)`), and a comment block in a
    script is one sentence spread over several `#` lines. A markdown TABLE ROW is its own unit:
    the next row is a different claim, so a table row takes no neighbours; nor does a heading."""
    line = lines[li - 1]
    if line.lstrip().startswith("|"):
        return line
    out = [line]
    for step in (-1, 1):
        j = li - 1 + step
        while 0 <= j < len(lines) and abs(j - (li - 1)) <= 3:
            t = lines[j]
            if not t.strip() or t.lstrip().startswith("|") or (ismd and re.match(r'#{1,6} ', t)):
                break
            out.append(t); j += step
    return "\n".join(out)

# ---- LEG B scope and matching (the batch 7-10 review, S1/S3 class, 2026-09-25) --------------------
# * `.tsv` is in scope. A registry row's NOTE cell carries citations (RETRACTED_PHRASES.tsv,
#   DOC_GATE_*_OPEN.tsv) and no leg read them: DOC_GATE_EMITTED_SURFACE_OPEN.tsv:50 sat on a `}` for
#   a whole batch. Anchors are mined from the ONE cell that carries the citation -- the other
#   columns (a retracted phrase, a key, an allow-list) are different claims from the note's.
# * RARITY RULE for `.sh` targets. A script repeats its own vocabulary (`awk`, `ARTDIR`, `row_begin`,
#   a variable) on hundreds of lines, so under the +-2 window some mined word lands BY CHANCE; the
#   review found two stale `tr12_repro.sh` citations green that way. An anchor that occurs on more
#   than RARE (3) lines of a .sh target now counts only when it is on the cited span itself; a rare
#   one keeps the +-2 slack. MEASURED (see DEVELOPMENT.md, CITATION_LINE_GATE): the chance-landing
#   rate of deliberately shifted .sh citations falls, and no unshifted citation turned stale.
#   CITGATE_SH_TIGHT=0 restores the old rule; it exists to reproduce that measurement.
# * CITGATE_PROBE_SHIFT=k adds k to every leg-B citation before judging it. It is the POSITIVE
#   CONTROL for the leg: with k != 0 almost every checkable citation must go stale, and the ones
#   that do not are the leg's chance landings. Never set it in a gate run.
LEGB = re.compile(r'\.(?:md|py|sh|tsv)$')
# * COMMENT RULE (Q-1141, 2026-11-15). A `<file>:N` pointer in a COMMENT of the doc gates
#   (scripts/doc_gates.sh and scripts/doc_gates.d/) usually names its subject in words, not in a
#   backticked identifier, so the miner finds no anchor and leg B used to count it as uncheckable and
#   move on. MEASURED on d64d5595 (--all-files --all-targets): 45 such comment pointers, 21 of them
#   stale. Most recorded a past tree (a pre-fix line, a measurement) and now carry that revision as
#   `<file>:N@<sha>`; the rest were re-pointed by content. An unanchored comment pointer in that scope
#   is now a FAIL unless an ATTESTED pin (key `-`, content-hashed, below) vouches for it, so it gets the
#   stale check a prose pointer gets: the pin stops matching when the cited lines move or change, and
#   the gate fails until a person re-reads it. Pointers that LAND or are stale by anchor are judged by
#   leg B as before; code lines and other scripts are unchanged.
CMT_SCOPE = re.compile(r'^scripts/doc_gates(?:\.sh$|\.d/[^/]+\.sh$)')
SH_TIGHT = os.environ.get("CITGATE_SH_TIGHT", "1")
RARE = 3
PROBE = int(os.environ.get("CITGATE_PROBE_SHIFT", "0") or 0)
_hasrx = {}
def has(text, c):
    """(F05-011#4) c occurs in text as a whole token: an identifier-like edge of c must not run on
    into a longer name (good_anchor is not inside good_anchor_backup); a punctuation edge (`n=`) may."""
    if c not in text:
        return False
    rx = _hasrx.get(c)
    if rx is None:
        # Whole-token matching is for NAMES -- an identifier or a --flag. A verbatim code fragment, a
        # quoted literal, a sha prefix (`403f7202`) and an underscore-framed stem (`_merged_`) are
        # matched as written, as before. A name that STARTS with `_` (`_good_anchor`) is a name too
        # (Codex CX-35W-F, Fable triage G5c #5); only a stem that ENDS in `_` keeps substring matching.
        if re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*[A-Za-z0-9]', c) and not re.fullmatch(r'[0-9a-f]{7,64}', c):
            rx = re.compile(r'(?<![A-Za-z0-9_])' + re.escape(c) + r'(?![A-Za-z0-9_])')
        elif re.fullmatch(r'--[a-z0-9][a-z0-9-]*', c):
            rx = re.compile(r'(?<![\w-])' + re.escape(c) + r'(?![\w-])')
        else:
            rx = re.compile(re.escape(c))
        _hasrx[c] = rx
    return rx.search(text) is not None
_occ = {}
def occ(t, c):
    if (t, c) not in _occ:
        _occ[(t, c)] = sum(1 for l in tsrc(t)[0] if has(l, c))
    return _occ[(t, c)]

def tsv_cell(line, t):
    for cell in line.split("\t"):
        if t in cell:
            return cell
    return line

def chash(src, lo, hi):
    """Q-793: the content hash a pin carries -- 12 hex of sha256 over the cited lines lo..hi of the
    target (trailing blanks stripped). A pinned citation whose target CONTENT changes, for any
    reason (a shift, an edit of the cited code, a repin to another line), no longer matches its pin."""
    body = "\n".join(x.rstrip() for x in src[lo - 1:hi]) if 1 <= lo and hi <= len(src) else "<out-of-range>"
    return hashlib.sha256(body.encode("utf-8", "replace")).hexdigest()[:12]

# * CONTENT RULE (Q-572; advisory 2026-10-01, BLOCKING since batch 32, 2026-10-02). The rarity rule
#   above binds .sh targets only, so for a .c, .py, .md or .tsv target a COMMON anchor (on more than
#   RARE lines of the target) two lines OFF the cited span still lands. JUDGE_B_WEAK records, for each
#   landing, whether it would ALSO land with the rarity rule applied to every target (a common anchor
#   must be on the cited span itself). A landing that holds only under the old rule is CONTENT-WEAK:
#   printed, and a VERDICT FAIL unless a person has read it against its cited lines and listed it in
#   CONTENT_PINS with a reason. MEASURED on public main 38feb643 + batch 31 (--all-files --all-targets):
#   24 content-weak landings. Five were wrong and were repaired in batch 32 (an off-by-one into solve.c,
#   an off-by-one into roae.py, an off-by-two example in this script, a DEPLOYMENT.md line 17 lines from
#   the sentence it was cited for, and a red-test citation of a PAST tree that lacked its revision pin).
#   The other 19 are correct -- the cited line bears the claim while the mined anchor sits on a
#   neighbouring line (a `def` under its flag, a guard under its function name, a hard-wrapped
#   sentence), or the claim is that a value is PRINTED -- and are the CONTENT_PINS rows. The rule
#   prints CITATION_CONTENT_RULE=PASS|FAIL beside CITATION_LINE_GATE, which it also moves.
#   A COMMON anchor that is on the cited span only as an ARGUMENT of a print call (outside the call's
#   string literals) is content-weak too: that line mentions the symbol, it does not bear a claim
#   about it. That is Q-572's worked example -- a citation of "the read loop bounded by n_records"
#   that landed on `printf("... records=%lld\n", vpath, n_records);`, not on `while (done < n_records)`.
#   A print line cited for what it PRINTS names a token inside the literal and is unaffected; one
#   cited because it prints a named VARIABLE is flagged, and after review is a CONTENT_PINS row.
JUDGE_B_WEAK = [False]
_PRINT_CALL = re.compile(r'\b(?:f?printf|snprintf|fputs|puts|print)\s*\(')
_STRLIT = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'')
def print_arg_only(tg, c, line, before=()):
    # (F05-011#14) a print call wrapped over several lines is ONE call: with `printf("records=%lld\n",`
    # on one line and `n_records);` on the next, the next line is a print argument too. `before` is
    # the up-to-3 preceding target lines, nearest first.
    if not re.search(r'\.(?:c|h|py)$', tg):
        return False
    if _PRINT_CALL.search(line):
        return has(_STRLIT.sub("", line), c)
    seq = list(before)
    for k in range(len(seq)):
        chunk = list(reversed(seq[:k + 1]))            # farthest first
        m = None
        for m in _PRINT_CALL.finditer(chunk[0]):
            pass
        if m is None:
            continue
        body = _STRLIT.sub("", chunk[0][m.end():] + "\n".join(chunk[1:]))
        return body.count("(") + 1 > body.count(")") and has(_STRLIT.sub("", line), c)
    return False
def borne(tg, c, src, lo, hi):
    """c is on the cited span itself and not only as a print-call argument (the up-to-3 lines above each
    cited line are passed so a wrapped call is seen, F05-011#14)."""
    return any(has(l, c) and not print_arg_only(tg, c, l, src[max(0, k - 4):k - 1][::-1])
               for k, l in enumerate(src[max(0, lo - 1):max(0, hi)], max(1, lo)))
def judge_b(tg, lo, hi, ctx, heading, ismd, local=None):
    """Leg B on one citation -> (state, key, anchors); state is lands | stale | unchk."""
    src, srctext = tsrc(tg)
    if lo + PROBE < 1 or hi + PROBE > len(src):
        # (F05-011#8/#9) a line the target does not have is stale whatever the sentence names
        return "stale", "<out-of-range>", ["<out-of-range>"]
    raw = (candidates(local, tg) if local is not None
           else candidates(ctx, tg) | (candidates(heading, tg) if ismd else set()))
    cands = {c for c in raw if has(srctext, c)}
    if not cands:
        # (F05-011#3) an anchor the cited BASE span carried and the target no longer contains at all
        # is a citation whose subject was deleted -- stale, not uncheckable.
        bs = base_src(tg) if (based and tg in changed) else None
        gone = sorted(c for c in raw if bs is not None and 1 <= lo and hi <= len(bs)
                      and any(has(l, c) for l in bs[lo - 1:hi]))
        if gone:
            return "stale", gone[0], gone
        return "unchk", None, []
    lo, hi = lo + PROBE, hi + PROBE
    win, core = src[max(0, lo - 3):max(0, hi + 2)], src[max(0, lo - 1):max(0, hi)]
    hit = strict = False
    for c in cands:
        if any(has(l, c) for l in win):
            if occ(tg, c) <= RARE or borne(tg, c, src, lo, hi):
                strict = True            # Q-572 content rule: rare, or BORNE by the cited span itself
            if (SH_TIGHT != "0" and tg.endswith(".sh") and occ(tg, c) > RARE
                    and not any(has(l, c) for l in core)):
                continue                 # a common word two lines off is chance, not a landing
            hit = True
    JUDGE_B_WEAK[0] = hit and not strict
    if lo < 1 or hi > len(src) or not hit:
        return "stale", sorted(cands)[0], sorted(cands)
    return "lands", sorted(cands)[0], sorted(cands)

# ---- LEG A2: an EDITED citing line (the batch 7-10 review, S1, 2026-09-25) -----------------------
# Leg A reads only a citing line the change left byte-identical. A citation that is repinned and
# then re-staled INSIDE ONE push range (batch 9 repinned a tr12_repro.sh citation to line 2467,
# batch 10 moved the code 162 lines, the citing line was edited in between) is invisible to it. Leg A2 takes
# every citation on a line the range DID change, finds that line's counterpart at BASE (the most
# similar line of its own diff hunk that carries a citation, similarity >= 0.5), and pairs each new
# citation with the base's citations of the SAME target. The new number is accepted when it is
#   (1) FOLLOWED   -- map(old) through the target's base->head line map, i.e. it moved with the code;
#   (2) MOVED-WITH -- the cited base lines, verbatim (trailing blanks aside, >= 8 characters), are the
#                     new cited lines: the code was moved by a rewrite the map cannot see through;
#   (3) ANCHORED   -- leg B checks it and it LANDS (rarity rule included), or it is leg-B stale and
#                     matched by a content-hashed pin, which is a reviewed attestation of that content.
# Anything else is a REPIN failure: the number changed to something neither the line map nor the
# target's content explains. A citation with no base counterpart (a new line, a new target) is
# FRESH and left to leg B. The leg needs a base; like leg A it is vacuous on a clean tree at HEAD.
_bsrc = {}
def base_src(t):
    if t not in _bsrc:
        rc, bt = git(["show", "%s:%s" % (base, t)])
        if rc != 0 and base_tracked is not None and t in base_tracked:
            # (F05-011#11) a path that EXISTS at BASE and cannot be read there is not a new file
            print("ERROR cannot read %s at base %s (rc=%d) -- legs A2/B cannot be judged" % (t, base, rc)); sys.exit(0)
        _bsrc[t] = bt.split("\n") if rc == 0 else None
    return _bsrc[t]

_chunks = {}
def hunks_of(p):
    if p in thunks:
        return thunks[p]
    if p not in _chunks:
        rc, d = git(["diff", "--text", "-U0", "--no-color", "--no-ext-diff", "--no-renames", base, "--", p])
        _chunks[p] = [tuple(int(x) if x != '' else 1 for x in hh) for hh in
                      re.findall(r'^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@', d, re.M)] if rc == 0 else []
    return _chunks[p]

CITEISH = re.compile(r'\.[A-Za-z]{1,5}`?\)?:\d|[(`\s]:\d')
def counterpart(p, li, line):
    """The base line number this edited line replaced, or None (a new line)."""
    bl = base_src(p)
    if bl is None:
        return None
    for os_, ol, ns, nl in hunks_of(p):
        if nl and ns <= li < ns + nl:
            best, bj = 0.0, None
            for j in range(os_ - 1, os_ - 1 + ol if ol else os_ - 1):
                o = bl[j] if 0 <= j < len(bl) else ""
                if not CITEISH.search(o):
                    continue
                sm = difflib.SequenceMatcher(None, line, o, autojunk=False)
                if sm.real_quick_ratio() < 0.5 or sm.quick_ratio() < 0.5:
                    continue
                r = sm.ratio()
                if r > best:
                    best, bj = r, j
            return bj + 1 if bj is not None and best >= 0.5 else None
    return None

def moved_with(bs, a, b, hs, lo, hi):
    if b - a != hi - lo or a < 1 or lo < 1 or b > len(bs) or hi > len(hs):
        return False
    x = "\n".join(s.strip() for s in bs[a - 1:b])
    return len(re.sub(r'\s', '', x)) >= 8 and x == "\n".join(s.strip() for s in hs[lo - 1:hi])

shift, inhunk, stale, cited = [], [], [], set()
weak = []   # Q-572: leg-B landings that fail the content rule (blocking unless in CONTENT_PINS)
# Q-1287: where each citation's cited span is, by citation, for the PINLOC lines (never from a pin's note)
stale_span, weak_span, cite_at = [], [], defaultdict(list)
pend, a2 = [], Counter()
# (Codex CX-35W-F, Fable triage G5c #6) the one-to-one pairing holds ACROSS the new lines of a hunk:
# one consumption list per hunk (loose path) and per old line (similarity path), kept for the run,
# so a second new line cannot re-use an old citation the first one already took.
_a2_avail = {}
bstate, sh_ck, sh_st, att_seen = {}, Counter(), Counter(), Counter()
anc_at = defaultdict(list)
cunchk = []   # Q-1141: unanchored citations on doc-gate comment lines
totA = totB = checked = 0
for p in files:
    try:
        lines = read_text(p).split("\n")
    except OSError as e:     # (F05-011#1) a citing file git lists and this run cannot read: measured nothing
        print("ERROR cannot read citing file %s: %s" % (p, e)); sys.exit(0)
    base_lines = None
    if based and p in changed:
        rc, bt = git(["show", "%s:%s" % (base, p)])
        if rc != 0 and p in base_tracked:
            # (F05-011#11) an existing BASE document that cannot be read is not a new document
            print("ERROR cannot read %s at base %s (rc=%d) -- leg A2 cannot be judged" % (p, base, rc)); sys.exit(0)
        base_lines = Counter(bt.split("\n")) if rc == 0 else Counter()
    heading, isb, ismd, istsv = "", bool(LEGB.search(p)), p.endswith(".md"), p.endswith(".tsv")
    for li, line in enumerate(lines, 1):
        if ismd and line.startswith("#"):
            heading = line
        prev = []
        j = li - 2
        while j >= 0 and len(prev) < 15 and lines[j].strip():
            prev.append(lines[j]); j -= 1
        cs_line = cites(line, p, prev)
        if not cs_line:
            continue
        # LEG A (a citing line this change left byte-identical)
        if base_lines is None or base_lines[line] > 0:
            for tg, lo, hi, t in (cs_line if hunks else ()):
                totA += 1
                ml, mh = lmap(lo, tg), lmap(hi, tg)
                tt = t if tg == "solve.c" else "%s [%s]" % (t, tg)
                if ml is None or mh is None:
                    inhunk.append("%s:%d %s" % (p, li, tt))
                elif ml != lo or mh != hi:
                    shift.append("%s:%d %s -> map %s" % (p, li, tt, ml if lo == hi else "%d-%d" % (ml, mh)))
        # LEG A2 (a citing line this change edited)
        else:
            oli = counterpart(p, li, line)
            olds, loose = [], False
            bl = base_src(p)
            def _olds_at(k):
                oprev, j = [], k - 2
                while j >= 0 and len(oprev) < 15 and bl[j].strip():
                    oprev.append(bl[j]); j -= 1
                ex0, im0 = excluded.copy(), implied_n.copy()
                r = cites(bl[k - 1], p, oprev, quiet=True)
                excluded.clear(); excluded.update(ex0); implied_n.clear(); implied_n.update(im0)
                return r
            avail = []
            if oli is not None:
                _key = ("old", p, oli)
                if _key not in _a2_avail:
                    _a2_avail[_key] = list(_olds_at(oli))
                avail = _a2_avail[_key]
            elif bl is not None:
                # (F05-011#13) a rewording below the similarity bar is still an EDIT when the hunk's old
                # side cited the same target at the same number: that number did not move with its code.
                for os_, ol, ns, nl in hunks_of(p):
                    if nl and ns <= li < ns + nl:
                        _key = ("hunk", p, os_, ol, ns, nl)
                        if _key not in _a2_avail:
                            olds = []
                            for k in range(os_, os_ + ol):
                                if 1 <= k <= len(bl) and CITEISH.search(bl[k - 1]):
                                    olds += _olds_at(k)
                            _a2_avail[_key] = olds
                        avail = _a2_avail[_key]
                loose = True
            # (F05-011#12) the pairing is ONE-TO-ONE: an old citation explains at most one new one --
            # within a line and, through _a2_avail, across the lines that share its hunk or old line
            for tg, lo, hi, t in cs_line:
                prior = [(a, b) for tg0, a, b, _ in avail if tg0 == tg]
                if loose:
                    prior = [(a, b) for a, b in prior if (a, b) == (lo, hi)]
                if not prior:
                    a2["fresh"] += 1; continue
                a2["edited"] += 1
                def _take(ab):
                    for i, o in enumerate(avail):
                        if o[0] == tg and (o[1], o[2]) == ab:
                            del avail[i]; return
                fol = [(a, b) for a, b in prior if lmap(a, tg) == lo and lmap(b, tg) == hi]
                if fol:
                    _take(fol[0]); a2["followed"] += 1; continue
                bs = base_src(tg)
                mw = [(a, b) for a, b in prior if bs is not None and moved_with(bs, a, b, tsrc(tg)[0], lo, hi)]
                if mw:
                    _take(mw[0]); a2["moved-with"] += 1; continue
                pend.append((p, li, t, tg, lo, hi, prior))
        # LEG B
        # (F05-011#5) when a line cites the same target from more than one CLAUSE (split at `;` and at
        # a sentence-ending `. `) and every such clause names its own anchor, each citation is judged on
        # its own clause's anchors, so two references cannot trade destinations and pass on each
        # other's identifiers. Citations that share a clause share its anchors.
        _local = {}
        if isb and not (istsv and not line.lstrip().startswith("#")):
            _mask = re.sub(r'`[^`]*`', lambda m2: " " * len(m2.group(0)), line)   # a `;` inside code does not cut
            _cuts = [0] + [m2.end() for m2 in re.finditer(r';|\.\s', _mask)] + [len(line) + 1]
            _pos, _where = 0, []
            for tg, lo, hi, t in cs_line:
                k = line.find(t, _pos)
                if k < 0:
                    _where = None; break
                ci = max(i for i, c0 in enumerate(_cuts) if c0 <= k)
                _where.append((tg, lo, hi, t, ci)); _pos = k + len(t)
            if _where:
                for tg in {x[0] for x in _where}:
                    mine = [x for x in _where if x[0] == tg]
                    cls = sorted({x[4] for x in mine})
                    if len(cls) < 2:
                        continue
                    seg = {ci: line[_cuts[ci]:_cuts[ci + 1]] for ci in cls}
                    if all({c for c in candidates(seg[ci], tg) if has(tsrc(tg)[1], c)} for ci in cls):
                        for x in mine:
                            _local[x[:4]] = seg[x[4]]
        for tg, lo, hi, t in cs_line:
            h = chash(tsrc(tg)[0], lo, hi)
            att_seen[(p, tg, h)] += 1    # every citation, so an attested pin means the same in both modes
            anc_at[(p, tg)].append((li, t))    # (Q-1288) the anchor rule counts exactly these
            cite_at[(p, tg, h)].append((li, lo, hi))
            if not isb:                  # outside leg B's scope: only an ATTESTED pin can vouch for it
                bstate[(p, li, tg, lo, hi)] = ("unchk", None, h)
                continue
            totB += 1
            cited.add(tg)
            if istsv and not line.lstrip().startswith("#"):
                ctx = tsv_cell(line, t)
            else:
                ctx = context(lines, li, ismd)
            _lk = _local.get((tg, lo, hi, t))
            st, key, cands = judge_b(tg, lo, hi, ctx, heading, ismd, _lk)
            bstate[(p, li, tg, lo, hi)] = (st, key, h)
            if st == "lands" and JUDGE_B_WEAK[0]:
                weak.append((p, li, t, tg, cands, key, h)); weak_span.append((lo, hi))
            if st == "unchk":
                if CMT_SCOPE.match(p) and line.lstrip().startswith("#"):
                    cunchk.append((p, li, t, tg, h))    # the comment rule (Q-1141), judged below
                continue
            checked += 1
            sh_ck[tg.endswith(".sh")] += 1
            if st == "stale":
                stale.append((p, tg, li, t, key, cands, h)); stale_span.append((lo, hi))
                sh_st[tg.endswith(".sh")] += 1

# Pins are keyed (citing file, target, anchor key, target content hash) -- Q-793. The solve.c table
# has 4 columns (file TAB key TAB hash TAB reason; its target is solve.c); the --all-targets table
# has 5 (file TAB target TAB key TAB hash TAB reason). The hash is chash() of the cited span.
pins, pinned_keys = Counter(), Counter()
for raw, ncol in ((pins_raw, 4), (tpins_raw if allt else "", 5)):
    for r in raw.split("\n"):
        if not r.strip() or r.lstrip().startswith("#"):
            continue
        f = r.split("\t")
        if len(f) < ncol or not f[ncol - 1].strip() or not re.fullmatch(r'[0-9a-f]{12}', f[ncol - 2]):
            print("ERROR malformed pin row (need %s TAB <12-hex content hash> TAB reason): %r"
                  % ("file TAB key" if ncol == 4 else "file TAB target TAB key", r)); sys.exit(0)
        k = (f[0], "solve.c", f[1], f[2]) if ncol == 4 else (f[0], f[1], f[2], f[3])
        pins[k] += 1
        pinned_keys[k[:3]] += 1

# Q-572 content pins: <citing file> TAB <target> TAB <hash> TAB <reason>, one row per
# reviewed content-weak landing. Without --all-targets only the solve.c rows are in scope (leg B
# reads no other target there), so the exactness check below is judged on the same population.
cpins = Counter()
for r in cpins_raw.split("\n"):
    if not r.strip() or r.lstrip().startswith("#"):
        continue
    f = r.split("\t")
    if len(f) < 4 or not f[3].strip() or not re.fullmatch(r'[0-9a-f]{12}', f[2]):
        print("ERROR malformed content pin row (need file TAB target TAB <12-hex content hash> "
              "TAB reason): %r" % r); sys.exit(0)
    if allt or f[1] == "solve.c":
        cpins[(f[0], f[1], f[2])] += 1

# Q-1288 THE ANCHOR RULE (see ANCHOR_TARGETS above): read only under --all-targets. One row per (citing file,
# target); a malformed row is an ERROR, as for the pin tables.
anc_t, budget, anc_rows = [], {}, []
if allt:
    anc_t = [x.strip() for x in os.environ.get("ATGT", "").split("\n") if x.strip() and not x.lstrip().startswith("#")]
    for r in os.environ.get("LCB", "").split("\n"):
        if not r.strip() or r.lstrip().startswith("#"):
            continue
        f = r.split("\t")
        if (len(f) < 4 or not f[0] or f[1] not in anc_t or not re.fullmatch(r'[0-9]+', f[2]) or int(f[2]) < 1
                or not "\t".join(f[3:]).strip() or (f[0], f[1]) in budget):
            print("ERROR malformed LINECITE_BUDGET row (need citing file TAB anchor target TAB count >= 1 TAB reason, "
                  "one row per citing file and target): %r" % r); sys.exit(0)
        budget[(f[0], f[1])] = f[2]            # the count as written; compared as a number below
        anc_rows.append((f[0], f[1], "\t".join(f[3:])))

if totB == 0 or checked == 0:
    print("ERROR leg B found %d citation(s), %d checkable -- measured nothing" % (totB, checked)); sys.exit(0)

seen = Counter((p, tg, k, h) for p, tg, _, _, k, _, h in stale)
repin = []
for p, li, t, tg, lo, hi, prior in pend:
    st, k, h = bstate.get((p, li, tg, lo, hi), ("unchk", None, None))
    if st == "lands":
        a2["anchored"] += 1; continue
    if st == "stale" and pins[(p, tg, k, h)] >= seen[(p, tg, k, h)]:
        a2["pinned"] += 1; continue
    if pins[(p, tg, "-", h)] > 0:
        a2["attested"] += 1; continue
    tt = t if tg == "solve.c" else "%s [%s]" % (t, tg)
    mp = ", ".join((str(a) if a == b else "%d-%d" % (a, b)) + " -> map " +
                   ("inhunk" if lmap(a, tg) is None or lmap(b, tg) is None else
                    str(lmap(a, tg)) if a == b else "%d-%d" % (lmap(a, tg), lmap(b, tg))) for a, b in prior)
    repin.append("%s:%d %s was %s; leg B: %s" % (p, li, tt, mp,
                 {"unchk": "no anchor", "stale": "stale"}.get(st, st)))
    if os.environ.get("CITGATE_PINROWS") == "1":
        sys.stderr.write("PINROW\t%s\t%s\t%s\t%s\t%s:%d %s\n" % (p, tg, "-" if st == "unchk" else k, h, p, li, t))

print(("COUNT all-targets cited-targets=%d implied-self=%d implied-context=%d\n"
       % (len(cited), implied_n[True], implied_n[False]) if allt else "")
      + "COUNT files=%d legB total=%d checked=%d stale=%d uncheckable=%d pinned=%d"
      % (len(files), totB, checked, len(stale), totB - checked, sum(pins.values())))
print("COUNT legB .sh-targets checked=%d stale=%d; other targets checked=%d stale=%d%s"
      % (sh_ck[True], sh_st[True], sh_ck[False], sh_st[False],
         "" if SH_TIGHT != "0" else " (rarity rule OFF)") + (" PROBE-SHIFT=%+d" % PROBE if PROBE else ""))
print("COUNT excluded " + (" ".join("%s=%d" % kv for kv in sorted(excluded.items())) or "none"))
if legA_note:
    print("COUNT legA " + legA_note)
else:
    print("COUNT legA base=%s files-moved=%d hunks=%d unmoved-citations=%d shifted=%d inhunk=%d"
          % (base, len(thunks), sum(len(v) for v in thunks.values()), totA, len(shift), len(inhunk)))
if based and changed:
    print("COUNT legA2 edited=%d fresh=%d followed=%d moved-with=%d anchored=%d pinned=%d attested=%d repin=%d"
          % (a2["edited"], a2["fresh"], a2["followed"], a2["moved-with"], a2["anchored"], a2["pinned"],
             a2["attested"], len(repin)))
wseen = Counter((p, tg, h) for p, _, _, tg, _, _, h in weak)
wnew = sorted(k for k in wseen if wseen[k] > cpins[k])
wgone = sorted(k for k in cpins if wseen[k] < cpins[k])
print("COUNT content-rule (Q-572) weak=%d reviewed-pins=%d new=%d pins-unmatched=%d"
      % (len(weak), sum(cpins.values()), sum(wseen[k] - cpins[k] for k in wnew), len(wgone)))
for p, li, t, tg, cs, k, h in weak:
    print("%s %s:%d %s%s names %s" % ("WEAK" if wseen[(p, tg, h)] <= cpins[(p, tg, h)] else "NEWWEAK",
                                      p, li, t, "" if tg == "solve.c" else " [%s]" % tg, ",".join(cs[:4])))
    if os.environ.get("CITGATE_PINROWS") == "1":      # a CONTENT_PINS row, key verbatim
        sys.stderr.write("CPINROW\t%s\t%s\t%s\t%s:%d %s (anchor %s)\n" % (p, tg, h, p, li, t, k))
for k in wgone:
    print("WEAKGONE %s -> %s #%s" % k)
print("CONTENTRULE %s" % ("FAIL" if wnew or wgone else "PASS"))
cbad = [x for x in cunchk if pins[(x[0], x[3], "-", x[4])] == 0]
print("COUNT comment-rule (Q-1141) doc-gate comment citations unanchored=%d attested=%d unvouched=%d"
      % (len(cunchk), len(cunchk) - len(cbad), len(cbad)))
for p, li, t, tg, h in cbad:
    print("UNVOUCHED %s:%d %s [%s] names no anchor and no attested pin vouches for it" % (p, li, t, tg))
    if os.environ.get("CITGATE_PINROWS") == "1":      # an ATTESTED row to fill in after reading the cited lines
        sys.stderr.write("PINROW\t%s\t%s\t-\t%s\t%s:%d %s\n" % (p, tg, h, p, li, t))
# Q-1287 (2026-12): a pin's note says WHAT the pinned text is, never WHERE. The hash is the check; the
# gate works out where each pinned text stands from the citation it matched in this run and prints one
# PINLOC line per pin row and matched citation. A note that stores a line number in any of four forms is a FAIL,
# in every row of all three tables, in both --all-files modes (with or without --all-targets: the rule
# is about the table text). The default document mode does not read the pin tables, so it does not judge
# the notes and prints no PINLOC line. Limit: a number with none of these markers ("at 525", "row 525")
# is not judged. tests.py TestQ1287PinNotes restates the four forms with its own code.
# (Codex 2026-12-14, unit A finding 5) B1 also reads `line no. N`, `line #N`, `line: N`; B4 reads one digit
# and any run of spaces (`L9`, `L 9`, `ln.  525`), and not a flag such as `-l 4`.
NOTE_FORMS = (("B1", re.compile(r'(?i)\blines?(?:\s*(?:no|nr|num|number)\b\.?)?[\s#:]*\d')), ("B2", re.compile(r':\d')),
              ("B3", re.compile(r'\d\s*(?:->|→|=>)\s*\d')), ("B4", re.compile(r'(?i)(?<![\w-])(?:ln|l)\.?\s*#?\d')))
pin_rows, note_bad = [], []
for tab, raw, ncol in (("ALL", pins_raw, 4), ("TARGET", tpins_raw, 5), ("CONTENT", cpins_raw, 4)):
    for r in raw.split("\n"):
        if not r.strip() or r.lstrip().startswith("#"):
            continue
        f = r.split("\t")
        note = "\t".join(f[ncol - 1:]) if len(f) >= ncol else r
        if tab == "ALL":
            row = (f[0], "solve.c", f[1] if len(f) > 1 else "", f[2] if len(f) > 2 else "", True)
        elif tab == "TARGET":
            row = (f[0], f[1] if len(f) > 1 else "", f[2] if len(f) > 2 else "", f[3] if len(f) > 3 else "", allt)
        else:
            tg0 = f[1] if len(f) > 1 else ""
            row = (f[0], tg0, None, f[2] if len(f) > 2 else "", allt or tg0 == "solve.c")
        forms = [nm for nm, rx in NOTE_FORMS if rx.search(note)]
        if forms:
            note_bad.append("pin note stores a line number (%s row for %s -> %s #%s, form %s): the hash is the "
                            "check; say what the pinned text is, not where" % (tab, row[0], row[1], row[3], "+".join(forms)))
        pin_rows.append((tab,) + row + (note,))
_st_at, _wk_at = defaultdict(list), defaultdict(list)
for (p, tg, li, t, k, cs, h), (lo, hi) in zip(stale, stale_span):
    _st_at[(p, tg, k, h)].append((li, lo, hi))
for (p, li, t, tg, cs, k, h), (lo, hi) in zip(weak, weak_span):
    _wk_at[(p, tg, h)].append((li, lo, hi))
# (Codex 2026-12-14, unit A finding 2) one PINLOC line per ROW AND CITATION. Rows that share a key (citing
# file, target, anchor key, hash) are taken in table order and the citations they matched in line order, with
# every occurrence kept, and paired one to one: each row prints under its own note, and a citation that stands
# twice prints twice. An attested row (key -) vouches for every citation of its content, so citations beyond
# the rows print under the last row of the key. A row left without a citation is counted and FAILs below.
_grp = defaultdict(list)
for tab, p, tg, k, h, scope, note in pin_rows:
    if scope:
        _grp[("C", p, tg, None, h) if tab == "CONTENT" else ("P", p, tg, k, h)].append((tab, note))
pinloc, no_pinloc, _n_rows = [], [], 0
for (_kind, p, tg, k, h), _rows in _grp.items():      # insertion order: the table order of each key's first row
    _n_rows += len(_rows)
    at = sorted(_wk_at[(p, tg, h)] if _kind == "C" else cite_at[(p, tg, h)] if k == "-" else _st_at[(p, tg, k, h)])
    _n = len(at) if (k == "-" and len(at) > len(_rows)) else min(len(at), len(_rows))
    for _j in range(_n):
        (li, lo, hi), (tab, note) = at[_j], _rows[min(_j, len(_rows) - 1)]
        pinloc.append("PINLOC %s %s:%d -> %s:%s #%s %s" % (tab, p, li, tg, lo if lo == hi else "%d-%d" % (lo, hi), h, note[:60]))
    for tab, note in _rows[len(at):]:
        no_pinloc.append("%s %s->%s#%s" % (tab, p, tg, h))
print("COUNT pinloc=%d pin-rows=%d rows-without-pinloc=%d" % (len(pinloc), _n_rows, len(no_pinloc)))
for s in pinloc:
    print(s)
for s in shift:
    print("SHIFT " + s)
for s in inhunk:
    print("INHUNK " + s)
for s in repin:
    print("REPIN " + s)
hashes_of = defaultdict(list)
for k in pins:
    hashes_of[k[:3]].append(k[3])
for p, tg, li, t, k, cs, h in stale:
    ok = seen[(p, tg, k, h)] <= pins[(p, tg, k, h)]
    moved = "" if ok or not hashes_of[(p, tg, k)] else \
        " -- PINNED CONTENT CHANGED (pin %s, target now %s)" % ("/".join(sorted(set(hashes_of[(p, tg, k)]))), h)
    print("%s %s:%d %s%s names %s%s" % ("OPEN" if ok else "NEW", p, li, t,
                                        "" if tg == "solve.c" else " [%s]" % tg, ",".join(cs[:4]), moved))
    if os.environ.get("CITGATE_PINROWS") == "1":      # a pin-table row, key verbatim (keys may hold commas)
        sys.stderr.write("PINROW\t%s\t%s\t%s\t%s\t%s:%d %s\n" % (p, tg, k, h, p, li, t))
# (F05-011#19) the bytes measured, held to HEAD's blobs: the shell names a tree only when they agree
_rcl, _lt = git(["ls-tree", "-r", "-z", "HEAD"])
_head_blob = {}
for _row in _lt.split("\0"):
    if "\t" in _row:
        _meta, _path = _row.split("\t", 1)
        _head_blob[_path] = _meta.split()[2]
_mism = sorted(x for x, h in _read_blobs.items() if _head_blob.get(x) != h)
print("MEASURED_BYTES_EQUAL_HEAD %s %d" % ("NO" if (_rcl != 0 or _mism) else "YES", len(_read_blobs)))
# Q-1288: the anchor rule. The live count of line citations per (citing file, anchor target) equals the row.
anc_bad = []
if allt:
    for f0, f1, note in anc_rows:      # the budget's reasons are notes too (Q-1287): what, never where
        forms = [nm for nm, rx in NOTE_FORMS if rx.search(note)]
        if forms:
            note_bad.append("budget reason stores a line number (LINECITE_BUDGET row for %s -> %s, form %s): say what "
                            "each pointer points at, not where" % (f0, f1, "+".join(forms)))
    live_t = [x for x in anc_t if x in tracked_set]
    seen_f = {k: v for k, v in anc_at.items() if k[1] in live_t}
    for k in sorted(set(seen_f) | {k for k in budget if k[1] in live_t}):
        n, b = len(seen_f.get(k, ())), int(budget.get(k, "0"))
        if n > b:
            anc_bad.append("anchor rule (Q-1288): %s cites %s by line number %d time(s), above its LINECITE_BUDGET row "
                           "(%s) -- point at the entry's anchor instead, %s#<id>, or revision-pin a record of a past "
                           "tree, <file>:N@<sha>: %s" % (k[0], k[1], n, b if k in budget else "no row",
                                                       os.path.basename(k[1]),
                                                       ", ".join("%s:%d %s" % (k[0], li, t) for li, t in seen_f[k])))
        elif n < b:
            anc_bad.append("anchor rule (Q-1288): %s cites %s by line number %d time(s), below its LINECITE_BUDGET row "
                           "(%d) -- the budget only goes down: lower or drop the row" % (k[0], k[1], n, b))
    print("COUNT anchor-rule targets=%d files=%d line-cites=%d budget=%d"
          % (len(live_t), len([k for k in seen_f if seen_f[k]]), sum(len(v) for v in seen_f.values()),
             sum(int(budget[k]) for k in budget if k[1] in live_t)))
bad = list(note_bad) + anc_bad
if no_pinloc:
    bad.append("PINLOC: %d pin row(s) in scope matched no citation in this run, so no line says where their "
               "pinned text stands: " % len(no_pinloc) + ", ".join(no_pinloc[:8]))
if dangling:
    bad.append("%d citation(s) name a file tracked at BASE and removed since (F05-011#2): %s"
               % (len(dangling), "; ".join(dangling[:6])))
if unreadable:
    bad.append("%d citation(s) name a tracked target this run could not read (F05-011#1): %s"
               % (len(unreadable), "; ".join(unreadable[:6])))
if shift:
    bad.append("leg A: %d citation(s) left behind by a %s shift" % (len(shift), "target-file" if allt else "solve.c"))
if repin:
    bad.append("leg A2: %d edited citation(s) now name a line that neither the line map nor the "
               "target's content explains" % len(repin))
new = sorted(k for k in seen if seen[k] > pins[k])
gone = sorted(k for k in pins if k[2] != "-" and seen[k] < pins[k])
gone_att = sorted(k for k in pins if k[2] == "-" and att_seen[(k[0], k[1], k[3])] < pins[k])
if new:
    bad.append("leg B: stale citation(s) beyond the pin: " + ", ".join("%s->%s[%s]#%s" % k for k in new))
if gone:
    bad.append("leg B: pinned stale citation(s) no longer stale at the pinned content -- TIGHTEN or "
               "RE-HASH the pin: " + ", ".join("%s->%s[%s]#%s" % k for k in gone))
if gone_att:
    bad.append("leg A2: attested pin(s) match no unanchored citation at that content -- the citation "
               "moved or its target changed; RE-CHECK and re-hash, or drop: "
               + ", ".join("%s->%s#%s" % (k[0], k[1], k[3]) for k in gone_att))
if cbad:
    bad.append("comment rule (Q-1141): %d doc-gate comment citation(s) name no anchor and are not vouched for "
               "by an attested pin (read the cited lines; re-point, revision-pin as <file>:N@<sha>, or attest): "
               % len(cbad) + ", ".join("%s:%d %s" % (p, li, t) for p, li, t, _, _ in cbad[:6]))
if wnew:
    bad.append("content rule (Q-572): %d citation(s) land only on a common anchor off the cited span, or "
               "on a print argument, and are not in the reviewed CONTENT_PINS: "
               % sum(wseen[k] - cpins[k] for k in wnew) + ", ".join("%s->%s#%s" % k for k in wnew))
if wgone:
    bad.append("content rule (Q-572): reviewed content pin(s) match no content-weak landing at that "
               "content -- the citation was repaired or its target changed; RE-CHECK and re-hash, or drop: "
               + ", ".join("%s->%s#%s" % k for k in wgone))
if bad:
    for b in bad:
        print("VERDICT FAIL " + b)
else:
    print("VERDICT PASS leg A %s; leg A2 %d repin; leg B %d stale, all pinned exactly"
          % ("vacuous" if legA_note else "0 shifted", len(repin), len(stale)))
PYEOF
}

# NEVER pipe a producer into `grep -q` under `set -o pipefail`: grep -q exits at the first match,
# SIGPIPEs the producer, the pipeline status becomes 141, and a MATCH reads as NO MATCH. Capture
# to a file first, then match the file.
OUT=$(mktemp); trap 'rm -f "$OUT"' EXIT

# The producer's exit status is part of the verdict (Codex, gpt-6-astra, F05-011#17): a run that
# printed `VERDICT PASS` and then failed, timed out or was killed is ERROR, never PASS.
verdict_of() { # $1..$4 -> echoes PASS|FAIL|ERROR
  _run "$1" "$2" "$3" "$4" >"$OUT" 2>&1; local _prc=$?
  if [ "$_prc" -ne 0 ]; then echo "ERROR the checker exited $_prc after its output" >>"$OUT"; echo ERROR
  elif grep -q '^ERROR ' "$OUT"; then echo ERROR
  elif [ "$(grep -c '^VERDICT ' "$OUT")" -eq 1 ] && grep -q '^VERDICT PASS ' "$OUT"; then echo PASS
  else echo FAIL; fi
}

verdict_all() { # $1 root $2 base $3 base-explicit $4 pins [$5 all-targets $6 target pins $7 content pins] -> PASS|FAIL|ERROR
  _run_all "$1" "$2" "$3" "$4" "${5:-}" "${6:-}" "${7:-}" >"$OUT" 2>&1; local _prc=$?
  if [ "$_prc" -ne 0 ]; then echo "ERROR the checker exited $_prc after its output" >>"$OUT"; echo ERROR
  elif grep -q '^ERROR ' "$OUT"; then echo ERROR
  elif grep -q '^VERDICT PASS ' "$OUT" && ! grep -q '^VERDICT FAIL ' "$OUT"; then echo PASS
  else echo FAIL; fi
}
print_all() { # the --all-files report; a run that printed no verdict at all (a crash) shows its tail
  sed -n 's/^COUNT /  [cite] /p;s/^WEAK /  [weak-reviewed] /p;s/^NEWWEAK /  [NEW-weak] /p;s/^WEAKGONE /  [weak-pin-unmatched] /p;s/^SHIFT /  [SHIFT] /p;s/^INHUNK /  [inhunk] /p;s/^REPIN /  [REPIN] /p;s/^NEW /  [NEW] /p;s/^UNVOUCHED /  [UNVOUCHED] /p;s/^OPEN /  [open] /p;s/^VERDICT FAIL /  [FAIL] /p;s/^VERDICT PASS /  [ok] /p;s/^ERROR /  [ERROR] /p;/^PINROW\t/p;/^CPINROW\t/p;/^PINLOC /p' "$OUT"
  grep -q '^VERDICT \|^ERROR ' "$OUT" || tail -5 "$OUT" | sed 's/^/  [crash] /'
}

# Only the documented invocations run (Codex, gpt-6-astra, F05-011#20): an unknown or misspelt first
# argument (`--all-targets` alone, `--all-file`, a lone `--base`) used to fall through to the default
# one-document check and print its PASS for a narrower population than the caller asked for.
case "${1:-}" in
  ""|--selftest|--all-files) ;;
  *) echo "  [ERROR] usage: $0 [--selftest | --all-files [--all-targets] [--base REF]] (got '$1')"
     echo "CITATION_LINE_GATE=ERROR"; exit 41 ;;
esac
[ "${1:-}" = "--selftest" ] && [ $# -gt 1 ] && { echo "  [ERROR] --selftest takes no arguments"; echo "CITATION_LINE_GATE=ERROR"; exit 41; }

if [ "${1:-}" = "--selftest" ]; then
  # RED-TEST IN BOTH DIRECTIONS. The isolating case is ONE DIGIT of ONE citation: legs A and B
  # share byte-identical source and doc except that B's citation says 4 where A's says 3. If the
  # gate cannot tell those apart it is checking nothing, and a wrong line number is exactly the
  # defect it exists to catch.
  W=$(mktemp -d); trap 'rm -f "$OUT"; rm -rf "$W"' EXIT
  # Q-1314 and Q-1316 (Fable, claude-fable-5-2; 2026-12-22; round 2 after Codex gpt-6.3-astra R1): every git
  # call below, in a fixture or in the checker, reads only the throwaway repositories under $W and no
  # configuration but theirs. An inherited repository selector (GIT_DIR, GIT_WORK_TREE, GIT_INDEX_FILE and the
  # rest, from a hook or a rebase exec step) used to send the fixture calls into the caller's repository; a
  # reviewer's own ignore rules or commit signing used to turn the self-test red. So: $W must be a real
  # directory (taken by its physical path); every GIT_* shell variable is unset (selectors and injected `-c`
  # settings alike); global and system configuration are not read, nor the default ignore and attributes
  # files under XDG_CONFIG_HOME, nor $HOME (an empty one under $W, for a git older than 2.32 that has no
  # GIT_CONFIG_GLOBAL); repository discovery stops at $W; and if any of that did not take (a read-only name
  # from a start-up file) nothing is measured. Each fixture call goes through fx_git; a fixture repository is
  # made without templates and must be its own top level, else nothing is measured either. No inherited
  # CITGATE_* control reaches a leg (Q-1314 R1-8): the legs set the ones they need. Limit: this resets the git
  # environment it inherits; it does not defend against a caller that replaces git, python3 or bash start-up
  # (BASH_ENV, an exported function), which runs before the script's first line.
  { [ -n "$W" ] && [ -d "$W" ] && W=$(CDPATH= cd -- "$W" && pwd -P) && [ -n "$W" ]; } \
    || { echo "  [gate] fixture: mktemp -d gave no usable work directory -- nothing measured"; echo "CITATION_LINE_GATE=ERROR"; exit 41; }
  for _v in "${!GIT_@}"; do unset -v "$_v"; done   # (quoted: a start-up IFS cannot split the names; no completion builtin needed)
  _left=; mkdir -p "$W/home" && export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_ATTR_NOSYSTEM=1 \
    XDG_CONFIG_HOME="$W/no-xdg" HOME="$W/home" GIT_CEILING_DIRECTORIES="$W" || _left=" (mkdir or export failed)"
  for _v in "${!GIT_@}"; do case $_v in GIT_ATTR_NOSYSTEM|GIT_CEILING_DIRECTORIES|GIT_CONFIG_GLOBAL|GIT_CONFIG_NOSYSTEM) ;; *) _left="$_left $_v" ;; esac; done
  [ -z "$_left" ] || { echo "  [gate] fixture: the git environment could not be reset:$_left -- nothing measured"; echo "CITATION_LINE_GATE=ERROR"; exit 41; }
  for _v in "${!CITGATE_@}"; do unset -v "$_v"; done   # (Q-1314 R1-8) no inherited checker control, e.g. CITGATE_SH_TIGHT or CITGATE_PROBE_SHIFT
  fx_git() { local _r=$1; shift   # the one fixture git wrapper; $1 is the fixture repository
    git -C "$_r" -c user.name=selftest -c user.email=selftest@invalid -c commit.gpgSign=false -c tag.gpgSign=false \
        -c core.hooksPath=/dev/null -c core.excludesFile=/dev/null "$@"; }
  fx() { local _r=$1; shift        # quiet; init without templates, add with -f; a failed step is a fixture line, never silent
    case ${1:-} in add) set -- add -f "${@:2}" ;; init) set -- init --template= "${@:2}" ;; esac
    if fx_git "$_r" "$@" >/dev/null 2>&1; then
      [ "$1" != init ] || [ "$(fx_git "$_r" rev-parse --show-toplevel 2>/dev/null)" = "$_r" ] \
        || { echo "  [gate] fixture: 'git $*' left ${_r##*/} not its own top level -- nothing measured"; echo "CITATION_LINE_GATE=ERROR"; exit 41; }
    elif [ "$1" = init ]; then echo "  [gate] fixture: 'git $*' failed in ${_r##*/} -- nothing measured"; echo "CITATION_LINE_GATE=ERROR"; exit 41
    else echo "  [gate] fixture: 'git $*' failed in ${_r##*/} -- the legs after it measured another tree"; rc=1; fi; }
  printf 'int a;\nint b;\nstatic int sub_ckpt_interval_sec = 60;\nint c;\n' >"$W/s.c"
  # (The line number is a printf ARGUMENT so this file does not itself carry a literal citation
  # for --all-files to read against the real solve.c.)
  printf 'Row: `SOLVE_CKPT_INTERVAL` is `sub_ckpt_interval_sec` (solve.c:%d).\n' 3 >"$W/a.md"
  printf 'Row: `SOLVE_CKPT_INTERVAL` is `sub_ckpt_interval_sec` (solve.c:%d).\n' 4 >"$W/b.md"
  printf 'No citations here at all.\n' >"$W/c.md"
  rc=0
  a=$(verdict_of "$W/a.md" "$W/s.c" 0 "")           # lands  -> PASS
  b=$(verdict_of "$W/b.md" "$W/s.c" 0 "")           # off by one line -> FAIL
  c=$(verdict_of "$W/c.md" "$W/s.c" 0 "")           # measured nothing -> ERROR
  d=$(verdict_of "$W/b.md" "$W/s.c" 1 "sub_ckpt_interval_sec")  # same defect, pinned -> PASS
  [ "$a" = PASS  ] || { echo "  [gate] leg A (correct citation) gave $a, want PASS"; rc=1; }
  [ "$b" = FAIL  ] || { echo "  [gate] leg B (citation +1 line) gave $b, want FAIL"; rc=1; }
  [ "$c" = ERROR ] || { echo "  [gate] leg C (no citations) gave $c, want ERROR"; rc=1; }
  [ "$d" = PASS  ] || { echo "  [gate] leg D (ratchet pins the known defect) gave $d, want PASS"; rc=1; }
  [ "$rc" = 0 ] && echo "  [ok] red-test: A=PASS B=FAIL C=ERROR D=PASS (A vs B differ by one digit)"

  # The content hash a pin carries (Q-793), computed the way the gate's chash() computes it.
  hsh() { python3 -c 'import hashlib, sys
src = open(sys.argv[1], encoding="utf-8", errors="replace").read().split("\n"); lo, hi = int(sys.argv[2]), int(sys.argv[3])
body = "\n".join(x.rstrip() for x in src[lo - 1:hi]) if 1 <= lo and hi <= len(src) else "<out-of-range>"
print(hashlib.sha256(body.encode("utf-8", "replace")).hexdigest()[:12])' "$1" "$2" "${3:-$2}"; }
  # One run of the --all-files checker with a table in the slot of its own: ALL in plain --all-files, TARGET with
  # --all-targets (TARGET-plain: without it), CONTENT in plain --all-files, ANCHOR_TARGETS and LINECITE_BUDGET with
  # --all-targets beside the anchor-rule legs' other table. $1 table  $2 repo  $3 the table text.
  pin_run() { case $1 in ALL) verdict_all "$2" HEAD "" "$3" ;; TARGET) verdict_all "$2" HEAD "" "" 1 "$3" ;;
                         TARGET-plain) verdict_all "$2" HEAD "" "" "" "$3" ;; CONTENT) verdict_all "$2" HEAD "" "" "" "" "$3" ;;
                         ANCHOR_TARGETS) ANCHOR_TARGETS="$3" LINECITE_BUDGET="$B5" verdict_all "$2" HEAD "" "" 1 "" ;;
                         LINECITE_BUDGET) ANCHOR_TARGETS="$AT5" LINECITE_BUDGET="$3" verdict_all "$2" HEAD "" "" 1 "" ;; esac; }
  # Q-1310 (found by Fable claude-fable-5-2, Q-1292 R1 ruling; Codex gpt-6.3-astra R1-5): the note rule (Q-1287) is
  # judged in a MATCHED row of each of the three note-bearing tables, and the FAIL line is compared as fixed text
  # (grep -Fqx), so a gate that skips one table, or prints a FAIL line whose dots differ, turns this red. The row
  # alone would PASS; each form is planted alone, after the note's sixtieth character, and must give exactly one
  # VERDICT line, that FAIL. Each (table, form) judged is recorded in _np, and the report needs exactly the twelve.
  # $1 table (ALL, TARGET, CONTENT; TARGET-plain is the TARGET table without --all-targets)  $2 repo  $3 the matched
  # row  $4 citing file  $5 target  $6 hash  $7 the B2 plant  $8 the variable that collects failures  $9 the forms
  note_leg() { local _f _v _o _t=${1%-plain}
    for _f in $9; do
      case $_f in B1) _p='line 9' ;; B2) _p=$7 ;; B3) _p='8 -> 9' ;; B4) _p='L10' ;; esac
      _v=$(pin_run "$1" "$2" "$3, a note that runs past its sixtieth character before the number is reached, $_p"); _o=$(cat "$OUT")
      _np="$_np $1:$_f"
      [ "$_v" = FAIL ] && [ "$(grep -c '^VERDICT ' <<<"$_o")" = 1 ] \
        && grep -Fqx "VERDICT FAIL pin note stores a line number ($_t row for $4 -> $5 #$6, form $_f): the hash is the check; say what the pinned text is, not where" <<<"$_o" \
        || printf -v "$8" '%s %s' "${!8}" "$_f($_v)"
    done; }
  # Q-1312 (found by Codex gpt-6.3-astra, Q-1292 round 4): a line break other than LF in any table line is an ERROR
  # naming it, judged before anything is measured (no VERDICT and no COUNT line). Each table text below would
  # otherwise PASS; every plant is written as bytes, so the legs read the same in any locale.
  # $1 leg  $2 table  $3 repo  $4 table text  then (line of the table, its characters) pairs, one per ERROR line.
  # Appends to _cr_bad.
  cr_leg() { local _leg=$1 _tab=$2 _r=$3 _txt=$4 _v _o _l _n=0 _ok=1; shift 4
    _v=$(pin_run "$_tab" "$_r" "$_txt"); _o=$(cat "$OUT")
    while [ $# -ge 2 ]; do
      _l=$(printf '%s\n' "$_txt" | sed -n "${1}p"); _n=$((_n + 1))
      grep -Fqx "ERROR table line holds a line break other than LF ($2; $_tab table, line $1 of the table): $(python3 -c 'import os, sys; print(ascii(os.fsencode(sys.argv[1]).decode("utf-8", "backslashreplace")))' "$_l")" <<<"$_o" || _ok=0
      shift 2
    done
    [ "$_ok" = 1 ] && [ "$_v" = ERROR ] && [ "$(grep -c '^ERROR ' <<<"$_o")" = "$_n" ] && ! grep -q '^VERDICT \|^COUNT ' <<<"$_o" \
      || _cr_bad="$_cr_bad $_leg($_v)"; }
  in_bad=""; m6n_bad=""; m6p_bad=""; q4n_bad=""; _cr_bad=""; _np=""; _nl_ctl=""; _cr_ctl=""

  # --all-files legs, on a throwaway git repo (leg A needs a real base commit and a real diff).
  # Fixture solve.c: `alpha_beta_gamma` on line 3, `kc_widget_count` on line 8, 12 lines.
  # doc.md line 1 is anchored (leg B checks it); line 3 names nothing, so ONLY leg A can see it.
  R="$W/r"; mkdir -p "$R"
  G() { fx "$R" "$@"; }
  G init -q
  mk_src() { : >"$R/solve.c"; for i in $(seq 1 12); do
      case $i in 3) echo 'int alpha_beta_gamma;';; 8) echo 'static int kc_widget_count = 0;';;
                 *) echo "int filler_$i;";; esac >>"$R/solve.c"; done; }
  mk_src
  L1='The counter `kc_widget_count` lives at solve.c:%d.\n'
  L2='\nSee also solve.c:%d for the rest.\n'   # a blank line apart: its own paragraph
  printf "$L1$L2" 8 10 >"$R/doc.md"
  G add -A; G commit -q -m base
  e=$(verdict_all "$R" HEAD "" "")            # clean committed tree: A vacuous, B lands -> PASS
  # +3 lines after line 8: solve.c:8 keeps its anchor (leg B green), solve.c:10 is now line 13.
  { head -8 "$R/solve.c"; printf 'int ins_1;\nint ins_2;\nint ins_3;\n'; tail -n +9 "$R/solve.c"; } >"$R/s2"
  mv "$R/s2" "$R/solve.c"
  f=$(verdict_all "$R" HEAD "" ""); fo=$(cat "$OUT")
  printf "$L1$L2" 8 13 >"$R/doc.md"        # the same change moves the citation -> PASS
  g=$(verdict_all "$R" HEAD "" "")
  printf "$L1"'Pinned at 5c29683f: see solve.c:%d.\n' 8 10 >"$R/doc.md"   # a revision pin is excluded
  k=$(verdict_all "$R" HEAD "" "")
  mk_src; G add -A; G commit -q -m restore
  sed -i 's/kc_widget_count/alpha_beta_gamma/' "$R/doc.md"   # ONE mutated anchor (exists at :3)
  h=$(verdict_all "$R" HEAD "" "")
  PIN1=$(printf 'doc.md\talpha_beta_gamma\t%s\tselftest pin' "$(hsh "$R/solve.c" 8)")
  i=$(verdict_all "$R" HEAD "" "$PIN1"); io=$(cat "$OUT")
  note_leg ALL "$R" "$PIN1" doc.md solve.c "$(cut -f3 <<<"$PIN1")" "$(printf 'solve.c:%d' 8)" in_bad "B1 B2 B3 B4"   # Q-1310, leg IN: the ALL table
  # Controls: the two helpers can report. Leg IN's B1 plant judged against a hash the row does not carry, and leg
  # CR1's plant judged as if it held a VT: each must be recorded as a failure. Neither counts as a judged pair or leg.
  _np0=$_np; note_leg ALL "$R" "$PIN1" doc.md solve.c 000000000000 "$(printf 'solve.c:%d' 8)" _nl_ctl "B1"; _np=$_np0
  _cr0=$_cr_bad; _cr_bad=""; cr_leg CRX ALL "$R" "$PIN1"$'\r''a second row to a reader that converts newlines' 1 U+000B; _cr_ctl=$_cr_bad; _cr_bad=$_cr0
  cr_leg CR1 ALL "$R" "$PIN1"$'\r''a second row to a reader that converts newlines' 1 U+000D   # Q-1312: a CR in a note
  cr_leg CR2 ALL "$R" '# a comment'$'\r'"$PIN1"$'\n'"$PIN1" 1 U+000D   # a CR in a comment line hides a row from this gate alone
  cr_leg CR3 ALL "$R" "$PIN1"$'\r' 1 U+000D                            # CRLF: the CR at the end of the line
  cr_leg CR9 ALL "$R" "$PIN1"$'\x0c'$'\n''   '$'\r''  '$'\n'"$PIN1" 1 U+000C 2 U+000D   # two lines at once, one blank but for a CR: both named
  printf "$L1$L2" 8 10 >"$R/doc.md"        # repaired, but the pin was left behind -> FAIL
  j=$(verdict_all "$R" HEAD "" "$PIN1"); jo=$(cat "$OUT")
  # (Q-1315) not a NAME: with init.defaultBranch=no-such-ref-q786 that name was this fixture's own branch and leg X
  # gave PASS. An ancestor far beyond the fixture's few commits, checked not to resolve before the leg runs (as L13x).
  XQ='HEAD~9999'
  fx_git "$R" rev-parse -q --verify "$XQ^{tree}" >/dev/null 2>&1 \
    && { echo "  [gate] fixture: leg X's base $XQ resolves, so the leg did not measure an unresolvable base"; rc=1; }
  x=$(verdict_all "$R" "$XQ" 1 "")   # an explicit base that does not resolve -> ERROR
  printf 'No citations.\n' >"$R/doc.md"
  y=$(verdict_all "$R" HEAD "" "")            # nothing to measure -> ERROR
  # A quoted compiler diagnostic COMMITTED at base, then solve.c +3 under it: leg A must not read
  # `solve.c:10:1: warning:` as a citation of line 10 (it names the tree that build compiled).
  # (mk_src in a subshell: its loop variable is `i`, which holds leg I's verdict.)
  (mk_src); printf "$L1"'solve.c:%d:1: warning: quoted build log\n' 8 10 >"$R/doc.md"; G add -A; G commit -q -m diag
  { head -8 "$R/solve.c"; printf 'int ins_1;\nint ins_2;\nint ins_3;\n'; tail -n +9 "$R/solve.c"; } >"$R/s2"
  mv "$R/s2" "$R/solve.c"
  kd=$(verdict_all "$R" HEAD "" "")
  [ "$e" = PASS ]  || { echo "  [gate] leg E (--all-files, clean tree) gave $e, want PASS"; rc=1; }
  [ "$f" = FAIL ]  || { echo "  [gate] leg F (--all-files, solve.c +3 under an unmoved citation) gave $f, want FAIL"; rc=1; }
  grep -qx 'SHIFT doc.md:3 solve.c:10 -> map 13' <<<"$fo" \
                   || { echo "  [gate] leg F did not print 'SHIFT doc.md:3 solve.c:10 -> map 13'"; rc=1; }
  grep -q '^NEW ' <<<"$fo" && { echo "  [gate] leg F: leg B fired too, so F does not isolate leg A"; rc=1; }
  [ "$g" = PASS ]  || { echo "  [gate] leg G (--all-files, citation moved in the same change) gave $g, want PASS"; rc=1; }
  [ "$k" = PASS ]  || { echo "  [gate] leg K (--all-files, 'at <sha>' revision pin) gave $k, want PASS"; rc=1; }
  [ "$kd" = PASS ] || { echo "  [gate] leg KD (--all-files, quoted 'solve.c:N:1: warning:' under a shift) gave $kd, want PASS"; rc=1; }
  [ "$h" = FAIL ]  || { echo "  [gate] leg H (--all-files, one mutated anchor) gave $h, want FAIL"; rc=1; }
  [ "$i" = PASS ]  || { echo "  [gate] leg I (--all-files, the same defect pinned) gave $i, want PASS"; rc=1; }
  [ "$j" = FAIL ]  || { echo "  [gate] leg J (--all-files, pin outlived its defect) gave $j, want FAIL"; rc=1; }
  # Q-1287 (N8): a green leg with a pin has a PINLOC line for it; a pin that matched nothing has none, and is counted
  # (the expected PINLOC lines are built from printf ARGUMENTS, so this file carries no literal citation of its own)
  ploc() { printf 'PINLOC %s %s:%d -> %s:%d #%s %s' "$1" "$2" "$3" "$4" "$5" "$6" "$7"; }
  nloc() { grep -c '^PINLOC ' <<<"$1"; }   # (Codex 2026-12-14, unit A finding 6) the lines are counted, not only found
  grep -qx 'COUNT pinloc=1 pin-rows=1 rows-without-pinloc=0' <<<"$io" || { echo "  [gate] leg I did not print 'COUNT pinloc=1 pin-rows=1 rows-without-pinloc=0'"; rc=1; }
  [ "$(nloc "$io")" = 1 ] && grep -qxF "$(ploc ALL doc.md 1 solve.c 8 "$(cut -f3 <<<"$PIN1")" 'selftest pin')" <<<"$io" || { echo "  [gate] leg I did not print exactly one PINLOC line, naming doc.md line 1 -> solve.c line 8 with the pin's hash"; rc=1; }
  grep -qx 'COUNT pinloc=0 pin-rows=1 rows-without-pinloc=1' <<<"$jo" || { echo "  [gate] leg J did not count its unmatched pin row as rows-without-pinloc=1"; rc=1; }
  [ "$(nloc "$jo")" = 0 ] && grep -qF "VERDICT FAIL PINLOC: 1 pin row(s) in scope matched no citation in this run, so no line says where their pinned text stands: ALL doc.md->solve.c#$(cut -f3 <<<"$PIN1")" <<<"$jo" || { echo "  [gate] leg J did not fail on the pin row without a PINLOC line, naming that row"; rc=1; }
  [ "$x" = ERROR ] || { echo "  [gate] leg X (--all-files, unresolvable --base) gave $x, want ERROR"; rc=1; }
  [ "$y" = ERROR ] || { echo "  [gate] leg Y (--all-files, no citation) gave $y, want ERROR"; rc=1; }
  [ "$rc" = 0 ] && echo "  [ok] red-test --all-files: E=PASS F=FAIL(shift, leg A alone) G=PASS K=PASS KD=PASS H=FAIL I=PASS J=FAIL X=ERROR Y=ERROR"

  # --all-targets legs (Q-791), on a second throwaway repo whose cited TARGET is a script, not
  # solve.c. helper.sh: `widget_total() {` on line 3, `}` on line 5, and on line 6 a SELF-reference
  # `(:N)` back to line 3 -- the bare shape tr12_repro.sh used and no grammar read. doc2.md cites
  # helper.sh twice: line 3 anchored (leg B can check it), line 5 not (only leg A can see it).
  # (Every number is a printf ARGUMENT, so this file carries no literal citation of its own.)
  R2="$W/r2"; mkdir -p "$R2"
  G2() { fx "$R2" "$@"; }
  G2 init -q
  printf 'static int kc_widget_count;\n' >"$R2/solve.c"
  mk_h() { { printf "$1"; printf '#!/bin/sh\n# filler\nwidget_total() {\n  echo 0\n}\n# the function above (:%d) is the only one\n' "$2"; } >"$R2/helper.sh"; }
  D2='The counter `kc_widget_count` lives at solve.c:%d.\n\nThe function `widget_total` is at helper.sh:%d.\n\nSee also helper.sh:%s for its end.\n'
  mk_h '' 3; printf "$D2" 1 3 5 >"$R2/doc2.md"
  G2 add -A; G2 commit -q -m base
  m0=$(verdict_all "$R2" HEAD "" "" 1 "")          # clean committed tree -> PASS
  mk_h '# ins 1\n# ins 2\n' 3                      # +2 lines at the TOP of helper.sh; nothing else moves
  m1=$(verdict_all "$R2" HEAD "" "" "" "")         # plain --all-files never reads helper.sh -> PASS
  m2=$(verdict_all "$R2" HEAD "" "" 1 ""); mo=$(cat "$OUT")   # --all-targets -> FAIL, leg A
  mk_h '# ins 1\n# ins 2\n' 5; printf "$D2" 1 5 7 >"$R2/doc2.md"   # the same change moves all three
  m3=$(verdict_all "$R2" HEAD "" "" 1 "")
  # The id is written in full and must hold a letter a-f and a digit: the shape the checker reads as a commit id
  # (SHA, above). The id of a fixture commit changes with the clock, and about one twelve-digit abbreviation in 280
  # holds no letter; with such an id the leg would not cite a commit id as the checker reads one. A full id with
  # no letter or no digit (about one in 10^8) is named below; the leg is not run on it unexplained.
  _m4=$(fx_git "$R2" rev-parse --short=40 HEAD 2>/dev/null) && [[ $_m4 =~ ^[0-9a-f]{12,40}$ && $_m4 =~ [a-f] && $_m4 =~ [0-9] ]] \
    || { echo "  [gate] fixture: 'git rev-parse --short=40 HEAD' in r2 gave '${_m4}' -- the legs after it measured another tree"; rc=1; }
  mk_h '# ins 1\n# ins 2\n' 5; printf "$D2" 1 5 "5@$_m4" >"$R2/doc2.md"
  m4=$(verdict_all "$R2" HEAD "" "" 1 "")          # `helper.sh:N@<sha>` names that revision -> PASS
  printf "$D2" 1 5 7 >"$R2/doc2.md"; G2 add -A; G2 commit -q -m moved
  printf "$D2" 1 9 7 >"$R2/doc2.md"                # ONE digit: the anchored citation now misses
  m5=$(verdict_all "$R2" HEAD "" "" 1 "")
  PIN2=$(printf 'doc2.md\thelper.sh\twidget_total\t%s\tselftest pin' "$(hsh "$R2/helper.sh" 9)")
  m6=$(verdict_all "$R2" HEAD "" "" 1 "$PIN2"); m6o=$(cat "$OUT")
  # Q-1287: the same pin row whose note stores a line number, in each of the four forms -> FAIL, by the note rule alone
  # (the number stands after the note's sixtieth character: the rule reads the whole note, not the part PINLOC prints)
  # (Q-1310) through note_leg: the M6 row itself, the FAIL line compared as fixed text
  note_leg TARGET "$R2" "$PIN2" doc2.md helper.sh "$(cut -f4 <<<"$PIN2")" "$(printf 'helper.sh:%d' 9)" m6n_bad "B1 B2 B3 B4"
  # (Q-1310, Codex R1-5) the note rule is about the table text, not the scope: the TARGET table in plain --all-files
  note_leg TARGET-plain "$R2" "$PIN2" doc2.md helper.sh "$(cut -f4 <<<"$PIN2")" "$(printf 'helper.sh:%d' 9)" m6p_bad "B2"
  cr_leg CR4 TARGET "$R2" '# a comment'$'\n'"$PIN2"$'\r''a second row' 2 U+000D   # Q-1312: the TARGET table, line 2
  printf "$D2" 1 5 7 >"$R2/doc2.md"                # repaired, pin left behind -> FAIL
  m7=$(verdict_all "$R2" HEAD "" "" 1 "$PIN2")
  # Q-1287 (N7): PINLOC comes from the citation, never from the note. A stale citation of helper.sh line 8, pinned
  # by its content; then one line is inserted above it and the citation re-pointed to line 9 (the same text):
  # the PINLOC line must move from line 8 to line 9 with the same hash, while the note says no number at all.
  printf "$D2" 1 8 7 >"$R2/doc2.md"
  PIN2M=$(printf 'doc2.md\thelper.sh\twidget_total\t%s\tselftest pin' "$(hsh "$R2/helper.sh" 8)")
  p1=$(verdict_all "$R2" HEAD "" "" 1 "$PIN2M"); p1o=$(cat "$OUT")
  { head -7 "$R2/helper.sh"; printf '# inserted above the pinned text\n'; tail -n +8 "$R2/helper.sh"; } >"$R2/h2"; mv "$R2/h2" "$R2/helper.sh"
  printf "$D2" 1 9 7 >"$R2/doc2.md"
  p2=$(verdict_all "$R2" HEAD "" "" 1 "$PIN2M"); p2o=$(cat "$OUT")
  [ "$m0" = PASS ] || { echo "  [gate] leg M0 (--all-targets, clean tree) gave $m0, want PASS"; rc=1; }
  [ "$m1" = PASS ] || { echo "  [gate] leg M1 (plain --all-files over a helper.sh shift) gave $m1, want PASS"; rc=1; }
  [ "$m2" = FAIL ] || { echo "  [gate] leg M2 (--all-targets, helper.sh +2 under unmoved citations) gave $m2, want FAIL"; rc=1; }
  for want in 'SHIFT doc2.md:5 helper.sh:5 [helper.sh] -> map 7' 'SHIFT helper.sh:8 :3 [helper.sh] -> map 5'; do
    grep -qxF "$want" <<<"$mo" || { echo "  [gate] leg M2 did not print '$want'"; rc=1; }
  done
  [ "$m3" = PASS ] || { echo "  [gate] leg M3 (--all-targets, citations moved in the same change) gave $m3, want PASS"; rc=1; }
  [ "$m4" = PASS ] || { echo "  [gate] leg M4 (--all-targets, revision-pinned citation) gave $m4, want PASS"; rc=1; }
  [ "$m5" = FAIL ] || { echo "  [gate] leg M5 (--all-targets, one-digit anchor miss) gave $m5, want FAIL"; rc=1; }
  [ "$m6" = PASS ] || { echo "  [gate] leg M6 (--all-targets, the same defect pinned) gave $m6, want PASS"; rc=1; }
  [ "$m7" = FAIL ] || { echo "  [gate] leg M7 (--all-targets, pin outlived its defect) gave $m7, want FAIL"; rc=1; }
  grep -qxF "$(ploc TARGET doc2.md 3 helper.sh 9 "$(cut -f4 <<<"$PIN2")" 'selftest pin')" <<<"$m6o" \
    && grep -q '^COUNT pinloc=1 pin-rows=1 rows-without-pinloc=0$' <<<"$m6o" && [ "$(nloc "$m6o")" = 1 ] || { echo "  [gate] leg M6 did not print one PINLOC line naming doc2.md line 3 -> helper.sh line 9 with the pin's hash"; rc=1; }
  [ -z "$m6n_bad" ] || { echo "  [gate] leg M6N (the M6 pin with a line number in its note) did not FAIL alone, naming the row and form, for:$m6n_bad"; rc=1; }
  [ "$p1" = PASS ] || { echo "  [gate] leg P1 (pinned stale citation of helper.sh line 8) gave $p1, want PASS"; rc=1; }
  [ "$p2" = PASS ] || { echo "  [gate] leg P2 (the same text one line lower, citation re-pointed) gave $p2, want PASS"; rc=1; }
  _hp=$(cut -f4 <<<"$PIN2M")
  grep -qxF "$(ploc TARGET doc2.md 3 helper.sh 8 "$_hp" 'selftest pin')" <<<"$p1o" || { echo "  [gate] leg P1 did not print '$(ploc TARGET doc2.md 3 helper.sh 8 "$_hp" 'selftest pin')'"; rc=1; }
  grep -qxF "$(ploc TARGET doc2.md 3 helper.sh 9 "$_hp" 'selftest pin')" <<<"$p2o" || { echo "  [gate] leg P2 did not print '$(ploc TARGET doc2.md 3 helper.sh 9 "$_hp" 'selftest pin')' (the line must follow the citation)"; rc=1; }
  for _o in "$p1o" "$p2o"; do grep -qx 'COUNT pinloc=1 pin-rows=1 rows-without-pinloc=0' <<<"$_o" && [ "$(nloc "$_o")" = 1 ] || { echo "  [gate] leg P1/P2 did not print exactly one PINLOC line with rows-without-pinloc=0"; rc=1; }; done
  [ "$rc" = 0 ] && echo "  [ok] red-test --all-targets: M0=PASS M1=PASS(plain blind) M2=FAIL(shift incl. self-ref) M3=PASS M4=PASS(@sha) M5=FAIL M6=PASS(PINLOC) M6N=FAIL(note stores a line: B1 B2 B3 B4, each alone) M7=FAIL P1=PASS P2=PASS(PINLOC follows the citation)"

  # LEG A2, .tsv, CONTENT-HASHED PINS and the .sh RARITY RULE (review S1/S3 + Q-793, 2026-09-25),
  # on a third throwaway repo. helper.sh (base, 12 lines): `widget_total() {` 3, `}` 5,
  # `rare_marker_fn() {` 6, and `$ARTDIR` on lines 7 and 9-12 (5 lines: a COMMON word).
  # doc3.md line 1 names nothing, so leg B cannot check it -- only leg A2 can; line 3 is anchored
  # so leg B has something to measure. reg.tsv's NOTE cell cites the same function.
  R3="$W/r3"; mkdir -p "$R3"
  G3() { fx "$R3" "$@"; }
  G3 init -q
  printf 'static int kc_widget_count;\n' >"$R3/solve.c"
  mk_h3() { { printf "$1"; printf '#!/bin/sh\n# helper\nwidget_total() {\n  echo "$SOLVE_TOTAL_WIDGETS"\n}\nrare_marker_fn() {\n  echo "$ARTDIR"\n}\n'
              printf 'echo "$ARTDIR" %s\n' one two three four; } >"$R3/helper.sh"; }
  D3='The function body ends at helper.sh:%s.\n\nThe `rare_marker_fn` helper is at helper.sh:%s.\n'
  T3='# registry\nrow1\tvalue\tthe `rare_marker_fn` helper is defined at helper.sh:%s\n'
  mk_h3 ''; printf "$D3" 5 6 >"$R3/doc3.md"; printf "$T3" 6 >"$R3/reg.tsv"
  G3 add -A; G3 commit -q -m base
  n0=$(verdict_all "$R3" HEAD "" "" 1 "")                       # clean -> PASS
  # One range: +2 lines at the top of helper.sh, and doc3.md line 1 is EDITED (reworded) while its
  # number stays 5 -- the repin-then-restale shape. Line 3 and the .tsv follow the code (+2).
  mk_h3 '# ins 1\n# ins 2\n'; printf "$T3" 8 >"$R3/reg.tsv"
  D3E='The closing brace of the function is at helper.sh:%s.\n\nThe `rare_marker_fn` helper is at helper.sh:%s.\n'
  printf "$D3E" 5 8 >"$R3/doc3.md"
  n1=$(verdict_all "$R3" HEAD "" "" 1 ""); n1o=$(cat "$OUT")    # REPIN -> FAIL, leg A and B silent
  printf "$D3E" 7 8 >"$R3/doc3.md"
  n2=$(verdict_all "$R3" HEAD "" "" 1 "")                       # followed the code -> PASS
  printf "$D3E" 6 8 >"$R3/doc3.md"
  n3=$(verdict_all "$R3" HEAD "" "" 1 "")                       # neither map nor content -> FAIL
  ATT3=$(printf 'doc3.md\thelper.sh\t-\t%s\tselftest attested' "$(hsh "$R3/helper.sh" 6)")
  n4=$(verdict_all "$R3" HEAD "" "" 1 "$ATT3"); n4o=$(cat "$OUT")   # a person attested it -> PASS
  G3 add -A; G3 commit -q -m attested                           # published: no range can see it now
  n4b=$(verdict_all "$R3" HEAD "" "" 1 "$ATT3"); n4bo=$(cat "$OUT")   # the attestation still holds -> PASS
  # Q-1287 (Codex 2026-12-14, unit A findings 2 and 3): one PINLOC line per ROW AND CITATION. N4c: the same content
  # cited a second time -> the one attested row prints two lines. N4d: a second row for the same key -> each row
  # prints under ITS OWN note, in table order. N4e: two rows and one citation -> the spare row has no line: FAIL.
  cp "$R3/doc3.md" "$W/doc3.keep"; printf '\nThe same closing brace again: helper.sh:%s.\n' 6 >>"$R3/doc3.md"
  ATT3B=$(printf '%s\ndoc3.md\thelper.sh\t-\t%s\tselftest attested, the second row' "$ATT3" "$(hsh "$R3/helper.sh" 6)")
  n4c=$(verdict_all "$R3" HEAD "" "" 1 "$ATT3"); n4co=$(cat "$OUT")
  n4d=$(verdict_all "$R3" HEAD "" "" 1 "$ATT3B"); n4do=$(cat "$OUT")
  cp "$W/doc3.keep" "$R3/doc3.md"
  n4e=$(verdict_all "$R3" HEAD "" "" 1 "$ATT3B"); n4eo=$(cat "$OUT")
  sed -i '6s/.*/  echo "$SOLVE_TOTAL_WIDGETS" edited/' "$R3/helper.sh"
  n5=$(verdict_all "$R3" HEAD "" "" 1 "$ATT3"); n5o=$(cat "$OUT")   # attested content changed -> FAIL
  # A stale .tsv note, committed (so no leg A/A2 range can see it): only leg B's .tsv read can.
  mk_h3 '# ins 1\n# ins 2\n'; printf "$D3E" 7 8 >"$R3/doc3.md"; printf "$T3" 14 >"$R3/reg.tsv"
  G3 add -A; G3 commit -q -m tsv-stale
  n6=$(verdict_all "$R3" HEAD "" "" 1 ""); n6o=$(cat "$OUT")    # stale .tsv -> FAIL
  PIN3=$(printf 'reg.tsv\thelper.sh\trare_marker_fn\t%s\tselftest pin' "$(hsh "$R3/helper.sh" 14)")
  n7=$(verdict_all "$R3" HEAD "" "" 1 "$PIN3"); n7o=$(cat "$OUT")   # pinned at its content -> PASS
  sed -i '14s/four/FOUR/' "$R3/helper.sh"                      # the cited line changes; nothing moves
  n8=$(verdict_all "$R3" HEAD "" "" 1 "$PIN3"); n8o=$(cat "$OUT")   # Q-793: the pin no longer covers it -> FAIL
  # The .sh RARITY RULE. After the +2, `$ARTDIR` is on lines 9 and 11-14; line 10 is `}`. A
  # citation of line 10 for `ARTDIR` lands under the +-2 window by chance only.
  mk_h3 '# ins 1\n# ins 2\n'; printf "$T3" 8 >"$R3/reg.tsv"
  printf "$D3E"'\nThe `ARTDIR` echo is at helper.sh:%s.\n' 7 8 10 >"$R3/doc3.md"; G3 add -A; G3 commit -q -m rar
  n9=$(verdict_all "$R3" HEAD "" "" 1 ""); n9o=$(cat "$OUT")    # common word, 1 line off -> FAIL, by the RARITY rule
  # Since Q-572 went blocking (batch 32) the content rule catches the same landing with the .sh rarity
  # rule OFF, so N10 is FAIL with a NEWWEAK line, and N10b pins exactly that landing to show the rarity
  # rule itself is off (the blind-spot measurement, with the content rule's verdict set aside).
  n10=$(CITGATE_SH_TIGHT=0 verdict_all "$R3" HEAD "" "" 1 ""); n10o=$(cat "$OUT")
  CP3=$(printf 'doc3.md\thelper.sh\t%s\tselftest content pin' "$(hsh "$R3/helper.sh" 10)")
  n10b=$(CITGATE_SH_TIGHT=0 verdict_all "$R3" HEAD "" "" 1 "" "$CP3"); n10bo=$(cat "$OUT")   # the pre-rule window -> PASS (the blind spot)
  printf "$D3E"'\nThe `ARTDIR` echo is at helper.sh:%s.\n' 7 8 9 >"$R3/doc3.md"; G3 add -A; G3 commit -q -m rar2
  n11=$(verdict_all "$R3" HEAD "" "" 1 "")                      # on the cited line -> PASS
  # N12 (FV2-G3a; Codex F05-011#4): the SAME stale landing as N9, with a `Codex v1 helper.sh:9:` id earlier on
  # the line. The id excludes its own citation only; the stale one beside it must still be reported.
  printf "$D3E"'\nCodex v1 helper.sh:%s: noted; the `ARTDIR` echo is at helper.sh:%s.\n' 7 8 9 10 >"$R3/doc3.md"; G3 add -A; G3 commit -q -m codexid
  n12=$(verdict_all "$R3" HEAD "" "" 1 ""); n12o=$(cat "$OUT")  # codex-id beside a stale citation -> FAIL
  [ "$n0" = PASS ] || { echo "  [gate] leg N0 (clean) gave $n0, want PASS"; rc=1; }
  # Q-1287 (N8): every green leg with a pin (attested, anchored, content) has exactly one PINLOC line, the expected one
  _ha=$(cut -f4 <<<"$ATT3")
  one_loc() { grep -qx 'COUNT pinloc=1 pin-rows=1 rows-without-pinloc=0' <<<"$3" && [ "$(nloc "$3")" = 1 ] && grep -qxF "$2" <<<"$3" \
                || { echo "  [gate] leg $1 did not print exactly one PINLOC line, '$2', with rows-without-pinloc=0"; rc=1; }; }
  one_loc N4   "$(ploc TARGET doc3.md 1 helper.sh 6 "$_ha" 'selftest attested')" "$n4o"
  one_loc N4b  "$(ploc TARGET doc3.md 1 helper.sh 6 "$_ha" 'selftest attested')" "$n4bo"
  one_loc N7   "$(ploc TARGET reg.tsv 2 helper.sh 14 "$(cut -f4 <<<"$PIN3")" 'selftest pin')" "$n7o"
  one_loc N10b "$(ploc CONTENT doc3.md 5 helper.sh 10 "$(cut -f3 <<<"$CP3")" 'selftest content pin')" "$n10bo"
  [ "$n4c" = PASS ] && grep -qx 'COUNT pinloc=2 pin-rows=1 rows-without-pinloc=0' <<<"$n4co" && [ "$(nloc "$n4co")" = 2 ] \
    && grep -qxF "$(ploc TARGET doc3.md 1 helper.sh 6 "$_ha" 'selftest attested')" <<<"$n4co" \
    && grep -qxF "$(ploc TARGET doc3.md 5 helper.sh 6 "$_ha" 'selftest attested')" <<<"$n4co" \
    || { echo "  [gate] leg N4c (one attested row, the content cited twice) gave $n4c or did not print exactly the two PINLOC lines"; rc=1; }
  [ "$n4d" = PASS ] && grep -qx 'COUNT pinloc=2 pin-rows=2 rows-without-pinloc=0' <<<"$n4do" && [ "$(nloc "$n4do")" = 2 ] \
    && grep -qxF "$(ploc TARGET doc3.md 1 helper.sh 6 "$_ha" 'selftest attested')" <<<"$n4do" \
    && grep -qxF "$(ploc TARGET doc3.md 5 helper.sh 6 "$_ha" 'selftest attested, the second row')" <<<"$n4do" \
    || { echo "  [gate] leg N4d (two rows of one key, two citations) gave $n4d or did not print each row under its own note"; rc=1; }
  [ "$n4e" = FAIL ] && grep -qx 'COUNT pinloc=1 pin-rows=2 rows-without-pinloc=1' <<<"$n4eo" && [ "$(nloc "$n4eo")" = 1 ] \
    && grep -q '^VERDICT FAIL PINLOC: 1 pin row(s) in scope matched no citation' <<<"$n4eo" \
    || { echo "  [gate] leg N4e (two rows of one key, one citation) gave $n4e or did not count the spare row"; rc=1; }
  [ "$n1" = FAIL ] || { echo "  [gate] leg N1 (edited citing line, number left behind) gave $n1, want FAIL"; rc=1; }
  grep -qxF "$(printf 'REPIN doc3.md:%d helper.sh:%d [helper.sh] was 5 -> map 7; leg B: no anchor' 1 5)" <<<"$n1o" \
                   || { echo "  [gate] leg N1 did not print the REPIN line"; rc=1; }
  grep -q '^SHIFT \|^NEW ' <<<"$n1o" && { echo "  [gate] leg N1: leg A or B fired too, so N1 does not isolate leg A2"; rc=1; }
  [ "$n2" = PASS ] || { echo "  [gate] leg N2 (edited line, number followed the code) gave $n2, want PASS"; rc=1; }
  [ "$n3" = FAIL ] || { echo "  [gate] leg N3 (edited line, unexplained number) gave $n3, want FAIL"; rc=1; }
  [ "$n4" = PASS ] || { echo "  [gate] leg N4 (the same, attested by content hash) gave $n4, want PASS"; rc=1; }
  [ "$n4b" = PASS ] || { echo "  [gate] leg N4b (attested, committed, unchanged) gave $n4b, want PASS"; rc=1; }
  [ "$n5" = FAIL ] || { echo "  [gate] leg N5 (attested citation's target content changed) gave $n5, want FAIL"; rc=1; }
  grep -q '^VERDICT FAIL leg A2: attested pin' <<<"$n5o" || { echo "  [gate] leg N5 did not fail on the attested pin"; rc=1; }
  grep -q '^REPIN \|^SHIFT \|^NEW ' <<<"$n5o" && { echo "  [gate] leg N5: another leg fired, so N5 does not isolate the attested pin"; rc=1; }
  [ "$n6" = FAIL ] || { echo "  [gate] leg N6 (stale .tsv note) gave $n6, want FAIL"; rc=1; }
  grep -qF "$(printf 'NEW reg.tsv:%d helper.sh:%d [helper.sh] names rare_marker_fn' 2 14)" <<<"$n6o" \
                   || { echo "  [gate] leg N6 did not report the reg.tsv row"; rc=1; }
  [ "$n7" = PASS ] || { echo "  [gate] leg N7 (the .tsv defect pinned with its content hash) gave $n7, want PASS"; rc=1; }
  [ "$n8" = FAIL ] || { echo "  [gate] leg N8 (pinned citation's target content changed) gave $n8, want FAIL"; rc=1; }
  grep -q 'PINNED CONTENT CHANGED' <<<"$n8o" || { echo "  [gate] leg N8 did not say PINNED CONTENT CHANGED"; rc=1; }
  [ "$n9" = FAIL ] || { echo "  [gate] leg N9 (.sh common anchor one line off) gave $n9, want FAIL"; rc=1; }
  # FV2-G3a (Codex gpt-6-astra F05-011#12): N9 must FAIL by the RARITY rule itself -- the stale line for that
  # landing and NO content-weak line. With the .sh rarity clause gone the same fixture still FAILs, through the
  # Q-572 content rule (NEWWEAK, which is N10's leg), so the verdict alone could not tell the rule it names.
  grep -q '^NEW doc3.md:5 helper.sh:10 \[helper.sh\] names ARTDIR' <<<"$n9o" || { echo "  [gate] leg N9 did not report the rarity-rule stale landing (NEW doc3.md:5 helper.sh:10)"; rc=1; }
  grep -q '^NEWWEAK ' <<<"$n9o" && { echo "  [gate] leg N9 failed through the content rule (NEWWEAK), not the rarity rule"; rc=1; }
  [ "$n10" = FAIL ] || { echo "  [gate] leg N10 (same, rarity rule off: the Q-572 content rule) gave $n10, want FAIL"; rc=1; }
  grep -q '^NEWWEAK doc3.md:5 helper.sh:10 ' <<<"$n10o" || { echo "  [gate] leg N10 did not report the content-weak landing"; rc=1; }
  [ "$n10b" = PASS ] || { echo "  [gate] leg N10b (same, rarity rule off, landing content-pinned) gave $n10b, want PASS"; rc=1; }
  [ "$n11" = PASS ] || { echo "  [gate] leg N11 (.sh common anchor on the cited line) gave $n11, want PASS"; rc=1; }
  [ "$n12" = FAIL ] || { echo "  [gate] leg N12 (a stale citation beside a codex-id citation on one line) gave $n12, want FAIL -- the id excluded the whole line"; rc=1; }
  grep -q '^NEW doc3.md:5 helper.sh:10 ' <<<"$n12o" || { echo "  [gate] leg N12 did not report the stale citation beside the codex id"; rc=1; }
  # Q-572 CONTENT RULE (blocking since batch 32). Fixture solve.c: `n_records` on lines 2, 3, 5, 6, 7
  # (COMMON: more than RARE lines), line 3 a printf that only passes it, line 6 the bounding `while`.
  # The citing sentence claims the read loop is bounded by it, so line 6 is right, line 4 is the
  # planted OFF-BY-TWO (it lands under the +-2 window by chance only), line 3 the print-argument shape.
  R4="$W/r4"; mkdir -p "$R4"
  G4() { fx "$R4" "$@"; }
  G4 init -q
  printf 'int a;\nlong long n_records = count();\nprintf("[verify] records=%%lld\\n", n_records);\nlong long done = 0;\n/* n_records is the header count */\nwhile (done < n_records) {\n    done += step(n_records);\n}\n' >"$R4/solve.c"
  q4doc() { printf 'The read loop is bounded by it (`n_records`, solve.c:%d).\n' "$1" >"$R4/doc.md"; G4 add -A; G4 commit -q -m "cite $1"; }
  CP4=$(printf 'doc.md\tsolve.c\t%s\tselftest content pin' "$(hsh "$R4/solve.c" 4)")
  q4doc 6; q1=$(verdict_all "$R4" HEAD "" "" "" "" ""); q1o=$(cat "$OUT")        # correct -> PASS
  q4doc 4; q2=$(verdict_all "$R4" HEAD "" "" "" "" ""); q2o=$(cat "$OUT")        # off by two -> FAIL
  q4doc 3; q3=$(verdict_all "$R4" HEAD "" "" "" "" "")                           # print argument -> FAIL
  q4doc 4; q4=$(verdict_all "$R4" HEAD "" "" "" "" "$CP4"); q4o=$(cat "$OUT")    # reviewed and pinned -> PASS
  note_leg CONTENT "$R4" "$CP4" doc.md solve.c "$(cut -f3 <<<"$CP4")" "$(printf 'solve.c:%d' 4)" q4n_bad "B1 B2 B3 B4"   # Q-1310, leg Q4N: the CONTENT table
  cr_leg CR5 CONTENT "$R4" "$CP4"$'\r''a second row' 1 U+000D                     # Q-1312: the CONTENT table
  cr_leg CR6 CONTENT "$R4" "$CP4"$'\x0b'' and '$'\xe2\x80\xa8''text' 1 U+000B+U+2028   # VT and LINE SEPARATOR (UTF-8 bytes), not CR
  q4doc 6; q5=$(verdict_all "$R4" HEAD "" "" "" "" "$CP4"); q5o=$(cat "$OUT")    # pin left behind -> FAIL
  q4doc 4; sed -i '4s/done = 0/done = 1/' "$R4/solve.c"; G4 add -A; G4 commit -q -m edit
  q6=$(verdict_all "$R4" HEAD "" "" "" "" "$CP4")                               # pinned content changed -> FAIL
  [ "$q1" = PASS ] || { echo "  [gate] leg Q1 (content rule: correct citation) gave $q1, want PASS"; rc=1; }
  grep -qx 'CONTENTRULE PASS' <<<"$q1o" || { echo "  [gate] leg Q1 did not print CONTENTRULE PASS"; rc=1; }
  [ "$q2" = FAIL ] || { echo "  [gate] leg Q2 (content rule: planted off-by-two) gave $q2, want FAIL"; rc=1; }
  grep -q '^NEWWEAK doc.md:1 solve[.]c:4 ' <<<"$q2o" || { echo "  [gate] leg Q2 did not report the off-by-two as NEWWEAK"; rc=1; }
  grep -q '^NEW \|^SHIFT \|^REPIN ' <<<"$q2o" && { echo "  [gate] leg Q2: another leg fired, so Q2 does not isolate the content rule"; rc=1; }
  [ "$q3" = FAIL ] || { echo "  [gate] leg Q3 (content rule: print argument) gave $q3, want FAIL"; rc=1; }
  [ "$q4" = PASS ] || { echo "  [gate] leg Q4 (content rule: reviewed pin) gave $q4, want PASS"; rc=1; }
  grep -qxF "$(ploc CONTENT doc.md 1 solve.c 4 "$(cut -f3 <<<"$CP4")" 'selftest content pin')" <<<"$q4o" && [ "$(nloc "$q4o")" = 1 ] \
    && grep -qx 'COUNT pinloc=1 pin-rows=1 rows-without-pinloc=0' <<<"$q4o" || { echo "  [gate] leg Q4 did not print the content pin's PINLOC line (doc.md line 1 -> solve.c line 4)"; rc=1; }
  [ "$q5" = FAIL ] || { echo "  [gate] leg Q5 (content pin with no weak landing) gave $q5, want FAIL"; rc=1; }
  grep -q '^WEAKGONE ' <<<"$q5o" || { echo "  [gate] leg Q5 did not report the unmatched content pin"; rc=1; }
  [ "$q6" = FAIL ] || { echo "  [gate] leg Q6 (content pin, cited content changed) gave $q6, want FAIL"; rc=1; }
  [ "$rc" = 0 ] && echo "  [ok] red-test content rule (Q-572): Q1=PASS Q2=FAIL(off-by-two, alone) Q3=FAIL(print arg) Q4=PASS(pinned) Q5=FAIL(pin unmatched) Q6=FAIL(pinned content changed)"
  # Q-1288 THE ANCHOR RULE (2026-12-17), on a fifth throwaway repo whose anchor target is refs.md. The sandbox
  # passes its own target and budget, as the legs above pass their own pin tables. refs.md: the alpha entry's
  # anchor on line 3 and its text on line 4, the beta entry's anchor on line 5 and its text on line 6. notes.md
  # cites solve.c and other.md (not an anchor target), so leg B always has something to measure.
  # (Every number is a printf ARGUMENT, so this file carries no literal citation of its own.)
  R5="$W/r5"; mkdir -p "$R5/documentation"; rc5=0
  G5() { fx "$R5" "$@"; }
  G5 init -q
  printf 'static int kc_widget_count;\n' >"$R5/solve.c"
  mk_r5() { { printf "$1"; printf '# Refs\n\n<a id="alpha"></a>\n**Alpha 1999.** The alpha_ledger_entry text.\n<a id="beta"></a>\n**Beta 2001.** The beta_ledger_entry text.\n'; } >"$R5/refs.md"; }
  mk_r5 ''
  printf 'The gamma_word_entry line.\n' >"$R5/other.md"
  N5='The counter `kc_widget_count` lives at solve.c:%d.\n\nThe `gamma_word_entry` line is other.md:%d.\n'
  CA='The `alpha_ledger_entry` entry is at refs.md:%d.\n'
  CB='\nThe `beta_ledger_entry` entry is at refs.md:%s.\n'
  printf "$N5" 1 1 >"$R5/notes.md"; printf "$CA" 4 >"$R5/doc.md"
  # (Codex round 4, finding 3) -f: a user's ignore rules (a global `*.txt`, say) do not keep a fixture file out
  c5() { G5 add -A -f && G5 commit -q -m "$1" || { echo "  [gate] anchor-rule fixture: the commit '$1' failed -- the legs after it measured another tree"; rc5=1; }; }
  c5 base
  AT5='refs.md'; B5=$(printf 'doc.md\trefs.md\t1\tselftest row: the alpha entry')
  av() { ANCHOR_TARGETS="$AT5" LINECITE_BUDGET="$1" verdict_all "$R5" HEAD "" "" "${2-1}" ""; }
  acount() { printf 'COUNT anchor-rule targets=%d files=%d line-cites=%d budget=%d' "$@"; }
  one_v() { [ "$(grep -c '^VERDICT ' <<<"$1")" = 1 ]; }
  l0=$(av "$B5"); l0o=$(cat "$OUT")                                  # L0: one citation, row 1 -> PASS
  cr_leg CR7 LINECITE_BUDGET "$R5" "$B5"$'\xc2\x85' 1 U+0085           # Q-1312: the budget table (NEL, as UTF-8 bytes)
  cr_leg CR8 ANCHOR_TARGETS "$R5" '# targets'$'\n'"$AT5"$'\r' 2 U+000D   # the anchor-target table, line 2
  printf "$CA$CB" 4 6 >"$R5/doc.md"; c5 l1
  l1=$(av "$B5"); l1o=$(cat "$OUT")                                  # L1: a second pointer, same file -> FAIL
  l6=$(av "$B5" ""); l6o=$(cat "$OUT")                               # L6: the same tree, plain --all-files
  printf "$CA"'\nThe `beta_ledger_entry` entry is in [refs.md](refs.md#beta).\n' 4 >"$R5/doc.md"; c5 l1a
  l1a=$(av "$B5"); l1ao=$(cat "$OUT")                                # L1a: as an anchor link -> PASS
  # (the id in full, with a letter and a digit, as at leg M4)
  _l1b=$(fx_git "$R5" rev-parse --short=40 HEAD 2>/dev/null) && [[ $_l1b =~ ^[0-9a-f]{12,40}$ && $_l1b =~ [a-f] && $_l1b =~ [0-9] ]] \
    || { echo "  [gate] anchor-rule fixture: 'git rev-parse --short=40 HEAD' in r5 gave '${_l1b}' -- the legs after it measured another tree"; rc5=1; }
  printf "$CA$CB" 4 "6@$_l1b" >"$R5/doc.md"; c5 l1b
  l1b=$(av "$B5"); l1bo=$(cat "$OUT")                                # L1b: with a revision pin -> PASS
  printf "$CA" 4 >"$R5/doc.md"; printf "$CA" 4 >"$R5/other2.md"; c5 l2
  l2=$(av "$B5"); l2o=$(cat "$OUT")                                  # L2: a file with no row -> FAIL
  rm "$R5/other2.md"; printf 'The `alpha_ledger_entry` entry is in [refs.md](refs.md#alpha).\n' >"$R5/doc.md"; c5 l3
  l3=$(av "$B5"); l3o=$(cat "$OUT")                                  # L3: the citation removed -> FAIL
  printf "$CA"'\nThe `gamma_word_entry` line is other.md:%d.\n' 4 1 >"$R5/doc.md"; c5 l4
  l4=$(av "$B5"); l4o=$(cat "$OUT")                                  # L4: another target, same file -> PASS
  printf "$CA" 4 >"$R5/doc.md"; c5 l5
  mk_r5 '# an inserted line\n'; printf "$CA" 5 >"$R5/doc.md"          # L5a: insertion above, citation re-pointed (uncommitted)
  l5a=$(av "$B5"); l5ao=$(cat "$OUT")
  [ "$(sed -n 1p "$R5/refs.md")" = '# an inserted line' ] && [ "$(cat "$R5/doc.md")" = "$(printf "$CA" 5)" ] \
    || { echo "  [gate] anchor-rule fixture: leg L5a's insertion or re-pointed citation is not in the tree"; rc5=1; }
  c5 l5a; sed -i '5s/ text\./ text, edited in place./' "$R5/refs.md"  # L5b: the cited line edited (uncommitted)
  [ "$(sed -n 5p "$R5/refs.md")" = '**Alpha 1999.** The alpha_ledger_entry text, edited in place.' ] \
    || { echo "  [gate] anchor-rule fixture: leg L5b's edit of the cited line did not apply"; rc5=1; }
  l5b=$(av "$B5"); l5bo=$(cat "$OUT")
  mk_r5 ''; printf "$CA" 4 >"$R5/doc.md"; printf "$N5$CB" 1 1 6 >"$R5/notes.md"; c5 l7
  B7=$(printf '%s\nnotes.md\trefs.md\t1\tselftest row: the beta entry' "$B5")
  l7a=$(av "$B7"); l7ao=$(cat "$OUT")                                # L7a: one each, rows 1 and 1 -> PASS
  printf 'The `alpha_ledger_entry` entry is in [refs.md](refs.md#alpha).\n' >"$R5/doc.md"
  printf "$N5$CB"'\nThe `alpha_ledger_entry` entry is at refs.md:%d.\n' 1 1 6 4 >"$R5/notes.md"; c5 l7
  l7=$(av "$B7"); l7o=$(cat "$OUT")                                  # L7: moved from doc.md to notes.md -> FAIL
  printf "$N5" 1 1 >"$R5/notes.md"; printf "$CA" 4 >"$R5/doc.md"; c5 l8
  l8_bad=""                                                          # L8: malformed rows -> ERROR
  for _r in "doc.md	refs.md	0	selftest row" "doc.md	refs.md	x	selftest row" "doc.md	refs.md	1	 " \
            "doc.md	other.md	1	selftest row" "$B5
$B5"; do
    _v=$(av "$_r"); grep -q '^ERROR malformed LINECITE_BUDGET row' "$OUT" && [ "$_v" = ERROR ] || l8_bad="$l8_bad [$(head -c 30 <<<"$_r" | tr '\t\n' '  ')]($_v)"
  done
  l8z=$(av "$(printf 'doc.md\trefs.md\t01\tselftest row: the alpha entry')"); l8zo=$(cat "$OUT")   # L8z: `01` is the number 1 -> PASS
  l9=$(av "$(printf 'doc.md\trefs.md\t1\tselftest row: the alpha entry, %s' 'line 4')"); l9o=$(cat "$OUT")   # L9: the note rule -> FAIL
  printf "$CA" 4 >"$R5/documentation/HISTORY.md"; c5 l10
  l10=$(av "$B5"); l10o=$(cat "$OUT")                                # L10: an excluded ledger path -> PASS
  printf "$CA" 4 >"$R5/extra.txt"; c5 l11
  fx_git "$R5" ls-files --error-unmatch extra.txt >/dev/null 2>&1 \
    || { echo "  [gate] anchor-rule fixture: leg L11's extra.txt is not tracked, so the leg did not measure it"; rc5=1; }
  l11=$(av "$B5"); l11o=$(cat "$OUT")                                # L11: no row, from a .txt (not a leg-B file type) -> FAIL
  # (Codex round 2, finding 6) two wrong counters passed L0..L11: one that counts a (line, citation) pair once,
  # and one that drops the rule's verdicts when the base is explicit, as it is on the push path.
  CD='The `alpha_ledger_entry` entry is at refs.md:%d and again at refs.md:%d.\n'
  rm "$R5/extra.txt"; printf "$CD" 4 4 >"$R5/doc.md"; c5 l12
  [ "$(cat "$R5/doc.md")" = "$(printf "$CD" 4 4)" ] && [ "$(wc -l <"$R5/doc.md")" -eq 1 ] && [ ! -e "$R5/extra.txt" ] \
    || { echo "  [gate] anchor-rule fixture: leg L12's two identical citations are not on one line of doc.md"; rc5=1; }
  l12=$(av "$B5"); l12o=$(cat "$OUT")                                # L12: the same citation twice on one line, row 1 -> FAIL
  l12a=$(av "$(printf 'doc.md\trefs.md\t2\tselftest row: the alpha entry, named twice')"); l12ao=$(cat "$OUT")   # L12a: row 2 -> PASS
  avb() { ANCHOR_TARGETS="$AT5" LINECITE_BUDGET="$1" verdict_all "$R5" "$2" 1 "" 1 ""; }   # the base given explicitly (--base, $CITGATE_BASE)
  printf "$CA" 4 >"$R5/doc.md"; c5 l13a; b13a=$(fx_git "$R5" rev-parse -q --verify 'HEAD~1^{commit}')
  l13a=$(avb "$B5" "$b13a"); l13ao=$(cat "$OUT")                     # L13a: one citation, row 1, explicit base -> PASS
  printf "$CA$CB" 4 6 >"$R5/doc.md"; c5 l13; b13=$(fx_git "$R5" rev-parse -q --verify 'HEAD~1^{commit}')
  l13=$(avb "$B5" "$b13"); l13o=$(cat "$OUT")                        # L13: a second pointer, explicit base -> FAIL
  # (Codex round 3, finding 6) not a NAME: a name can be this fixture's own branch (init.defaultBranch). An
  # ancestor far beyond the fixture's few commits, checked not to resolve before the leg runs.
  X13='HEAD~9999'
  fx_git "$R5" rev-parse -q --verify "$X13^{tree}" >/dev/null 2>&1 \
    && { echo "  [gate] anchor-rule fixture: leg L13x's base $X13 resolves, so the leg did not measure an unresolvable base"; rc5=1; }
  l13x=$(avb "$B5" "$X13"); l13xo=$(cat "$OUT")                      # L13x: the wrapper's base IS explicit: unresolvable -> ERROR
  [ -n "$b13a" ] && [ -n "$b13" ] && [ "$b13a" != "$b13" ] && [ "$b13" != "$(fx_git "$R5" rev-parse HEAD)" ] \
    || { echo "  [gate] anchor-rule fixture: legs L13a and L13 did not get two resolvable bases behind HEAD"; rc5=1; }
  # (Codex round 4, finding 4) a range, a directory before the file name, and two different citations on one
  # line, from a file with no row: the list is compared whole, so a range cut short, or a directory added,
  # dropped or doubled, is not the line. The target is documentation/deep.md; no budget row is given.
  printf '**Deep 2003.** The delta_ledger_entry text.\nIts second line.\n' >"$R5/documentation/deep.md"
  printf 'The `delta_ledger_entry` entry is at documentation/deep.md:%d-%d and its first line is deep.md:%d.\n' 1 2 1 >"$R5/far.md"; c5 l14
  l14=$(ANCHOR_TARGETS='documentation/deep.md' LINECITE_BUDGET='' verdict_all "$R5" HEAD "" "" 1 ""); l14o=$(cat "$OUT")
  # (Codex round 4, finding 5) the base is MEASURED, not only reported. One line is inserted above both cited
  # lines of refs.md and committed, the citations left as they were. From the commit before it, leg A reports
  # both as shifted; from HEAD, given just as explicitly, it reports none.
  mk_r5 '# an inserted line\n'; c5 l15
  b15=$(fx_git "$R5" rev-parse -q --verify 'HEAD~1^{commit}'); h15=$(fx_git "$R5" rev-parse -q --verify 'HEAD^{commit}')
  B15=$(printf 'doc.md\trefs.md\t2\tselftest row: both entries')
  l15=$(avb "$B15" "$b15"); l15o=$(cat "$OUT")                       # L15: base = the commit before the insertion -> FAIL, leg A
  l15h=$(avb "$B15" "$h15"); l15ho=$(cat "$OUT")                     # L15h: base = HEAD, explicit -> PASS, nothing shifted
  [ -n "$b15" ] && [ -n "$h15" ] && [ "$b15" != "$h15" ] && [ "$(sed -n 1p "$R5/refs.md")" = '# an inserted line' ] \
    && [ "$(cat "$R5/doc.md")" = "$(printf "$CA$CB" 4 6)" ] \
    || { echo "  [gate] anchor-rule fixture: leg L15 did not get a committed insertion under two unmoved citations and two bases"; rc5=1; }
  # (Codex round 3, finding 9) every leg that lists citing lines compares the WHOLE line, as a fixed string:
  # a list with an entry missing, or a file name with another character for its dot, is not the line.
  afail() { # $1 citing file  $2 count  $3 row  then (citing line, cited line) pairs -> the whole `above` line
    local f=$1 n=$2 b=$3 s=""; shift 3
    while [ $# -ge 2 ]; do s="$s${s:+, }$(printf '%s:%d refs.md:%d' "$f" "$1" "$2")"; shift 2; done
    printf "VERDICT FAIL anchor rule (Q-1288): %s cites refs.md by line number %d time(s), above its LINECITE_BUDGET row (%s) -- point at the entry's anchor instead, refs.md#<id>, or revision-pin a record of a past tree, <file>:N@<sha>: %s" "$f" "$n" "$b" "$s"; }
  abelow() { printf 'VERDICT FAIL anchor rule (Q-1288): %s cites refs.md by line number %d time(s), below its LINECITE_BUDGET row (%d) -- the budget only goes down: lower or drop the row' "$@"; }
  [ "$l0" = PASS ] && grep -qx "$(acount 1 1 1 1)" <<<"$l0o" || { echo "  [gate] leg L0 (one line citation, row 1) gave $l0 or not '$(acount 1 1 1 1)'"; rc5=1; }
  [ "$l1" = FAIL ] && one_v "$l1o" && grep -Fqx "$(afail doc.md 2 1 1 4 3 6)" <<<"$l1o" \
    || { echo "  [gate] leg L1 (a second line citation in the same file) gave $l1 or did not fail alone, naming doc.md line 3"; rc5=1; }
  [ "$l6" = PASS ] && ! grep -q '^COUNT anchor-rule' <<<"$l6o" || { echo "  [gate] leg L6 (plain --all-files) gave $l6 or printed the anchor-rule COUNT line"; rc5=1; }
  [ "$l1a" = PASS ] && grep -qx "$(acount 1 1 1 1)" <<<"$l1ao" || { echo "  [gate] leg L1a (the pointer as an anchor link) gave $l1a, want PASS"; rc5=1; }
  [ "$l1b" = PASS ] && grep -qx "$(acount 1 1 1 1)" <<<"$l1bo" || { echo "  [gate] leg L1b (the pointer with a revision pin) gave $l1b, want PASS"; rc5=1; }
  [ "$l2" = FAIL ] && one_v "$l2o" && grep -Fqx "$(afail other2.md 1 'no row' 1 4)" <<<"$l2o" \
    || { echo "  [gate] leg L2 (a citing file with no row) gave $l2 or did not name other2.md"; rc5=1; }
  [ "$l3" = FAIL ] && one_v "$l3o" && grep -qx "VERDICT FAIL anchor rule (Q-1288): doc.md cites refs.md by line number 0 time(s), below its LINECITE_BUDGET row (1) -- the budget only goes down: lower or drop the row" <<<"$l3o" \
    || { echo "  [gate] leg L3 (the citation removed, row unchanged) gave $l3 or did not say lower or drop"; rc5=1; }
  [ "$l4" = PASS ] && grep -qx "$(acount 1 1 1 1)" <<<"$l4o" || { echo "  [gate] leg L4 (a citation of another target from the same file) gave $l4, want PASS, line-cites=1"; rc5=1; }
  [ "$l5a" = PASS ] && grep -qx "$(acount 1 1 1 1)" <<<"$l5ao" \
    && grep -qx 'COUNT legA2 edited=1 fresh=0 followed=1 moved-with=0 anchored=0 pinned=0 attested=0 repin=0' <<<"$l5ao" \
    || { echo "  [gate] leg L5a (an insertion in the target, the citation re-pointed) gave $l5a, want PASS with the edited citation followed (edited=1 followed=1)"; rc5=1; }
  [ "$l5b" = PASS ] && grep -qx "$(acount 1 1 1 1)" <<<"$l5bo" && grep -qxF "$(printf 'INHUNK doc.md:%d refs.md:%d [refs.md]' 1 5)" <<<"$l5bo" \
    || { echo "  [gate] leg L5b (the cited line edited) gave $l5b, want PASS with the citation reported inside the edited hunk"; rc5=1; }
  [ "$l7a" = PASS ] && grep -qx "$(acount 1 2 2 2)" <<<"$l7ao" || { echo "  [gate] leg L7a (one citation in each of two files, two rows) gave $l7a, want PASS"; rc5=1; }
  [ "$l7" = FAIL ] && [ "$(grep -c '^VERDICT ' <<<"$l7o")" = 2 ] && grep -qx "$(acount 1 1 2 2)" <<<"$l7o" \
    && grep -Fqx "$(abelow doc.md 0 1)" <<<"$l7o" && grep -Fqx "$(afail notes.md 2 1 5 6 7 4)" <<<"$l7o" \
    || { echo "  [gate] leg L7 (one citation moved between files, total equal) gave $l7 or did not name both files"; rc5=1; }
  [ -z "$l8_bad" ] || { echo "  [gate] leg L8 (malformed budget rows) did not give ERROR for:$l8_bad"; rc5=1; }
  [ "$l8z" = PASS ] && grep -qx "$(acount 1 1 1 1)" <<<"$l8zo" || { echo "  [gate] leg L8z (count written 01) gave $l8z, want PASS: the count is a number"; rc5=1; }
  [ "$l9" = FAIL ] && one_v "$l9o" && grep -qx 'VERDICT FAIL budget reason stores a line number (LINECITE_BUDGET row for doc.md -> refs.md, form B1): say what each pointer points at, not where' <<<"$l9o" \
    || { echo "  [gate] leg L9 (a budget reason that stores a line number) gave $l9 or did not fail by the note rule alone"; rc5=1; }
  [ "$l10" = PASS ] && grep -qx "$(acount 1 1 1 1)" <<<"$l10o" || { echo "  [gate] leg L10 (a citation from an excluded ledger path) gave $l10, want PASS, line-cites=1"; rc5=1; }
  [ "$l11" = FAIL ] && one_v "$l11o" && grep -Fqx "$(afail extra.txt 1 'no row' 1 4)" <<<"$l11o" \
    || { echo "  [gate] leg L11 (a citation from a .txt file with no row) gave $l11 or did not fail alone, naming extra.txt"; rc5=1; }
  [ "$l12" = FAIL ] && one_v "$l12o" && grep -qx "$(acount 1 1 2 1)" <<<"$l12o" \
    && grep -Fqx "$(afail doc.md 2 1 1 4 1 4)" <<<"$l12o" \
    || { echo "  [gate] leg L12 (the same citation twice on one line, row 1) gave $l12 or did not fail alone, naming doc.md line 1 twice"; rc5=1; }
  [ "$l12a" = PASS ] && grep -qx "$(acount 1 1 2 2)" <<<"$l12ao" || { echo "  [gate] leg L12a (the same citation twice on one line, row 2) gave $l12a, want PASS, line-cites=2"; rc5=1; }
  [ "$l13a" = PASS ] && grep -qx "$(acount 1 1 1 1)" <<<"$l13ao" || { echo "  [gate] leg L13a (one line citation, row 1, explicit base) gave $l13a, want PASS"; rc5=1; }
  [ "$l13" = FAIL ] && one_v "$l13o" && grep -qx "$(acount 1 1 2 1)" <<<"$l13o" && grep -Fqx "$(afail doc.md 2 1 1 4 3 6)" <<<"$l13o" \
    || { echo "  [gate] leg L13 (a second line citation, explicit base) gave $l13 or did not fail alone, naming doc.md line 3"; rc5=1; }
  [ "$l13x" = ERROR ] && grep -q '^ERROR base ref .* does not resolve to a commit or a tree$' <<<"$l13xo" \
    || { echo "  [gate] leg L13x (an explicit unresolvable base) gave $l13x, want ERROR: legs L13a and L13 did not run with an explicit base"; rc5=1; }
  [ "$l14" = FAIL ] && one_v "$l14o" && grep -Fqx "$(printf "VERDICT FAIL anchor rule (Q-1288): far.md cites documentation/deep.md by line number 2 time(s), above its LINECITE_BUDGET row (no row) -- point at the entry's anchor instead, deep.md#<id>, or revision-pin a record of a past tree, <file>:N@<sha>: far.md:%d documentation/deep.md:%d-%d, far.md:%d deep.md:%d" 1 1 2 1 1)" <<<"$l14o" \
    || { echo "  [gate] leg L14 (a range and a directory-qualified citation on one line, no row) gave $l14 or did not print the whole list"; rc5=1; }
  [ "$l15" = FAIL ] && [ "$(grep -c '^SHIFT ' <<<"$l15o")" -eq 2 ] \
    && grep -Fqx "$(printf 'SHIFT doc.md:%d refs.md:%d [refs.md] -> map %d' 1 4 5)" <<<"$l15o" \
    && grep -Fqx "$(printf 'SHIFT doc.md:%d refs.md:%d [refs.md] -> map %d' 3 6 7)" <<<"$l15o" \
    && [ "$l15h" = PASS ] && ! grep -q '^SHIFT ' <<<"$l15ho" \
    || { echo "  [gate] leg L15 (a committed insertion; base the commit before it, then HEAD) gave $l15 then $l15h, or leg A did not measure from the base it was given"; rc5=1; }
  [ "$rc5" = 0 ] && echo "  [ok] red-test anchor rule (Q-1288): L0=PASS L1=FAIL(new pointer, alone) L1a=PASS(anchor link) L1b=PASS(revision pin) L2=FAIL(no row) L3=FAIL(lower or drop) L4=PASS(other target) L5=PASS(insertion re-pointed, followed; cited line edited, inhunk) L6=PASS(plain: not judged) L7=FAIL(moved, both named) L8=ERROR(0, x, empty reason, not a target, twice) L8z=PASS(01) L9=FAIL(note rule) L10=PASS(excluded path) L11=FAIL(no row, .txt) L12=FAIL(same citation twice on one line; row 2 passes) L13=FAIL(explicit base; one citation passes; unresolvable is an ERROR) L14=FAIL(range, directory, two on one line: whole list) L15=FAIL(shift measured from the given base; none from HEAD)"
  [ "$rc5" = 0 ] || rc=1

  # ---- Q-1299 (found by OpenAI Codex gpt-6.3-astra, Q-1288 rounds 1 and 2; ruled by Fable claude-fable-5-2). Five ways a
  # live line citation was taken for a record or not read at all. One standalone file per form, and a control beside
  # it. The detector is the anchor rule: refs.md is the anchor target and doc.md's row allows ONE line citation, so a
  # planted citation the gate READS makes line-cites=2 and a FAIL that names the plant; one it does not read leaves
  # PASS with line-cites=1. No commit is made: the files are tracked (added), which is all the gate asks.
  # (Every number is a printf ARGUMENT, so this file carries no literal citation of its own.)
  R6="$W/r6"; rc6=0; A6='`alpha_ledger_entry`'; H6=9571377d86c3
  B6=$(printf 'doc.md\trefs.md\t1\tselftest row: the alpha entry')
  mk6() { # a fresh tree, then pairs: <path> <content, read by printf %b>
    rm -rf "$R6"; mkdir -p "$R6/documentation"; fx "$R6" init -q
    printf 'static int kc_widget_count;\n' >"$R6/solve.c"
    printf '# Refs\n\n<a id="alpha"></a>\n**Alpha 1999.** The alpha_ledger_entry text.\n<a id="beta"></a>\n**Beta 2001.** The beta_ledger_entry text.\n' >"$R6/refs.md"
    printf 'The counter `kc_widget_count` lives at solve.c:%d.\n' 1 >"$R6/notes.md"
    printf 'The `alpha_ledger_entry` entry is at refs.md:%d.\n' 4 >"$R6/doc.md"
    while [ $# -ge 2 ]; do mkdir -p "$(dirname "$R6/$1")"; printf '%b\n' "$2" >"$R6/$1"; shift 2; done
    fx "$R6" add -A; }
  s6() { # $1 leg  $2 verdict  $3 line-cites  $4 a string the output must hold, or ''  -- on the tree of the last mk6
    local v o; v=$(ANCHOR_TARGETS=refs.md LINECITE_BUDGET="$B6" verdict_all "$R6" HEAD "" "" 1 ""); o=$(cat "$OUT")
    [ "$v" = "$2" ] && grep -q "^COUNT anchor-rule targets=1 files=[0-9]* line-cites=$3 budget=1\$" <<<"$o" \
      && { [ -z "$4" ] || grep -qF -- "$4" <<<"$o"; } \
      || { echo "  [gate] leg $1 gave $v, or not line-cites=$3${4:+, or not the line '$4'} (want $2)"; rc6=1; }; }
  ar6() { printf 'VERDICT FAIL anchor rule (Q-1288): %s cites refs.md by line number %d time(s)' "$1" "$2"; }
  P6=$(printf 'The %s entry is at refs.md:%d.' "$A6" 4)             # the plain plant: a live citation of the alpha entry
  mk6;                                                    s6 S0  PASS 1 ''                    # no plant
  mk6 plant.md "$P6";                                     s6 S0b FAIL 2 "$(ar6 plant.md 1)"   # the plant is read where nothing hides it
  # (1) R1-5: a path that only BEGINS like a ledger is read; the ledger itself is still excluded
  mk6 documentation/HISTORY.md.example.md "$P6";          s6 S1a FAIL 2 "$(ar6 documentation/HISTORY.md.example.md 1)"
  mk6 documentation/CORRECTIONS.md.new "$P6";             s6 S1b FAIL 2 "$(ar6 documentation/CORRECTIONS.md.new 1)"
  mk6 documentation/CORRECTIONS_INVENTORY.tsv.notes "$P6"; s6 S1c FAIL 2 "$(ar6 documentation/CORRECTIONS_INVENTORY.tsv.notes 1)"
  mk6 documentation/HISTORY.md "$P6";                     s6 S1x PASS 1 'path=1'
  mk6 documentation/CORRECTIONS_INVENTORY.tsv "$P6";      s6 S1y PASS 1 'path=1'
  mk6 reports/evidence/x.md "$P6";                        s6 S1z PASS 1 'path=1'
  # (2) R1-6: after a head written as a link or a backticked name, a wrapped bare number is the HEAD's file
  mk6 doc.md "$(printf '[X](refs.md):%d %s\\n(:%d) `beta_ledger_entry`' 4 "$A6" 6)";  s6 S2a FAIL 2 "$(printf 'doc.md:%d :%d' 2 6)"
  mk6 doc.md "$(printf '`refs.md`:%d %s\\n(:%d) `beta_ledger_entry`' 4 "$A6" 6)";     s6 S2b FAIL 2 "$(printf 'doc.md:%d :%d' 2 6)"
  mk6 doc.md "$(printf 'refs.md:%d %s\\n(:%d) `beta_ledger_entry`' 4 "$A6" 6)";       s6 S2x FAIL 2 "$(printf 'doc.md:%d :%d' 2 6)"   # the plain head was read before
  # (3) R1-7: a revision exclusion needs a COMMIT ID, in the citation's own clause
  mk6 plant.md "$(printf 'The %s entry is at refs.md:%d@HEAD' "$A6" 4)";              s6 S3a FAIL 2 "$(ar6 plant.md 1)"
  mk6 plant.md "$(printf 'The %s entry is at refs.md:%d@' "$A6" 4)";                  s6 S3b FAIL 2 "$(ar6 plant.md 1)"
  mk6 plant.md "$(printf 'The %s entry is at refs.md:%d@main' "$A6" 4)";              s6 S3c FAIL 2 "$(ar6 plant.md 1)"
  mk6 plant.md "$(printf 'git show HEAD:refs.md and now read refs.md:%d %s' 4 "$A6")"; s6 S3d FAIL 2 "$(ar6 plant.md 1)"
  mk6 plant.md "$(printf 'Now refs.md:%d holds it. Old solve.c:%d at %s.' 4 1 $H6)";  s6 S3e FAIL 2 "$(ar6 plant.md 1)"   # the revision is the NEXT sentence's
  mk6 plant.md "$(printf 'Old solve.c:%d at %s. Now refs.md:%d holds it.' 1 $H6 4)";  s6 S3f FAIL 2 "$(ar6 plant.md 1)"   # ... the sentence BEFORE
  mk6 plant.md "$(printf '| refs.md:%d | old solve.c:%d at %s |' 4 1 $H6)";           s6 S3g FAIL 2 "$(ar6 plant.md 1)"   # ... the next table cell
  mk6 plant.md "$(printf 'The %s entry is at refs.md:%d@%s' "$A6" 4 $H6)";            s6 S3x PASS 1 'at-N=1'
  mk6 plant.md "$(printf 'The entry was at refs.md:%d at %s.' 4 $H6)";                s6 S3y PASS 1 'rev-pin=1'
  mk6 plant.md "$(printf 'git show %s^:refs.md and there refs.md:%d %s' $H6 4 "$A6")"; s6 S3z PASS 1 'git-show=1'
  mk6 plant.md "$(printf 'Pinned at %s: see refs.md:%d.' $H6 4)";                     s6 S3w PASS 1 'rev-pin=1'
  # (4) R1-8: an attribute does not hide a tracked text file; a file with a NUL byte is binary by content
  mk6 hidden.md "$P6" .gitattributes 'hidden.md -diff';   s6 S4a FAIL 2 "$(ar6 hidden.md 1)"
  mk6 hidden.md "$P6" .gitattributes 'hidden.md binary';  s6 S4b FAIL 2 "$(ar6 hidden.md 1)"
  mk6 blob.md "\\0$P6";                                   s6 S4x PASS 1 'binary-file=1'
  mk6 late.md "$P6\\n$(printf '%09000d' 0)\\0";           s6 S4y FAIL 2 "$(ar6 late.md 1)"    # a NUL byte past the first 8000 bytes: text, as git reads it
  # (5) R2-8: a number written in another script's digits is not a line number, alone or beside an ASCII citation
  mk6 plant.md "$(printf 'The %s entry is at refs.md:' "$A6")\\xd9\\xa1.";            s6 S5a PASS 1 ''
  mk6 plant.md "$(printf 'The %s entry is at refs.md:' "$A6")\\xd9\\xa1.\\n\\n$(printf 'Also `kc_widget_count` at solve.c:%d.' 1)"
  s6 S5b PASS 1 'legB total=3 '          # the file IS read (its solve.c citation is the third): the other number is not
  mk6 doc.md "$(printf 'refs.md:%d %s\\n(:' 4 "$A6")\\xd9\\xa1) \`beta_ledger_entry\`"
  s6 S5c PASS 1 ''                       # nor is a bare wrapped one, after a head that would lend it a file
  [ "$rc6" = 0 ] && echo "  [ok] red-test Q-1299: S0=PASS S0b=FAIL(plain plant) S1a-c=FAIL(near-ledger names read) S1x-z=PASS(ledgers, evidence/) S2a,b=FAIL(link and backtick heads carry the wrapped number) S3a-d=FAIL(@HEAD, bare @, @main, git show HEAD) S3e-g=FAIL(revision in another sentence or cell) S3w-z=PASS(commit id in the clause, glued, git show) S4a,b=FAIL(attribute hides nothing) S4x=PASS(NUL byte) S4y=FAIL(NUL past 8000 bytes: text) S5a-c=PASS(non-ASCII digit is no line)"
  [ "$rc6" = 0 ] || rc=1

  # ---- The caller's git configuration does not change what the gate reads (found by Fable, claude-fable-5-2, while
  # ruling on Q-1316; this is the checker's part, in every mode, not only the self-test's). Each tree is judged twice
  # against the same base TREE: under this self-test's empty configuration, then under a configuration file that sets
  # colour on, an order file that does not exist, joined hunks, another diff algorithm, the indent heuristic off and
  # an attributes file calling *.md binary. solve.c gains 3 lines after line 6 and 1 after line 11; doc.md's unanchored citation of line 9 is unmoved.
  RU="$W/ru"; mkdir -p "$RU"; rcu=0; fx "$RU" init -q
  for i in $(seq 1 12); do [ "$i" = 1 ] && echo 'static int kc_widget_count = 0;' || echo "int filler_$i;"; done >"$RU/solve.c"
  printf 'The counter `kc_widget_count` lives at solve.c:%d.\n\nSee also solve.c:%d for the rest.\n' 1 9 >"$RU/doc.md"
  fx "$RU" add -A; BU=$(fx_git "$RU" write-tree)       # the index holds the base; the edit below is not added
  { sed -n 1,6p "$RU/solve.c"; printf 'int ins_1;\nint ins_2;\nint ins_3;\n'; sed -n 7,11p "$RU/solve.c"; echo 'int ins_4;'; sed -n 12p "$RU/solve.c"; } >"$RU/s2"
  mv "$RU/s2" "$RU/solve.c"
  printf '*.md -diff\n' >"$W/u.attr"
  printf '[diff]\n\tinterHunkContext = 5\n\torderFile = %s\n\talgorithm = histogram\n\tindentHeuristic = false\n[color]\n\tui = always\n\tgrep = always\n\tdiff = always\n[core]\n\tattributesFile = %s\n' \
    "$W/no-such-order-file" "$W/u.attr" >"$W/u.cfg"
  SU=$(printf 'SHIFT doc.md:%d solve.c:%d -> map %d' 3 9 12)
  u0=$(verdict_all "$RU" "$BU" 1 ""); u0o=$(cat "$OUT")
  u1=$(export GIT_CONFIG_GLOBAL="$W/u.cfg"; verdict_all "$RU" "$BU" 1 ""); u1o=$(cat "$OUT")
  # the second tree separates the diff algorithms: two lines go, and myers maps old line 5 to 4 where histogram
  # maps it to 2 (both are valid diffs of the same change; the text of line 5 stands on both)
  RA="$W/ra"; mkdir -p "$RA"; fx "$RA" init -q
  printf '%s\n' 'int c;' 'int b;' '}' 'int c;' '}' 'int c;' 'int a;' 'int c;' 'int a;' 'static int kc_widget_count = 0;' >"$RA/solve.c"
  printf 'The counter `kc_widget_count` lives at solve.c:%d.\n\nSee also solve.c:%d for the rest.\n' 10 5 >"$RA/doc.md"
  fx "$RA" add -A; BA=$(fx_git "$RA" write-tree)
  printf '%s\n' 'int c;' '}' 'int c;' '}' 'int a;' 'int c;' 'int a;' 'static int kc_widget_count = 0;' >"$RA/solve.c"
  SA=$(printf 'SHIFT doc.md:%d solve.c:%d -> map %d' 3 5 4)
  u2=$(verdict_all "$RA" "$BA" 1 ""); u2o=$(cat "$OUT")
  u3=$(export GIT_CONFIG_GLOBAL="$W/u.cfg"; verdict_all "$RA" "$BA" 1 ""); u3o=$(cat "$OUT")
  # the third separates the indent heuristic: one `int a;` is added beside another; with the heuristic (git's
  # default) the new line is the first of the two and old line 2 moves to 3, without it old line 2 stays
  RI="$W/ri"; mkdir -p "$RI"; fx "$RI" init -q
  printf '%s\n' '' 'int a;' '  x();' '}' '}' 'static int kc_widget_count = 0;' >"$RI/solve.c"
  printf 'The counter `kc_widget_count` lives at solve.c:%d.\n\nSee also solve.c:%d for the rest.\n' 6 2 >"$RI/doc.md"
  fx "$RI" add -A; BI=$(fx_git "$RI" write-tree)
  printf '%s\n' '' 'int a;' 'int a;' '  x();' '}' '}' 'static int kc_widget_count = 0;' >"$RI/solve.c"
  SI=$(printf 'SHIFT doc.md:%d solve.c:%d -> map %d' 3 2 3)
  u4=$(verdict_all "$RI" "$BI" 1 ""); u4o=$(cat "$OUT")
  u5=$(export GIT_CONFIG_GLOBAL="$W/u.cfg"; verdict_all "$RI" "$BI" 1 ""); u5o=$(cat "$OUT")
  [ "$u0" = FAIL ] && grep -qxF "$SU" <<<"$u0o" && grep -q ' hunks=2 .* shifted=1 inhunk=0$' <<<"$u0o" \
    || { echo "  [gate] leg U0 (two insertions around an unmoved citation, empty configuration) gave $u0 or did not print '$SU' from two hunks"; rcu=1; }
  [ "$u2" = FAIL ] && grep -qxF "$SA" <<<"$u2o" \
    || { echo "  [gate] leg U2 (a change two diff algorithms read differently, empty configuration) gave $u2 or did not print '$SA'"; rcu=1; }
  [ "$u4" = FAIL ] && grep -qxF "$SI" <<<"$u4o" \
    || { echo "  [gate] leg U4 (a line added beside its twin, empty configuration) gave $u4 or did not print '$SI'"; rcu=1; }
  if [ "$(GIT_CONFIG_GLOBAL="$W/u.cfg" git config --global --get diff.interHunkContext 2>/dev/null)" = 5 ]; then
    [ "$u1" = FAIL ] && grep -qxF "$SU" <<<"$u1o" && grep -q ' hunks=2 .* shifted=1 inhunk=0$' <<<"$u1o" \
      || { echo "  [gate] leg U1 (the same tree under a caller's colour, order-file, hunk-joining and attribute settings) gave $u1 or did not print '$SU' from two hunks -- the gate read the caller's configuration"; rcu=1; }
    [ "$u3" = FAIL ] && grep -qxF "$SA" <<<"$u3o" \
      || { echo "  [gate] leg U3 (the same change under diff.algorithm=histogram) gave $u3 or did not print '$SA' -- the hunk map followed the caller's algorithm"; rcu=1; }
    [ "$u5" = FAIL ] && grep -qxF "$SI" <<<"$u5o" \
      || { echo "  [gate] leg U5 (the same line under diff.indentHeuristic=false) gave $u5 or did not print '$SI' -- the hunk map followed the caller's heuristic"; rcu=1; }
    [ "$rcu" = 0 ] && echo "  [ok] red-test caller's git configuration: U0=FAIL(shift, two hunks) U1=FAIL(the same under a caller's colour, order file, joined hunks, attributes) U2=FAIL(map 4) U3=FAIL(the same under another diff algorithm) U4=FAIL(map 3) U5=FAIL(the same with the indent heuristic off)"
  else
    [ "$rcu" = 0 ] && echo "  [ok] red-test caller's git configuration: U0=FAIL U2=FAIL U4=FAIL; U1, U3 and U5 NOT RUN -- this git does not read GIT_CONFIG_GLOBAL (older than 2.32), so no configuration could be planted"
  fi
  [ "$rcu" = 0 ] || rc=1
  # Q-1310 / Q-1312: the note rule in the ALL and CONTENT tables (legs IN, Q4N; the TARGET table is leg M6N, above,
  # and leg M6P without --all-targets), the twelve (table, form) pairs judged, and the line-break legs CR1-CR9
  _npw="ALL:B1 ALL:B2 ALL:B3 ALL:B4 CONTENT:B1 CONTENT:B2 CONTENT:B3 CONTENT:B4 TARGET-plain:B2 TARGET:B1 TARGET:B2 TARGET:B3 TARGET:B4"
  _npg=$(tr ' ' '\n' <<<"$_np" | sed '/^$/d' | LC_ALL=C sort | tr '\n' ' '); _npg=${_npg% }
  [ "$_npg" = "$_npw" ] || { echo "  [gate] the note legs judged (table:form) '$_npg', want the twelve pairs and TARGET-plain:B2 once each"; rc=1; }
  [ -z "$in_bad" ] || { echo "  [gate] leg IN (the I pin, ALL table, with a line number in its note) did not FAIL alone, naming the row and form exactly, for:$in_bad"; rc=1; }
  [ -z "$m6p_bad" ] || { echo "  [gate] leg M6P (the M6 pin with a line number in its note, plain --all-files) did not FAIL alone, naming the row and form exactly, for:$m6p_bad"; rc=1; }
  [ -z "$q4n_bad" ] || { echo "  [gate] leg Q4N (the Q4 content pin, CONTENT table, with a line number in its note) did not FAIL alone, naming the row and form exactly, for:$q4n_bad"; rc=1; }
  [ -z "$_cr_bad" ] || { echo "  [gate] the line-break legs did not give ERROR alone, naming the characters, table, line and text exactly, for:$_cr_bad"; rc=1; }
  [ "$_nl_ctl" = " B1(FAIL)" ] || { echo "  [gate] control: note_leg, given a hash the row does not carry, recorded '$_nl_ctl', want ' B1(FAIL)' -- a failure of a note leg would not be reported as such"; rc=1; }
  [ "$_cr_ctl" = " CRX(ERROR)" ] || { echo "  [gate] control: cr_leg, given a character the line does not hold, recorded '$_cr_ctl', want ' CRX(ERROR)' -- a failure of a line-break leg would not be reported as such"; rc=1; }
  [ -z "$in_bad$m6n_bad$m6p_bad$q4n_bad$_cr_bad" ] && [ "$_npg" = "$_npw" ] && [ "$_nl_ctl" = " B1(FAIL)" ] && [ "$_cr_ctl" = " CRX(ERROR)" ] && echo "  [ok] red-test pin tables (Q-1310, Q-1312): IN/M6N/Q4N=FAIL(note stores a line: B1 B2 B3 B4 in ALL, TARGET, CONTENT, each alone, fixed-text compare) M6P=FAIL(the same without --all-targets) CR1-CR9=ERROR(line break in a table line: note, comment, CRLF, TARGET, CONTENT, VT+LS, LINECITE_BUDGET NEL, ANCHOR_TARGETS, two lines at once)"
  if [ "$rc" = 0 ]; then echo "  [ok] red-test A2/tsv/hash/rarity: N0=PASS N1=FAIL(repin-restale, A2 alone) N2=PASS N3=FAIL N4=PASS(attested) N4b=PASS N5=FAIL(attested content changed, alone) N6=FAIL(.tsv) N7=PASS N8=FAIL(pinned content changed) N9=FAIL N10=FAIL(rule off, content rule) N10b=PASS(rule off, content-pinned) N11=PASS N12=FAIL(codex-id scoped to its own citation)"
                         echo "CITATION_LINE_GATE=PASS"; exit 0
  else echo "CITATION_LINE_GATE=FAIL"; exit 40; fi
fi

if [ "${1:-}" = "--all-files" ]; then
  shift
  BASEREF="${CITGATE_BASE:-HEAD}"; BASE_EXPLICIT="${CITGATE_BASE:+1}"; ALLT=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --base) [ $# -ge 2 ] || { echo "  [ERROR] --base needs a ref"; echo "CITATION_LINE_GATE=ERROR"; exit 41; }
              BASEREF="$2"; BASE_EXPLICIT=1; shift 2 ;;
      --all-targets) ALLT=1; shift ;;
      *) echo "  [ERROR] usage: $0 --all-files [--all-targets] [--base REF]"; echo "CITATION_LINE_GATE=ERROR"; exit 41 ;;
    esac
  done
  # Q-956: name the tree this run measured (HEAD's tree when tracked content equals HEAD, else DIRTY,
  # NONE outside a git work tree), so prepush_verdict_record.sh can bind this log to its record.
  _ct=$(git -C "${CITGATE_ROOT:-$PWD}" rev-parse -q --verify 'HEAD^{tree}' 2>/dev/null) || _ct=NONE
  [ "$_ct" = NONE ] || { git -C "${CITGATE_ROOT:-$PWD}" diff --quiet HEAD -- 2>/dev/null \
    && git -C "${CITGATE_ROOT:-$PWD}" diff --cached --quiet HEAD -- 2>/dev/null; } || _ct=DIRTY
  V=$(verdict_all "${CITGATE_ROOT:-$PWD}" "$BASEREF" "$BASE_EXPLICIT" "$ALL_PINS" "$ALLT" "$TARGET_PINS" "$CONTENT_PINS")
  # (F05-011#19) the clean-tree check above runs BEFORE measuring; the bytes the checker actually read
  # are held to HEAD's blobs as it read them, so a file changed during the run and restored before the
  # record is written cannot lend the committed tree a PASS it did not earn.
  if [ "$_ct" != NONE ] && [ "$_ct" != DIRTY ] && ! grep -q '^MEASURED_BYTES_EQUAL_HEAD YES ' "$OUT"; then _ct=DIRTY; fi
  print_all
  # Q-1367: under --all-targets, a run that inherits either anchor-rule override, empty or not, says so on one
  # line. Both empty switch the rule off, and the census line alone (targets=0) does not say why.
  if [ "$ALLT" = 1 ]; then
    _ov=""
    for _n in CITGATE_ANCHOR_TARGETS CITGATE_LINECITE_BUDGET; do
      if [ -n "${!_n+x}" ]; then if [ -n "${!_n}" ]; then _ov="$_ov $_n=set"; else _ov="$_ov $_n=empty"; fi; fi
    done
    [ -z "$_ov" ] || echo "  [override]$_ov: the anchor rule read this from the environment, not from the gate's own tables (both empty switch the rule off)"
  fi
  echo "CITATION_LINE_GATE_TREE=$_ct"
  # Q-572 CONTENT RULE -- BLOCKING since batch 32: an unreviewed content-weak landing, or a reviewed
  # pin that no longer matches one, is a VERDICT FAIL (so CITATION_LINE_GATE=FAIL). Its own token is
  # printed beside the verdict so a consumer can tell which rule failed.
  _cr=$(sed -n 's/^CONTENTRULE \(PASS\|FAIL\)$/\1/p' "$OUT")
  [ -n "$_cr" ] && echo "CITATION_CONTENT_RULE=$_cr"
  echo "CITATION_LINE_GATE=$V"
  case "$V" in PASS) exit 0 ;; ERROR) exit 41 ;; *) exit 40 ;; esac
fi

V=$(verdict_of "$DOC" "$SRC" "$BUDGET" "$KNOWN_KEYS")
sed -n 's/^COUNT /  [cite] /p;s/^NEW /  [NEW] /p;s/^VERDICT FAIL /  [FAIL] /p;s/^VERDICT-CONT /         /p;s/^VERDICT PASS /  [ok] /p;s/^ERROR /  [ERROR] /p' "$OUT"
echo "CITATION_LINE_GATE=$V"
case "$V" in PASS) exit 0 ;; ERROR) exit 41 ;; *) exit 40 ;; esac
