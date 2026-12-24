#!/usr/bin/env python3
"""Adaptive (recursive) Shannon-decomposed CERTIFIED model counting, v3.

Extends the n9-validated v2 pipeline with recursion: a piece whose
d4/cpog pipeline exceeds a RAM budget (ulimit -v) or a wall budget is SPLIT
FURTHER instead of failing the run.  Splitting continues until every leaf's
whole pipeline fits the budget, so `parallelism = RAM / budget` by
construction.

Split primitives (both sound, chosen automatically):
  1. Clause split (preferred): pick the next unused clause C of the ORIGINAL
     formula, |C| >= 3, whose literals are pairwise excluded by binary clauses
     ALSO in the original formula.  count(P) = sum_l count(P & l) for l in C:
     exhaustiveness is witnessed by C being literally one of P's clauses,
     exclusivity by the binary clauses being literally P's clauses.  Both
     witnesses are SYNTACTIC (membership), checked at startup - no semantic
     trust.  (In this project's encodings these are the per-slot
     exactly-one(Y[s,.]) blocks, in file order.)
  2. Cube split (fallback when no unused witnessed clause remains): split on
     an unassigned variable; x / -x is exhaustive+exclusive tautologically.

Certification per LEAF (unchanged from v2, every gate hard):
  SAT piece  (route CPOG):  d4 -> cpog-gen (rc==0) -> cpog-check with
     FULL-PROOF SUCCESS string + count line, against the piece CNF.
  UNSAT piece (route DRAT0): cadical rc==20 + DRAT proof; drat-trim must
     print `s VERIFIED`.  Certified count 0.
Trusted base: cpog-check, PLUS drat-trim for count-0 pieces (the project's
trusted-base ruling of 2026-08-21).  Every leaf's route is recorded.

UNCERTIFIED mode (--uncertified, 2026-08-22, operator-authorised): leaf
counts are taken directly from d4's `s N` line with route D4ONLY - no CPOG,
no DRAT.  The total is an INDEPENDENT DERIVATION that still TRUSTS d4; it is
NOT a certified count and both the ledger routes and the result line say so.
A workdir stays in the mode it was started in: a ledger with D4ONLY leaves is refused at startup
without --uncertified, and a ledger with CPOG or DRAT0 leaves is refused with it (`FATAL: resume:`,
exit 2, before any tool runs).  The word in the result line is taken from the routes of the leaves.

Checkpoint/resume (eviction-safety, 2026-08-21): every terminal event is
appended to WORKDIR/ledger.tsv and fsync'd THE MOMENT it happens - LEAF lines
carry the piece's certified count + route, SPLIT lines record that a piece
was split (so resume does not re-attempt it).  On startup the ledger is
replayed: recorded leaves are not re-run, recorded splits re-expand without
re-attempting.  The final total is summed FROM THE LEDGER, not from memory.
An eviction therefore costs only the in-flight pieces.  A malformed ledger
line aborts the run (fail-closed).

Failure classification per attempt:
  SPLIT-RETRYABLE: d4 rc!=0 / timeout / no count line; cadical timeout;
     cpog-gen rc!=0 (memory/disk/timeout kill) ; projected CPOG > disk gate.
  FATAL (soundness alarm, run aborts, NO total claimed): cpog-gen rc==0 but
     cpog-check lacks FULL-PROOF SUCCESS, or certified != d4 count.

2026-11-05 (Q-1051 Phase A, Fable's pre-publication items P3/P4 and Q-1055; Fable
claude-fable-5-1).  Five changes, each red-tested before the n=12 run:
  P3.1 BOUNDED CAPTURE.  run() no longer holds a tool's whole stdout in memory
     (Q-424 defect b: cpog-check prints two `Looking for clause` lines per
     clause lookup, 7.7 GB at n=9, and the capture OOM-killed a 15 GiB box).
     The merged stdout+stderr stream is read in 1 MiB chunks; only the last
     TAIL_BYTES are kept, and the markers in STREAM_MARKERS are also watched
     over the WHOLE stream, so an `ERROR.` printed early and buried under
     later output is still seen (a rejection must never be reclassified as
     "killed/incomplete" because its line scrolled out of the tail).
  P3.2 PER-PIECE TAILS KEPT.  Each stage's tail is written to
     WORKDIR/<tag>/{d4,cad,dt,gen,chk}.tail and is NOT deleted without --keep,
     so the per-leaf verdict lines (FULL-PROOF SUCCESS / Regular model count /
     s VERIFIED) can be grepped after the proofs are gone.
  P3.3 proofs.tsv.  One fsync'd line per LEAF, written by the main thread
     immediately BEFORE the ledger LEAF line:
       <tag> <route> <count> <sha256 piece.cnf> <sha256 proof> <proof bytes> <check wall s>
     (proof = piece.cpog for CPOG, piece.drat for DRAT0).  It identifies each
     certificate once its bytes are deleted, as SAT_CLI.md identifies n=9's.
  P4.1 CNF BINDING.  WORKDIR/source.sha256 holds the sha256 of the source CNF;
     a resume against a different CNF dies before touching the ledger.
  P4.2 SPLIT WITNESS IN THE LEDGER.  SPLIT rows are `SPLIT <tag> <how> -` with
     how = clause#N (1-based index into the source clauses) or cube-varV; on
     resume the regenerated witness must equal the recorded one (die if not).
     scripts/n12_partition_all.py regenerates every parent/child pair from the
     ledger and runs scripts/q424_partition_check.py on each split.
  Also: --bin DIR (or $SATCERT_BIN) replaces the hardcoded ~/satcert/bin (the
     n=12 run's toolchain lived in ~/tools/bin); the
     run log opens with DRIVER_SHA256=, SOURCE_SHA256= and one TOOL_SHA256 line
     per binary, so a log is self-identifying against the pinned toolchain.

2026-11-22 (Q-1093; Claude Fable 5.2).  STRONGEST CHECKING BY DEFAULT.  Every leaf is now also
checked in-line by a formally verified Lean 4 checker, and the result line depends on it.
  LEAN_CPOG (route CPOG), after cpog-check has accepted the proof:
     `checker --count piece.cnf piece.cpog`  (the VerifiedChecker shipped with CPOG).
     PASS = rc 0 + a whole line `PROOF SUCCESSFUL` + exactly one `Model count: N` line with
     N equal to the d4 count and the cpog-check count.
  LEAN_LRAT (route DRAT0), after drat-trim has printed `s VERIFIED`:
     a second solve `cadical --no-binary --lrat --unsat -q piece.cnf piece.lrat` (rc 20), then
     `lratcheck piece.cnf piece.lrat` (scripts/lratcheck/, the LRAT checker shipped with Lean 4).
     PASS = rc 0 + exactly one whole line `LRAT_LEAN=VERIFIED`.
     drat-trim is NOT in the LRAT path: `drat-trim -L` keeps the DRAT lemma numbering, with
     gaps, and the Lean checker needs consecutive ids; cadical's own LRAT has them.  drat-trim
     still checks the DRAT proof, and proofs.tsv still records the DRAT's sha256.
  DEFAULTS (each stated here because a default that is not written down is not a default):
     Lean checks        ON.  `--no-lean` turns both off; `--uncertified` implies it.
     LEAN_CPOG binary   --lean-cpog PATH, else $SATCERT_LEAN_CPOG, else <bin>/checker
     LEAN_LRAT binary   --lean-lrat PATH, else $SATCERT_LEAN_LRAT, else <bin>/lratcheck
     A missing binary stops the run before any piece is tried (never a silent skip).
     memory admission   a Lean check starts only when
                          reserve <= MemAvailable - headroom - (unrealised part of every
                                     reservation already in flight)
                        reserve = --lean-rss-factor (3.7) x proof bytes + --lean-margin-mb (512)
                        for LEAN_CPOG (measured 3.53-3.65 bytes of RSS per proof byte), and
                        --lean-lrat-factor (16) x LRAT bytes + the same margin for LEAN_LRAT
                        (measured 25 MB at 2.7 MB of LRAT).  headroom = --lean-headroom-mb
                        (default: 8 % of MemTotal, at least 2048 MB; the n=12 pass kept 20 GB
                        of 256 GB free).  The factor is a typical value, not a bound: 3.37-3.92
                        was measured on 2-4 GB proofs and more on small ones; the margin and
                        the headroom carry the difference.
                        This is the admission rule of scripts/n12lean_run.py.  --vcap-kb does
                        not bound a Lean check; this rule does.
     address-space cap  max(8 GiB, 8 x proof bytes + 4 GiB) per Lean check (n12lean_run.py's),
                        and never more than this process's own hard limit.
     wall budget        --timeout, as for every other tool; LEAN_NUM_THREADS=1.
  CLASSIFICATION of a Lean outcome:
     FATAL (soundness alarm, no total claimed): `PROOF FAILED`; `PROOF SUCCESSFUL` with a wrong,
        missing or repeated count line or rc != 0; rc 0/1 with no verdict; cadical --lrat rc 10
        on a piece whose DRAT refutation was just verified; rc 20 but no LRAT file;
        `LRAT_LEAN=REJECTED`; `LRAT_LEAN=ERROR`; any lratcheck exit without `LRAT_LEAN=VERIFIED`
        that is not a resource kill.
     SPLIT-RETRYABLE: a resource kill of the Lean check (timeout, signal, `out of memory`); a
        reservation that can never fit this host (reserve > MemTotal - headroom); a reservation
        that did not fit within --timeout; cadical --lrat rc other than 10 or 20.
        So on a small host the Lean leg can force smaller leaves than the C leg alone would.
  proofs.tsv has NINE columns: the seven above, then <LEAN_CPOG> <LEAN_LRAT>, each one of
     PASS | SKIPPED (--no-lean) | - (the other route's column).  A FAIL is never written:
     a leaf whose Lean check fails is not a leaf.
  RESULT LINE.  `DECOMP_RESULT=PASS (certified total matches expected N; LEAN_CPOG=PASS a/a
     LEAN_LRAT=PASS b/b)` needs every CPOG leaf's column 8 and every DRAT0 leaf's column 9 to be
     PASS, counted from proofs.tsv against the ledger.  With --no-lean the line reads
     `DECOMP_RESULT=PASS (certified total matches expected N; LEAN=SKIPPED)`.  If any leaf lacks
     its PASS the line is `DECOMP_RESULT=FAIL (Lean checks incomplete: ...)` and no total is
     printed.
  RESUME.  Without --no-lean, a ledger whose recorded leaves lack a Lean PASS in proofs.tsv
     (written with --no-lean, or by the driver before this change) stops the run at startup.
     Resume such a workdir with --no-lean and check it afterwards with scripts/n12lean_run.py
     and scripts/lrat_run.py, which is how the n=12 and n=10 pieces were checked.
"""
import argparse, hashlib, os, re, resource, select, subprocess, sys, threading, time

