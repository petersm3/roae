#!/usr/bin/env bash
# cli_doc_to_code_gate.sh — every long flag a CLI doc names must be declared by the program it documents,
# or have a pinned row in scripts/cli_doc_to_code_rows.tsv.
#
# WHY (Q-1329). GATE 2 (`doc_gates.sh cli`) compares code to doc only: every long flag that roae.py,
# solve.py, solve.c, sat.py, verify.py (and, with Q-1329 part A, verify.c) declare must appear in its CLI
# doc (`comm -23`, code minus doc). The other direction was never checked: a flag removed from the code
# but still documented stayed green, and a reader following the doc got an "unknown option" error.
# This is that direction, built as the inverse of GATE 2 on GATE 2's own sets.
#
# SCOPE: THE SIX PROGRAMS GATE 2 PAIRS, AND NOTHING ELSE. This leg reads the code of no other file. It
# compares two sets per doc and checks the table against the six programs' declared sets.
#
# OWN SIDE. For each doc, OWN is the set of flags its program(s) DECLARE, read by GATE 2's own extractor
# `_cli_flags <mode> <program> code` (scripts/doc_gates.d/10_numbers_cli_citations.sh; py mode: the
# string arguments of every `.add_argument(...)` call; c mode: every string literal that is a long flag
# or begins one with `=`). Its text is taken from that module at run time, so the two legs cannot drift
# apart. "Declared" is GATE 2's definition, not a reading of the program's argument handling. In py mode a
# flag that is only named in a message, a usage string or a comment is not OWN. In c mode (solve.c, sat.py,
# verify.c) ANY double-quoted literal that is exactly the flag, or begins with it and `=`, makes it OWN: a
# usage or lookup-table entry, an argv array, a message that begins "--x=. A comment does not. A longer
# string that mentions the flag does not either, unless the mention is itself such a quoted run inside it
# (in C an escaped \"--x=, in sat.py a "--x" inside a single-quoted string); measured at 3314569f, no flag
# is declared that way. GATE 2's c mode reads names of lower-case letters, digits and hyphens only; the
# doc side also reads an underscore, so a c-mode flag with an underscore in its name would read as not
# declared (measured at 3314569f: no program and no doc has such a name).
#
# DOC SIDE. Every `--name` token in the doc (GATE 2's doc-side pattern), family prefixes such as `--kc-`
# included: a prefix is covered like any other token (solve.c declares the literal "--kc-" for its
# prefix test; the others have NOTFLAG rows).
# A token inside a dated correction marker counts like any other: a reader reads the marker, and a flag it
# names must exist. A row can rest on marker text alone (measured on the tree this leg landed on: four do).
# The marker inventory (scripts/correction_marker_inventory.sh) records each such marker as class 3 for
# GATE 2: the row is removed in the commit that moves the marker out of the page.
#
# THE RULE. A doc token not in OWN must have exactly one row (doc, token) in the table, of one of four
# kinds. Two kinds are CHECKED against the programs, two are PINNED statements that a person reviewed:
#   OTHER <program>  the token is a flag of another of the six programs. <program> is one of the six names,
#                    spelled exactly, and not one of the doc's own. Checked: <program> DECLARES the token.
#   ARGV <program>   the doc's own py-mode <program> reads the token from argv without a declaration that
#                    _cli_flags reads (solve.py's `if "--kc-class-swap-detect" in sys.argv[1:]`). Checked:
#                    <program> is one of the doc's own, GATE 2 reads it in py mode, and its syntax tree
#                    holds a string constant EQUAL to the token (Python's own parser, on the file's bytes,
#                    so a source-encoding line counts; a mention inside a longer string is not one).
#   SCRIPT <file>    PINNED: the token is a flag of <file>, a script outside the six programs. Checked only
#                    that <file> is a plainly spelled relative path of an existing .py, .c or .sh file that
#                    is not one of the six programs. WHETHER THE SCRIPT STILL HAS THE FLAG IS NOT CHECKED.
#   NOTFLAG <why>    PINNED: the token is no file's flag: a section label, a placeholder, a misspelling
#                    shown as a refused example, another tool's option, a flag built by a loop that no token
#                    search can see. Checked: none of the six programs declares it. The reason is not checked.
# STALE ROWS FAIL BOTH WAYS: a row whose token the doc no longer names, and a row whose token OWN now
# declares. A malformed or duplicate row, or a row for a doc this gate does not read, is a FAIL. Only an
# empty line and a line that starts with `#` are skipped; a line of spaces or tabs is a malformed row.
# A row is an exception a person wrote and a reviewer read. The leg guarantees that the set of documented
# tokens outside OWN is exactly the set of rows; it does not guarantee that a SCRIPT or NOTFLAG row is true.
#
# THE DIRECTION OF FAILURE. The comparison is doc minus code, so WIDENING THE CODE SIDE (reading more
# files, a looser token rule) SUPPRESSES findings. That is why this leg reads no code text: a rule that
# accepts a token found anywhere in the text of the program or of a file the doc names keeps passing a
# removed flag whenever a message or a script still names it (measured 2026-12-24 at 3314569f: 173 of the
# 500 documented flags that the programs declare are also named in a file the doc names).
#
# POSITIVE CONTROL, EVERY RUN, ONE PER DOC. A documented OWN flag that exactly one of the doc's programs
# declares and that has no row is removed from a temporary copy of that program (its exact literals are
# renamed), `_cli_flags` is re-run on the copy through the same function the live comparison uses
# (`own_set`), the flag must be gone from OWN, and the comparison must report it. A flag whose literals
# cannot all be renamed that way (a second declaration written as adjacent literals) is skipped and the
# next candidate is tried, up to 8. No usable candidate, or a removal that is not reported, is an ERROR.
# The control shows that a removed declaration is reported. It does not show that OWN is not widened in
# some other way; the test class plants those cases. FLOORS: the doc-side token count per doc is floored
# (set under the 2026-12-24 measurement), so an extractor that reads nothing ERRORs rather than passing.
#
# NOT CHECKED, stated: short options (`-k`) and positional arguments; flags shown only inside an image;
# whether a flag belongs to the program the SENTENCE names; whether a SCRIPT row's file still has the flag;
# whether the doc names that file. A token declared by any of a doc's own programs satisfies it anywhere
# on the page (VERIFY.md has two: verify.py and verify.c both declare 2 of the same names), and a row
# covers its token everywhere on that page.
# THE READ SITE IS NOT CHECKED, only the declaration as _cli_flags reads it. In c mode a flag whose argv
# test is removed stays OWN while any other literal of it that c mode reads is left: sat.py's `--f1-pairs`
# stays declared by its _APPLIES table when the three lines that read it go (tests.py pins this case as a
# known limit). Size, measured 2026-12-24 at 3314569f as documented declared flags with two or more literals
# that c mode reads in their program's code text (an upper bound): sat.py 16 of 16, solve.c 60 of 187,
# verify.c 3 of 49. In py mode the same holds per call: a flag dropped from one `.add_argument` call and
# kept in another stays declared (two or more calls: solve.py 1 of 138, roae.py 0 of 59, verify.py 0 of 53).
# An ARGV row is satisfied by any string constant equal to the token, wherever it stands in the program.
#
# VERDICT (whole line; read it with `grep -qx`): CLI_DOC_TO_CODE=PASS | FAIL | ERROR.
# Exit status: 0 PASS, 1 FAIL, 2 ERROR. PASS is printed only on positive evidence: the checker exited 0,
# printed no ERROR line and exactly one RESULT line, and that line is RESULT PASS. Everything else that is
# not a clean RESULT FAIL is ERROR. The verdict is read in the shell itself, by `case` alone (no helper
# program and no `[` test), and the script ends in ERROR unless a `case` arm chose PASS or FAIL, so a
# helper that is missing, killed or cannot start cannot turn a measured failure into a PASS.
# TRUSTED, not checked: bash, python3 and awk themselves, and the text of GATE 2's module and of the two
# files it sources. A helper that answers wrongly in the right form is believed: a python3 that prints
# RESULT PASS, a sourced file that prints a flag name or changes the extractor's arguments, a second
# definition of _cli_flags in the module (the first block that starts `  _cli_flags() {` is the one taken).
# "The right form" is judged on the checker's output as this shell holds it: bash drops NUL bytes, the
# error stream is merged in, and patterns match under the shell options the script inherits. A python3
# that is replaced can use each of these, and it could as well print RESULT PASS outright.
# THE TREE MUST NOT CHANGE DURING A RUN. A program is read more than once (its declared set, an ARGV
# row's parse, the control's copy), and a file replaced between two reads is not noticed.
# Runs from the repository root, or from any directory holding the same relative paths (that is how its
# red test runs on an overlay tree). Wired into `doc_gates.sh cli` (GATE 2) as its doc-to-code leg.
set -uo pipefail

