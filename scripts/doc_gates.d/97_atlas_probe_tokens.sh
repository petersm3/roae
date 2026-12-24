#@ scripts/doc_gates.d/97_atlas_probe_tokens.sh -- sourced by scripts/doc_gates.sh; not runnable on its own.
#@ GATE 90: the --atlas-probe token list in SOLVE_PY_CLI.md against atlas_probe() in solve.py (Q-739,
#@ 2026-09-25). Added after the Q-797 split, so it has no pre-split line range; `#@` lines are split
#@ commentary. Run it through the entry: bash scripts/doc_gates.sh atlas-probe-tokens
# ---------------------------------------------------------------------------
# GATE 90 — SOLVE_PY_CLI.md's `--atlas-probe` token list is the list the probe prints, in print
# order (`atlas-probe-tokens`). Q-739, 2026-09-25.
#
# WHY. documentation/SOLVE_PY_CLI.md documents `solve.py --atlas-probe` with a sentence that
# reads "Tokens, in print order:" and then names every whole-line KEY=value token the probe
# prints. Nothing compared that list with the code. A 2026-09-24 review found 10 tokens the
# probe printed and the list omitted (the four INVENTORY tokens among them) and 2 out of order,
# and corrected the list by hand. A hand correction fixes the instance; the next token added to
# atlas_probe() drifts the same way. This gate is the standing comparison.
#
# WHAT IT READS.
#   CODE  solve.py's atlas_probe(), parsed with `ast` (never executed). Every tok()/gate() call
#         in source order. A first argument that is a string literal is taken as is; a literal
#         `"..%d.." % p` is expanded over a `for p in (<literal tuple>)` that binds it; a call
#         to a nested helper (the V5 `_v5_max`) is followed with its literal arguments bound.
#         Exception handlers are skipped: they are the ERROR paths, and each prints ATLAS_PROBE
#         early, which is not its print position on a scored atlas. A name repeated later keeps
#         its first position. A first argument the pass cannot resolve is a FAIL naming its
#         line, never a smaller list.
#   DOC   the text from "Tokens, in print order:" to the closing "ATLAS_PROBE." of the
#         `--atlas-probe ATLAS_JSON` entry. Backtick spans and parenthesised asides are
#         removed (they quote table names, values and other tokens' history), `X{,_AT}` is
#         expanded to X and X_AT, and every remaining UPPER_CASE name with an underscore is a
#         documented token.
#   The two sequences must be EQUAL: same names, same order, because the doc claims print order.
#
# MEASURED 2026-09-25 on the n = 31 atlas: `python3 solve.py --atlas-probe
# runs/20260906_kc_ladders_n31/atlas_n31.json` printed 130 distinct keys, and they equal this
# gate's static extraction line for line. The static read is used so the gate needs no atlas
# and costs well under a second; a runtime-only token (a name built from atlas data) would show
# as UNRESOLVED here and fail, not pass silently.
#
# POSITIVE CONTROL, every run: the comparison is re-run on the documented list with one token
# dropped and with two adjacent tokens swapped, and each must be reported as a difference. A
# comparator that cannot see those two edits would print [ok] over any list.
#
# SCOPE. It checks names and order only. What each token means, and the values it takes, are
# the probe's own tests' subject (tests.py TestAtlasProbe), not this gate's.
# ---------------------------------------------------------------------------
gate_atlas_probe_tokens() {
  echo "== GATE 90: SOLVE_PY_CLI.md's --atlas-probe token list equals the tokens atlas_probe() prints, in order =="
  { _sp_prelude; cat <<'ATLAS_TOKENS_PY'
import ast, re, sys
src_path, doc_path = sys.argv[1], sys.argv[2]

def fail(msg):
    print("  [FAIL] " + msg)
    print("ATLAS_PROBE_TOKEN_LIST=FAIL")
    sys.exit(1)

try:
    tree = ast.parse(open(src_path, encoding="utf-8").read())
    doc = open(doc_path, encoding="utf-8").read()
except (OSError, SyntaxError, ValueError) as exc:
    fail("cannot read %s or %s: %s -- nothing was compared" % (src_path, doc_path, exc))

# ---------- CODE: tok()/gate() names in source order ----------
fns = [n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == "atlas_probe"]
if len(fns) != 1:
    fail("found %d top-level def atlas_probe in %s; exactly 1 is required" % (len(fns), src_path))
fn = fns[0]
EMIT = ("tok", "gate")
helpers = {n.name: n for n in ast.walk(fn)
           if isinstance(n, ast.FunctionDef) and n is not fn and n.name not in EMIT}
code, unresolved = [], []
# Q-970 (A03#15, A03#16; Q-835 Codex review, adjudicated Q-962): EVERY EMITTER, AND ONLY REACHABLE ONES.
#   * An ALIAS of tok/gate (`emit = tok; emit("X", 1)`) emits as tok does: assignments of an emitter
#     name to another name are followed, in source order.
#   * A direct print() to stdout (`print("X=1")`, an f-string or a `%` format whose literal head is
#     `NAME=`) or sys.stdout.write() prints a token too. One whose text cannot be resolved is an
#     UNRESOLVED emitter (a FAIL), never a smaller list. print(..., file=<anything else>) is not stdout.
#   * Statically DEAD code does not print: the body of `if False:` / `if 0:` / `while False:`, the else
#     of `if True:`, and statements after a return/raise/continue/break (src_parse.sh sp_py_dead). Only a
#     CONSTANT test is decided; `if DEBUG:` is live.
# NOT FOLLOWED, stated: a module-level helper (outside atlas_probe) that prints.
# Q-1245 (Q-835 F97-2): AN EMITTER NAME USED IN ANY WAY THE GATE DOES NOT FOLLOW IS UNRESOLVED. Only
# `name = tok` and `name: T = tok` are followed, so `(e := tok)("X", 1)` and `e, _ = tok, None; e("X", 1)`
# printed a token the census did not count. The alias forms are not listed further: every read of an emitter
# name that is neither the function of a call nor the right side of a followed alias is a FAIL (a walrus, a
# tuple, a list, an argument to a helper, a default value, a return).
emit = set(EMIT)
followed = set()
dead = sp_py_dead(fn)
TOKHEAD = re.compile(r"([A-Z][A-Z0-9]*(?:_[A-Z0-9]+)*)=")

# Q-1245 (Q-835 F97-1): THE WHOLE PRINTED TEXT IS READ, NOT THE FIRST ARGUMENT. print("A=1", "B=2", sep="\n")
# prints B at the start of a line, and only args[0] was read, so B went uncensused; a newline that arrives
# through a value ("A=1%sB=2" % "\n", f"A=1{nl}B=2") hid B the same way. The text print() writes is now built
# from every positional argument, `sep` and `end`: a literal is its text, a `%` format whose right side is a
# literal is evaluated, and anything else is a HOLE. Each line of the text may begin a token. A line that
# begins with a hole is unresolved, as it always was; and so is a token name that stands right after a hole,
# because the hole may end in a newline. LIMIT: a hole followed by other text and then a newline inside a
# later hole is not seen; a hole is never assumed to hold a token name of its own.
HOLE = "\x00"
_CONV = re.compile(r"%(?:\([^)]*\))?[#0\- +]*(?:\*|\d+)?(?:\.(?:\*|\d+))?[hlL]?([diouxXeEfFgGcrsa%])")

def _text(a):
    if isinstance(a, ast.Constant) and isinstance(a.value, str):
        return a.value
    if isinstance(a, ast.BinOp) and isinstance(a.op, ast.Mod) and isinstance(a.left, ast.Constant) \
            and isinstance(a.left.value, str):
        r = lit(a.right)
        if r is not None:
            try:
                return a.left.value % r
            except (TypeError, ValueError, KeyError):
                pass
        return _CONV.sub(lambda m: "%" if m.group(1) == "%" else HOLE, a.left.value)
    if isinstance(a, ast.JoinedStr):
        return "".join(v.value if isinstance(v, ast.Constant) and isinstance(v.value, str) else HOLE
                       for v in a.values)
    return HOLE

def printed(call):
    if not call.args:
        return []
    is_print = isinstance(call.func, ast.Name)
    sep, end = " ", ("\n" if is_print else "")
    for kw in call.keywords:
        if kw.arg is None:
            sep = end = HOLE
        elif is_print and kw.arg in ("sep", "end"):
            v = kw.value
            if isinstance(v, ast.Constant) and isinstance(v.value, str):
                t = v.value
            elif isinstance(v, ast.Constant) and v.value is None:
                continue
            else:
                t = HOLE
            if kw.arg == "sep":
                sep = t
            else:
                end = t
    text = sep.join(_text(x) for x in call.args) + end
    out = []
    for line in text.split("\n"):
        m = TOKHEAD.match(line)
        if m:
            out.append(m.group(1))
        elif line.startswith(HOLE):
            return None
        if any(ch == HOLE and TOKHEAD.match(line, i + 1) for i, ch in enumerate(line)):
            return None
    return out

def to_stdout(call):
    for kw in call.keywords:
        if kw.arg == "file":
            v = kw.value
            # Q-1048 (FV2-G2 D1076; Codex F05-003#6): file=None IS stdout (print's own default).
            return (isinstance(v, ast.Constant) and v.value is None) or \
                (isinstance(v, ast.Attribute) and v.attr == "stdout")
    return True

def lit(node):
    try:
        return ast.literal_eval(node)
    except (ValueError, TypeError, SyntaxError, MemoryError, RecursionError):
        return None

def resolve(arg, env):
    if isinstance(arg, ast.Constant) and isinstance(arg.value, str):
        return [arg.value]
    if (isinstance(arg, ast.BinOp) and isinstance(arg.op, ast.Mod)
            and isinstance(arg.left, ast.Constant) and isinstance(arg.left.value, str)
            and isinstance(arg.right, ast.Name) and arg.right.id in env):
        return [arg.left.value % v for v in env[arg.right.id]]
    return None

def visit(node, env):
    if isinstance(node, (ast.ExceptHandler, ast.FunctionDef, ast.Lambda)) or id(node) in dead:
        return
    if isinstance(node, ast.Assign) and isinstance(node.value, ast.Name) and node.value.id in emit \
            and all(isinstance(t, ast.Name) for t in node.targets):
        emit.update(t.id for t in node.targets)
        followed.add(id(node.value))
    # Q-1048 (FV2-G2 D1077; Codex F05-003#8): an ANNOTATED alias (`emit2: Callable = tok`) aliases too.
    if isinstance(node, ast.AnnAssign) and isinstance(node.value, ast.Name) and node.value.id in emit \
            and isinstance(node.target, ast.Name):
        emit.add(node.target.id)
        followed.add(id(node.value))
    if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id in emit:
        followed.add(id(node.func))
    if isinstance(node, ast.Name) and node.id in emit and isinstance(node.ctx, ast.Load) and id(node) not in followed:
        unresolved.append(node.lineno)
    if isinstance(node, ast.Call) and (
            (isinstance(node.func, ast.Name) and node.func.id == "print" and to_stdout(node))
            or (isinstance(node.func, ast.Attribute) and node.func.attr == "write"
                and isinstance(node.func.value, ast.Attribute) and node.func.value.attr == "stdout")):
        r = printed(node)
        if r is None:
            unresolved.append(node.lineno)
        else:
            code.extend(r)
    if isinstance(node, ast.For) and isinstance(node.target, ast.Name):
        visit(node.iter, env)
        vals, e = lit(node.iter), dict(env)
        if isinstance(vals, (tuple, list)):
            e[node.target.id] = list(vals)
        else:
            e.pop(node.target.id, None)
        for st in node.body + node.orelse:
            visit(st, e)
        return
    if isinstance(node, ast.Call) and isinstance(node.func, ast.Name):
        if node.func.id in emit:
            r = resolve(node.args[0], env) if node.args else None
            if r is None:
                unresolved.append(node.lineno)
            else:
                code.extend(r)
        elif node.func.id in helpers:
            h, e = helpers[node.func.id], dict(env)
            for p, a in zip(h.args.args, node.args):
                v = lit(a)
                if v is None:
                    e.pop(p.arg, None)
                else:
                    e[p.arg] = [v]
            for st in h.body:
                visit(st, e)
    for child in ast.iter_child_nodes(node):
        visit(child, env)

for st in fn.body:
    visit(st, {})
if unresolved:
    fail("%d tok()/gate() name(s) in atlas_probe() could not be resolved statically, at %s line(s) %s."
         " Write the name as a literal, or extend this gate; a list with holes is not compared."
         % (len(unresolved), src_path, ", ".join(map(str, unresolved))))
code = [x for i, x in enumerate(code) if x not in code[:i]]

# ---------- DOC: the "Tokens, in print order:" list ----------
try:
    i = doc.index("--atlas-probe ATLAS_JSON")
    a = doc.index("Tokens, in print order:", i) + len("Tokens, in print order:")
    b = doc.index("ATLAS_PROBE. ", a) + len("ATLAS_PROBE")
except ValueError:
    fail("could not locate the --atlas-probe entry's 'Tokens, in print order:' ... 'ATLAS_PROBE.'"
         " list in %s -- the anchor text moved, so nothing was compared" % doc_path)
s = " ".join(l.strip() for l in doc[a:b].split("\n"))
s = re.sub(r"`[^`]*`", " ", s)
kept, depth = [], 0
for ch in s:
    if ch == "(":
        depth += 1
    elif ch == ")":
        depth -= 1
    elif depth == 0:
        kept.append(ch)
if depth != 0:
    fail("unbalanced parentheses in the documented token list of %s (depth %d at its end);"
         " the asides cannot be told from the list" % (doc_path, depth))
s = re.sub(r"\b([A-Z][A-Z0-9_]*)\{,(_[A-Z0-9_]+)\}", r"\1 \1\2", "".join(kept))
docl = re.findall(r"\b[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+\b", s)

def differences(want, got):
    out = ["printed by atlas_probe() and missing from the list: " + x for x in want if x not in got]
    out += ["listed and not printed by atlas_probe(): " + x for x in got if x not in want]
    out += ["listed more than once: " + x for x in sorted({x for x in got if got.count(x) > 1})]
    if not out and want != got:
        k = next(j for j in range(len(want)) if want[j] != got[j])
        out.append("out of print order from position %d: printed %s, listed %s" % (k + 1, want[k], got[k]))
    return out

print("  [info] atlas_probe() prints %d distinct token(s); the list names %d" % (len(code), len(docl)))
if not code or not docl:
    fail("an empty side (code %d, doc %d) -- a pattern stopped matching; that is not agreement"
         % (len(code), len(docl)))

# ---------- positive control: the comparator sees a dropped and a swapped token ----------
if len(code) < 3:
    fail("fewer than 3 printed tokens; the positive control needs 3")
dropped = code[:1] + code[2:]
swapped = code[:1] + [code[2], code[1]] + code[3:]
if not differences(code, dropped) or not differences(code, swapped):
    fail("positive control: the comparator did not report a dropped or a swapped token")
print("  [ok]   positive control: a dropped token and a swapped pair are both reported")

diff = differences(code, docl)
if diff:
    for x in diff:
        print("  [FAIL] " + x)
    print("         Edit the 'Tokens, in print order:' list of --atlas-probe in %s to the order" % doc_path)
    print("         atlas_probe() prints; run the probe to see it.")
    print("ATLAS_PROBE_TOKEN_LIST=FAIL")
    sys.exit(1)
print("  [ok]   GATE 90: %d tokens, same names and same order in solve.py and %s" % (len(code), doc_path))
print("ATLAS_PROBE_TOKEN_LIST=PASS")
ATLAS_TOKENS_PY
  } | python3 - solve.py documentation/SOLVE_PY_CLI.md
}
