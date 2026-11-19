#!/usr/bin/env bash
# R12b #8 (Q-286) — `solve.py --tr8-dof-merge` must refuse an undeclared extra shard
# and a bank.json that has changed since the shards were drawn.
#
# (a) The pool was checked for expected-MINUS-seen and never seen-MINUS-expected, so an
#     extra shard id outside the header's range merged silently. R12b's deterministic
#     fixture is an extra shard carrying zero draws and zero hits: it changes no
#     statistic, it is not "missing", and it passed. A stale NONZERO extra would have
#     merged too, and only a coincidental H-b failure would have caught it.
# (b) The header carries admitted_bank_sha256 and the merge never recomputed it, so a
#     template or marginal could be edited in place and the merge still exit 0. A digest
#     written and never checked is decoration.
#
# THREE-WAY, because a gate that refuses everything would "catch" both defects:
#   control        -> merge proceeds past both checks
#   extra shard    -> refused, naming the undeclared id
#   mutated bank   -> refused, quoting declared vs recomputed
# Verdict: TR8_MERGE_POOL_INTEGRITY=PASS|FAIL
set -uo pipefail
cd "$(dirname "$0")/.."
python3 - <<'PY'
import json, os, sys, tempfile, hashlib, subprocess, signal
# Q-1158 R2 (Codex Q1158 #9): Python's default SIGTERM ends the process without unwinding, so a TERM to this
# gate left the TemporaryDirectory below. TERM now raises SystemExit, which runs the `with` exits. (SIGKILL
# still cannot be cleaned up after, by anything.)
signal.signal(signal.SIGTERM, lambda _s, _f: sys.exit(128 + _s))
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
_q1158_private_tmp()   # Q-1158 R3: replaces the R2 handler above; each case's TemporaryDirectory is made inside the root

def digest(bank, marg, admitted):
    return hashlib.sha256("\n".join(
        "%s%d|%s|%s|%.6f" % (bank[i][0], bank[i][1], bank[i][2], bank[i][3], marg[i])
        for i in admitted).encode("utf-8")).hexdigest()

BANK = [("fam", 0, "le", "tmpl")]
MARG = [0.25]
ADMIT = [0]

def build(dirpath, extra_shard=False, mutate_bank=False, declared=None):
    # n_pool is required by _tr8_results_md (h["n_pool"] // h["n_shards"]). Omitting it made
    # the CONTROL crash with KeyError -- and the control only looked for refusal strings, so a
    # traceback read as "passed". A control that cannot fail is the defect this gate exists to
    # catch, so it now demands rc == 0 as well.
    # Every key the finish path reads, collected from h["..."] in _tr8_finish /
    # _tr8_results_md rather than discovered one KeyError at a time.
    # k_ladder is [1], not [4] (2026-10-03, batch 36, CX-279): the sampler refuses K above the
    # admitted bank size, and this fixture's bank has one admitted clause, so K=4 made the control
    # crash with "K = 4 exceeds the admitted bank size 1" before either check was reached.
    hdr = {"n_shards": 1, "n_pool": 10, "k_ladder": [1], "n_pred": 1, "pool": "p",
           "seed_root": "r", "calibration_draws": 10, "admission_band": [0.0, 1.0],
           "b_raw": 1, "b_admitted": 1, "r_kw": 0.25, "seeds": {},
           "admitted_bank_sha256": digest(BANK, MARG, ADMIT) if declared is None else declared[0]}
    def shard(i):
        return {"header": hdr, "shard": i, "hits": {"1": [0]}, "hb_hits": 0, "draws": 10}
    def dump(obj, name):                 # Q-1158 (L2): closed handles, no ResourceWarning
        with open(os.path.join(dirpath, name), "w") as fh:
            json.dump(obj, fh)
    dump(shard(0), "shard_000.json")
    if extra_shard:                      # id outside the declared 0..0 range
        dump(shard(5), "shard_005.json")
    marg = [0.99] if mutate_bank else MARG      # shape preserved, value changed
    dump({"bank": [{"family": BANK[0][0], "index": BANK[0][1],
                    "comparator": BANK[0][2], "template": BANK[0][3],
                    "marginal": marg[0], "admitted": True}]}, "bank.json")

def run(**kw):
    with tempfile.TemporaryDirectory() as d:   # Q-1158 (L2): one dir per case, removed on return
        build(d, **kw)
        p = subprocess.run([sys.executable, "solve.py", "--tr8-dof-merge", d],
                           capture_output=True, text=True, timeout=180)
    return p.returncode, (p.stdout + p.stderr)

fails = 0
rc, out = run()
if rc != 0:
    print(f"   [FAIL] control pool did not MERGE CLEANLY (rc={rc}) -- a control that only checks")
    print(f"          for absent refusal strings passes on a traceback: {out.strip()[-90:]}")
    fails += 1
elif "outside this run's declared range" in out or "does not match the run header" in out:
    print(f"   [FAIL] control pool was refused -- the gate refuses everything")
    fails += 1
else:
    print("   [ok]   control: a consistent pool merges cleanly (rc=0), neither check fires")

# A refusal is the consumer's SystemExit(message): exit status 1 AND the message (Codex, gpt-6-astra,
# F05-017#14). The message alone was accepted from a warning that let the merge go on (rc 0), and
# from an interrupted run (124, -15) that printed it.
rc, out = run(extra_shard=True)
if rc == 1 and "outside this run's declared range" in out:
    print("   [ok]   extra undeclared shard refused (rc=1), and the id is named")
else:
    print(f"   [FAIL] extra shard id 5 NOT refused with rc 1 (rc={rc}): {out.strip()[:110]}")
    fails += 1

rc, out = run(mutate_bank=True)
if rc == 1 and "does not match the run header" in out:
    print("   [ok]   mutated bank.json refused (rc=1), declared vs recomputed quoted")
else:
    print(f"   [FAIL] mutated bank.json NOT refused with rc 1 (rc={rc}): {out.strip()[:110]}")
    fails += 1

# F05-017#15: a header whose digest is empty, null or false must not switch the comparison off.
for bad in ("", None, False):
    rc, out = run(mutate_bank=True, declared=(bad,))
    if rc == 1 and "does not match the run header" in out:
        print(f"   [ok]   mutated bank.json with declared digest {bad!r} refused (rc=1)")
    else:
        print(f"   [FAIL] mutated bank.json with declared digest {bad!r} NOT refused with rc 1 (rc={rc}): {out.strip()[:110]}")
        fails += 1

print("TR8_MERGE_POOL_INTEGRITY=" + ("FAIL" if fails else "PASS"))
sys.exit(1 if fails else 0)
PY