MOD=scripts/doc_gates.d/10_numbers_cli_citations.sh
for f in scripts/doc_gates.d/word_match.sh scripts/doc_gates.d/src_parse.sh "$MOD" scripts/cli_doc_to_code_rows.tsv; do
  if [ ! -r "$f" ]; then
    echo "  [FAIL] $f missing or unreadable -- the doc-to-code leg checked NOTHING"
    echo "CLI_DOC_TO_CODE=ERROR"; exit 2
  fi
done
# GATE 2's extractor, verbatim from its module: from `  _cli_flags() {` to the first line that is `  }`.
# awk's own exit status is read: an awk that fails is not believed, whatever it printed.
CLIDOC_CLIFLAGS_DEF=$(awk '/^  _cli_flags\(\) \{$/{p=1} p{print} p&&/^  \}$/{exit}' "$MOD") || CLIDOC_CLIFLAGS_DEF=""
case "$CLIDOC_CLIFLAGS_DEF" in
  "  _cli_flags() {"*$'\n'"  }") ;;
  *) echo "  [FAIL] could not take _cli_flags from $MOD -- the doc-to-code leg checked NOTHING"
     echo "CLI_DOC_TO_CODE=ERROR"; exit 2;;
esac
export CLIDOC_CLIFLAGS_DEF
ctl_dir=$(mktemp -d "${TMPDIR:-/tmp}/clidoc_ctl.XXXXXX") || {
  echo "  [FAIL] mktemp failed -- the doc-to-code leg checked NOTHING"; echo "CLI_DOC_TO_CODE=ERROR"; exit 2; }
