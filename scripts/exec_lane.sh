#!/usr/bin/env bash
# exec_lane.sh — the EXECUTION LANE: run the repo's documented commands, verbatim, on a
# default environment, and report what actually happens.
#
# WHY THIS EXISTS (2026-08-21)
#   Every defect the cold review found — the estimator SIGSEGV under the default 8 MB stack,
#   the verify.c build line that did not link (-lm missing), the stale test count, the
#   prefix-depth trilemma — existed because documentation was checked and EXECUTION never
#   was. No review pass and no repo gate had ever executed a published reproduction command.
#   Four named blind spots (roae-private/PRECODEX_GAP_ANALYSIS_2026_08_21.md §2):
#     (a) no execution lane at all — a text sweep cannot see a 7.23 MB stack frame (≈7.24 MiB as re-measured 2026-09-25, Q-826);
#     (b) doc-vs-code auditing covered flags and env vars, never BUILD/LINK lines or arity;
#     (c) the counted-number sweep was LIST-driven, so anything off the list was invisible;
#     (d) report-only gate legs were never invoked.
#   This lane closes (a) and (b) directly and is built class-driven, not list-driven, so it
#   does not reintroduce (c): commands are EXTRACTED from the docs by shape (fenced blocks,
#   `Reproduce:` directives, inline backticked commands), never from a curated list.
#
# WHAT IT DOES
#   1. EXTRACT every command-shaped line from every tracked *.md file (three generative
#      sources: fenced code blocks, `Reproduce:` paragraphs, inline backtick spans). A fenced
#      line continues on the next one after `\`, `|`, `||` or `&&`, and a quoted program that
#      spans lines (`python3 -c "` ... `"`) is one command with its newlines kept; `[optional]`
#      synopsis groups and `# comments` are stripped OUTSIDE quotes only (all 2026-09-02 —
#      before that, 13 of the lane's 21 gating FAILs were commands the extractor had cut).
#   2. EXECUTE the executable ones verbatim in a scratch copy of the tree, serially, under
#      a DEFAULT environment — soft stack limit 8 MB (the Linux default), no special flags —
#      each under a wall-clock budget. Build lines (cc/gcc/clang) run first, with their own
#      larger budget, so the binaries the run-commands need exist exactly as the docs build
#      them.
#   3. REPORT three outcome classes, never two (the verify_all.sh lesson: a host without
#      drat-trim once produced 22 indistinguishable "FAIL cert" lines):
#        PASS       — exit 0; or a documented-requirement refusal (the command declined
#                     loudly, naming a prerequisite the source doc also states earlier —
#                     e.g. the estimator's stack preflight where the doc requires
#                     `ulimit -s unlimited`).
#        FAIL       — crash (SIGSEGV), link/compile error, or unexplained nonzero exit.
#                     A refusal whose prerequisite the doc does NOT state is also FAIL:
#                     an undocumented environment requirement is a doc defect.
#        SKIPPED-*  — not a verdict, and every skip is PRINTED with its reason:
#                     MISSING-TOOL (tool not on this host; for a python MODULE the skip is
#                     granted ONLY when the source doc names the module — an import error
#                     for a module the doc never mentions is FAIL, the same doctrine the
#                     `ulimit` refusal already followed), MISSING-INPUT (the command names
#                     a file the tree does not ship — for a BUILD line this is FAIL: a
#                     compile recipe naming a source or header the tree lacks is the
#                     defect this lane exists to find), DIFF-UNSTATED (`diff`/`cmp` exited
#                     1 = the inputs differ and the source doc says nothing about the
#                     expected outcome; when the doc says "identical"/"no output" that is
#                     FAIL, when it says the inputs differ that is PASS), BUDGET (ran past the
#                     cheap budget and was killed — expensive, not failed), RESOURCE
#                     (SIGKILL/SIGABRT with allocator messages — the host, not the claim),
#                     PLACEHOLDER (<metavars>, unset $VARS, ..., heredocs — not runnable
#                     verbatim; quoting is honoured: inside single quotes only a word-like
#                     `<name>` is a metavariable (D1107)), OPS (cloud/network/privileged/destructive —
#                     never run), FRAGMENT (an inline prose mention that is not a complete
#                     command — listed individually, never silent, and split into
#                     "justified" (the corpus publishes a complete form of the same command)
#                     and UNJUSTIFIED (it does not — the only invocation a reader has is the
#                     one that did not run)).
#   3b. MEASURED-FIGURE LEG (prose batch P31 / Codex V2-F11 #2, #4; built 2026-09-02). Every
#      TR opens with "Every MEASURED result carries a reproduction command". This leg holds the
#      TRs to it mechanically: each line of reports/TR*.md carrying the marker MEASURED (the
#      header promise and changelog rows excluded) must sit within a window (2 lines above,
#      15 below) of a command the extractor classes RUN or BUILD — i.e. a complete invocation
#      with no ellipsis and no metavariable. An UNRESOLVED site is a gating FAIL. The leg
#      ERRORS (never passes) when it can scan no TR or finds the promise in none of them:
#      an absent population is not a clean one. Evidence bundles under reports/evidence/ are
#      outside the leg (their figures resolve through the bundle's `Reproduce:` directive,
#      not a per-figure window) and are COUNTED, not silently dropped. Runs in --list too.
#   3c. CHAIN-CARRY (Q-435, 2026-10-01; design settled 2026-09-07). The inventory is keyed by command
#      TEXT, so a fenced block's order is lost and a consumer that needs an earlier step's output ran
#      alone (and was graded SKIP-MISSING-INPUT, or worse, read a stale copy). The extractor now also
#      keeps an ORDERED per-block list, and a block with a real dependency (a later step names a path
#      an earlier step names, the path being absent from the tree, under /tmp, or in the earlier
#      step's OUTPUT position) runs once more as ONE cwd chain, its `cd` lines carried. A consumer
#      whose producer did not PASS is CHAINBREAK-AFTER-<n> (a skip, never a PASS); one whose producer
#      PASSED without writing the path is CHAINBREAK-AFTER-<n> as a gating FAIL. Reference blocks
#      (first fence under SYNOPSIS/USAGE/OPTIONS, or >= 1/3 SKIP-PLACEHOLDER) are denied the chain.
#      Every /tmp/ path a command names is redirected into the workspace (both phases), so a stale
#      file left by an earlier run can no longer satisfy a consumer. Tokens: EXEC_LANE_CHAINS,
#      EXEC_LANE_CHAIN_{PASS,FAIL,SKIP}, EXEC_LANE_CHAINBREAK. The chain phase can add a FAIL and can
#      never remove one; FAIL-UNBOUNDED rows are never executed in either phase.
#   4. VERDICT: EXEC_LANE=PASS only if no gating FAIL. Machine-checkable tokens
#      (grep -qx): EXEC_LANE=PASS|FAIL|ERROR|INTERRUPTED, plus EXEC_LANE_{EXTRACTED,RUN,PASS,FAIL,SKIP}=N,
#      plus EXEC_LANE_ERROR=<cause> alongside ERROR or INTERRUPTED. 🔴 2026-09-08: the four
#      ERROR forms carried their cause on the verdict line AND went to stderr, so a consumer
#      reading stdout with `grep -qx` could not see them at all. Verdict tokens now go to
#      STDOUT, whole-line; the cause is its own token and the prose stays on its own lines.
#      EXEC_LANE_{FRAGMENT,FRAGMENT_UNJUSTIFIED}=N,
#      EXEC_LANE_{UNDOC_DEP,DIFF_UNSTATED,BUILD_MISSING_SOURCE}=N (the three exemptions
#      closed 2026-09-02 — each printed so its blast radius is a number, not a guess),
#      EXEC_LANE_MEASURED_{TRS,PROMISES,SITES,UNRESOLVED,EXCLUDED}=N,
#      and EXEC_LANE_SCOPE=FULL|PARTIAL|LIST-ONLY.
#
# GATING SCOPE (a class rule, not a per-command list): a FAIL gates the verdict only when
#   its source document instructs a present-day reader — README.md, documentation/,
#   reports/, lean/, viz/, example/. Files that narrate past runs (documentation/HISTORY.md,
#   documentation/PERFORMANCE_HISTORY.md, runs/, enumeration/) and the operator doc
#   (CLAUDE.md) are executed and reported but marked FAIL-NONGATING: a command that ran in
#   April is not a present-tense claim that it runs today.
#
# KNOWN LIMITS, stated so a green run is not over-read:
#   - The lane checks that commands EXECUTE, not that their output matches published
#     figures ("must print sha 403f..." comments are not asserted — future work).
#   - SKIPPED-BUDGET commands are NOT covered; the skip list is printed precisely so a
#     silent cap cannot read as coverage. Long-running repo gates (verify_all.sh, tests.py,
#     full roae.py) budget-skip here because they are already executed elsewhere.
#   - The OPS deny-list means cloud/deployment recipes are never exercised here.
#   - SKIP-FRAGMENT is a skip, not a verdict: by default a published command that exits with a
#     usage error still does not gate. EXEC_LANE_FRAGMENT_UNJUSTIFIED is the number to watch,
#     and EXEC_LANE_STRICT_FRAGMENT=1 is how to make it bite.
#   - A command a source line QUOTES AS FAILING (the verb right after the closing backtick:
#     "fails", "does not link", ...) is held to failing — PASS if rc != 0, FAIL if it exits 0 (a
#     stale correction note). Counting cannot tell a defect from its own withdrawal quote; the
#     verb can (2026-09-02, SOLVE_C_CLI.md:3612).
#   - A failed BUILD line's `-o` target is restored from the previous successful build: ld
#     unlinks its output on a failed link, and on 2026-09-02 one quoted-as-failing build line
#     took `solve` with it, so 167 RUN commands reported SKIP-MISSING-INPUT and no `./solve`
#     command ran at all. A skip that large hid in the census; it no longer can.
#   - The grep-family / diff-family exit-1 rules look at the LAST stage of a pipeline, since
#     that is whose status a pipeline returns (`env | grep -c ...` exiting 1 is grep's no-match).
#
# USAGE
#   scripts/exec_lane.sh                 # full lane on this tree
#   scripts/exec_lane.sh --list          # extraction inventory only, nothing executed
#   scripts/exec_lane.sh --only REGEX    # run only commands matching REGEX (builds always
#                                        # run) — a DEV/DEMO filter; verdict marked PARTIAL
#   scripts/exec_lane.sh --tree DIR      # run against another checkout (e.g. a scratch
#                                        # copy with a defect re-introduced, to prove the
#                                        # lane catches it)
#   EXEC_LANE_BUDGET=30                  # per-command budget, seconds (default 30)
#   EXEC_LANE_BUILD_BUDGET=300           # per-build budget, seconds (default 300)
#   EXEC_LANE_KEEP=1                     # keep the scratch workspace for inspection
#   EXEC_LANE_STRICT_FRAGMENT=1          # promote UNJUSTIFIED fragments from a gating document
#                                        # to FAIL. OFF by default and the reason is measured,
#                                        # not assumed: 204 inline-origin RUN commands in the
#                                        # tracked corpus publish no longer runnable form, and at
#                                        # least one (`gcc -Wconversion -Wsign-conversion`,
#                                        # reports/TR11:366) is a genuine prose mention of two
#                                        # compiler flags that would become a false FAIL. The
#                                        # count is published either way; turning this on is the
#                                        # operator's call and costs a full lane run.
#
# https://github.com/petersm3/roae — Developed with AI assistance (Claude, Anthropic)
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ONLY=""; MODE="run"
while [ $# -gt 0 ]; do
  case "$1" in
    --list) MODE="list"; shift ;;
    --only) ONLY="$2"; shift 2 ;;
    --tree) ROOT="$(cd "$2" && pwd)"; shift 2 ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done
BUDGET="${EXEC_LANE_BUDGET:-30}"
BUILD_BUDGET="${EXEC_LANE_BUILD_BUDGET:-300}"

# Codex (gpt-6-astra) F04-021#13 residual (FV2 D1114): the traps were installed only after the
# extraction below had already spawned its python children and written scratch files, so a signal
# during extraction left them behind and printed no INTERRUPTED report. The trap block (described
# at its old place, section 2) is now installed here, before anything is made.
MEAS_OUT=""; INV=""; CHAINS=""; HELP=""
WS=""; LOGDIR=""; CUR_PGID=""; LANE_SIG=""; PRE_BG=""; LAUNCHING=0
lane_kill_and_cleanup() {
  local rc=$?
  trap - EXIT; trap '' INT TERM HUP   # a second signal must not abort the cleanup half-done
  # A signal can land between `setsid ... &` and the line that records its PID; $! then differs
  # from the PID saved just before the launch, and it is that child.
  if [ -z "$CUR_PGID" ] && [ "$LAUNCHING" = 1 ] && [ -n "${!:-}" ] && [ "${!}" != "$PRE_BG" ]; then CUR_PGID=$!; fi
  if [ -n "$CUR_PGID" ]; then
    kill -TERM -- -"$CUR_PGID" 2>/dev/null
    local j=0; while [ $j -lt 20 ] && kill -0 -- -"$CUR_PGID" 2>/dev/null; do sleep 0.1; j=$((j+1)); done
    kill -KILL -- -"$CUR_PGID" 2>/dev/null; CUR_PGID=""
  fi
  if [ -n "$WS" ] && [ -d "$WS" ]; then
    if [ "${EXEC_LANE_KEEP:-0}" != "1" ]; then rm -rf "$WS"; elif [ -n "$LANE_SIG" ]; then echo "workspace kept: $WS"; fi
  fi
  rm -f "$INV" "$HELP" "$CHAINS" "$MEAS_OUT"
  if [ -n "$LANE_SIG" ]; then
    [ -n "$LOGDIR" ] && echo "logs kept: $LOGDIR"
    echo "EXEC_LANE_ERROR=interrupted-by-SIG$LANE_SIG"; echo "EXEC_LANE=INTERRUPTED"
    [ "$rc" -eq 0 ] && rc=1
  fi
  exit "$rc"
}
lane_on_signal() { LANE_SIG=$1; trap '' INT TERM HUP; exit "$2"; }
trap lane_kill_and_cleanup EXIT
trap 'lane_on_signal INT 130' INT; trap 'lane_on_signal TERM 143' TERM; trap 'lane_on_signal HUP 129' HUP

# ---------------------------------------------------------------- 1. EXTRACT
# Generative extraction: every tracked *.md, three source shapes, no curated command list.
INV="$(mktemp "${TMPDIR:-/tmp}/exec_lane_inv.XXXXXX")"
CHAINS="$(mktemp "${TMPDIR:-/tmp}/exec_lane_chains.XXXXXX")"   # Q-435: ordered per-block chains
# Shared normalisation helpers, loaded by BOTH python blocks below (the extractor and the
# MEASURED-figure leg) so the two can never disagree about what a command's key is.
HELP="$(mktemp "${TMPDIR:-/tmp}/exec_lane_help.XXXXXX")"
if [ -z "$INV" ] || [ -z "$CHAINS" ] || [ -z "$HELP" ]; then   # F04-021#1 sibling: mktemp checked
  echo "EXEC_LANE_ERROR=scratch-mktemp-failed"; echo "EXEC_LANE=ERROR"
  rm -f "$INV" "$CHAINS" "$HELP"; exit 2
fi
cat > "$HELP" <<'PYHELP'
import re, shlex
def qsplit(s):
    """[(text, quoted)] by shell quoting -- "..." and '...' spans, backslash escapes outside quotes
    and inside double quotes. An UNTERMINATED quote runs to the end and is reported quoted (the
    fail-closed direction: nothing after an open quote is judged as shell syntax)."""
    segs, buf, q, i, n = [], [], None, 0, len(s)
    def flush(quoted):
        if buf: segs.append((''.join(buf), quoted)); buf.clear()
    while i < n:
        ch = s[i]
        if q is None:
            if ch in '"\'': flush(False); q = ch; buf.append(ch)
            elif ch == '\\' and i+1 < n: buf.append(ch); buf.append(s[i+1]); i += 1
            else: buf.append(ch)
        else:
            buf.append(ch)
            if ch == '\\' and q == '"' and i+1 < n: buf.append(s[i+1]); i += 1
            elif ch == q: flush(True); q = None
        i += 1
    flush(q is not None)
    return segs
def strip_opt(c):
    """Remove [ optional ] synopsis groups whose BRACKETS sit outside quotes (the group may contain
    a quoted span: `[--dp-spec "3.0,3.1,3.2@0" | --dp-spec full31@0]` goes as a whole), so e.g.
    `solve --verify [f]` runs; a bracket INSIDE quotes is program text and stays
    (`int(sys.argv[1])`, `lambda k:[...]`). Whitespace collapses outside quotes only, so a quoted
    multi-line program keeps its newlines and indentation. (Quote-aware since 2026-09-02;
    measured pre-fix: CANONICAL_HASHES.md:517 ran as `int(sys.argv)`, CIRCULAR_KING_WEN.md:57 as
    `r=lambda k:;` -- two FAIL(rc=1) verdicts the lane itself manufactured.)"""
    out, stack, q, i, n = [], [], None, 0, len(c)
    while i < n:
        ch = c[i]
        if q is None:
            if ch in '"\'': q = ch; out.append(ch)
            elif ch == '\\' and i+1 < n: out.append(ch); out.append(c[i+1]); i += 1
            elif ch == '[': stack.append(len(out)); out.append(ch)
            elif ch == ']' and stack: del out[stack.pop():]
            else: out.append(ch)
        else:
            out.append(ch)
            if ch == '\\' and q == '"' and i+1 < n: out.append(c[i+1]); i += 1
            elif ch == q: q = None
        i += 1
    return ''.join(re.sub(r'[ \t\r]+', ' ', t) if not quoted else t
                   for t, quoted in qsplit(''.join(out))).strip()
def strip_comment(c):
    """Drop a `# note` that sits OUTSIDE quotes -- a whole-line comment, or a trailing one preceded
    by whitespace -- and everything after it. A `#` inside a quoted program is code, and a quote
    character inside a comment (`# the launcher's budget`) is prose, not an open quote: measured
    2026-09-02, that apostrophe made the fence walker swallow the six commands after it."""
    out = []
    for t, quoted in qsplit(c):
        if quoted: out.append(t); continue
        m = re.search(r'(^|\s)#(\s|$)', t)
        if m: out.append(t[:m.start()]); break
        out.append(t)
    return ''.join(out).strip()
def balanced(s):
    try: shlex.split(strip_comment(s)); return True
    except ValueError: return False
def norm_cmd(c):
    """The extractor's key normalisation, applied identically by the MEASURED leg."""
    c = c.strip()
    if c.startswith('$ '): c = c[2:]
    return strip_comment(strip_opt(c))
PYHELP
python3 - "$ROOT" "$HELP" "$CHAINS" > "$INV" <<'PYEOF'
import os, re, shlex, shutil, subprocess, sys
ROOT = sys.argv[1]
CHAINS_OUT = sys.argv[3]
exec(open(sys.argv[2], encoding='utf-8').read())
files = [f for f in subprocess.run(['git','-C',ROOT,'ls-files','*.md'],
         capture_output=True, text=True).stdout.split('\n') if f]
KNOWN = {'solve','verify','drat-trim','lean','kissat','elan','ulimit',   # project/toolchain names
         'lake','cake_lpr','cadical'}   # F04-021#15: the published toolchain commands (`lake build`, `cake_lpr`,
                                      # `cadical`) are inventoried even where they are absent, so a host
                                      # without them prints SKIP-MISSING-TOOL instead of dropping the row
                                                                # not necessarily on PATH
def tok0(c):
    m = re.match(r'^(?:[A-Za-z_][A-Za-z0-9_]*=\S+\s+)*([A-Za-z0-9_./+-]+)', c)
    return m.group(1) if m else None
def cmd_shaped(c, need_args):
    """Is the first token a program this corpus can be held to?

    THE ANCHOR IS $ROOT, NEVER THE PROCESS CWD (fixed 2026-09-08). The line below used to end
    `or shutil.which(t) is not None`, and shutil.which() is DOCUMENTED to abandon PATH when the
    token contains a slash: it tests the token as a path relative to the CURRENT WORKING
    DIRECTORY. So `scripts/doc_gates.sh` -- a repo-relative command the docs publish -- was
    command-shaped when the operator happened to be standing in the repo root and not command-
    shaped anywhere else, and EXEC_LANE_EXTRACTED silently became a function of an input nobody
    could see. MEASURED at 2026-09-08 on --list: 1137 from the repo root, 1119
    from /tmp; the 18-row delta is exactly the `scripts/doc_gates.sh`, `scripts/tr12_repro.sh`
    and `scripts/corrections_inventory.sh` commands, all three of which are tracked, executable
    files in the tree, so 1137 is the correct answer and 1119 was the lane failing to see 18
    real commands.

    The three token shapes are now decided deliberately and each is cwd-independent:
      absolute, `./`, `../`  -- unchanged; run_one already resolves these against the workspace.
      contains a `/`         -- a REPO-RELATIVE path. Resolved against ROOT (the tree under
                                test, so `--tree DIR` keeps working), and it must be a real
                                executable file there. A doc that names `scripts/nope.sh` is
                                not command-shaped, which is the answer we want and one the old
                                code could only give by accident of where it was launched.
                                (SUPERSEDED 2026-11-04, FV2 D1106: a missing .sh/.py under a real
                                directory IS command-shaped and is classed FAIL-MISSING-SCRIPT,
                                so it is reported rather than dropped; see missing_script().)
      no `/`                  -- a PATH lookup, which is what shutil.which() is for and is
                                cwd-independent for a bare name.
    Fixing it by cd-ing at startup was rejected: that hides the dependency instead of removing
    it, and would silently redefine every other relative path this file touches."""
    t = tok0(c)
    if not t: return False
    if need_args and len(c.split()) < 2: return False
    if t.startswith('/') and os.path.exists(t) and not os.access(t, os.X_OK): return False
    if t.startswith(('./','../','/')): return True
    if t in KNOWN: return True
    if '/' in t:
        p = os.path.join(ROOT, t)
        if missing_script(t): return True             # D1106: recognised, then classed FAIL-MISSING-SCRIPT
        return os.path.isfile(p) and os.access(p, os.X_OK)
    return shutil.which(t) is not None