BIN = os.path.expanduser(os.environ.get("SATCERT_BIN", "~/satcert/bin"))

TAIL_BYTES = 65536                  # ~900 lines of cpog-check chatter; Q-424's chk.tail was 40
CHUNK = 1 << 20
STREAM_MARKERS = (b"FULL-PROOF SUCCESS", b"ERROR.", b"bad_alloc", b"Killed", b"s VERIFIED")
TOOLS = ("d4", "cpog-gen", "cpog-check", "cadical", "drat-trim")


def die(msg):
    print("FATAL: " + msg)
    sys.exit(2)


def sha256_file(path, bufsize=1 << 20):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while True:
            b = f.read(bufsize)
            if not b:
                break
            h.update(b)
    return h.hexdigest()


def fsync_append(path, line):
    """Durable one-line append: write, flush, fsync before returning."""
    with open(path, "a") as f:
        f.write(line)
        f.flush()
        os.fsync(f.fileno())


def ledger_append(path, kind, tag, route="-", count="-"):
    """Durable one-line checkpoint; called the moment a piece reaches a
    terminal state (LEAF = certified, SPLIT = expanded).  fsync before
    returning so an eviction can lose only in-flight pieces.  For SPLIT rows
    the third column carries the witness (clause#N / cube-varV)."""
    fsync_append(path, "%s\t%s\t%s\t%s\n" % (kind, tag, route, count))


def proofs_append(path, tag, route, count, cnf_sha, proof_sha, proof_bytes, check_wall,
                  lean_cpog, lean_lrat):
    fsync_append(path, "%s\t%s\t%d\t%s\t%s\t%d\t%.1f\t%s\t%s\n"
                 % (tag, route, count, cnf_sha, proof_sha, proof_bytes, check_wall,
                    lean_cpog, lean_lrat))


def ledger_load(path):
    """Replay the ledger.  Returns (leaves {tag: (route, count)},
    splits {tag: how}).  Malformed lines abort - a half-trusted checkpoint is
    worse than a restart."""
    leaves, splits = {}, {}
    if not os.path.exists(path):
        return leaves, splits
    for ln, line in enumerate(open(path), 1):
        parts = line.rstrip("\n").split("\t")
        if len(parts) != 4 or parts[0] not in ("LEAF", "SPLIT"):
            die("ledger %s line %d malformed: %r" % (path, ln, line))
        kind, tag, route, count = parts
        if kind == "LEAF":
            if route not in ("CPOG", "DRAT0", "D4ONLY") or not count.isdigit():
                die("ledger %s line %d malformed LEAF: %r" % (path, ln, line))
            if route == "DRAT0" and int(count) != 0:      # a piece with an UNSAT proof has no models
                die("ledger %s line %d: DRAT0 leaf with count %s: %r" % (path, ln, count, line))
            leaves[tag] = (route, int(count))
        else:
            splits[tag] = route            # the witness: clause#N / cube-varV / "-" (pre-P4 ledgers)
    return leaves, splits