trap 'rm -rf -- "$ctl_dir"' EXIT

# The interpreter's own exit status is read: a child that printed RESULT PASS and was then killed must not
# become a PASS (the CLI_DECL_METADATA lesson, Codex F05-012#1). The checker's text reaches python3 as a
# here-document of this shell, with no helper program in between.
out=$(python3 - "$ctl_dir" 2>&1 <<'CLIDOC_PY'
import ast, os, re, subprocess, sys

PAIRS = [("documentation/ROAE_PY_CLI.md", [("roae.py", "py")]),
         ("documentation/SOLVE_PY_CLI.md", [("solve.py", "py")]),
         ("documentation/SOLVE_C_CLI.md", [("solve.c", "c")]),
         ("documentation/SAT_CLI.md", [("sat.py", "c")]),
         ("documentation/VERIFY.md", [("verify.py", "py"), ("verify.c", "c")])]
# The six programs GATE 2 pairs, each with the extractor mode GATE 2 uses for it.
PROGRAMS = {p: m for _, ps in PAIRS for p, m in ps}
ROWS = "scripts/cli_doc_to_code_rows.tsv"
CTL_DIR = sys.argv[1]   # the wrapper's temporary directory for the positive controls' program copies
DOCFLAG = re.compile(r"--[a-z0-9][a-z0-9_-]*")
# Doc-side floors (measured 2026-12-24 at 3314569f: 63 / 189 / 228 / 66 / 176 distinct tokens).
FLOOR = {"documentation/ROAE_PY_CLI.md": 50, "documentation/SOLVE_PY_CLI.md": 160,
         "documentation/SOLVE_C_CLI.md": 190, "documentation/SAT_CLI.md": 55,
         "documentation/VERIFY.md": 150}

def out(*a):
    print(" ".join(str(x) for x in a), flush=True)

class Broken(Exception):
    pass

_decl = {}
def declared(path, mode):
    """GATE 2's declared set for path, by GATE 2's own _cli_flags; raises Broken when it fails or is empty."""
    key = (path, mode)
    if key not in _decl:
        r = subprocess.run(["bash", "-c", '. scripts/doc_gates.d/word_match.sh && . scripts/doc_gates.d/src_parse.sh'
                            ' && eval "$CLIDOC_CLIFLAGS_DEF" && declare -F _cli_flags >/dev/null'
                            ' && _cli_flags "$1" "$2" code', "clidoc", mode, path],
                           capture_output=True, timeout=600)
        # Read as bytes and split on line feeds only, with no newline translation: one name per line. A line
        # that is not a name, one that holds a carriage return included, is refused below.
        flags = set(r.stdout.decode("utf-8", "surrogateescape").split("\n")) - {""}
        if r.returncode != 0 or not flags:
            raise Broken("_cli_flags %s %s code exited %d with %d flag(s): %s"
                         % (mode, path, r.returncode, len(flags),
                            r.stderr.decode("utf-8", "backslashreplace").strip().splitlines()[-1:] or ""))
        bad = [f for f in flags if not DOCFLAG.fullmatch(f)]
        if bad:
            raise Broken("_cli_flags %s %s printed %r, not a flag" % (mode, path, bad[0]))
        _decl[key] = flags
    return _decl[key]

def strip_literals(src, f):
    """src with every exact string literal of flag f ("--f", '--f', and C's "--f=...) renamed away."""
    e = re.escape(f)
    return re.sub(r"""(["'])%s(\1|=)""" % e, lambda m: m.group(1) + "--q1329-control-removed" + m.group(2), src)

findings, errors, ncomp = [], [], 0

# ---- the table -------------------------------------------------------------------------------------
rows = {}
docs = {d for d, _ in PAIRS}
try:
    raw = open(ROWS, encoding="utf-8").read().split("\n")
except (OSError, UnicodeDecodeError) as e:
    errors.append("cannot read %s: %s" % (ROWS, e)); raw = []
nrows = 0
for i, line in enumerate(raw, 1):
    if not line or line.startswith("#"):
        continue
    nrows += 1
    c = line.split("\t")
    where = "%s:%d" % (ROWS, i)
    if len(c) != 4 or any(x != x.strip() or not x for x in c):
        findings.append("%s: malformed row (want doc<TAB>token<TAB>OTHER|ARGV|SCRIPT|NOTFLAG<TAB>file-or-reason)" % where); continue
    d, tok, kind, val = c
    if d not in docs:
        findings.append("%s: %s is not a doc this gate reads" % (where, d)); continue
    if not DOCFLAG.fullmatch(tok):
        findings.append("%s: %r is not a flag token" % (where, tok)); continue
    if kind not in ("OTHER", "ARGV", "SCRIPT", "NOTFLAG"):
        findings.append("%s: kind %r is not OTHER, ARGV, SCRIPT or NOTFLAG" % (where, kind)); continue
    if (d, tok) in rows:
        findings.append("%s: duplicate row for %s %s (first at line %d)" % (where, d, tok, rows[(d, tok)][2])); continue
    rows[(d, tok)] = (kind, val, i)
if not errors and nrows < 150:
    errors.append("%s yields only %d row(s), floor 150" % (ROWS, nrows))

# ---- the six programs' declared sets -----------------------------------------------------------------
try:
    for p, m in sorted(PROGRAMS.items()):
        declared(p, m)
except (Broken, OSError, subprocess.SubprocessError) as e:
    errors.append("a program's declared flags cannot be read: %s" % e)

def own_set(doc, swap=None):
    """OWN for doc: the union of GATE 2's declared sets of the doc's program(s). The live comparison and the
    positive control both build OWN here; swap=(program, copy) reads the copy in place of that program."""
    own = set()
    for p, m in dict(PAIRS)[doc]:
        own |= declared(swap[1] if swap and swap[0] == p else p, m)
    return own

def has_constant(path, tok):
    """True when path's syntax tree (Python's own parser, on the file's bytes, so that a source-encoding line is
    read as Python reads it) holds a string constant equal to tok."""
    with open(path, "rb") as fh:
        tree = ast.parse(fh.read())
    return any(isinstance(n, ast.Constant) and isinstance(n.value, str) and n.value == tok for n in ast.walk(tree))

def plain_script(val):
    """None when val is a plainly spelled relative path of an existing .py/.c/.sh file that is not one of the
    six programs; else the reason."""
    if os.path.isabs(val) or val != os.path.normpath(val) or val.split("/")[0] == ".." or "\\" in val:
        return "is not a plainly spelled relative path"
    if not re.search(r"\.(py|c|sh)\Z", val) or not os.path.isfile(val):
        return "is not an existing .py, .c or .sh file"
    for p in sorted(PROGRAMS):
        if os.path.samefile(val, p):
            return "is %s, one of the six programs; its flag needs an OTHER row (checked), not a SCRIPT row" % p
    return None

def compare(doc, dflags, own):
    """(findings for this doc) under the rule: each doc token outside own has its row."""
    res = []
    for f in sorted(dflags - own):
        if (doc, f) not in rows:
            res.append("%s names %s, which its program(s) do not declare, and no row in %s says whose flag it is"
                       % (doc, f, ROWS))
    return res

for doc, progs in ([] if errors else PAIRS):
    try:
        text = open(doc, encoding="utf-8", errors="surrogateescape").read()
    except OSError as e:
        errors.append("cannot read %s: %s" % (doc, e)); continue
    dflags = set(DOCFLAG.findall(text))
    if len(dflags) < FLOOR[doc]:
        errors.append("%s: only %d doc-side token(s), floor %d" % (doc, len(dflags), FLOOR[doc])); continue
    own = own_set(doc)
    ownp = {p for p, _ in progs}
    findings.extend(compare(doc, dflags, own))
    nother = nnot = nargv = nscr = 0
    for (d, f), (kind, val, i) in sorted(rows.items()):
        if d != doc:
            continue
        where = "%s:%d" % (ROWS, i)
        if f not in dflags:
            findings.append("%s: %s no longer names %s; remove the row" % (where, doc, f)); continue
        if f in own:
            findings.append("%s: %s is now declared by %s; remove the row" % (where, f, "+".join(sorted(ownp)))); continue
        if kind == "NOTFLAG":
            nnot += 1
            owners = sorted(p for p, m in PROGRAMS.items() if f in declared(p, m))
            if owners:
                findings.append("%s: %s is NOTFLAG, but %s declares it; make it an OTHER row" % (where, f, owners[0]))
            continue
        if kind == "ARGV":
            nargv += 1
            if val not in ownp:
                findings.append("%s: ARGV names %s, which is not a program of %s" % (where, val, doc)); continue
            if PROGRAMS[val] != "py":
                findings.append("%s: ARGV names %s, which GATE 2 reads in c mode; any literal there declares" % (where, val)); continue
            try:
                lit = has_constant(val, f)
            except Exception as e:
                findings.append("%s: %s cannot be read or parsed (%s)" % (where, val, type(e).__name__)); continue
            if not lit:
                findings.append("%s: %s holds no string constant equal to %s" % (where, val, f))
            continue
        if kind == "SCRIPT":
            nscr += 1
            try:
                why = plain_script(val)
            except OSError as e:
                why = "cannot be read (%s)" % type(e).__name__
            if why:
                findings.append("%s: SCRIPT %s %s" % (where, val, why))
            continue
        nother += 1
        if val in ownp:
            findings.append("%s: %s is %s's own program; an own flag needs no row" % (where, val, doc)); continue
        if val not in PROGRAMS:
            findings.append("%s: OTHER names %s, which is not one of the six programs (spelled exactly); "
                            "a script's flag is a SCRIPT row" % (where, val)); continue
        if f not in declared(val, PROGRAMS[val]):
            findings.append("%s: %s does not declare %s" % (where, val, f))
    out("PAIR", "%s %d doc token(s): %d declared by %s, %d OTHER, %d ARGV, %d SCRIPT, %d NOTFLAG row(s)"
        % (doc, len(dflags), len(dflags & own), "+".join(p for p, _ in progs), nother, nargv, nscr, nnot))
    ncomp += 1

    # ---- positive control: a declared flag removed from a copy of its program must be reported --------
    cands = []
    for f in sorted(dflags & own):
        if (doc, f) in rows:
            continue                      # a stale row (reported above); not a control
        holders = [(p, m) for p, m in progs if f in declared(p, m)]
        if len(holders) != 1:
            continue                      # declared by both of the doc's programs: one copy cannot remove it
        p, m = holders[0]
        # only a flag with an exact literal can be removed by renaming its literals
        if re.search(r"""(["'])%s(\1|=)""" % re.escape(f), open(p, encoding="utf-8", errors="surrogateescape").read()):
            cands.append((f, p, m))
    k = len(cands) // 2
    done = tried = 0
    for f, p, m in (cands[k:] + cands[:k])[:8]:
        tried += 1
        cp = os.path.join(CTL_DIR, "ctl%d_%s" % (tried, os.path.basename(p)))
        with open(cp, "w", encoding="utf-8", errors="surrogateescape") as fh:
            fh.write(strip_literals(open(p, encoding="utf-8", errors="surrogateescape").read(), f))
        try:
            mown = own_set(doc, (p, cp))
        except (Broken, OSError, subprocess.SubprocessError) as e:
            errors.append("%s: control copy of %s cannot be read: %s" % (doc, p, e)); done = -1; break
        if f in mown:
            continue                      # another spelling still declares it (adjacent literals): next candidate
        rep = compare(doc, dflags, mown)
        if not any(" names %s, " % f in x for x in rep):
            errors.append("%s: positive control: %s removed from %s is NOT reported" % (doc, f, p)); done = -1; break
        out("CONTROL", "%s: %s removed from a copy of %s is reported" % (doc, f, p))
        done = 1
        break
    if done == 0:
        errors.append("%s: no usable control flag (%d candidate(s), %d tried); the control cannot run" % (doc, len(cands), tried))

if not errors and ncomp != len(PAIRS):
    errors.append("compared %d of %d doc(s)" % (ncomp, len(PAIRS)))
for e in errors:
    out("ERROR", e)
if errors:
    sys.exit(0)
for x in findings:
    out("BAD", x)
out("RESULT", "FAIL" if findings else "PASS")
CLIDOC_PY
); pyrc=$?