def missing_script(t, docdir=None):
    """Codex F05-010#11 (FV2 D1106): a repository-relative invocation whose target is missing was not
    command-shaped and vanished from the inventory, so a document naming `scripts/no_such_gate.sh`
    produced no verdict at all. The SHAPE is judged apart from availability: a .sh/.py path under a
    directory the tree really has (scripts/..., reports/evidence/...) that names no file is a command
    the reader cannot run. (Measured on the corpus when this landed: no such fenced or argument-bearing
    published line; a `ROOT/...` metavariable path is not under a real directory and stays prose.)"""
    # Q-1159 (U6-4, Codex gpt-6-astra): a `./`-prefixed repository path (`./scripts/missing.sh`) is the same
    # path and is judged the same way; `docdir` (the document's directory) is where a relative name can also
    # resolve (pick_cwd runs it there), so a name found there is not missing.
    if t and t.startswith('./'): t = t[2:]
    if not t or t.startswith(('/', './', '../', '~')) or '/' not in t: return False
    if not re.match(r'^[A-Za-z0-9_][A-Za-z0-9_./-]*\.(sh|py)$', t): return False
    top = t.split('/', 1)[0]
    if docdir and os.path.exists(os.path.join(ROOT, docdir, t)): return False
    return os.path.isdir(os.path.join(ROOT, top)) and not os.path.exists(os.path.join(ROOT, t))
def missing_target(c, docdir=None):
    """Q-1159 (U6-4): the script a command runs -- its first word, or the first operand of an interpreter
    (`bash scripts/x.sh`, `python3 scripts/x.py`) -- is a missing repository script (missing_script).
    Round 2 (Codex delta #14): the words were split on whitespace, the interpreter had to be a bare name and
    its first operand could not be an option, so `bash "scripts/x.sh"`, `bash -e scripts/x.sh` and
    `/bin/bash scripts/x.sh` were RUN. The words are now shell words (quotes removed), the interpreter is
    judged by basename, and its options are skipped (with the argument of `-o`/`+o`, `-O`/`+O` for a shell,
    `-W`/`-X` for python); `-c` (shell) and `-c`/`-m` (python) mean there is no script operand."""
    t = tok0(c) or ''
    if missing_script(t, docdir): return True
    try:
        w = shlex.split(c)
    except ValueError:
        w = c.split()
    while w and re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*=.*', w[0], re.S):
        w = w[1:]
    if not w:
        return False
    b = os.path.basename(w[0])
    # Round 3 (Codex Q1159 R2 #17): an option word is read letter by letter, as the interpreter reads it. For a
    # shell, every `o`/`O` in a bundle takes the NEXT word (`bash -eo pipefail x.sh`), `c` means a program text;
    # for python, `c`/`m` end the options with a program or module, and `W`/`X` take the REST of the word
    # (`-Wonce`, `-Ximporttime`) or, if nothing follows them in it, the next word; so a letter inside an
    # option's attached value is not read as `-c`/`-m`. Long options that take a value consume the next word.
    if re.fullmatch(r'python(?:3(?:\.\d+)?)?', b):
        shell, longarg = False, ('--check-hash-based-pycs',)
    elif b in ('bash', 'sh', 'dash', 'zsh'):
        shell, longarg = True, ('--rcfile', '--init-file')
    else:
        return False
    i = 1
    while i < len(w) and len(w[i]) > 1 and (w[i][0] == '-' or (shell and w[i][0] == '+')):
        x = w[i]
        if x == '--':
            i += 1; break
        if x.startswith('--'):
            i += 2 if x in longarg else 1; continue
        extra = 0
        for j, ch in enumerate(x[1:], 1):
            if shell:
                if ch == 'c':
                    return False          # a program text, not a script
                if ch in 'oO':
                    extra += 1
            else:
                if ch in 'cm':
                    return False          # a program text or a module, not a script
                if ch in 'WX':
                    extra = 0 if j + 1 < len(x) else 1
                    break
        i += 1 + extra
    return i < len(w) and missing_script(w[i], docdir)
QSPAN = r'("[^"]*"|\'[^\']*\')'   # a quoted span (regex form, for the prose-shape tests below;
                                  # strip_opt/strip_comment/balanced/norm_cmd come from $HELP)
def dequote(c):
    c = re.sub(r'\$\([^)]*\)', '', c)
    c = re.sub(r'"[^"]*"', '', c)
    return re.sub(r"'[^']*'", '', c)
def fence_reject(c):
    d = dequote(c)
    if ' = ' in d or '<<' in d: return True          # pseudocode / heredoc -- judged OUTSIDE quotes,
                                                     # so a quoted program (`python3 -c "x = 1"`) is
                                                     # a command, not pseudocode (2026-09-02)
    if re.match(r'^[A-Za-z0-9_.]+\(', c): return True # function-call pseudocode
    if '(' in d: return True                          # prose parentheticals
    t = tok0(c); w = c.split()
    if t and not (t.startswith(('./','../','/')) or t in KNOWN):
        if len(w) >= 3 and not any(re.search(r'[-/.|>=$]', x) for x in w[1:]):
            return True                               # bare-word prose ("sleep 30 minutes")
    return False
def unsq(c):
    """c with every SINGLE-quoted span removed (outside double quotes, honouring backslash escapes
    outside quotes): what remains is the text the shell would parameter-expand."""
    out, i, n, dq = [], 0, len(c), False
    while i < n:
        ch = c[i]
        if ch == '\\' and i + 1 < n:
            out.append(c[i:i+2]); i += 2; continue
        if ch == '"': dq = not dq; out.append(ch); i += 1; continue
        if ch == "'" and not dq:
            j = c.find("'", i + 1)
            if j < 0: out.append(c[i:]); break        # unbalanced: keep it, fail closed
            out.append(' '); i = j + 1; continue
        out.append(ch); i += 1
    return ''.join(out)
def placeholder(c):
    unq0 = re.sub(QSPAN, ' Q ', c)                    # prose-shape tests judged OUTSIDE quotes too
    if re.search(r' == | = | % | — |[×→≠≥≤]', unq0): return True
    if re.search(r'<[A-Za-z](?:[A-Za-z0-9 _.|/:-]*[A-Za-z0-9])?>', c) or re.search(r'<[^>]*>', unsq(c)) or '...' in c or '…' in c: return True   # D1107 rule C (Fable 2026-12-10): a WORD-LIKE <metavar> anywhere (`<` then a letter, `>` after a letter or digit, only letters, digits, space and _ . | / : - between), or any <...> OUTSIDE single quotes; inside single quotes a non-word-like `<...>` is program text and may RUN; everywhere else it is SKIP
    if '<<' in unq0: return True                      # heredoc marker OUTSIDE quotes (`<< i` in a
                                                      # quoted Python program is a shift, measured
                                                      # DISTRIBUTIONAL_ANALYSIS.md:450)
    # A dangling operator is a synopsis alternation or a cut pipeline, not a command. Measured
    # 2026-09-02: SAT_CLI.md:22 `python3 sat.py --decode MODEL.txt [TARGET] ... | [--f1-pairs N]`
    # strips to `python3 sat.py --decode MODEL.txt |` and ran as a bash syntax error, FAIL(rc=2).
    if re.search(r'(\|\|?|&&)\s*$', c): return True
    # F04-021#9: `$p` inside SINGLE quotes (sed -n '4,$p') is a literal the shell never expands.
    for v in re.findall(r'\$\{?([A-Za-z_][A-Za-z0-9_]*)', unsq(c)):
        if v not in os.environ: return True           # unset $METAVAR -- lowercase too: measured
                                                      # 2026-09-02, `./solve --branch $p $o 0 2` is
                                                      # a loop body (LARGE_SCALE_CAMPAIGNS.md:737)
                                                      # and ran as FAIL(rc=1) 'Invalid pair index 0'
    # Codex v2 (adjudication row 27's named policy fix, batch P77): QUOTING WAS IGNORED, so a
    # LITERAL living inside a quoted argument was misread as a metavariable and the command was
    # exempted from execution. MEASURED pre-fix: `grep -n "REFUTED 2026-05-16" doc.md` and
    # `grep -n 'E1 F1U exact' solve.c` carry no metavariable at all -- whitespace-splitting cut
    # the quoted string into words and `REFUTED` / `E1` looked like metavariables. Same shape for
    # the alternation test: `--json|--csv` IS a synopsis alternation, but `grep -E "avx|sse"` is
    # an alternation inside a regex ARGUMENT and the command runs verbatim. Both tests now see
    # quoted spans neutralised, and the ALL-CAPS test walks whole shell WORDS, so a multi-word
    # quoted literal is one word and cannot match. A single-word quoted metavariable ("DIR") does
    # still match -- the exemption is narrowed, never widened.
    unq = re.sub(r'"[^"]*"|\'[^\']*\'', ' Q ', c)
    if re.search(r'\S\|\S', unq): return True         # a|b alternation OUTSIDE any quoted span
    try:
        words = shlex.split(c)
    except ValueError:                                # unbalanced quotes: fail CLOSED, keep the
        words = [w.strip('"\'') for w in            # old whitespace-split behaviour
                 re.sub(r'^(?:[A-Za-z_][A-Za-z0-9_]*=\S+\s+)*', '', c).split()]
    i = 0
    while i < len(words) and re.match(r'^[A-Za-z_][A-Za-z0-9_]*=\S*$', words[i]):
        i += 1                                        # leading VAR=val assignments, as before
    for w in words[i+1:]:
        if re.match(r'^[A-Z][A-Z0-9_.]*$', w): return True   # ALL-CAPS metavariable
        # `OLD.bin`, `MODEL.txt`, `OUT.cnf`: an all-caps STEM with a file extension is a metavariable
        # too -- unless the tree ships a file of that name (README.md, VERIFY.md are real files).
        # Measured 2026-09-02: `solve --verify-superset OLD.bin NEW.bin` ran and reported FAIL(rc=2).
        if re.match(r'^[A-Z][A-Z0-9_]*\.[a-z0-9]+$', w) and not os.path.exists(os.path.join(ROOT, w)) \
           and not any(os.path.exists(os.path.join(ROOT, d, w)) for d in ('documentation','reports','lean','viz','example')):
            return True
    return False
GIT_MUT = r'\bgit\s+(clone|push|commit|fetch|pull|reset|checkout|rebase|merge|tag|add|rm|mv|stash|init|remote)\b'
OPS = r'(?:^|[\s|&;])(sudo|ssh|scp|sftp|az|azcopy|apt-get|apt|dpkg|pip3?|mkfs(\.\w+)?|mount|umount|dd|reboot|shutdown|poweroff|blkid|curl|wget|nc|ncat|setsid|nohup|kill|pkill|killall|crontab|systemctl|systemd-run|service|rm|chmod|chown|chgrp|resize2fs|fdisk|parted|mkswap|swapon|swapoff|fsck(\.\w+)?|e2fsck|tune2fs|losetup|elan|rustup)\b'
DEVREF = r'(?:^|[\s="\'])/dev/(sd|nvme|xvd|loop)'   # block-device references are ops, full stop
# Q-649: a command that names the CALLER'S HOME is an op whatever its verb. A tool name in the OPS
# list requires a preceding ^/whitespace/|/&/; so it never matched inside `~/.<tool>`, and the
# list carried no chmod/chown/chgrp at all -- so a published `chmod -R 755 ~/.<tool>` and a
# `mkdir -p ~/.<tool>/plans && chmod 755 ...` (two runbook lines since removed, CX-242) both
# classified RUN with gating=1, and :901 dispatches every non-SKIP class. Measured on the real
# extractor over a `git archive origin/main` export. The trailing (?:/|\s|$) is what keeps
# `echo homebrew` and `--homeless` out of the deny set.
# 🔴 The `~` alternative MUST require a leading boundary. Measured: the first cut of this cure
# was `(?:~|\$HOME|...)`, and re-running the real extractor over the tree moved a LEGITIMATE
# published command out of RUN -- CORRECTIONS.md:7998, an awk one-liner containing
# `$0~/^### CX-/`, where awk's MATCH OPERATOR `~` is immediately followed by a `/` regex
# delimiter. Denying that row is a false positive, and it was invisible until the cure itself
# was run against the corpus rather than against its own defect.
HOMEREF = r'(?:(?:^|[\s"\'=,(:])~|\$HOME|\$\{HOME\}|/home)(?:/|\s|$)'
# Codex F04-021#1 (FV2 D1108): OPS matched tool NAMES at a word boundary, so `/usr/bin/curl ...` and
# `bash -c "curl ..."` / `eval 'az ...'` were not denied and the lane ran them. A path whose BASENAME is
# an OPS tool is denied wherever it stands as a word, and the body of `sh|bash|dash|zsh -c '...'` and of
# `eval '...'` is judged by ops_deny itself (recursively, depth-bounded).
OPS_NAMES = OPS[OPS.index('(sudo'):OPS.rindex(')')+1]
# Q-1159 (U6-3, Codex gpt-6-astra): the path rule judged EVERY word, so an operand (`cmp /usr/bin/curl
# /usr/bin/wget`) made a command that runs no OPS tool SKIP-OPS. Round 2 (Codex delta #2): the round-1 cure
# judged "command position" by a regex of prefix words, and it failed OPEN on spellings it did not model
# (`env -u x /usr/bin/curl`, `timeout -s 15 1 /usr/bin/curl`, a newline inside a `bash -c` body), all RUN.
# The rule is now the D1108 rule (any word that is a path to an OPS tool denies) with ONE narrow exemption,
# so an unmodelled shape falls back to deny: the command is split into simple commands (at ; & | ( ) and
# newlines, quote-aware), and an OPS path is excused only as an ARGUMENT of a simple command whose command
# word is a read-only inspector (OPS_INSPECT; leading VAR=x words and shell keywords are skipped), and not as
# a redirection target. Anything with `...`, $( ), <( ) or >( ), or that shlex cannot split, is denied as
# before. The tool NAME rule (OPS) is unchanged.
OPS_PATH = r'(?:^|[\s|&;(=])[^\s|&;()\'"]*/' + OPS_NAMES + r'(?=$|[\s|&;)\'"])'
# Round 3 (Codex Q1159 R2 #4, #6, #9): shlex with punctuation_chars returns a QUOTED `;` or `|` as the same
# string as a real one, and it keeps `>|` as one token that no rule read as a redirection, so `printf ';'
# /usr/bin/curl` was cut into two commands and `cat >| /usr/bin/curl` excused the clobbered tool as a cat
# operand. _sh_tokens is a small quote-aware splitter: it returns (text, is_op) pairs, an operator only when
# it stands OUTSIDE quotes, with the quotes removed from words. `'...'`, `"..."` (backslash escapes of
# $ ` " \ and newline), `$'...'` and a backslash outside quotes are honoured; a run of operator characters
# from OPCH is one operator, except that ( and ) always stand alone; a word of digits written against a
# redirection (`2>`) is part of that redirection. An unclosed quote raises ValueError (callers fail closed).
# Round 5 (Codex Q1159 R4 #1, #4, #5): a `"` inside `$(...)` inside `"..."` closed the OUTER quote, so a
# quoted `&&`, `|` or `; export V=10;` inside the substitution came back as a real operator; `$'...'` was
# kept with its escapes undecoded, so `$'/usr/bin/cu\x72l'` was not the path bash runs; `$"..."` kept its
# `$`. Now a command substitution `$(...)`, a parameter expansion `${...}` and a backquoted `` `...` `` are
# each read to their matching end (with their own quotes and nesting) and kept whole, as raw text, inside
# the word, quoted or not; `$'...'` is decoded as bash decodes it; `$"..."` is read as "...". An
# unclosed substitution raises ValueError like an unclosed quote.
_ANSI_C = {'a': '\a', 'b': '\b', 'e': '\x1b', 'E': '\x1b', 'f': '\f', 'n': '\n', 'r': '\r', 't': '\t',
           'v': '\v', '\\': '\\', "'": "'", '"': '"', '?': '?'}
def _ansi_c(body):
    """The text bash makes of the body of $'...'."""
    out, i, n = [], 0, len(body)
    while i < n:
        ch = body[i]
        if ch != '\\' or i + 1 >= n:
            out.append(ch); i += 1; continue
        e = body[i + 1]
        if e in _ANSI_C:
            out.append(_ANSI_C[e]); i += 2; continue
        m = (re.match(r'[0-7]{1,3}', body[i + 1:]) or
             (e == 'x' and re.match(r'x([0-9A-Fa-f]{1,2})', body[i + 1:])) or
             (e == 'u' and re.match(r'u([0-9A-Fa-f]{1,4})', body[i + 1:])) or
             (e == 'U' and re.match(r'U([0-9A-Fa-f]{1,8})', body[i + 1:])))
        if m:
            v = int(m.group(0), 8) if e in '01234567' else int(m.group(1), 16)
            out.append(chr(v & 0xFF) if e in '01234567x' else (chr(v) if v <= 0x10FFFF else '?'))
            i += 1 + len(m.group(0)); continue
        if e == 'c' and i + 2 < n:
            out.append(chr(ord(body[i + 2]) & 0x1F)); i += 3; continue
        out.append(body[i:i + 2]); i += 2
    return ''.join(out)
def _sh_subst_end(c, i):
    """c[i:] starts `$(`, `${` or a backquote: the index just past its matching end."""
    n = len(c)
    if c[i] == '`':
        j = i + 1
        while j < n and c[j] != '`':
            j += 2 if c[j] == '\\' else 1
        if j >= n:
            raise ValueError('unclosed backquote')
        return j + 1
    close, j, depth = (')' if c[i + 1] == '(' else '}'), i + 2, 1
    while j < n:
        ch = c[j]
        if ch == '\\':
            j += 2; continue
        if ch == "'" and close == ')' :
            k = c.find("'", j + 1)
            if k < 0:
                raise ValueError('unclosed single quote')
            j = k + 1; continue
        if ch == '"':
            j = _sh_dq_end(c, j)[0]; continue
        if ch == '`' or (ch == '$' and j + 1 < n and c[j + 1] in '({'):
            j = _sh_subst_end(c, j); continue
        if ch == ('(' if close == ')' else '{'):
            depth += 1
        elif ch == close:
            depth -= 1
            if depth == 0:
                return j + 1
        j += 1
    raise ValueError('unclosed substitution')
def _sh_dq_end(c, i):
    """c[i] is an opening `"`: (index past the closing quote, the text bash keeps; substitutions raw)."""
    j, n, buf = i + 1, len(c), []
    while j < n and c[j] != '"':
        if c[j] == '\\' and j + 1 < n and c[j + 1] in '$`"\\\n':
            if c[j + 1] != '\n':
                buf.append(c[j + 1])
            j += 2; continue
        if c[j] == '`' or (c[j] == '$' and j + 1 < n and c[j + 1] in '({'):
            k = _sh_subst_end(c, j); buf.append(c[j:k]); j = k; continue
        buf.append(c[j]); j += 1
    if j >= n:
        raise ValueError('unclosed double quote')
    return j + 1, ''.join(buf)
