#!/usr/bin/env python3
"""cake_run.py - Q-1098: serial, resumable pass over the DRAT0 (UNSAT) leaves of a decomp_certify_v3 run through
the formally verified checker cake_lpr (dual coverage beside the Lean 4 LRAT pass of lrat_run.py).

Per leaf, in order (every binary under `nice -n 15 /usr/bin/time timeout -k 10 <T> prlimit --as=<cap>`):
  1. piece.cnf regenerated from the SOURCE CNF (tag_units/piece_text, copied from lrat_run.py); its sha256 must
     equal proofs.tsv col 4                                         -> else FAIL_CNF_SHA
  2. cadical --no-binary --lrat --unsat -q piece.cnf proof.lrat; rc must be 20
     rc 10 -> FAIL_SAT; other -> RETRY_CADICAL; missing/empty proof.lrat -> FAIL_NO_LRAT
     (the LRAT's sha256 and byte length are RECORDED; the hint producer is untrusted)
  3. [red test only, --mutate drop-last|wrong-cnf] the LRAT's final line is removed / the CNF handed to the
     checker is the bare source CNF
  4. cake_lpr --CML_HEAP_SIZE=<h> --CML_STACK_SIZE=<s> piece.cnf proof.lrat
     ACCEPT iff stdout has exactly one line that is, whole, `s VERIFIED UNSAT`.  The exit status is recorded and
     NEVER consulted (cake_lpr exits 0 on rejection).  rc >= 124 or a signal -> RETRY_CAKE; else FAIL_CAKE_REJECT.
Pre-registered: every FAIL_* is written and the census continues; RETRY_* re-run up to --max-attempts, then
FAIL_RESOURCE.  results.tsv is append-only with one fsync per line and is the resume ledger (last word per tag).
Resume rule: the first start writes <out>/pins.tsv (the four sha256 pins, --route, --mutate).  A later start into
the same --out refuses (exit 3) when pins.tsv differs from this start's pins, or when results.tsv has rows and
there is no pins.tsv.  A results.tsv row is reused only when its tag is a leaf of this run and its rec_cnf_sha is
that leaf's proofs.tsv sha256; any other row is counted as foreign and its leaf is run again.
The path arguments are made absolute at start: every tool runs with --work as its working directory.
Abort rule: after >= --abort-after-s and >= 50 leaves, projected total wall > 2 x --estimate-s ->
ABORT_EVALUATION_TRIGGERED (stop, token FAIL, resumable).  Final token = last line of run.log:
  CAKE_LPR_LEAVES_<run>=<accepted>/<leaves> status=PASS|FAIL ...
The four inputs and two binaries are sha-pinned on the command line; any mismatch refuses before the first leaf.
"""
import argparse, hashlib, os, signal, subprocess, sys, time

STOP = False
VERDICT = "s VERIFIED UNSAT"

def ts():
    return time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())

def sha256_bytes(b):
    return hashlib.sha256(b).hexdigest()