def units_tag(units):
    return "p" + ("_".join(str(u).replace("-", "m") for u in units) or "root")


def read_cnf(p):
    header, clauses = None, []
    for line in open(p):
        if line.startswith("p cnf"):
            header = line.split(); continue
        if line[:1] == "c" or not line.strip():
            continue
        clauses.append([int(t) for t in line.split()[:-1]])
    if header is None or len(clauses) != int(header[3]):
        die("CNF parse mismatch in %s" % p)
    return int(header[2]), clauses


def witnessed_xo_clauses(clauses):
    """Clauses |C|>=3 whose literal pairs are all excluded by binary clauses
    of the formula (syntactic witnesses), in file order."""
    bins = set()
    for c in clauses:
        if len(c) == 2:
            bins.add(frozenset(c))
    out = []
    for idx, c in enumerate(clauses):
        if len(c) < 3:
            continue
        if all(frozenset((-a, -b)) in bins
               for i, a in enumerate(c) for b in c[i + 1:]):
            out.append((idx, list(c)))
    return out


def run(argv, timeout, vcap_kb, cwd, tail_path=None, on_spawn=None):
    """Run one tool under /usr/bin/time + timeout + prlimit, streaming its
    merged stdout/stderr.  Returns (rc, tail_text, rss_kb, wall_s, seen) where
    tail_text is the decoded last TAIL_BYTES of the stream (first partial line
    dropped when truncated) and seen is the set of STREAM_MARKERS observed
    anywhere in the stream.  Memory held: O(TAIL_BYTES + CHUNK), never O(stream).

    prlimit (util-linux) applies RLIMIT_AS to the tool without preexec_fn,
    which is documented thread-unsafe - this runner executes from a
    ThreadPoolExecutor (2026-08-22 fix: the fork-based process pool left
    orphaned workers parked in futex_do_wait when the driver was killed,
    and fork start-method + management threads risks inherited-lock hangs)."""
    tool = os.path.basename(argv[0])
    argv = ["/usr/bin/time", "-f", "TIMERSSKB=%M",
            "timeout", "-k", "30", str(int(timeout)),
            "prlimit", "--as=%d" % (vcap_kb * 1024)] + argv
    t0 = time.time()
    deadline = t0 + timeout + 90
    seen, total, tail = set(), 0, b""
    keep = max(len(m) for m in STREAM_MARKERS) - 1
    try:
        p = subprocess.Popen(argv, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                             stdin=subprocess.DEVNULL, cwd=cwd)
    except OSError as e:
        return -98, "[spawn failed: %s]" % e, -1, time.time() - t0, seen
    if on_spawn is not None:                 # Q-1093: the Lean memory gate measures this process tree
        on_spawn(p.pid)
    # 2026-11-08 (n=10 run): cpog-check prints one unconditional "Looking for clause" line per
    # clause lookup (cpog-check.c:692,707; ~12 bytes of text per proof byte, not gated by -v).  Reading that
    # through this Python loop capped 28 concurrent checks at ~5 % CPU each on the n=10 host.  Drop those lines in
    # a C-speed filter per tool.  No STREAM_MARKER and no verdict line ("CHECK: ...", "TIMERSSKB=") can occur
    # on a dropped line; rc is still the tool's own (p.wait()).  Other tools are read exactly as before.
    flt = None
    if tool == "cpog-check":
        flt = subprocess.Popen(["grep", "-a", "-v", "^Looking for clause"],
                               stdin=p.stdout, stdout=subprocess.PIPE)
        p.stdout.close()                 # grep holds the only read end now; EOF reaches it when the tool exits
    fd = (flt.stdout if flt is not None else p.stdout).fileno()
    outer_timeout = False
    while True:
        remaining = deadline - time.time()
        if remaining <= 0:
            outer_timeout = True
            break
        r, _, _ = select.select([fd], [], [], remaining)
        if not r:
            outer_timeout = True
            break
        chunk = os.read(fd, CHUNK)
        if not chunk:
            break
        total += len(chunk)
        window = tail[-keep:] + chunk
        for m in STREAM_MARKERS:
            if m not in seen and m in window:
                seen.add(m)
        tail = (tail + chunk)[-TAIL_BYTES:]
    if outer_timeout:
        try:
            p.kill()
        except OSError:
            pass
    if flt is not None:
        flt.stdout.close()
        if outer_timeout:
            try:
                flt.kill()
            except OSError:
                pass
        flt.wait()
    p.stdout.close()
    rc = p.wait()
    if outer_timeout:
        rc = -99
        tail += b"\n[outer timeout]\n"
    if total > TAIL_BYTES:
        nl = tail.find(b"\n")
        if nl >= 0:
            tail = tail[nl + 1:]
    out = tail.decode("utf-8", "replace")
    if tail_path is not None:
        try:
            with open(tail_path, "wb") as f:
                f.write(("[stream bytes=%d rc=%d markers=%s]\n"
                         % (total, rc, ",".join(sorted(m.decode() for m in seen)))).encode())
                f.write(tail)
        except OSError:
            pass
    m = re.findall(r"TIMERSSKB=(\d+)", out)
    return rc, out, (int(m[-1]) if m else -1), time.time() - t0, seen


# ---- Q-1093: in-line Lean checks (verdict parsers, memory admission) -----------------------------------
def lean_cpog_verdict(out, rc, expected):
    """VerifiedChecker `checker --count`.  PASS only for rc 0 + whole line PROOF SUCCESSFUL + exactly
    one `Model count:` line equal to `expected`; RETRY for a resource kill with no verdict; else FAIL.
    (The rule of n12lean_run.py's Lean.verdict.)"""
    counts = re.findall(r"(?m)^Model count: (\d+)\s*$", out)
    if re.search(r"(?m)^PROOF FAILED\s*$", out):
        return "FAIL"
    if re.search(r"(?m)^PROOF SUCCESSFUL\s*$", out):
        if rc == 0 and len(counts) == 1 and int(counts[0]) == expected:
            return "PASS"
        return "FAIL"                              # success line but wrong/absent/repeated count or rc != 0
    if rc >= 124 or rc < 0 or rc not in (0, 1) or "out of memory" in out or "bad_alloc" in out:
        return "RETRY"                             # timeout -k / signal / prlimit kill / OOM, no verdict
    return "FAIL"                                  # exited rc 0/1 without any verdict line