def _sh_tokens(c, opch=';&|()<>\n', spans=None):
    # Round 8: when a list is passed as spans, it gets one (start, end) per token, in order: the slice of c
    # the token was read from (a word's quotes and escapes included; an operator's characters).
    out, i, n = [], 0, len(c)
    cur, have, start = [], False, None
    def flush():
        nonlocal cur, have, start
        if have:
            out.append((''.join(cur), False))
            if spans is not None:
                spans.append((start, i))
        cur, have, start = [], False, None
    while i < n:
        ch = c[i]
        if start is None and not (ch in ' \t\r' or ch in opch or ch == '\n'):
            start = i
        if ch == '\\':
            if i + 1 < n and c[i + 1] == '\n':
                i += 2; continue
            if i + 1 < n:
                cur.append(c[i + 1]); have = True
            i += 2; continue
        if ch == "'":
            j = c.find("'", i + 1)
            if j < 0:
                raise ValueError('unclosed single quote')
            cur.append(c[i + 1:j]); have = True; i = j + 1; continue
        if ch == '$' and i + 1 < n and c[i + 1] == "'":
            j = i + 2
            while j < n and c[j] != "'":
                j += 2 if c[j] == '\\' else 1
            if j >= n:
                raise ValueError('unclosed $-quote')
            cur.append(_ansi_c(c[i + 2:j])); have = True; i = j + 1; continue
        if ch == '$' and i + 1 < n and c[i + 1] == '"':
            i += 1; continue                   # $"...": a locale string, read as "..."
        if ch == '`' or (ch == '$' and i + 1 < n and c[i + 1] in '({'):
            j = _sh_subst_end(c, i)
            cur.append(c[i:j]); have = True; i = j; continue
        if ch == '"':
            j, txt = _sh_dq_end(c, i)
            cur.append(txt); have = True; i = j; continue
        if ch in ' \t\r' or (ch == '\n' and '\n' not in opch):
            flush(); i += 1; continue
        if ch in opch:
            if ch in '<>' and have and not any(x in "'\"" for x in cur) and ''.join(cur).isdigit() \
                    and (i == 0 or c[i - 1] not in ' \t'):
                cur, have, start = [], False, None   # `2>`: the fd number belongs to the redirection
            else:
                flush()
            if ch in '()':
                out.append((ch, True))
                if spans is not None:
                    spans.append((i, i + 1))
                i += 1; continue
            j = i
            while j < n and c[j] in opch and c[j] not in '()':
                j += 1
            out.append((c[i:j], True))
            if spans is not None:
                spans.append((i, j))
            i = j; continue
        cur.append(ch); have = True; i += 1
    flush()
    return out
OPS_INSPECT = {'cmp', 'diff', 'ls', 'file', 'stat', 'sha256sum', 'sha1sum', 'sha512sum', 'md5sum', 'b2sum',
               'cksum', 'wc', 'readlink', 'realpath', 'du', 'test', '[', '[[', 'strings', 'od', 'hexdump',
               'nm', 'objdump', 'readelf', 'head', 'tail', 'cat', 'grep', 'echo', 'printf', 'basename',
               'dirname'}
# Round 3 (Codex Q1159 R2 #5): `xxd -r IN OUT` WRITES its second operand, so `xxd` is no longer an inspector;
# nor is `ldd`, which may run the program it inspects.
_OPS_KW = {'if', 'then', 'do', 'else', 'elif', 'while', 'until', '!', '{', '}', 'time'}
def _noquote(c):
    """c with every quote character and backslash removed: the spelling the OPS_PATH regex then sees."""
    return re.sub(r'[\'"\\]', '', c)
def ops_path_named(c):
    """Round 3 (Codex Q1159 R2 #3): OPS_PATH's left context and body exclude a quote, so `"/usr/bin/curl" x`
    (also inside `bash -c '...'`) never matched, the exemption checker was never reached, and the lane RAN it.
    An OPS path is now looked for in the text as written AND with its quotes removed."""
    if re.search(OPS_PATH, c) is not None or re.search(OPS_PATH, _noquote(c)) is not None:
        return True
    # Round 5 (Codex Q1159 R4 #4): `$'/usr/bin/cu\x72l'` is /usr/bin/curl to bash; the shell words as bash
    # decodes them are looked at too. A command that cannot be split is judged on its text alone.
    try:
        toks = _sh_tokens(c)
    except ValueError:
        return False
    return any(not op and '/' in w and re.fullmatch(OPS_NAMES, os.path.basename(w)) for w, op in toks)
def ops_word_named(c):
    """Round 5: the COMMAND word of a simple command, as bash decodes it (`"curl"`, `$'cu\x72l'`), is an OPS
    tool name. The OPS regex reads the text as written, so a quoted or escaped name passed it."""
    try:
        toks = _sh_tokens(c)
    except ValueError:
        return False
    cmdpos, target = True, False
    for w, op in toks:
        if op:
            if any(ch in '<>' for ch in w):
                target = True                 # a redirection: its target word is not the command
            else:
                cmdpos = True
            continue
        if target or not cmdpos:
            target = False
            continue
        if w in _OPS_KW or re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*=.*', w, re.S):
            continue
        if re.fullmatch(OPS_NAMES, w):
            return True
        cmdpos = False
    return False
def _ops_path_excused(c):
    """True only if every OPS-tool path in c is an argument of a read-only inspector (see above)."""
    if '`' in c or '$(' in c or '<(' in c or '>(' in c:
        return False
    try:
        toks = _sh_tokens(c)
    except ValueError:
        return False
    seen, seg, redir = 0, [], False
    def judge(seg):
        n, k = 0, 0
        while k < len(seg) and not seg[k][0] and (re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*=.*', seg[k][1], re.S) or seg[k][1] in _OPS_KW):
            k += 1
        while k < len(seg) and seg[k][0]:
            k += 1                                  # a redirection before the command word is not the command
        cmdw = os.path.basename(seg[k][1]) if k < len(seg) else ''
        for i, (target, w) in enumerate(seg):
            v = w.rsplit('=', 1)[-1]
            if '/' in v and re.fullmatch(OPS_NAMES, os.path.basename(v)):
                if not (i > k and cmdw in OPS_INSPECT and not target):
                    return None
                n += 1
        return n
    for t, isop in toks + [(';', True)]:
        if isop and not any(ch in '<>' for ch in t):          # ; & | && || ( ) newline: a command boundary
            r = judge(seg)
            if r is None:
                return False
            seen += r; seg = []; redir = False; continue
        if isop:                                              # a redirection (any spelling: > >| >> <& &> ...)
            redir = True; continue
        seg.append((redir, t)); redir = False
    return seen > 0
def _ops_bodies(c):
    try:
        w = shlex.split(c.replace('\n', ' '))
    except ValueError:
        return []
    out = []
    for k, x in enumerate(w):
        b = os.path.basename(x)
        if b in ('sh', 'bash', 'dash', 'zsh') and k + 2 < len(w) and re.match(r'^-[A-Za-z]*c[A-Za-z]*$', w[k+1]):
            out.append(w[k+2])
        elif b == 'eval' and k + 1 < len(w):
            out.append(' '.join(w[k+1:]))
    return out
def ops_deny(c, _depth=0):
    if ops_path_named(c) and not _ops_path_excused(c): return True
    if ops_word_named(c): return True
    if _depth < 4 and any(ops_deny(b, _depth + 1) for b in _ops_bodies(c)): return True
    if re.search(HOMEREF, c): return True
    if re.search(GIT_MUT, c): return True
    if re.search(r'\bgit\b', c) and not re.search(r'\bgit\s+(-C\s+\S+\s+)?(rev-parse|log|show|status|diff|reflog|describe|ls-files)\b', c):
        return True
    if re.search(r'>\s*/(proc|sys)/', c): return True
    if re.search(DEVREF, c): return True
    return re.search(OPS, c) is not None
def _subst_split(w, sep=' '):
    """Round 7: (bodies, rest) for shell word w. bodies: the command substitutions `$(...)` and `` `...` `` in
    w, also those nested in `${...}`; a body that cannot be delimited runs to the end of w. rest: w with each
    of those substitutions replaced by sep (one space by default). A `$(` or backquote after a backslash is not taken for a
    substitution, so it stays in rest. Round 8 (Codex Q1159 R7 #1): w is the word as written in the step (its
    raw span), and a cut-out substitution leaves a space, not nothing, so `sol$(true)ve` leaves `sol ve`: the
    text on either side of a body is never joined into a name the step's text does not hold."""
    out, rest, i, n = [], [], 0, len(w)
    while i < n:
        ch = w[i]
        if ch == '\\':
            rest.append(w[i:i + 2]); i += 2; continue
        if ch == '`' or (ch == '$' and i + 1 < n and w[i + 1] in '({'):
            try:
                j = _sh_subst_end(w, i)
            except ValueError:
                j = n + 1
            if ch == '`':
                out.append(re.sub(r'\\([$`\\])', r'\1', w[i + 1:j - 1]))
            elif w[i + 1] == '(':
                out.append(w[i + 2:j - 1])
            else:
                inner, irest = _subst_split(w[i + 2:j - 1], sep)
                out.extend(inner); rest.append('${' + irest + '}'); i = j; continue
            rest.append(sep); i = j; continue
        rest.append(ch); i += 1
    return out, ''.join(rest)
def _solve_count(t):
    """Round 7: how many times the name `solve` stands as a word or path tail in t (not inside a longer
    name: `solve.c`, `--solve`, `solve_main` do not count), after the spelling is flattened the way the
    shell may decode it: a backslash-newline is dropped, each `$'...'` is decoded, and every quote character
    and backslash is removed. Round 8: applied only to text as written, never to a word the tokenizer has
    already decoded: to one word (_solve_word, _ub_scan), to the text between words, and, by _solve_step's
    two fallbacks, to a whole text (one the tokenizer refuses, or a body more than 64 deep)."""
    t = t.replace('\\\n', '')
    t = re.sub(r"\$'((?:\\.|[^'\\])*)'", lambda m: _ansi_c(m.group(1)), t)
    t = re.sub(r'[\'"\\]', '', t)
    return len(re.findall(r'(?<![A-Za-z0-9_.+-])solve(?![A-Za-z0-9_.+-])', t))
def _solve_word(raw, body_count):
    """Round 8: the solve count of one word as written: its text with each substitution replaced by a space
    (_subst_split), plus body_count(b) for each body b. _ub_scan counts a word it reads by these same terms,
    except that it gives 0 for the rest of a word with a substitution left in it and for a body it does not
    read (more than four deep, or one the tokenizer refuses)."""
    bodies, rest = _subst_split(raw)
    return _solve_count(rest) + sum(body_count(b) for b in bodies)
def _solve_step(t, _depth=0):
    """Round 8 (Codex Q1159 R7 #1): the solve count of a whole text, on the same spelling and by the same
    rule as the walk's count: t is cut into tokens by the walk's own tokenizer call, each word is counted as
    written (_solve_word), each substitution body by this function again, and the text outside every word
    (blanks, operators) flat. A text the tokenizer refuses, or a body more than 64 deep, is counted flat."""
    sp = []
    try:
        toks = _sh_tokens(t, ';&|()\n', sp)
    except ValueError:
        return _solve_count(t)
    if _depth >= 64:
        return _solve_count(t)
    n, gap, last = 0, [], 0
    for (w_, isop_), (s_, e_) in zip(toks, sp):
        if not isop_:
            gap.append(t[last:s_]); last = e_
            n += _solve_word(t[s_:e_], lambda b: _solve_step(b, _depth + 1))
    gap.append(t[last:])
    return n + _solve_count(' '.join(gap))
def unbounded_branch(c):
    """LB-A6 (W2/Q-435). `./solve --branch 24 0 0` prints "No time limit -- running to
    completion": a reader who pastes it never gets the shell back, and a lane that runs it
    hangs instead of reporting. The published form must carry an explicit budget, e.g.
    SOLVE_NODE_LIMIT=10000000000, or a nonzero time_limit.

    Signatures (solve.c): --branch <pair> <orient> <time_limit>
                          --sub-branch <p1> <o1> <p2> <o2> <p3> <o3> [time_limit] [threads]
                          solve [time_limit] [threads]        <- the BARE full-enum form
    A zero time_limit means unlimited, so it is the dangerous value, not the safe one.
    This is a FAIL and never a SKIP: skipping it is the could-not-fail shape the whole
    lane exists to refuse.

    The bare form (fixed 2026-09-07). Until now this returned False for anything without
    `--branch`/`--sub-branch`, so `solve 0 128` -- a FULL enumeration, unbounded -- was never
    caught. It ran, hung, was killed at the budget and landed SKIP-BUDGET: NON-gating. The
    docstring above already stated the opposite policy, so the lane was scoring the exact
    could-not-fail shape it exists to refuse. Measured 2026-09-07 on --list, both gating,
    both fence-origin, both published as recipes a reader is meant to paste:
        documentation/SOLVE_C_CLI.md:519   SOLVE_THREADS=128 ./solve 0 128
        documentation/DEVELOPMENT.md:989   SOLVE_RESUME_HISTORY="..." ./solve 0 64
    time_limit ALSO defaults to 0 (SOLVE_C_CLI.md:199-200, "`0` means run to completion.
    Default 0"), so a MISSING time_limit is the same unbounded run as an explicit `0`.
    Matched on the strip_opt output, before run_one's `./` prefixing, with leading `VAR=...`
    assignments stripped quote-aware (the DEVELOPMENT.md value carries an `=` of its own).
    Anchored at the start of the assignment-stripped command, and the tail may hold only the
    two optional NUMERIC positionals -- that is what keeps subcommand forms (`solve --selftest`,
    `solve --merge out.bin`) out, and it is why `solve 3600` (a real budget) is not flagged."""
    # F04-021#7: the time_limit is OPTIONAL in both forms (solve.c reads it only when present,
    # default 0 = unbounded), so `--sub-branch p1 o1 p2 o2 p3 o3` with no seventh number is the
    # same unbounded run as an explicit 0. A non-numeric seventh token (`|`, `2>&1`) is not a
    # time_limit either.
    # An omitted time_limit is judged only when the positionals before it are numeric: `solve
    # --branch p1 o1` is prose/pseudocode, not a command.
    # Codex CX-35W-G, Fable triage G5c #11 and #14: classified on SHELL WORDS, not the raw string. On the raw
    # string the first `SOLVE_*_LIMIT=` assignment won where bash exports the last one
    # (`SOLVE_NODE_LIMIT=10 SOLVE_NODE_LIMIT=0 ./solve 0` read bounded), a quoted positional was not a number
    # (`./solve "0" 128` read bounded; `--branch 24 0 "3600"` read unbounded), and an assignment-shaped
    # ARGUMENT after the command counted as a budget (`./solve 0 SOLVE_NODE_LIMIT=10`).
    try:
        shlex.split(c)
    except ValueError:
        return False                      # unparseable: not a command the lane can run
    # Q-1159 (U6-8, Codex gpt-6-astra): only the SIMPLE COMMAND that runs solve is read. An assignment in
    # an earlier command (`SOLVE_NODE_LIMIT=10 true; ./solve --branch 24 0 0`) is not in solve's
    # environment, and `true;` was one shell word, so its budget was credited. The words are split at
    # ; & && | || and newlines (a redirection such as 2>&1 stays one word).
    # Round 2 (Codex delta #3): round 1 kept only the FIRST simple command naming solve, so
    # `./solve --selftest && ./solve --branch 24 0 0` read bounded, and it dropped what earlier commands put
    # in the environment, so `export SOLVE_NODE_LIMIT=10; ./solve --branch 24 0 0` read unbounded. EVERY
    # simple command naming solve is judged now, and the command is unbounded if any one is. Its environment
    # is its own leading VAR=x words over what earlier commands EXPORTED: `export V=x` and `export V` (after a
    # bare `V=x`) count only when unconditional (at the start or after ; or a newline, and not piped or
    # backgrounded, which run in a subshell); `unset V` and `export -n V` always remove V. Any other way to
    # set the environment is not credited, so it can only read unbounded (a FAIL, never a silent RUN).
    # Round 3 (Codex Q1159 R2 #7, #8, #9): (#9) the segments are cut by _sh_tokens, so a QUOTED `;` is a word
    # (`printf "%s" ";" export L=10 ";"` exports nothing); (#7) an export or assignment that is CONDITIONAL
    # (after && or ||, piped, backgrounded) or made by declare/typeset/local/readonly now REMOVES the credit of
    # the names it touches instead of being ignored, so `export L=10; true && export L=; ./solve ...` reads
    # unbounded; (#8) an export inside a compound command (if/while/until/for/case/select, { }, ( ), a
    # function body) is never credited and removes the credit too. A misread nesting can only remove credit.
    # Round 5 (Codex Q1159 R4 #5, #6): (#6) nesting was counted from EVERY word, so an argument `fi`
    # (`printf fi`) closed an `if` and an export in its unexecuted body was credited, and an argument `if`
    # opened one; reserved words now count only in COMMAND position, parentheses only where they are shell
    # operators, and a `case` is read as head / pattern list / clause body (a pattern's `)` closes nothing).
    # (#5) a clear that is not one of the spellings read above (`L= >/dev/null`, `command export L=`,
    # `eval ...`, `read L`) left the credit: now ANY later simple command that names a credited variable
    # (other than as `$L` / `${L...}`) and is not itself a credited export removes that credit.
    # Round 6 (Codex Q1159 R5 #1, #2) added three readings: an arithmetic `for ((...))` head is read to its
    # matching `))`, and the body after it is inside the loop; a closer that matches no open frame stops later
    # crediting; and the `$(...)` and `` `...` `` bodies in the words the walk reads are judged as commands of
    # their own, under the exports credited before them. Its comment here claimed more than that, and Codex
    # Q1159 R6 showed the claims false: the words of a compound header (`for x in $(...)`, `case $(...) in`,
    # an arithmetic-for head) were skipped, so their bodies were never judged (#1); inside "...", a `$(` after
    # an escaped backslash (`"\\$(...)"`) was taken for an escaped `$` (#2); `coproc {` and `f() {` opened no
    # frame, so an export in their bodies was credited (#3); an `esac` with no case open was a plain word (#4).
    # Round 7 replaces "read every shape right" with two checks that do not depend on it.
    # (1) Counting. Two counts of the `solve` names (_solve_count: a word or path tail, after quotes and
    # backslashes are removed and `$'...'` decoded) are compared, and any difference, in either direction,
    # makes the step FAIL-UNBOUNDED, bounded or not. Round 7 took the step's count over the whole text and the
    # walk's count over words the tokenizer had already decoded, so one word could count differently on the
    # two sides, and an extra count from a harmless word cancelled a skipped solve (Codex Q1159 R7 #1:
    # `"$'\\x73olve'"`, decoded twice on the walk's side; `sol$(true)ve`, joined into `solve` when its body was
    # cut out). Round 8 takes both counts on the same spelling by the same terms: the step is cut into tokens
    # by the walk's own tokenizer call, and each word is counted on its text as written in the step (its
    # token span), with every substitution replaced by a space, plus the count of each substitution body,
    # found again the same way (_solve_word). _solve_step adds these terms over every word of the step (and
    # counts the text outside the words, blanks and operators, flat). The walk adds the same terms over the
    # words it reads, and gives 0 for: a word it does not read (compound headers, case patterns, the `in` list
    # of for/select), the rest of a word that still holds a `$(` or backquote after the cut, a body nested
    # more than four deep, and a body the tokenizer refuses. Every term is 0 or more, and each of the walk's
    # terms is at most the matching term of _solve_step (equal when that word or body was read in full), so
    # the walk's count is never larger, and the two are equal only when every term the walk left out is 0:
    # a solve name in any of that text fails the step. (A fuzz of 200,000
    # random steps found no step where the walk's count was larger.) Round 8 also fails a read word in which
    # cutting the substitutions out with nothing in their place makes more solve names than cutting them out
    # with a space (`./sol$(true)ve 0`): bash joins those pieces when the body prints nothing; round 7 failed
    # that word only through the extra count above. A step that only prints such a decoy (`printf %s
    # sol$(true)ve`) therefore still fails (a false RED), while `printf %s "$'\\x73olve'"` alone now RUNs.
    # Not covered: a solve name inside a word the walk does read is judged as that word, so an argument
    # (`pgrep -f 'solve ...'`, `bash -c './solve 0'`, `nice ./solve 0 128`) is not read as a command, and a
    # name built at run time (`$x`, `${x:-solve}`, `./solve$(true) 0`, whose count is the same on both sides)
    # is not seen.
    # (2) Credit. An `export` (or a bare assignment later exported) is credited only when all of these hold:
    # it is a simple command whose first word (after `!` or `time`) is `export` without -n, or whose words are
    # all NAME=value; the separator before it is the start, `;` or a newline, and the one after it is the end,
    # `;`, a newline or `&&`; no frame is open at any of its words; and the "lost" flag is not set at any of
    # its words. The flag is set, for the rest of the step, by: a closer that matches no open frame (`)`, `fi`,
    # `done`, `}`, `esac`); `then`, `elif` or `else` with no `if` open, `do` with no loop open; `;;`, `;&` or
    # `;;&` with no case clause open; `coproc` or `function` as a command word; a `(` after a word of the same
    # command (`f()`, `a=(1 2)`, `x <(...)`); a word that starts with `#` or holds `<<` other than `<<<`.
    # Credit given before the flag is set is kept. A misreading outside this list is caught only by (1), and
    # only when it hides a solve name. A step that shlex cannot split is not judged at all (as before).
    bad, read = _ub_scan(c, 0, None)
    return bad or read != _solve_step(c)
def _ub_scan(c, _depth, _env):
    """Round 6: unbounded_branch's reading, re-entered for the body of each command substitution with the
    nesting depth and the exports credited before it. Round 7: returns (unbounded, read): read is how many
    `solve` names stand in the words this reading judged, bodies included; a text it cannot tokenize reads
    none. Round 8: read is taken on each judged word as written in c (its token spans), by _solve_word's
    terms, so it is _solve_step(c) less the terms of what was not read."""
    _sp = []
    try:
        _toks = _sh_tokens(c, ';&|()\n', _sp)
    except ValueError:
        return False, 0
    _segs, _cur, _i = [], [], 0          # (words, separator before, separator after, inside a compound)
    _raw = []                            # round 8: per word of _cur, the token spans it was read from
    _sep, _ins, cmdpos, stack = None, False, True, []
    lost, arith = False, 0               # round 6: a closer that matched no frame; `for ((` depth
    _CLOSES = {')': ('(',), 'fi': ('if',), 'done': ('while', 'until', 'for'), '}': ('{',), 'esac': ('case-body',)}
    def _close(t):
        nonlocal lost
        if not stack or stack[-1] not in _CLOSES[t]:
            lost = True
        if stack:
            stack.pop()
    def _end(after):
        nonlocal _cur, _sep, _ins, _raw
        _segs.append((_cur, _sep, after, _ins, _raw)); _cur, _sep, _ins, _raw = [], after, False, []
    while _i < len(_toks):
        _t, _isop = _toks[_i]
        top = stack[-1] if stack else None
        if _isop and _t == '&' and _cur and _cur[-1].endswith(('>', '<')) and _i + 1 < len(_toks) and not _toks[_i + 1][1]:
            _cur[-1] += '&' + _toks[_i + 1][0]; _raw[-1] = _raw[-1] + [_sp[_i + 1]]; _i += 2; continue
        _i += 1
        if top == 'case-head':
            if not _isop and _t == 'in':
                stack[-1] = 'case-pat'
            continue
        if top == 'case-pat':
            if _isop and _t == ')':
                stack[-1] = 'case-body'; cmdpos = True; _sep = ')'
            elif not _isop and _t == 'esac':
                stack.pop(); cmdpos = False
            continue
        if top == 'for-head':
            if _isop and _t == '(':
                stack[-1] = 'for-arith'; arith = 1     # `for ((`: its parentheses are the head, not frames
            elif _isop:
                stack[-1] = 'for'; cmdpos = True; _sep = '\n' if '\n' in _t else _t
            continue
        if top == 'for-arith':
            if _isop and _t in ('(', ')'):
                arith += 1 if _t == '(' else -1
                if arith == 0:
                    stack[-1] = 'for'; cmdpos = True; _sep = ')'
            continue
        if _isop:
            o = '\n' if '\n' in _t else _t
            if o == '(':
                if _cur:
                    lost = True                # round 7: `f()`, `a=(...)`, `x <(...)`: not a modelled opener
                    _end('(')
                stack.append('('); cmdpos = True; _sep = '('; continue
            if o == ')':
                _end(')')
                _close(')')
                cmdpos = False; continue
            _end(o)
            if top == 'case-body' and o in (';;', ';&', ';;&'):
                stack[-1] = 'case-pat'
            elif o in (';;', ';&', ';;&'):
                lost = True                    # round 7: a clause end with no clause body open
            cmdpos = True; continue
        if cmdpos:
            if _t in ('if', 'while', 'until', '{'):
                stack.append(_t); continue
            if _t in ('for', 'select'):
                stack.append('for-head'); continue
            if _t == 'case':
                stack.append('case-head'); continue
            if _t in ('then', 'else', 'elif') and top != 'if' or _t == 'do' and top not in ('while', 'until', 'for'):
                lost = True                    # round 7: a keyword of a frame that is not open
            if _t in ('then', 'do', 'else', 'elif', '!', 'time'):
                continue
            if _t in ('fi', 'done', '}', 'esac'):
                _close(_t)                     # round 7: an `esac` with no clause body open is a stray too
                cmdpos = False; continue
            if _t in ('coproc', 'function'):
                lost = True                    # round 7: openers this walk does not model
            cmdpos = False
        if _t.startswith('#') or ('<<' in _t and '<<<' not in _t):
            lost = True                        # round 7: a comment or a here-document: text the walk misreads
        if stack or lost:
            _ins = True
        _cur.append(_t); _raw.append([_sp[_i - 1]])
    _end(None)
    isasg = lambda w: re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*=.*', w, re.S) is not None
    isredir = lambda w: re.match(r'\d*(?:[<>]|&>)', w) is not None
    names_solve = lambda sg: any(w in ('--branch', '--sub-branch') or re.fullmatch(r'(?:.*/)?solve', w) for w in sg)
    exported, shvars = dict(_env or {}), {}
    read = 0
    for _w, _before, _after, inside, _wraw in _segs:
        if not _w:
            continue
        for x in [c[s_:e_] for r_ in _wraw for (s_, e_) in r_]:
            bodies, rest = _subst_split(x)  # round 8: the word as written (its token span), as _solve_step
            if _solve_count(_subst_split(x, '')[1]) > _solve_count(rest):
                return True, read          # round 8: a substitution splits a solve name (`./sol$(true)ve`)
            if '$(' not in rest and '`' not in rest:
                read += _solve_count(rest)  # round 7: a substitution left in rest was not read: counts none
            for b in bodies:
                if _depth >= 4:
                    continue               # nested too deep to read: its solve names count none
                bad, n_ = _ub_scan(b, _depth + 1, exported)
                if bad:
                    return True, read
                read += n_
        if names_solve(_w):
            if _unbounded_one(_w, exported, isasg):
                return True, read
            continue
        uncond = _before in (None, ';', '\n') and _after in (None, ';', '\n', '&&')
        plain = []                         # the words without redirections (`L= >/dev/null`)
        k = 0
        while k < len(_w):
            if isredir(_w[k]):
                k += 2 if re.fullmatch(r'\d*(?:[<>]+[&|]?|&>>?)', _w[k]) else 1; continue
            plain.append(_w[k]); k += 1
        k0 = 0
        while k0 < len(plain) and (plain[k0] in ('command', 'builtin') or (k0 and plain[k0].startswith('-') and plain[k0 - 1] in ('command', 'builtin'))):
            k0 += 1
        w0 = plain[k0] if k0 < len(plain) else ''
        credited = set()
        if _w[0] == 'unset' or (_w[0] == 'export' and '-n' in _w[1:]):
            for nm_ in _w[1:]:
                exported.pop(nm_, None); shvars.pop(nm_, None)
        elif _w[0] == 'export' and uncond and not inside:
            for x in _w[1:]:
                if isasg(x):
                    nm_, v_ = x.split('=', 1); exported[nm_] = v_; shvars[nm_] = v_; credited.add(nm_)
                elif x in shvars:
                    exported[x] = shvars[x]; credited.add(x)
        elif w0 in ('export', 'declare', 'typeset', 'local', 'readonly', 'unset'):
            for x in plain[k0 + 1:]:       # conditional, nested, or declare-style: the names lose any credit
                nm_ = x.split('=', 1)[0]
                exported.pop(nm_, None); shvars.pop(nm_, None)
        elif plain and all(isasg(x) for x in plain):
            for x in plain:
                nm_, v_ = x.split('=', 1)
                if uncond and not inside:
                    shvars[nm_] = v_; credited.add(nm_)
                    if nm_ in exported:
                        exported[nm_] = v_
                else:
                    exported.pop(nm_, None); shvars.pop(nm_, None)   # a conditional assignment: not credited
        txt = ' '.join(_w)
        for nm_ in [x for x in list(exported) + list(shvars) if x not in credited]:
            if re.search(r'(?<![A-Za-z0-9_${])' + re.escape(nm_) + r'(?![A-Za-z0-9_])', txt):
                exported.pop(nm_, None); shvars.pop(nm_, None)
    return False, read
def _unbounded_one(words, exported, isasg):
    """One simple command naming solve (see unbounded_branch); `exported` is what earlier commands exported."""
    # the command word: the first `--branch`/`--sub-branch` flag's owner, else the first word named solve
    k = next((i for i, w in enumerate(words) if w in ('--branch', '--sub-branch') or re.fullmatch(r'(?:.*/)?solve', w)), len(words))
    env = dict(exported)
    for w in words[:k]:                   # assignments BEFORE the command (also after `env`); the last one wins
        if isasg(w):
            nm_, v_ = w.split('=', 1); env[nm_] = v_
    fi = next((i for i, w in enumerate(words) if w in ('--sub-branch', '--branch')), None)
    if fi is not None:
        npos = 6 if words[fi] == '--sub-branch' else 2
        pos = words[fi + 1:fi + 1 + npos]
        if len(pos) < npos:
            return False
        tl = words[fi + 1 + npos] if fi + 1 + npos < len(words) else None
        if tl == '':
            tl = '0'                      # Q-1159 (U6-9): solve.c keeps an EMPTY time_limit as 0, as atoi read it
        if tl is None or not tl.isdigit():
            if not all(a.isdigit() for a in pos):
                return False
            tl = '0'
    else:
        lead = 0
        while lead < len(words) and isasg(words[lead]):
            lead += 1
        rest = words[lead:]
        if not rest or not re.fullmatch(r'(?:\./|/)?solve', rest[0]) or len(rest) > 3:
            return False
        # Q-1159 (U6-9, Codex gpt-6-astra): an EMPTY positional (`./solve "" 1`) is accepted by solve.c and
        # read as 0, so it is a number here too.
        if len(rest) >= 2 and not (rest[1].isdigit() or rest[1] == ''):
            return False
        # threads: numeric, or an assignment-shaped word that bash passes to solve as an ARGUMENT
        if len(rest) == 3 and not (rest[2].isdigit() or rest[2] == '' or isasg(rest[2])):
            return False
        tl = (rest[1] or '0') if len(rest) >= 2 else '0'      # a MISSING time_limit defaults to 0 = unbounded
    # F04-021#7 / F05-016#3: a budget bounds the run only if solve.c reads it AND it is positive.
    # solve.c parses SOLVE_NODE_LIMIT, SOLVE_PER_TASK_NODE_LIMIT and SOLVE_PER_SUB_BRANCH_LIMIT with
    # atoll and enables each only when > 0, so `SOLVE_NODE_LIMIT=0` is the default "no limit", and
    # any other SOLVE_*LIMIT name (SOLVE_DEAD_LIMIT is read by nothing) bounds nothing.
    for nmv in ('SOLVE_NODE_LIMIT', 'SOLVE_PER_TASK_NODE_LIMIT', 'SOLVE_PER_SUB_BRANCH_LIMIT'):
        nm = re.match(r'\s*\+?(\d+)', env.get(nmv, ''))
        if nm and int(nm.group(1)) > 0:
            return False      # a positive explicit budget bounds it
    return tl.isdigit() and int(tl) == 0   # Q-1159 (U6-9): `00` is 0 to solve.c's argv_int, as `0` is
# Q-1159 R4 (Codex gpt-6-astra, Q1159 R2 #1; orchestrator decision 2026-11-19). A BARE pipeline sent to the
# background (`a | b &`) is a job whose stages are direct children of the step's shell, and `$!` is its LAST
# stage. Once bash has reaped such a job, `wait %N` is "no such job" and `wait PID` returns only the last
# stage's saved status; the earlier stages' statuses are not kept (measured on bash 5.1.16 and 5.2.21:
# `sh -c 'exit 3' | cat & sleep .3` reads 0). No trailer can recover them, so such a step cannot be verified,
# and a step that cannot be verified is never credited: it is classed FAIL-BG-PIPELINE, is never run, and
# gates like any FAIL. The author's rewrite is a foreground step, a single command, or a group. A job that is
# a GROUP, a subshell, or an and-or list (`{ a | b; } &`, `( a | b ) &`, `x && a | b &`) is one forked
# subshell that inherits pipefail, so its status is whole (measured on both versions) and it is not this
# class. The reading uses _sh_tokens, so a quoted `|` or `&` is a word. Fail-closed choices: `!` and `time`
# before a backgrounded pipeline do not exempt it (round 5: `case` patterns and parentheses in a clause body
# are now read as such, see below). Stated limit (as K3): a pipeline backgrounded
# inside a quoted program (`bash -c '...'`) is not seen here.
_BG_OPEN = {'if', 'while', 'until', 'for', 'select', 'case', '{'}
_BG_CLOSE = {'fi', 'done', 'esac', '}'}
_BG_RESTART = {'then', 'do', 'else', 'elif', '!', 'time'}
# Round 5 (Codex Q1159 R4 #2): a `case` PATTERN list (`x | y)`) set the pipe flag, so a single backgrounded
# command in that clause read FAIL-BG-PIPELINE. A `case` frame now knows where it is: its head up to `in`,
# a pattern list (where `|` separates patterns and `)` ends the list), or a clause body (ended by ;; ;& ;;&,
# which starts the next pattern list, or by `esac`). Inside a clause body parentheses are tracked as
# anywhere else, so a backgrounded subshell there is no longer read as a bare pipeline.
def bg_pipeline(c):
    try:
        toks = _sh_tokens(c)
    except ValueError:
        return False                       # bash itself rejects it when it runs: that is a FAIL already
    frame = lambda case=None: {'pipe': False, 'andor': False, 'case': case}
    stack = [frame()]
    cmdpos = True
    for t, isop in toks:
        top = stack[-1]
        cs = top['case']                   # None, or 'head' / 'pat' / 'body'
        if not isop:
            if cs == 'head':
                if t == 'in':
                    top['case'] = 'pat'
                continue
            if cs == 'pat':
                if t == 'esac':
                    stack.pop(); cmdpos = False
                continue                   # a pattern word
            if cmdpos and t in _BG_OPEN:
                stack.append(frame('head' if t == 'case' else None)); continue
            if cmdpos and t in _BG_CLOSE and len(stack) > 1:
                stack.pop(); cmdpos = False; continue
            if cmdpos and t in _BG_RESTART:
                if t in ('!', 'time'):
                    continue               # part of the pipeline that follows
                top['pipe'] = top['andor'] = False; continue
            if cmdpos and re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*(\[[^]]*\])?\+?=.*', t, re.S):
                continue                   # an assignment before the command word
            cmdpos = False
            continue
        o = t.replace('\n', '') or '\n'
        if cs == 'head':
            continue                       # `case WORD` then newlines before `in`
        if cs == 'pat':
            if o == ')':
                top['case'] = 'body'; top['pipe'] = top['andor'] = False; cmdpos = True
            continue                       # `(`, `|` and newlines inside a pattern list
        if any(ch in '<>' for ch in o):
            continue                       # a redirection (`2>&1`, `&>`, `>|`): its target follows
        if o == '(':
            stack.append(frame()); cmdpos = True; continue
        if o == ')':
            if len(stack) > 1:
                stack.pop()
            cmdpos = False; continue
        cmdpos = True
        if o in ('|', '|&'):
            top['pipe'] = True
        elif o in ('&&', '||'):
            top['andor'] = True
        elif o == '&':
            if top['pipe'] and not top['andor']:
                return True
            top['pipe'] = top['andor'] = False
        else:                              # ; ;; ;& ;;& newline: the list ends
            if cs == 'body' and o in (';;', ';&', ';;&'):
                top['case'] = 'pat'
            top['pipe'] = top['andor'] = False
    return False
