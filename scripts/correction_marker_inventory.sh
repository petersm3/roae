#!/usr/bin/env bash
# correction_marker_inventory.sh — step 1 of the inline-correction hygiene work: every inline
# correction MARKER in the public markdown, and whether a doc gate depends on it.
#
# WHAT IT IS
#   The inline markers (`⚠ **[CORRECTED …]**`, `[WITHDRAWN …]`, `[RETRACTED …]`, `[SUPERSEDED …]`,
#   "now reads") are to move into documentation/CORRECTIONS.md so that each document reads as its
#   corrected self. A marker does one of three jobs, and only the first is safe to move as it
#   stands:
#     class 1  redundant     — the current text already reads correctly without it;
#     class 2  load-bearing  — without it a reader could re-derive the withdrawn claim from text
#                              that was not changed; the surrounding text must be rewritten first;
#     class 3  gate-anchored — a doc gate's verdict depends on it, so the gate must be re-anchored
#                              (and shown red on a planted violation) before the marker moves.
#                              Once every leg of a row is re-anchored (the REANCHORED table, Q-937)
#                              the row reads `reanchored:<leg>=<anchor>` instead: the marker may
#                              move, provided it leaves that anchor behind.
#   This script decides class 3 MECHANICALLY and records which gate leg it is. Classes 1 and 2
#   are an editorial judgement; a row nobody has reviewed yet says `1|2` and `unreviewed`, and a
#   reviewed row carries its verdict from the REVIEWED table below, keyed on the line's content.
#
# HOW CLASS 3 IS DECIDED (ablation, not a keyword list)
#   Several gates treat marker vocabulary as "this is narration, not a claim" and exempt the
#   line or paragraph (GATE 27's MARK, the NARR/CORRM patterns of later gates, the `[CORRECTED …]`
#   span strip of the derived-figure gates). Reading ~50 such patterns and guessing which marker
#   each one needs is the error-prone route. Instead the script MEASURES it: it copies the tree
#   twice, deletes every marker span in one copy (newlines kept, so no line moves), runs
#   `scripts/doc_gates.sh` (all) and `scripts/citation_line_gate.sh --all-files --all-targets` in
#   both copies, and diffs the output. A new output line that cites `FILE.md:N` is attributed to
#   every marker whose span covers line N or whose block (the table row for a table line, else the
#   blank-line paragraph) contains N. The gate section the new line appears under is the leg.
#   A changed line that cites no line is handled by shape: the citation gate's `A.md->B[key]` pin
#   form is tied to the marker in A whose block holds `key`; a FINDING ([FAIL]/[note]/…) naming a
#   file is tied to the markers whose block holds a string the finding quotes, else to every marker
#   in that file (leg suffixed `(file)`); GATE 2's doc-to-code leg's stale-row finding
#   (`scripts/cli_doc_to_code_rows.tsv:N: DOC.md no longer names --flag; remove the row`, Q-1329) is tied
#   to the markers of DOC.md whose span holds `--flag` as a whole token, and to no other marker: the row
#   rests on that span, and must be removed in the commit that moves the marker. With no such span the
#   finding stays UNATTRIBUTED; it is never spread over the file. A COUNT line ([ok]/[info]/[cite] …) means the gate's
#   population moved, and becomes a `population` row (class `3?`, per gate and file), because no
#   single marker can be named from it. Those rows are what makes the verdict INCOMPLETE.
#   GATE 13 (a TR body edit needs a revision row; report-only) changes on ANY edit and is recorded
#   as one `any-edit` row, not as evidence against any marker.
#   The ablation is conservative in one direction: all markers are removed at once, so a gate that
#   only fails once EVERY marker is gone is attributed to each marker in the cited block, never
#   missed. It deletes the whole span, including any withdrawn wording quoted inside it, which is
#   what moving the marker into the ledger would do.
#   LIMIT, stated 2026-12-18 (Q-1296, CX-37H-W). The joint run does not test each marker in isolation.
#   A gate can fail when ONE marker is removed and pass again when all are removed. The rules can
#   also read a diagnostic as a count or treat its file as already explained by another marker.
#   Such a dependency CAN BE MISSED even when another diagnostic gives the marker a leg.
#   With no leg from any source, a reviewed marker reads class 1 or 2 and an unreviewed one `1|2`.
#   One missed dependency was found by measuring the published tree. A marker of SOLVE_PY_CLI.md
#   holds a solve.c citation covered by a content pin of the citation gate. Removing the marker
#   alone fails that gate. The table said class 2. SOLO_MEASURED below records the measurement.
#   Classes 1 and 2 therefore record the absence of an assigned leg. A gate may still depend on
#   the marker, and COMPLETE does not cover that difference. A proposed move of a marker should
#   be checked with the gates themselves. A general repair remains open under Q-1296.
#
# WHAT IS A MARKER, AND WHAT IS NOT
#   kind=marker     a bracketed `[CORRECTED`, `[CORRECTION <date>`, `[WITHDRAWN`, `[RETRACTED`,
#                   `[SUPERSEDED` span (token column: the word as written, upper case). Ablated.
#                   Also the PARENTHESISED form (Q-935, 2026-10-02), e.g. `⚠ *(Corrected 2026-09-20,
#                   Q-123: this read …)*` or `(Superseded 2026-08-03 — …)`: an opening parenthesis
#                   directly before Corrected/Correction/Superseded/Withdrawn/Retracted (any case),
#                   and then the MARKER SHAPE: a YYYY-MM-DD date within 40 characters inside the same
#                   parenthesis (a line break allowed, a blank line not), or a `:`/`—`/`–` right after
#                   the word. Prose that merely contains the word in a parenthesis ("(corrected for
#                   drift)", "(correction 4)", "§6 (retracted)") has neither, and is not a marker.
#                   Its token column is the word in Title case (`Corrected`, `Superseded`, …), so the
#                   two forms stay distinguishable: upper case = bracketed, Title case = parenthesised.
#                   The span is the parenthesis (nesting counted, bounded by the paragraph), widened
#                   over a leading `⚠ ` and an italic/bold `*`/`**` that is closed right after it.
#                   Before 2026-10-02 the inventory could not see this form at all (CX-166 item 5).
#   kind=narration  the prose phrase "now reads". Ablated by deleting the phrase.
#   kind=ledger-link a `[CORRECTIONS.md](…)` / `[CORRECTIONS CX-NN](…)` / `[RETRACTED_PHRASES.tsv](…)`
#                   LINK (any bracket that is a link's text). Not a marker: it is the back-pointer
#                   form this work moves markers TO. Counted, never ablated.
#                   (A plain `grep '\[CORRECTION'` counts these as markers; most `[CORRECTION`
#                   hits in this corpus are these links.)
#   kind=changelog  a revision-history row (`| vN.M |`). The report's own changelog, read by
#                   GATE 12/13. Counted, never ablated, never moved.
#   CORRECTIONS.md and HISTORY.md are excluded: both are append-only ledgers.
#   SCOPE, stated 2026-12-02 (Q-1137, CX-37H-H): "every inline correction MARKER" above means the forms listed here
#   and no others. Most dated notes that carry a CX id are not in them: the `"…" until DATE, CX-…` form (which
#   quotes withdrawn wording), `⚠ **[DATE, CX-…]**` / `⚠ *(DATE, CX-…: …)*`, `[SCOPED …` / `[Scoped …`, and
#   `(updated|labelled|qualified|added|Note DATE, CX-…`. Measured on 1b0bb9d2: 282 of 363 CX-bearing note lines have
#   no row. Those are never ablated, so a gate's dependence on them is not measured, and COMPLETE does not cover
#   them. Widening the grammar (with known answers and a full re-review) is not done.
#   An undated label in other words, such as `Amendment:`, is not seen (Q-1209, CX-37K-P: a stated limit; the corpus
#   has none, and a label in free words has no shape to find).
#
# USAGE (the ablation runs the doc gates twice, ~3 minutes on a 16-core box: NOT on a 2-core one)
#   scripts/correction_marker_inventory.sh            # write documentation/CORRECTION_MARKER_INVENTORY.tsv
#   scripts/correction_marker_inventory.sh --stdout   # the same TSV on stdout
#   scripts/correction_marker_inventory.sh --list     # enumeration only, no gates run (class column `-`)
#   scripts/correction_marker_inventory.sh --selftest # span/kind known answers on synthetic text
#   CMI_KEEP_LOGS=DIR …                               # also keep the two gate logs in DIR, and
#   scripts/correction_marker_inventory.sh --attribute BASE.log ABL.log   # re-attribute them
#   scripts/correction_marker_inventory.sh --snapshot NEWDIR  # the tree both gate runs read, committed (snapshot())
#   scripts/correction_marker_inventory.sh --ablate SNAPDIR   # blank the marker spans in a --snapshot copy; prints the span count
# Verdict (restated 2026-12-18, Q-1296, CX-37H-W). The default run and --stdout report
# CORRECTION_MARKER_INVENTORY=<COMPLETE|INCOMPLETE|ERROR> on stderr.
#   ERROR      a required check or operation failed, including the positive control below.
# Once the checks and TSV output succeed, the attribution diagnostics decide the verdict.
#   COMPLETE   no line begins UNATTRIBUTED. No attribution finding is outstanding under the
#              rules implemented here. This speaks of this run's attribution only (see LIMIT and SCOPE).
#   INCOMPLETE at least one line begins UNATTRIBUTED. These lines report unreviewed population
#              pairs (`3?` rows), unexplained changed findings, or SOLO_MEASURED keys matching
#              zero or more than one marker line. The TSV is still written.
# --attribute prints the attribution diagnostics and TSV without a COMPLETE or INCOMPLETE verdict.
# A key finding can arise even with identical logs, which with the shipped tables also leaves
# the full run's GATE 27 positive control unsatisfied.
# POSITIVE CONTROL: GATE 27 exempts a withdrawn figure only when its block carries a marker, and
#   this corpus has WITHDRAWN markers beside registered withdrawn figures. If the ablation produces
#   no GATE 27 attribution the detector is blind, and the run is an ERROR, not an empty class 3.
#
# COLUMNS: file  line  kind  token  class  legs  review  line_sha
#   line_sha is the first 12 hex of sha256 of the line's text: it keys the REVIEWED table and
#   tells a reader whether the line still says what was classified. No line text is copied here:
#   quoting a withdrawn phrase into a data file would restate it.
set -uo pipefail; if [ -z "${ROAE_HEAVY_LOCK_HELD:-}" ] && command -v flock >/dev/null 2>&1; then _rhl=${ROAE_HEAVY_LOCK:-${HOME:-/tmp}/.roae_heavy_gate.lock}; if { exec 9>>"$_rhl"; } 2>/dev/null; then flock -n 9 || { echo "correction_marker_inventory.sh: waiting for the heavy-gate lock $_rhl -- another gate chain or full test run holds it (Q-1032)" >&2; flock 9; }; export ROAE_HEAVY_LOCK_HELD=$$; else echo "correction_marker_inventory.sh: [warn] cannot open the heavy-gate lock $_rhl; running unserialised (Q-1032)" >&2; fi; fi   # Q-1032: the heavy-gate lock (explained on the `set` line of the doc-gate entry script)
cd "$(dirname "$0")/.." || { echo "CORRECTION_MARKER_INVENTORY=ERROR cd" >&2; exit 2; }
OUT="documentation/CORRECTION_MARKER_INVENTORY.tsv"
MODE="${1:-write}"