def sha256_file(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for ch in iter(lambda: f.read(1 << 20), b""):
            h.update(ch)
    return h.hexdigest()

# ---- piece emission (copied verbatim from lrat_run.py, sha 6d5f1d97...) ----
def read_cnf(p):
    header, clauses = None, []
    for line in open(p):
        if line.startswith("p cnf"):
            header = line.split(); continue
        if line[:1] == "c" or not line.strip():
            continue
        clauses.append([int(t) for t in line.split()[:-1]])
    if header is None or len(clauses) != int(header[3]):
        raise SystemExit("FATAL source CNF parse mismatch")
    return int(header[2]), clauses

def tag_units(tag):
    if tag == "proot":
        return ()
    assert tag.startswith("p"), tag
    return tuple(int(x.replace("m", "-")) for x in tag[1:].split("_"))

def piece_text(nvars, clauses, units):
    out = ["p cnf %d %d\n" % (nvars, len(clauses) + len(units))]
    out += [" ".join(map(str, c)) + " 0\n" for c in clauses]
    out += ["%d 0\n" % u for u in units]
    return "".join(out)

COLS = ["tag", "rec_cnf_sha", "cnf_match", "cadical_rc", "cadical_wall", "lrat_bytes", "lrat_sha",
        "cake_rc", "cake_wall", "cake_rss_kb", "cake_verdict_lines", "cake_stdout_lines", "cake_last",
        "attempt", "verdict", "ts"]

def run_tool(argv, cwd, timeout_s, cap_kb):
    cmd = ["nice", "-n", "15", "/usr/bin/time", "-f", "TIMEV %e %M", "timeout", "-k", "10", str(timeout_s),
           "prlimit", "--as=%d" % (cap_kb * 1024)] + argv
    p = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, errors="replace")
    wall, rss = -1.0, -1
    err = []
    for ln in p.stderr.split("\n"):
        if ln.startswith("TIMEV "):
            try:
                _, w, m = ln.split(); wall = float(w); rss = int(m)
            except ValueError:
                pass
        elif ln.strip():
            err.append(ln)
    return p.returncode, p.stdout, err, wall, rss

def clean(s):
    return s.replace("\t", " ").replace("\r", " ")[:120]