def gating(f):
    if f == 'CLAUDE.md': return 0
    if f.startswith(('runs/','enumeration/')): return 0
    if f in ('documentation/HISTORY.md','documentation/PERFORMANCE_HISTORY.md'): return 0
    return 1
def pick_cwd(f, c):
    docdir = os.path.dirname(f)
    t = tok0(c) or ''
    args = re.sub(r'^(?:[A-Za-z_][A-Za-z0-9_]*=\S+\s+)*', '', c).split()
    cand = []
    if t.startswith(('./','../')): cand.append(t)
    if t in ('python3','python','bash','sh') and len(args) > 1 and not args[1].startswith('-'):
        cand.append(args[1])
    if t == 'lean' and len(args) > 1: cand.append(args[-1])
    for p in cand:
        if docdir and os.path.exists(os.path.join(ROOT, docdir, p)) \
           and not os.path.exists(os.path.join(ROOT, p)):
            return docdir
    return '.'
seen = {}
def emit(f, ln, origin, raw, ulimit_ctx):
    """Record one command in the deduplicated inventory. Returns (class, key) for a command it
    records, None otherwise -- the Q-435 block walker below needs the class of every fence line."""
    c = strip_comment(strip_opt(raw.strip()))
    if not c or c.startswith('#'): return None
    if not cmd_shaped(c, need_args=(origin == 'inline')): return None
    if origin == 'fence' and fence_reject(c): return None
    t = tok0(c)
    cls = 'BUILD' if t in ('cc','gcc','clang','g++') else 'RUN'
    if missing_target(c, os.path.dirname(f)): cls = 'FAIL-MISSING-SCRIPT'
    elif ops_deny(c): cls = 'SKIP-OPS'
    elif placeholder(c): cls = 'SKIP-PLACEHOLDER'
    elif unbounded_branch(c): cls = 'FAIL-UNBOUNDED'
    elif bg_pipeline(c): cls = 'FAIL-BG-PIPELINE'       # Q-1159 R4: unverifiable, never run (above)
    if cls == 'RUN':
        m2 = re.match(r'^(?:ulimit [^;]*;\s*)?(?:bash|sh)\s+(\S+)', c)
        if m2:
            for base in (os.path.join(ROOT, os.path.dirname(f)), ROOT):
                q = os.path.join(base, m2.group(1))
                if os.path.isfile(q):
                    body = open(q, encoding='utf-8', errors='replace').read()
                    if re.search(r'\bsudo\b|\bshutdown\b|\bnohup\b|\bsetsid\b|\bssh\b|\baz |/(home|data|mnt)/', body):
                        cls = 'SKIP-OPS'
                    break
    key = c                                           # already normalised; a quoted program keeps
                                                      # its newlines and indentation verbatim
    e = seen.setdefault(key, {'cls':cls,'gat':0,'ctx':0,'cwd':pick_cwd(f,c),
                              'src':[], 'origins':set()})
    e['gat'] = max(e['gat'], gating(f)); e['ctx'] = max(e['ctx'], ulimit_ctx)
    e['origins'].add(origin)
    if len(e['src']) < 3: e['src'].append(f'{f}:{ln}')
    return cls, key