def lean_lrat_verdict(out, rc):
    """scripts/lratcheck.  PASS only for rc 0 + exactly one whole line `LRAT_LEAN=VERIFIED`; RETRY for
    a resource kill with no verdict line; else FAIL (REJECTED, ERROR, or no verdict)."""
    v = [ln.strip("\r") for ln in out.split("\n") if ln.strip("\r").startswith("LRAT_LEAN=")]
    if rc == 0 and v == ["LRAT_LEAN=VERIFIED"]:
        return "PASS"
    if not v and (rc >= 124 or rc < 0 or "out of memory" in out or "bad_alloc" in out):
        return "RETRY"
    return "FAIL"


def meminfo_b(key):
    for ln in open("/proc/meminfo"):
        if ln.startswith(key + ":"):
            return int(ln.split()[1]) * 1024
    raise RuntimeError("no %s in /proc/meminfo" % key)


def proc_tree_rss(roots):
    """RSS (bytes) of every process whose ancestry reaches a pid in `roots`, one /proc scan
    (n12lean_run.py's)."""
    ppid, rss = {}, {}
    for d in os.listdir("/proc"):
        if not d.isdigit():
            continue
        try:
            with open("/proc/%s/stat" % d) as f:
                s = f.read()
            fld = s[s.rfind(")") + 2:].split()
            ppid[int(d)] = int(fld[1])
            rss[int(d)] = int(fld[21]) * 4096
        except (OSError, IndexError, ValueError):
            pass
    out = {r: 0 for r in roots}
    for pid in rss:
        p, hops = pid, 0
        while p > 1 and hops < 64:
            if p in out:
                out[p] += rss[pid]
                break
            p = ppid.get(p, 0)
            hops += 1
    return out


class LeanGate:
    """Memory admission for the in-line Lean checks: the rule of n12lean_run.py's scheduler.  A check
    with reservation R is admitted when
        R <= MemAvailable - headroom - sum over in-flight checks of max(0, reserve_i - RSS_i)
    where RSS_i is the measured resident set of that check's process tree (the part of its reservation
    that MemAvailable already shows).  The proof file is already on disk (or in tmpfs, where
    MemAvailable already excludes it) when the reservation is taken, so no bytes are added for it."""

    def __init__(self, headroom_b, poll_s=2.0):
        self.headroom_b, self.poll_s = int(headroom_b), poll_s
        self.cv = threading.Condition()
        self.inflight = {}                         # key -> [reserve, pid or None]

    def unrealised(self):
        pids = [v[1] for v in self.inflight.values() if v[1]]
        rss = proc_tree_rss(pids) if pids else {}
        return sum(max(0, v[0] - rss.get(v[1] or -1, 0)) for v in self.inflight.values())

    def host_budget_b(self):
        return meminfo_b("MemTotal") - self.headroom_b

    def acquire(self, key, reserve, max_wait_s):
        """-> "OK" (reserved; call release), "NEVER" (larger than the host), "TIMEOUT"."""
        if reserve > self.host_budget_b():
            return "NEVER"
        deadline = time.time() + max_wait_s
        with self.cv:
            while True:
                if reserve <= meminfo_b("MemAvailable") - self.headroom_b - self.unrealised():
                    self.inflight[key] = [int(reserve), None]
                    return "OK"
                if time.time() >= deadline:
                    return "TIMEOUT"
                self.cv.wait(self.poll_s)

    def set_pid(self, key, pid):
        with self.cv:
            if key in self.inflight:
                self.inflight[key][1] = pid

    def release(self, key):
        with self.cv:
            self.inflight.pop(key, None)
            self.cv.notify_all()