case "$pyrc" in
  0) ;;
  *) printf '%s\n' "$out" | tail -3 | sed 's/^/           /'
     echo "  [FAIL] the doc-to-code checker exited $pyrc -- whatever it printed is not a completed measurement"
     echo "CLI_DOC_TO_CODE=ERROR"
     exit 2;;
esac
# The verdict, read in the shell itself (no grep, no here-string, no `[` test): ERROR unless there is positive
# evidence. Every line of $out gets its own leading and trailing newline, so whole-line patterns cannot share one.
nl=$'\n'
padded="$nl${out//$nl/$nl$nl}$nl"
verdict=ERROR
case "$padded" in
  *"${nl}ERROR"*) ;;                                   # the checker named an error
  *"${nl}RESULT "*"${nl}RESULT "*) ;;                  # more than one RESULT line
  *"${nl}RESULT PASS${nl}"*) verdict=PASS ;;
  *"${nl}RESULT FAIL${nl}"*) verdict=FAIL ;;
esac
# PASS and FAIL are printed only inside a `case` arm. Whatever else happens, the script ends in ERROR below.
case "$verdict" in
  PASS)
    printf '%s\n' "$out" | sed -n 's/^PAIR /  [info] /p'
    printf '%s\n' "$out" | sed -n 's/^CONTROL /  [ok]   positive control: /p'
    echo "  [ok]   every flag the CLI docs name is declared by its program or has its row"
    echo "CLI_DOC_TO_CODE=PASS"
    exit 0;;
  FAIL)
    printf '%s\n' "$out" | sed -n 's/^PAIR /  [info] /p'
    printf '%s\n' "$out" | sed -n 's/^CONTROL /  [ok]   positive control: /p'
    printf '%s\n' "$out" | sed -n 's/^BAD /  [FAIL] /p'
    echo "         A documented flag its program does not declare is stale: remove it from the doc, or"
    echo "         restore the declaration. If it is another file's flag, or not a flag at all, add a row"
    echo "         to scripts/cli_doc_to_code_rows.tsv (OTHER <program>, ARGV <program>, SCRIPT <file> or"
    echo "         NOTFLAG <reason>)."
    echo "CLI_DOC_TO_CODE=FAIL"
    exit 1;;
esac
printf '%s\n' "$out" | sed -n 's/^ERROR /  [FAIL] /p'
echo "  [FAIL] doc-to-code leg measured NOTHING trustworthy (see above) — this is not agreement"
echo "CLI_DOC_TO_CODE=ERROR"
exit 2