# ---- Q-435 CHAIN-CARRY: the ordered per-block list (design settled 2026-09-07) -----------------
# The inventory above is keyed by command TEXT, so a fenced block's order and membership do not
# survive it. It stays the unit of REPORTING; this second structure is the unit of CHAIN execution.
# Rules, from the settled design:
#   (D2) fence rows only, within one file, in document order; `cd DIR` lines are steps too (they
#        carry the cwd and are never extracted as commands, which is why the f5 block's consumer
#        could not find its golden when run alone).
#   (D1) chain-carry is a GRANT, denied to REFERENCE blocks: the first fence under a SYNOPSIS / USAGE
#        / OPTIONS heading, or a block whose extracted lines are >= 1/3 SKIP-PLACEHOLDER.
#   A block is chained only when it has a DEPENDENCY: a RUN step names a path an earlier step also
#   names, and that path is (a) absent from the baseline tree, (b) under /tmp (quarantined, so absent
#   by construction), or (c) present but named by the earlier step in an OUTPUT position (`> P`,
#   `>> P`, `-o P`, `--out P`, `--output P`). (c) is the tracked-file carve-out: a consumer that
#   would otherwise read the pristine tracked copy of an artifact its producer never rewrote.
#   Blocks with no dependency gain nothing from a chain and are left to the per-command phase.
CHAIN_ROWS = []
def _paths(c):
    """(path-like word, in-output-position) pairs of a command, judged outside quotes."""
    # Q-1159 (U6-10, Codex gpt-6-astra): the words are cut at the shell's redirection and list operators
    # (< > | & ;) outside quotes, as bash cuts them, so an operator ATTACHED to a word (`-<file`, `x>out`)
    # still marks its operand; a quoted `<` (an awk `'$1<5'`) is not an operator.
    try:
        _lx = shlex.shlex(c.replace('\n', ' '), posix=True, punctuation_chars='<>|&;')
        _lx.whitespace_split = True
        w = list(_lx)
    except ValueError:
        w = c.split()
    # Round 5 (Codex Q1159 R4 #18): the program was taken once per STEP, so in `sleep 0.5; cmp README.md 0.5`
    # cmp's file operand was dropped as sleep's number, and `env sleep 0.5` was judged as env's. The program is
    # now the command word of each simple command (after leading VAR=x words; through env / nice / timeout /
    # command / exec / nohup / stdbuf / time, whose options and numbers are skipped), re-read after | & ; && ||.
    _WRAPPERS = ('env', 'nice', 'timeout', 'command', 'exec', 'nohup', 'stdbuf', 'time')
    # Round 6 (Codex Q1159 R5 #3): R5 skipped a wrapper's option but took the option's ARGUMENT for the
    # program, so in `env -C DIR false` DIR was dropped as "the program" and the R4 chain on DIR was lost. A
    # wrapper option that takes a separate argument (as GNU coreutils spell them) now marks the next word as
    # that argument: not the program, and still a path candidate as in R4.
    _WRAP_ARG = {'env': ('-C', '--chdir', '-u', '--unset', '-S', '--split-string'),
                 'timeout': ('-s', '--signal', '-k', '--kill-after'), 'nice': ('-n', '--adjustment'),
                 'stdbuf': ('-i', '-o', '-e', '--input', '--output', '--error'), 'exec': ('-a',)}
    out = []
    nxt_out = False
    prog, need_prog, first, optarg = '', True, True, False
    for x in w:
        if x in ('|', '||', '&', '&&', ';', ';;', '|&'):
            prog, need_prog, nxt_out, first, optarg = '', True, False, False, False; continue
        if need_prog and optarg:
            optarg = False                             # the option's argument: a candidate, not the program
        elif need_prog:
            if re.match(r'^[A-Za-z_][A-Za-z0-9_]*=', x):
                continue                               # leading VAR=val assignments
            if prog in _WRAPPERS and x in _WRAP_ARG.get(prog, ()):
                optarg = True; continue
            if prog in _WRAPPERS and (x.startswith('-') or re.match(r'^[0-9.]+[smhd]?$', x)):
                continue                               # a wrapper's option or number (`timeout 5`, `nice -n 5`)
            if not x.startswith(('<', '>')) and not re.match(r'^\d[<>]', x):
                prog = os.path.basename(x)
                need_prog = prog in _WRAPPERS
                if first:
                    continue                           # the step's program itself is not an artifact
                                                       # (a later command word stays a candidate, as before)
        if x in ('>', '>>', '>|', '&>', '&>>', '-o', '--out', '--output'):
            nxt_out = True; continue
        if x == '<':
            nxt_out = False; continue                  # D1116: the next word is an input operand
        m = re.match(r'^(?:\d?>>?|--out(?:put)?=)(.+)$', x)
        mi = re.match(r'^\d?<(.+)$', x)                # D1116: `<file` attached to its operator
        if m:
            x, isout = m.group(1), True
        elif mi:
            x, isout, nxt_out = mi.group(1), False, False
        else:
            isout, nxt_out = nxt_out, False
        if x.startswith('-') or not re.match(r'^[A-Za-z0-9_./~+-]+$', x):
            continue
        if os.path.basename(x) in ('solve', 'verify'):
            continue                                   # built by the BUILD phase, not by the block
        if x in ('.', '..'):
            continue
        # Q-1159 (U6-11, Codex gpt-6-astra): a NUMBER is skipped as an operand (`head -n 5`, `0.5`), but not in
        # an OUTPUT position (`> 1` writes a file named 1), and an all-digit word is kept as a bare candidate,
        # which only ever matches a name an earlier step WROTE (`cmp README.md 1` after `> 1`).
        # Round 3 (Codex Q1159 R2 #20): the numeric operand of a program that reads no file (`sleep 0.5`, `seq 5`)
        # is a number, not a candidate, even when an earlier step wrote a file of that name.
        if re.match(r'^[0-9.]+$', x) and not isout and prog in ('sleep', 'usleep', 'seq', 'expr', 'kill', 'exit',
                                                                 'return', 'shift', 'ulimit', 'yes'):
            continue
        if re.match(r'^[0-9.]+$', x):
            # Round 2 (Codex delta #16): a decimal-looking name (`> 1.0`, then `cmp README.md 1.0`) is kept as a
            # bare candidate too; as a bare word it links only to a name an earlier step wrote, so `head -n 5`
            # and `sleep 0.5` still link nothing unless a step wrote `5` or `0.5`.
            if isout:
                out.append((x, True, False))
            else:
                out.append((x, False, True))
            continue
        # Codex F05-010#16 (FV2 D1112): a word in an OUTPUT position is an artifact however it is
        # spelled (`--out atlas`); an extensionless word elsewhere is kept as a candidate (bare=True)
        # and only ever matches a name an earlier step WROTE.
        if '/' in x or '.' in x or isout:
            out.append((x, isout, False))
        elif re.match(r'^[A-Za-z0-9_][A-Za-z0-9_+-]*$', x):
            out.append((x, False, True))
    return out
def _pkey(tok, cwd):
    """Codex F05-010#15 (FV2 D1113): one spelling per path -- `./out.dat` and `out.dat` (or a path
    through a different cwd) are the same artifact. Relative to the step's cwd, normalised."""
    if tok.startswith(('/', '~')):
        return os.path.normpath(tok)
    return os.path.normpath(os.path.join(cwd or '.', tok))
def finish_block(f, start, heading, first_under, steps):
    if not gating(f) or len([s for s in steps if s[1] == 'CMD']) < 2:
        return
    cmds = [s for s in steps if s[1] == 'CMD']
    if (first_under and re.search(r'(?i)\b(synopsis|usage|options)\b', heading)) or \
       3 * sum(1 for s in cmds if s[2] == 'SKIP-PLACEHOLDER') >= len(cmds):
        return                                         # (D1) a reference block: no chain grant
    rows, named, dep_any, cur = [], {}, False, None
    for i, (ln, kind, cls, c, ctx) in enumerate(steps, 1):
        if kind == 'CD':
            cur = os.path.normpath(os.path.join(cur or '.', c))
            rows.append([f'{f}:{ln}', str(i), 'CD', '-', cur, '0', '-', c]); continue
        cwd = cur if cur is not None else pick_cwd(f, c)
        deps = []
        for tok, isout, bare in _paths(c):
            if cls != 'RUN':
                continue
            # The path itself, or the nearest ANCESTOR an earlier step named: a producer that writes
            # a directory (`run_v3_rows.sh ... /tmp/v3rows_out`) feeds `grep ... /tmp/v3rows_out/X`.
            key = _pkey(tok, cwd)
            anc = [key] + [key[:k] for k in range(len(key) - 1, 0, -1) if key[k] == '/']
            cand = [named[a] for a in anc if a in named and named[a][0] != i]
            if bare:
                cand = [x for x in cand if x[1]]       # D1112: a bare word matches only an OUTPUT name
            if not cand:
                continue
            # The PRODUCER: the latest step that named the path (or an ancestor) in an OUTPUT
            # position; failing that, the FIRST step that named it at all.
            outs = [x for x in cand if x[1]]
            j, jout = max(outs) if outs else min(cand)
            tmp = tok.startswith('/tmp/')
            absent = not tok.startswith('/') and not os.path.exists(os.path.join(ROOT, cwd, tok))
            if tmp or absent or jout:
                deps.append(f'{j}:{tok}')
        for tok, isout, bare in _paths(c):
            key = _pkey(tok, cwd)
            if isout:
                named[key] = (i, True)                 # an OUTPUT naming makes this step the producer
            elif not bare and key not in named:
                named[key] = (i, False)                # else the FIRST step that names it
        dep_any = dep_any or bool(deps)
        rows.append([f'{f}:{ln}', str(i), 'CMD', cls, cwd, str(ctx), ';'.join(deps) or '-', c])
    if dep_any:
        # ROLE: only producers (named by a later dependency) and consumers (carry one) RUN in the
        # chain; every other step was already executed by the per-command phase and nothing in the
        # block depends on it, so re-running it would only double the lane's cost.
        prod = {d.split(':', 1)[0] for r in rows for d in r[6].split(';') if d != '-'}
        for r in rows:
            r.insert(4, 'CD' if r[2] == 'CD' else
                     ('PC' if r[1] in prod and r[6] != '-' else 'P' if r[1] in prod else
                      'C' if r[6] != '-' else '-'))
        nrun = sum(1 for r in rows if r[4] not in ('-', 'CD') and r[3] == 'RUN')
        for r in rows:
            CHAIN_ROWS.append([f'{f}:{start}', str(nrun)] + r)
for f in files:
    try: lines = open(os.path.join(ROOT,f), encoding='utf-8', errors='replace').read().split('\n')
    except OSError: continue
    ul = [i for i,L in enumerate(lines) if 'ulimit -s' in L]
    def ctx(i): return 1 if any(j <= i for j in ul) else 0   # requirement stated EARLIER in file
    in_f = False; i = 0
    heading, nfence_under, bstart, bsteps = '', 0, 0, []
    while i < len(lines):
        L = lines[i]
        if re.match(r'^\s*```', L):
            if in_f:
                finish_block(f, bstart, heading, nfence_under == 1, bsteps)
            else:
                nfence_under += 1; bstart = i+1; bsteps = []
            in_f = not in_f; fence_ind = re.match(r'^\s*', L).group(0); i += 1; continue
        if not in_f and re.match(r'^#{1,6}\s', L):
            heading, nfence_under = L, 0
        if in_f:
            # A fence inside a list item is indented; markdown renders its content with that
            # indentation removed, so that is the verbatim form a reader copies. Measured
            # 2026-09-02: TR9:350's `python3 -c "` program sits in a 2-space-indented fence and ran
            # as IndentationError -- on the raw source, which no reader runs.
            def dedent(x): return x[len(fence_ind):] if x.startswith(fence_ind) else x.lstrip()
            raw = L.strip()
            if raw.startswith('$ '): raw = raw[2:]
            j = i
            def more(k): return k+1 < len(lines) and not lines[k+1].strip().startswith('```')
            # A line ending in `\`, `|`, `||` or `&&` continues on the next one. Measured
            # 2026-09-02 (pre-fix, `\` only): BRANCHES_EXPLAINED.md:578-580's four-stage pipeline
            # was extracted as three fragments, each ending in a bare `|`, each FAIL(rc=2).
            while more(j) and (raw.endswith('\\') or re.search(r'(\|\|?|&&)\s*$', raw)):
                j += 1
                raw = (raw[:-1] if raw.endswith('\\') else raw) + ' ' + lines[j].strip()
            # A quoted program that spans lines (`python3 -c "` ... `"`) is ONE command: keep
            # joining, newline-separated and indentation kept, until the quotes balance or the
            # fence ends. Measured pre-fix: DISTRIBUTIONAL_ANALYSIS.md:84/450/541 and
            # VERIFY.md:1159 were extracted as their opening line alone (`python3 -c "`) and each
            # ran as an unterminated-quote error, FAIL(rc=2). A block that never balances is
            # still emitted (it fails closed as before) -- a silent drop would hide a defect.
            while more(j) and not balanced(strip_comment(raw)):
                j += 1; raw = raw + '\n' + dedent(lines[j].rstrip())
            mcd = re.match(r'^cd\s+([A-Za-z0-9_./-]+)\s*$', strip_comment(raw))
            if mcd:
                bsteps.append((i+1, 'CD', '-', mcd.group(1), 0))
            else:
                r = emit(f, i+1, 'fence', raw, ctx(i))
                if r: bsteps.append((i+1, 'CMD', r[0], r[1], ctx(i)))
            i = j+1; continue
        if 'Reproduce:' in L:
            para = L; j = i
            while j+1 < len(lines) and lines[j+1].strip() and not lines[j+1].strip().startswith('```'):
                j += 1; para += ' ' + lines[j]
            for cmd in re.findall(r'`([^`]+)`', para):
                emit(f, i+1, 'repro', cmd.replace('\\|', '|') if all(re.match(r'^\s*\|', x) for x in lines[i:j+1]) else cmd, ctx(i))   # D1107: in a table row `\|` renders as `|` (Fable 2026-12-10)
            i = j+1; continue
        for cmd in re.findall(r'`([^`\n]+)`', L):
            emit(f, i+1, 'inline', cmd.replace('\\|', '|') if re.match(r'^\s*\|', L) else cmd, ctx(i))   # D1107: in a table row `\|` renders as `|` (Fable 2026-12-10)
        i += 1
with open(CHAINS_OUT, 'w', encoding='utf-8') as fh:
    for r in CHAIN_ROWS:
        fh.write('\t'.join(r[:-1] + [r[-1].replace('\n', '\x1e')]) + '\n')
for key, e in seen.items():
    org = 'inline' if e['origins'] == {'inline'} else '+'.join(sorted(e['origins']))
    print('\t'.join([e['cls'], str(e['gat']), str(e['ctx']), e['cwd'], org,
                     ';'.join(e['src']), key.replace('\n', '\x1e')]))   # one TSV row per
PYEOF

EXTRACT_RC=$?
# Codex v2 / fail-open class: the extractor's exit status was DISCARDED. A stubbed
# failing python3 left $INV empty, N_EXTRACTED=0, zero of ~645 commands ran, and the
# lane reported EXEC_LANE=PASS with exit 0 -- a full green light having executed
# nothing. Two guards: the extractor must succeed, AND it must find work. A corpus
# that genuinely contains no runnable command is itself a finding, not a pass.
if [ "$EXTRACT_RC" -ne 0 ]; then
  echo "  The command inventory could not be built (extractor rc=$EXTRACT_RC), so 'no failures'"
  echo "  would be vacuous."
  echo "EXEC_LANE_ERROR=extractor-failed"
  echo "EXEC_LANE=ERROR"
  rm -f "$INV" "$HELP" "$CHAINS"; exit 1
fi
N_EXTRACTED=$(wc -l < "$INV")
if [ "${N_EXTRACTED:-0}" -eq 0 ]; then
  echo "  The published corpus has never extracted to zero runnable commands. This is a"
  echo "  broken extractor, not a clean tree; refusing to report a lane result."
  echo "EXEC_LANE_ERROR=zero-commands-extracted"
  echo "EXEC_LANE=ERROR"
  rm -f "$INV" "$HELP" "$CHAINS"; exit 1
fi
# ---------------------------------------------------------------- 1b. MEASURED-FIGURE LEG
# Resolution is judged by THIS lane's own extractor: a window command counts only if the
# inventory holds it as RUN or BUILD (so a `...` recipe, a `<metavar>` synopsis or a bare
# flag mention — all SKIP-PLACEHOLDER or absent — cannot resolve a figure). The window is
# 2 lines above to 15 below the marker line, which covers "figure, then its Reproduce:
# paragraph or fenced block" in every TR layout measured on 2026-09-02.
MEAS_OUT="$(mktemp "${TMPDIR:-/tmp}/exec_lane_meas.XXXXXX")"
if [ -z "$MEAS_OUT" ]; then
  echo "EXEC_LANE_ERROR=scratch-mktemp-failed"; echo "EXEC_LANE=ERROR"
  rm -f "$INV" "$HELP" "$CHAINS"; exit 2
fi
python3 - "$ROOT" "$INV" "$HELP" > "$MEAS_OUT" <<'PYEOF'
import re, shlex, subprocess, sys
ROOT, INV = sys.argv[1], sys.argv[2]
exec(open(sys.argv[3], encoding='utf-8').read())   # the extractor's own strip_opt/strip_comment
norm = norm_cmd
def ls(pat):
    r = subprocess.run(['git','-C',ROOT,'ls-files',pat], capture_output=True, text=True)
    if r.returncode != 0: sys.exit(3)
    return [f for f in r.stdout.split('\n') if f]
trs = ls('reports/TR*.md')
others = [f for f in ls('reports/*.md') if f not in trs]
runnable = set()
for row in open(INV, encoding='utf-8'):
    p = row.rstrip('\n').split('\t')
    if len(p) == 7 and p[0] in ('RUN', 'BUILD'): runnable.add(p[6])
PROMISE ='Every MEASURED result carries a reproduction command'
npromise = sites = unres = 0
for f in trs:
    L = open(f'{ROOT}/{f}', encoding='utf-8', errors='replace').read().split('\n')
    if any(PROMISE in l for l in L): npromise += 1
    fence = []; inf = False
    for l in L:
        if re.match(r'^\s*```', l): inf = not inf; fence.append(False)
        else: fence.append(inf)
    for i, l in enumerate(L):
        if not re.search(r'\bMEASURED\b', l): continue
        if PROMISE in l or re.match(r'^\|\s*v\d', l): continue
        sites += 1
        lo, hi = max(0, i-2), min(len(L), i+16)
        cands = []
        for j in range(lo, hi):
            if fence[j]: cands.append(L[j])
            else: cands += [c.replace('\\|', '|') if re.match(r'^\s*\|', L[j]) else c for c in re.findall(r'`([^`\n]+)`', L[j])]
        hit = next((c for c in cands if norm(c) in runnable), None)
        if hit: print(f'MEASURED-RESOLVED    {f}:{i+1}  -> {norm(hit)}')
        else:
            unres += 1
            print(f'MEASURED-UNRESOLVED  {f}:{i+1}  no RUN/BUILD command within [-2,+15] lines: {l.strip()[:90]}')
excl = 0
for f in others:
    for l in open(f'{ROOT}/{f}', encoding='utf-8', errors='replace').read().split('\n'):
        if re.search(r'\bMEASURED\b', l) and PROMISE not in l: excl += 1
print(f'EXEC_LANE_MEASURED_TRS={len(trs)}')
print(f'EXEC_LANE_MEASURED_PROMISES={npromise}')
print(f'EXEC_LANE_MEASURED_SITES={sites}')
print(f'EXEC_LANE_MEASURED_UNRESOLVED={unres}')
print(f'EXEC_LANE_MEASURED_EXCLUDED={excl}')
if not trs or not npromise:
    print(f'MEASURED-LEG-ERROR: {len(trs)} TR file(s) scanned, {npromise} carry the promise — nothing to hold to it')
    sys.exit(4)
PYEOF
MEAS_RC=$?
if [ "$MEAS_RC" -ne 0 ]; then
  cat "$MEAS_OUT"
  echo "  The MEASURED-figure leg found no population (or could not enumerate one; rc=$MEAS_RC),"
  echo "  so 'every MEASURED figure resolves' would be vacuous. Refusing to report a lane result."
  echo "EXEC_LANE_ERROR=measured-leg-could-not-run"
  echo "EXEC_LANE=ERROR"
  rm -f "$INV" "$HELP" "$CHAINS" "$MEAS_OUT"; exit 1
fi
NMEAS_UNRES=$(sed -n 's/^EXEC_LANE_MEASURED_UNRESOLVED=//p' "$MEAS_OUT" | tail -1)
case "$NMEAS_UNRES" in ''|*[!0-9]*)
  cat "$MEAS_OUT"
  echo "  The MEASURED-figure leg printed no EXEC_LANE_MEASURED_UNRESOLVED count."
  echo "EXEC_LANE_ERROR=measured-leg-no-count"
  echo "EXEC_LANE=ERROR"
  rm -f "$INV" "$HELP" "$CHAINS" "$MEAS_OUT"; exit 1 ;;
esac

if [ "$MODE" = "list" ]; then
  sort -t$'\t' -k1,1 "$INV" | awk -F'\t' '{gsub(/\x1e/," ⏎ ",$7); printf "%-17s gat=%s %-13s %-28s %s\n",$1,$2,$5,$6,$7}'
  echo; echo "== MEASURED figures in reports/TR*.md (window resolution, not executed) =="
  cat "$MEAS_OUT"
  echo; echo "== CHAINED blocks (Q-435: a fenced block run as ONE cwd chain because a step depends on an earlier one) =="
  awk -F'\t' '{gsub(/\x1e/," ⏎ ",$NF); printf "%-44s step %-2s %-3s %-16s role=%-2s cwd=%-28s deps=%s  %s\n",$1,$4,$5,$6,$7,$8,$(NF-1),$NF}' "$CHAINS"
  echo "EXEC_LANE_CHAINS=$(cut -f1 "$CHAINS" | sort -u | grep -c .)"
  echo "EXEC_LANE_EXTRACTED=$N_EXTRACTED"; echo "EXEC_LANE_SCOPE=LIST-ONLY"
  rm -f "$INV" "$HELP" "$CHAINS" "$MEAS_OUT"; exit 0
fi

# ---------------------------------------------------------------- 2. WORKSPACE
# Q-457: A LANE KILLED MID-RUN MUST NOT LEAVE ITS CHILD OR ITS WORKSPACE BEHIND. Measured
# 2026-09-08: this script was SIGTERMed at a 500 s bound and had no trap. Each command runs under
# `setsid` (its own session and process group, below), so a signal to the lane never reached it:
# `./verify --ie-count` was reparented to init and ran at 171% CPU for forty minutes on a 2-core
# box, holding a 287 MB /tmp/exec_lane_ws.* workspace. The trap kills ONLY the process group this
# script recorded when it started the command (CUR_PGID, a PID it holds -- never a pattern match,
# never pkill -f), removes the scratch files it made, and exits non-zero. The last point matters:
# solve.c checkpoints and exits 0 on SIGTERM, so the child's status cannot report the interrupt.
# The lane records the signal itself and exits 128+N with EXEC_LANE=INTERRUPTED.
# Proven by killing a live run (it leaves no child and no workspace, and exits 143).
# (D1114: the trap block that stood here now sits above the extraction; see there.)
# F04-021#13: the workspace and log paths are spliced into each command's shell text (`cd '...'`,
# the /tmp rewrite), so a TMPDIR holding a quote or another shell or sed metacharacter would turn
# every command into a syntax error charged to the document. Such a TMPDIR is not used.
LANE_TMPBASE="${TMPDIR:-/tmp}"
case "$LANE_TMPBASE" in *[!A-Za-z0-9_./+-]*)
  echo "note: TMPDIR holds characters this lane cannot splice into shell text; the workspace goes under /tmp"
  LANE_TMPBASE=/tmp ;;