def lean_run(lean, leg, key, argv, proof_bytes, timeout, cwd, tail_path):
    """One admitted Lean check.  -> (state, rc, out, rss_kb, wall_s, wait_s); state is "RAN", or the
    SPLIT reason when the reservation was refused; wait_s is the time spent waiting for memory."""
    factor = lean["rss_factor"] if leg == "lean-cpog" else lean["lrat_factor"]
    reserve = int(factor * proof_bytes + lean["margin_b"])
    gate = lean["gate"]
    t_w = time.time()
    got = gate.acquire(key, reserve, timeout)
    wait = time.time() - t_w
    if got == "NEVER":
        return ("%s reservation %dMB > host budget %dMB"
                % (leg, reserve // 1000000, gate.host_budget_b() // 1000000)), 0, "", -1, 0.0, wait
    if got == "TIMEOUT":
        return "%s admission timeout" % leg, 0, "", -1, 0.0, wait
    try:
        as_kb = max(8 << 30, 8 * proof_bytes + (4 << 30)) // 1024
        hard = resource.getrlimit(resource.RLIMIT_AS)[1]
        if hard != resource.RLIM_INFINITY:       # prlimit cannot raise a hard limit: ask for no more,
            as_kb = min(as_kb, hard // 1024)     # so a check that needs more ends as a resource kill
        rc, out, rss, w, seen = run(argv, timeout, as_kb, cwd, tail_path,
                                    on_spawn=lambda pid: gate.set_pid(key, pid))
    finally:
        gate.release(key)
    return "RAN", rc, out, rss, w, wait


def lean_cpog_leg(lean, tag, cnf, cpog, expected, timeout, cwd, tail_path, res):
    """-> None on PASS, else (status, why) with status FATAL or SPLIT."""
    state, rc, out, rss, w, wait = lean_run(lean, "lean-cpog", tag,
                                            [lean["cpog"], "--count", cnf, cpog],
                                            os.path.getsize(cpog), timeout, cwd, tail_path)
    if state != "RAN":
        return "SPLIT", state
    res["lean_rss_kb"], res["lean_wall"], res["lean_wait"] = rss, w, wait
    v = lean_cpog_verdict(out, rc, expected)
    if v == "PASS":
        return None
    if v == "RETRY":
        return "SPLIT", "lean-cpog killed/incomplete rc=%d" % rc
    return "FATAL", ("the Lean CPOG checker did NOT accept a proof cpog-check accepted (rc=%d): %s"
                     % (rc, out[-300:].replace("\n", " | ")))


def lean_lrat_leg(lean, tag, cnf, lrat, timeout, vcap_kb, cwd, tails, res):
    """-> None on PASS, else (status, why) with status FATAL or SPLIT."""
    rc, out, rss, w, seen = run([os.path.join(BIN, "cadical"), "--no-binary", "--lrat", "--unsat",
                                 "-q", cnf, lrat], timeout, vcap_kb, cwd, tails["cadl"])
    res["rss_kb"] = max(res["rss_kb"], rss)
    if rc == 10:
        return "FATAL", "cadical --lrat says SAT on a piece whose DRAT refutation drat-trim verified"
    if rc != 20:
        return "SPLIT", "cadical-lrat rc=%d" % rc
    if not os.path.exists(lrat) or os.path.getsize(lrat) == 0:
        return "FATAL", "cadical --lrat rc=20 but no LRAT proof was written"
    res["lrat_bytes"] = os.path.getsize(lrat)
    state, rc, out, rss, w, wait = lean_run(lean, "lean-lrat", tag, [lean["lrat"], cnf, lrat],
                                            res["lrat_bytes"], timeout, cwd, tails["lrat"])
    if state != "RAN":
        return "SPLIT", state
    res["lean_rss_kb"], res["lean_wall"], res["lean_wait"] = rss, w, wait
    v = lean_lrat_verdict(out, rc)
    if v == "PASS":
        return None
    if v == "RETRY":
        return "SPLIT", "lean-lrat killed/incomplete rc=%d" % rc
    return "FATAL", ("the Lean LRAT checker did NOT verify cadical's LRAT proof (rc=%d): %s"
                     % (rc, out[-300:].replace("\n", " | ")))


def proofs_lean_load(path):
    """{tag: (route, LEAN_CPOG, LEAN_LRAT)} from proofs.tsv, last row per tag; a seven-column row
    (the driver before Q-1093) reads as ("-", "-").  Any other shape aborts."""
    out = {}
    if not os.path.exists(path):
        return out
    for ln, line in enumerate(open(path), 1):
        p = line.rstrip("\n").split("\t")
        if len(p) == 7:
            out[p[0]] = (p[1], "-", "-")
        elif len(p) == 9 and p[7] in ("PASS", "SKIPPED", "-") and p[8] in ("PASS", "SKIPPED", "-"):
            out[p[0]] = (p[1], p[7], p[8])
        else:
            die("proofs %s line %d malformed: %r" % (path, ln, line))
    return out


def lean_census(led_leaves, cols):
    """-> (cpog_pass, cpog_leaves, lrat_pass, lrat_leaves, tags lacking their Lean PASS)."""
    cp = ct = lp = lt = 0
    lack = []
    for tag, (route, _) in led_leaves.items():
        r, c8, c9 = cols.get(tag, (None, "-", "-"))
        ok = False
        if route == "CPOG":
            ct += 1
            ok = (r == "CPOG" and c8 == "PASS")
            cp += ok
        elif route == "DRAT0":
            lt += 1
            ok = (r == "DRAT0" and c9 == "PASS")
            lp += ok
        if not ok:
            lack.append(tag)
    return cp, ct, lp, lt, sorted(lack)
# --------------------------------------------------------------------------------------------------------


def attempt_piece(src_clauses, nvars, units, workdir, timeout, vcap_kb,
                  disk_gate_mb, keep, uncertified=False, lean=None):
    """Try to certify piece = original clauses + unit(units).
    Returns dict with status in {OK, OK-UNSAT, SPLIT, FATAL}."""
    tag = units_tag(units)
    d = os.path.join(workdir, tag)
    os.makedirs(d, exist_ok=True)
    # 2026-11-08 (n=10 run): if SATCERT_PIECE_TMP is set, the piece files (cnf/nnf/cpog/drat) are
    # written under that directory (a tmpfs on the n=10 host, whose 200 MB/s disk was saturated by concurrent
    # cpog-gen writers); the *.tail files, ledger.tsv and proofs.tsv stay in workdir exactly as before.
    pd = os.path.join(os.environ["SATCERT_PIECE_TMP"], tag) if os.environ.get("SATCERT_PIECE_TMP") else d
    os.makedirs(pd, exist_ok=True)
    cnf = os.path.join(pd, "piece.cnf")
    nnf, cpog, drat, lrat = (os.path.join(pd, "piece." + e) for e in ("nnf", "cpog", "drat", "lrat"))
    tails = {s: os.path.join(d, s + ".tail")
             for s in ("d4", "cad", "dt", "gen", "chk", "lean", "cadl", "lrat")}
    with open(cnf, "w") as f:
        f.write("p cnf %d %d\n" % (nvars, len(src_clauses) + len(units)))
        for c in src_clauses:
            f.write(" ".join(map(str, c)) + " 0\n")
        for u in units:
            f.write("%d 0\n" % u)
    res = {"tag": tag, "units": units, "count": None, "route": "-",
           "status": "SPLIT", "why": "", "rss_kb": -1, "cpog_bytes": 0,
           "wall_s": 0.0, "cpu_s": 0.0,
           "cnf_sha": None, "proof_sha": None, "proof_bytes": 0, "check_wall": 0.0,
           "lean_cpog": "-", "lean_lrat": "-", "lean_wall": 0.0, "lean_rss_kb": -1,
           "lean_wait": 0.0, "lrat_bytes": 0}
    t0 = time.time()
    try:
        res["cnf_sha"] = sha256_file(cnf)
        rc, out, rss, w, seen = run([os.path.join(BIN, "d4"), "-dDNNF", cnf,
                                     "-out=" + nnf], timeout, vcap_kb, d, tails["d4"])
        res["rss_kb"] = max(res["rss_kb"], rss)
        m = re.findall(r"(?m)^s (\d+)\s*$", out)
        if rc != 0 or not m:
            res["why"] = "d4 rc=%d" % rc
            return res                                   # SPLIT
        d4_count = int(m[-1])
        if uncertified:
            # operator-authorised d4-only mode: trust d4, no proof stage
            res.update(count=d4_count, status="OK", route="D4ONLY")
            return res
        if d4_count == 0:
            rc, out, rss, w, seen = run([os.path.join(BIN, "cadical"), "--no-binary",
                                         "--unsat", "-q", cnf, drat],
                                        timeout, vcap_kb, d, tails["cad"])
            res["rss_kb"] = max(res["rss_kb"], rss)
            if rc != 20:
                res["why"] = "cadical rc=%d" % rc
                return res                               # SPLIT
            rc, out, rss, w, seen = run([os.path.join(BIN, "drat-trim"), cnf, drat],
                                        timeout, vcap_kb, d, tails["dt"])
            res["rss_kb"] = max(res["rss_kb"], rss)
            # whole-line verdict (drat-trim prefixes lines with a bare CR on some builds)
            if not any(ln.strip("\r") == "s VERIFIED" for ln in out.split("\n")):
                res["why"] = "drat-trim not VERIFIED (rc=%d)" % rc
                return res                               # SPLIT (retry deeper)
            res.update(proof_sha=sha256_file(drat), proof_bytes=os.path.getsize(drat),
                       check_wall=w)
            if lean is not None:                         # Q-1093: cadical --lrat -> lratcheck
                bad = lean_lrat_leg(lean, tag, cnf, lrat, timeout, vcap_kb, d, tails, res)
                if bad is not None:
                    res.update(status=bad[0], why=bad[1])
                    return res                           # FATAL, or SPLIT (retry deeper)
            res["lean_lrat"] = "PASS" if lean is not None else "SKIPPED"
            res.update(count=0, status="OK-UNSAT", route="DRAT0")
            return res
        # disk gate before cpog-gen (measured 759-894 bytes CPOG per nnf byte)
        proj_mb = os.path.getsize(nnf) * 900 / 1e6
        if proj_mb > disk_gate_mb:
            res["why"] = "CPOG projection %.0fMB > disk gate %dMB" % (proj_mb, disk_gate_mb)
            return res                                   # SPLIT
        rc, out, rss, w, seen = run([os.path.join(BIN, "cpog-gen"), cnf, nnf, cpog],
                                    timeout, vcap_kb, d, tails["gen"])
        res["rss_kb"] = max(res["rss_kb"], rss)
        if rc != 0 or not os.path.exists(cpog):
            res["why"] = "cpog-gen rc=%d" % rc
            return res                                   # SPLIT
        res["cpog_bytes"] = os.path.getsize(cpog)
        rc, out, rss, w, seen = run([os.path.join(BIN, "cpog-check"), cnf, cpog],
                                    timeout, vcap_kb, d, tails["chk"])
        res["rss_kb"] = max(res["rss_kb"], rss)
        # verdict = a WHOLE line that begins with the token (sat.py's rule since 2026-10-29)
        full = any(re.match(r"(?:CHECK: )?FULL-PROOF SUCCESS\b", ln.rstrip("\r"))
                   for ln in out.split("\n"))
        if not full:
            # A checker VERDICT (ERROR. line, rc 0/1, no kill signature) is a
            # soundness alarm; a resource kill (timeout/OOM) is retryable by
            # splitting deeper.  `seen` covers the WHOLE stream, `out` the tail.
            killed = rc in (124, 137, -9, -99) or rc >= 128 or \
                     b"bad_alloc" in seen or b"Killed" in seen
            if not killed and rc in (0, 1) and (b"ERROR." in seen):
                res.update(status="FATAL",
                           why="cpog-check REJECTED the proof: "
                               + out[-200:].replace("\n", " | "))
                return res
            res["why"] = "cpog-check killed/incomplete rc=%d" % rc
            return res                                   # SPLIT
        m = re.findall(r"(?m)^CHECK: Regular model count = (\d+)\s*$", out)
        if not m:
            res.update(status="FATAL", why="FULL-PROOF but no count line")
            return res
        certified = int(m[-1])
        if certified != d4_count:
            res.update(status="FATAL",
                       why="certified %d != d4 %d" % (certified, d4_count))
            return res
        if lean is not None:                             # Q-1093: the verified CPOG checker
            bad = lean_cpog_leg(lean, tag, cnf, cpog, certified, timeout, d, tails["lean"], res)
            if bad is not None:
                res.update(status=bad[0], why=bad[1])
                return res                               # FATAL, or SPLIT (retry deeper)
        res["lean_cpog"] = "PASS" if lean is not None else "SKIPPED"
        res.update(proof_sha=sha256_file(cpog), proof_bytes=res["cpog_bytes"], check_wall=w)
        res.update(count=certified, status="OK", route="CPOG")
        return res
    finally:
        res["wall_s"] = time.time() - t0
        res["cpu_s"] = res["wall_s"]   # single-threaded stages, sequential
        if not keep:
            for f in (nnf, cpog, drat, lrat, cnf):     # the *.tail files stay
                if os.path.exists(f):
                    try:
                        os.remove(f)
                    except OSError:
                        pass
            if pd != d:                                # tmpfs piece dir: leave nothing behind
                try:
                    os.rmdir(pd)
                except OSError:
                    pass


def main():
    global BIN
    ap = argparse.ArgumentParser()
    ap.add_argument("cnf")
    ap.add_argument("--jobs", type=int, default=8)
    ap.add_argument("--workdir", default="decomp_v3_work")
    ap.add_argument("--expect", type=int)
    ap.add_argument("--vcap-kb", type=int, required=True,
                    help="RAM budget per piece; parallelism = RAM/budget")
    ap.add_argument("--timeout", type=int, default=3600,
                    help="wall budget per tool invocation per piece")
    ap.add_argument("--disk-gate-mb", type=int, default=50000)
    ap.add_argument("--force-split-depth", type=int, default=0,
                    help="split pieces above this depth without attempting "
                         "(recursion-machinery validation)")
    ap.add_argument("--max-pieces", type=int, default=200000)
    ap.add_argument("--keep", action="store_true")
    ap.add_argument("--bin", default=BIN,
                    help="directory holding d4, cpog-gen, cpog-check, cadical, drat-trim "
                         "(default $SATCERT_BIN or ~/satcert/bin)")
    ap.add_argument("--uncertified", action="store_true",
                    help="d4-only counts (route D4ONLY): independent "
                         "derivation that TRUSTS d4; NOT a certified count")
    ap.add_argument("--no-lean", action="store_true",
                    help="skip the in-line Lean checks (LEAN_CPOG, LEAN_LRAT); the result line "
                         "then says LEAN=SKIPPED.  Default: both checks run and are required")
    ap.add_argument("--lean-cpog", default=None,
                    help="the VerifiedChecker binary (default $SATCERT_LEAN_CPOG or <bin>/checker)")
    ap.add_argument("--lean-lrat", default=None,
                    help="the lratcheck binary (default $SATCERT_LEAN_LRAT or <bin>/lratcheck)")
    ap.add_argument("--lean-rss-factor", type=float, default=3.7,
                    help="LEAN_CPOG reservation per proof byte (default 3.7)")
    ap.add_argument("--lean-lrat-factor", type=float, default=16.0,
                    help="LEAN_LRAT reservation per LRAT byte (default 16)")
    ap.add_argument("--lean-margin-mb", type=int, default=512)
    ap.add_argument("--lean-headroom-mb", type=int, default=None,
                    help="memory the Lean admission rule leaves free "
                         "(default: 8 %% of MemTotal, at least 2048)")
    a = ap.parse_args()
    a.workdir = os.path.abspath(a.workdir)
    a.cnf = os.path.abspath(a.cnf)
    BIN = os.path.abspath(os.path.expanduser(a.bin))
    os.environ["PATH"] = BIN + os.pathsep + os.environ.get("PATH", "")
    os.makedirs(a.workdir, exist_ok=True)

    print("DRIVER_SHA256=%s %s" % (sha256_file(os.path.abspath(__file__)), os.path.abspath(__file__)))
    for b in TOOLS:
        p = os.path.join(BIN, b)
        if not os.access(p, os.X_OK):
            die("missing binary " + b)
        print("TOOL_SHA256 %s=%s %s" % (b, sha256_file(p), os.path.realpath(p)))
    # Q-1093: the Lean checkers are required unless --no-lean (or --uncertified, which has no proofs)
    lean = None
    if a.no_lean or a.uncertified:
        print("LEAN=SKIPPED (%s)" % ("--uncertified" if a.uncertified else "--no-lean"))
    else:
        if a.lean_headroom_mb is None:
            a.lean_headroom_mb = max(2048, meminfo_b("MemTotal") * 8 // 100 // 1000000)
        lean = {"rss_factor": a.lean_rss_factor, "lrat_factor": a.lean_lrat_factor,
                "margin_b": a.lean_margin_mb * 1000000,
                "gate": LeanGate(a.lean_headroom_mb * 1000000)}
        for key, opt, env, name in (("cpog", a.lean_cpog, "SATCERT_LEAN_CPOG", "checker"),
                                    ("lrat", a.lean_lrat, "SATCERT_LEAN_LRAT", "lratcheck")):
            p = os.path.abspath(os.path.expanduser(
                opt or os.environ.get(env) or os.path.join(BIN, name)))
            if not os.path.isfile(p) or not os.access(p, os.X_OK):
                die("missing Lean checker %s at %s (set --lean-%s or $%s; or pass --no-lean, and "
                    "the result line will say LEAN=SKIPPED)" % (name, p, key, env))
            lean[key] = p
            print("TOOL_SHA256 %s=%s %s" % (name, sha256_file(p), os.path.realpath(p)))
        if lean["gate"].host_budget_b() <= 0:
            die("--lean-headroom-mb %d leaves no memory for a Lean check on this host "
                "(MemTotal %d MB)" % (a.lean_headroom_mb, meminfo_b("MemTotal") // 1000000))
        os.environ["LEAN_NUM_THREADS"] = "1"
        print("LEAN=ON rss_factor=%.2f lrat_factor=%.2f margin_mb=%d headroom_mb=%d "
              "host_budget_mb=%d"
              % (a.lean_rss_factor, a.lean_lrat_factor, a.lean_margin_mb, a.lean_headroom_mb,
                 lean["gate"].host_budget_b() // 1000000))
    # P4.1: bind the workdir (ledger, proofs) to this exact CNF
    src_sha = sha256_file(a.cnf)
    bind = os.path.join(a.workdir, "source.sha256")
    if os.path.exists(bind):
        prev = open(bind).read().split()[0]
        if prev != src_sha:
            die("ledger belongs to a different CNF: %s has %s, %s is %s"
                % (bind, prev, a.cnf, src_sha))
    else:
        fsync_append(bind, "%s  %s\n" % (src_sha, os.path.basename(a.cnf)))
    print("SOURCE_SHA256=%s %s" % (src_sha, a.cnf))
    nvars, clauses = read_cnf(a.cnf)
    xo = witnessed_xo_clauses(clauses)
    print("source=%s vars=%d clauses=%d witnessed-xo-clauses=%d jobs=%d "
          "vcap_kb=%d timeout=%d force_split_depth=%d bin=%s"
          % (a.cnf, nvars, len(clauses), len(xo), a.jobs, a.vcap_kb,
             a.timeout, a.force_split_depth, BIN))

    def children(units, depth):
        """Split piece `units`: next unused witnessed clause, else cube."""
        used_vars = {abs(u) for u in units}
        for idx, lits in xo:
            if not any(abs(l) in used_vars for l in lits):
                return [units + (l,) for l in lits], "clause#%d" % (idx + 1)
        for v in range(1, nvars + 1):          # cube fallback
            if v not in used_vars:
                return [units + (v,), units + (-v,)], "cube-var%d" % v
        die("piece %s cannot be split further" % (units,))

    ledger = os.path.join(a.workdir, "ledger.tsv")
    proofs = os.path.join(a.workdir, "proofs.tsv")
    done_leaves, done_splits = ledger_load(ledger)
    d4o = sum(1 for r, _ in done_leaves.values() if r == "D4ONLY")
    if d4o and not a.uncertified:
        die("resume: %d of %d recorded leaves have route D4ONLY (written with --uncertified; their counts are "
            "d4's, not certified). Resume with --uncertified, or start a fresh workdir."
            % (d4o, len(done_leaves)))
    if a.uncertified and len(done_leaves) != d4o:
        die("resume: --uncertified on a ledger with %d certified leaves (route CPOG or DRAT0). Resume "
            "without --uncertified, or start a fresh workdir." % (len(done_leaves) - d4o))
    if done_leaves or done_splits:
        print("RESUME: ledger has %d recorded leaves, %d recorded splits"
              % (len(done_leaves), len(done_splits)))
    if lean is not None and done_leaves:
        lack = lean_census(done_leaves, proofs_lean_load(proofs))[4]
        if lack:
            die("resume: %d of %d recorded leaves have no Lean PASS in proofs.tsv (first: %s). "
                "This workdir was written with --no-lean or by the driver before Q-1093. Resume "
                "it with --no-lean (the result line will say LEAN=SKIPPED) and check it with "
                "scripts/n12lean_run.py and scripts/lrat_run.py, or start a fresh workdir."
                % (len(lack), len(done_leaves), lack[0]))

    from concurrent.futures import ThreadPoolExecutor
    t0 = time.time()
    leaves, frontier, depth, total_attempted, resumed = [], [()], 0, 0, 0
    split_reasons = {}

    def record_leaf(r):
        if r["route"] in ("CPOG", "DRAT0"):
            proofs_append(proofs, r["tag"], r["route"], r["count"], r["cnf_sha"],
                          r["proof_sha"], r["proof_bytes"], r["check_wall"],
                          r["lean_cpog"], r["lean_lrat"])
        ledger_append(ledger, "LEAF", r["tag"], r["route"], str(r["count"]))

    with ThreadPoolExecutor(max_workers=a.jobs) as ex:
        while frontier:
            nxt, attempt_now = [], []
            for u in frontier:
                tg = units_tag(u)
                if tg in done_leaves:
                    route, cnt = done_leaves[tg]
                    leaves.append((depth, {"tag": tg, "units": u, "count": cnt,
                                           "route": route, "status": "OK(resumed)",
                                           "why": "", "rss_kb": -1,
                                           "cpog_bytes": 0, "wall_s": 0.0,
                                           "cpu_s": 0.0}))
                    resumed += 1
                elif tg in done_splits:
                    ch, how = children(u, depth)
                    if done_splits[tg] not in ("-", how):
                        die("ledger SPLIT %s recorded witness %s, regenerated %s"
                            % (tg, done_splits[tg], how))
                    nxt.extend(ch)
                    resumed += 1
                else:
                    attempt_now.append(u)
            if a.force_split_depth > depth:
                for u in attempt_now:
                    ch, how = children(u, depth)
                    print("depth %d: force-split %s via %s -> %d children"
                          % (depth, u or "(root)", how, len(ch)))
                    ledger_append(ledger, "SPLIT", units_tag(u), how)
                    nxt.extend(ch)
            else:
              chunks = [attempt_now[i:i + a.jobs * 40]
                        for i in range(0, len(attempt_now), a.jobs * 40)]
              for chunk in chunks:
                futs = {ex.submit(attempt_piece, clauses, nvars, u, a.workdir,
                                  a.timeout, a.vcap_kb, a.disk_gate_mb,
                                  a.keep, a.uncertified, lean): u for u in chunk}
                for fu, u in futs.items():
                    r = fu.result()
                    total_attempted += 1
                    if r["status"] == "FATAL":
                        print("FATAL piece %s: %s" % (r["tag"], r["why"]))
                        print("DECOMP_RESULT=FAIL (soundness alarm; no total claimed)")
                        sys.exit(1)
                    if r["status"] == "SPLIT":
                        ch, how = children(u, depth)
                        print("depth %d: %s needs split (%s) via %s -> %d children"
                              % (depth, r["tag"], r["why"], how, len(ch)))
                        key = re.sub(r"\d+", "N", r["why"])
                        split_reasons[key] = split_reasons.get(key, 0) + 1
                        ledger_append(ledger, "SPLIT", r["tag"], how)
                        nxt.extend(ch)
                    else:
                        record_leaf(r)
                        leaves.append((depth, r))
                        print("depth %d: %s %s route=%s count=%d rss=%.1fMB proof=%dB %.1fs"
                              % (depth, r["tag"], r["status"], r["route"], r["count"],
                                 r["rss_kb"] / 1024.0, r["proof_bytes"], r["wall_s"])
                              + (" LEAN_CPOG=%s LEAN_LRAT=%s lean_rss=%.1fMB lean_s=%.1f "
                                 "lean_wait_s=%.1f lrat=%dB"
                                 % (r["lean_cpog"], r["lean_lrat"], r["lean_rss_kb"] / 1024.0,
                                    r["lean_wall"], r["lean_wait"], r["lrat_bytes"])),
                              flush=True)
            if len(nxt) + len(leaves) > a.max_pieces:
                die("piece budget exceeded (%d)" % a.max_pieces)
            frontier, depth = nxt, depth + 1
    wall = time.time() - t0
    if resumed:
        print("RESUMED_PIECES=%d (not re-run)" % resumed)

    n_cpog = sum(1 for _, r in leaves if r["route"] == "CPOG")
    n_drat = sum(1 for _, r in leaves if r["route"] == "DRAT0")
    n_d4o = sum(1 for _, r in leaves if r["route"] == "D4ONLY")
    for dpt, r in (sorted(leaves, key=lambda x: x[1]["tag"])
                   if len(leaves) <= 10000 else []):
        print("  d%-2d %-28s %-8s route=%-5s count=%-14s rss=%9.1fMB "
              "cpog=%9.1fMB %8.1fs"
              % (dpt, r["tag"], r["status"], r["route"], r["count"],
                 r["rss_kb"] / 1024.0, r["cpog_bytes"] / 1e6, r["wall_s"]))
    print("LEAVES=%d (CPOG=%d DRAT0=%d D4ONLY=%d) ATTEMPTS=%d"
          % (len(leaves), n_cpog, n_drat, n_d4o, total_attempted))
    print("SPLIT_REASONS=%s" % ("; ".join("%s x%d" % kv for kv in sorted(split_reasons.items())) or "none"))
    print("PEAK_PIECE_RSS_MB=%.1f" % (max(r["rss_kb"] for _, r in leaves) / 1024.0))
    print("PEAK_PIECE_CPOG_MB=%.1f" % (max(r["cpog_bytes"] for _, r in leaves) / 1e6))
    if lean is not None:                         # resumed leaves were not measured in this run
        print("PEAK_LEAN_RSS_MB=%.1f SUM_LEAN_S=%.1f SUM_LEAN_WAIT_S=%.1f"
              % (max(r.get("lean_rss_kb", -1) for _, r in leaves) / 1024.0,
                 sum(r.get("lean_wall", 0.0) for _, r in leaves),
                 sum(r.get("lean_wait", 0.0) for _, r in leaves)))
    print("SUM_PIECE_CPU_S=%.1f" % sum(r["cpu_s"] for _, r in leaves))
    print("WALL_S=%.1f" % wall)
    led_leaves, _ = ledger_load(ledger)          # sum from the LEDGER (durable)
    tot = sum(cnt for _, cnt in led_leaves.values())
    mem_tot = sum(r["count"] for _, r in leaves)
    if tot != mem_tot or len(led_leaves) != len(leaves):
        print("DECOMP_RESULT=FAIL (ledger/memory mismatch: %d/%d leaves, %d vs %d)"
              % (len(led_leaves), len(leaves), tot, mem_tot))
        sys.exit(1)
    # Q-1093: the Lean columns are counted from the durable proofs.tsv against the ledger
    lean_note = "LEAN=SKIPPED"
    if lean is not None:
        cp, ct, lp, lt, lack = lean_census(led_leaves, proofs_lean_load(proofs))
        if lack:
            print("DECOMP_RESULT=FAIL (Lean checks incomplete: LEAN_CPOG PASS %d/%d, LEAN_LRAT "
                  "PASS %d/%d; first leaf without one: %s; no total claimed)"
                  % (cp, ct, lp, lt, lack[0]))
            sys.exit(1)
        lean_note = "LEAN_CPOG=PASS %d/%d LEAN_LRAT=PASS %d/%d" % (cp, ct, lp, lt)
    print("DECOMP_TOTAL=%d" % tot)
    if a.expect is not None:
        if tot != a.expect:
            print("DECOMP_RESULT=FAIL (total %d != expected %d)" % (tot, a.expect))
            sys.exit(1)
        lbl = "UNCERTIFIED-d4only" if n_d4o else "certified"      # from the leaves' routes, not the flag
        print("DECOMP_RESULT=PASS (%s total matches expected %d; %s)" % (lbl, a.expect, lean_note))
    else:
        print("DECOMP_RESULT=%s_TOTAL_NO_EXPECT (%s)"
              % ("UNCERTIFIED_D4ONLY" if n_d4o else "CERTIFIED", lean_note))


if __name__ == "__main__":
    main()