def leaf(a, src, rec, attempt):
    tag = rec[0]
    row = dict.fromkeys(COLS, "-"); row.update(tag=tag, rec_cnf_sha=rec[3], attempt=attempt)
    cnf = os.path.join(a.work, "piece.cnf"); lrat = os.path.join(a.work, "proof.lrat")
    for fn in (cnf, lrat):
        try: os.unlink(fn)
        except FileNotFoundError: pass
    text = piece_text(src[0], src[1], tag_units(tag))
    ok = sha256_bytes(text.encode()) == rec[3]
    row["cnf_match"] = "YES" if ok else "NO"
    if not ok:
        return row, "FAIL_CNF_SHA"
    with open(cnf, "w") as f:
        f.write(text)
    rc, out, err, w, rss = run_tool([a.cadical, "--no-binary", "--lrat", "--unsat", "-q", cnf, lrat],
                                    a.work, a.tool_timeout, a.cap_kb)
    row.update(cadical_rc=rc, cadical_wall="%.2f" % w)
    if rc == 10:
        return row, "FAIL_SAT"
    if rc != 20:
        return row, "RETRY_CADICAL"
    if not os.path.exists(lrat) or os.path.getsize(lrat) == 0:
        return row, "FAIL_NO_LRAT"
    row["lrat_bytes"] = os.path.getsize(lrat); row["lrat_sha"] = sha256_file(lrat)
    chk_cnf = cnf
    if a.mutate == "drop-last":
        lines = open(lrat).read().split("\n")
        while lines and not lines[-1].strip():
            lines.pop()
        with open(lrat, "w") as f:
            f.write("\n".join(lines[:-1]) + "\n")
    elif a.mutate == "wrong-cnf":
        chk_cnf = a.source
    rc, out, err, w, rss = run_tool([a.cake, "--CML_HEAP_SIZE=%d" % a.heap, "--CML_STACK_SIZE=%d" % a.stack,
                                     chk_cnf, lrat], a.work, a.tool_timeout, a.cap_kb)
    lines = [ln.rstrip("\r") for ln in out.split("\n") if ln.strip()]
    nv = sum(1 for ln in lines if ln == VERDICT)
    last = lines[-1] if lines else (err[-1] if err else "none")
    row.update(cake_rc=rc, cake_wall="%.2f" % w, cake_rss_kb=rss, cake_verdict_lines=nv,
               cake_stdout_lines=len(lines), cake_last=clean(last))
    if rc >= 124 or rc < 0:
        return row, "RETRY_CAKE"
    if nv == 1 and len(lines) == 1:
        return row, "ACCEPT"
    return row, "FAIL_CAKE_REJECT"

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True); ap.add_argument("--run-name", required=True)
    ap.add_argument("--work", required=True, help="scratch dir for piece.cnf/proof.lrat (deleted per leaf)")
    for k in ("proofs", "source", "cadical", "cake"):
        ap.add_argument("--" + k, required=True); ap.add_argument("--%s-sha" % k, required=True)
    ap.add_argument("--route", default="DRAT0"); ap.add_argument("--tags")
    ap.add_argument("--expect-leaves", type=int, required=True)
    ap.add_argument("--heap", type=int, default=2048); ap.add_argument("--stack", type=int, default=1024)
    ap.add_argument("--tool-timeout", type=int, default=600)
    ap.add_argument("--cap-kb", type=int, default=8 << 20)
    ap.add_argument("--estimate-s", type=int, required=True); ap.add_argument("--abort-after-s", type=int, default=120)
    ap.add_argument("--max-attempts", type=int, default=3)
    ap.add_argument("--mutate", choices=["none", "drop-last", "wrong-cnf"], default="none")
    a = ap.parse_args()
    for k in ("out", "work", "proofs", "source", "cadical", "cake", "tags"):   # the tools run with cwd = --work
        if getattr(a, k):
            setattr(a, k, os.path.abspath(getattr(a, k)))
    os.makedirs(a.out, exist_ok=True); os.makedirs(a.work, exist_ok=True)
    runlog = open(os.path.join(a.out, "run.log"), "a")
    def log(msg):
        line = "%s %s" % (ts(), msg); print(line, flush=True); runlog.write(line + "\n"); runlog.flush()
    pins = {}
    for k in ("proofs", "source", "cadical", "cake"):
        p = getattr(a, k); want = getattr(a, k + "_sha")
        got = sha256_file(p) if os.path.exists(p) else "MISSING"
        pins[k] = got
        if got != want:
            log("REFUSE %s sha %s != pin %s" % (k, got, want))
            log("CAKE_LPR_LEAVES_%s=0/0 status=FAIL reason=pin_mismatch" % a.run_name); sys.exit(3)
    log("START run=%s pid=%d mutate=%s proofs=%s source=%s cadical=%s cake_lpr=%s heap_mb=%d stack_mb=%d runner=%s" % (
        a.run_name, os.getpid(), a.mutate, pins["proofs"], pins["source"], pins["cadical"], pins["cake"],
        a.heap, a.stack, sha256_file(os.path.abspath(__file__))))
    recs = {}
    for ln in open(a.proofs):
        f = ln.rstrip("\n").split("\t")
        if len(f) >= 6 and f[1] == a.route:
            if f[0] in recs:
                log("FATAL duplicate tag %s" % f[0]); sys.exit(2)
            recs[f[0]] = f
    tags = [t.strip() for t in open(a.tags) if t.strip()] if a.tags else sorted(recs, key=lambda t: (-int(recs[t][5]), t))
    missing = [t for t in tags if t not in recs]
    if missing or len(tags) != a.expect_leaves:
        log("FATAL tags=%d expect=%d missing=%s" % (len(tags), a.expect_leaves, missing[:5]))
        log("CAKE_LPR_LEAVES_%s=0/%d status=FAIL reason=leaf_count" % (a.run_name, len(tags))); sys.exit(2)
    res_path = os.path.join(a.out, "results.tsv")
    pins_path = os.path.join(a.out, "pins.tsv")
    pins_now = "".join("%s\t%s\n" % kv for kv in (
        ("proofs", pins["proofs"]), ("source", pins["source"]), ("cadical", pins["cadical"]), ("cake", pins["cake"]),
        ("route", a.route), ("mutate", a.mutate)))
    def refuse(why):
        log("REFUSE %s" % why)
        log("CAKE_LPR_LEAVES_%s=0/%d status=FAIL reason=out_dir_pins" % (a.run_name, len(tags))); sys.exit(3)
    if os.path.exists(pins_path):
        if open(pins_path).read() != pins_now:
            refuse("out dir holds results for other pins (%s differs from this start's pins)" % pins_path)
    else:
        if os.path.exists(res_path) and any(ln.strip() and not ln.startswith("tag\t") for ln in open(res_path)):
            refuse("out dir holds results but no pins.tsv (%s); their pins are not known" % res_path)
        with open(pins_path, "w") as pf:
            pf.write(pins_now); pf.flush(); os.fsync(pf.fileno())
    state = {}; foreign = 0
    if os.path.exists(res_path):
        for ln in open(res_path):
            f = ln.rstrip("\n").split("\t")
            if len(f) == len(COLS) and f[0] != "tag":
                if f[0] in recs and f[1] == recs[f[0]][3]:      # this run's leaf, this run's piece
                    state[f[0]] = (f[14], int(f[13]))
                else:
                    foreign += 1
    resf = open(res_path, "a")
    if os.path.getsize(res_path) == 0:
        resf.write("\t".join(COLS) + "\n"); resf.flush(); os.fsync(resf.fileno())
    pending = [t for t in tags if t not in state or state[t][0].startswith("RETRY_")]
    log("leaves=%d already_final=%d pending=%d foreign_rows_ignored=%d" % (
        len(tags), len(tags) - len(pending), len(pending), foreign))
    src = read_cnf(a.source)
    def on_term(sig, frm):
        global STOP
        STOP = True
    signal.signal(signal.SIGTERM, on_term); signal.signal(signal.SIGINT, on_term)
    t0 = time.time(); last = t0; n = 0; aborted = False
    for t in pending:
        att = state[t][1] if t in state else 0
        while True:
            att += 1
            row, v = leaf(a, src, recs[t], att)
            if v.startswith("RETRY_") and att >= a.max_attempts:
                v = "FAIL_RESOURCE"
            row["verdict"] = v; row["ts"] = ts()
            resf.write("\t".join(str(row[c]) for c in COLS) + "\n"); resf.flush(); os.fsync(resf.fileno())
            state[t] = (v, att)
            if not v.startswith("RETRY_") or STOP:
                break
        n += 1
        now = time.time()
        if now - last >= 60:
            el = now - t0; proj = el / n * len(pending)
            log("PROGRESS done=%d/%d elapsed_s=%.0f per_leaf_s=%.3f projected_total_s=%.0f" % (n, len(pending), el, el / n, proj))
            last = now
            if el >= a.abort_after_s and n >= 50 and proj > 2 * a.estimate_s:
                aborted = True; log("ABORT_EVALUATION_TRIGGERED projected=%.0f > 2 x estimate %d" % (proj, a.estimate_s)); break
        if STOP:
            log("SIGNAL: stopping after %s" % t); break
    for fn in ("piece.cnf", "proof.lrat"):
        try: os.unlink(os.path.join(a.work, fn))
        except FileNotFoundError: pass
    acc = sum(1 for t in tags if state.get(t, ("",))[0] == "ACCEPT")
    kinds = {}
    for t in tags:
        v = state.get(t, ("NOT_DONE",))[0]
        if v != "ACCEPT":
            kinds[v] = kinds.get(v, 0) + 1
    status = "PASS" if (acc == len(tags) == a.expect_leaves and not kinds and a.mutate == "none") else "FAIL"
    log("CAKE_LPR_LEAVES_%s=%d/%d status=%s non_accept=%s mutate=%s elapsed_s=%.0f abort_eval=%s" % (
        a.run_name, acc, len(tags), status, ",".join("%s:%d" % kv for kv in sorted(kinds.items())) or "none",
        a.mutate, time.time() - t0, aborted))
    sys.exit(0 if status == "PASS" else 1)

if __name__ == "__main__":
    main()