core() {  # core <mode> [args...] — the Python half; modes: list | ablate DIR | attribute BASE ABL
python3 - "$@" <<'PY'
import hashlib, json, os, re, subprocess, sys
# >>> q1158-r3 private tmp (the same block in tr8_merge_pool_integrity_gate.sh, xa_exact_verdict_gate.sh and
# correction_marker_inventory.sh; tests.py checks they match)
# Q-1158 R3 (Codex Q1158 R2 #6, #7): R2 made SIGTERM raise SystemExit. Raised inside an atexit callback, that
# is IGNORED and the process exits 0 with its cleanup cut short; and a TERM between mkdtemp and the
# registration of its cleanup still left the dir. Now one private root holds every temp dir of the process
# (tempfile.tempdir points into it), it is created and its cleanup registered with TERM BLOCKED, the TERM
# handler removes the root itself and ends the process with 128+15, and the exit cleanup removes it with
# TERM blocked, so a TERM during cleanup waits for the removal and then still ends the process with 143.
# LIMIT: SIGKILL; a child process that outlives this one; TMPDIR of child processes is unchanged.
def _q1158_private_tmp():
    import atexit, shutil, signal, tempfile
    st = {"root": None}
    def _flush():
        for f in (sys.stdout, sys.stderr):
            try:
                f.flush()
            except Exception:
                pass
    def _on_term(signum, _frame):
        signal.pthread_sigmask(signal.SIG_BLOCK, {signal.SIGTERM})
        if st["root"]:
            shutil.rmtree(st["root"], True)
        _flush()
        os._exit(128 + signum)
    def _at_exit():
        old = signal.pthread_sigmask(signal.SIG_BLOCK, {signal.SIGTERM})
        if st["root"]:
            shutil.rmtree(st["root"], True)
        st["root"] = None
        signal.pthread_sigmask(signal.SIG_SETMASK, old)   # a TERM that came meanwhile runs _on_term now: rc 143
    old = signal.pthread_sigmask(signal.SIG_BLOCK, {signal.SIGTERM})
    try:
        st["root"] = tempfile.mkdtemp()
        tempfile.tempdir = st["root"]
        atexit.register(_at_exit)
        signal.signal(signal.SIGTERM, _on_term)
    finally:
        signal.pthread_sigmask(signal.SIG_SETMASK, old)
    return st["root"]
# <<< q1158-r3 private tmp

HIT = re.compile(r'\[CORRECTED|\[CORRECTION|now reads|\[WITHDRAWN|\[RETRACTED|\[SUPERSEDED')
# the parenthesised form (Q-935): `(` + the word, then a date in the same parenthesis within 40
# characters (one line break allowed, never a blank line), or a `:`/em/en dash right after the word.
PAREN = re.compile(r'\((?i:(corrected|correction|superseded|withdrawn|retracted))\b'
                   r'(?=(?:[^()\n]|\n(?![ \t]*\n)){0,40}?\b20[0-9]{2}-[0-9]{2}-[0-9]{2}|[ \t]*[:\u2014\u2013])')
CHANGELOG = re.compile(r'^\| *[vV][0-9]')
EXCLUDE = re.compile(r'(^|/)(CORRECTIONS|HISTORY)\.md$')

# REVIEWED — class 1/2 verdicts, keyed (file, line_sha). A key that no longer matches a line is
# reported on stderr (the line changed, so its verdict must be re-read), never silently applied.
# Values are (class, review) and the review is one token (no spaces, no tab): what was decided.
REVIEWED = {
    # Q-1155 (2026-11-21, CX-37G-N): the dated note in DEVELOPMENT.md's pre-flight row says why the one pgrep
    # command became two; the row already reads correctly without it (two bar-free commands, the same check).
    ('documentation/DEVELOPMENT.md', '6c62fe5e11b1'):
        ('1', 'reviewed:dated-note-CX-37G-N;the-row-already-gives-the-two-commands'),
    # Q-1155 (2026-11-21, CX-37G-M): the dated note in TR-12's TR-7 wrap ledger row quotes the old grade; the cell
    # already reads correctly without it (SAT-witnessed, one explicit ordering, the archived output named).
    ('reports/TR12_QUERY_PROGRAM.md', 'cfb09f31467f'):
        ('1', 'reviewed:dated-note-CX-37G-M;the-cell-already-gives-the-SAT-witnessed-grade'),
    # Q-1163 (2026-11-23): a dated note whose marker is load-bearing, because the text it corrects is kept
    # beside it: TR-12's Open Problems row 7 still carries the Q-1134 note it corrects.
    ('reports/TR12_QUERY_PROGRAM.md', 'ebf2c92d0958'):
        ('2', 'reviewed:dated-note-Q-1163;the-Q-1134-note-before-it-still-calls-the-bound-the-maximum-and-a-rounding-exact'),
    # Q1049R6 (2026-11-14, CX-37C-T): two dated notes in the capstone guide that quote the old wording; the
    # sentence each is appended to already reads correctly without it.
    ('reports/CAPSTONE_GUIDE.md', '4a0a9b4a4056'):
        ('1', 'reviewed:dated-note-CX-37C-T;the-sentence-already-gives-the-covered-fraction-bounds'),
    ('reports/CAPSTONE_GUIDE.md', 'e987385a80da'):
        ('1', 'reviewed:dated-note-CX-37C-T;the-sentence-already-names-the-tested-number'),
    # Q1037b (2026-11-06, CX-36X-A, CX-36X-C): withdrawals that keep the original text beside the note.
    ('documentation/CITATIONS.md', '2f0fa1017157'):
        ('1', 'reviewed:dated-note-CX-37B-B-gives-4-testable-pairs'),
    ('documentation/CRITIQUE.md', 'dd648106ba08'):
        ('1', 'reviewed:dated-note-CX-37B-C-explains-the-f4p-labels'),
    ('documentation/KING_WEN_PROVENANCE.md', 'db633b710d00'):
        ('1', 'reviewed:dated-note-CX-37B-B-gives-the-new-counts'),
    ('documentation/SEARCH_SPACE_SIZE.md', '2ad65ec87f4e'):
        ('1', 'reviewed:dated-note-CX-37B-A-bounds-k-by-23'),
    ('documentation/SOLVE_C_CLI.md', '73ac60b66b10'):
        ('1', 'reviewed:dated-note-CX-37B-C-explains-the-f4p-labels'),
    ('documentation/VERIFY.md', '6c2ab2403dd5'):
        ('1', 'reviewed:dated-note-CX-37B-B-gives-the-new-counts'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', 'ba2fbf00faab'):
        ('2', 'reviewed:Q1037b-withdrawal-beside-the-original-text;without-it-the-withdrawn-lower-bound-reads-as-current'),
    ('reports/TR4_SIZE_OF_THE_SPACE.md', 'f66ba492e1de'):
        ('1', 'reviewed:dated-note-CX-37B-A-bounds-k-by-23'),
    ('reports/TR4_SIZE_OF_THE_SPACE.md', 'fb64cc709b92'):
        ('1', 'reviewed:dated-note-CX-37B-A-bounds-k-by-23'),
    ('reports/TR9_PRICING_THE_CONSTRAINTS.md', 'a26b0dda3e84'):
        ('1', 'reviewed:dated-note-CX-37B-C-explains-the-f4p-labels'),
    ('runs/20260422_passA_10T_d64_laggard/README.md', 'ddd43038ce0e'):
        ('2', 'reviewed:Q1037b-withdrawal-beside-the-original-text;without-it-the-withdrawn-estimate-reads-as-current'),
    # Q1037 (2026-11-06, CX-36V-A..D): dated in-place corrections; each line states the corrected value.
    ('documentation/PARTITION_STABILITY_BOUNDARIES.md', 'b080bf30e732'):
        ('1', 'reviewed:Q1037-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('documentation/SOLVE.md', '64d3e30103cb'):
        ('1', 'reviewed:Q1037-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('enumeration/LEADERBOARD.md', 'e79b03f29431'):
        ('1', 'reviewed:Q1037-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('enumeration/LEADERBOARD.md', '619d3f0a9291'):
        ('1', 'reviewed:Q1037-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('enumeration/LEADERBOARD.md', 'e95c160ef73b'):
        ('1', 'reviewed:Q1037-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('enumeration/LEADERBOARD.md', '948ddd868ab4'):
        ('1', 'reviewed:Q1037-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('enumeration/LEADERBOARD.md', '77b1a61b685e'):
        ('1', 'reviewed:Q1037-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('reports/evidence/f11/RESULTS.md', '162bc46ecc6e'):
        ('1', 'reviewed:Q1037-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('reports/evidence/f11/RESULTS.md', '9edd6499ea44'):
        ('1', 'reviewed:Q1037-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('documentation/PARTITION_STABILITY_BOUNDARIES.md', '2435473d9c8c'):
        ('1', 'reviewed:FV2-H-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('documentation/PERFORMANCE_HISTORY.md', '8f0215edb575'):
        ('1', 'reviewed:FV2-H-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('documentation/PERFORMANCE_HISTORY.md', '70288d76905f'):  # added 2026-12-24, Q-1348 (CX-37K-S): the append-only log's dated marker on +4.83%
        ('2', 'reviewed:marker-carries-the-rounding;the-figure-stays-as-written-under-the-append-only-contract'),
    ('documentation/PERFORMANCE_HISTORY.md', '48dca795956e'):
        ('1', 'reviewed:FV2-H-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('documentation/PERFORMANCE_HISTORY.md', 'f560492aad78'):
        ('1', 'reviewed:FV2-H-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('documentation/PERFORMANCE_HISTORY.md', 'c7ce73c0ffbd'):
        ('1', 'reviewed:FV2-H-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('documentation/SOLVE.md', 'eae2169faef6'):
        ('1', 'reviewed:FV2-H-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('documentation/SOLVE.md', '59fd3abf40bf'):
        ('1', 'reviewed:FV2-H-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('reports/TR12_QUERY_PROGRAM.md', '1b28d5b80ba3'):  # re-keyed 2026-11-14, CX-37C-V (was ecd34b2fee0c, itself re-keyed 2026-11-02 FV2-H from 9e4550568aa2; a dated Q-1134 note on the exact rational was added after the marker; verdict re-read, stands)
        ('1', 'reviewed:FV2-H-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    ('runs/20260419_100T_d3_d128westus3/README.md', '10db49377ced'):  # re-keyed 2026-11-15, Q-1140 cloud-sweep B8 (was 1703e96e2580; the scratch disk's tier name reworded; verdict re-read, stands)
        ('1', 'reviewed:FV2-H-dated-correction-keeps-the-old-value;sentence-already-states-the-corrected-value'),
    # tranche 1 (2026-09-26, the f11halfb evidence family). The marker at
    # reports/evidence/f11halfb/README.md:21@5a3b2917 was class 1 and has moved to the ledger, so it
    # is no longer a row here.
    ('reports/evidence/f11halfb/RESULTS.md', 'fd712baff659'):
        ('2', 'stays:the-quoted-recommended-wording-above-it-is-kept-as-TR-2-published-it-and-is-still-inaccurate'),
    ('documentation/F1C5_LAYER_FORMAT.md', '801779b51687'):
        ('1', 'reviewed:text-already-reads-3.29-TB-measured;moving-it-means-rewrapping-lines-105-112'),
    # tranche 2 (2026-10-02, Q-936 (b), batch 34): every row the inventory carried as `1|2 unreviewed`
    # (bracketed and parenthesised markers, and "now reads" narration), each read in its paragraph or
    # table row. Class 1: with the marker deleted, the surrounding text still reads correctly and does
    # not restate the withdrawn claim. Class 2: deleting the marker would leave the withdrawn wording
    # standing, or the marker carries the only statement of a caveat the text depends on, so the text
    # must be rewritten first (Q-938). The review token says which text the verdict rests on.
    # FT3f-docs (2026-11-14, CX-37C-N): ten new dated markers, each read in its sentence. Class 1: the
    # sentence around each marker states the corrected fact, and the marker only records what it said before.
    # ('documentation/DEPLOYMENT.md', 'b2acefcf44d4'), class 1, RETIRED 2026-11-15 (Q-1140 cloud sweep D3): its marker sat in the
    # teardown template that moved to the private operations notes, so the key matched no line. Restore it only if that text returns.
    ('documentation/PERFORMANCE_HISTORY.md', 'fe06af327db9'):
        ('1', 'reviewed:sentence-already-limits-the-public-leg-to-entries-with-commits-and-parameters'),
    ('documentation/PERFORMANCE_HISTORY.md', '8e46fc4202a5'):
        ('1', 'reviewed:sentence-already-excepts-raw-files'),
    ('documentation/PERFORMANCE_HISTORY.md', '0b471e468373'):
        ('1', 'reviewed:sentence-already-says-every-11.2T-cell-is-budgeted'),
    ('documentation/PERFORMANCE_HISTORY.md', '78bbb7f5900e'):
        ('1', 'reviewed:bullet-already-calls-it-a-measured-match'),
    ('documentation/PERFORMANCE_HISTORY.md', 'b921feeefb72'):
        ('1', 'reviewed:sentence-already-says-above-the-100M-selftest'),
    ('documentation/PERFORMANCE_HISTORY.md', '765ae31d892c'):
        ('1', 'reviewed:sentence-already-calls-it-the-likely-mechanism'),
    ('documentation/PERFORMANCE_HISTORY.md', 'ae0f98a42691'):
        ('1', 'reviewed:bullet-already-calls-8.7-percent-an-aggregate-figure'),
    ('documentation/PERFORMANCE_HISTORY.md', 'f049c3d80fa9'):
        ('1', 'reviewed:bullet-already-says-recovery-grows-with-entry-count'),
    ('documentation/PERFORMANCE_HISTORY.md', '6a4f4dee8118'):
        ('1', 'reviewed:bullet-already-says-the-interval-spans-the-whole-builder'),
    # G7b (2026-11-03): two new dated markers, each read in its paragraph. Class 1: the text around each
    # marker states the corrected fact, and the marker only records what the line said before.
    ('documentation/DEPLOYMENT.md', 'da3191129c92'):
        ('1', 'reviewed:paragraph-states-q881-no-merge-of-a-stopped-run'),
    ('documentation/SOLVE_C_CLI.md', 'ab737789e737'):
        ('1', 'reviewed:row-states-brute_dfs_nodes-is-BR.nodes'),
    # ('CLAUDE.md', '00465bcfc043') :116, ('CLAUDE.md', 'a815cd1da874') :118 and ('CLAUDE.md', 'd3a86349b512') :167,
    # all class 1, RETIRED 2026-11-15 (Q-1140 cloud sweep, operator decision D3): the three markers sat in
    # §"Cost control — VM purchase type", which moved verbatim to the private operations notes, so their rows
    # leave the inventory and the keys would be reported stale. Restore them only if that text returns.
    ('CLAUDE.md', 'd63457974d3b'):
        ('1', 'reviewed:bullet-already-reads-14-files'),
    ('CLAUDE.md', 'f0219a4b2b25'):
        ('1', 'reviewed:sentence-already-states-the-lower-bound;note-is-provenance'),
    ('documentation/BOUNDARY_MINIMUM.md', '093856263844'):  # re-keyed 2026-10-17, push group G4 (line edited; verdict re-read, stands)
        ('2', 'reviewed:only-statement-on-the-page-that-the-full-space-minimum-is-at-least-7'),
    ('documentation/BOUNDARY_MINIMUM.md', '5c2b86f94f1e'):
        ('1', 'reviewed:table-already-separates-greedy-set-and-4-set-family'),
    ('documentation/BRANCHES_EXPLAINED.md', '401c7ab46c8e'):
        ('1', 'reviewed:paragraph-above-already-gives-63145664-and-the-893-gap'),
    ('documentation/BRANCHES_EXPLAINED.md', '50090bc50b64'):
        ('1', 'reviewed:clause-already-says-orientation-is-C4s-own-choice'),
    ('documentation/BRANCHES_EXPLAINED.md', 'ab2c4d1a8942'):
        ('1', 'reviewed:row-text-itself-says-withdrawn'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', '0908246c963a'):
        ('1', 'reviewed:paragraph-above-already-gives-the-four-element-tuple'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', '09e80e1e9cde'):
        ('1', 'reviewed:rule-already-reads-about-one-source-enum-wall'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', '25976d2c8868'):
        ('2', 'reviewed:only-statement-that-the-strict-increase-and-coverage-checks-are-not-yet-tooling'),
    # ('documentation/CAMPAIGN_METHODOLOGY.md', '310d85522c49') was read as class 1 (text-already-gives-the-measured-13631-s). Retired 2026-12-14 (Q-1256, CX-37H-P): the row is now class 3 (CITATION LINE GATE, GATE 2c), so the key no longer applies and was reported stale.
    # The marker line did not change. The Q-1256 note on line 1190 names the path of the 560T analyze log, and that path holds `9a968fa2`, the key of this file's pinned HISTORY.md citation; the attribution ties a pin to every marker whose paragraph holds its key. Restore the key if that tie is narrowed (as for DEPLOYMENT.md cbe96c2b4198 below).
    ('documentation/CAMPAIGN_METHODOLOGY.md', '37af802a0fa3'):
        ('1', 'reviewed:paragraph-above-already-says-byte-identical'),
    # ('documentation/CAMPAIGN_METHODOLOGY.md', '3b2d8fa1806c') was read as class 1 (text-already-reads-12.5-min-per-pass). Retired 2026-12-14 (Q-1256, CX-37H-P): the row is now class 3 (CITATION LINE GATE, GATE 2c), so the key no longer applies and was reported stale.
    # The marker line did not change. The Q-1256 note on line 1190 names the path of the 560T analyze log, and that path holds `9a968fa2`, the key of this file's pinned HISTORY.md citation; the attribution ties a pin to every marker whose paragraph holds its key. Restore the key if that tie is narrowed (as for DEPLOYMENT.md cbe96c2b4198 below).
    ('documentation/CAMPAIGN_METHODOLOGY.md', '42581a08033a'):
        ('1', 'reviewed:list-above-already-names-SOLVE_DEPTH'),
    # ('documentation/CAMPAIGN_METHODOLOGY.md', '268015edafc5') was read as class 1 (text-already-re-derives-from-13631-s). Retired 2026-12-14 (Q-1256, CX-37H-P): the row is now class 3 (CITATION LINE GATE, GATE 2c), so the key no longer applies and was reported stale.
    # The marker line did not change. The Q-1256 note on line 1190 names the path of the 560T analyze log, and that path holds `9a968fa2`, the key of this file's pinned HISTORY.md citation; the attribution ties a pin to every marker whose paragraph holds its key. Restore the key if that tie is narrowed (as for DEPLOYMENT.md cbe96c2b4198 below).
    ('documentation/CAMPAIGN_METHODOLOGY.md', '630f88baa2c0'):
        ('1', 'reviewed:item-4-already-carries-depth'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', '66a968966a97'):
        ('1', 'reviewed:text-above-already-restates-the-scan-count'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', '76ce5d6aff9b'):
        ('1', 'reviewed:enclosing-text-already-reads-43876464466-records'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', '891f345e3c04'):
        ('2', 'reviewed:table-header-defers-to-it-for-the-framing-and-checkpoint-caveat'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', '8b8c7ae51401'):
        ('1', 'reviewed:paragraph-above-already-reads-8767x-short'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', '8b9916da816c'):
        ('1', 'reviewed:row-already-says-not-published'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', '8d21139f3080'):
        ('1', 'reviewed:paragraph-already-attributes-1T-sha-differences-to-budget'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', 'a7ff08fb8ac4'):
        ('1', 'reviewed:code-above-already-uses-the-corrected-key'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', 'a8e935dda624'):
        ('1', 'reviewed:bullets-above-already-require-byte-identical-sha'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', 'ac57392ca76f'):
        ('1', 'reviewed:text-already-reads-58.8-percent-and-0.41x'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', 'cde0bab1ab96'):
        ('1', 'reviewed:row-already-separates-the-King-Wen-observation-from-the-verdict'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', 'd91929d6e216'):
        ('1', 'reviewed:paragraph-above-already-explains-the-replacement'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', 'e5f2c082e25c'):
        ('1', 'reviewed:boxed-note-already-reads-consistently'),
    ('documentation/CANONICAL_HASHES.md', '00ff54783292'):
        ('1', 'reviewed:row-no-longer-carries-the-LTO-attribution'),
    ('documentation/CANONICAL_HASHES.md', 'be7c553af1ad'):  # re-keyed 2026-11-14, cloud sweep B6 (was 11fd7b6f2df8; VM size/region/cost words reworded; verdict re-read, stands)
        ('2', 'reviewed:row-still-asserts-the-1T-drift-it-withdraws'),
    ('documentation/CANONICAL_HASHES.md', '18a82188eee5'):
        ('2', 'reviewed:the-drift-gap-note-it-withdraws-is-still-above-it'),
    ('documentation/CANONICAL_HASHES.md', '2663ae1a7c79'):
        ('1', 'reviewed:paragraph-above-already-says-two-per-cell-budgets'),
    ('documentation/CANONICAL_HASHES.md', 'd466c569c3b5'):  # re-keyed 2026-11-14, cloud sweep B6 (was 2e4d45528618; VM size/region/cost words reworded; verdict re-read, stands); re-keyed 2026-11-19, CX-37G-K (was dc9d199b3da5; "Zen 4" -> "Zen 5 family" and a second dated note; the sentence still gives both arms' stddev, verdict stands)
        ('1', 'reviewed:sentence-already-gives-both-arms-stddev'),
    ('documentation/CANONICAL_HASHES.md', '403d25d6040d'):
        ('1', 'reviewed:paragraph-above-already-states-the-corrected-rule'),
    ('documentation/CANONICAL_HASHES.md', '466f5d4840e1'):
        ('1', 'reviewed:convention-already-reads-logical-decompressed-size'),
    ('documentation/CANONICAL_HASHES.md', '50d1907facd1'):
        ('1', 'reviewed:scale-list-already-omits-d2-10T'),
    ('documentation/CANONICAL_HASHES.md', '5e0096ec8528'):
        ('1', 'reviewed:bullet-already-lists-the-real-checks-and-the-shipped-expect-kw'),
    ('documentation/CANONICAL_HASHES.md', '60b8f7a9c810'):
        ('2', 'reviewed:the-sentences-it-withdraws-still-follow-it'),
    ('documentation/CANONICAL_HASHES.md', '63d88d44cf05'):
        ('1', 'reviewed:row-already-gives-2026-04-20-and-edccb16'),
    ('documentation/CANONICAL_HASHES.md', '645bb4f2c6ca'):
        ('1', 'reviewed:bullet-already-drops-the-stack-claim'),
    ('documentation/CANONICAL_HASHES.md', '6baf480affa9'):
        ('2', 'reviewed:the-NOT-REPRODUCIBLE-text-it-withdraws-is-still-above-it'),
    ('documentation/CANONICAL_HASHES.md', '718078bbe242'):
        ('2', 'reviewed:only-thing-withdrawing-the-host-environment-cause-the-bracket-above-gives'),
    # ('documentation/CANONICAL_HASHES.md', 'cb26064afc3d') retired 2026-11-15 (Q-1079, D990): GATE 3 now ties this
    # marker by line (class 3, gate-anchored), so a class-1 review no longer applies to it.
    # 2026-12-23 (Q-1372): the tie is now by content key, in SOLO_ANCHORED; still class 3, still no class-1 review.
    ('documentation/CANONICAL_HASHES.md', '8f5d0299b94d'):
        ('1', 'reviewed:paragraph-no-longer-carries-the-LTO-attribution'),
    ('documentation/CANONICAL_HASHES.md', '3f351eef3978'):  # re-keyed 2026-11-14, cloud sweep B6 (was a35557a8415a; VM size/region/cost words reworded; verdict re-read, stands)
        ('1', 'reviewed:text-already-uses-the-corrected-ratio'),
    ('documentation/CANONICAL_HASHES.md', 'b2334245885b'):
        ('1', 'reviewed:sentence-already-corrected'),
    ('documentation/CANONICAL_HASHES.md', 'c7837a45af23'):
        ('1', 'reviewed:dated-label-on-a-heading;notes-are-the-corrected-version'),
    ('documentation/CANONICAL_HASHES.md', 'e59c2efb1378'):  # re-keyed 2026-12-24, CX-37M-P (was dcb1fc46614d; "30 lines" dropped from a drifted line count (D6); the marker's own text is unchanged; verdict re-read, stands)
        ('1', 'reviewed:text-already-reads-4909e18-and-4900000-T'),
    ('documentation/CANONICAL_HASHES.md', 'eb39ffef9153'):
        ('1', 'reviewed:table-already-carries-the-corrected-floors'),
    ('documentation/CANONICAL_HASHES.md', 'd46663749df0'):  # re-keyed 2026-11-14, cloud sweep B5/B6 (was f601f33c6903; VM size/disk-tier/cost words reworded; verdict re-read, stands)
        ('2', 'reviewed:the-bullet-above-defers-to-it-for-what-the-floor-is'),
    ('documentation/CITATIONS.md', '081a7f35084a'):
        ('1', 'reviewed:caveat-already-says-budgeted-enumeration'),
    ('documentation/CITATIONS.md', '21630a1867e8'):
        ('1', 'reviewed:entries-above-already-carry-anchors'),
    ('documentation/CITATIONS.md', '266b8291222d'):
        ('1', 'reviewed:sentence-already-reads-correctly'),
    ('documentation/CITATIONS.md', '4c6cd6c76ff9'):
        ('1', 'reviewed:sentence-already-records-the-first-hand-read'),
    # ('documentation/CITATIONS.md', '534aabe4016a') was read as class 1 (entry-already-dates-the-read-and-warns).
    # Retired 2026-12-22 (CX-37L-E, H2): the Meyer 1998 note it keyed is taken off the page and recorded in the
    # ledger, so its row leaves the inventory and the key would be reported stale.
    ('documentation/CITATIONS.md', '5914e3df6f6a'):
        ('1', 'reviewed:framing-already-names-the-self-reverse-subgroup'),
    ('documentation/CITATIONS.md', '286cb360240b'):  # re-keyed 2026-12-23, CX-37Q-D (was e42a5f9a4571): this change's pointer is taken off the line; marker text unchanged, verdict re-read, stands
        ('1', 'reviewed:item-already-states-toolchain-scope-and-budget-condition'),
    ('documentation/CITATIONS.md', '61d2ec0c2088'):
        ('1', 'reviewed:passage-already-attributes-the-group-to-Yu-Fans-operation'),
    ('documentation/CITATIONS.md', '6bb134b4104a'):
        ('1', 'reviewed:sentence-already-attributes-the-operations-to-Yu-Fan'),
    ('documentation/CITATIONS.md', '70008db57739'):
        ('1', 'reviewed:sentence-already-says-an-exception-is-forced'),
    ('documentation/CITATIONS.md', '903fed00def5'):
        ('1', 'reviewed:entry-already-drops-the-edition-label'),
    ('documentation/CITATIONS.md', '92a4e556aa0f'):
        ('2', 'reviewed:the-withdrawn-3.3e37-figure-is-still-printed-in-the-sentence'),
    ('documentation/CITATIONS.md', 'a2de01656b7f'):
        ('2', 'reviewed:the-1781-sentence-alone-still-implies-the-withdrawn-no-access-inference'),
    ('documentation/CITATIONS.md', 'a53ab4f07e27'):
        ('1', 'reviewed:entry-already-drops-the-edition-label'),
    # ('documentation/CITATIONS.md', 'a5662de10714') — line 421, class 1 'sentence-already-reads-seventh'
    # in tranche 2 — is now class 3 by the one-file ablation (SOLO_ANCHORED below, GATE 71), so its
    # class-1 verdict is no longer applied and the key is removed rather than left to warn.
    ('documentation/CITATIONS.md', 'bc2854ad3918'):
        ('1', 'reviewed:list-already-omits-the-nonexistent-file'),
    # G5c: CITATIONS.md c3aa04002a63 (line 403) and TR12_QUERY_PROGRAM.md 2c1d251a6490 (line 892) are now class 3
    # (the stricter citation gate and the claim ledger's percentage check see their removal), so their class-1
    # keys are removed rather than left to warn; so are the four DISTRIBUTIONAL_ANALYSIS.md / SOLVE_C_CLI.md
    # content-rule population rows, whose weak-pin list no longer names those files.
    ('documentation/CITATIONS.md', 'cdcd6af5e472'):
        ('1', 'reviewed:entry-already-drops-the-edition-claim'),
    ('documentation/CITATIONS.md', 'd37205177895'):
        ('1', 'reviewed:sentence-already-cedes-priority-to-Zhu-Yuansheng'),
    ('documentation/CITATIONS.md', 'e08aff1054e0'):
        ('1', 'reviewed:line-already-says-orientation-is-definitional'),
    ('documentation/CLAIMS_DECIDED.md', '1d8b91106749'):
        ('1', 'reviewed:clause-already-says-orientation-is-definitional'),
    ('documentation/CLAIMS_DECIDED.md', '3cd5418430f8'):
        ('2', 'reviewed:sentence-above-still-names-two-rows-and-the-promised-follow-up'),
    ('documentation/CLAIMS_DECIDED.md', '5675b59012d1'):
        ('1', 'reviewed:row-already-gives-the-one-5-line-transition'),
    ('documentation/CLAIM_TO_ARTIFACT.md', '2ae9ba270ae1'):
        ('1', 'reviewed:label-text-already-states-the-approx-convention'),
    ('documentation/CLAIM_TO_ARTIFACT.md', '324f7ccfdaf1'):
        ('1', 'reviewed:row-already-records-the-cake_lpr-leg'),
    ('documentation/DEPLOYMENT.md', '043dad8683eb'):
        ('1', 'reviewed:table-already-carries-1820-s'),
    ('documentation/DEPLOYMENT.md', '4a49a542d6ee'):
        ('1', 'reviewed:following-sentences-already-explain-merge-takes-no-arguments'),
    ('documentation/DEPLOYMENT.md', 'a6887a7e7e96'):
        ('1', 'reviewed:item-already-checks-decompressed-length'),
    ('documentation/DEPLOYMENT.md', 'c108685b1733'):
        ('1', 'reviewed:box-already-sizes-from-pre-dedup-records'),
    # ('documentation/DEPLOYMENT.md', 'cbe96c2b4198') was read as class 1 (sentence-already-reads-correctly),
    # but its row is class 3 (CITATION LINE GATE, GATE 2c), so the key never applied and was reported stale.
    # Retired in batch 35; restore it here if both legs are re-anchored.
    ('documentation/DEPLOYMENT.md', 'd79088c2324b'):
        ('1', 'reviewed:item-already-reads-wipe-then-write'),
    ('documentation/DESCRIPTION_LENGTH.md', 'a4a692a42886'):
        ('1', 'reviewed:bare-registry-key-tag;following-sentences-carry-the-correction'),
    ('documentation/DEVELOPMENT.md', '1b52abae68a7'):
        ('1', 'reviewed:narration-inside-a-retired-warning-note;text-reads-correctly'),
    ('documentation/DEVELOPMENT.md', '1ee2c8ff61f6'):
        ('1', 'reviewed:row-already-reads-build-id-sha1'),
    ('documentation/DEVELOPMENT.md', '2236f1c55fc2'):
        ('1', 'reviewed:text-above-already-gives-63145664-and-893'),
    ('documentation/DEVELOPMENT.md', '50ebb2e9e5a5'):   # re-keyed 2026-11-14 (FT3f-docs, F12-009#16: the row's sidecar comparison reworded; verdict re-read, stands)
        ('1', 'reviewed:row-already-reads-proc-pid-exe'),
    ('documentation/DEVELOPMENT.md', '33fde66d7234'):
        ('1', 'reviewed:bullet-already-checks-decompressed-length'),
    ('documentation/DEVELOPMENT.md', '4d55f0fd3e87'):
        ('1', 'reviewed:bullet-already-gives-32768-MB-and-pre-dedup-sizing'),
    ('documentation/DEVELOPMENT.md', '10abfed05ef7'):  # re-keyed 2026-11-14, cloud sweep B5/B6 (was 5d6522ddef0c; VM size/disk-tier/cost words reworded; verdict re-read, stands)
        ('1', 'reviewed:bullet-already-sizes-both-phases-on-general-purpose-VMs'),
    ('documentation/DEVELOPMENT.md', '6c9035ef137d'):
        ('1', 'reviewed:paragraph-already-describes-P1-auto-parallelism'),
    ('documentation/DEVELOPMENT.md', '71e678fefb7c'):
        ('1', 'reviewed:paragraph-above-already-documents-the-public-IP-residual'),
    ('documentation/DEVELOPMENT.md', '87a71c5b578a'):
        ('2', 'reviewed:sentence-above-still-says-no-teardown-trap;the-marker-carries-the-FV2-R-trap-fix'),
    ('documentation/DEVELOPMENT.md', '79ba53ed0166'):
        ('2', 'reviewed:sentence-above-still-says-proc-self-exe;the-marker-carries-the-fix-and-pre-fix-WARN-path'),
    ('documentation/DEVELOPMENT.md', '82e7fe10b5e5'):
        ('1', 'reviewed:item-above-already-reads-as-completed'),
    # new key 2026-11-19, CX-37G-K (Q-1153 v6): the build-flags bullet gained two dated notes ("Zen 4" -> "Zen 5 family";
    # "~2% faster" alone -> both figures). The line already reads correctly without either note.
    ('documentation/DEVELOPMENT.md', '858136639b74'):
        ('1', 'reviewed:bullet-already-reads-Zen-5-family-and-gives-both-means'),
    ('documentation/DEVELOPMENT.md', '8c79421519c1'):
        ('1', 'reviewed:text-already-says-size-equals-stored-size'),
    ('documentation/DEVELOPMENT.md', '9b282f2fc568'):
        ('2', 'reviewed:the-lead-in-above-still-introduces-the-withdrawn-manual-total-recipe'),
    ('documentation/DEVELOPMENT.md', '9fe08b854333'):
        ('1', 'reviewed:sentence-already-scoped-to-observed-reproduction'),
    ('documentation/DEVELOPMENT.md', 'ab81fe2c391b'):
        ('1', 'reviewed:passage-above-already-gives-10-h-single-threaded'),
    ('documentation/DEVELOPMENT.md', 'ad03ebd98448'):  # re-keyed 2026-11-24, Q-1169 (was bb11bb8bf16c; the row's dropped last cell, a dated Q-888 (3) note, moved verbatim into the cell before it; verdict re-read, stands)
        ('2', 'reviewed:the-dated-note-is-what-says-the-rest-of-the-row-predates-the-Q-317-change'),
    ('documentation/DEVELOPMENT.md', 'c510c83c79d4'):
        ('1', 'reviewed:paragraph-already-says-sub_ckpt_load-restores-state'),
    ('documentation/DEVELOPMENT.md', 'd4dcb7a62cd6'):
        ('1', 'reviewed:text-already-separates-count-matching-and-set-matching-K'),
    # re-keyed CX-321 (was 3692591963d4): only line-number cites on the line moved; re-read, same verdict.
    # re-keyed G5c (was 101ff3a81dd7): only line-number cites on the line moved (the re-pinned tr12_repro.sh
    # citations); re-read, same verdict.
    ('documentation/DEVELOPMENT.md', 'cdb2a142c870'):  # re-keyed 2026-11-02, push group FV2-G3b (was b08605ff1e95; the Q7RANKS_PARSE row now counts leg 12; verdict re-read, stands)
        ('1', 'reviewed:ordinary-present-tense-prose;not-a-correction-note'),
    ('documentation/DISTRIBUTIONAL_ANALYSIS.md', '0a25a691f691'):
        ('1', 'reviewed:bullet-already-credits-C5'),
    ('documentation/DISTRIBUTIONAL_ANALYSIS.md', '3fccde89e11b'):
        ('1', 'reviewed:sentence-already-states-failure-to-reject'),
    ('documentation/DISTRIBUTIONAL_ANALYSIS.md', '62856d90b93b'):
        ('1', 'reviewed:text-already-reads-Nyquist'),
    ('documentation/DISTRIBUTIONAL_ANALYSIS.md', '9036153ccd7d'):
        ('1', 'reviewed:item-already-credits-C5'),
    ('documentation/DISTRIBUTIONAL_ANALYSIS.md', '9863174beb75'):
        ('1', 'reviewed:paragraph-already-carries-the-float64-amplitudes'),
    ('documentation/DISTRIBUTIONAL_ANALYSIS.md', '9cb52cb48ee0'):
        ('1', 'reviewed:dated-label;item-already-states-the-withdrawal'),
    ('documentation/DISTRIBUTIONAL_ANALYSIS.md', 'a3904a2f87ba'):
        ('1', 'reviewed:dated-label;following-sentences-carry-the-withdrawal'),
    ('documentation/DISTRIBUTIONAL_ANALYSIS.md', 'b631e8d495f3'):
        ('1', 'reviewed:bullet-already-carries-the-float64-amplitude'),
    ('documentation/DISTRIBUTIONAL_ANALYSIS.md', 'f80e50122968'):
        ('1', 'reviewed:dated-label-on-a-bold-heading;paragraph-is-the-corrected-version'),
    ('documentation/DISTRIBUTIONAL_ANALYSIS.md', 'fd149d8d377b'):
        ('1', 'reviewed:sentence-already-says-C1-only-null-and-labels-each-figure'),
    ('documentation/GT_LADDER_FORMAT.md', '28f1fa67695a'):
        ('1', 'reviewed:list-already-reads-the-full-f1c5_unions-set'),
    ('documentation/GT_LADDER_FORMAT.md', '2abe8201815f'):
        ('1', 'reviewed:text-already-says-incomparable-with-the-reachable-set'),
    ('documentation/GT_LADDER_FORMAT.md', 'd70c66d8204d'):
        ('1', 'reviewed:clause-already-gives-8.27-TB-and-2.5x-f'),
    ('documentation/GUIDE.md', '03acc9f0c5f5'):
        ('1', 'reviewed:cell-already-separates-containment-and-attainment'),
    ('documentation/GUIDE.md', '47e547c15320'):
        ('1', 'reviewed:sentence-already-gives-the-5000-trial-modes'),
    ('documentation/GUIDE.md', 'c398db7af695'):  # re-keyed 2026-10-17, push group G4 (line edited; verdict re-read, stands)
        ('1', 'reviewed:paragraph-already-gives-the-optimality-characterization'),
    ('documentation/GUIDE.md', '941e0558dd78'):  # re-keyed 2026-10-29, push group FV2-A (line edited; verdict re-read, stands); re-keyed 2026-12-21, CX-37I-C (was 28719d8be772): another sentence of the line was reworded and a dated note put on it; the marker's own text is unchanged; re-read, same verdict; re-keyed 2026-12-21, CX-37I-D (was 8c6a894b0f1f): the dated note of CX-37I-C is taken off the line; re-read, same verdict
        ('1', 'reviewed:sentence-already-states-the-sampler-scoped-rate-bound'),
    ('documentation/GUIDE.md', '8359ad050331'):
        ('1', 'reviewed:entry-already-states-the-attainment-quantifier'),
    # re-keyed 2026-11-19, CX-37G-L (was a1ced4a05f11; N2 sibling reworded ("monotone non-decreasing with scale" -> three budgets) with a dated note; verdict re-read, stands).
    ('documentation/GUIDE.md', 'b7f97cf5a994'):
        ('1', 'reviewed:sentence-already-reads-monotone-4-then-5'),
    ('documentation/GUIDE.md', 'c4c826ace6cb'):
        ('1', 'reviewed:example-already-reads-2'),
    ('documentation/GUIDE.md', '0671acf78891'):  # re-keyed 2026-10-17, push group G4 (line edited; verdict re-read, stands); re-keyed 2026-12-15, CX-37H-R (was 81d19959e194): Q-1283 appended a dated note; the marker's own text is unchanged; re-read, same verdict
        ('1', 'reviewed:sentence-already-says-the-test-only-pointed-the-same-way'),
    ('documentation/GUIDE.md', '129f3a5ffef7'):  # re-keyed 2026-10-17, push group G4 (line edited; verdict re-read, stands)
        ('1', 'reviewed:sentence-already-scoped-to-ancient-sources'),
    ('documentation/GUIDE.md', 'eaab6a5d0d4e'):
        ('1', 'reviewed:cell-already-says-depends-on-the-null'),
    ('documentation/GUIDE.md', 'ebe35790be7c'):
        ('1', 'reviewed:paragraph-already-separates-linear-and-circular-scope'),
    ('documentation/GUIDE.md', 'f1226f140b5d'):
        ('1', 'reviewed:sentence-already-gives-the-one-Mawangdui-5-transition'),
    ('documentation/GUIDE.md', 'fd2e19f79b5f'):
        ('1', 'reviewed:paragraph-already-limits-the-shared-property-to-Jing-Fang'),
    ('documentation/KING_WEN_PROVENANCE.md', '88e8bf323be9'):
        ('1', 'reviewed:sentence-already-says-fragments'),
    ('documentation/KING_WEN_PROVENANCE.md', '8d31a7ebfff4'):
        ('1', 'reviewed:parenthetical-already-gives-the-16-and-8-split'),
    ('documentation/KING_WEN_PROVENANCE.md', '8d387c35b577'):
        ('1', 'reviewed:sentence-already-attributes-the-operations-to-Yu-Fan'),
    ('documentation/KING_WEN_PROVENANCE.md', '9ed102c86ec7'):
        ('2', 'reviewed:the-next-paragraph-refers-to-the-correction-above-for-the-3-testable-split'),
    ('documentation/KING_WEN_PROVENANCE.md', 'fea6292056fb'):
        ('1', 'reviewed:passage-already-reads-correctly;gating-rule-is-in-VERIFY.md'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', '2bbc938fe7bd'):
        ('1', 'reviewed:sentence-already-says-as-encoded-here'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', '492912af87c8'):
        ('1', 'reviewed:paragraph-already-describes-the-weighted-walk'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', '4da10afef401'):
        ('1', 'reviewed:item-already-prices-against-the-measured-6.52-percent'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', '57d478bba14c'):
        ('1', 'reviewed:caveat-already-says-the-fraction-is-weighted'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', '5903a37c4c44'):
        ('1', 'reviewed:text-already-gives-the-C1-C5-mean-16159'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', 'f08fe673dc9c'):  # re-keyed FT2a (CX-381): the line now reads 26/5 and carries the 2026-10-16 note before the 2026-08-28 one; re-keyed at the FT1 rebase, the note's CX id renumbered only
        ('1', 'reviewed:registry-split-26-5-note-2026-10-16'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', '7fdaba50b9bd'):
        ('1', 'reviewed:item-already-points-to-the-witness-and-estimate'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', '85d80a1ac4ee'):
        ('1', 'reviewed:item-already-names-all-three-edits'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', '9b3c2776ec1e'):
        ('1', 'reviewed:item-already-calls-the-SAT-leg-a-corroboration'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', '9dbb34dcd8c9'):
        ('1', 'reviewed:bullet-already-reads-by-two-each'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', '9ee222ffc7bf'):
        ('1', 'reviewed:ordinary-present-tense-prose;not-a-correction-note'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', 'b6060d49c0b2'):
        ('1', 'reviewed:text-already-says-sharing-the-locus'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', 'ba6e5b1a1a02'):
        ('1', 'reviewed:sentence-already-says-consistency-check-within-the-estimator-family'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', 'c1cac008ca87'):
        ('1', 'reviewed:item-already-scopes-the-discriminator-claim'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', 'c428343694d9'):
        ('1', 'reviewed:attribution-already-credits-the-lineage'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', 'c8013674f4fb'):
        ('1', 'reviewed:item-already-says-oriented-leaves-and-cites-r11'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', 'd51e96e9bd02'):
        ('1', 'reviewed:item-already-prices-against-the-measured-6.52-percent'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', 'eee2ef7d81b3'):
        ('1', 'reviewed:text-already-says-the-estimator-refuses-and-exits-1'),
    ('documentation/MCKENNA.md', '5cd40f73acea'):  # re-keyed 2026-12-23, CX-37Q-D (was e84b000ea617): the dated note of this change is taken off the line; marker text unchanged, verdict re-read, stands
        ('1', 'reviewed:bullet-already-separates-transition-and-static-MI'),
    ('documentation/MCKENNA.md', '5827b489c0c6'):
        ('1', 'reviewed:sentence-already-reads-1-in-1491'),
    ('documentation/MCKENNA.md', '6bfd0828d1b1'):
        ('1', 'reviewed:bullet-already-says-Gray-codes-can-beat-King-Wen'),
    # re-keyed 2026-11-19, CX-37G-L (was 743d04e71cab; N2 sibling reworded ("monotone non-decreasing with scale" -> three budgets) with a dated note; verdict re-read, stands).
    ('documentation/MCKENNA.md', 'c47fc212f0c8'):  # re-keyed 2026-12-24, CX-37N-D (was 4ab2b69aabbd): Q-1351 reworded another sentence of the line (the working 4-set count now names d3 10T and 100T); the marker's own text is unchanged; re-read, same verdict
        ('1', 'reviewed:sentence-already-reads-monotone-4-then-5'),
    ('documentation/MCKENNA.md', '82c5a6aa6ecd'):
        ('1', 'reviewed:paragraph-already-reads-two-of-four'),
    ('documentation/MCKENNA.md', 'acd849c87592'):
        ('1', 'reviewed:item-already-separates-the-module-and-the-day-calibration'),
    ('documentation/MCKENNA.md', 'c78c5123bc89'):
        ('1', 'reviewed:line-already-gives-the-1.33e38-estimate'),
    ('documentation/MCKENNA.md', 'e6189fe00a01'):
        ('1', 'reviewed:bullet-already-leads-with-descriptive-only'),
    # re-keyed (was ffc5d3ef03f9): Q-1049 D728 (CX-37H-K) rewrote the "single King Wen out" sentence on the line and
    # added its dated note; re-read: each of the three dated notes sits beside a sentence that already reads correctly.
    ('documentation/MCKENNA.md', 'f34b428c0194'):
        ('1', 'reviewed:sentence-already-reads-correctly'),
    ('documentation/PARTITION_INVARIANCE.md', '303730ca7ac0'):
        ('1', 'reviewed:consequence-already-reads-identical-record-sets'),
    ('documentation/PARTITION_STABILITY_BOUNDARIES.md', '8994f6c50536'):
        ('1', 'reviewed:table-already-lists-the-8-working-sets'),
    # re-keyed 2026-11-19, CX-37G-L (was 8af9abd8ef6a; N2 sibling reworded ("monotone non-decreasing with scale" -> three budgets) with a dated note; verdict re-read, stands).
    ('documentation/PARTITION_STABILITY_BOUNDARIES.md', 'c493913c2067'):
        ('1', 'reviewed:paragraph-already-reads-monotone-and-stable'),
    ('documentation/PERFORMANCE_HISTORY.md', '804eda3086fb'):  # re-keyed 2026-11-14, cloud sweep B6 (was 75cfed7a5f0e; VM size/region/cost words reworded; verdict re-read, stands)
        ('2', 'reviewed:bullet-above-still-carries-the-withdrawn-5.6T-days-derivation'),
    ('documentation/PERFORMANCE_HISTORY.md', '7b2509beaa95'):
        ('2', 'reviewed:bullet-above-still-lists-King-Wen-beside-the-gated-checks'),
    ('documentation/PERFORMANCE_HISTORY.md', '9cead3e10406'):  # added 2026-12-24, CX-37L-H (Fable docs sweep 4, PH1): the #68 sha-gate bullet's dated marker
        ('2', 'reviewed:bullet-still-credits-the-unpublished-verify-superset-tool'),
    ('documentation/PERFORMANCE_HISTORY.md', 'e459f31d3a93'):
        ('2', 'reviewed:bullet-above-still-says-checkpoint-is-the-sole-resume-input'),
    ('documentation/QUERY_INVENTORY.md', '099315cf46f4'):
        ('1', 'reviewed:cell-already-names-the-landed-consumer'),
    ('documentation/QUERY_INVENTORY.md', '5153589a8057'):
        ('1', 'reviewed:item-already-reads-priced-and-declined'),
    ('documentation/QUERY_INVENTORY.md', 'd153adb6d660'):  # re-keyed 2026-10-17, push group G4 (line edited; verdict re-read, stands); re-keyed 2026-11-24, Q-1169 (was f6d6a86e800e; the Q4a/c row, broken across three lines, joined onto one; verdict re-read, stands); re-keyed 2026-12-24, CX-37L-H (was 48bcbad36931): a private document's name elsewhere on the line was replaced by a description; the marker's own text is unchanged; re-read, same verdict
        ('1', 'reviewed:stale-narrowing-is-already-struck-through'),
    # re-keyed batch 35 (was 85bc4c72984a): only a line-number cite on the line moved; re-read, same verdict.
    ('documentation/QUERY_INVENTORY.md', 'cf2bca4dc9eb'):
        ('1', 'reviewed:stale-clause-is-already-struck-through'),
    ('documentation/QUERY_INVENTORY.md', '9600e1a20047'):  # re-keyed 2026-10-22, push group FV1 (line edited; verdict re-read, stands)
        ('1', 'reviewed:cell-already-names-the-kc-figure'),
    # re-keyed CX-321 (was 94c1605ab856): the line gained the CX-321 note; re-read, the cell above still
    # reads "the row is unbuilt either way", same verdict.
    ('documentation/QUERY_INVENTORY.md', 'ed40b0b9fb76'):
        ('2', 'reviewed:cell-above-still-describes-the-witness-row-as-unbuilt'),
    # re-keyed batch 35 (was daa1160a9ad7): only a line-number cite on the line moved; re-read, same verdict.
    # re-keyed (was 3c456275085a): batch 49 appended a dated note that the verdict was published one-sided; re-read, same verdict.
    ('documentation/QUERY_INVENTORY.md', '43d2a74c994c'):
        ('1', 'reviewed:cell-already-states-the-lower-bound-direction'),
    ('documentation/QUERY_INVENTORY.md', 'dacbcd2e9d4c'):
        ('2', 'reviewed:cell-above-still-gives-the-unbuilt-sat-witness-and-cert-path'),
    ('documentation/QUERY_INVENTORY.md', 'dd19eb8d2b73'):
        ('1', 'reviewed:box-already-says-the-identity-row-runs'),
    ('documentation/QUERY_INVENTORY.md', 'ebfbea5d0154'):
        ('1', 'reviewed:stale-clause-is-already-struck-through'),
    ('documentation/REBUILD_FROM_SPEC.md', '0d6f61a86d87'):
        ('1', 'reviewed:paragraph-above-already-says-absence-is-not-a-failure'),
    ('documentation/REBUILD_FROM_SPEC.md', '27b224f7bdae'):
        ('1', 'reviewed:following-text-already-says-it-is-closed'),
    ('documentation/REBUILD_FROM_SPEC.md', '316359bbd462'):
        ('1', 'reviewed:text-already-says-reject-nonzero-reserved-bytes'),
    ('documentation/REBUILD_FROM_SPEC.md', '4cb506833207'):
        ('1', 'reviewed:bullet-already-says-slice-and-lower-bound'),
    ('documentation/REBUILD_FROM_SPEC.md', '58b66a480203'):
        ('1', 'reviewed:section-above-already-gives-the-real-fork-settings'),
    ('documentation/REBUILD_FROM_SPEC.md', '8d2089d7f4a6'):
        ('1', 'reviewed:following-text-already-says-the-gap-closed'),
    ('documentation/REBUILD_FROM_SPEC.md', 'a07fdd7ef677'):
        ('1', 'reviewed:paragraph-above-already-scopes-the-verifier'),
    ('documentation/REBUILD_FROM_SPEC.md', 'd16a31b227ea'):
        ('1', 'reviewed:paragraph-above-already-puts-the-range-test-first'),
    ('documentation/ROAE_PY_CLI.md', '1a9d70c8317f'):
        ('1', 'reviewed:following-text-already-states-the-Wilson-bound-rule'),
    ('documentation/ROAE_PY_CLI.md', '3ac1af303256'):  # re-keyed 2026-11-23, Q-1163 (was 765dc2ccbf63, itself re-keyed 2026-11-14 for CX-37C-W; two dated notes appended; verdict re-read, stands)
        ('1', 'reviewed:row-already-lists-the-validated-fields'),
    ('documentation/CLAIM_TO_ARTIFACT.md', '9e353b0b2b4b'):  # 2026-11-14, CX-37C-U (row 15)
        ('1', 'reviewed:row-already-cites-kw_valid-and-kw_no_five'),
    ('documentation/CLAIM_TO_ARTIFACT.md', '51464cd5f30f'):  # 2026-11-14, CX-37C-U (row 17)
        ('1', 'reviewed:row-already-gives-the-invocation-and-says-the-figures-are-not-reproducible-from-the-tree'),
    ('documentation/ROAE_PY_CLI.md', '56e82d36e5cb'):
        ('1', 'reviewed:paragraph-already-says-negative-seeds-are-refused'),
    ('documentation/ROAE_PY_CLI.md', '9a1179f2ba84'):
        ('1', 'reviewed:summaries-above-already-corrected;closure-note-follows'),
    ('documentation/ROAE_PY_CLI.md', 'bff6cf9f9f63'):
        ('1', 'reviewed:following-text-already-states-one-file-per-role'),
    ('documentation/SAT_CLI.md', 'a6342c40e3e4'):
        ('2', 'reviewed:the-stale-2026-09-01-caveat-it-supersedes-is-still-above-it'),
    ('documentation/SAT_CLI.md', 'd51d9aa40437'):
        ('1', 'reviewed:Q54-dated-correction;sentence-already-gives-the-eighteen-size-domain'),
    ('documentation/SEARCH_SPACE_SIZE.md', '01b0b7690f9a'):
        ('1', 'reviewed:text-already-says-all-eight-share-King-Wens-pair-ordering'),
    ('documentation/SEARCH_SPACE_SIZE.md', '046d3091ca0b'):
        ('2', 'reviewed:tag-is-what-qualifies-the-15-20-figure-in-the-same-sentence'),
    ('documentation/SEARCH_SPACE_SIZE.md', '15f866a22238'):
        ('1', 'reviewed:bullet-already-says-not-the-absence-of-synergy'),
    ('documentation/SEARCH_SPACE_SIZE.md', '785a0784b6f8'):
        ('1', 'reviewed:bullet-already-divides-by-11.10'),
    ('documentation/SEARCH_SPACE_SIZE.md', 'ab1f1734ab7c'):  # re-keyed 2026-11-14, cloud sweep B6 (was c3471d3127f8; VM size/region/cost words reworded; verdict re-read, stands)
        ('1', 'reviewed:paragraph-already-says-refuses-and-exits-1'),
    ('documentation/SOLUTIONS_FORMAT.md', '16e8291fe7e1'):
        ('1', 'reviewed:paragraph-above-already-gives-the-DGIT_HASH-build'),
    ('documentation/SOLUTIONS_FORMAT.md', '51d3fdcaa98f'):
        ('1', 'reviewed:paragraph-above-already-names-recount-fiber'),
    ('documentation/SOLUTIONS_FORMAT.md', '55a672f4c90b'):
        ('1', 'reviewed:text-already-says-only-the-logical-stream-is-reproducible'),
    ('documentation/SOLUTIONS_FORMAT.md', '71521e90beea'):
        ('1', 'reviewed:sentence-already-says-slice-and-lower-bound'),
    ('documentation/SOLUTIONS_FORMAT.md', '985d51d9032d'):
        ('1', 'reviewed:paragraph-above-already-sizes-the-core-and-the-file'),
    ('documentation/SOLUTIONS_FORMAT.md', '98c8b305512b'):
        ('1', 'reviewed:sentence-already-names-the-per-sub-branch-budget'),
    ('documentation/SOLUTIONS_FORMAT.md', 'b029690dda6e'):
        ('1', 'reviewed:step-6-already-says-solve-performs-the-check'),
    ('documentation/SOLUTIONS_FORMAT.md', 'bbfae3b641c9'):
        ('1', 'reviewed:sentence-already-says-logical-stream'),
    ('documentation/SOLUTIONS_FORMAT.md', 'ccc455e01f41'):
        ('1', 'reviewed:bullet-already-says-independently-enforced-filter'),
    ('documentation/SOLUTIONS_FORMAT.md', 'f18e86b06d42'):
        ('1', 'reviewed:sentence-already-scoped-to-the-toolchain-class'),
    ('documentation/SOLUTIONS_FORMAT.md', 'fca6092d1bd5'):
        ('1', 'reviewed:paragraph-above-already-states-the-running-minimum-condition'),
    ('documentation/SOLVE.md', '083326300fa5'):
        ('1', 'reviewed:paragraph-already-gives-the-measured-pair-counts'),
    ('documentation/SOLVE.md', '193a35b41031'):
        ('1', 'reviewed:subsection-already-says-definition-alone'),
    ('documentation/SOLVE.md', '30acb2a34949'):
        ('1', 'reviewed:row-already-reads-KW-plus-Jing-Fang'),
    ('documentation/SOLVE.md', '328ca31d5f05'):
        ('1', 'reviewed:sentence-already-says-a-boundary-fixes-the-pair-not-orientation'),
    ('documentation/SOLVE.md', '339c19d61221'):
        ('1', 'reviewed:bullet-already-names-boundary-1-2-or-3'),
    ('documentation/SOLVE.md', '33c9d32a013c'):
        ('1', 'reviewed:list-already-opens-with-boundary-4'),
    ('documentation/SOLVE.md', '3d33e04ce530'):
        ('1', 'reviewed:bullets-already-give-the-measured-pair-counts'),
    ('documentation/SOLVE.md', 'be55a6acd46f'):  # re-keyed 2026-12-18, CX-37H-U (was 41337d7b166b): Q-1328 reworded another sentence of the line and put a dated note on it; the marker's own text is unchanged; re-read, same verdict; re-keyed 2026-12-18, CX-37H-V (was f9808cf987c6): the dated note of CX-37H-U is taken off the line; re-read, same verdict
        ('1', 'reviewed:bullet-already-says-orientation-is-definitional'),
    ('documentation/SOLVE.md', '469f1664eeb1'):
        ('1', 'reviewed:paragraph-already-closes-the-Costas-question'),
    ('documentation/SOLVE.md', '4b0ce207ff97'):
        ('1', 'reviewed:passage-already-gives-169-and-127-bits'),
    ('documentation/SOLVE.md', '4e0d4a97a61d'):
        ('1', 'reviewed:item-already-reads-92-94-percent'),
    ('documentation/SOLVE.md', '5216af68c2c2'):
        ('2', 'reviewed:the-dead-branch-figures-it-withdraws-still-follow-it'),
    ('documentation/SOLVE.md', '6054d313347c'):
        ('1', 'reviewed:paragraph-already-says-slice-not-C1-C5'),
    ('documentation/SOLVE.md', '366b32646e56'):  # re-keyed 2026-12-18, CX-37H-U (was 6690d92f942f): Q-1328 reworded another sentence of the line and put a dated note on it; the marker's own text is unchanged; re-read, same verdict; re-keyed 2026-12-18, CX-37H-V (was 90dab94e6a31): the dated note of CX-37H-U is taken off the line; re-read, same verdict
        ('1', 'reviewed:status-already-gives-the-measured-pair-counts'),
    ('documentation/SOLVE.md', '72382011ced3'):
        ('1', 'reviewed:sentence-already-says-within-its-node-budget'),
    ('documentation/SOLVE.md', 'a79edcbc5a97'):  # re-keyed 2026-12-15, CX-37H-R (was dcf25802774b): Q-1283 appended a dated note; the marker's own text is unchanged; re-read, same verdict (the paragraph still says the scale is not measured, and the note says so again)
        ('1', 'reviewed:paragraph-already-says-the-scale-is-not-measured;re-read-2026-10-17-after-CX-404-scoped-the-identifying-set-per-dataset'),
    ('documentation/SOLVE.md', '7d60c9d3d5e3'):  # re-keyed 2026-10-29, push group FV2-A (line edited; verdict re-read, stands)
        ('1', 'reviewed:sentence-already-counts-9-boundaries'),
    ('documentation/SOLVE.md', '87e1c1e30461'):
        ('1', 'reviewed:proof-already-separates-containment-and-attainment'),
    ('documentation/SOLVE.md', '9628b670d156'):
        ('1', 'reviewed:sentence-already-gives-the-four-independent-constraints'),
    ('documentation/SOLVE.md', '8ebda32391dd'):  # re-keyed 2026-10-22, push group FV1 (line edited; verdict re-read, stands)
        ('1', 'reviewed:paragraph-already-scopes-the-reconstruct-output'),
    ('documentation/SOLVE.md', 'a99732fec1d5'):
        ('1', 'reviewed:status-already-reads-4-then-5'),
    ('documentation/SOLVE.md', 'b0090bbf58c0'):
        ('1', 'reviewed:paragraph-already-gives-the-one-Mawangdui-5-transition'),
    ('documentation/SOLVE.md', 'bc06215af301'):
        ('1', 'reviewed:paragraph-already-gives-the-tie-aware-nulls'),
    ('documentation/SOLVE.md', 'f68f5f29f9dc'):
        ('1', 'reviewed:bullet-already-gives-the-1-in-10-tie-share'),
    ('documentation/SOLVE.md', 'fc27fdfd642e'):
        ('1', 'reviewed:dated-label;following-text-proves-the-C5-identity'),
    ('documentation/SOLVE.md', 'fc308b1604d4'):
        ('1', 'reviewed:sentence-already-says-not-to-something-unique'),
    ('documentation/SOLVE_C_CLI.md', '146211320601'):
        ('2', 'reviewed:only-warning-that-the-pipeline-reproduces-figures-withdrawn-as-evidence'),
    ('documentation/SOLVE_C_CLI.md', '3af626b03a37'):  # re-keyed 2026-12-21, CX-37I-C (was 1b2fae92923a): another sentence of the line was reworded and a dated note put on it; the marker's own text is unchanged; re-read, same verdict; re-keyed 2026-12-21, CX-37I-D (was 95b718704da9): the dated note of CX-37I-C is taken off the line; re-read, same verdict
        ('1', 'reviewed:dated-change-note;not-a-correction-of-a-claim'),
    ('documentation/SOLVE_C_CLI.md', '1c1c6dba49b7'):
        ('1', 'reviewed:entry-already-reports-the-order-48-group'),
    # re-keyed batch 36 (was 22bf68b96d54): Q-317 (CX-281) appended a dated note to the line; re-read, same verdict.
    ('documentation/SOLVE_C_CLI.md', '1b12ee0a92d0'):
        ('1', 'reviewed:dated-change-note;not-a-correction-of-a-claim'),
    ('documentation/SOLVE_C_CLI.md', '2338b84a23d6'):
        ('1', 'reviewed:dated-label;bullet-already-reads-correctly'),
    # re-keyed batch 35 (was 2cfd795d413c): only a line-number cite on the line moved; re-read, same verdict.
    ('documentation/SOLVE_C_CLI.md', '5400b5dccd0a'):  # re-keyed FV2-E2 (was 8edc57212467): only the solve.c line cite moved; re-read, same verdict; re-keyed 2026-11-23, CX-37H-C (was b68e82867526): only the solve.c line cite moved, by the batch's line map; re-read, same verdict
        ('1', 'reviewed:line-already-gives-the-256-ceiling'),
    ('documentation/SOLVE_C_CLI.md', '45051dcbdad8'):
        ('1', 'reviewed:rule-already-sized-from-input-bytes'),
    # ('documentation/SOLVE_C_CLI.md', '46a97e015195') was read as class 1 (text-already-reads-62-bit-primes). Retired by Q-1329: the row is class 3 by GATE 2 (the
    # doc-to-code leg's row for `--ie-count` rests on this span and goes when the marker moves), so this key no longer
    # applies and would be reported stale. The marker line did not change; the reading stands as the editorial
    # verdict for the day the row is removed with the marker.
    ('documentation/SOLVE_C_CLI.md', '592602838f8a'):
        ('1', 'reviewed:text-already-names-q3_profile_exact.tsv'),
    ('documentation/SOLVE_C_CLI.md', '63c0c714db2a'):
        ('1', 'reviewed:text-already-scopes-the-battery-to-recomputed-fields'),
    ('documentation/SOLVE_C_CLI.md', '6c61e6d03852'):
        ('1', 'reviewed:box-already-says-it-sends-no-signal'),
    ('documentation/SOLVE_C_CLI.md', '6e7c42db49bc'):
        ('1', 'reviewed:row-already-gives-the-checkpoint-line-deletion'),
    ('documentation/SOLVE_C_CLI.md', '72888a99f0d6'):
        ('1', 'reviewed:text-already-says-not-computable-from-these-ladders'),
    ('documentation/SOLVE_C_CLI.md', '808e7bc5c96a'):
        ('1', 'reviewed:paragraph-already-names-the-two-call-sites'),
    ('documentation/SOLVE_C_CLI.md', '89495b0914e8'):
        ('1', 'reviewed:bare-dated-tag;paragraph-already-reads-correctly'),
    ('documentation/SOLVE_C_CLI.md', '8e8057a85468'):
        ('1', 'reviewed:entry-already-says-published-per-cell-budget'),
    ('documentation/SOLVE_C_CLI.md', '96fb6601bad3'):
        ('1', 'reviewed:bare-dated-tag;paragraph-already-reads-correctly'),
    ('documentation/SOLVE_C_CLI.md', 'aa7908b7e52b'):
        ('1', 'reviewed:cell-already-says-priced-and-declined'),
    ('documentation/SOLVE_C_CLI.md', 'b61358451498'):  # re-keyed 2026-12-23, CX-37O-F (was 7ba3368e8df7): the Q-317 (2) note's last sentence now says a resume walks a capped task again; re-read, same verdict. Earlier: re-keyed 2026-11-24, Q-1169 (was 9ff63678cabd; the row's dropped last cell, a dated Q-317 (2) note, moved verbatim into the cell before it; verdict re-read, stands)
        ('1', 'reviewed:cell-already-says-per-depth-5-task'),
    ('documentation/SOLVE_C_CLI.md', 'abdc61332614'):
        ('1', 'reviewed:box-already-says-the-list-is-a-stale-subset-and-no-date'),
    ('documentation/SOLVE_C_CLI.md', 'b208aeec0192'):
        ('1', 'reviewed:text-already-quotes-the-banner'),
    ('documentation/SOLVE_C_CLI.md', 'b4ca98c0f26a'):
        ('1', 'reviewed:text-already-describes-the-measured-table'),
    ('documentation/SOLVE_C_CLI.md', 'b5c21b0c3aed'):
        ('1', 'reviewed:cell-already-gives-the-default-and-report-only'),
    ('documentation/SOLVE_C_CLI.md', 'b8207f4d281a'):
        ('1', 'reviewed:paragraph-already-says-fatal'),
    ('documentation/SOLVE_C_CLI.md', 'b85869d92f61'):
        ('1', 'reviewed:text-already-says-unreadable-layer-is-an-error'),
    ('documentation/SOLVE_C_CLI.md', 'c679478fb3ba'):
        ('1', 'reviewed:cell-already-gives-3.29-TB-measured'),
    ('documentation/SOLVE_C_CLI.md', 'cc7c25fe4496'):
        ('1', 'reviewed:paragraph-already-says-O-offset-on-gzip'),
    ('documentation/SOLVE_C_CLI.md', 'cd93fea96130'):
        ('1', 'reviewed:line-already-gives-exit-40'),
    ('documentation/SOLVE_C_CLI.md', 'cecef1272b2a'):
        ('1', 'reviewed:paragraph-already-reads-256-GB'),
    ('documentation/SOLVE_C_CLI.md', 'd44c32e2312b'):
        ('1', 'reviewed:text-already-quotes-the-banner'),
    ('documentation/SOLVE_C_CLI.md', 'da12417b44fb'):
        ('1', 'reviewed:text-already-names-solutions_p1_o1.bin'),
    ('documentation/SOLVE_C_CLI.md', 'da1d6940526c'):
        ('1', 'reviewed:following-text-already-explains-distinct-not-independent'),
    ('documentation/SOLVE_C_CLI.md', 'dbcd5e611b07'):
        ('1', 'reviewed:paragraph-already-says-no-header'),
    ('documentation/SOLVE_C_CLI.md', 'dc1b247c020e'):
        ('1', 'reviewed:section-above-already-gives-the-real-formats'),
    ('documentation/SOLVE_C_CLI.md', 'e0d8ba7f7138'):
        ('1', 'reviewed:paragraph-above-already-says-both-checkers-fail-a-class-duplicate'),
    ('documentation/SOLVE_C_CLI.md', 'e0fa245a5d0c'):
        ('1', 'reviewed:paragraph-already-says-instrument-boundary'),
    ('documentation/SOLVE_C_CLI.md', 'e7b031833ffa'):
        ('1', 'reviewed:section-already-compares-the-two-correctly'),
    ('documentation/SOLVE_C_CLI.md', 'fa29ec2344cf'):
        ('1', 'reviewed:cell-already-cites-r11-and-the-CI'),
    ('documentation/SOLVE_C_CLI.md', 'fae3082f6785'):
        ('1', 'reviewed:section-above-already-says-budget-and-refuses-non-numeric'),
    ('documentation/SOLVE_PY_CLI.md', '07976c4b6454'):
        ('1', 'reviewed:row-already-names-flow_div_24'),
    ('documentation/SOLVE_PY_CLI.md', '2b526e83b072'):
        ('1', 'reviewed:paragraph-already-gives-the-measured-4.349-percent'),
    ('documentation/SOLVE_PY_CLI.md', '388d511cb961'):
        ('1', 'reviewed:sentence-already-true-since-the-gate-moved-to-the-emitter'),
    # re-keyed batch 36 (was 3f7511a8ab6b): Q-932 (CX-279) named the integer test in the cited code; re-read, still class 2.
    ('documentation/SOLVE_PY_CLI.md', 'ce4fc3faed93'):
        ('2', 'reviewed:only-statement-that-the-CI-is-conditional-on-the-shared-pool'),
    ('documentation/SOLVE_PY_CLI.md', '69dfe1571f39'):
        ('1', 'reviewed:dated-label;sentence-already-reads-correctly'),
    # ('documentation/SOLVE_PY_CLI.md', '871c547dbacd') was read as class 2 (paragraph-above-still-says-the-sampler-is-not-on-main). Retired by Q-1329: the row is class 3 by GATE 2 (the
    # doc-to-code leg's row for `--kc-record` rests on this span and goes when the marker moves), so this key no longer
    # applies and would be reported stale. The marker line did not change; the reading stands as the editorial
    # verdict for the day the row is removed with the marker.
    ('documentation/SOLVE_PY_CLI.md', 'a9311de1c5bb'):
        ('1', 'reviewed:row-already-pins-hexagram-63-first'),
    ('documentation/SOLVE_PY_CLI.md', 'adef18abb0c4'):
        ('1', 'reviewed:paragraph-above-already-omits-F5'),
    # re-keyed batch 35 (was d929e80c48aa): only a line-number cite on the line moved; re-read, same verdict.
    # re-keyed (was fc0c83cdf4eb): batch 49: only a line-number cite on the line moved; re-read, same verdict.
    # ('documentation/SOLVE_PY_CLI.md', 'e7c1a21b83f7') (re-keyed 2026-11-23, CX-37H-C, was 727006a07012: only the solve.c line cite moved, by the batch's line map; re-read, same verdict) was read as class 2 (only-statement-that-the-encoded-orientation-is-the-representatives-not-the-draw). Retired 2026-12-18 (Q-1296, CX-37H-W): the row is class 3 by SOLO_MEASURED below, so this key no longer applies and would be reported stale.
    # The marker line did not change. The class-2 reading stands as the editorial verdict for the day the gate is re-anchored.
    # ('documentation/SOLVE_SUMMARY.md', 'e2afb191bf5d') was read as class 2 (only-statement-on-the-page-that-the-
    # uniqueness-rate-tier-has-not-run). Retired 2026-12-23 (Q-1214, CX-37K-E): the dated note that carried the marker
    # left the page for CORRECTIONS.md, and the statement is now a plain sentence on the same line, so the marker's row
    # leaves the inventory and the key would be reported stale. Restore it only if that note returns.
    ('documentation/SPECIFICATION.md', 'edf3a0404795'):  # re-keyed 2026-12-15, CX-37H-R (was 05b4538c7973): Q-1283 appended a dated note; the marker's own text is unchanged; re-read, same verdict
        ('1', 'reviewed:bare-date-tag;following-sentences-carry-the-correction'),
    ('documentation/SPECIFICATION.md', '092ab0017afc'):
        ('1', 'reviewed:bullet-already-lists-the-8-working-sets'),
    ('documentation/SPECIFICATION.md', '23d50b7dc205'):
        ('1', 'reviewed:sentence-already-gives-the-measured-pair-counts'),
    ('documentation/SPECIFICATION.md', '44f715b69340'):
        ('1', 'reviewed:note-already-says-orientation-is-definitional'),
    ('documentation/SPECIFICATION.md', '5976759b5053'):
        ('1', 'reviewed:statement-already-separates-containment-and-attainment'),
    ('documentation/SPECIFICATION.md', '5f9cd49af177'):
        ('1', 'reviewed:sentence-already-says-the-command-does-not-test-uniqueness'),
    ('documentation/SPECIFICATION.md', '7b2b419ca33e'):
        ('1', 'reviewed:block-already-says-the-compiler-is-in-main'),
    ('documentation/SPECIFICATION.md', 'ac589b39b8ad'):  # re-keyed 2026-12-24, CX-37N-D (was 7e3976fa3206): Q-1351 reworded a parenthesis of the bullet (the 8 working 4-sets are the d3 10T figure); the marker's own text is unchanged; re-read, same verdict
        ('1', 'reviewed:bullet-already-reads-stays-5'),
    ('documentation/SPECIFICATION.md', 'dfc6fbf17025'):  # re-keyed 2026-10-29, push group FV2-A (line edited; verdict re-read, stands)
        ('1', 'reviewed:bullet-already-attributes-growth-to-node-budget'),
    ('documentation/SPECIFICATION.md', 'e98c37bebecb'):
        ('1', 'reviewed:bullet-already-gives-the-measured-pair-counts'),
    ('documentation/SPECIFICATION.md', 'ef9cd60a8d7e'):
        ('1', 'reviewed:entry-already-says-no-pair-suffices'),
    ('documentation/SPECIFICATION.md', 'f6f4bb3492a9'):  # re-keyed 2026-12-24, CX-37N-D (was f0ca664440fd): Q-1351 reworded another parenthesis of the line (the working 4-set count is given by dataset); the marker's own text is unchanged; re-read, same verdict
        ('1', 'reviewed:sentence-already-says-two-partition-depths'),
    ('documentation/SPECIFICATION.md', 'f5e885738c62'):
        ('1', 'reviewed:sentence-already-counts-C6-C7-inside-the-boundary-set'),
    ('documentation/SYMMETRY_SEARCH.md', '1e1ef8d65e95'):
        ('1', 'reviewed:sentence-already-says-read-in-full'),
    ('documentation/SYMMETRY_SEARCH.md', '2abf18eb8c3c'):
        ('1', 'reviewed:note-already-gives-the-full-chain'),
    ('documentation/SYMMETRY_SEARCH.md', '487cfe6dbf8a'):
        ('1', 'reviewed:dated-label;result-already-states-the-order-48-group'),
    ('documentation/SYMMETRY_SEARCH.md', 'f56a68a560c1'):  # re-keyed 2026-10-17, push group G4 (line edited; verdict re-read, stands)
        ('1', 'reviewed:sentence-now-names-the-two-inputs-public-since-2026-09-04'),
    ('documentation/SYMMETRY_SEARCH.md', 'ab1f1734ab7c'):  # re-keyed 2026-11-14, cloud sweep B6 (was c3471d3127f8; VM size/region/cost words reworded; verdict re-read, stands)
        ('1', 'reviewed:paragraph-already-says-refuses-and-exits-1'),
    ('documentation/SYMMETRY_SEARCH.md', 'cd72ebe708fa'):
        ('1', 'reviewed:paragraph-already-separates-palindromes-and-partners'),
    # Q-1141 follow-up (2026-11-16, Fable pre-publication read of CX-37G-A): class 3 until the bare line-309
    # comment pointer in 95_derived_figures_scope.sh stopped being judged against HEAD; each read in its sentence.
    ('documentation/SYMMETRY_SEARCH.md', '39c0f60d8363'):
        ('1', 'reviewed:sentence-already-says-both-inputs-are-public'),
    ('documentation/SYMMETRY_SEARCH.md', '428e5d03e66c'):
        ('1', 'reviewed:sentence-already-names-the-relerr-comparison-basis-and-claims-no-tolerance'),
    ('documentation/TRIGRAM_STRUCTURE.md', '553c4e750078'):
        ('1', 'reviewed:sentence-already-says-kernel-evaluated-for-all-three'),
    ('documentation/VERIFY.md', '1469cd949612'):
        ('1', 'reviewed:row-already-gives-the-16-MB-requirement'),
    ('documentation/VERIFY.md', '9afbbe585ef3'):  # re-keyed 2026-10-30, push group G7 (was afea3277851e, itself re-keyed 2026-10-17 G4; line edited; verdict re-read, stands)
        ('1', 'reviewed:row-already-attributes-to-Yu-Fan-and-scopes-the-12-16-band'),
    ('documentation/VERIFY.md', '453d2b32b175'):
        ('1', 'reviewed:text-already-gives-9-15-7'),
    # ('documentation/VERIFY.md', '4b56db87bbf7') was read as class 2 (paragraph-above-still-says-the-witness-row-does-not-exist). Retired by Q-1329: the row is class 3 by GATE 2 (the
    # doc-to-code leg's row for `--q7-resolve` rests on this span and goes when the marker moves), so this key no longer
    # applies and would be reported stale. The marker line did not change; the reading stands as the editorial
    # verdict for the day the row is removed with the marker.
    ('documentation/VERIFY.md', '51e29f0a7e61'):
        ('1', 'reviewed:text-already-compares-the-Actual-sha256-line'),
    ('documentation/VERIFY.md', 'b0831baa9ed2'):
        ('2', 'reviewed:the-sentence-it-withdraws-still-stands-immediately-above-it'),
    ('documentation/VERIFY.md', '2c310860cf37'):
        ('1', 'reviewed:row-already-names-KingWen.lean'),
    ('documentation/VERIFY.md', 'ccc7478b2a31'):
        ('1', 'reviewed:dated-label;row-already-cites-Lemma-1'),
    # ('documentation/VERIFY.md', 'fa839526f832') was read as class 1 (paragraph-already-says-no-instrument-here-counts-C3-conditioned). Retired by Q-1329: the row is class 3 by GATE 2 (the
    # doc-to-code leg's row for `--with-c5` rests on this span and goes when the marker moves), so this key no longer
    # applies and would be reported stale. The marker line did not change; the reading stands as the editorial
    # verdict for the day the row is removed with the marker.
    ('enumeration/LEADERBOARD.md', '2cb7abe5c0a2'):
        ('1', 'reviewed:paragraph-already-reads-from-the-742M-archive'),
    # re-keyed batch 35 (was 829aed6413ee): only a line-number cite on the line moved; re-read, same verdict.
    # re-keyed batch 46 (was 945a371c2c4b; CX-340, Q-993): the solve.c cite became the span 46159-46160; re-read, same verdict. Re-keyed FV2-E2 (was 90a94005650f): only the solve.c line cite moved; re-read, same verdict.
    # re-keyed 2026-11-19, CX-37G-L (was 8628a4b667a1; the banner's opening reworded and a dated note appended; the {25, 27}
    # sentence and its CORRECTED marker are unchanged; verdict re-read, stands).
    ('enumeration/LEADERBOARD.md', '5534e3ec4680'):  # re-keyed 2026-11-23, CX-37H-C (was 773b0030412e): only the solve.c line cite moved, by the batch's line map; re-read, same verdict; re-keyed 2026-12-14, CX-37H-P (was a0e134559143): Q-1256 appended a dated note; re-read, same verdict; re-keyed 2026-12-19, CX-37H-X (was 8a2efa57c452): Q-1254 reworded other sentences of the line and put a dated note on it; the marker's own text is unchanged; re-read, same verdict; re-keyed 2026-12-19, CX-37H-Y (was f17a1ff92122): the dated note of CX-37H-X is taken off the line; re-read, same verdict
        ('1', 'reviewed:sentence-already-calls-it-an-overlap-ratio'),
    ('enumeration/LEADERBOARD.md', '8ff0ea958479'):
        ('1', 'reviewed:qualifier-already-uses-0-based-pair-numbers'),
    ('lean/README.md', '5b5a41a13f81'):
        ('1', 'reviewed:sentence-above-already-says-definitional'),
    ('lean/README.md', '7e04babdaffb'):
        ('1', 'reviewed:sentence-already-reads-fifteen'),
    ('lean/README.md', '826d33dcd3dd'):
        ('1', 'reviewed:table-already-carries-the-re-measured-figures'),
    ('lean/README.md', 'd4ca86898847'):
        ('1', 'reviewed:sentence-already-names-stdout-as-load-bearing'),
    ('reports/FULL31_EXACT_AGGREGATES.md', '44ec9d8de0a7'):
        ('1', 'reviewed:following-text-already-gives-the-measured-ratios'),
    ('reports/FULL31_EXACT_AGGREGATES.md', '78717a9d8def'):
        ('1', 'reviewed:paragraph-already-calls-the-ceiling-an-extrapolation'),
    ('reports/FULL31_EXACT_AGGREGATES.md', 'a3745ad9aa27'):
        ('1', 'reviewed:sentence-already-names-the-layer_curve-exception'),
    ('reports/FULL31_EXACT_AGGREGATES.md', 'a8b3e44f5cfe'):
        ('1', 'reviewed:text-already-defines-V_k-as-residual-vectors'),
    ('reports/FULL31_EXACT_AGGREGATES.md', '95394accbcda'):
        ('1', 'reviewed:sentence-before-already-states-exact-counts-and-what-the-gates-check'),
    ('reports/FULL31_EXACT_AGGREGATES.md', 'dd87654435af'):
        ('1', 'reviewed:paragraph-already-names-the-instrument-date-and-what-the-package-checks'),
    ('reports/README.md', '8550e36f57a9'):
        ('1', 'reviewed:meta-mention-of-the-marker-form-in-code;not-a-correction'),
    ('reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md', '07a138384de5'):
        ('2', 'reviewed:only-statement-that-the-archived-outputs-carry-no-se-field'),
    ('reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md', '2e8f4b7da1d6'):
        ('1', 'reviewed:sentence-already-says-C1-C5-constraints'),
    ('reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md', '475777f8f1d6'):
        ('1', 'reviewed:row-already-reads-does-not-meet-the-bar'),
    ('reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md', '36ce24ea507e'):  # re-keyed 2026-10-17, push group G4 (line edited; verdict re-read, stands)
        ('1', 'reviewed:row-already-reads-NULL'),
    ('reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md', 'c97ee1aca8e2'):
        ('1', 'reviewed:sentence-already-says-C1-C5-constraints'),
    ('reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md', 'a2af80174980'):
        ('1', 'reviewed:dated-label;following-sentences-carry-the-correction'),
    ('reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md', 'b03da3a55d6e'):
        ('1', 'reviewed:text-already-separates-plain-and-storage-mode-agreement'),
    ('reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md', 'b657a7632159'):
        ('1', 'reviewed:text-above-already-quotes-the-corrected-selector-output'),
    ('reports/TR12_QUERY_PROGRAM.md', '006b75696937'):
        ('1', 'reviewed:text-already-says-the-certificate-is-loaded-and-used'),
    ('reports/TR12_QUERY_PROGRAM.md', '1148e37a9c94'):
        ('1', 'reviewed:text-already-says-validates-not-tightens'),
    ('reports/TR12_QUERY_PROGRAM.md', '180fe56529dc'):
        ('1', 'reviewed:sentence-already-says-the-directory-is-tracked'),
    ('reports/TR12_QUERY_PROGRAM.md', '1c6c27f1c56a'):
        ('1', 'reviewed:text-already-says-solve.c-differs'),
    ('reports/TR12_QUERY_PROGRAM.md', '205d798de93b'):
        ('1', 'reviewed:parenthetical-already-gives-the-Bonferroni-arithmetic'),
    # re-keyed batch 35 (was 2b2404425aa0): Q-944 added the replay check to the cell; re-read, still class 1.
    # re-keyed 2026-11-10, push group Q1049R (was 15f88f5e990f): CX-37C-A scoped the equivariance-ceiling clause of
    # the same cell; the marker sentences are unchanged; re-read, still class 1.
    # re-keyed 2026-12-24, Q-1348 (was 5b94d2067942): CX-37K-U added the s1 qualification of the eight forced rules
    # to the same cell; the marker sentences are unchanged; re-read, still class 1.
    ('reports/TR12_QUERY_PROGRAM.md', '6672bd337af1'):
        ('1', 'reviewed:cell-already-says-the-2026-07-21-run-is-attested-and-names-its-replay-check'),
    ('reports/TR12_QUERY_PROGRAM.md', '2e4dad3aee80'):
        ('1', 'reviewed:text-already-describes-what-the-row-delivers'),
    ('reports/TR12_QUERY_PROGRAM.md', '3615257e9c26'):
        ('1', 'reviewed:text-already-says-the-atlas-is-distributed'),
    ('reports/TR12_QUERY_PROGRAM.md', '6e1226b0918f'):  # re-keyed 2026-10-30, push group G7 (was 474bb47a658a; line edited; verdict re-read, stands)
        ('1', 'reviewed:cell-already-says-bound-from-below'),
    ('reports/TR12_QUERY_PROGRAM.md', '6854b73d97ab'):  # re-keyed FT2b-1 (CX-384): this row's framing clause now says zlib-block framed, no outer gzip; verdict re-read, unchanged
        ('1', 'reviewed:cell-already-scopes-the-container-count-to-t'),
    # re-keyed (was 5208df717772, then 70abc0daf2f9, then 7f2aabe6394d): batch 49 appended the dated publication note (v1.28), then its
    # review rounded the break-even down (8.06e24, exact value given); re-read, same verdict. 2026-11-14 (cloud sweep B9): the line's two machine sizes (in the quoted XA note and after it) became core counts; re-read, same verdict.
    ('reports/TR12_QUERY_PROGRAM.md', '35d3920bb044'):
        ('1', 'reviewed:text-already-says-t-price-is-a-floor'),
    ('reports/TR12_QUERY_PROGRAM.md', '5cd736162e40'):
        ('1', 'reviewed:text-already-splits-totals-and-per-query'),
    ('reports/TR12_QUERY_PROGRAM.md', '5cde45e31b0f'):
        ('1', 'reviewed:text-already-names-the-real-files'),
    ('reports/TR12_QUERY_PROGRAM.md', '655061a87291'):
        ('1', 'reviewed:text-already-says-the-file-is-distributed'),
    # re-keyed (was 684884e12ba2): batch 49 added a dated parenthesis (published one-sided); re-read, same verdict.
    ('reports/TR12_QUERY_PROGRAM.md', 'a5ce32451652'):
        ('1', 'reviewed:scope-already-states-the-one-sided-relation'),
    ('reports/TR12_QUERY_PROGRAM.md', '715e5a15829e'):
        ('1', 'reviewed:bullet-already-lists-what-f-alone-answers'),
    ('reports/TR12_QUERY_PROGRAM.md', '747e86000ac1'):
        ('1', 'reviewed:text-already-separates-all-slots-and-interior'),
    ('reports/TR12_QUERY_PROGRAM.md', '787d37353231'):
        ('1', 'reviewed:sentence-already-scopes-12.10'),
    ('reports/TR12_QUERY_PROGRAM.md', '7bdc9663f67e'):
        ('1', 'reviewed:text-already-scopes-the-asrun-receipt'),
    ('reports/TR12_QUERY_PROGRAM.md', '7eb16a45e8f6'):
        ('1', 'reviewed:output-line-already-names-the-two-galleries'),
    ('reports/TR12_QUERY_PROGRAM.md', '8670f78aa107'):
        ('1', 'reviewed:column-list-already-matches-the-table'),
    ('reports/TR12_QUERY_PROGRAM.md', '8f4153493d43'):
        ('1', 'reviewed:cell-already-says-no-battery-run-took-the-digests'),
    ('reports/TR12_QUERY_PROGRAM.md', '9a7593256e26'):
        ('1', 'reviewed:output-line-already-names-the-consumer-path'),
    ('reports/TR12_QUERY_PROGRAM.md', '9c5d6f746f87'):
        ('2', 'reviewed:the-anchors-it-withdraws-are-still-described-above-it'),
    ('reports/TR12_QUERY_PROGRAM.md', 'a28283b06435'):
        ('1', 'reviewed:dated-label;paragraph-already-reads-correctly'),
    ('reports/TR12_QUERY_PROGRAM.md', 'aa9a1971d4bc'):
        ('1', 'reviewed:text-already-says-not-via-applyPerm-pairKey'),
    ('reports/TR12_QUERY_PROGRAM.md', 'ad03b1023f77'):
        ('1', 'reviewed:text-above-already-says-peak-unmeasured'),
    ('reports/TR12_QUERY_PROGRAM.md', 'bacba42ca97d'):
        ('1', 'reviewed:text-already-says-the-witnesses-leg-verifies-pinned-bytes'),
    ('reports/TR12_QUERY_PROGRAM.md', 'c86e0a515c49'):
        ('1', 'reviewed:text-already-counts-three-exact-cells'),
    ('reports/TR12_QUERY_PROGRAM.md', 'c99c91dcc6b8'):
        ('1', 'reviewed:output-line-already-names-q1_rank.json'),
    ('reports/TR12_QUERY_PROGRAM.md', 'ceefbb4faa97'):
        ('1', 'reviewed:sentence-already-lists-the-figure-as-withdrawn'),
    ('reports/TR12_QUERY_PROGRAM.md', 'd1990517891c'):
        ('1', 'reviewed:sentence-already-says-witnesses-are-pinned'),
    ('reports/TR12_QUERY_PROGRAM.md', 'd6942b4ebed7'):
        ('1', 'reviewed:bullet-already-reads-priced-and-declined'),
    ('reports/TR12_QUERY_PROGRAM.md', 'd849097fa10d'):
        ('1', 'reviewed:text-already-says-uncommanded-not-unknown'),
    ('reports/TR12_QUERY_PROGRAM.md', 'e619af87797b'):
        ('1', 'reviewed:cell-already-says-exact-of-the-DP-defined-law'),
    ('reports/TR12_QUERY_PROGRAM.md', 'efc7d1699e2a'):
        ('2', 'reviewed:bullet-above-still-calls-the-witnesses-leg-a-named-skip'),
    ('reports/TR12_QUERY_PROGRAM.md', 'f42fde98cf69'):
        ('1', 'reviewed:following-text-already-names-the-three-objects'),
    ('reports/TR12_QUERY_PROGRAM.md', 'fe63899bd2f6'):
        ('1', 'reviewed:text-already-reads-estimate-withdrawn'),
    ('reports/TR12_QUERY_PROGRAM.md', 'ffa7e6e73b5e'):
        ('1', 'reviewed:text-already-pins-the-tag'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', '8011578ecdf0'):  # re-keyed FT2a (CX-373): "canonical" -> "orientation-explicit (raw)" on this line; verdict re-read, unchanged
        ('1', 'reviewed:text-already-cites-r11-and-the-CI'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', '117db48bd83b'):
        ('1', 'reviewed:text-already-reads-correctly'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', '234e2ea62a8f'):
        ('1', 'reviewed:text-already-calls-the-SAT-leg-a-corroboration'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', 'f30bb82f5e61'):  # re-keyed 2026-12-22, CX-37J-U (was 44b4c27eab96): the sentence that holds "now reads" was reworded (a consistency check of the predicate code); re-read, same verdict
        ('1', 'reviewed:ordinary-present-tense-prose;not-a-correction-note'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', '51179888e32e'):
        ('1', 'reviewed:caption-already-reads-by-2-each'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', '671fb44f217f'):
        ('1', 'reviewed:bullet-already-cites-r11-and-the-CI'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', '6f5d3afbea04'):
        ('1', 'reviewed:ordinary-present-tense-prose;not-a-correction-note'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', '9103015c1bee'):
        ('1', 'reviewed:text-already-gives-the-margins-without-minimal'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', '9ec29b3bbc44'):
        ('1', 'reviewed:sentence-already-gives-the-canonical-leaf-count'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', 'b1fe3a45cdb9'):
        ('1', 'reviewed:entry-already-prices-against-the-measured-6.52-percent'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', 'c60b3819912d'):
        ('1', 'reviewed:entry-already-prices-against-the-measured-6.52-percent'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', 'dc64c08cacb1'):
        ('1', 'reviewed:text-already-says-sharing-the-locus'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', 'e5524bd1cd03'):
        ('1', 'reviewed:caveat-already-says-the-fraction-is-weighted'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', 'e58c453b01b8'):
        ('1', 'reviewed:sentence-already-says-not-his-particular-one'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', '0c587d1ca3fa'):  # FT2a (CX-381): the 2026-10-16 note opens on this line
        ('1', 'reviewed:registry-split-26-5-note-2026-10-16'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', 'ebadde92c1ed'):  # re-keyed FT2a (CX-381): the 2026-09-02 marker now follows the 2026-10-16 note; the clause reads 26/5; re-keyed at the FT1 rebase, the note's CX id renumbered only
        ('1', 'reviewed:registry-split-26-5-note-2026-10-16'),
    ('reports/TR2_THE_RULES_CONFLICT.md', '16f3dd64e012'):
        ('1', 'reviewed:sentence-already-withdraws-the-superlative-in-its-own-words'),
    ('reports/TR2_THE_RULES_CONFLICT.md', '352d885dffbc'):
        ('1', 'reviewed:dated-tag;following-sentences-carry-the-withdrawal'),
    ('reports/TR2_THE_RULES_CONFLICT.md', '3da1a028fd5d'):
        ('1', 'reviewed:bullet-already-credits-Moore-and-scopes-Rutt'),
    ('reports/TR2_THE_RULES_CONFLICT.md', '4651a9548a90'):
        ('1', 'reviewed:item-already-lists-the-four-cores'),
    ('reports/TR2_THE_RULES_CONFLICT.md', '5347792796d3'):
        ('1', 'reviewed:sentence-already-reads-consistent-with'),
    ('reports/TR2_THE_RULES_CONFLICT.md', '5a3c0faec052'):
        ('1', 'reviewed:item-already-points-at-the-one-copy'),
    ('reports/TR2_THE_RULES_CONFLICT.md', '608682e5c158'):
        ('1', 'reviewed:text-already-says-the-four-rule-theorem-does-not-survive'),
    ('reports/TR2_THE_RULES_CONFLICT.md', '6f409f5b942d'):
        ('1', 'reviewed:text-already-describes-the-three-slot-footprint'),
    ('reports/TR2_THE_RULES_CONFLICT.md', '8d834628f0a0'):
        ('1', 'reviewed:sentence-already-reads-1.097e39'),
    ('reports/TR2_THE_RULES_CONFLICT.md', '8edf5733ed6a'):
        ('1', 'reviewed:text-already-gives-the-by-V-failures'),
    ('reports/TR2_THE_RULES_CONFLICT.md', '9bcb3a61818f'):
        ('1', 'reviewed:caption-already-reads-by-two-each'),
    ('reports/TR2_THE_RULES_CONFLICT.md', 'eb574eb34716'):
        ('1', 'reviewed:text-already-scopes-what-the-lattice-shows;re-read-after-the-Q-934-note-was-added-before-it;re-read-2026-10-17-after-the-opening-scope-was-added'),
    ('reports/TR2_THE_RULES_CONFLICT.md', 'cd19d093f284'):
        ('2', 'reviewed:tag-is-the-only-withdrawal-in-the-sentence-stating-the-comparison-result'),
    ('reports/TR2_THE_RULES_CONFLICT.md', 'e4fa7b397922'):
        ('1', 'reviewed:paragraph-already-says-vetoed'),
    ('reports/TR3_REPRODUCIBLE_ENUMERATION.md', '16a1484e94fb'):
        ('1', 'reviewed:following-text-already-says-no-host-level-drift-event'),
    ('reports/TR3_REPRODUCIBLE_ENUMERATION.md', '932cc732b054'):
        ('1', 'reviewed:text-already-says-no-anchor-is-host-fragile'),
    ('reports/TR3_REPRODUCIBLE_ENUMERATION.md', 'c8ce7f461ee3'):
        ('1', 'reviewed:text-already-describes-the-opt-in-pre-push-gate'),
    ('reports/TR3_REPRODUCIBLE_ENUMERATION.md', 'c8ebf3cacb0b'):
        ('1', 'reviewed:code-comment-above-already-says-reported-not-enforced'),
    ('reports/TR3_REPRODUCIBLE_ENUMERATION.md', 'ea8441c5d8df'):
        ('1', 'reviewed:following-text-already-says-the-tools-stay-on-their-design'),
    ('reports/TR4_SIZE_OF_THE_SPACE.md', '44d9ab0566a4'):  # re-keyed 2026-11-14, cloud-sweep B7 (was 6335beed5bb4; a cost phrase reworded; verdict re-read, stands)
        ('1', 'reviewed:paragraph-already-says-refuses-and-exits-1'),
    ('reports/TR4_SIZE_OF_THE_SPACE.md', '871aa1b5f28c'):
        ('2', 'reviewed:the-distinct-vs-raw-pairing-it-withdraws-is-still-in-the-sentence-above'),
    ('reports/TR4_SIZE_OF_THE_SPACE.md', '98d091511a86'):
        ('2', 'reviewed:the-withdrawn-3.3e37-figure-is-still-printed-in-the-sentence-above'),
    ('reports/TR4_SIZE_OF_THE_SPACE.md', 'a040cc46ee1a'):
        ('2', 'reviewed:tag-is-what-qualifies-the-15-20-projection-in-the-same-sentence'),
    ('reports/TR4_SIZE_OF_THE_SPACE.md', 'cfdb5878a857'):
        ('1', 'reviewed:text-already-says-all-eight-share-King-Wens-pair-ordering'),
    ('reports/TR4_SIZE_OF_THE_SPACE.md', 'd266588052e1'):
        ('1', 'reviewed:bullet-already-prints-the-probe-count'),
    ('reports/TR5_SYMMETRY.md', '21ce077c312e'):
        ('1', 'reviewed:text-already-says-the-replacement-shipped'),
    ('reports/TR5_SYMMETRY.md', '511a4ff2566e'):
        ('1', 'reviewed:sits-inside-text-already-labelled-superseded'),
    ('reports/TR5_SYMMETRY.md', '44d9ab0566a4'):  # re-keyed 2026-11-14, cloud-sweep B7 (was 6335beed5bb4; a cost phrase reworded; verdict re-read, stands)
        ('1', 'reviewed:paragraph-already-says-refuses-and-exits-1'),
    ('reports/TR5_SYMMETRY.md', '6fba5e7a3e72'):
        ('1', 'reviewed:text-already-says-the-flag-ships'),
    ('reports/TR5_SYMMETRY.md', '9b0c1f76bf72'):
        ('1', 'reviewed:text-already-says-the-inputs-are-public'),
    ('reports/TR5_SYMMETRY.md', '9dcd5360988f'):
        ('1', 'reviewed:bullet-already-gives-the-shipped-command;superseded-text-is-labelled'),
    ('reports/TR5_SYMMETRY.md', 'b90c0e2836b9'):
        ('1', 'reviewed:text-already-says-the-absence-alone-shows-nothing'),
    ('reports/TR5_SYMMETRY.md', 'b9b75ef36afc'):
        ('1', 'reviewed:caption-already-says-24-records-S4-invariant'),
    ('reports/TR5_SYMMETRY.md', 'd739d3b3d7b0'):
        ('1', 'reviewed:text-already-names-the-tree-node-statistic'),
    ('reports/TR6_PARITY_SKELETON.md', '07b994dbdadb'):
        ('1', 'reviewed:paragraph-already-says-fully-public-and-checkable'),
    ('reports/TR6_PARITY_SKELETON.md', '31d97875af16'):  # re-keyed 2026-12-22, CX-37J-U (was 3c218a3dc97d): a clause inside the marker's own text was reworded (the subset run's two certificates are public); re-read, same verdict
        ('1', 'reviewed:text-already-says-corroborating-not-independent'),
    ('reports/TR6_PARITY_SKELETON.md', '75ef4bb55c49'):  # re-keyed 2026-10-17, push group G4 (line edited; verdict re-read, stands)
        ('1', 'reviewed:text-already-states-the-two-modalities'),
    ('reports/TR7_CIRCULAR_READING.md', '950598f00a9b'):
        ('1', 'reviewed:text-already-says-lower-bound'),
    ('reports/TR8_REORDERING_REVISITED.md', '0719eb66ef60'):
        ('1', 'reviewed:text-already-separates-Python-and-Lean-timing'),
    ('reports/TR8_REORDERING_REVISITED.md', '18d9e6d088a8'):
        ('1', 'reviewed:text-already-says-only-one-rarity-is-estimator-independent'),
    ('reports/TR8_REORDERING_REVISITED.md', 'b7b41f516c13'):  # re-keyed 2026-10-29, push group FV2-A (line edited; verdict re-read, stands)
        ('1', 'reviewed:sentence-already-reads-correctly'),
    ('reports/TR8_REORDERING_REVISITED.md', '9ed5548a0e40'):
        ('1', 'reviewed:passage-already-separates-the-two-quantities'),
    ('reports/TR9_PRICING_THE_CONSTRAINTS.md', '36ac98e5990d'):
        ('1', 'reviewed:bare-dated-tag;following-sentences-carry-the-correction'),
    ('reports/TR9_PRICING_THE_CONSTRAINTS.md', 'a5298cb36fc2'):
        ('1', 'reviewed:bare-dated-tag;following-sentences-carry-the-correction'),
    ('reports/TR9_PRICING_THE_CONSTRAINTS.md', 'b3ddf61963b0'):
        ('1', 'reviewed:narration-inside-a-correction-note;text-reads-correctly'),
    ('reports/TR9_PRICING_THE_CONSTRAINTS.md', 'b96b726f4220'):
        ('1', 'reviewed:text-already-reads-62-bit-primes'),
    ('reports/TR9_PRICING_THE_CONSTRAINTS.md', 'd8e1d0becd4b'):
        ('1', 'reviewed:sentence-already-says-zero-hits-bound-nothing'),
    ('reports/certificates/README.md', '2052b944c6ed'):
        ('1', 'reviewed:cell-already-describes-the-fixed-check'),
    ('reports/evidence/decoy/README.md', 'debafc91e8e8'):
        ('1', 'reviewed:paragraph-already-gives-the-relerr-distribution'),
    ('reports/evidence/f11/RESULTS.md', 'bddf92b9a1a9'):
        ('2', 'reviewed:the-re-affirmed-verdict-above-is-what-it-qualifies'),
    ('reports/evidence/f11halfb/README.md', 'd1896fedb93b'):
        ('2', 'reviewed:the-not-withdrawn-sentence-it-supersedes-is-still-above-it'),
    ('reports/evidence/r11/PHASE2_README.md', '3841bb943445'):
        ('2', 'reviewed:the-not-withdrawn-sentence-it-supersedes-is-still-above-it'),
    ('reports/evidence/r11/PHASE2_README.md', 'eec850ded09d'):
        ('1', 'reviewed:dated-label;paragraph-already-states-the-convention'),
    ('reports/evidence/r11/README.md', '552e49ec1111'):
        ('2', 'reviewed:the-not-withdrawn-sentence-it-supersedes-is-still-above-it'),
    ('reports/evidence/tr12/README.md', '32c0b703681b'):
        ('1', 'reviewed:bullet-already-says-no-battery-run-took-the-digests'),
    ('reports/evidence/tr12/README.md', '420b3de03f37'):
        ('1', 'reviewed:table-above-already-carries-the-recount'),
    ('reports/evidence/tr12/README.md', '80ab431c9646'):
        ('1', 'reviewed:bullet-already-scopes-the-container-count-to-t'),
    ('reports/evidence/tr12/v3_rows_n31_20260925/README.md', '27f78169945d'):
        ('1', 'reviewed:narration-inside-a-change-note;text-reads-correctly'),
    ('reports/evidence/w0d_lower_bound/README.md', '2b8aff0baaa3'):
        ('1', 'reviewed:text-already-says-the-atlas-is-distributed'),
    ('runs/20260419_100T_d3_d128westus3/README.md', 'd7c195a0b90a'):
        ('1', 'reviewed:bullet-already-cites-the-git-ls-files-listing'),
    ('runs/20260419_100T_d3_d128westus3/README.md', 'f7f41ce12530'):
        ('1', 'reviewed:dated-label;row-already-says-not-present'),
    ('runs/20260716_f1c5_c1c2c4c5_d128westus3/README.md', '2298a7a58936'):
        ('1', 'reviewed:example-above-already-reads-16384'),
    ('runs/20260716_f1c5_c1c2c4c5_d128westus3/layer_curve.md', 'eacac6a9e8de'):
        ('1', 'reviewed:dated-change-note;the-k19-bar-already-has-19-marks-and-no-count-changed'),
    ('runs/20260906_kc_ladders_n31/README.md', '5a56ba8ff38d'):
        ('1', 'reviewed:text-already-says-the-sidecar-re-reads-the-file'),
    ('viz/viz_kc_field.md', 'd3c5eb82e912'):
        ('1', 'reviewed:text-already-says-seven-plus-the-zero-row'),
    ('viz/viz_kc_grammar.md', '496a379935f2'):
        ('1', 'reviewed:text-already-gives-the-3-2-2-split'),
    ('viz/viz_kc_river.md', '9b90d85f5548'):
        ('1', 'reviewed:bullet-already-says-population-marginals-not-a-walk'),
    ('viz/viz_kc_shells.md', '2c75f1561ed0'):
        ('1', 'reviewed:text-already-describes-the-published-values'),
    ('viz/viz_kc_shells.md', '4b6e37053434'):
        ('1', 'reviewed:bullet-already-names-the-real-paths'),
    ('viz/viz_kc_shells.md', '94f3854c9362'):
        ('1', 'reviewed:text-already-says-31-post-placement-shells'),
    ('viz/viz_kc_shells.md', '9b76c8f78a29'):
        ('1', 'reviewed:text-already-names-the-consumer-path'),
    ('viz/viz_kc_shells.md', 'ea13d01b4000'):
        ('1', 'reviewed:text-already-lists-the-three-refusals'),
    ('viz/viz_scale.md', '30b54e71b0c4'):
        ('1', 'reviewed:status-already-reads-drawn'),
    ('viz/viz_scale.md', '50292e323d81'):
        ('1', 'reviewed:item-already-says-week-long-and-feasible'),
    ('viz/viz_scale.md', 'e5cd851ab33e'):
        ('1', 'reviewed:row-already-cites-TR-11-and-METHODS'),
    ('viz/viz_scale.md', 'ebc0122e15c3'):
        ('1', 'reviewed:heading-already-reads-decided'),
    # tranche Q-937 (2026-10-02, batch 35). These rows were class 3 only because GATE 4b's stale-row
    # finding named two files and was spread over every marker in both; with that finding tied to the
    # one marker it rests on (reports/METHODS.md, the retired "CRITIQUE.md Q1" pointer) they have no
    # gate leg, and were read here by the CX-266 rule (class 2 = the withdrawn wording still stands,
    # or the marker holds the only statement of something the text relies on). The SOLVE_C_CLI.md and
    # layer_curve.md rows are batch-34 markers that reached the table after CX-266 was read.
    ('documentation/CRITIQUE.md', 'd8647d325ace'):  # re-keyed 2026-11-14, cloud sweep B6 (was f6d65e4b454d; VM size/region/cost words reworded; verdict re-read, stands); re-keyed 2026-12-18, CX-37H-U (was d64c6b1d26bf): Q-1328 reworded another sentence of the line and put a dated note on it; the marker's own text is unchanged; re-read, same verdict; re-keyed 2026-12-18, CX-37H-V (was feb0e9d2d6a7): the dated note of CX-37H-U is taken off the line; re-read, same verdict; re-keyed 2026-12-23, CX-37K-F (was f40f19377dc4): Q-1334/Q-1335 reworded another sentence of the line and put a dated note on it; the marker's own text is unchanged; re-read, same verdict; re-keyed 2026-12-23, CX-37K-G (was d8cbff66a7d9): the dated note of CX-37K-F is taken off the line; re-read, same verdict
        ('1', 'reviewed:note-already-says-the-boundary-minimum-did-not-shift'),
    # re-keyed batch 35 (was eaf5abc0b734): only a line-number cite on the line moved; re-read, same verdict.
    # re-keyed batch 46 (was 597d3234e446; CX-340, Q-993): the solve.c cite became the span 46159-46160; re-read, same verdict.
    ('documentation/CRITIQUE.md', 'ccff84dc426f'):  # re-keyed FV2-E2 (was fdeca61f4d29): only the solve.c line cite moved; re-read, same verdict; re-keyed 2026-11-23, CX-37H-C (was e7a0456a1486): only the solve.c line cite moved, by the batch's line map; re-read, same verdict; re-keyed 2026-12-14, CX-37H-P (was 47f90dbe9546): Q-1256 appended a dated note; re-read, same verdict; re-keyed 2026-12-19, CX-37H-X (was 4c2cf146e585): Q-1254 reworded other sentences of the line and put a dated note on it; the marker's own text is unchanged; re-read, same verdict; re-keyed 2026-12-19, CX-37H-Y (was e751409781ea): the dated note of CX-37H-X is taken off the line; re-read, same verdict; re-keyed 2026-12-23, CX-37K-F (was bd0e6d6b30bb): Q-1334/Q-1335 reworded another sentence of the line and put a dated note on it; the marker's own text is unchanged; re-read, same verdict; re-keyed 2026-12-23, CX-37K-G (was 9137259cd5a2): the dated note of CX-37K-F is taken off the line; re-read, same verdict
        ('1', 'reviewed:update-already-states-minimum-5-and-the-overlap-reading-of-ratio-0.007'),
    ('documentation/CRITIQUE.md', '14f8e15eb91d'):
        ('1', 'reviewed:paragraph-already-closes-order-64-Costas-by-construction-and-C1'),
    ('documentation/CRITIQUE.md', '7af2bf88c662'):
        ('1', 'reviewed:proof-already-says-only-all-32-reverse-pairs-together-are-ruled-out'),
    ('documentation/CRITIQUE.md', '515c7944c99a'):
        ('1', 'reviewed:table-already-reads-12/12/8'),
    ('documentation/CRITIQUE.md', '1375d35925cf'):
        ('1', 'reviewed:passage-already-gives-the-circular-14-as-the-circular-reading'),
    ('documentation/CRITIQUE.md', 'd907e831bb97'):
        ('1', 'reviewed:sentence-already-says-13:2'),
    ('documentation/CRITIQUE.md', '46bddd89bbb5'):
        ('1', 'reviewed:label-only;the-narration-after-it-carries-the-correction'),
    ('documentation/CRITIQUE.md', '15db5a90707b'):
        ('1', 'reviewed:item-already-says-the-Golomb-G3-construction-gives-order-64'),
    ('documentation/CRITIQUE.md', 'b20c1fa789ca'):
        ('1', 'reviewed:answer-already-says-three-of-seven-families-cannot-exclude-KW'),
    ('documentation/CRITIQUE.md', '2ba747fae63b'):
        ('1', 'reviewed:item-already-states-the-5-boundary-minimum-at-560T'),
    ('documentation/CRITIQUE.md', '801cfa3e6e7d'):  # re-keyed 2026-11-14, CX-37C-V (was 12cf3ecada50; a dated Q-1134 note on the private 11-axis record was added before the marker; verdict re-read, stands)
        ('2', 'reviewed:marker-holds-the-only-statement-of-the-rerun-result-Mawangdui-9-of-11'),
    ('documentation/CRITIQUE.md', '508d410785a6'):
        ('1', 'reviewed:sentence-already-gives-the-3.4th-4.8th-percentile'),
    ('documentation/CRITIQUE.md', '3ce53bd6ba9a'):
        ('1', 'reviewed:label-only;the-section-already-reports-the-calibration-outcome'),
    ('documentation/CRITIQUE.md', '7e8663968875'):
        ('1', 'reviewed:paragraph-already-says-the-calibration-ran-and-failed-and-the-rest-is-vetoed'),
    ('documentation/SOLVE_C_CLI.md', 'e0d8ba7f7138'):
        ('1', 'reviewed:paragraph-above-already-says-both-checkers-fail-a-duplicate-canonical-class'),
    ('reports/METHODS.md', '0b88d6e7fd91'):
        ('1', 'reviewed:sentence-already-points-at-CORRECTIONS-and-names-no-public-archive'),
    ('reports/METHODS.md', '7572f71d2e55'):
        ('2', 'reviewed:marker-holds-the-only-statement-in-the-C4-bullet-of-what-the-classical-record-attests'),
    ('reports/METHODS.md', 'd5cd7e932a31'):
        ('1', 'reviewed:bullet-already-defines-C5-as-the-63-transition-multiset'),
    ('reports/METHODS.md', '06b77b191546'):
        ('1', 'reviewed:sentence-already-says-priced-and-declined-and-cites-TR-12-section-9'),
    ('reports/METHODS.md', '8dd1ef0fa19f'):
        ('1', 'reviewed:row-already-says-pin-to-a-commit-sha'),
    ('runs/20260716_f1c5_c1c2c4c5_d128westus3/layer_curve.md', 'eacac6a9e8de'):
        ('1', 'reviewed:bar-already-redrawn;note-is-provenance'),
    # tranche batch 35 (2026-10-03): the three markers Q-944 (CX-274) added to SOLVE.md, read by the
    # CX-266 rule. Each records only that the text once called the ~12% magnitude unresolved; the text
    # around it now gives both the ledger figure and the direct estimate.
    ('documentation/SOLVE.md', '9823cbd1f2ae'):
        ('1', 'reviewed:bullet-already-gives-12.1%-ledger-and-12.09%-direct-estimate'),
    ('documentation/SOLVE.md', '5f0ddf10cb02'):
        ('1', 'reviewed:item-already-gives-12.1%-ledger-and-12.09%-direct-estimate'),
    ('documentation/SOLVE.md', '78ad22311840'):
        ('1', 'reviewed:paragraph-already-gives-12.1%-ledger-and-12.09%-direct-estimate'),
    # tranche 3 (2026-10-03, Q-936 (a), batch 36): the `population` rows. Key (file or '-',
    # 'pop:' + gate leg), value (class, review). Each was attributed by a ONE-FILE ablation: the
    # doc gates and the citation gate were run once per file that holds a marker, with only that
    # file's markers deleted (81 runs), and every changed line behind the row was matched to the
    # one-file runs that print the same line (or, for a count, the same line shape). Class `n/a`:
    # the row names no marker of its own. Either it is a count that falls because text inside a
    # deleted span is gone (verdict unchanged), or a line that moves on any edit, or it is the
    # continuation text of a finding whose headline is already tied by line to class-3 rows of the
    # file(s) named. The two findings no line could name are tied by SOLO_ANCHORED below.
    ('-', 'pop:CITATION LINE GATE'):
        ('n/a', 'reviewed:summary-counts-only;legB-all-targets-and-excluded-counts-fall-with-citations-written-inside-deleted-spans;legA-A2-summary-moves-on-any-edit;verdict-tokens-follow-FAILs-already-tied-by-line'),
    ('documentation/SOLVE.md', 'pop:CITATION LINE GATE'):
        ('n/a', 'reviewed:weak-pin-unmatched-list-of-the-content-rule-FAIL;the-SOLVE.md-one-file-run-prints-it;SOLVE.md-markers-are-class-3-by-line'),
    # Review text corrected 2026-12-18 (Q-1296, CX-37H-W; Codex gpt-6.3-astra, round 3) in this value and in the GATE 2c one
    # below. Both ended `its-citing-markers-are-class-3-by-line`. That was false for the marker that holds the pinned
    # citation: no line of the joint run was placed on it, and it read class 2. It is class 3 by SOLO_MEASURED. The
    # pairs stay class n/a: they name no marker of their own.
    ('documentation/SOLVE_PY_CLI.md', 'pop:CITATION LINE GATE'):
        ('n/a', 'reviewed:weak-pin-unmatched-list-of-the-content-rule-FAIL;the-SOLVE_PY_CLI.md-one-file-run-prints-it;the-marker-holding-the-pinned-citation-is-class-3-by-SOLO_MEASURED-not-by-a-cited-line'),
    ('-', 'pop:GATE 2c'):
        ('n/a', 'reviewed:summary-counts-of-the-embedded-citation-run-only;counts-fall-with-citations-inside-deleted-spans;legA2-moves-on-any-edit;FAILs-already-tied-by-line'),
    ('documentation/SOLVE.md', 'pop:GATE 2c'):
        ('n/a', 'reviewed:weak-pin-unmatched-list-of-the-content-rule-FAIL;the-SOLVE.md-one-file-run-prints-it;SOLVE.md-markers-are-class-3-by-line'),
    ('documentation/SOLVE_PY_CLI.md', 'pop:GATE 2c'):
        ('n/a', 'reviewed:weak-pin-unmatched-list-of-the-content-rule-FAIL;the-SOLVE_PY_CLI.md-one-file-run-prints-it;the-marker-holding-the-pinned-citation-is-class-3-by-SOLO_MEASURED-for-the-citation-gate-not-by-a-cited-line;GATE-2c-was-not-run-with-one-marker-removed'),
    ('documentation/SOLVE_C_CLI.md', 'pop:GATE 2'):
        ('n/a', 'reviewed:documented-flag-count-and-doc-token-count-fall-by-1-because-a-deleted-span-names-a-flag;the-code-to-doc-verdict-stays-ok;the-doc-to-code-leg-FAILs-on-the-row-of-that-flag-and-that-FAIL-is-tied-to-its-marker-by-token;q1329b7-kept-logs'),
    ('documentation/SOLVE_PY_CLI.md', 'pop:GATE 2'):
        ('n/a', 'reviewed:documented-flag-count-and-doc-token-count-fall-by-1-because-a-deleted-span-names-a-flag;the-code-to-doc-verdict-stays-ok;the-doc-to-code-leg-FAILs-on-the-row-of-that-flag-and-that-FAIL-is-tied-to-its-marker-by-token;q1329b7-kept-logs'),
    ('documentation/VERIFY.md', 'pop:GATE 2'):
        ('n/a', 'reviewed:documented-flag-count-and-doc-token-count-fall-by-2-because-deleted-spans-name-flags;the-code-to-doc-verdict-stays-ok;the-doc-to-code-leg-FAILs-on-the-rows-of-those-flags-and-each-FAIL-is-tied-to-its-marker-by-token;q1329b7-kept-logs'),
    ('-', 'pop:GATE 2'):
        ('n/a', 'reviewed:the-four-lines-of-advice-the-doc-to-code-leg-prints-under-its-stale-row-FAILs-name-no-doc;each-FAIL-is-tied-to-its-marker-by-token;q1329b7-kept-logs'),
    # Q-1079 (D990, 2026-11-15): an allow column is bound to a count, so blanking the spans makes GATE 3 print
    # `<file>(stale-allowance:...)` for each allowed file whose quotation sits inside a deleted span. Read from the
    # kept base/abl logs of one run: every changed GATE 3 line is one of those FAILs, its header, or the registry
    # note it echoes (which names further files). No finding: the count rule is working on the quotation it binds.
    ('-', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990;FAIL-headers-and-matched-as-lines-of-the-stale-allowance-FAILs;each-names-its-file-below-it'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('documentation/CANONICAL_HASHES.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('documentation/CRITIQUE.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('documentation/DEVELOPMENT.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('documentation/GT_LADDER_FORMAT.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('documentation/LARGE_SCALE_CAMPAIGNS.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('documentation/LITERATURE_RULES_POPULATION_TESTS.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('documentation/SOLVE.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('documentation/SOLVE_C_CLI.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('reports/FULL31_EXACT_AGGREGATES.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('reports/METHODS.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('reports/TR12_QUERY_PROGRAM.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('reports/TR6_PARITY_SKELETON.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('reports/TR9_PRICING_THE_CONSTRAINTS.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990-stale-allowance-FAIL;its-allowed-quotation-sits-inside-a-deleted-span;no-finding'),
    ('documentation/CLAIMS_DECIDED.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990;named-only-in-the-registry-note-echoed-on-another-files-stale-allowance-FAIL;no-finding'),
    ('documentation/PERFORMANCE_HISTORY.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990;named-only-in-the-registry-note-echoed-on-another-files-stale-allowance-FAIL;no-finding'),
    ('documentation/QUERY_INVENTORY.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990;named-only-in-the-registry-note-echoed-on-another-files-stale-allowance-FAIL;no-finding'),
    ('documentation/SAT_CLI.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990;named-only-in-the-registry-note-echoed-on-another-files-stale-allowance-FAIL;no-finding'),
    ('documentation/SYMMETRY_SEARCH.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990;named-only-in-the-registry-note-echoed-on-another-files-stale-allowance-FAIL;no-finding'),
    ('enumeration/LEADERBOARD.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990;named-only-in-the-registry-note-echoed-on-another-files-stale-allowance-FAIL;no-finding'),
    ('reports/TR1_EIGHT_CENTURIES_MEASURED.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990;named-only-in-the-registry-note-echoed-on-another-files-stale-allowance-FAIL;no-finding'),
    ('reports/evidence/w0d_lower_bound/README.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990;named-only-in-the-registry-note-echoed-on-another-files-stale-allowance-FAIL;no-finding'),
    ('runs/20260716_f1c5_c1c2c4c5_d128westus3/layer_curve.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990;named-only-in-the-registry-note-echoed-on-another-files-stale-allowance-FAIL;no-finding'),
    ('documentation/REBUILD_FROM_SPEC.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990;named-only-in-the-registry-note-echoed-on-another-files-stale-allowance-FAIL;no-finding'),
    ('reports/TR3_REPRODUCIBLE_ENUMERATION.md', 'pop:GATE 3'):
        ('n/a', 'reviewed:Q-1079-D990;named-only-in-the-registry-note-echoed-on-another-files-stale-allowance-FAIL;no-finding'),
    ('-', 'pop:GATE 3b'):
        ('n/a', 'reviewed:continuation-of-allowlist-row-matched-nothing-notes-plus-the-ok-count;TR9-and-runs-f1c5-README-one-file-runs-print-them;both-files-markers-are-class-3-by-line'),
    ('-', 'pop:GATE 4b'):
        ('n/a', 'reviewed:WHY-line-of-the-stale-allowlist-FAIL;the-METHODS.md-one-file-run-prints-it;METHODS.md-markers-are-class-3-GATE-4b(file)'),
    ('-', 'pop:GATE 5'):
        ('n/a', 'reviewed:noise-floor-count-125-of-247-to-123-of-241-falls-with-registry-values-inside-deleted-spans;no-finding;CLAIM_TO_ARTIFACT-CRITIQUE-LITERATURE_RULES-SOLVE-TR2-runs'),
    ('-', 'pop:GATE 18'):
        ('n/a', 'reviewed:stale-exemption-text-of-the-GATE-18-FAIL-for-the-SOLVE_PY_CLI.md-allow-row-that-matches-nothing;the-SOLVE_PY_CLI.md-one-file-run-prints-it;that-files-marker-is-class-3-GATE-18'),  # reworded 2026-12-04, CX-37H-I: SOLVE_SUMMARY.md no longer has a marker GATE 18 rests on
    ('-', 'pop:GATE 21'):
        ('n/a', 'reviewed:path-token-count-469-to-465-falls-with-backticked-paths-inside-deleted-spans;verdict-stays-ok;CLAUDE.md-CITATIONS.md-TR12-runs'),
    ('-', 'pop:GATE 25'):
        ('n/a', 'reviewed:documented-flag-use-count-1965-to-1922-falls-with-commands-inside-deleted-spans;no-finding;18-one-file-runs-move-it'),
    ('-', 'pop:GATE 26'):
        ('n/a', 'reviewed:excerpt-and-explanation-text-of-GATE-26-FAILs;each-excerpt-is-printed-by-its-own-files-one-file-run;all-8-files-have-class-3-GATE-26-rows'),
    ('documentation/SEARCH_SPACE_SIZE.md', 'pop:GATE 26'):
        ('n/a', 'reviewed:GATE-26-FAIL-excerpts-that-link-to-SEARCH_SPACE_SIZE.md;printed-by-CANONICAL_HASHES-SOLVE-SOLVE_SUMMARY-one-file-runs;their-markers-are-class-3-GATE-26'),
    ('-', 'pop:GATE 27'):
        ('n/a', 'reviewed:excerpt-and-explanation-text-of-GATE-27-FAILs;each-excerpt-is-printed-by-its-own-files-one-file-run;all-6-files-have-class-3-GATE-27-rows'),
    ('documentation/SEARCH_SPACE_SIZE.md', 'pop:GATE 27'):
        ('n/a', 'reviewed:GATE-27-FAIL-excerpt-that-links-to-SEARCH_SPACE_SIZE.md;printed-by-the-BRANCHES_EXPLAINED.md-one-file-run;its-markers-are-class-3-GATE-27'),
    ('-', 'pop:GATE 29'):
        ('n/a', 'reviewed:directive-shape-count-3-to-2-falls-with-the-correction-that-quotes-one;no-finding;TR8-one-file-run'),
    ('-', 'pop:GATE 33'):
        ('n/a', 'reviewed:superlative-count-7-to-6-falls-with-a-superlative-inside-a-deleted-span;no-finding;LITERATURE_RULES_POPULATION_TESTS-one-file-run'),
    ('-', 'pop:GATE 38'):
        ('n/a', 'reviewed:claim-count-126-to-121-and-quoted-retired-copy-1-to-0-fall-with-text-inside-deleted-spans;no-finding;lean-README-and-TR12-runs'),
    ('-', 'pop:GATE 39'):
        ('n/a', 'reviewed:SE-row-count-9-to-8-and-its-gap-exemption-4-to-3-fall-together;no-finding;TR10-one-file-run'),
    ('-', 'pop:GATE 41'):
        ('n/a', 'reviewed:mention-count-of-65281-49-to-44-falls-with-mentions-inside-deleted-spans;no-finding;CAMPAIGN_METHODOLOGY-CANONICAL_HASHES-TR5-runs'),
    ('-', 'pop:GATE 44'):
        ('n/a', 'reviewed:verdict-count-2-to-1-is-the-MCKENNA.md:88-span;its-FAIL-is-tied-by-SOLO_ANCHORED-GATE-44'),
    ('-', 'pop:GATE 53'):
        ('n/a', 'reviewed:continuation-text-of-the-GATE-53-sum-FAIL;the-LARGE_SCALE_CAMPAIGNS.md-one-file-run-prints-it;its-markers-are-class-3-GATE-53(file)'),
    ('documentation/LARGE_SCALE_CAMPAIGNS.md', 'pop:GATE 53'):
        ('n/a', 'reviewed:continuation-text-of-the-GATE-53-sum-FAIL;the-LARGE_SCALE_CAMPAIGNS.md-one-file-run-prints-it;its-markers-are-class-3-GATE-53(file)'),
    ('-', 'pop:GATE 56'):
        ('n/a', 'reviewed:judged-paragraph-count-13-to-17-rises-when-spans-no-longer-hide-figures;verdict-stays-ok;notes-tied-by-line-to-PROJECT_OVERVIEW.md'),
    ('-', 'pop:GATE 66'):
        ('n/a', 'reviewed:FIX-line-of-the-GATE-66-verbatim-FAIL;the-TRIGRAM_STRUCTURE.md-one-file-run-prints-it;its-markers-are-class-3-GATE-66'),
    ('-', 'pop:GATE 86'):
        ('n/a', 'reviewed:explanation-text-of-the-GATE-86-digest-FAIL;the-PREREG_CLASSA_QUERY_SET.md-one-file-run-prints-it;its-markers-are-class-3-GATE-86(file)'),
    ('-', 'pop:GATE 89'):
        ('n/a', 'reviewed:corpus-byte-count-moves-on-any-edit;the-DOC-GATES-summary-follows-FAILs-tied-elsewhere'),
    ('-', 'pop:GATE 94 (ADVISORY)'):
        ('n/a', 'reviewed:advisory-live-count-falls-with-phrasings-quoted-inside-deleted-spans;CAMPAIGN_METHODOLOGY-GUIDE-viz_kc_river-runs'),
    # batch 50 (CX-354 item 5): "now reads" narration in the c8screen bundle README describing a
    # code-comment edit between the pinned instrument and the committed scorer (solve.c:52360); the
    # frozen digest 486cac40... is stated beside the amended 529fb27a..., so nothing withdrawn can be
    # re-derived and no public claim rests on the phrase.
    ('reports/evidence/c8screen/README.md', '0b049652ee25'):
        ('1', 'reviewed:narration-inside-a-code-change-note;both-digests-stated-and-correct;CX-354-item-5-carries-the-change'),
    # push group G4 (2026-10-17): markers added or re-read on lines this group edited; each verdict read in place
    ('documentation/CRITIQUE.md', 'f7559186adac'):
        ('1', 'reviewed:sentence-now-reads-chi-square-invalid-exact-tests-not-run'),
    ('documentation/CRITIQUE.md', 'ed259a02dbfb'):
        ('1', 'reviewed:sentence-now-reads-the-full-8x8-grid'),
    ('documentation/CRITIQUE.md', '30b4887c9aeb'):
        ('1', 'reviewed:sentence-now-withdraws-actively-minimizes'),
    ('documentation/CRITIQUE.md', 'be1089519ddb'):
        ('1', 'reviewed:sentence-now-reads-no-mean-gap-signal'),
    ('documentation/CRITIQUE.md', '51e157d192b4'):
        ('1', 'reviewed:sentence-now-says-which-two-statements-survive'),
    ('documentation/CRITIQUE.md', '3b812e27fe7e'):
        ('1', 'reviewed:sentence-already-gives-the-raw-estimate-and-the-slice-counts;re-read-2026-10-17-after-the-B1-B4-clause'),
    ('documentation/CRITIQUE.md', '3e6748823c1e'):
        ('1', 'reviewed:sentence-now-gives-the-measured-octet-pattern'),
    ('documentation/CRITIQUE.md', 'c7e9ca794979'):
        ('1', 'reviewed:sentence-now-says-only-the-KW-facing-integration-never-ran'),
    ('documentation/SPECIFICATION.md', 'd87d46404e82'):  # re-keyed 2026-10-29, push group FV2-A (line edited; verdict re-read, stands)
        ('1', 'reviewed:sentence-now-names-the-tail-statistic-and-the-command-interval'),
    ('reports/FULL31_EXACT_AGGREGATES.md', 'a27023c370e2'):
        ('1', 'reviewed:sentence-now-separates-the-engine-rungs-from-the-n16-recount'),
    ('reports/TR2_THE_RULES_CONFLICT.md', '300bdb5af12e'):
        ('1', 'reviewed:note-now-says-the-halves-are-witnessed'),
    ('reports/TR3_REPRODUCIBLE_ENUMERATION.md', '7a5e3fbf522c'):
        ('1', 'reviewed:sentence-now-says-completed-cells-are-skipped-and-in-progress-cells-rewalked'),
    ('reports/TR5_SYMMETRY.md', 'bd866487a4b9'):  # re-keyed 2026-10-22, push group FV1 (line edited; verdict re-read, stands)
        ('1', 'reviewed:note-now-says-a-twin-lies-in-a-different-depth-3-cell'),
    ('reports/TR5_SYMMETRY.md', '8ed64452227e'):
        ('1', 'reviewed:bullet-now-names-the-shipped-command'),
    ('reports/evidence/f11halfb/RESULTS.md', '01b9f5cba659'):
        ('1', 'reviewed:bullets-now-read-precursor-set-and-observed'),
    ('viz/viz_tr4_boundary_information.md', '4597c3528c63'):
        ('1', 'reviewed:dated-note-CX-37B-A-bounds-k-by-23'),
    ('reports/CAPSTONE_GUIDE.md', '746ed74317ff'):
        ('1', 'reviewed:Q1049-D538-dated-note-keeps-the-old-words;sentence-already-states-the-corrected-wording'),
    ('reports/FULL31_EXACT_AGGREGATES.md', '8915639b785e'):
        ('1', 'reviewed:Q1049-D538-dated-note-keeps-the-old-words;sentence-already-states-the-corrected-wording'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', 'cef45e5e731f'):
        ('2', 'reviewed:Q1019-only-statement-in-section-6-that-the-record-supports-no-ratio-dependence;small-budget-paragraph-below-is-unchanged'),
    ('documentation/CAMPAIGN_METHODOLOGY.md', '588ac1635303'):
        ('1', 'reviewed:Q1019-dated-correction-keeps-the-old-words;sentence-already-states-the-same-two-facts-at-11.2T'),
}

# SOLO_ANCHORED — markers a one-file ablation (Q-936 (a)) named for a gate finding that cites no
# line and names no file, so the joint ablation could not tie it to any marker. Each was then
# ablated alone in its file (every other marker of the file left in place) and is the only one that
# turns the gate red. Key (file, line_sha), value (gate leg, review). Applied only when that gate's
# section changed in the run; a key that matches no line, or whose gate did not change, is reported
# on stderr. The row gets the leg with a `(solo)` suffix and is class 3.
SOLO_ANCHORED = {
    # GATE 71: line 421's parenthesised marker fills the whole line; deleting it leaves a blank line
    # that splits the chain paragraph ("independent arrival" above, "→ ROAE" below), so the gate finds
    # 0 chain paragraphs. Moving it must keep the paragraph whole.
    ('documentation/CITATIONS.md', 'a5662de10714'):
        ('GATE 71', 'solo:blank-line-left-by-the-span-splits-the-chain-paragraph'),
    # GATE 44: the span holds one of the corpus's two narrated null-spectrum verdicts; without it the
    # gate falls under its floor of 2 and reports that it is measuring nothing.
    ('documentation/MCKENNA.md', '3a92c159f931'):
        ('GATE 44', 'solo:span-holds-one-of-the-two-null-spectrum-verdicts-the-gate-floor-needs'),
    # GATE 3 (Q-1372): the span holds the one quotation of RP-024b9bc8's phrase that the row's allow column
    # binds in this file. Removed alone, the count falls below the allowance and GATE 3 fails with
    # `documentation/CANONICAL_HASHES.md(stale-allowance:...)`. Until Q-1372 this marker was tied through the
    # line number in the registry note GATE 3 echoes; that tie was true here and false after a line shift
    # elsewhere, so it is now keyed on the line's content. It is not the only marker GATE 3 depends on
    # (backlog Q-1390); it is the one this table names, and the section's file-less FAIL headers are
    # explained through it as they were before.
    ('documentation/CANONICAL_HASHES.md', 'cb26064afc3d'):
        ('GATE 3', 'solo:span-holds-the-one-allowed-quotation-of-RP-024b9bc8;removed-alone-GATE-3-fails-stale-allowance'),
}

# SOLO_MEASURED (Q-1296, 2026-12-18, CX-37H-W) -- markers a gate was shown to depend on by removing that ONE marker
# (newlines kept, every other marker left in place) and running the gate, where the joint ablation and the rules of
# attribute() gave the row no leg. Key (file, line_sha), value (gate leg, review). The row gets the leg with a
# `(solo)` suffix and is class 3. Unlike SOLO_ANCHORED this writes LEGS ONLY: it explains no changed line and marks
# no section attributed, so every UNATTRIBUTED line of the run stands as it was; and it applies whatever the run's
# logs hold, because the measurement was made outside the run. Each entry records a measurement of
# one tree. Before retiring it, repeat the one-marker measurement and establish that the gate passes.
# WHAT THE KEY CHECKS (Codex, round 3 of Q-1296). The key checks the file and the first 12 hex digits
# of the hash of the token line's text. It cannot establish the identity of the measured occurrence.
# Zero matching marker lines or more than one distinct matching line produces one UNATTRIBUTED
# finding per key. All matching marker and narration rows keep the leg. Rows on the same line count
# as one match. The finding persists while the key has zero or multiple matching lines. Recheck the
# measurement and resolve the key before relying on the affected rows.
# An ordinary text edit, even white space outside the marker, changes the line hash. If exactly one
# unedited copy remains elsewhere in the file, that copy can retain the leg without a key finding.
# The key does not validate surrounding text, continuation lines of a multiline marker, the gate,
# its pins or the cited target. Changes to any of these can invalidate the measurement.
SOLO_MEASURED = {
    # The marker holds this page's solve.c citation that the reviewed content pin of the citation gate (CONTENT_PINS
    # row SOLVE_PY_CLI.md -> solve.c) vouches for. Measured 2026-12-17 on the published tree: with this marker alone
    # removed, `citation_line_gate.sh --all-files --all-targets` goes from PASS to FAIL (the pin matches no citation;
    # the content rule fails). GATE 2c was not run with the one marker removed, so the leg is the citation gate alone.
    # How the joint run missed it: the clean run's PINLOC line for the pin is gone, and a vanished line that is not a
    # finding is skipped; the `[weak-pin-unmatched]` line that names the pin is not in the finding pattern, so it is
    # read as a count and becomes a population row; and the content-rule failure names the pin with no key, so it goes
    # to the file-level pass, where another marker of the page had already explained the file. The marker that
    # shares its paragraph was removed alone too, and the gate stayed green: it has no entry.
    ('documentation/SOLVE_PY_CLI.md', 'e7c1a21b83f7'):
        ('CITATION LINE GATE', 'solo:holds-the-content-pinned-solve.c-citation;removed-alone-the-citation-gate-fails'),
}

def md_files():
    # Q-1137 (CX-37H-H): outside a git work tree `git ls-files` exits 128; that used to end in a traceback with no
    # verdict line. A corpus that cannot be listed is ERROR, never an empty inventory. A successful `git ls-files` is
    # not proof of a work tree: with GIT_DIR set to a bare repository it lists an index, possibly an empty one
    # (OpenAI Codex review SMALLFIX-20261202, finding 18), so the work tree is asked for first, and only the literal
    # answer `true` passes.
    try:
        wt = subprocess.run(['git', 'rev-parse', '--is-inside-work-tree'], capture_output=True)
        if wt.returncode != 0 or wt.stdout.strip() != b'true':
            raise subprocess.CalledProcessError(wt.returncode or 1, 'git rev-parse', wt.stdout,
                                                wt.stderr or b'not inside a git work tree (git rev-parse '
                                                b'--is-inside-work-tree: ' + (wt.stdout.strip() or b'no answer') + b')')
        out = subprocess.run(['git', 'ls-files', '-z', '--', '*.md'], capture_output=True, check=True).stdout
    except (OSError, subprocess.CalledProcessError) as e:
        err = getattr(e, 'stderr', b'') or b''
        print('CORRECTION_MARKER_INVENTORY=ERROR cannot list the markdown files (git: %s)'
              % (err.decode('utf-8', 'replace').strip().split('\n')[0] or e), file=sys.stderr)
        sys.exit(2)
    # surrogateescape: a path that is not UTF-8 reaches the ERROR below, not a traceback
    fs = sorted(f for f in out.decode('utf-8', 'surrogateescape').split('\0') if f and not EXCLUDE.search(f))
    # Q-1297: attribute() reads a file name back out of a gate's output line with the patterns CITE, CITE2, MDPATH,
    # ARROW and SECREF, which know the characters below and no others. A tracked name with a space (or any other
    # character) was cut at it, and the rest read as ANOTHER file: `my doc.md` was attributed to `doc.md`.
    odd = [f for f in fs if not re.fullmatch(r'[A-Za-z0-9_./-]+\.md', f)]
    if odd:
        print('CORRECTION_MARKER_INVENTORY=ERROR a tracked markdown path holds a character outside [A-Za-z0-9_./-] '
              '(%r): a gate line that names it cannot be read back' % odd[0], file=sys.stderr)
        sys.exit(2)
    return fs

def lsha(s):
    return hashlib.sha256(s.encode()).hexdigest()[:12]

def read_lf(p):
    """Q-1297: the text of an inventoried file, with no newline translation. The citation gate and the doc gates
    count lines by LF. Python's default text mode also ends a line at a lone carriage return, so one CR moved every
    later line number of this inventory by one against the gates it attributes, and ablate() wrote the CR back as
    LF, which changed the file being measured. A carriage return (lone or in CRLF) is an ERROR: .gitattributes
    pins the work tree to LF, so a file that holds one is not the published file."""
    with open(p, encoding='utf-8', newline='') as fh: text = fh.read()
    if '\r' in text:
        print('CORRECTION_MARKER_INVENTORY=ERROR carriage return in %s (line %d): this inventory counts lines by LF, '
              'as the gates do; check the file out with LF line endings' % (p, text.count('\n', 0, text.index('\r')) + 1),
              file=sys.stderr)
        sys.exit(2)
    return text

def match_bracket(text, i, op='[', cl=']'):
    """index just past the `cl` matching the `op` at i, bounded by the paragraph (blank line)."""
    depth = 0; j = i; n = len(text)
    while j < n:
        c = text[j]
        if c == op: depth += 1
        elif c == cl:
            depth -= 1
            if depth == 0: return j + 1, True
        elif c == '\n' and re.match(r'\n[ \t]*(\n|$)', text[j:j+80]):
            return j, False
        j += 1
    return n, False

def hits(text):
    """(start, token, form) for every bracketed/narration hit and every parenthesised marker."""
    h = [(m.start(), m.group(0).lstrip('['), 'bracket') for m in HIT.finditer(text)]
    h += [(m.start(), m.group(1).capitalize(), 'paren') for m in PAREN.finditer(text)]
    return sorted(h)

def spans(text):
    """yield (start, end, kind, token, closed, token_pos) for every hit in text."""
    for (s, tok, form) in hits(text):
        ls = text.rfind('\n', 0, s) + 1
        le = text.find('\n', s); le = len(text) if le < 0 else le
        if CHANGELOG.match(text[ls:le]):
            yield (s, s, 'changelog', tok, True, s); continue
        if tok == 'now reads':
            yield (s, s + len(tok), 'narration', tok, True, s); continue
        if form == 'paren':
            e, closed = match_bracket(text, s, '(', ')')
            b = s
            pre = re.search(r'(?:⚠️? ?)?(\**)$', text[max(ls, s-8):s])
            if pre and pre.group(0):
                b = s - len(pre.group(0)); st = pre.group(1)
                if closed and st and text[e:e+len(st)] == st: e += len(st)
            yield (b, e, 'marker', tok, closed, s); continue
        e, closed = match_bracket(text, s)
        if closed and text[e:e+1] == '(':   # a markdown LINK whose text starts with the word
            yield (s, s, 'ledger-link', tok, True, s); continue
        # widen over the decoration around the bracket: `⚠ **[` … `]**`
        b = s
        pre = re.search(r'(⚠️? ?)?\*\*$', text[max(ls, s-8):s])
        if pre: b = s - len(pre.group(0))
        if closed and text[e:e+2] == '**': e += 2
        yield (b, e, 'marker', tok, closed, s)

def line_of(text, pos):
    return text.count('\n', 0, pos) + 1

def blocks(lines):
    """line -> (first,last) of its block: a table row alone, else its blank-line paragraph."""
    blk = {}; n = len(lines); i = 0
    while i < n:
        if not lines[i].strip(): i += 1; continue
        if lines[i].lstrip().startswith('|'):
            blk[i+1] = (i+1, i+1); i += 1; continue
        j = i
        while j + 1 < n and lines[j+1].strip() and not lines[j+1].lstrip().startswith('|'): j += 1
        for k in range(i, j+1): blk[k+1] = (i+1, j+1)
        i = j + 1
    return blk

def inventory():
    rows = []
    for f in md_files():
        try: text = read_lf(f)
        except (OSError, UnicodeDecodeError) as e:
            # FV2-G3a (Codex gpt-6-astra F06-002#8): an unreadable or undecodable file is not a smaller corpus
            print('CORRECTION_MARKER_INVENTORY=ERROR unreadable %s: %s' % (f, e), file=sys.stderr); sys.exit(2)
        lines = text.split('\n')
        seen = {}
        for (b, e, kind, tok, closed, tp) in spans(text):
            ln = line_of(text, tp)          # the line the TOKEN sits on (a decoration may start earlier)
            el = line_of(text, e - 1) if e > tp else ln
            key = (ln, kind, tok)
            if key in seen:
                # Q-1295: a second marker with the same kind and token on the line shares the row. The row used to
                # keep the FIRST span's end, so a later marker that ran on to further lines was tied by line as
                # if it ended where the first did. The row now ends where the longest of them ends, and reads
                # unclosed when any of them is. In attribute() the rule stays "the marker whose block holds the
                # cited line, else every marker of the file" (`near or ms`): a row that ends where its marker ends
                # gives the first branch its true answer, and the `(file)` tags that this removes were the fallback.
                r0 = seen[key]
                if el > r0['end']: r0['end'] = el
                if e > r0['e']: r0['e'] = e
                r0['closed'] = r0['closed'] and closed
                continue
            seen[key] = dict(file=f, line=ln, end=el, kind=kind, token=tok, closed=closed,
                             b=b, e=e, sha=lsha(lines[ln-1]))
            rows.append(seen[key])
    return rows

def ablate(root):
    """delete every marker/narration span in the copy at root, newlines kept."""
    n = 0
    for f in md_files():
        p = os.path.join(root, f)
        text = read_lf(p)
        cut = [(b, e) for (b, e, kind, tok, closed, tp) in spans(text) if kind in ('marker', 'narration') and e > b]
        if not cut: continue
        out = []; last = 0
        for (b, e) in sorted(cut):
            if b < last: b = last
            if e <= last: continue
            out.append(text[last:b]); out.append(re.sub(r'[^\n]', '', text[b:e])); last = e
        out.append(text[last:])
        new = ''.join(out)
        if new.count('\n') != text.count('\n'): raise SystemExit(f'correction_marker_inventory: blanking changed the line count of {f} (line citations would shift)')
        with open(p, 'w', encoding='utf-8', newline='') as fh: fh.write(new)   # Q-1297: no newline translation
        n += len(cut)
    return n

VERDICT_SEC = '(doc-gates verdict)'
def sections(path):
    """[(section header, line)] for a gate log; header = the last `== … ==` line above."""
    res = []; cur = '(preamble)'
    # Q-1297 (Codex Q1297-R1-2): newline='' -- a carriage return inside a gate's output line is not a line end
    for l in open(path, encoding='utf-8', errors='replace', newline='').read().split('\n'):
        if re.match(r'^== .* ==$', l):
            cur = l.strip()
        elif l.startswith('DOC GATES: '):
            # the run's verdict and its fixed footer prose (which quotes `[FAIL]`/`[WARN]`/`[note]`) belong
            # to no gate; it used to be read as part of the LAST section, so an ablation that turned the
            # verdict from PASS to FINDINGS made the vanished footer lines file-less "findings" of that
            # gate (G5c rebuild on 0df730cb: three UNATTRIBUTED lines under GATE 89). The verdict itself
            # is read separately (the status and `DOC GATES: (PASS|FINDINGS)` checks below).
            cur = VERDICT_SEC
        res.append((cur, l))
    return res

CITE = re.compile(r'([A-Za-z0-9_./-]+\.md):([0-9]+)')

CITE2 = re.compile(r'(?:^|\s):([0-9]+) \[([A-Za-z0-9_./-]+\.md)\]')   # citation gate's ":N [path]" form
# Q-1372 (Claude Fable 5.2, final read of 2026-12-22, item 2): GATE 3 echoes a registry row's note in brackets after the
# words that say what it matched: `matched as the fixed string: "<phrase>"   (<note>)`, and for a hashed row
# `matched by sha256 of the <n>-character span at a dollar sign   (<note>)`. A note is dated text. A `file.md:N`
# in it names line N on the day the note was written, and later edits move lines, so a citation read from the
# note tied whatever marker sits on line N today: RP-81b89999's note cites line 788 of CAMPAIGN_METHODOLOGY.md,
# and after a two-line shift above it an unrelated marker on that line would be listed as class 3 under
# GATE 3. Line citations are now read from the gate's own words only. The note still counts everywhere else
# (the file names that make population rows, the finding tags; no registry note holds a tag).
ECHOED_NOTE = re.compile(r'^(\s*matched (?:as the fixed string: ".*?"|by sha256 of the [0-9]+-character span at a dollar sign))'
                         r'   \(.*\)\s*$')
def own_words(l):
    m = ECHOED_NOTE.match(l)
    return m.group(1) if m else l
MDPATH = re.compile(r'[A-Za-z0-9_./-]+\.md\b')
ARROW = re.compile(r'([A-Za-z0-9_./-]+\.md)->[A-Za-z0-9_./-]+\[([^\]]+)\]')
QUOTE = re.compile(r'"([^"]{6,})"')
SECREF = re.compile(r'([A-Za-z0-9_./-]+\.md) -> ([A-Za-z0-9_./-]+\.md) §"([^"]+)"')   # GATE 4b's stale-row form
# Q-1329: the stale-row finding of GATE 2's doc-to-code leg (scripts/cli_doc_to_code_gate.sh), and that leg's
# doc-side token pattern. A row of scripts/cli_doc_to_code_rows.tsv covers a token the doc names; when the only
# places that name it are inside marker spans, the ablated doc no longer names it and the leg says so.
STALEROW = re.compile(r'scripts/cli_doc_to_code_rows\.tsv:[0-9]+: ([A-Za-z0-9_./-]+\.md) no longer names (--[a-z0-9][a-z0-9_-]*); remove the row$')
CLITOKEN = re.compile(r'--[a-z0-9][a-z0-9_-]*')
# Legs whose output changes on ANY edit to a file of their population, whatever the edit: a TR body
# edit needs a revision row (GATE 13, report-only), and the citation gate's leg-A summary counts
# edited files. They are requirements every tranche meets, not evidence that a marker is anchored.
ANY_EDIT = ('GATE 13',)
# REANCHORED (Q-937, batch 35) — gate legs that no longer depend on marker TEXT alone: the gate now
# also accepts a stable anchor, named here, that a moved marker leaves behind. A class-3 row whose
# EVERY leg is listed here, and whose ablation turned EVERY one of those legs red (a [FAIL] line
# tied to the row), reads `reanchored:<leg>=<anchor>[+…]` instead of `gate-anchored`. Both halves
# are needed: the gate's own mutants (tests.py TestQ937LedgerAnchoredGates) show the anchor counts
# and nothing weaker does; the red ablation shows that moving the marker WITHOUT leaving the anchor
# is caught loudly, so the move cannot narrow the leg silently. A listed leg whose removal changed
# only a count or a note stays `gate-anchored`: that is the silent case this table must not hide.
#   ledger-anchor = a `[CORRECTIONS CX-<n>](…/CORRECTIONS.md)` link in the block (GATE 27) or on the
#                   line (GATE 26) whose CX entry quotes the figure; the header of GATE 27 has the rules.
#   allowlist-row = GATE 3b: the marker QUOTES the retracted figure, and a DOC_GATE_FIGURE_ALLOWLIST.txt
#                   row exempts that quote. Moving the marker takes the figure with it; what was left
#                   behind was the row, which printed a [note] and passed. A row that matches nothing
#                   now FAILS (Q-937), so the move must delete it in the same change.
#   ruling-token  = GATE 18: the gate accepts the rule's own pointer token on the line (a pointer to
#                   the ruling, e.g. the METHODS §"Legacy shorthand" note) or a registry allow/open
#                   row, and fails a row that matches nothing; neither is marker text. No gate change.
#                   GATE 4b: the same for DOC_GATE_SECREF_ALLOWLIST.txt, whose rows already fail when stale:
#                   the marker quotes a retired section pointer, and a row exempts that quote.
REANCHORED = {'GATE 26': 'ledger-anchor', 'GATE 27': 'ledger-anchor',
              'GATE 3b': 'allowlist-row', 'GATE 4b': 'allowlist-row', 'GATE 18': 'ruling-token'}
# STAYS3 — a class-3 marker that cannot be freed, keyed (file, line_sha) -> (legs as the TSV prints
# them, review). Applied only while the row's measured legs are exactly those: a new leg on the same
# marker brings `gate-anchored` back.
STAYS3 = {
    # GATE 66 holds TRIGRAM_STRUCTURE.md's fenced attribution ledger byte-identical to the header of
    # lean/TrigramTheorems.lean, and these two markers are inside that fence: they are the Lean
    # header's own text. They can move only together with an edit to the Lean file (Lean work is
    # routed separately), so they stay with the verbatim copy.
    ('documentation/TRIGRAM_STRUCTURE.md', '5edd45dc0476'):
        ('GATE 66', 'stays:verbatim-copy-of-the-lean/TrigramTheorems.lean-header;moves-only-with-the-Lean-file'),
    ('documentation/TRIGRAM_STRUCTURE.md', '58a1c902d08a'):
        ('GATE 66', 'stays:verbatim-copy-of-the-lean/TrigramTheorems.lean-header;moves-only-with-the-Lean-file'),
}

def attribute(base, abl):
    from collections import Counter
    rows = inventory()
    bl = Counter(l for (_, l) in sections(base))
    by = {}
    for r in rows: by.setdefault(r['file'], []).append(r)
    blk = {}; src = {}
    changed = {}; attributed = {}; anyedit = set(); pop = set()
    allmd = set(md_files())
    def resolve(f):
        # Q-1297 (Codex gpt-6.3-astra, Q1297-R1-1): the name is resolved against EVERY tracked .md first, as the
        # citation gate resolves it (one leading `./` dropped; an exact path, else the one path that ends in
        # `/<name>`), and only then asked for rows. Resolved against the files with rows alone, `X.md` naming a
        # marker-free root file was handed to the X.md of another directory, and its finding tied there.
        if f.startswith('./'): f = f[2:]
        if f not in allmd:
            g = [k for k in allmd if k.endswith('/' + f)]
            if len(g) != 1: return None
            f = g[0]
        return f if f in by else None
    def load(f):
        if f not in src:
            src[f] = read_lf(f).split('\n'); blk[f] = blocks(src[f])
    linehit = set(); deferred = []; untied = []; section_only = []
    def tag(r, leg, sec, line=''):
        r.setdefault('legs', set()).add(leg); attributed[sec] = 1
        if '[FAIL]' in line: r.setdefault('red', set()).add(leg)
        if not leg.endswith('(file)'): linehit.add((sec, r['file']))
    # F06-002#3: the changes are BOTH directions. A base line that vanished after the ablation (a
    # diagnostic the markers' removal silenced) is a gate dependency exactly as a new line is; it used
    # to be left in the baseline Counter and never examined. Each vanished line is accounted the same way.
    al = Counter(l for (_, l) in sections(abl))
    gone = []
    for (sec, l) in sections(base):
        if al[l] > 0: al[l] -= 1; continue
        gone.append((sec, l))
    goneset = set(gone)
    newl = []
    for (sec, l) in sections(abl):
        if bl[l] > 0: bl[l] -= 1; continue
        newl.append((sec, l))
    for (sec, l) in newl + gone:
        if sec == VERDICT_SEC: continue
        leg = sec.strip('= ').split(':')[0]
        if leg in ANY_EDIT: anyedit.add(sec); continue
        finding = bool(re.search(r'\[(FAIL|note|WARN|NEW|REPIN|inhunk)\]', l))
        # a vanished COUNT line is the other half of a count that moved, which its new line already
        # reports as a population change; a vanished FINDING is accounted like a new one
        if (sec, l) in goneset and not finding: continue
        changed[sec] = changed.get(sec, 0) + 1
        lc = own_words(l)   # Q-1372: never a line number from an echoed registry note
        cites = [(f, n) for (f, n) in CITE.findall(lc)] + [(f, n) for (n, f) in CITE2.findall(lc)]
        hit = False; ntag = 0
        for (f, n) in cites:
            f = resolve(f)
            if f is None: continue
            # a file with no marker line cannot explain a diagnostic by line (CORRECTIONS.md's own
            # lines quoted by GATE 94, say): such a cite is judged like a line naming no file
            if not any(r['kind'] in ('marker', 'narration') for r in by[f]): continue
            n = int(n); load(f); hit = True
            lo, hi = blk[f].get(n, (n, n))
            for r in by[f]:
                if r['kind'] not in ('marker', 'narration'): continue
                if r['line'] <= n <= r['end'] or (lo <= r['line'] <= hi) or (r['line'] <= hi and r['end'] >= lo):
                    tag(r, leg, sec, l); ntag += 1
        if ntag: continue
        if (sec, l) in goneset:
            # a vanished finding is tied by its cited LINE only, never spread over a file: untied with a
            # citation of a marker-bearing file, else explained only by its section's own ties (below)
            (untied if hit else section_only).append((sec, l)); continue
        # F06-002#4: a resolved citation that no marker covers explained NOTHING. It used to set hit and
        # stop, so the diagnostic vanished whenever another line of its section tagged a marker. A
        # finding of that shape is UNATTRIBUTED, line by line; a count line is a population change.
        if hit:
            if finding: untied.append((sec, l))
            else:
                for f in (set(MDPATH.findall(l)) or {'-'}):
                    pop.add((sec, resolve(f) or '-'))
            continue
        # the citation gate's pin form `CITING.md->TARGET[key]`: the CITING line's text changed, so
        # the marker in CITING whose block holds `key` is the one the pin rests on.
        for (f, key) in ARROW.findall(l):
            f = resolve(f)
            if f is None: continue
            load(f); hit = True
            ms = [r for r in by[f] if r['kind'] in ('marker', 'narration')]
            near = [r for r in ms if key in '\n'.join(src[f][blk[f].get(r['line'], (r['line'], r['end']))[0]-1:max(blk[f].get(r['line'], (0, r['end']))[1], r['end'])])]
            for r in (near or ms): tag(r, leg if near else leg + '(file)', sec, l); ntag += 1
        if hit:
            if not ntag and finding: untied.append((sec, l))
            continue
        # a COUNT line ([ok]/[info]/[cite]/[measured]/scanned …) naming no finding: the gate's
        # population moved. Recorded per section (and file, when one is named), not per marker.
        if not finding:
            for f in (set(MDPATH.findall(l)) or {'-'}):
                pop.add((sec, resolve(f) or '-'))
            continue
        # a FINDING with no line cited: file-level (an allowlist anchor that matched nothing, a
        # digest, a sum over a file). Narrowed by any quoted anchor the line carries; else the file.
        deferred.append((sec, leg, l))
    # second pass, so a file-level finding can see the line-level ones of its own section: a finding
    # that names a file the same section already tied to a marker by line (the citation gate's
    # `[inhunk]`/`[REPIN]` lines, then its `leg A2` summary naming the same pair) is explained by
    # them, and is not spread over every other marker in that file.
    deferred_untied = []
    for (sec, leg, l) in deferred:
        # Q-1329: the doc-to-code leg's stale-row finding names a file and a flag, cites no line and quotes
        # nothing, so the fallback below spread it over EVERY marker of the file (measured on the q1329b7 tree:
        # four findings made all 67 marker rows of three CLI pages class 3 `GATE 2(file)`, and 59 reviewed keys
        # went stale). The row rests on the spans that hold the token, read with the leg's own token pattern.
        # A finding of this shape that no span explains is left UNATTRIBUTED: nothing in the ablation removed
        # the token, so no marker is evidence for it.
        m = STALEROW.search(l)
        if m:
            a = resolve(m.group(1)); near = []
            if a is not None:
                text = read_lf(a)
                near = [r for r in by[a] if r['kind'] in ('marker', 'narration')
                        and m.group(2) in CLITOKEN.findall(text[r['b']:r['e']])]
            for r in near: tag(r, leg, sec, l)
            if not near: deferred_untied.append((sec, l))
            continue
        # GATE 4b's stale-row form `SRC.md -> TGT.md §"key"` (Q-937): the row exempted a reference
        # written in SRC, so the marker it rests on is the one in SRC whose block names TGT's file
        # and the key as a word (case folded, as GATE 4b folds it). Without this the finding named two
        # files and quoted nothing six characters long, and was spread over every marker in both
        # (23 rows, one real).
        near = []
        for (a, t, k) in SECREF.findall(l):
            a = resolve(a)
            if a is None: continue
            load(a)
            for r in by[a]:
                if r['kind'] not in ('marker', 'narration'): continue
                lo, hi = blk[a].get(r['line'], (r['line'], r['end']))
                bt = '\n'.join(src[a][lo-1:max(hi, r['end'])]).lower()
                if os.path.basename(t).lower() in bt and re.search(r'(?<!\w)%s(?!\w)' % re.escape(k.lower()), bt): near.append(r)
        if near:
            for r in near: tag(r, leg, sec, l)
            continue
        explained = False; resolvable = False
        for f in set(MDPATH.findall(l)):
            f = resolve(f)
            if f is None or not any(r['kind'] in ('marker', 'narration') for r in by[f]): continue
            resolvable = True
            if (sec, f) in linehit: explained = True; continue
            load(f)
            ms = [r for r in by[f] if r['kind'] in ('marker', 'narration')]
            qs = QUOTE.findall(l)
            near = []
            for r in ms:
                lo, hi = blk[f].get(r['line'], (r['line'], r['end']))
                t = '\n'.join(src[f][lo-1:max(hi, r['end'])])
                if any(q in t for q in qs): near.append(r)
            for r in (near or ms): tag(r, leg if near else leg + '(file)', sec, l); explained = True
        # a finding that names no inventoried file (a section summary, or a ledger line) is explained by
        # its section's own ties when the section has any; with none it stays UNATTRIBUTED (F06-002#5)
        if not explained and not resolvable: section_only.append((sec, l)); continue
        if not explained: deferred_untied.append((sec, l))
    # third pass (Q-936 (a)): a finding no line or file could tie, named by the one-file ablation.
    legs_changed = {sec.strip('= ').split(':')[0]: sec for sec in changed}
    seen_solo = set(); solo_secs = set()
    for r in rows:
        k = (r['file'], r['sha'])
        if k not in SOLO_ANCHORED or r['kind'] not in ('marker', 'narration'): continue
        seen_solo.add(k)
        leg, why = SOLO_ANCHORED[k]
        if leg not in legs_changed:
            print('SOLO_ANCHORED key: %s %s — %s did not change in this run (re-measure it)' % (k + (leg,)), file=sys.stderr); continue
        r.setdefault('legs', set()).add(leg + '(solo)'); r['solo'] = why; attributed[legs_changed[leg]] = 1
        solo_secs.add(legs_changed[leg])
    for k in sorted(set(SOLO_ANCHORED) - seen_solo):
        print('SOLO_ANCHORED key matches no marker line (re-read it): %s %s' % k, file=sys.stderr)
    # F06-002#4/#5: a FINDING no marker explains stays UNATTRIBUTED by itself, and is never handed to
    # the population table, whose reviewed (file, gate) verdicts describe count changes only. Before,
    # a section with one tagged line hid its other findings, and an untagged section became a
    # population pair that a historical "count moved; no-finding" review could clear.
    untied += [x for x in deferred_untied if x[0] not in solo_secs]
    # a finding that names no marker-bearing file is explained by its section's ties when the section
    # has any (judged after every pass, so line order does not matter); with none it stays UNATTRIBUTED
    untied += [x for x in section_only if x[0] not in attributed]
    unattr = sorted(s for s in changed if s not in attributed)
    untied_secs = {s for (s, _) in untied}
    pop |= {(s, '-') for s in unattr if s not in untied_secs and not any(p[0] == s for p in pop)}
    # Q-1296: SOLO_MEASURED (see the table). It runs last and writes legs only.
    seen_sm = {}   # key -> the lines of its marker rows (rows of one line are one match)
    for r in rows:
        k = (r['file'], r['sha'])
        if k not in SOLO_MEASURED or r['kind'] not in ('marker', 'narration'): continue
        seen_sm.setdefault(k, set()).add(r['line']); leg, why = SOLO_MEASURED[k]
        r.setdefault('legs', set()).add(leg + '(solo)'); r['solo'] = ';'.join(x for x in (r.get('solo'), why) if x)
    # Either finding below persists while its key has zero or multiple matching lines. The words in brackets in
    # the two messages are a first step, not what clears the finding: see WHAT THE KEY CHECKS at the table.
    for k in sorted(SOLO_MEASURED):
        nl = len(seen_sm.get(k, ()))
        if nl == 0:
            untied.append(('== %s ==' % SOLO_MEASURED[k][0], 'Q-1296 SOLO_MEASURED key matches no marker line (the line changed: measure it again): %s %s' % k))
        elif nl > 1:
            untied.append(('== %s ==' % SOLO_MEASURED[k][0], 'Q-1296 SOLO_MEASURED key matches marker rows on %d lines (which one was measured is not known: measure again): %s %s' % ((nl,) + k)))
    return rows, unattr, sorted(anyedit), sorted(pop), sorted(set(untied))

def pop_rows(pop):
    """(table lines, unattributed pairs, stale pop keys) for the population pairs of a run. A pair
    whose (file, 'pop:' + leg) key is in REVIEWED takes that verdict; any other pair stays `3?
    count-changed` and is UNATTRIBUTED, which keeps the verdict INCOMPLETE."""
    out, unattr, used = [], [], set()
    for (s, f) in pop:
        leg = s.strip('= ').split(':')[0]
        k = (f, 'pop:' + leg)
        if k in REVIEWED: cls, rev = REVIEWED[k]; used.add(k)
        else: cls, rev = '3?', 'count-changed'; unattr.append((s, f))
        out.append('\t'.join([f, '-', 'population', '-', cls, leg, rev, '-']))
    stale = sorted(k for k in REVIEWED if k[1].startswith('pop:') and k not in used)
    return out, unattr, stale

def emit(rows, measured):
    print('\t'.join(['file', 'line', 'kind', 'token', 'class', 'legs', 'review', 'line_sha']))
    used = set(); used3 = set()
    for r in sorted(rows, key=lambda r: (r['file'], r['line'], r['kind'], r['token'])):
        legs = ','.join(sorted(r.get('legs', ())))
        k = (r['file'], r['sha'])
        if r['kind'] == 'ledger-link': cls, rev = 'n/a', 'not-a-marker'
        elif r['kind'] == 'changelog': cls, rev = 'keep', 'revision-row'
        elif not measured: cls, rev = '-', 'not-measured'
        elif legs and STAYS3.get(k, ('',))[0] == legs: cls, rev = '3', STAYS3[k][1]; used3.add(k)
        elif legs and all(x in REANCHORED and x in r.get('red', ()) for x in r['legs']):
            cls, rev = '3', 'reanchored:' + '+'.join('%s=%s' % (x.replace(' ', '-'), REANCHORED[x]) for x in sorted(r['legs']))
        elif legs: cls, rev = '3', 'gate-anchored' + (';' + r['solo'] if r.get('solo') else '')
        elif k in REVIEWED: cls, rev = REVIEWED[k]; used.add(k)
        else: cls, rev = '1|2', 'unreviewed'
        if r['kind'] == 'marker' and not r['closed']: rev += ';span-unclosed'
        print('\t'.join([r['file'], str(r['line']), r['kind'], r['token'], cls, legs or '-', rev, r['sha']]))
    for k in sorted(k for k in set(REVIEWED) - used if not k[1].startswith('pop:')):
        # FV2-G3a (Codex gpt-6-astra F06-002#9): in an unmeasured enumeration `used` is empty by construction
        if measured: print('REVIEWED key matches no unanchored marker line (re-read it): %s %s' % k, file=sys.stderr)
    for k in sorted(set(STAYS3) - used3):
        if measured: print('STAYS3 key matches no class-3 row with those legs (re-read it): %s %s' % k, file=sys.stderr)

mode = sys.argv[1]
if mode == 'list':
    emit(inventory(), False)
elif mode == 'ablate':
    os.chdir(sys.argv[2]); print(ablate('.'))
elif mode == 'attribute':
    rows, unattr, anyedit, pop, untied = attribute(sys.argv[2], sys.argv[3])
    g27 = sum(1 for r in rows if any(x.startswith('GATE 27') for x in r.get('legs', ())))
    emit(rows, True)
    # a changed gate section no marker line could be tied to: the gate's POPULATION moved (a count
    # it prints fell or rose). It is a row of the table, class `3?`, so it cannot be overlooked.
    # a reviewed pair (REVIEWED key (file, 'pop:' + leg), Q-936 (a)) carries its verdict and is not
    # UNATTRIBUTED; a stale key is reported, never silently applied.
    lines, unattr_pop, stale = pop_rows(pop)
    for l in lines: print(l)
    for s in anyedit:
        print('\t'.join(['-', '-', 'any-edit', '-', 'n/a', s.strip('= ').split(':')[0], 'fires-on-any-edit', '-']))
    for k in stale: print('REVIEWED population key matches no population row (re-measure it): %s %s' % k, file=sys.stderr)
    for (s, f) in unattr_pop: print('UNATTRIBUTED\t%s\t%s' % (s, f), file=sys.stderr)
    for (s, l) in untied: print('UNATTRIBUTED\t%s\tfinding: %s' % (s, l.strip()[:160]), file=sys.stderr)
    print('G27=%d UNATTR=%d POP=%d MARKERS=%d' % (g27, len(unattr_pop) + len(untied), len(pop), sum(1 for r in rows if r['kind'] in ('marker', 'narration'))), file=sys.stderr)
elif mode == 'selftest':
    ok = True
    def chk(name, got, want):
        global ok
        print(('  [ok]   ' if got == want else '  [FAIL] ') + name + ' -> %r' % (got,) + ('' if got == want else ' want %r' % (want,)))
        ok = ok and got == want
    t = 'A claim. ⚠ **[CORRECTED 2026-09-01 — this read "x [n]" before.]** More.\n'
    s = list(spans(t))
    chk('marker span covers decoration and nested brackets', t[s[0][0]:s[0][1]], '⚠ **[CORRECTED 2026-09-01 — this read "x [n]" before.]**')
    t = 'See [CORRECTIONS.md](CORRECTIONS.md), [CORRECTIONS CX-25](x/CORRECTIONS.md), [RETRACTED_PHRASES.tsv](R.tsv).\n'
    chk('ledger/registry links are not markers', [x[2] for x in spans(t)], ['ledger-link'] * 3)
    t = '| v1.2 | 2026-09-01 | [CORRECTED x] |\n'
    chk('a revision row is changelog', [x[2] for x in spans(t)], ['changelog'])
    t = 'Para ⚠ **[WITHDRAWN 2026-08-24 — no close\n\nNext para.\n'
    s = list(spans(t))
    chk('an unclosed span stops at the paragraph', (t[s[0][0]:s[0][1]].count('Next'), s[0][4]), (0, False))
    # the parenthesised form (Q-935): seen, with its decoration, nested parentheses and a wrapped date
    t = 'x. ⚠ *(Corrected 2026-09-01, Q-1: this read "a (b)" before.)* y\n'
    s = list(spans(t))
    chk('parenthesised marker: kind, Title-case token, span with decoration and nesting',
        [(x[2], x[3], t[x[0]:x[1]]) for x in s], [('marker', 'Corrected', '⚠ *(Corrected 2026-09-01, Q-1: this read "a (b)" before.)*')])
    t = 'a *(corrected — an earlier line said z)* b (Superseded\n2026-08-03: wrapped) c (WITHDRAWN 2026-08-24, CX-26) d\n'
    chk('parenthesised marker: dash form, date after a line break, any case',
        [(x[2], x[3], x[4]) for x in spans(t)], [('marker', 'Corrected', True), ('marker', 'Superseded', True), ('marker', 'Withdrawn', True)])
    t = '**Result (corrected 2026-08-01):** text\n'
    chk('parenthesised marker inside bold: the bold is not swallowed', [t[x[0]:x[1]] for x in spans(t)], ['(corrected 2026-08-01)'])
    t = ('The value (corrected for drift) was used; the (correction 4) label; see §6 (retracted) and the\n'
         'caption (withdrawn) and (superseded by the exact count); a (corrected\n\n2026-09-01) across a blank line.\n')
    chk('precondition: the prose carries the word after an opening parenthesis', len(re.findall(r'\((?:corrected|correction|retracted|withdrawn|superseded)', t)), 6)
    chk('prose that merely contains "(corrected" etc. is not a marker', list(spans(t)), [])
    t = 'Bracket ⚠ **[CORRECTED 2026-09-01 — x]** and paren *(Corrected 2026-09-01: y)* on one line.\n'
    chk('both forms on one line are both seen', [(x[2], x[3]) for x in spans(t)], [('marker', 'CORRECTED'), ('marker', 'Corrected')])
    lines, ua, _ = pop_rows([('== GATE 2: CLI flags ==', 'documentation/VERIFY.md'), ('== GATE 999: none ==', '-')])
    chk('a reviewed population pair takes its verdict; an unreviewed one stays UNATTRIBUTED',
        ([l.split('\t')[4] for l in lines], ua), (['n/a', '3?'], [('== GATE 999: none ==', '-')]))
    t = 'one ⚠ **[CORRECTED 2026 — a\nb]** two\nthe text now reads y\n'
    import tempfile, atexit, shutil, signal
    # Q-1158 R2 (Codex Q1158 #9, #10): the cwd is read BEFORE the dir exists (a failed getcwd leaves nothing),
    # a failed chdir back (checkout renamed or gone) no longer skips the rmtree, and SIGTERM raises
    # SystemExit so the atexit callback runs (this --selftest exits before the shell's own trap is set).
    _cwd0 = os.getcwd()
    d = _q1158_private_tmp()   # Q-1158 R3 (Codex R2 #6, #7): made and registered with TERM blocked; was tempfile.mkdtemp()
    def _rm_selftest_dir():
        try:
            os.chdir(_cwd0)
        except OSError:
            try:
                os.chdir('/')
            except OSError:
                pass
        shutil.rmtree(d, True)
    atexit.register(_rm_selftest_dir)   # Q-1158 (L4): was never removed; R3: runs before the helper's own cleanup (LIFO)
    # (R2's `signal.signal(SIGTERM, ... sys.exit(...))` is gone: the helper's handler removes the dir and exits 143.)
    os.chdir(d)
    subprocess.run(['git', 'init', '-q'], check=True)
    t += 'three *(Corrected 2026-09-02: z)* four\n'
    open('A.md', 'w').write(t); open('HISTORY.md', 'w').write(t)
    subprocess.run(['git', 'add', '-f', 'A.md', 'HISTORY.md'], check=True)   # -f (Q-1316): a git too old for GIT_CONFIG_GLOBAL
    chk('inventory lines: marker on its token line, narration', [(r['line'], r['end'], r['kind']) for r in inventory()], [(1, 2, 'marker'), (3, 3, 'narration'), (4, 4, 'marker')])
    ablate('.')
    chk('ablation keeps every newline and deletes span + phrase', open('A.md').read(), 'one \n two\nthe text  y\nthree  four\n')
    chk('HISTORY.md is never ablated', open('HISTORY.md').read(), t)
    # Q-1296 (found by Codex gpt-6.3-astra; ruled by Fable claude-fable-5-2): SOLO_MEASURED. Each case is a small tree and
    # two gate logs written here (no gate is run). Wanted: {file: {(line, kind): (class, legs, review)}} and the number of
    # UNATTRIBUTED findings. A line citation is written `@N` here and becomes a colon and N when the case is built: the
    # citation gate reads this file, and a literal one would be a citation of a file that does not exist.
    SP, S7 = 'documentation/SOLVE_PY_CLI.md', dict(SOLO_MEASURED)
    chk('Q-1296 n7 the table as shipped: one measured row, retired from REVIEWED; its paragraph neighbour is retired too (Q-1329: class 3 by GATE 2), and the next reviewed key of the page is still a class 1',
        (sorted(S7), [v[0] for v in S7.values()], (SP, 'e7c1a21b83f7') in REVIEWED, (SP, '871c547dbacd') in REVIEWED, REVIEWED.get((SP, 'adef18abb0c4'), ('',))[0], sorted(set(S7) & set(REVIEWED))),
        ([(SP, 'e7c1a21b83f7')], ['CITATION LINE GATE'], False, False, '1', []))
    CG, G27 = '== CITATION LINE GATE ==', '== GATE 27: w =='
    KL, OL, WL, LL = 'keyed [CORRECTED k]', 'other [CORRECTED o]', 'fig 123 [WITHDRAWN k]', '[CORRECTIONS.md](CORRECTIONS.md) and [CORRECTED k]'
    NL, WP = 'keyed [CORRECTED k] and it now reads x', '  [weak-pin-unmatched] A.md -> solve.c #66e816717890'
    TOY = lambda line: {('A.md', lsha(line)): ('CITATION LINE GATE', 'solo:toy')}
    HIT3, FREE = ('3', 'CITATION LINE GATE(solo)', 'gate-anchored;solo:toy'), ('1|2', '-', 'unreviewed')
    cases = [
        ('n1 the keyed marker reads class 3 with the solo leg; another marker of the file and the same line in another file do not',
         {'A.md': KL + '\n\n' + OL + '\n', 'B.md': KL + '\n'}, TOY(KL), [CG, '  [cite] x=1'], [CG, '  [cite] x=2'],
         {'A.md': {(1, 'marker'): HIT3, (3, 'marker'): FREE}, 'B.md': {(1, 'marker'): FREE}}, 0),
        ('n2 the entry applies when the two logs are identical', {'A.md': KL + '\n'}, TOY(KL), [CG], [CG], {'A.md': {(1, 'marker'): HIT3}}, 0),
        ('n3 a key that matches no marker line is UNATTRIBUTED', {'A.md': OL + '\n'}, TOY(KL), [CG], [CG], {'A.md': {(1, 'marker'): FREE}}, 1),
        ('n4 legs only: a finding of the same section that names no file stays UNATTRIBUTED',
         {'A.md': KL + '\n'}, TOY(KL), [CG], [CG, '  [FAIL] a summary that names no file'], {'A.md': {(1, 'marker'): HIT3}}, 1),
        ('n5 a re-anchored leg beside the solo leg does not read reanchored',
         {'A.md': WL + '\n'}, TOY(WL), [G27, CG], [G27, '  [FAIL] A.md@1 a withdrawn figure', CG],
         {'A.md': {(1, 'marker'): ('3', 'CITATION LINE GATE(solo),GATE 27', 'gate-anchored;solo:toy')}}, 0),
        ('n5b the same tree and logs with an empty table read reanchored',
         {'A.md': WL + '\n'}, {}, [G27, CG], [G27, '  [FAIL] A.md@1 a withdrawn figure', CG],
         {'A.md': {(1, 'marker'): ('3', 'GATE 27', 'reanchored:GATE-27=ledger-anchor')}}, 0),
        ('n6 a ledger link on the keyed line is not tagged', {'A.md': LL + '\n'}, TOY(LL), [CG, '  [cite] x=1'], [CG, '  [cite] x=2'],
         {'A.md': {(1, 'ledger-link'): ('n/a', '-', 'not-a-marker'), (1, 'marker'): HIT3}}, 0),
        # R4 (Codex gpt-6.3-astra, round 3 of Q-1296). An eighth value is the wanted population pairs of attribute().
        ('n9 a population pair that names the keyed file survives the solo leg',
         {'A.md': KL + '\n'}, TOY(KL), [CG], [CG, WP], {'A.md': {(1, 'marker'): HIT3}}, 0, [(CG, 'A.md')]),
        ('n10 the same with a finding on a line no marker covers: it stays UNATTRIBUTED and the pair stands',
         {'A.md': KL + '\n\nplain text\n'}, TOY(KL), [CG], [CG, WP, '  [FAIL] A.md@3 a finding no marker covers'],
         {'A.md': {(1, 'marker'): HIT3}}, 1, [(CG, 'A.md')]),
        ('n11 the key is the whole path: the same line in a file of the same name elsewhere is not tagged',
         {'sub/A.md': KL + '\n', 'A.md': KL + '\n'}, {('sub/A.md', lsha(KL)): ('CITATION LINE GATE', 'solo:toy')}, [CG], [CG],
         {'sub/A.md': {(1, 'marker'): HIT3}, 'A.md': {(1, 'marker'): FREE}}, 0, []),
        ('n12 a key that matches marker rows on two lines is UNATTRIBUTED; both rows keep the leg',
         {'A.md': KL + '\n\n' + KL + '\n'}, TOY(KL), [CG], [CG], {'A.md': {(1, 'marker'): HIT3, (3, 'marker'): HIT3}}, 1),
        ('n13 a marker and a narration phrase on the one keyed line are one match',
         {'A.md': NL + '\n'}, TOY(NL), [CG], [CG], {'A.md': {(1, 'marker'): HIT3, (1, 'narration'): HIT3}}, 0),
        ('n15 a key matching three lines adds one finding and preserves the uncovered finding',
         {'A.md': KL + '\n\n' + KL + '\n\n' + KL + '\n\nplain text\n'}, TOY(KL),
         [CG], [CG, WP, '  [FAIL] A.md@7 a finding no marker covers'],
         {'A.md': {(1, 'marker'): HIT3, (3, 'marker'): HIT3, (5, 'marker'): HIT3}}, 2, [(CG, 'A.md')]),
    ]
    import contextlib, io
    at = lambda x: re.sub(r'@(?=[0-9])', ':', x)
    differ = []   # n8: the cases on which the table changed anything but the keyed rows' legs and the stale-key finding
    for i, (name, files, table, bl_, al_, want, want_untied, *want_pop) in enumerate(cases):
        cd = os.path.join(d, 'q1296_%d' % i); os.makedirs(cd); os.chdir(cd)
        subprocess.run(['git', 'init', '-q'], check=True)
        for fn, tx in files.items():
            if os.path.dirname(fn): os.makedirs(os.path.dirname(fn), exist_ok=True)
            open(fn, 'w', encoding='utf-8').write(tx)
        subprocess.run(['git', 'add', '-f', '--'] + sorted(files), check=True)
        open('base.log', 'w', encoding='utf-8').write('\n'.join(at(x) for x in bl_) + '\n')
        open('abl.log', 'w', encoding='utf-8').write('\n'.join(at(x) for x in al_) + '\n')
        SOLO_MEASURED.clear(); buf = io.StringIO()
        try:
            with contextlib.redirect_stderr(io.StringIO()), contextlib.redirect_stdout(buf):   # the stale-key notes name the real corpus, not this tree
                rows0, ua0, ae0, pop0, untied0 = attribute('base.log', 'abl.log')   # the same tree and logs, empty table
                SOLO_MEASURED.update(table)
                rows_, ua_, ae_, pop_, untied_ = attribute('base.log', 'abl.log'); emit(rows_, True)
        finally:
            SOLO_MEASURED.clear(); SOLO_MEASURED.update(S7)
        sig = lambda r: (r['file'], r['line'], r['kind'], r['token'], sorted(r.get('legs', ())), sorted(r.get('red', ())), r.get('solo'))
        keyed = lambda r: (r['file'], r['sha']) in table and r['kind'] in ('marker', 'narration')
        if ((ua0, ae0, pop0) != (ua_, ae_, pop_) or not set(untied0) <= set(untied_)
                or any(not x[1].startswith('Q-1296 SOLO_MEASURED key matches ') for x in set(untied_) - set(untied0))
                or [sig(r) for r in rows0 if not keyed(r)] != [sig(r) for r in rows_ if not keyed(r)]):
            differ.append(name.split()[0])
        got = {}
        for c in (l.split('\t') for l in buf.getvalue().split('\n')[1:] if l):
            got.setdefault(c[0], {})[(int(c[1]), c[2])] = (c[4], c[5], c[6])
        chk('Q-1296 ' + name, (got, len(untied_)) + ((pop_,) if want_pop else ()), (want, want_untied) + tuple(want_pop))
        os.chdir(d)
    chk('Q-1296 n8 the differential: against an empty table, the population pairs, any-edit rows, unattributed sections, other findings and every row that is not keyed are the same (cases that differ)', differ, [])
    PK = [(SP, 'pop:CITATION LINE GATE'), (SP, 'pop:GATE 2c')]; SK = [('documentation/SOLVE.md', k[1]) for k in PK]; BYL = 'class-3-by-' + 'line'
    chk('Q-1296 n14 the two population review cells of the page: class n/a, the by-line suffix gone, SOLO_MEASURED named; the SOLVE.md cells keep it',
        ([REVIEWED[k][0] for k in PK], [BYL in REVIEWED[k][1] for k in PK], ['SOLO_MEASURED' in REVIEWED[k][1] for k in PK], [BYL in REVIEWED[k][1] for k in SK]),
        (['n/a', 'n/a'], [False, False], [True, True], [True, True]))
    # Q-1295 and Q-1297 (found by OpenAI Codex gpt-6.3-astra, Q-1290 rounds 1 and 2 and its reviews of the two drafts;
    # ruled by Fable claude-fable-5-2). Each case is a small tree and two gate logs; the wanted value is (rows of the
    # tree as (file, line, end, closed, legs), number of findings left untied), or, where the inventory must stop,
    # (how it stopped, the start of its ERROR line). `@N` becomes a colon and N, as above. G9 is a gate no table names.
    G9 = '== GATE 999: none =='
    def q1295(name, files, cite, want, want_untied):
        global ok
        cd = os.path.join(d, 'q1295_%d' % len(os.listdir(d))); os.makedirs(cd); os.chdir(cd)
        subprocess.run(['git', 'init', '-q'], check=True)
        for fn, tx in files.items():
            if os.path.dirname(fn): os.makedirs(os.path.dirname(fn), exist_ok=True)
            with open(fn, 'wb') as fh: fh.write(tx if isinstance(tx, bytes) else tx.encode('utf-8'))
        subprocess.run(['git', 'add', '-f', '--'] + sorted(files), check=True)
        open('base.log', 'w', encoding='utf-8').write(G9 + '\n')
        open('abl.log', 'w', encoding='utf-8').write(G9 + '\n' + at('  [FAIL] ' + cite + ' a finding') + '\n')
        SOLO_MEASURED.clear(); got = None; err = io.StringIO()
        try:
            with contextlib.redirect_stderr(err), contextlib.redirect_stdout(io.StringIO()):
                rows_, _ua, _ae, _pop, untied_ = attribute('base.log', 'abl.log')
            got = (sorted((r['file'], r['line'], r['end'], r['closed'], sorted(r.get('legs', ()))) for r in rows_), len(untied_))
        except SystemExit as e:
            got = ('exit %s' % e.code, err.getvalue().strip().split(': this')[0].split(" ('")[0].split(' (b"')[0])
        except Exception as e:
            got = ('exception', type(e).__name__)
        finally:
            SOLO_MEASURED.clear(); SOLO_MEASURED.update(S7)
        chk(name, got, (want, want_untied)); os.chdir(d)
    TWO = 'text [CORRECTED a] and [CORRECTED b'; ONE = 'text [CORRECTED a] here\n'
    CRE, PCE = 'CORRECTION_MARKER_INVENTORY=ERROR carriage return in ', 'CORRECTION_MARKER_INVENTORY=ERROR a tracked markdown path holds a character outside [A-Za-z0-9_./-]'
    q1295('Q-1295 k1 the second marker of a line runs on to a table line: the row ends there and a finding on that line is tied',
          {'A.md': TWO + '\n| still inside the second marker] | y |\n\nplain\n'}, 'A.md@2', [('A.md', 1, 2, True, ['GATE 999'])], 0)
    THREE = TWO + '\n| still inside | y |\n| and here] | z |\n| a row after the marker | w |\n\nplain\n'
    q1295('Q-1295 k1b it runs on over three lines: a finding on the third is tied', {'A.md': THREE}, 'A.md@3', [('A.md', 1, 3, True, ['GATE 999'])], 0)
    q1295('Q-1295 k1c and a finding on the table line after its end is not', {'A.md': THREE}, 'A.md@4', [('A.md', 1, 3, True, [])], 1)
    q1295('Q-1295 k2 nested: the first marker runs on and the second is short: the row keeps the longer end',
          {'A.md': 'text [CORRECTED a [CORRECTED n] and on\n| still inside the first marker] | y |\n\nplain\n'}, 'A.md@2', [('A.md', 1, 2, True, ['GATE 999'])], 0)
    q1295('Q-1295 k3 both markers end on their line: a finding on the next table line stays untied',
          {'A.md': TWO + ']\n| a table line no marker covers | y |\n\nplain\n'}, 'A.md@2', [('A.md', 1, 1, True, [])], 1)
    q1295('Q-1295 k4 the second marker is unclosed: the row reads unclosed',
          {'A.md': TWO + '\n| never closed | y |\n\nplain\n'}, 'A.md@2', [('A.md', 1, 2, False, ['GATE 999'])], 0)
    q1295('Q-1295 k4b the FIRST marker is unclosed and a closed one is nested in it: the row still reads unclosed',
          {'A.md': 'text [CORRECTED open [CORRECTED inner] and more\n\nnext\n'}, 'A.md@1', [('A.md', 1, 1, False, ['GATE 999'])], 0)
    q1295('Q-1297 k5 a lone carriage return in an inventoried file is an ERROR that names the file and the line',
          {'A.md': 'one\rtwo\n\n' + ONE}, 'A.md@3', 'exit 2', CRE + 'A.md (line 1)')
    q1295('Q-1297 k6 CRLF is an ERROR too', {'A.md': 'one\r\ntext [CORRECTED a] here\r\n'}, 'A.md@2', 'exit 2', CRE + 'A.md (line 1)')
    q1295('Q-1297 k6b the line named is the LF line that holds the carriage return',
          {'A.md': 'one\ntwo\nthree\rfour\n\n' + ONE}, 'A.md@5', 'exit 2', CRE + 'A.md (line 3)')
    q1295('Q-1297 k6c a carriage return in a file with no marker stops the inventory too',
          {'A.md': ONE, 'B.md': 'plain\rtext\n'}, 'A.md@1', 'exit 2', CRE + 'B.md (line 1)')
    q1295('Q-1297 k7 the same text with LF only is read, and the marker is on the line the gates count',
          {'A.md': 'one\ntwo\n\n' + ONE}, 'A.md@4', [('A.md', 4, 4, True, ['GATE 999'])], 0)
    q1295('Q-1297 k8 a gate line that writes ./A.md names A.md', {'A.md': ONE}, './A.md@1', [('A.md', 1, 1, True, ['GATE 999'])], 0)
    q1295('Q-1297 k8b one leading ./ is dropped, as the citation gate drops one: ././A.md names nothing here',
          {'A.md': ONE}, '././A.md@1', [('A.md', 1, 1, True, [])], 1)
    XT = {'X.md': 'plain text\n', 'other/X.md': ONE}
    q1295('Q-1297 k8c ./X.md names the root X.md, which has no marker: the finding is not handed to other/X.md',
          XT, './X.md@1', [('other/X.md', 1, 1, True, [])], 1)
    q1295('Q-1297 k8d nor is a bare X.md', XT, 'X.md@1', [('other/X.md', 1, 1, True, [])], 1)
    q1295('Q-1297 k8e the whole path other/X.md names that file, and a path in a directory is read', XT, 'other/X.md@1', [('other/X.md', 1, 1, True, ['GATE 999'])], 0)
    q1295('Q-1297 k8f a bare name that only one tracked file bears names it', {'sub/A.md': ONE}, 'A.md@1', [('sub/A.md', 1, 1, True, ['GATE 999'])], 0)
    q1295('Q-1297 k9 a tracked markdown path with a space is an ERROR, not a finding handed to doc.md',
          {'my doc.md': ONE, 'doc.md': 'other [CORRECTED o] text\n'}, 'my doc.md@1', 'exit 2', PCE)
    q1295('Q-1297 k10 precondition of k9: without the odd path, doc.md alone is read and a finding on it is tied',
          {'doc.md': 'other [CORRECTED o] text\n'}, 'doc.md@1', [('doc.md', 1, 1, True, ['GATE 999'])], 0)
    q1295('Q-1297 k10b a root file named .md, which no pattern can read back, is an ERROR', {'.md': ONE, 'A.md': ONE}, 'A.md@1', 'exit 2', PCE)
    cd = os.path.join(d, 'q1295_%d' % len(os.listdir(d))); os.makedirs(cd); os.chdir(cd); subprocess.run(['git', 'init', '-q'], check=True)
    with open(b'caf\xe9.md', 'wb') as fh: fh.write(ONE.encode())
    subprocess.run(['git', 'add', '-f', '--', b'caf\xe9.md'], check=True)
    try:
        with contextlib.redirect_stderr(io.StringIO()) as err: md_files(); got = 'returned'
    except SystemExit as e: got = ('exit %s' % e.code, err.getvalue().strip().split(" ('")[0])
    except Exception as e: got = ('exception', type(e).__name__)
    chk('Q-1297 k10c a path that is not UTF-8 is the same ERROR, not a traceback', got, ('exit 2', PCE)); os.chdir(d)
    # the two other readers, each alone on a tree with a lone carriage return: the enumeration (--list) and the ablation
    def q1297_exit(name, fn):
        cd = os.path.join(d, 'q1295_%d' % len(os.listdir(d))); os.makedirs(cd); os.chdir(cd)
        subprocess.run(['git', 'init', '-q'], check=True)
        with open('A.md', 'w', encoding='utf-8', newline='') as fh: fh.write('one\rtwo\n\ntext [CORRECTED a] here\n')
        subprocess.run(['git', 'add', '-f', '--', 'A.md'], check=True)
        try:
            with contextlib.redirect_stderr(io.StringIO()): fn(); got = 'returned'
        except SystemExit as e: got = 'exit %s' % e.code
        chk(name, (got, open('A.md', 'rb').read()), ('exit 2', b'one\rtwo\n\ntext [CORRECTED a] here\n')); os.chdir(d)
    q1297_exit('Q-1297 k11 the enumeration alone stops on a carriage return', inventory)
    q1297_exit('Q-1297 k12 the ablation stops on a carriage return and leaves the file as it was', lambda: ablate('.'))
    with open(os.path.join(d, 'cr.log'), 'w', encoding='utf-8', newline='') as fh: fh.write(G9 + '\n  [FAIL] one output line with a carriage\rreturn inside\n')
    chk('Q-1297 k13 a carriage return inside a line of a gate log does not end the line', [l for (_, l) in sections(os.path.join(d, 'cr.log'))],
        [G9, '  [FAIL] one output line with a carriage\rreturn inside', ''])
    # Q-1329 (ruled by Fable claude-fable-5-2, lane FQ1329B7D): the doc-to-code leg's stale-row finding is tied by
    # token. Each case is a small tree and two GATE 2 logs. Wanted: (legs of each marker row by line, findings left
    # untied, population pairs). The finding's path is built here, so this file holds no line citation of the table.
    G2 = '== GATE 2: CLI flags live in code but undocumented =='
    OKL = '  [ok]   every flag the CLI docs name is declared by its program or has its row'
    def SR(doc, flag, n=7): return '  [FAIL] scripts/cli_doc_to_code_rows.tsv' + ':%d: %s no longer names %s; remove the row' % (n, doc, flag)
    ADV = ['         A documented flag its program does not declare is stale: remove it from the doc, or',
           '         NOTFLAG <reason>).']
    def q1329(name, files, new, want):
        global ok
        cd = os.path.join(d, 'q1295_%d' % len(os.listdir(d))); os.makedirs(cd); os.chdir(cd)
        subprocess.run(['git', 'init', '-q'], check=True)
        for fn, tx in files.items():
            if os.path.dirname(fn): os.makedirs(os.path.dirname(fn), exist_ok=True)
            with open(fn, 'wb') as fh: fh.write(tx.encode('utf-8'))
        subprocess.run(['git', 'add', '-f', '--'] + sorted(files), check=True)
        open('base.log', 'w', encoding='utf-8').write(G2 + '\n' + OKL + '\n')
        open('abl.log', 'w', encoding='utf-8').write(G2 + '\n' + '\n'.join(new) + '\n')
        SOLO_MEASURED.clear(); got = None
        try:
            with contextlib.redirect_stderr(io.StringIO()), contextlib.redirect_stdout(io.StringIO()):
                rows_, _ua, _ae, pop_, untied_ = attribute('base.log', 'abl.log')
            got = (sorted((r['file'], r['line'], sorted(r.get('legs', ()))) for r in rows_), len(untied_), sorted(pop_))
        except SystemExit as e: got = 'exit %s' % e.code
        except Exception as e: got = ('exception', type(e).__name__)
        finally: SOLO_MEASURED.clear(); SOLO_MEASURED.update(S7)
        chk(name, got, want); os.chdir(d)
    D3 = 'first [CORRECTED says nothing of flags] here\n\nsecond [CORRECTED run `prog --zz-flag` for it] here\n\nthird [CORRECTED names `--zz-flag-two` only] here\n'
    q1329('Q-1329 p1 the marker whose span names the flag takes the leg; the other markers of the file take none, and none reads (file)',
          {'A.md': D3}, [SR('A.md', '--zz-flag')], ([('A.md', 1, []), ('A.md', 3, ['GATE 2']), ('A.md', 5, [])], 0, []))
    q1329('Q-1329 p2 a longer flag that begins with the name is another token: only its own marker is tied',
          {'A.md': D3}, [SR('A.md', '--zz-flag-two')], ([('A.md', 1, []), ('A.md', 3, []), ('A.md', 5, ['GATE 2'])], 0, []))
    q1329('Q-1329 p3 a flag no span names: the finding stays untied and no marker of the file is tagged',
          {'A.md': D3}, [SR('A.md', '--zz-other')], ([('A.md', 1, []), ('A.md', 3, []), ('A.md', 5, [])], 1, []))
    q1329('Q-1329 p3b a flag named only in plain text beside a marker is not in its span: untied',
          {'A.md': 'plain `--zz-plain` text [CORRECTED no flag] here\n'}, [SR('A.md', '--zz-plain')], ([('A.md', 1, [])], 1, []))
    q1329('Q-1329 p4 two spans name the flag: both are tied',
          {'A.md': 'one [CORRECTED `--zz-flag`] a\n\ntwo [WITHDRAWN `--zz-flag` too] b\n\nthree [CORRECTED none] c\n'}, [SR('A.md', '--zz-flag')],
          ([('A.md', 1, ['GATE 2']), ('A.md', 3, ['GATE 2']), ('A.md', 5, [])], 0, []))
    q1329('Q-1329 p5 the flag on the second line of a span, and the doc in a directory',
          {'documentation/B.md': 'x [CORRECTED a long note\nthat ends with `--zz-flag`] y\n\nz [CORRECTED none] w\n'}, [SR('documentation/B.md', '--zz-flag')],
          ([('documentation/B.md', 1, ['GATE 2']), ('documentation/B.md', 4, [])], 0, []))
    q1329('Q-1329 p6 precondition of p1 and p3: a finding of another shape that names the file is still spread over it',
          {'A.md': D3}, ['  [FAIL] A.md no longer says something'], ([('A.md', 1, ['GATE 2(file)']), ('A.md', 3, ['GATE 2(file)']), ('A.md', 5, ['GATE 2(file)'])], 0, []))
    q1329('Q-1329 p6b a near miss of the shape (another table) is not this shape: spread as before',
          {'A.md': D3}, [SR('A.md', '--zz-flag').replace('cli_doc_to_code_rows', 'another_rows')], ([('A.md', 1, ['GATE 2(file)']), ('A.md', 3, ['GATE 2(file)']), ('A.md', 5, ['GATE 2(file)'])], 0, []))
    q1329('Q-1329 p7 the advice lines under the finding make the file-less population pair, and the finding is still tied',
          {'A.md': D3}, [SR('A.md', '--zz-flag')] + ADV, ([('A.md', 1, []), ('A.md', 3, ['GATE 2']), ('A.md', 5, [])], 0, [(G2, '-')]))
    chk('Q-1329 p8 the file-less GATE 2 pair is reviewed, so it is not UNATTRIBUTED; the same pair of an unnamed gate is',
        [pop_rows([(G2, '-')])[1], pop_rows([('== GATE 999: none ==', '-')])[1]], [[], [('== GATE 999: none ==', '-')]])
    chk('Q-1329 p9 the four keys are retired from REVIEWED',
        [k for k in [('documentation/SOLVE_C_CLI.md', '46a97e015195'), ('documentation/SOLVE_PY_CLI.md', '871c547dbacd'),
                     ('documentation/VERIFY.md', '4b56db87bbf7'), ('documentation/VERIFY.md', 'fa839526f832')] if k in REVIEWED], [])
    print('CORRECTION_MARKER_INVENTORY_SELFTEST=' + ('PASS' if ok else 'FAIL'))
    sys.exit(0 if ok else 1)   # F06-002#9: a failed known answer is a failed process, not just a word
PY
}

# snapshot DIR (Q-936 follow-up, batch 46, CX-341 item 4): DIR becomes this working tree (tracked +
# untracked-but-not-ignored) COMMITTED on top of HEAD, in a git dir of its own that carries this
# repository's refs and reads its objects by alternates. The copies used to take this checkout's .git
# as it was, so their HEAD was the PARENT of the change being measured, and every leg that reads
# `git diff HEAD` saw that change. The citation gate's shift leg (leg A) only reads a citing line
# that is byte-identical to HEAD, so a NEW citation into a marker line was invisible while the change
# was staged and printed `[inhunk]` against the ablated copy once it was committed: batch 46's staged
# regeneration and the regeneration on top of batch 46 committed disagreed on three rows. Committed
# in the copy, `git diff HEAD` is empty in the base copy, as it is after the real commit, and is the
# ablation alone in the ablated one. It also keeps the gates in the copies from touching this
# checkout's index (a linked worktree's .git is only a pointer to it). The commit stays in DIR.
# Q-998 (batch 51): the copy is staged from the SAME list it was copied from, `git add -f` of exactly
# those paths, never `git add -A`. The copy's index starts empty, so `add -A` re-applied .gitignore to
# every path and silently left out a file that is tracked here but matches an ignore rule: the
# measured "committed state" lost that file with rc 0 and a clean status. The list check after the
# commit makes any difference between the list and the committed tree an error, not a quiet drop.
snapshot() {
  local d="$1" head objs l
  head=$(git rev-parse --verify -q HEAD) && objs=$(cd "$(git rev-parse --git-common-dir)/objects" && pwd) || return 1
  mkdir -p "$d" && git -C "$d" init -q && echo "$objs" > "$d/.git/objects/info/alternates" || return 1
  l="$d/.git/cmi_snapshot_paths.z"
  git ls-files -z --cached --others --exclude-standard | LC_ALL=C sort -zu > "$l" || return 1
  xargs -0 cp --parents -a -t "$d" < "$l" || return 1
  git for-each-ref --format='create %(refname) %(objectname)' | git -C "$d" update-ref --stdin || return 1
  git -C "$d" update-ref --no-deref HEAD "$head" || return 1
  git --literal-pathspecs -C "$d" add -f --pathspec-from-file="$l" --pathspec-file-nul || return 1  # Q-998 stage
  git -C "$d" -c user.name=correction_marker_inventory -c user.email=cmi@invalid -c commit.gpgsign=false \
    commit -q --no-verify --allow-empty -m 'correction_marker_inventory.sh: the tree as measured' || return 1
  git -C "$d" ls-files -z | cmp -s - "$l" || { echo "snapshot: the committed tree is not the listed set" >&2; return 1; }  # Q-998 check
  [ -z "$(git -C "$d" status --porcelain)" ] && [ "$(git -C "$d" rev-parse HEAD~1)" = "$head" ]
}

case "$MODE" in
  --selftest) # (Q-1314, Q-1316) the self-test's trees are its own: no repository selector of the caller (with GIT_DIR
              # set, `git init` made a repository THERE) and none of the caller's git configuration (ignore rules that
              # hold *.md made `git add` fail, and the self-test ended in a traceback).
              unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES \
                    GIT_NAMESPACE GIT_PREFIX GIT_CEILING_DIRECTORIES GIT_CONFIG GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT GIT_TEMPLATE_DIR
              export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_ATTR_NOSYSTEM=1 \
                     XDG_CONFIG_HOME=/nonexistent/correction-marker-inventory-selftest
              core selftest; exit $? ;;
  --snapshot) [ -n "${2:-}" ] && [ ! -e "$2" ] || { echo "usage: $0 --snapshot NEWDIR" >&2; exit 2; }
              snapshot "$2"; exit $? ;;
  --list)     core list; exit $? ;;
  --ablate)   # (Q-1329) blank the marker spans of a copy, as the full run does. Only a directory that --snapshot made
              # is accepted, so this checkout itself can never be the one that is blanked.
              [ -n "${2:-}" ] && [ -f "$2/.git/cmi_snapshot_paths.z" ] || { echo "usage: $0 --ablate SNAPSHOTDIR (made by --snapshot)" >&2; exit 2; }
              core ablate "$2"; exit $? ;;
  --attribute) core attribute "$2" "$3"; exit $? ;;   # re-attribute two kept gate logs (CMI_KEEP_LOGS)
  write|--stdout) ;;
  *) echo "usage: $0 [--stdout|--list|--selftest|--snapshot NEWDIR|--ablate SNAPDIR|--attribute BASE.log ABL.log]" >&2; exit 2 ;;
esac

W=$(mktemp -d) || { echo "CORRECTION_MARKER_INVENTORY=ERROR mktemp" >&2; exit 2; }
trap 'rm -rf "$W"' EXIT
# Two identical copies of the working tree AS IT WILL BE COMMITTED, so the only difference between
# the two runs is the ablation. See snapshot() above for why the tree is committed in the copy.
snapshot "$W/base" || { echo "CORRECTION_MARKER_INVENTORY=ERROR copy-failed base" >&2; exit 2; }
cp -a "$W/base" "$W/abl" || { echo "CORRECTION_MARKER_INVENTORY=ERROR copy-failed abl" >&2; exit 2; }
N=$(core ablate "$W/abl") || { echo "CORRECTION_MARKER_INVENTORY=ERROR ablate-failed" >&2; exit 2; }
[ "${N:-0}" -gt 0 ] || { echo "CORRECTION_MARKER_INVENTORY=ERROR no-markers-ablated" >&2; exit 2; }
# F06-002#2 / F05-011#21: each child's exit status is collected (a bare `wait` returns 0 whatever the
# children did), each gate must exit with a verdict status (findings or none -- never a crash, a timeout
# or a kill), and each log must END in its gate's own verdict: a run cut short after its early
# sections satisfied every completion predicate before.
# SPEEDGEN (2026-12-24): the same four gate runs, at the same time. In each copy the doc gates and the
# citation gate now run side by side (each to its own file, stdout and stderr together as before), and
# the log is put together afterwards in the old order: the doc-gate output, the `== CITATION LINE GATE ==`
# line, the citation-gate output. Unless DOC_GATES_JOBS is already set, each copy's doc gates run with
# DOC_GATES_JOBS = half the online CPUs (scripts/doc_gates.sh: the gates of `all` run that many at a time
# and are printed in their order); DOC_GATES_JOBS=0 runs them one at a time as before. The two logs, and
# so the TSV and the verdict, were compared byte for byte with the old form on 20 trees; the measured
# times and how they were measured are in documentation/CORRECTIONS.md, CX-37Q-A.
if [ -z "${DOC_GATES_JOBS+x}" ]; then _cmi_j=$(( $(nproc 2>/dev/null || echo 2) / 2 )); [ "$_cmi_j" -ge 2 ] && export DOC_GATES_JOBS=$_cmi_j; fi
pids=()
for c in base abl; do
  ( cd "$W/$c" || exit 2
    { bash scripts/doc_gates.sh; echo $? > "$W/$c.rc_doc"; } > "$W/$c.dg" 2>&1 & _dgp=$!
    { bash scripts/citation_line_gate.sh --all-files --all-targets; echo $? > "$W/$c.rc_cite"; } > "$W/$c.cite" 2>&1
    wait "$_dgp"
    { cat "$W/$c.dg" && echo '== CITATION LINE GATE ==' && cat "$W/$c.cite"; } > "$W/$c.log" ) &
  pids+=($!)
done
for i in 0 1; do
  wait "${pids[$i]}"; wrc=$?
  [ "$wrc" -eq 0 ] || { echo "CORRECTION_MARKER_INVENTORY=ERROR gate-run-failed child rc=$wrc" >&2; exit 2; }
done
for c in base abl; do
  grep -q '^== GATE 1:' "$W/$c.log" || { echo "CORRECTION_MARKER_INVENTORY=ERROR gate-run-empty $c" >&2; exit 2; }
  # A verdict, clean or not: doc_gates.sh exits 0 or 1; the citation gate 0 (PASS) or 40 (FAIL), 41 is its ERROR.
  r=$(cat "$W/$c.rc_doc" 2>/dev/null)
  case "$r" in 0|1) ;; *) echo "CORRECTION_MARKER_INVENTORY=ERROR gate-run-failed $c doc_gates rc=${r:-none}" >&2; exit 2 ;; esac
  r=$(cat "$W/$c.rc_cite" 2>/dev/null)
  case "$r" in 0|40) ;; *) echo "CORRECTION_MARKER_INVENTORY=ERROR gate-run-failed $c citation_line_gate rc=${r:-none}" >&2; exit 2 ;; esac
  grep -qE '^DOC GATES: (PASS|FINDINGS)' "$W/$c.log" \
    || { echo "CORRECTION_MARKER_INVENTORY=ERROR gate-run-unfinished $c doc_gates printed no final verdict" >&2; exit 2; }
  [ "$(sed -n '/^== CITATION LINE GATE ==$/,$p' "$W/$c.log" | grep -cE '^CITATION_LINE_GATE=(PASS|FAIL)$')" = 1 ] \
    || { echo "CORRECTION_MARKER_INVENTORY=ERROR gate-run-unfinished $c the citation gate printed no single final verdict" >&2; exit 2; }
done
core attribute "$W/base.log" "$W/abl.log" > "$W/out.tsv" 2> "$W/err" || { cat "$W/err" >&2; echo "CORRECTION_MARKER_INVENTORY=ERROR attribute-failed" >&2; exit 2; }
cat "$W/err" >&2
[ -n "${CMI_KEEP_LOGS:-}" ] && cp "$W/base.log" "$W/abl.log" "$CMI_KEEP_LOGS/"   # debugging aid: keep both gate logs
G27=$(sed -n 's/^G27=\([0-9]*\) .*/\1/p' "$W/err")
if [ "${G27:-0}" -eq 0 ]; then
  echo "CORRECTION_MARKER_INVENTORY=ERROR positive-control: no GATE 27 attribution, the ablation saw nothing" >&2; exit 2
fi
if [ "$MODE" = --stdout ]; then
  cat "$W/out.tsv" || { echo "CORRECTION_MARKER_INVENTORY=ERROR write-failed" >&2; exit 2; }
else
  # F06-002#8: the publication copy is checked; a failed cp used to print the old file's row count
  # and COMPLETE over stale bytes.
  cp "$W/out.tsv" "$OUT" && cmp -s "$W/out.tsv" "$OUT" \
    || { echo "CORRECTION_MARKER_INVENTORY=ERROR write-failed $OUT" >&2; exit 2; }
  echo "-> $OUT ($(($(wc -l < "$OUT") - 1)) rows)" >&2
fi
if grep -q '^UNATTRIBUTED' "$W/err"; then
  echo "CORRECTION_MARKER_INVENTORY=INCOMPLETE" >&2
else
  echo "CORRECTION_MARKER_INVENTORY=COMPLETE" >&2
fi