esac
WS="$(mktemp -d "$LANE_TMPBASE/exec_lane_ws.XXXXXX")" || WS=""
LOGDIR="$(mktemp -d "$LANE_TMPBASE/exec_lane_logs.XXXXXX")" || LOGDIR=""
# F04-021#1: a failed mktemp leaves WS empty, and `git -C ""` / `cd ''` then act on the CALLER'S
# checkout (staging, `checkout -- .`, `clean -fdqx`, every command). Refuse before any of that.
if [ -z "$WS" ] || [ ! -d "$WS" ] || [ -z "$LOGDIR" ] || [ ! -d "$LOGDIR" ]; then
  echo "  could not create the scratch workspace or log directory (mktemp failed);"
  echo "  refusing to run anything, since an empty workspace path names the caller's checkout."
  echo "EXEC_LANE_ERROR=workspace-mktemp-failed"
  echo "EXEC_LANE=ERROR"
  [ -n "$LOGDIR" ] && [ -d "$LOGDIR" ] && rm -rf "$LOGDIR"
  LOGDIR=""; exit 2
fi
( cd "$ROOT" && git ls-files -z | tar --null -T - -cf - ) | tar -xf - -C "$WS"
# Q-649: a LINKED WORKTREE's .git is a FILE (`gitdir: /…/.git/worktrees/<name>`), not a
# directory, so the `[ -d ]` test above was false and the copy never happened -- the `git add -A`
# below then failed with rc 128 into /dev/null and the tree was NEVER staged, silently defeating
# the per-command reset this block exists to make correct.
# 🔴 The obvious fix -- drop the `-d` test and `cp -a` the .git FILE -- is HARMFUL and was
# rejected by measurement: the copied file still points at the CALLER'S real repository, so
# `git add -A` in the scratch workspace stages into the REAL INDEX (verified on a throwaway
# repo: the planted file landed in the parent's index). Copy the COMMON dir instead, drop the
# worktrees/ registrations (they name paths outside this scratch copy) and point HEAD at the
# commit the target tree is actually on. For an ordinary worktree --git-common-dir is `.git`,
# so the normal case is byte-for-byte the previous behaviour.
GIT_COMMON="$(cd "$ROOT" && git rev-parse --git-common-dir 2>/dev/null || true)"
case "$GIT_COMMON" in ''|/*) ;; *) GIT_COMMON="$ROOT/$GIT_COMMON" ;; esac
GIT_HEAD_SHA="$(cd "$ROOT" && git rev-parse HEAD 2>/dev/null || true)"
if [ -n "$GIT_COMMON" ] && [ -d "$GIT_COMMON" ]; then
  cp -a "$GIT_COMMON" "$WS/.git"
  rm -rf "$WS/.git/worktrees"
  git --git-dir="$WS/.git" config core.bare false 2>/dev/null
  [ -n "$GIT_HEAD_SHA" ] && git --git-dir="$WS/.git" --work-tree="$WS" update-ref HEAD "$GIT_HEAD_SHA" 2>/dev/null
fi
mkdir -p "$WS/.git/hooks" 2>/dev/null
# Stage the copied tree so the per-command reset (git checkout -- .) restores the tree AS
# GIVEN, not the last commit — without this, a --tree target's uncommitted state (e.g. a
# scratch copy with a defect re-introduced) is silently reverted after the first command.
# Q-649: this used to swallow its own failure into /dev/null. When the staging does not happen
# the per-command reset restores the LAST COMMIT rather than the tree as given, so every
# subsequent verdict is against the wrong tree -- a silent wrong answer, which is worse than a
# refusal. Fail loudly instead.
if ! git -C "$WS" add -A; then
  echo "  The scratch workspace's index could not be staged, so the per-command reset"
  echo "  (git checkout -- .) would restore the last commit instead of the tree AS GIVEN,"
  echo "  and every verdict below would be against the wrong tree."
  echo "EXEC_LANE_ERROR=workspace-index-unstageable"
  echo "EXEC_LANE=ERROR"
  rm -f "$INV" "$HELP" "$CHAINS" "$MEAS_OUT"; rm -rf "$WS" "$LOGDIR"; exit 1
fi
echo "workspace: $WS  (scratch copy of tracked files; nothing runs in the real tree)"
echo "logs:      $LOGDIR"
echo "budgets:   run=${BUDGET}s build=${BUILD_BUDGET}s   stack: soft limit 8 MB (Linux default)"
[ -n "$ONLY" ] && echo "PARTIAL RUN: --only '$ONLY' — verdict does NOT attest full coverage"
echo

# ---------------------------------------------------------------- 3. EXECUTE
NP=0; NF=0; NS=0; NR=0; NFN=0; IDX=0
FAIL_LINES=""
NFRAG=0; NFRAGU=0
FRAG_LINES=""

# Codex v2 adjudication row 27 / batch P77, PROVEN BY EXECUTION against a scratch tree: the
# SKIP-FRAGMENT exemption below is what actually swallowed `solve --f1-exact-c1c2`, the command
# published as THE reproduction path for 4.29341%. It is extracted, classed RUN, gating, EXECUTED,
# exits 2 with "Usage: solve --f1-exact-c1c2 --f1-mod P ..." -- and the lane printed
# SKIP-FRAGMENT, EXEC_LANE=PASS, exit 0. (The adjudication and the gate-designation pass both
# attributed this to SKIP-PLACEHOLDER; measured, that class never sees the command.)
#
# The exemption cannot simply be deleted. Measured on the tracked corpus, 204 inline-origin RUN
# commands have no longer runnable form published, and at least one of them --
# `gcc -Wconversion -Wsign-conversion` (reports/TR11:366) -- is a genuine prose mention of two
# compiler flags that would become a false FAIL. There is no mechanical way inside the lane to
# separate "prose mention of a flag" from "published-but-broken invocation".
#
# So: the exemption stays a SKIP (the lane's three-outcome doctrine), but it stops being INVISIBLE.
# Every fragment is now listed with its source and counted in its own whole-line token, and the
# subset with no complete form published anywhere in the corpus -- the suspicious set, which is
# where row 27's defect sat -- is counted separately. EXEC_LANE_STRICT_FRAGMENT=1 promotes that
# subset (gating sources only) to FAIL, so the operator can run the measurement the default
# cannot afford to assume.
STRICT_FRAG="${EXEC_LANE_STRICT_FRAGMENT:-0}"
NUNDOC=0; NDIFFU=0; NBLDMISS=0
DIFF_LINES=""

# THREE EXEMPTIONS CLOSED 2026-09-02 (FINDING_FAILOPEN_CLASS instances 43-44's "three more in
# the same if/elif chain — REPORTED, NOT FIXED"). Each swallowed exactly the class of defect the
# lane exists to surface:
#   (i)   `ModuleNotFoundError` -> SKIP-MISSING-TOOL excused a documented command with an unmet
#         third-party dependency, while the lane's own doctrine ("a refusal whose prerequisite
#         the doc does NOT state is FAIL") was applied to `ulimit` and to nothing else. Now the
#         source doc must NAME the module (word match in the doc the command came from) for the
#         skip to be granted; otherwise FAIL(undocumented dependency).
#   (ii)  `diff`/`cmp` exit 1 -> PASS reported inputs that DIFFER as a documented result. For a
#         doc that says "these must be identical" that is backwards. The +-3-line context of the
#         source site now decides: identical/empty wording -> FAIL; "differ" wording -> PASS;
#         nothing stated -> SKIP-DIFF-UNSTATED, listed and counted (EXEC_LANE_DIFF_UNSTATED).
#   (iii) "No such file or directory" -> SKIP-MISSING-INPUT caught a BUILD line failing on a
#         missing source or header — a published compile recipe the tree cannot satisfy. For
#         BUILD that is now FAIL; RUN keeps the skip (the command names an input the tree does
#         not ship, which is a different, already-listed class).
# Blast radius of each is published as a whole-line token, measured by a full lane run rather
# than assumed.
doc_context() {   # $1 = "file:line;file:line" -> the +-3 lines around each source site
  local s f ln
  for s in ${1//;/ }; do
    f="${s%%:*}"; ln="${s##*:}"
    [ -f "$ROOT/$f" ] || continue
    case "$ln" in ''|*[!0-9]*) continue ;; esac
    sed -n "$(( ln > 3 ? ln - 3 : 1 )),$(( ln + 3 ))p" "$ROOT/$f"
  done
}
doc_states_prereq() {   # $1 = sources, $2 = name; true iff SOME source doc names it (whole word)
  # OUTSIDE any command: multi-word backtick spans and fenced blocks are stripped first; a backtick
  # span that is ONE bare name (`numpy`) is prose naming it and is kept (F04-021#8). Measured on the
  # first red test of this function: `python3 -c "import nosuchmod_zz"` was judged "documented"
  # because the module's name appears in the doc — inside the very command that failed. A
  # prerequisite is stated in prose or it is not stated.
  local s f
  for s in ${1//;/ }; do
    f="${s%%:*}"
    [ -f "$ROOT/$f" ] || continue
    awk '/^[[:space:]]*```/ { inf = !inf; next } !inf { print }' "$ROOT/$f" \
      | sed -E 's/`([A-Za-z0-9_.+-]+)`/ \1 /g; s/`[^`]*`//g' | grep -ciw -- "$2" >/dev/null && return 0
  done
  return 1
}

corpus_publishes_complete_form() {   # $1 = command; true iff the inventory holds a STRICTLY
  C="$1" awk -F'\t' '               # longer RUN/BUILD form of it (a runnable complete form --
    function norm(x) { sub(/^\.\//, "", x); return x }   # a SKIP-PLACEHOLDER synopsis such as
    BEGIN { c = norm(ENVIRON["C"]); n = length(c) + 1 }    # `... --f1-mod P` does NOT count)
    ($1 == "RUN" || $1 == "BUILD") {
      f = norm($7)
      if (length(f) > n && substr(f, 1, n) == c " ") { found = 1; exit }
    }
    END { exit found ? 0 : 1 }
  ' "$INV"
}

doc_says_fails() {   # $1 = sources, $2 = command; true iff a source LINE (joined with the line
  # after it -- the verb is often hard-wrapped) quotes the command and says, right after the
  # closing backtick, that it fails. Measured 2026-09-02: SOLVE_C_CLI.md:3612 quotes the
  # pre-correction build line `gcc -O0 -fopenmp -o solve solve.c -lm -lpthread` and line 3546
  # begins "fails with 13 undefined references" -- a correction note DOCUMENTING the defect it
  # withdrew, and the lane reported the quote as a live FAIL. Counting cannot tell a defect from
  # its own correction; the verb after the backtick can. A quoted defect is then held the other
  # way round: it must STILL fail -- if it exits 0 the correction note is stale, and that is the
  # FAIL. Fenced blocks cannot carry a same-line verb, so pure-fence origins never reach here.
  local s f ln line
  for s in ${1//;/ }; do
    f="${s%%:*}"; ln="${s##*:}"
    [ -f "$ROOT/$f" ] || continue
    case "$ln" in ''|*[!0-9]*) continue ;; esac
    line="$(sed -n "${ln},$(( ln + 1 ))p" "$ROOT/$f" | tr '\n' ' ')"
    CMD="$2" LINE="$line" python3 - <<'PY' && return 0
import os, re, sys
cmd, line = os.environ['CMD'], os.environ['LINE']
# Present-tense claims about the command only. "failed"/"did not" narrate a past run over some
# input (CRITIQUE.md:105 "`gzip -t` failed with ..." is a story about four truncated files, not
# a claim that `gzip -t` fails) and are deliberately NOT here.
VERB = (r'\s*(fails\b|fails to\b|(does|will|would) not (link|compile|build|run|work)\b'
        r'|cannot (link|compile|build|run)\b|would fail\b|is (broken|rejected|refused)\b'
        r'|exits (with )?(nonzero|non-zero|rc ?[1-9]|[1-9]\b)|dies with\b|errors out\b'
        r'|no longer (links|compiles|runs)\b|is not (a |an )?(dispatched|recogni[sz]ed|accepted|implemented|subcommand|mode|flag|option)\b'
        r'|does not exist\b)')   # "is not dispatched" / "is not a subcommand": SOLVE_C_CLI.md:738, LARGE_SCALE_CAMPAIGNS.md:1104
norm = lambda x: re.sub(r'\s+', ' ', x).strip()
for m in re.finditer(r'`([^`]+)`', line):
    if norm(m.group(1)) == norm(cmd) and re.match(VERB, line[m.end():m.end()+48]):
        sys.exit(0)
sys.exit(1)
PY
  done
  return 1
}
last_stage_tok() {  # first token of the LAST pipeline stage, quoted spans blanked first. A
  # pipeline's exit status is its last command's, so `env | grep -c '^SOLVE_'` exiting 1 is
  # grep's documented no-match exactly as a bare `grep` is. Measured 2026-09-02: three published
  # sites whose doc says the count is 0 (SOLUTIONS_FORMAT.md:437, SOLVE_C_CLI.md:526/3319) were
  # reported FAIL(rc=1) because the grep-family rule looked only at the first token, `env`.
  local s; s="$(sed -E "s/'[^']*'/Q/g; s/\"[^\"]*\"/Q/g" <<<"$1")"
  s="${s##*|}"; s="${s#"${s%%[![:space:]]*}"}"
  printf '%s\n' "${s%% *}"
}

# ws_reset -- F05-010#21 and its rider F04-021#4 (Codex gpt-6-astra, final review). Both phases reset the
# workspace with `git checkout -q -- . 2>/dev/null; git clean ...`, so a failed checkout was masked by the clean
# that followed and nobody read the status: a tracked file an earlier step changed survived the reset and later
# verdicts were read against it. A reset now has to succeed AND leave no tracked path differing from the tree as
# given; otherwise WS_RESET_ERR is set, the chain phase stops, and the lane ends EXEC_LANE=ERROR.
WS_RESET_ERR=0
ws_reset() {
  git -C "$WS" checkout -q -- . 2>/dev/null && git -C "$WS" clean -fdqx -e solve -e verify >/dev/null 2>&1 \
    && git -C "$WS" diff --quiet 2>/dev/null && return 0
  WS_RESET_ERR=1; echo "  [ERROR] workspace reset failed (git checkout/clean, or a tracked path still differs from the tree as given)"; return 1
}
# pipe_last_only FILE -- F05-010#19 (Codex gpt-6-astra, final review; rider F04-021#2). Under pipefail a status of 1
# can come from ANY stage, so the grep/diff "exit 1 = no match / differs" readings below are allowed only when the
# recorded PIPESTATUS shows every stage but the last at 0. No record (the command ended the shell itself) allows nothing.
sigpipe_only() { [ -n "$1" ] || return 1; case "$1" in *bg=*|cdfail) return 1 ;; esac   # D1102
  set -- $1; [ $# -ge 2 ] || return 1; local seen=0
  while [ $# -gt 1 ]; do case "$1" in 0) ;; 141) seen=1 ;; *) return 1 ;; esac; shift; done
  [ "$1" = 0 ] && [ "$seen" = 1 ]; }
# early_closer CMD PSREC -- Q-1159 (U6-6, Codex gpt-6-astra). sigpipe_only reads statuses only, so a producer that
# exits 141 BY ITSELF (`sh -c 'exit 141' | cat`) read as SIGPIPE. A stage's 141 is now a SIGPIPE only if SOME
# LATER stage of the last pipeline may stop reading early: any stage that is not a known FULL READER (cat, wc,
# sort, uniq, tr, cut, tee, a checksum tool, tail without -f, a grep without -q/-m/-l/-L, a sed program with no
# `q`, an awk program with no `exit`, ...). A stage this does not know keeps the status-only reading, and so does
# a pipeline it cannot split into as many stages as the record has statuses (a subshell, a function).
early_closer() {
  CMD="$1" PSREC="$2" python3 - <<'PY'
import os, re, shlex, sys
cmd, ps = os.environ['CMD'], os.environ['PSREC'].split()
try:
    # (round 2) an fd number written against its redirection (`2>/dev/null`, `2>&1`) is dropped, so it is not
    # read as an operand once the operator is split off
    lx = shlex.shlex(re.sub(r'(?<![^\s|;&(])\d+(?=[<>])', '', cmd.replace('\n', ' ; ')), posix=True, punctuation_chars=True)
    lx.whitespace_split = True
    toks = list(lx)
except ValueError:
    sys.exit(0)
last, depth = [], 0
for t in toks:
    if t in ('(', '{'): depth += 1
    elif t in (')', '}'): depth -= 1
    if depth == 0 and t in (';', '&&', '||', '&', ';;'):
        last = []; continue
    last.append(t)
stages, cur = [], []
for t in last:
    if t == '|':
        stages.append(cur); cur = []
    else:
        cur.append(t)
stages.append(cur)
if len(stages) != len(ps) or any(t in ('(', ')', '{', '}') for st in stages for t in st):
    sys.exit(0)
FULL = {'cat', 'wc', 'sort', 'uniq', 'tr', 'cut', 'paste', 'nl', 'tac', 'rev', 'tee', 'base64', 'sha256sum',
        'sha1sum', 'sha512sum', 'md5sum', 'b2sum', 'cksum', 'gzip', 'gunzip', 'zcat', 'xz', 'od', 'xxd',
        'hexdump', 'column', 'fold', 'fmt', 'expand', 'unexpand'}
# Round 2 (Codex delta #15): the reading was by basename alone. `yes | cat README.md` (cat reads its FILE, not
# the pipe, so yes's SIGPIPE is real) became a FAIL; `... | env cat` stayed a PASS (env unknown); `sed -n -e1p
# -e1q` quits but its -e script was skipped as an option. A stage is a full reader of the PIPE only if, after
# prefix wrappers (env, nice, stdbuf, timeout, command, exec, time, nohup) and redirections are removed, it has
# no `<` input redirection and no FILE operand (tr and tee always read the pipe), and its programs (sed -e/-f,
# awk -f, grep -e/-f) are known: a `-f` program file is unknown, so that stage keeps the status-only reading.
_WRAP = {'env': ('-u', '-C', '-S', '--unset', '--chdir'), 'nice': ('-n', '--adjustment'), 'stdbuf': ('-i', '-o', '-e'),
         'timeout': ('-s', '-k', '--signal', '--kill-after'), 'command': (), 'exec': ('-a',), 'time': ('-f', '-o'),
         'nohup': ()}
_ARGOPT = {'sort': '-k -t -o -S -T --key --field-separator --output --buffer-size --temporary-directory',
           'cut': '-d -f -b -c --delimiter --fields --bytes --characters', 'uniq': '-f -s -w', 'paste': '-d',
           'nl': '-b -d -f -h -i -l -n -s -v -w', 'tac': '-s', 'base64': '-w', 'od': '-A -j -N -S -t -w',
           'xxd': '-c -g -l -s -o', 'hexdump': '-e -f -n -s', 'column': '-s -c -t -o', 'fold': '-w', 'fmt': '-w',
           'expand': '-t', 'unexpand': '-t', 'tail': '-n -c -s --lines --bytes --sleep-interval',
           'grep': '-e -f -m -A -B -C -d -D --regexp --file --max-count', 'sed': '-e -f -l --expression --file',
           'awk': '-f -v -F'}
_PIPE_ONLY = {'tr', 'tee'}
def _operands(b, a):
    """(operands, options) of command b with arguments a: option words, and the arguments of options that take
    one (as a separate word), are not operands; `--` ends options; a lone `-` is the pipe, not a file."""
    takes = set(_ARGOPT.get(b, '').split())
    ops, opts, i = [], [], 0
    while i < len(a):
        x = a[i]
        if x == '--':
            ops += a[i + 1:]; break
        if x.startswith('-') and x != '-':
            opts.append((x, a[i + 1] if x in takes and i + 1 < len(a) else None))
            i += 2 if x in takes else 1; continue
        ops.append(x); i += 1
    return ops, opts
# Round 3 (Codex Q1159 R2 #18, #19): (#18) `<&0` re-reads the pipe and a `-` operand is the pipe, so `cat <&0`
# and `cat README.md -` read the whole pipe (they were "not readers", so a real 141 before them PASSed); (#19)
# od -N, xxd -l / -len, hexdump -n and head-like byte limits stop early, and a bundled sed option (`-ne1q`) can
# carry the -e program, so those stages are no longer FULL readers (their SIGPIPE was a FAIL).
_LIMIT = {'od': ('-N', '--read-bytes'), 'xxd': ('-l', '-len'), 'hexdump': ('-n', '--length')}
def _limited(b, opts):
    for o, _v in opts:
        for lim in _LIMIT.get(b, ()):
            if o == lim or o.startswith(lim + '=') or (len(lim) == 2 and o.startswith(lim) and len(o) > 2):
                return True
    return False
def full_reader(st):
    w, i = [], 0
    while i < len(st):                 # redirections: `<`-type means stdin is not the pipe
        x = st[i]
        if x and all(ch in '<>&' for ch in x):
            if x == '<&' and i + 1 < len(st) and st[i + 1] == '0':
                i += 2; continue       # `<&0`: stdin stays the pipe
            if '<' in x: return False
            i += 2; continue
        w.append(x); i += 1
    while True:
        while w and re.match(r'^[A-Za-z_][A-Za-z0-9_]*=', w[0]):
            w = w[1:]
        if not w: return False
        b0 = os.path.basename(w[0])
        if b0 not in _WRAP: break
        takes, j = _WRAP[b0], 1
        while j < len(w) and (w[j].startswith('-') or (b0 == 'env' and re.match(r'^[A-Za-z_][A-Za-z0-9_]*=', w[j]))):
            j += 2 if w[j] in takes else 1
        if b0 == 'timeout' and j < len(w):
            j += 1                     # the DURATION
        w = w[j:]
    b, a = os.path.basename(w[0]), w[1:]
    if b in ('egrep', 'fgrep'): b = 'grep'
    if b == 'gsed': b = 'sed'
    if b in ('gawk', 'mawk', 'nawk'): b = 'awk'
    if b in _PIPE_ONLY: return True
    ops, opts = _operands(b, a)
    if b in FULL:
        if _limited(b, opts):
            return False
        return not ops or '-' in ops
    if b == 'tail':
        return not any(re.match(r'^-[A-Za-z]*[fF]', o) or o.startswith('--follow') for o, _ in opts) \
               and not [x for x in ops if x != '-']
    if b == 'grep':
        if any(re.match(r'^-[A-Za-z]*[qlLm]', o) or o.split('=')[0] in ('--quiet', '--silent', '--max-count',
               '--files-with-matches', '--files-without-match') for o, _ in opts):
            return False
        named = any(o in ('-e', '-f', '--regexp', '--file') or re.match(r'^-[ef].', o) or o.startswith(('--regexp=', '--file='))
                    for o, _ in opts)
        files = ops if named else ops[1:]
        return not files or '-' in files
    if b == 'sed':
        progs = []
        for o, v in opts:
            if o in ('-f', '--file') or o.startswith('--file='): return False
            if o in ('-e', '--expression'): progs.append(v or ''); continue
            if o.startswith('--expression='): progs.append(o.split('=', 1)[1]); continue
            if o.startswith('--'): continue
            for j, ch in enumerate(o[1:], 1):    # a bundle (`-ne1q`): e takes the rest, f is a program file
                if ch == 'f': return False
                if ch == 'e':
                    if j + 1 < len(o):
                        progs.append(o[j + 1:])
                    elif v is not None:
                        progs.append(v)
                    elif ops:                    # `-ne PROG`: the bundle's e takes the next word
                        progs.append(ops[0]); ops = ops[1:]
                    else:
                        progs.append('')
                    break
        files = ops if progs else ops[1:]
        if not progs: progs = ops[:1]
        if files and '-' not in files: return False
        return not any(re.search(r'(?:^|[\d$/;{}\s])[qQ]', x) for x in progs)
    if b == 'awk':
        if any(o == '-f' or o.startswith('-f') for o, _ in opts): return False
        files = [x for x in ops[1:] if not re.match(r'^[A-Za-z_][A-Za-z0-9_]*=', x)]
        return (not files or '-' in files) and not any(re.search(r'\bexit\b', x) for x in ops[:1])
    return False
for k, v in enumerate(ps):
    if v == '141' and all(full_reader(st) for st in stages[k + 1:]):
        sys.exit(1)
sys.exit(0)
PY
}
pipe_last_only() { local ps; ps=$(cat -- "$1" 2>/dev/null) || return 1; [ -n "$ps" ] || return 1
  case "$ps" in *bg=*|cdfail) return 1 ;; esac   # Q-1159 (U6-2): a failed background job is never a no-match
  set -- $ps; [ $# -ge 1 ] || return 1; while [ $# -gt 1 ]; do [ "$1" = 0 ] || return 1; shift; done; return 0; }
run_one() {  # $1=class $2=gating $3=ctx $4=cwd $5=origins $6=sources $7=command
  local cls="$1" gat="$2" ctx="$3" cwd="$4" org="$5" src="$6" cmd="$7"
  local budget="${CHAIN_BUDGET:-$BUDGET}"; [ "$cls" = "BUILD" ] && budget="$BUILD_BUDGET"   # Q-435: a chain step gets what is LEFT of its block's budget
  local log
  if [ "${CHAIN_MODE:-0}" = "1" ]; then CIDX=$((CIDX+1)); log="$LOGDIR/c$(printf '%03d' "$CIDX").log"   # EXEC_LANE_RUN stays the per-command count
  else IDX=$((IDX+1)); log="$LOGDIR/$(printf '%03d' "$IDX").log"; fi
  # A multi-line quoted program travels through the inventory with its newlines as \x1e (one TSV
  # row per command); restore them for execution and show them as a visible mark in reports.
  local execmd="${cmd//$'\x1e'/$'\n'}" show="${cmd//$'\x1e'/ ⏎ }"
  local asdoc="$execmd"   # the command AS THE DOC WROTE IT -- before the ./ prefix below, which is
                          # what the documented-failure lookup must match (measured 2026-09-02:
                          # `solve --extended-selftest` vs the doc's span, missed on the first run)
  case "$execmd" in solve\ *|solve) execmd="./$execmd" ;; verify\ *|verify) execmd="./$execmd" ;; esac
  # Q-435 OUT-OF-WORKSPACE QUARANTINE. `git clean` resets only the workspace, so a command that names
  # /tmp/X read whatever a PREVIOUS run (of this lane, or of a person reproducing the doc) had left
  # there: reports/evidence/f5's `diff f5_modec_fiber.out /tmp/f5_modec_fiber_rerun.out` printed PASS
  # with the producer never run, as long as a stale copy existed. Every /tmp/ path a command names is
  # redirected into $WS/.lane_tmp/, which starts empty and is cleaned with the workspace, so the only
  # /tmp file a command can see is one this run's own producer wrote. The doc's text ($asdoc, $show)
  # is unchanged; only the executed form is.
  mkdir -p "$WS/.lane_tmp"
  execmd="$(sed -E "s#(^|[[:space:]\"'=>(:])/tmp/#\1$WS/.lane_tmp/#g" <<<"$execmd")"
  # A failed link UNLINKS its output (ld's default). Measured 2026-09-02 on the full lane: BUILD
  # `gcc -O0 -fopenmp -o solve solve.c -lm -lpthread` (SOLVE_C_CLI.md:3612, a quoted pre-fix line)
  # failed as documented and took the `solve` that BUILD 17 had just built with it; 167 RUN
  # commands then reported SKIP-MISSING-INPUT and `./solve --selftest` never ran. Keep the
  # previous output of a build line's `-o` target and put it back if the failed build removed it.
  local bout="" bkeep="" restored=""
  if [ "$cls" = "BUILD" ]; then
    bout="$(grep -oE -- '(^| )-o +[^ ]+' <<<"$execmd" | head -1 | sed -E 's/^ ?-o +//')"
    if [ -n "$bout" ] && [ -f "$WS/$cwd/$bout" ]; then bkeep="$LOGDIR/keep.$IDX"; cp -p "$WS/$cwd/$bout" "$bkeep"; fi
  fi
  { echo "# src: $src"; echo "# cwd: $cwd  origins: $org  gating: $gat"; echo "# cmd: $show"; } > "$log"
  local t0=$SECONDS
  # Q-649: WITHOUT pipefail a pipeline reports only its LAST stage, so `bash -c 'kill -SEGV $$'
  # | sha256sum` returned rc 0 and was recorded PASS -- a crashing producer was invisible.
  # pipefail is PAIRED with the rc-141 rule in the outcome ladder below; on its own it would
  # manufacture FAILs on every published row that pipes into an early-closing consumer.
  PRE_BG=${!:-}; LAUNCHING=1   # Q-457: lets the trap find a child whose PID was not yet recorded
  # Codex F09-A03#8 (FV2 D1101): the launcher's own `cd` failure exits 97, which the expected-failure
  # rule below read as "fails as documented"; it now writes `cdfail` where the PIPESTATUS record goes,
  # and that status is classified before any other rule. Codex F05-010#21 (FV2 D1117): a documented
  # `cmd &` returned at once and its failure was never seen; every background job is now waited for,
  # and a failing one makes the step's status (its rc is appended to the record as `bg=<rc>`).
  # Q-1159 (U6-1, Codex gpt-6-astra): `jobs -p` no longer lists a job that has already ENDED (`cmd & sleep 1`),
  # so its failure was lost. A DEBUG trap records every new `$!` while the command runs, and each recorded PID
  # (and any job still listed), once each, is waited for with plain `wait PID`, which on every bash returns the
  # saved status of an ended child. Round 2 (U6-1 still OPEN in the Codex delta review): the first fix used
  # `wait -p VAR PID` and trusted VAR, but bash 5.1.16 leaves VAR unset for an explicit PID (5.2 sets it), so
  # on 5.1 every failure was dropped, including the still-running ones the D1117 code caught. No version test
  # and no `wait -p` now. The one ambiguous status is 127: it is read as "not our child / already reaped"
  # (`cmd & wait`) only when `wait` itself printed a diagnostic into wt.<IDX>. A child that really exits 127
  # prints nothing there (its stderr is the log, not that redirect), so its 127 is kept. No message text match.
  rm -f "$LOGDIR/ps.$IDX"; setsid bash -c "set -o pipefail; ulimit -S -s 8192 2>/dev/null; cd '$WS/$cwd' || { echo cdfail > '$LOGDIR/ps.$IDX'; exit 97; }; __lb=; __bgs=(); trap '[ \"\$!\" = \"\$__lb\" ] || { __lb=\$!; __bgs+=(\"\$!\"); }' DEBUG; $execmd
__ps=(\"\${PIPESTATUS[@]}\"); trap - DEBUG CHLD; __bg=0; __seen=' '; for __j in \"\${__bgs[@]}\" \$(jobs -p); do case \"\$__seen\" in *\" \$__j \"*) continue ;; esac; __seen=\"\$__seen\$__j \"; wait \"\$__j\" 2>'$LOGDIR/wt.$IDX'; __s=\$?; [ \"\$__s\" = 127 ] && [ -s '$LOGDIR/wt.$IDX' ] && continue; [ \"\$__s\" = 0 ] || __bg=\$__s; done; rm -f '$LOGDIR/wt.$IDX'; echo \"\${__ps[*]}\" > '$LOGDIR/ps.$IDX'; [ \"\$__bg\" = 0 ] || echo \"bg=\$__bg\" >> '$LOGDIR/ps.$IDX'; __r=0; for __x in \"\${__ps[@]}\"; do [ \"\$__x\" = 0 ] || __r=\$__x; done; [ \"\$__r\" = 0 ] && __r=\$__bg; exit \$__r" \
    </dev/null >>"$log" 2>&1 &
  local pid=$!; CUR_PGID=$pid; LAUNCHING=0   # setsid made $pid its own process-group leader (Q-457)
  local i=0 killed=0
  while [ $i -lt $((budget*10)) ]; do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1; i=$((i+1))
  done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -- -"$pid" 2>/dev/null; sleep 2; kill -KILL -- -"$pid" 2>/dev/null; killed=1
  fi
  wait "$pid" 2>/dev/null; local rc=$?; CUR_PGID=""
  [ $killed -eq 1 ] && rc=124
  local dt=$((SECONDS-t0))
  if [ -n "$bkeep" ] && [ $rc -ne 0 ] && [ ! -e "$WS/$cwd/$bout" ]; then
    cp -p "$bkeep" "$WS/$cwd/$bout"
    restored=" [restored $bout: the failed link unlinked it; the previous successful build is kept for the RUN phase]"
  fi
  [ -n "$bkeep" ] && rm -f "$bkeep"
  # Codex F05-010#19 / F05-016#2 (FV2 D1100, D1104): $out was a tail of the WHOLE log, whose first
  # three lines are this harness's own header (`# src`, `# cwd`, `# cmd: <the command>`), so a
  # diagnostic-shaped word in the documented command (SOLVE_ALLOW_SLOW_IOPS, `ulimit`) could turn a
  # real failure into a SKIP. Only the process's own output is classified.
  local out; out="$(tail -n +4 "$log" | tail -c 4000)"
  local ref; ref=$(grep -oE "see /[^ )]+\.log" <<<"$out" | head -1 | cut -d" " -f2)
  if [ -n "$ref" ] && [ -f "$ref" ]; then out="$out
$(tail -c 2000 "$ref")"; fi
  local outcome="" docfail=0 lst
  lst="$(last_stage_tok "$execmd")"
  if [ "$org" != "fence" ] && doc_says_fails "$src" "$asdoc"; then docfail=1; fi
  local psrec; psrec="$(cat -- "$LOGDIR/ps.$IDX" 2>/dev/null)" || psrec=""
  if   [ $rc -eq 97 ] && [ "$psrec" = cdfail ]; then outcome="FAIL(launcher: cd into the step's working directory '$cwd' failed; the command never ran)"
  elif [ $docfail -eq 1 ] && [ $rc -ne 0 ]; then outcome="PASS(fails as the source line says it does — a quoted, withdrawn defect, rc=$rc)"
  elif [ $docfail -eq 1 ]; then outcome="FAIL(the source line says this command fails, but it exited 0 — the correction note is stale)"
  elif [ $rc -eq 0 ];   then outcome="PASS"
  # Q-649, the other half of `set -o pipefail` above. A pipeline whose CONSUMER closes early
  # (`| head -1`, `| grep -q`) SIGPIPEs its producer, and pipefail then surfaces 141 for what is
  # the documented, intended behaviour of the published line. Measured on the live inventory:
  # 55 RUN rows contain a pipe and 7 pipe into head/grep -q, so without this rule pipefail turns
  # working rows into FAILs. The `|` test is what keeps it narrow -- a bare `kill -PIPE $$` with
  # no pipeline still FAILs (verified).
  # Codex F04-021#3 / F05-010#18 (FV2 D1102): any 141 used to PASS when the text held a `|`, though
  # the launcher's rc is the LAST non-zero stage (`false | yes | head -1` records "1 141 0" -> 141), and
  # a literal `|` in a string got the same exemption. The PIPESTATUS record must show a final stage of
  # 0 and every other stage 0 or 141.
  elif [ $rc -eq 141 ] && sigpipe_only "$psrec" && early_closer "$execmd" "$psrec"; then   # Q-1159 (U6-6)
    outcome="PASS(exit 141 = SIGPIPE — a later pipeline stage closed early, e.g. head/grep -q)"
  elif [ $rc -eq 1 ] && grep -qxE 'grep|egrep|fgrep|pgrep' <<<"$lst" && ! grep -qiE "error|usage" <<<"$out" && pipe_last_only "$LOGDIR/ps.$IDX"; then
    outcome="PASS(exit 1 = no-match — documented result, not an error)"
  elif [ $rc -eq 1 ] && grep -qxE 'diff|cmp' <<<"$lst" && ! grep -qiE "error|usage|no such file" <<<"$out" && pipe_last_only "$LOGDIR/ps.$IDX"; then
    local dctx; dctx="$(doc_context "$src")"
    if grep -qiE "identical|byte-for-byte|byte-exact|no output|empty|no difference|should match|must match|same bytes|no diff|exits? 0|exit status 0|prints nothing" <<<"$dctx"; then
      outcome="FAIL(diff/cmp exit 1 = the inputs DIFFER, and the source doc says they must be identical)"
    elif grep -qiE "differ|delta|what changed|the change" <<<"$dctx"; then
      outcome="PASS(exit 1 = differs — the source doc states the inputs differ)"
    else
      outcome="SKIP-DIFF-UNSTATED(diff/cmp exit 1 = differs; the source doc states no expected outcome)"
      NDIFFU=$((NDIFFU+1))
      DIFF_LINES="$DIFF_LINES  $src  $show"$'\n'
    fi
  elif [ $rc -eq 139 ] || grep -q "Segmentation fault" <<<"$out"; then outcome="FAIL(SIGSEGV)"
  elif [ $rc -eq 124 ]; then outcome="SKIP-BUDGET(>${budget}s, killed — expensive, no verdict)"
  elif [ $rc -eq 137 ]; then
    if grep -qiE "out of memory|cannot allocate|bad_alloc|oom" <<<"$out"
    then outcome="SKIP-RESOURCE(SIGKILL+alloc msg — host, not claim)"
    else outcome="SKIP-BUDGET(SIGKILL at ${budget}s — expensive or OOM, no verdict)"; fi
  elif [ $rc -eq 127 ]; then
    if grep -qi "no such file" <<<"$out"; then
      if [ "$cls" = "BUILD" ]; then
        outcome="FAIL(build: a source/header/tool the compile line names does not exist)"; NBLDMISS=$((NBLDMISS+1))
      else outcome="SKIP-MISSING-INPUT"; fi
    else outcome="SKIP-MISSING-TOOL"; fi
  elif grep -qE "ModuleNotFoundError|No module named" <<<"$out"; then
    local mod; mod="$(grep -oE "No module named '?[A-Za-z0-9_.]+" <<<"$out" | head -1 | sed -E "s/^No module named '?//; s/\..*$//")"
    if [ -n "$mod" ] && doc_states_prereq "$src" "$mod"; then
      outcome="SKIP-MISSING-TOOL(python module '$mod' absent on this host; the source doc names it)"
    else
      outcome="FAIL(undocumented dependency: python module '${mod:-?}' is required and the source doc never names it)"
      NUNDOC=$((NUNDOC+1))
    fi
  elif grep -qE "command not found|not found on PATH" <<<"$out"; then
    outcome="SKIP-MISSING-TOOL"
  # Q-649: :754 writes `# cmd: <the command>` into the log and $out is a tail of that log, so a
  # command whose own text contains `ulimit` satisfied this refusal check from its HEADER alone
  # -- a real `ulimit -s unlimited; python3 -c 'raise'` failure matched here and was graded as a
  # refusal instead of the FAIL it was. Strip the harness's own header lines first.
  # `grep -c`, NOT `grep -v ... | grep -q`: under the `set -o pipefail` at the top of this file
  # grep -q exits at the first match, the upstream grep takes SIGPIPE, and the pipeline returns
  # 141 -- which an `elif` reads as NO MATCH. That is fail-open ledger instance 24.
  # Codex F05-010#20 (FV2 D1103): any output line naming the bare word "ulimit" (a NameError, a usage
  # note) read as the engine's documented stack refusal. The refusal is solve.c's own instruction,
  # `ulimit -s unlimited` or `ulimit -s <N>` (solve.c's stack preflight), so that is what must appear.
  # Q-1159 (U6-5, Codex gpt-6-astra): and it must appear AS solve.c WRITES IT -- the instruction at the start of
  # its own line (`Run: ulimit -s N`, `Re-run with:  ulimit -s unlimited`, or the bare indented line) together
  # with solve.c's statement of the limit (RLIMIT_STACK, "stack limit"). An unrelated failure that merely
  # quotes the instruction mid-line (an AssertionError message) is not the refusal.
  elif [ "$(grep -v '^# ' <<<"$out" | grep -cE "^[[:space:]]*((Re-run with|Run):[[:space:]]+)?ulimit -s (unlimited|[0-9]+)([[:space:]]|\$)")" -gt 0 ] \
       && [ "$(grep -v '^# ' <<<"$out" | grep -cE "RLIMIT_STACK|stack limit is")" -gt 0 ]; then
    if [ "$ctx" = "1" ]; then outcome="PASS(refused-as-documented: names a prereq the doc states)"
    else outcome="FAIL(refusal names a prereq the source doc does NOT state)"; fi
  elif grep -qiE "failed to allocate|cannot allocate|out of memory|bad_alloc|alloc.{0,16}fail|free disk in cwd|No space left on device" <<<"$out"; then
    outcome="SKIP-RESOURCE(allocation/disk failure — host, not claim)"
  # solve.c's disk_iops_pre_check (solve.c:4262) refuses with "ERROR: projected fsync-wait
  # ~%.1fh is %.0f%% of the estimated enum wall ~%.1fh." and main returns 31 (solve.c:49934).
  # That is a HOST verdict — this box's disk is too slow — not a verdict on the documented
  # claim, so it is a SKIP-RESOURCE exactly as an allocation failure is. Measured 2026-09-07:
  # no branch above matched it, so `solve --preflight` (SOLVE_C_CLI.md:58/:385 — a gating row,
  # and bare --preflight defaults to 560T so the IOPS probe really runs) fell through to the
  # terminal `else` and was reported FAIL(rc=31): a host refusal published as a doc defect.
  # Anchored on "projected fsync-wait", NOT on "fsync" alone -- the PASS line (solve.c:4255, `disk-IOPS pre-check PASS`)
  # also says "fsync ~x% of est enum wall ... fsync-wait vs ... est wall". SOLVE_ALLOW_SLOW_IOPS
  # is the second anchor because `out` is only the last 4000 bytes: the ERROR's first line can
  # fall outside that window while its override hint survives.
  # ORDER: this sits AFTER the allocation/disk branch above, matching solve.c's own first_fail
  # ordering -- a real out-of-space failure must still win over a slow-disk projection.
  # D1104: and only with main's refusal status 31, so a different failure whose output merely
  # mentions the override does not read as the IOPS refusal.
  # Q-1159 (U6-7, Codex gpt-6-astra): and only when every status the PIPESTATUS record holds is 0 or 31: `false |
  # <IOPS refusal>` records `1 31`, and the upstream failure is a FAIL, not a host skip (a `bg=` line fails it too).
  # Inline, not a helper: exec_lane_verdict_gate.sh runs this chain on its own. No record reads as the bare 31.
  # Round 2 (Codex delta #17): and exactly ONE status is 31: in `31 31` the other stage failed with the same
  # number on its own (`sh -c 'exit 31' | <IOPS refusal>`), which is not the refusal either.
  elif [ $rc -eq 31 ] && ! grep -qvxE '0|31' <<<"$(tr ' ' '\n' <<<"${psrec:-31}")" \
       && [ "$(tr ' ' '\n' <<<"${psrec:-31}" | grep -cx 31)" = 1 ] \
       && grep -qE "projected fsync-wait|SOLVE_ALLOW_SLOW_IOPS" <<<"$out"; then
    outcome="SKIP-RESOURCE(disk-IOPS pre-check refused — host disk too slow, not claim)"
  elif grep -qiE "no such file|cannot open|cannot read|\[Errno 2\]|no .* files found" <<<"$out"; then
    # case-insensitive since 2026-09-02: `python3 sat.py --decode model.txt plain` (SAT_CLI.md:301)
    # says "--decode 'model.txt': no such file" -- lowercase, no "or directory" -- and was FAIL(rc=1)
    if [ "$cls" = "BUILD" ]; then
      outcome="FAIL(build cannot find a source or header its compile line names — the tree does not ship what the recipe compiles)"
      NBLDMISS=$((NBLDMISS+1))
    else outcome="SKIP-MISSING-INPUT"; fi
  # Usage-error shapes, each measured on a real published fragment. Added 2026-09-02: git's
  # "switch `S' requires a value" (`git log -S`, CORRECTIONS.md:3189, rc 129), "--follow requires
  # exactly one pathspec" (`git log --follow`, CORRECTIONS.md:4994, rc 128) and sha256sum's "no
  # properly formatted ... checksum lines found" (`sha256sum -c`, CORRECTIONS.md:2390, rc 1) --
  # four inline prose mentions reported FAIL because their usage text matched no shape here.
  elif [ "$org" = "inline" ] && grep -qiE "usage|requires an argument|requires a value|requires exactly one|missing operand|no input file|invalid|unexpected end of file|stdin|no makefile found|No rule to make target|no matching criteria|no properly formatted|arguments are required|too few arguments|Try '" <<<"$out"; then
    if corpus_publishes_complete_form "$cmd"; then
      outcome="SKIP-FRAGMENT(inline mention; the corpus publishes a complete form)"
      NFRAG=$((NFRAG+1))
      FRAG_LINES="$FRAG_LINES  justified   $src  $show"$'\n'
    elif [ "$STRICT_FRAG" = "1" ] && [ "$gat" = "1" ]; then
      outcome="FAIL(incomplete invocation — the corpus publishes no complete form of this command)"
      NFRAG=$((NFRAG+1)); NFRAGU=$((NFRAGU+1))
      FRAG_LINES="$FRAG_LINES  UNJUSTIFIED $src  $show"$'\n'
    else
      outcome="SKIP-FRAGMENT(inline mention; NO complete form published — see UNJUSTIFIED below)"
      NFRAG=$((NFRAG+1))
      # NOT `[ ... ] && NFRAGU=...` as the branch's last statement: that leaves run_one
      # returning 1 for every non-gating fragment, which is a landmine for any future caller
      # that checks its status.
      if [ "$gat" = "1" ]; then NFRAGU=$((NFRAGU+1)); fi
      FRAG_LINES="$FRAG_LINES  UNJUSTIFIED $src  $show"$'\n'
    fi
  else outcome="FAIL(rc=$rc)"; fi
  if [ "${CHAIN_MODE:-0}" != "1" ]; then     # Q-435: inside a chain the state CARRIES to the next step
    ws_reset   # F05-010#21: checked; a failure sets WS_RESET_ERR and the lane ends ERROR
  fi
  outcome="$outcome$restored"
  RUN_OUTCOME="$outcome"; RUN_DT=$dt
  if [ "${CHAIN_MODE:-0}" = "1" ]; then       # chain tallies are separate, so per-command ones never move
    case "$outcome" in
      PASS*) NCP=$((NCP+1));;
      FAIL*) NCF=$((NCF+1)); NF=$((NF+1)); FAIL_LINES="${FAIL_LINES}CHAIN $outcome  $src  $show"$'\n';;
      *) NCS=$((NCS+1));;
    esac
    printf '%-4s %-52s %3ss  %s\n     src: %s  (chain step, cwd %s)\n' "c$CIDX." "$outcome" "$dt" "$show" "$src" "$cwd"
    return 0
  fi
  case "$outcome" in
    PASS*) NP=$((NP+1));;
    FAIL*) if [ "$gat" = "1" ]; then NF=$((NF+1)); else outcome="$outcome[NONGATING]"; NFN=$((NFN+1)); fi
           FAIL_LINES="$FAIL_LINES$outcome  $src  $show"$'\n';;
    SKIP-RESOURCE*) NR=$((NR+1));;
    *) NS=$((NS+1));;
  esac
  printf '%-4s %-52s %3ss  %s\n     src: %s\n' "$IDX." "$outcome" "$dt" "$show" "$src"
}

# Pre-classified skips are still PRINTED — a silent cap reads as coverage it does not have.
while IFS=$'\t' read -r cls gat ctx cwd org src cmd; do
  case "$cls" in
    SKIP-OPS)         echo "SKIP-OPS(cloud/network/privileged/destructive — never run)  $src  $cmd"; NS=$((NS+1));;
    SKIP-PLACEHOLDER) echo "SKIP-PLACEHOLDER(metavars/unset vars — not runnable verbatim)  $src  $cmd"; NS=$((NS+1));;
    FAIL-MISSING-SCRIPT)   # D1106: the published invocation names a script the tree does not ship
      echo "FAIL(missing-script: the command names a repository script that does not exist)  $src  $cmd"
      if [ "$gat" = "1" ]; then NF=$((NF+1)); else NFN=$((NFN+1)); fi
      FAIL_LINES="${FAIL_LINES}FAIL(missing-script)$([ "$gat" = 1 ] || echo '[NONGATING]')  $src  $cmd"$'\n';;
    FAIL-BG-PIPELINE)      # Q-1159 R4: a bare pipeline in the background; its upstream statuses are not kept
      echo "FAIL(bg-pipeline: a backgrounded multi-stage pipeline cannot be verified; run it in the foreground, or as one command or a group)  $src  $cmd"
      if [ "$gat" = "1" ]; then NF=$((NF+1)); else NFN=$((NFN+1)); fi
      FAIL_LINES="${FAIL_LINES}FAIL(bg-pipeline)$([ "$gat" = 1 ] || echo '[NONGATING]')  $src  $cmd"$'\n';;
  esac
done < "$INV"
echo
echo "== BUILD lines (documented compiler invocations — always run, even under --only) =="
while IFS=$'\t' read -r cls gat ctx cwd org src cmd; do
  [ "$cls" = "BUILD" ] && run_one "$cls" "$gat" "$ctx" "$cwd" "$org" "$src" "$cmd"
done < "$INV"
echo
echo "== RUN commands =="
while IFS=$'\t' read -r cls gat ctx cwd org src cmd; do
  [ "$cls" = "RUN" ] || continue
  if [ -n "$ONLY" ] && ! grep -qE "$ONLY" <<<"$cmd"; then continue; fi
  run_one "$cls" "$gat" "$ctx" "$cwd" "$org" "$src" "$cmd"
done < "$INV"

# ---------------------------------------------------------------- 3c. CHAINS (Q-435)
# CHAIN-CARRY IS A GRANT, NOT A DEFAULT (design settled 2026-09-07). Each chained block (see the
# extractor) runs in ONE workspace, in document order, its `cd` lines carrying the cwd. State passes
# from step n to a later step only while n PASSED: after any other outcome the workspace is reset and
# the rest of the block runs from the restored baseline. Before a consumer runs, every dependency it
# carries is checked:
#   - its producer did not PASS                        -> CHAINBREAK-AFTER-<producer>  (a skip, not a
#     verdict: the producer's own outcome is already reported, and it is never a PASS)
#   - the path was removed by a reset after step <r>   -> CHAINBREAK-AFTER-<r>         (a skip)
#   - its producer PASSED and the path does not exist  -> CHAINBREAK-AFTER-<producer>  GATING FAIL: the
#     block publishes a consumer of a file its own producer never writes
# Only producers and consumers run here; every other step was run by the per-command phase. This
# phase can ADD a FAIL and can never remove one: its PASS/SKIP tallies are separate tokens and the
# per-command tallies above are untouched, so a chain cannot turn a red lane green. (B) The budget is
# per BLOCK: EXEC_LANE_BUDGET x the number of steps that run, shared in order.
NCHAIN=0; NCP=0; NCF=0; NCS=0; NCB=0; CIDX=0
chain_reset() { ws_reset; }   # F05-010#21: the shared, checked reset
if [ -s "$CHAINS" ] && [ -z "$ONLY" ]; then
  echo
  echo "== CHAINED blocks (Q-435: one cwd chain per block; CHAINBREAK-AFTER-<n> = a step depends on step n's output) =="
  chain_reset
  _bid=""; declare -A COUT=(); _reset_after=0; _cd_broken=0; _left=0
  # Codex F05-010#14 residual (FV2 D1105): with no reset between them, a producer that PASSed but
  # never wrote its declared output was still credited when a TRACKED copy pre-existed, and the
  # consumer ran on the tree's bytes. Each producer's dependency paths are fingerprinted (mtime to the
  # nanosecond, size) just before it runs; a consumer whose path is unchanged since then breaks the
  # chain as a gating FAIL, exactly as a path the producer never created does.
  declare -A PDEPS=() PFP=()
  while IFS=$'\t' read -r _b _n _s _i _k _c _r _w _x _dd _cc; do
    [ "$_dd" = "-" ] && continue
    IFS=';' read -ra _dl <<<"$_dd"
    for _d in "${_dl[@]}"; do PDEPS["$_b|${_d%%:*}"]+="$_w"$'\t'"${_d#*:}"$'\n'; done
  done < "$CHAINS"
  chain_path() { case "$2" in /tmp/*) printf '%s' "$WS/.lane_tmp/${2#/tmp/}" ;; /*) printf '%s' "$2" ;; *) printf '%s' "$WS/$1/$2" ;; esac; }
  chain_fp() { stat -c '%y %s' -- "$1" 2>/dev/null || echo ABSENT; }
  while IFS=$'\t' read -r cbid cnrun csrc cidx ckind ccls crole ccwd cctx cdeps ccmd; do
    [ "$WS_RESET_ERR" = 0 ] || { echo "  [ERROR] a workspace reset failed; the remaining chained steps are not run"; break; }
    if [ "$cbid" != "$_bid" ]; then
      [ -n "$_bid" ] && chain_reset
      _bid="$cbid"; COUT=(); _reset_after=0; _cd_broken=0
      _left=$(( BUDGET * (cnrun > 0 ? cnrun : 1) )); NCHAIN=$((NCHAIN+1))
      echo "-- chain $cbid  (block budget ${_left}s, $cnrun step(s) run) --"
    fi
    cshow="${ccmd//$'\x1e'/ ⏎ }"
    if [ "$ckind" = "CD" ]; then
      if [ -d "$WS/$ccwd" ]; then COUT[$cidx]="PASS"
      else
        COUT[$cidx]="FAIL(chain: cd target does not exist)"; _cd_broken=$cidx; NCF=$((NCF+1)); NF=$((NF+1))
        FAIL_LINES="${FAIL_LINES}CHAIN FAIL(chain: cd target does not exist)  $csrc  cd $cshow"$'\n'
      fi
      printf '     step %-3s %-52s cd %s\n' "$cidx" "${COUT[$cidx]}" "$cshow"; continue
    fi
    if [ "$crole" = "-" ]; then COUT[$cidx]="UNCHAINED"; continue; fi
    if [ "$ccls" != "RUN" ]; then
      COUT[$cidx]="NOT-RUN($ccls)"; printf '     step %-3s %-52s %s\n' "$cidx" "${COUT[$cidx]}" "$cshow"; continue
    fi
    _brk=""; _brkg=0; _why=""
    [ "$_cd_broken" -gt 0 ] && { _brk=$_cd_broken; _why="the block's cd at step $_cd_broken failed"; }
    if [ -z "$_brk" ] && [ "$cdeps" != "-" ]; then
      IFS=';' read -ra _dl <<<"$cdeps"
      for _d in "${_dl[@]}"; do
        _j="${_d%%:*}"; _tok="${_d#*:}"; _o="${COUT[$_j]:-NOT-RUN}"
        case "$_o" in PASS*) ;; *) _brk=$_j; _why="step $_j did not PASS ($_o); $_tok is its output"; break ;; esac
        _p="$(chain_path "$ccwd" "$_tok")"
        # F04-021#4 residual: a reset after the producer discards its output whether or not the path
        # still EXISTS -- a tracked output is restored to the tree's bytes, not the producer's, so a
        # consumer must not run on it (a skip, as for a removed path).
        if [ "$_reset_after" -gt "$_j" ]; then
          _brk=$_reset_after; _why="$_tok was removed or restored to the tree's bytes by the reset after step $_reset_after"; break
        fi
        if [ ! -e "$_p" ]; then
          _brk=$_j; _brkg=1; _why="step $_j PASSED but never produced $_tok"
          break
        fi
        if [ -n "${PFP[$_j|$ccwd|$_tok]+x}" ] && [ "${PFP[$_j|$ccwd|$_tok]}" = "$(chain_fp "$_p")" ]; then
          _brk=$_j; _brkg=1; _why="step $_j PASSED but did not write $_tok (it is unchanged since before the step: the tree's or an earlier step's bytes)"
          break
        fi
      done
    fi
    if [ -n "$_brk" ]; then
      COUT[$cidx]="CHAINBREAK-AFTER-$_brk($_why)"
      if [ "$_brkg" = 1 ]; then
        NCF=$((NCF+1)); NF=$((NF+1)); FAIL_LINES="${FAIL_LINES}CHAIN FAIL ${COUT[$cidx]}  $csrc  $cshow"$'\n'
      else NCB=$((NCB+1)); fi
      printf '     step %-3s %s\n               %s\n' "$cidx" "${COUT[$cidx]}" "$cshow"; continue
    fi
    # The classifier's side counters belong to the per-command census; a chain re-run must not
    # count the same published line twice there.
    if [ -n "${PDEPS[$cbid|$cidx]+x}" ]; then   # D1105: fingerprint what later steps will read from this one
      while IFS=$'\t' read -r _w _t; do
        [ -n "$_t" ] && PFP["$cidx|$_w|$_t"]="$(chain_fp "$(chain_path "$_w" "$_t")")"
      done <<<"${PDEPS[$cbid|$cidx]}"
    fi
    _sv="$NDIFFU|$NFRAG|$NFRAGU|$NUNDOC|$NBLDMISS"; _svd="$DIFF_LINES"; _svf="$FRAG_LINES"
    CHAIN_MODE=1 CHAIN_BUDGET=$(( _left > 1 ? _left : 1 )) run_one RUN 1 "$cctx" "$ccwd" fence "$csrc" "$ccmd"
    IFS='|' read -r NDIFFU NFRAG NFRAGU NUNDOC NBLDMISS <<<"$_sv"; DIFF_LINES="$_svd"; FRAG_LINES="$_svf"
    _left=$(( _left - RUN_DT )); COUT[$cidx]="$RUN_OUTCOME"
    # (R) a chain step that REWRITES a tracked path is REPORTED, never refused: regenerating a
    # tracked artifact is what a reproduction recipe legitimately does (run_replicates.sh).
    _trk="$(git -C "$WS" diff --name-only 2>/dev/null | tr '\n' ' ')"
    [ -n "$_trk" ] && echo "     [note] after step $cidx the chain's workspace differs from the tree in tracked path(s): $_trk"
    case "$RUN_OUTCOME" in PASS*) ;; *) chain_reset; _reset_after=$cidx ;; esac
  done < "$CHAINS"
  chain_reset
fi
echo "EXEC_LANE_CHAINS=$NCHAIN"
echo "EXEC_LANE_CHAIN_PASS=$NCP"
echo "EXEC_LANE_CHAIN_FAIL=$NCF"
echo "EXEC_LANE_CHAIN_SKIP=$NCS"
echo "EXEC_LANE_CHAINBREAK=$NCB"

echo
echo "== MEASURED figures in reports/TR*.md (each must resolve to a RUN/BUILD command in its window) =="
cat "$MEAS_OUT"
echo "== UNBOUNDED enum invocations (--branch/--sub-branch or the bare full-enum form; never executed — running one does not return) =="
_nub=0
while IFS=$'\t' read -r cls gat ctx cwd org src cmd; do
  [ "$cls" = "FAIL-UNBOUNDED" ] || continue
  echo "FAIL(unbounded run: no SOLVE_*_LIMIT and time_limit 0 — --branch/--sub-branch or bare full enum)  $src  $cmd"
  if [ "$gat" = "1" ]; then
    NF=$((NF+1))
    FAIL_LINES="${FAIL_LINES}FAIL(unbounded run) $src  $cmd
"
    _nub=$((_nub+1))
  fi
done < "$INV"
echo "EXEC_LANE_UNBOUNDED=$_nub"
echo

# An unresolved MEASURED figure is a gating FAIL: the TR's own header promised the command.
if [ "$NMEAS_UNRES" -gt 0 ]; then
  NF=$((NF+NMEAS_UNRES))
  FAIL_LINES="$FAIL_LINES$(grep '^MEASURED-UNRESOLVED' "$MEAS_OUT" | sed 's/^/FAIL(MEASURED figure resolves to no runnable command)  /')"$'\n'
fi

# ---------------------------------------------------------------- 4. VERDICT
echo
echo "== SUMMARY =="
[ -n "$FAIL_LINES" ] && { echo "FAILURES:"; printf '%s' "$FAIL_LINES"; echo; }
[ -n "$DIFF_LINES" ] && {
  echo "DIFF/CMP RESULTS THE DOCS DO NOT INTERPRET (skips, not verdicts — the command exited 1 = the"
  echo "inputs differ, and nothing within +-3 lines of the source site says whether that is expected):"
  printf '%s' "$DIFF_LINES"; echo
}
# A skip is not a verdict, but an INVISIBLE skip reads as coverage. Row 27's defect lived here.
[ -n "$FRAG_LINES" ] && {
  echo "INCOMPLETE PUBLISHED INVOCATIONS (skips, not verdicts — commands the docs publish that"
  echo "did not run; UNJUSTIFIED = the corpus publishes no complete form anywhere, so the only"
  echo "invocation a reader has is this one. Re-run with EXEC_LANE_STRICT_FRAGMENT=1 to gate them):"
  printf '%s' "$FRAG_LINES"; echo
}
echo "EXEC_LANE_EXTRACTED=$N_EXTRACTED"
echo "EXEC_LANE_RUN=$IDX"
echo "EXEC_LANE_PASS=$NP"
echo "EXEC_LANE_FAIL=$NF"
echo "EXEC_LANE_FAIL_NONGATING=$NFN"
echo "EXEC_LANE_SKIP=$((NS+NR))"
echo "EXEC_LANE_FRAGMENT=$NFRAG"
echo "EXEC_LANE_FRAGMENT_UNJUSTIFIED=$NFRAGU"
echo "EXEC_LANE_UNDOC_DEP=$NUNDOC"
echo "EXEC_LANE_DIFF_UNSTATED=$NDIFFU"
echo "EXEC_LANE_BUILD_MISSING_SOURCE=$NBLDMISS"
grep '^EXEC_LANE_MEASURED_' "$MEAS_OUT"
if [ -n "$ONLY" ]; then echo "EXEC_LANE_SCOPE=PARTIAL"; else echo "EXEC_LANE_SCOPE=FULL"; fi
if [ "${EXEC_LANE_KEEP:-0}" != "1" ]; then rm -rf "$WS"; else echo "workspace kept: $WS"; fi
rm -f "$INV" "$HELP" "$CHAINS" "$MEAS_OUT"
if [ "$WS_RESET_ERR" != 0 ]; then echo "EXEC_LANE_ERROR=workspace-reset-failed"; echo "EXEC_LANE=ERROR"; exit 1; fi   # F05-010#21
if [ "$NF" -gt 0 ]; then echo "EXEC_LANE=FAIL"; exit 1; else echo "EXEC_LANE=PASS"; exit 0; fi
