#!/usr/bin/env bash
# perf_bench.sh — standardized paired-perf bench for solve.c
#
# Produces an entry suitable for `documentation/PERFORMANCE_HISTORY.md`.
#
# Methodology fixed by this script (do not vary without documenting why):
#   - Single Spot VM of --vm-size in --location, both named by the caller (keep both fixed across the benches you
#     compare; see feedback_preflight_throttle_probe for the same-SKU 2× variance pattern).
#   - Two builds compared head-to-head on the same VM (Build N = control,
#     Build U = treatment); a single VM removes inter-machine variance.
#   - PREFLIGHT THROTTLE PROBE (added 2026-09-02; mandatory per the 2026-05-18
#     finding in PERFORMANCE_HISTORY.md — workload-time MHz cannot distinguish
#     a throttled host from memory-bound saturation, so the ONLY throttle
#     signal is a pure-CPU burn BEFORE the bench): `yes > /dev/null` on every
#     core for --burn-seconds (default 60, floor 30), then per-core MHz is
#     sampled at the end of the burn. The minimum must be >= --throttle-min-mhz
#     (default 3664, the AVX-512 definitive-bench precedent for the 128-core bench VM).
#     Reported as HEALTHY / THROTTLED / UNVERIFIED on its own token line; a
#     THROTTLED or UNVERIFIED host is torn down BEFORE any bench runs (exit 5),
#     because a bench without throttle evidence cannot enter the record either
#     way and would only waste the run.
#   - Page-cache flushed (`echo 3 > /proc/sys/vm/drop_caches`) between paired
#     runs, and the flush is VERIFIED, not assumed: each run reports
#     CONFIRMED / FAILED / UNVERIFIED and the script refuses to certify a
#     bench whose flush was not CONFIRMED for both builds.
#   - Wall time captured around the `--branch` command, BEFORE `--merge`
#     (`enum_wall_ns`). It is NOT enumeration-only (F04-022#2): `--branch`
#     returns only after it has reloaded its shards, sorted, deduplicated,
#     written, gzip-checked and hashed its branch output -- SOLVE_SKIP_AUTOMERGE
#     is read on the normal-enumeration path, not this one. The JSON says so in
#     `enum_wall_scope`. Merge wall is captured separately as a correctness-gate
#     cost, not a perf metric.
#   - `sha` and `records` are LOGICAL (added 2026-09-02): solutions.bin is
#     gz-framed by default (SOLUTIONS_FORMAT.md "On-disk framing"), so the
#     gzip magic is sniffed and the hash and byte count are taken over the
#     DECOMPRESSED stream — `gzip -dc solutions.bin | sha256sum`, the
#     convention every anchor in CANONICAL_HASHES.md uses. The previous
#     `sha256sum solutions.bin` hashed the compressed CONTAINER, which varies
#     with zlib version and level and false-mismatches a byte-identical
#     artifact (phantom drift), and `(container_bytes-32)/32` was a fictional
#     record count. The container sha is still reported, labelled as such.
#   - One scale per run (--scale 1B|1T|11.2T, default 1T). (Was "Multi-scale: 1B-node smoke + 1T-node
#     full bench by default"; the script never ran two scales. Codex F04-022#13, FV2 D1169.)
#   - Output: JSON line to stdout that drops into a PERFORMANCE_HISTORY.md entry.
#
# Usage:
#   perf_bench.sh --control-commit <sha> --treatment-commit <sha> --location <region>
#                 --vm-size <vm-size> --disk-sku <disk-sku> [--treatment-pgo] [--scale 1B|1T|11.2T]
#                 [--branch <p> <o>] [--threads N] [--pgo-workload "<cmd>"] [--keep-vm]
#                 [--throttle-min-mhz N] [--burn-seconds N]   (D5: the first five have no default)
#
# Exit codes:
#   0  bench completed AND methodology confirmed (emits PERF_BENCH_METHODOLOGY=OK)
#   2  bad or missing arguments (--location, --vm-size and --disk-sku have no default: D5)
#   1  VM never reachable
#   3  bench ran but the page-cache flush was NOT confirmed for both builds —
#      the JSON is emitted with "methodology_valid": false and must NOT be
#      pasted into PERFORMANCE_HISTORY.md (emits PERF_BENCH_METHODOLOGY=VIOLATED)
#   4  build or --selftest failed on the VM, or the --treatment-pgo training run did not FINISH (Q-877); no bench produced
#   5  preflight throttle probe did not read HEALTHY (THROTTLED, or UNVERIFIED
#      because MHz could not be sampled / the burn was too short / no token
#      came back) — VM torn down, no bench produced, PERF_BENCH_METHODOLOGY=VIOLATED.
#      Per feedback_throttle_probe_eviction_recovery: deallocate and retry on
#      another host.
#
# Gate on it with:  perf_bench.sh ... | grep -qx PERF_BENCH_METHODOLOGY=OK
#
# Wall (a 128-core Spot VM):
#   - 1B scale: ≤10 min wall
#   - 1T scale: ~3h wall (2 enum + 1 merge)
#   - 11.2T scale: ~12h wall

set -uo pipefail
# D1167 follow-up: the tee shares this script's process group, so a Ctrl-C (or a killpg INT/TERM)
# killed it first and the INT trap's own emit then died of SIGPIPE before the EXIT-trap teardown
# ran, leaving the bench host allocated. The tee now ignores INT/TERM/HUP and exits on EOF when
# this script exits; the signal traps below also ignore PIPE, so a dead log reader cannot
# pre-empt the teardown. Q-1586: `tee -i` (under bash 5.3 the `trap '' INT` here does not reach tee).
exec > >(trap '' INT TERM HUP; exec tee -i /tmp/perf_bench_$$.log) 2>&1 3>&1 # Q-1083: fd 3 is the log pipe too; see the traps

# ---------- argparse ----------
CONTROL_COMMIT=""
TREATMENT_COMMIT=""
TREATMENT_PGO=0
SCALE=1T; LOC=""; VM_SIZE=""; DISK_SKU=""   # D5 (2026-11-15): region, VM size and OS-disk SKU are required arguments
BRANCH_PAIR=24
BRANCH_ORIENT=0
THREADS=128
# 🔴 2026-09-24 (Q-749, Codex v3 E3 V3A-118#2): SOLVE_ALLOW_SUB_CANONICAL=1 is REQUIRED here. A 2e8
# node limit is below solve.c's canonical-stability threshold, and without the documented override
# the guard refuses it (rc 25, 0.00 s, nothing profiled). The build step below ran it `|| true`
# after the instrumented --selftest, and the selftest's own .gcda satisfied the ".gcda > 0" check,
# so every --treatment-pgo bench was trained on the SELFTEST while reporting a PGO build.
# Measured on the worker with the override: rc 0 in ~16 s (uninstrumented, 8 threads).
PGO_WORKLOAD='SOLVE_ALLOW_SUB_CANONICAL=1 SOLVE_NODE_LIMIT=200000000 SOLVE_DEPTH=3 SOLVE_DFS_ITERATIVE=1 SOLVE_THREADS=8 "$INSTR_BIN" --branch 25 1'
KEEP_VM=0
THROTTLE_MIN_MHZ=3664   # AVX-512 definitive-bench precedent (PERFORMANCE_HISTORY.md, the 128-core bench VM)
BURN_SECS=60            # sample is taken at the END of the burn; the 2026-05-18 finding needs >=30 s
BURN_FLOOR=30

while [ $# -gt 0 ]; do
    case "$1" in
        --control-commit) CONTROL_COMMIT="$2"; shift 2 ;;
        --treatment-commit) TREATMENT_COMMIT="$2"; shift 2 ;;
        --treatment-pgo) TREATMENT_PGO=1; shift ;;
        --scale) SCALE="$2"; shift 2 ;;
        --branch) BRANCH_PAIR="$2"; BRANCH_ORIENT="$3"; shift 3 ;;
        --threads) THREADS="$2"; shift 2 ;;
        --pgo-workload) PGO_WORKLOAD="$2"; shift 2 ;;
        --keep-vm) KEEP_VM=1; shift ;;
        --throttle-min-mhz) THROTTLE_MIN_MHZ="$2"; shift 2 ;;
        --burn-seconds) BURN_SECS="$2"; shift 2 ;;
        --location) LOC="$2"; shift 2 ;;  --vm-size) VM_SIZE="$2"; shift 2 ;;  --disk-sku) DISK_SKU="$2"; shift 2 ;;
        *) echo "Unknown arg: $1"; exit 2 ;;
    esac
done

[ -z "$CONTROL_COMMIT" ]   && { echo "Required: --control-commit <sha>"; exit 2; }
[ -z "$TREATMENT_COMMIT" ] && { echo "Required: --treatment-commit <sha>"; exit 2; }
case "$THROTTLE_MIN_MHZ" in ''|*[!0-9]*) echo "--throttle-min-mhz must be an integer MHz"; exit 2 ;; esac
case "$BURN_SECS" in ''|*[!0-9]*) echo "--burn-seconds must be an integer"; exit 2 ;; esac
# A burn shorter than the floor is accepted so a harness can exercise the path, but the probe it yields is
# UNVERIFIED by construction (below), never HEALTHY: there is no flag that turns the throttle evidence off.

case "$SCALE" in
    1B)    NODE_LIMIT=1000000000      ; DISK_GB=32  ;;   # VM_SIZE is --vm-size (D5: was a per-scale default)
    1T)    NODE_LIMIT=1000000000000   ; DISK_GB=128 ;;   # VM_SIZE is --vm-size
    11.2T) NODE_LIMIT=11200000000000  ; DISK_GB=256 ;;   # VM_SIZE is --vm-size
    *) echo "Unknown scale: $SCALE (use 1B / 1T / 11.2T)"; exit 2 ;;
esac

# Q-651: solve.c refuses a sub-canonical node limit unless SOLVE_ALLOW_SUB_CANONICAL=1 is set,
# and `1B` above is sub-canonical. Without this, `--scale 1B` certifies two REFUSALS rather than
# measuring anything: both builds exit non-zero, no solutions.bin is written, and before the
# methodology gate below learned to read the rc that was still published as a speedup.
SUB_CANON_ENV=""
if [ "$NODE_LIMIT" -lt 1000000000000 ]; then
    SUB_CANON_ENV="SOLVE_ALLOW_SUB_CANONICAL=1"
    echo "  note: --scale $SCALE is sub-canonical; setting $SUB_CANON_ENV on both builds so the"
    echo "        enumerator measures instead of refusing (solve.c's sub-canonical guard)."
fi

# Q-847: the PGO workload runs in a FRESH directory (mktemp -d, as scripts/build_pgo.sh does), so a
# relative `./solve_inst` no longer names the instrumented binary. Refuse it here, before a VM is
# bought, rather than as rc 127 after the build; name the binary "$INSTR_BIN" (an absolute path).
case "$PGO_WORKLOAD" in *./solve_inst*)
    echo '--pgo-workload runs in a fresh directory; name the instrumented binary "$INSTR_BIN", not ./solve_inst'; exit 2 ;; esac

LAUNCH_ID=$(date -u +%H%M)   # Q-856: the minute alone named the RG and VM below, so two benches in one minute shared an RG and one's `az group delete` took the other's VM
RUN_RAND=$(od -An -N4 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n'); [ "${#RUN_RAND}" -eq 8 ] || { echo "FATAL: could not read 4 random bytes for a unique RG/VM name"; exit 1; }
RUN_TAG="$(date -u +%Y%m%d)-${LAUNCH_ID}-$$-${RUN_RAND}"; RG="RG-PERFBENCH-${RUN_TAG}"; VM="perfbench-${RUN_TAG}"   # date, minute, PID, 32 random bits: <= 40 chars (Azure caps a Linux VM name at 64, an RG at 90); each teardown deletes only its own RG
_miss=""; for _a in "--location:$LOC" "--vm-size:$VM_SIZE" "--disk-sku:$DISK_SKU"; do [ -n "${_a#*:}" ] || _miss="$_miss ${_a%%:*}"; done; [ -z "$_miss" ] || { echo "Required (no default, D5):$_miss"; exit 2; }   # before anything is provisioned
ADMIN=azureuser
REPO=$(git -C "$(dirname "$0")/.." rev-parse --show-toplevel)

emit() { printf '[%s] %s\n' "$(date -u +%H:%M:%SZ)" "$*"; }
PB_PROVISIONED=0; PB_TORN_DOWN=0
teardown() {   # idempotent: the explicit calls below and the EXIT trap may both reach it
    [ "$PB_TORN_DOWN" -eq 1 ] && return; PB_TORN_DOWN=1
    [ $KEEP_VM -eq 1 ] && { emit "KEEP-VM requested; not tearing down $RG" >&3; return; }
    emit "TEARDOWN $RG" >&3
    az group delete -n "$RG" --yes --no-wait 2>&1 | sed 's/^/  /' >&3 || true
}

# Q-851: the two solve.c copies sent to the VM used to be /tmp/solve_ctl_<commit>.c and
# /tmp/solve_trt_<commit>.c, names two concurrent benches of the same commit share, and they were
# removed only on the success path (STEP 6), so every exit 4 left them behind. They now live in a
# mktemp directory that this EXIT trap removes on every exit path; it is always ours, never a
# caller's. Made here, before anything is provisioned, so a mktemp failure has no VM to tear down.
SRC_TMP=$(mktemp -d /tmp/perf_bench_src.XXXXXX) || { echo "FATAL: mktemp failed for the source copies"; exit 1; }
# Codex (gpt-6-astra) F04-022#10 (FV2 D1167): the trap removed the source copies only, so a run
# interrupted after provisioning began (Ctrl-C, a lost SSH session, a TERM) left the bench host
# allocated. Once STEP 1 starts, every exit path -- normal, error, INT, TERM, HUP -- tears it down
# (teardown is idempotent and honours --keep-vm).
pb_on_exit() { if [ "$PB_PROVISIONED" -eq 1 ]; then teardown; fi; rm -rf "${SRC_TMP:?}"; }
trap pb_on_exit EXIT # Q-1083: the traps and teardown write to fd 3, not fd 1. A signal that lands inside a function call runs the trap with that call's redirect on fd 1 (an exported az() wrapper makes `az ... >/dev/null` one), so their lines reached neither the terminal nor the log.
trap 'trap "" PIPE; emit "INTERRUPTED (INT)" >&3; exit 130' INT
trap 'trap "" PIPE; emit "INTERRUPTED (TERM)" >&3; exit 143' TERM
trap 'trap "" PIPE; emit "INTERRUPTED (HUP)" >&3; exit 129' HUP

emit "==================================="
emit "perf_bench.sh — paired solve.c perf bench"
emit "  control:   $CONTROL_COMMIT"
emit "  treatment: $TREATMENT_COMMIT (PGO=$TREATMENT_PGO)"
emit "  scale: $SCALE ($NODE_LIMIT nodes), branch $BRANCH_PAIR $BRANCH_ORIENT"
emit "  vm: $VM_SIZE Spot @ $LOC, disk ${DISK_GB}GB, threads $THREADS"
emit "==================================="

# ---------- provision ----------
emit "STEP 1: Provision $RG"
PB_PROVISIONED=1   # from here on the EXIT trap tears the host down (D1167)
az group create -n "$RG" -l "$LOC" --query name -o tsv >/dev/null
az network vnet create -g "$RG" -n vnet --address-prefix 10.0.0.0/16 \
    --subnet-name subnet --subnet-prefix 10.0.0.0/24 --query name -o tsv >/dev/null
az vm create -g "$RG" -n "$VM" --image Ubuntu2404 --size "$VM_SIZE" \
    --priority Spot --eviction-policy Deallocate --max-price -1 \
    --admin-username "$ADMIN" --ssh-key-values "$HOME/.ssh/id_rsa.pub" \
    --vnet-name vnet --subnet subnet --public-ip-sku Standard --nsg-rule SSH \
    --os-disk-size-gb "$DISK_GB" --storage-sku "$DISK_SKU" \
    --query priority -o tsv 2>&1 | sed 's/^/  /'

echo "$(date -u +%FT%TZ) $VM $RG perf-bench-${SCALE}" >> "${PB_SESSION_LOG:-/tmp/claude_session_vms.txt}"   # PB_SESSION_LOG: tests only (G5a)

VM_IP=$(az vm show -d -g "$RG" -n "$VM" --query publicIps -o tsv)
emit "  vm_ip=$VM_IP"

SSH="ssh -i $HOME/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=15 -o UserKnownHostsFile=/dev/null"
SCP="scp -i $HOME/.ssh/id_rsa -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"

for i in $(seq 1 30); do $SSH "$ADMIN@$VM_IP" true 2>/dev/null && { emit "  ssh ready"; break; }; sleep 5; done
$SSH "$ADMIN@$VM_IP" true || { emit "FATAL: ssh never came up"; teardown; exit 1; }

# ---------- build ----------
emit "STEP 2: Install + copy source + build both binaries"
# Per-step raw transcripts. These are the ONLY parse source for the result
# fields below: they are written synchronously by `tee`, un-indented, so a
# whole-line `grep -qx` on a verdict token means what it says. (The previous
# version grepped /tmp/perf_bench_$$.log, which is written asynchronously by
# the process-substitution `tee` in the `exec > >(... tee ...)` line above, and is indented by `sed`.)
# Keyed on $$ as well as the minute: two launches in the same minute used to share this
# directory, and the token parsers below read whatever transcript is there — a stale
# probe.out from an earlier run would have supplied this run's verdict.
RAW_DIR=/tmp/perf_bench_${LAUNCH_ID}_$$_raw
rm -rf "$RAW_DIR"; mkdir -p "$RAW_DIR"

$SSH "$ADMIN@$VM_IP" 'sudo apt-get update -qq && sudo apt-get install -y -qq build-essential zlib1g-dev' 2>&1 | tail -1 | sed 's/^/  /'

git -C "$REPO" show "${CONTROL_COMMIT}:solve.c"   > "$SRC_TMP/solve_ctl.c"
git -C "$REPO" show "${TREATMENT_COMMIT}:solve.c" > "$SRC_TMP/solve_trt.c"
$SCP "$SRC_TMP/solve_ctl.c" "$ADMIN@$VM_IP:solve_ctl.c" >/dev/null
$SCP "$SRC_TMP/solve_trt.c" "$ADMIN@$VM_IP:solve_trt.c" >/dev/null

$SSH "$ADMIN@$VM_IP" "
    set -e
    # pipefail is REQUIRED, not cosmetic: every build/selftest line below ends
    # in \`| tail -N\`, and without pipefail the pipeline status is tail's (always
    # 0). A failing \`--selftest\` would be reported as a clean build.
    set -o pipefail
    # Build N (control)
    gcc -O3 -flto -pthread -fopenmp -march=native -DGIT_HASH=\\\"${CONTROL_COMMIT}\\\" -o solve_N solve_ctl.c -lm -lz 2>&1 | tail -2
    sha256sum solve_N
    ./solve_N --selftest 2>&1 | tail -2

    # Build U (treatment)
    if [ $TREATMENT_PGO -eq 1 ]; then
        # PGO discipline (codified after the 2026-05-24 silent no-PGO incident):
        #  1) Pass 1 and Pass 2 build to the SAME output binary name, then
        #     rename. Under -flto, .gcda lookup keys on the binary name; if
        #     the two passes use different output names, Pass 2 misses the
        #     profile data and silently falls back to no-PGO.
        #  2) -Werror=missing-profile turns the silent fallback into a hard
        #     build failure. If a future change breaks PGO path resolution,
        #     this fails the build instead of producing a non-PGO binary.
        #  3) Assert .gcda count > 0 between passes — verifies Pass 1
        #     actually wrote profile data before Pass 2 proceeds.
        #  See scripts/build_pgo.sh for the canonical reusable form.
        rm -rf profdir && mkdir profdir
        gcc -O3 -flto -pthread -fopenmp -march=native -fprofile-generate=\$PWD/profdir \\
            -DGIT_HASH=\\\"${TREATMENT_COMMIT}\\\" -o solve_U solve_trt.c -lm -lz 2>&1 | tail -2
        mv solve_U solve_inst
        ./solve_inst --selftest > /dev/null 2>&1
        # The selftest is a sanity gate, NOT training data: clear its .gcda so the count below
        # can only be satisfied by the workload (Q-749; it used to satisfy it on its own).
        rm -rf profdir && mkdir profdir
        # PGO workload: a short training run, not canonical-scale (V3A-102#4). Its status is READ,
        # not swallowed: a refused or failed workload leaves a profile of nothing, and Pass 2 must not build from it.
        # 🔴 Q-847 (2026-09-26): it used to run HERE, in the login directory, which nothing clears
        # between benches: a second bench on the same host resumed the first one's checkpoint.txt and
        # trained on whatever work was left (and a solve that refuses a foreign build.sha would exit
        # on it). It now runs in a new mktemp directory, as scripts/build_pgo.sh runs its own (Q-756),
        # so every bench trains from nothing. .gcda files go to the absolute profdir, so the working
        # directory does not move them. Like build_pgo.sh, the directory is kept for forensics.
        INSTR_BIN=\$PWD/solve_inst; export INSTR_BIN
        PGO_WORK=\$(mktemp -d \"\$PWD/pgo_work.XXXXXX\") || { echo \"FATAL: could not create a fresh PGO workload directory\" >&2; exit 1; }
        echo \"  PGO workload dir: \$PGO_WORK\"
        PGO_RC=0
        ( cd \"\$PGO_WORK\" && $PGO_WORKLOAD ) > \"\$PGO_WORK/workload.log\" 2>&1 || PGO_RC=\$?   # Q-877: its own directory, not a fixed /tmp name another bench on the host shares
        if [ \"\$PGO_RC\" -ne 0 ]; then
            echo \"FATAL: PGO workload exited rc=\$PGO_RC; refusing to build a PGO binary from it\" >&2
            tail -5 \"\$PGO_WORK/workload.log\" >&2
            exit 1
        fi
        # 🔴 2026-09-27 (Q-877, the Q-828 follow-up). rc 0 does not mean the training run FINISHED:
        # solve.c answers SIGTERM/SIGINT (a Spot eviction, a \`timeout\`, a Ctrl-C) by checkpointing
        # and exiting 0, so a run stopped after seconds passed the rc check above, wrote a .gcda, and
        # Pass 2 trained on it. Gated exactly as scripts/build_pgo.sh is: the log must hold solve's
        # whole-line ENUM_RUN=FINISHED and no ENUM_RUN=STOPPED or \"*** Signal received\" line (a
        # workload of several runs needs every run to finish). A solve.c older than Q-828 prints no
        # token, so its PGO arm is refused too. Bound --pgo-workload with a node limit, not a signal.
        PGO_STOP_RE='^(ENUM_RUN=STOPPED|\\*\\*\\* Signal received)'
        if grep -Eq \"\$PGO_STOP_RE\" \"\$PGO_WORK/workload.log\"; then
            echo \"ERROR: PGO workload was STOPPED before it finished (Q-877); refusing to build a PGO binary from a partial profile\" >&2
            grep -E \"\$PGO_STOP_RE\" \"\$PGO_WORK/workload.log\" | head -5 >&2
            exit 1
        fi
        if ! grep -qx 'ENUM_RUN=FINISHED' \"\$PGO_WORK/workload.log\"; then
            echo \"ERROR: PGO workload log has no ENUM_RUN=FINISHED line (Q-877); refusing to build a PGO binary from it\" >&2
            tail -20 \"\$PGO_WORK/workload.log\" >&2
            exit 1
        fi
        # Assert profile data was produced before Pass 2
        GCDA=\$(find \$PWD/profdir -name '*.gcda' | wc -l)
        if [ \"\$GCDA\" -eq 0 ]; then
            echo \"FATAL: PGO Pass 1 produced no .gcda files\" >&2
            exit 1
        fi
        echo \"  PGO Pass 1: \$GCDA .gcda files\"
        gcc -O3 -flto -pthread -fopenmp -march=native \\
            -fprofile-use=\$PWD/profdir -fprofile-correction \\
            -Werror=missing-profile \\
            -DGIT_HASH=\\\"${TREATMENT_COMMIT}\\\" -o solve_U solve_trt.c -lm -lz 2>&1 | tail -3
    else
        gcc -O3 -flto -pthread -fopenmp -march=native -DGIT_HASH=\\\"${TREATMENT_COMMIT}\\\" -o solve_U solve_trt.c -lm -lz 2>&1 | tail -2
    fi
    sha256sum solve_U
    ./solve_U --selftest 2>&1 | tail -2
" 2>&1 | tee "$RAW_DIR/build.out" | sed 's/^/  /'
# `set -uo pipefail` is in force, so this pipeline's status is ssh's. A failed
# build must NOT fall through to a bench that then reports timings for
# whichever binary happens to exist.
if [ "${PIPESTATUS[0]}" -ne 0 ]; then
    emit "🔴 FATAL: build/selftest failed on the VM (see $RAW_DIR/build.out) — no bench produced"
    teardown
    printf '\nPERF_BENCH_METHODOLOGY=VIOLATED\n'
    exit 4
fi

# ---------- preflight throttle probe ----------
# Pure-CPU burn on every core, MHz sampled at the END of the burn. Three outcomes, each on its
# own token line, and no fourth that means "assume healthy":
#   HEALTHY    - min per-core MHz >= THROTTLE_MIN_MHZ after a burn of at least BURN_FLOOR s
#   THROTTLED  - sampled and below the threshold
#   UNVERIFIED - could not be sampled (no nproc / no MHz source), or the burn was shorter than
#                the floor, or no token came back at all. NOT a pass.
emit "STEP 2b: Preflight throttle probe (${BURN_SECS}s pure-CPU burn on every core; min MHz must be >= ${THROTTLE_MIN_MHZ}; floor ${BURN_FLOOR}s)"
$SSH "$ADMIN@$VM_IP" "
    set +e
    PROBE=UNVERIFIED; PROBE_DETAIL=no-detail
    NC=\$(nproc 2>/dev/null); case \"\$NC\" in ''|*[!0-9]*) NC=0;; esac
    if [ \"\$NC\" -lt 1 ]; then
        PROBE_DETAIL=nproc-unreadable
    else
        for i in \$(seq 1 \"\$NC\"); do yes > /dev/null & done
        sleep $BURN_SECS
        # Codex F04-022#3 (FV2 D1168): a burner that never started or was killed (limits, OOM)
        # leaves a core idle, and an idle core can read a HEALTHY frequency. Every burner must
        # still be running when the frequency is read.
        ALIVE=\$(jobs -rp | wc -l)
        MHZ=\$(awk '/^cpu MHz/{print \$4}' /proc/cpuinfo 2>/dev/null)
        if [ -z \"\$MHZ\" ]; then
            MHZ=\$(cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq 2>/dev/null | awk '{printf \"%.0f\\n\", \$1/1000}')
        fi
        kill \$(jobs -p) 2>/dev/null; wait 2>/dev/null
        if [ -z \"\$MHZ\" ]; then
            PROBE_DETAIL=cpu-mhz-unreadable
        else
            STATS=\$(printf '%s\\n' \"\$MHZ\" | awk 'NR==1{mn=\$1;mx=\$1} {s+=\$1; n++; if(\$1<mn)mn=\$1; if(\$1>mx)mx=\$1} END{printf \"%d %d %d %d\", mn, s/n, mx, n}')
            set -- \$STATS
            PROBE_DETAIL=min_\${1}_avg_\${2}_max_\${3}_mhz_over_\${4}_samples_\${NC}_cores_burn_${BURN_SECS}s_threshold_${THROTTLE_MIN_MHZ}
            if [ $BURN_SECS -lt $BURN_FLOOR ]; then
                PROBE=UNVERIFIED; PROBE_DETAIL=burn-too-short-\${PROBE_DETAIL}
            elif [ \"\$ALIVE\" -ne \"\$NC\" ]; then
                PROBE=UNVERIFIED; PROBE_DETAIL=burners-alive-\${ALIVE}-of-\${NC}-\${PROBE_DETAIL}
            elif [ \"\${4:-0}\" -lt \"\$NC\" ]; then
                # F12-016#3: one readable core must not certify the other NC-1. Every core is sampled or none is.
                PROBE=UNVERIFIED; PROBE_DETAIL=partial-samples-\${PROBE_DETAIL}
            elif [ \"\$1\" -ge $THROTTLE_MIN_MHZ ]; then PROBE=HEALTHY
            else PROBE=THROTTLED; fi
        fi
    fi
    printf '\\n'
    echo \"PERFBENCH_THROTTLE_PROBE=\$PROBE\"
    echo \"PERFBENCH_THROTTLE_DETAIL=\$PROBE_DETAIL\"
" 2>&1 | tee "$RAW_DIR/probe.out" | sed 's/^/  /'

probe_status() {   # exactly three accepted tokens; absence of all three reads UNVERIFIED
    local raw="$RAW_DIR/probe.out" st
    for st in HEALTHY THROTTLED UNVERIFIED; do
        if [ -f "$raw" ] && grep -qx "PERFBENCH_THROTTLE_PROBE=${st}" "$raw"; then printf '%s' "$st"; return; fi
    done
    printf 'UNVERIFIED'
}
THROTTLE_PROBE=$(probe_status)
THROTTLE_DETAIL=$( { [ -f "$RAW_DIR/probe.out" ] && sed -n 's/^PERFBENCH_THROTTLE_DETAIL=//p' "$RAW_DIR/probe.out" | tail -1; } )
THROTTLE_DETAIL=${THROTTLE_DETAIL:-no-verdict-token-in-transcript}
emit "  throttle_probe=$THROTTLE_PROBE ($THROTTLE_DETAIL)"
if [ "$THROTTLE_PROBE" != HEALTHY ]; then
    emit "🔴 FATAL: preflight throttle probe is $THROTTLE_PROBE, not HEALTHY — no bench will be run on this host"
    emit "🔴   $THROTTLE_DETAIL"
    emit "🔴   Deallocate and retry on another host (feedback_throttle_probe_eviction_recovery)."
    teardown
    printf '\nPERF_BENCH_METHODOLOGY=VIOLATED\n'
    exit 5
fi

# ---------- paired run ----------
emit "STEP 3: Paired enum-only runs"   # progress label only; enum_wall_scope in the JSON states what is timed

# Single function: page-cache-flushed run, captures enum_wall (the whole --branch run; not the later --merge)
# Args: $1 = build label (N or U), $2 = node limit
run_enum_only() {
    local BUILD=$1
    $SSH "$ADMIN@$VM_IP" "
        set +e
        # Q-847: a fresh mktemp directory per run, as scripts/build_pgo.sh does. The old
        # \`rm -rf run_X && mkdir run_X && cd run_X\` ran under set +e, so a failed mkdir/cd fell
        # through and the bench ran in the login directory, beside any earlier checkpoint.txt.
        RUN_DIR=\$(mktemp -d \"\$PWD/run_$BUILD.XXXXXX\") && cd \"\$RUN_DIR\" || {
            echo \"BUILD $BUILD enum_rc=WORKDIR-FAILED\"; echo \"BUILD $BUILD merge_rc=SKIPPED-ENUM-FAILED\"
            echo \"BUILD $BUILD sha=ABSENT\"; exit 1; }
        echo \"BUILD $BUILD run_dir=\$RUN_DIR\"
        sync
        # --- page-cache flush: ATTEMPT, then REPORT WHAT WAS OBSERVED ---
        # Three outcomes, all reported explicitly on their own line:
        #   CONFIRMED  - the kernel accepted the drop_caches write
        #   FAILED     - the write was attempted and rejected
        #   UNVERIFIED - the flush could not even be attempted (no sudo, no
        #                interface, no /proc/meminfo). NOT a pass.
        # There is deliberately no fourth outcome that means \"assume it worked\".
        PCF=UNVERIFIED
        PCF_DETAIL=no-detail
        CB=\$(awk '/^Cached:/{print \$2; exit}' /proc/meminfo 2>/dev/null)
        if [ -z \"\$CB\" ]; then
            PCF=UNVERIFIED; PCF_DETAIL=proc-meminfo-unreadable
        elif [ ! -e /proc/sys/vm/drop_caches ]; then
            PCF=UNVERIFIED; PCF_DETAIL=no-drop_caches-interface
        elif ! sudo -n true 2>/dev/null; then
            PCF=UNVERIFIED; PCF_DETAIL=no-passwordless-sudo
        elif ! echo 3 | sudo -n tee /proc/sys/vm/drop_caches >/dev/null 2>&1; then
            PCF=FAILED; PCF_DETAIL=drop_caches-write-rejected
        else
            CA=\$(awk '/^Cached:/{print \$2; exit}' /proc/meminfo 2>/dev/null)
            if [ -z \"\$CA\" ]; then
                PCF=UNVERIFIED; PCF_DETAIL=proc-meminfo-unreadable-after-write
            else
                PCF=CONFIRMED; PCF_DETAIL=cached_kB_\${CB}_to_\${CA}
            fi
        fi
        # Leading newline so the token owns its line: a verdict token that lands
        # glued to prior output is invisible to the \`grep -qx\` that reads it.
        printf '\\n'
        echo \"PERFBENCH_PAGE_CACHE_FLUSHED_$BUILD=\$PCF\"
        echo \"PERFBENCH_PAGE_CACHE_DETAIL_$BUILD=\$PCF_DETAIL\"
        START=\$(date +%s%N)
        $SUB_CANON_ENV SOLVE_NODE_LIMIT=$NODE_LIMIT SOLVE_DEPTH=3 SOLVE_DFS_ITERATIVE=1 \\
            SOLVE_DFS_CHECKPOINT=1 SOLVE_THREADS=$THREADS SOLVE_SKIP_AUTOMERGE=1 \\
            ../solve_$BUILD --branch $BRANCH_PAIR $BRANCH_ORIENT > solve.log 2>&1
        ENUM_RC=\$?
        END=\$(date +%s%N)
        ENUM_WALL_NS=\$((END - START))
        echo \"BUILD $BUILD enum_wall_ns=\${ENUM_WALL_NS}\"
        echo \"BUILD $BUILD enum_rc=\${ENUM_RC}\"
        # Q-877: a stopped run used to return rc 0 (Q-828) and its partial shards still merged to a sha. FINISHED = solve's whole-line
        # ENUM_RUN=FINISHED and no stop line; ABSENT (no token, a solve.c older than Q-828) is not a pass. The collector requires FINISHED.
        # Q-888 (1) (CX-251): a stopped --branch now exits 36 with a whole line BRANCH_OUTPUT=PARTIAL; either also reads as STOPPED here.
        if [ \$ENUM_RC -eq 36 ] || grep -qx 'BRANCH_OUTPUT=PARTIAL' solve.log || grep -Eq '^(ENUM_RUN=STOPPED|\\*\\*\\* Signal received)' solve.log; then ENUM_RUN=STOPPED
        elif grep -qx 'ENUM_RUN=FINISHED' solve.log; then ENUM_RUN=FINISHED; else ENUM_RUN=ABSENT; fi
        echo \"BUILD $BUILD enum_run=\${ENUM_RUN}\"
        # Merge separately (NOT counted toward speedup)
        if [ \$ENUM_RC -eq 0 ]; then
            MSTART=\$(date +%s%N)
            ../solve_$BUILD --merge > merge.log 2>&1
            MERGE_RC=\$?
            MEND=\$(date +%s%N)
            MERGE_WALL_NS=\$((MEND - MSTART))
            echo \"BUILD $BUILD merge_wall_ns=\${MERGE_WALL_NS}\"
            echo \"BUILD $BUILD merge_rc=\${MERGE_RC}\"
            # LOGICAL sha + record count (SOLUTIONS_FORMAT.md \"On-disk framing\"): sniff the
            # gzip magic 1f 8b; a gz-framed file is hashed and sized over its DECOMPRESSED
            # stream, the convention of every anchor in CANONICAL_HASHES.md. The container
            # sha is reported too, labelled, so a reader can never mistake one for the other.
            if [ -s solutions.bin ]; then
                CSHA=\$(sha256sum solutions.bin | awk '{print \$1}')
                if [ \"\$(head -c 2 solutions.bin | od -An -tx1 | tr -d ' \\n')\" = 1f8b ]; then
                    FRAMING=gzip
                    # F04-016#3 / F04-022#3: PIPESTATUS after an assignment describes the assignment, not
                    # the pipeline inside the substitution; the status is taken inside it, under pipefail.
                    LSHA=\$(set -o pipefail; gzip -dc solutions.bin | sha256sum | awk '{print \$1}'); R1=\$?
                    LBYTES=\$(set -o pipefail; gzip -dc solutions.bin | wc -c); R2=\$?
                    if [ \"\$R1\" -ne 0 ] || [ \"\$R2\" -ne 0 ]; then LSHA=DECOMPRESS-FAILED; LBYTES=; fi
                else
                    FRAMING=raw
                    LSHA=\$CSHA
                    LBYTES=\$(stat -c %s solutions.bin)
                fi
                echo \"BUILD $BUILD framing=\$FRAMING\"
                echo \"BUILD $BUILD sha=\$LSHA\"
                echo \"BUILD $BUILD container_sha=\$CSHA\"
                if [ -n \"\$LBYTES\" ] && [ \"\$LBYTES\" -ge 32 ]; then
                    echo \"BUILD $BUILD logical_bytes=\$LBYTES\"
                    echo \"BUILD $BUILD records=\$(( (LBYTES - 32) / 32 ))\"
                else
                    echo \"BUILD $BUILD logical_bytes=null\"
                    echo \"BUILD $BUILD records=null\"
                fi
            else
                echo \"BUILD $BUILD framing=absent\"
                echo \"BUILD $BUILD sha=ABSENT\"
            fi
        else
            # Q-651: the enumerator failed, so no merge ran. Say so ON THE TRANSCRIPT rather than
            # leaving the line absent -- the collector must not have to infer failure from
            # silence, and an absent line and a failed line must not look alike.
            echo \"BUILD $BUILD merge_rc=SKIPPED-ENUM-FAILED\"
            echo \"BUILD $BUILD sha=ABSENT\"
        fi
    "
}

run_enum_only N 2>&1 | tee "$RAW_DIR/N.out" | sed 's/^/  /'
run_enum_only U 2>&1 | tee "$RAW_DIR/U.out" | sed 's/^/  /'

# ---------- collect ----------
emit "STEP 4: Collect results + emit JSON"

# Field extraction, from the raw per-build transcript only.
bench_field() {  # $1 = build label, $2 = key
    local raw="$RAW_DIR/$1.out"
    [ -f "$raw" ] || return 0
    sed -n "s/^BUILD $1 $2=//p" "$raw" | tail -1
}

# Page-cache-flush verdict. There are exactly three accepted tokens and the
# absence of all three is NOT a pass — an unreachable/aborted run leaves no
# token, and that reads as UNVERIFIED, which fails the methodology gate.
pcf_status() {  # $1 = build label
    local b=$1 raw="$RAW_DIR/$1.out" st
    for st in CONFIRMED FAILED UNVERIFIED; do
        if [ -f "$raw" ] && grep -qx "PERFBENCH_PAGE_CACHE_FLUSHED_${b}=${st}" "$raw"; then
            printf '%s' "$st"; return
        fi
    done
    printf 'UNVERIFIED'
}
pcf_detail() {  # $1 = build label
    local b=$1 raw="$RAW_DIR/$1.out" d=""
    [ -f "$raw" ] && d=$(sed -n "s/^PERFBENCH_PAGE_CACHE_DETAIL_${b}=//p" "$raw" | tail -1)
    printf '%s' "${d:-no-verdict-token-in-transcript}"
}

ENUM_N_NS=$(bench_field N enum_wall_ns)
ENUM_U_NS=$(bench_field U enum_wall_ns)
MERGE_N_NS=$(bench_field N merge_wall_ns)
MERGE_U_NS=$(bench_field U merge_wall_ns)
SHA_N=$(bench_field N sha)
SHA_U=$(bench_field U sha)
RECS_N=$(bench_field N records)
RECS_U=$(bench_field U records)
FRAMING_N=$(bench_field N framing)
FRAMING_U=$(bench_field U framing)
CSHA_N=$(bench_field N container_sha)
CSHA_U=$(bench_field U container_sha)

# Q-651: the collector used to read wall times, sha, records and framing but NO rc, and the gate
# below keyed only on the page-cache and throttle probes. A run whose enumerator exited 25 (the
# sub-canonical refusal) therefore produced rc 0, PERF_BENCH_METHODOLOGY=OK,
# "methodology_valid": true and a published speedup_enum_pct -- a performance number from a run
# that never completed. Read all four rc values, for BOTH builds.
ENUM_RC_N=$(bench_field N enum_rc);   ENUM_RC_U=$(bench_field U enum_rc)
MERGE_RC_N=$(bench_field N merge_rc); MERGE_RC_U=$(bench_field U merge_rc)

# ABSENCE IS FAILURE. bench_field returns EMPTY when the producer never emitted the line, so an
# aborted run leaves every one of these blank; blank must not read as success. Default to the
# literal ABSENT and require an explicit 0.
RUN_COMPLETE=1; RUN_INCOMPLETE_WHY=""
for _rcpair in "control:enum_rc=${ENUM_RC_N:-ABSENT}"   "treatment:enum_rc=${ENUM_RC_U:-ABSENT}" \
               "control:merge_rc=${MERGE_RC_N:-ABSENT}" "treatment:merge_rc=${MERGE_RC_U:-ABSENT}"; do
    if [ "${_rcpair##*=}" != 0 ]; then
        RUN_COMPLETE=0; RUN_INCOMPLETE_WHY="$RUN_INCOMPLETE_WHY $_rcpair"
    fi
done
ENUM_RUN_N=$(bench_field N enum_run); ENUM_RUN_U=$(bench_field U enum_run)   # Q-877: rc 0 alone does not say the run finished
for _runpair in "control:enum_run=${ENUM_RUN_N:-ABSENT}" "treatment:enum_run=${ENUM_RUN_U:-ABSENT}"; do
    [ "${_runpair##*=}" = FINISHED ] || { RUN_COMPLETE=0; RUN_INCOMPLETE_WHY="$RUN_INCOMPLETE_WHY $_runpair"; }
done
for _shapair in "control:sha=${SHA_N:-ABSENT}" "treatment:sha=${SHA_U:-ABSENT}"; do
    case "${_shapair##*=}" in
        ''|ABSENT|DECOMPRESS-FAILED)
            RUN_COMPLETE=0; RUN_INCOMPLETE_WHY="$RUN_INCOMPLETE_WHY $_shapair" ;;
    esac
done

PCF_N=$(pcf_status N);  PCF_DETAIL_N=$(pcf_detail N)
PCF_U=$(pcf_status U);  PCF_DETAIL_U=$(pcf_detail U)

# Verifier closure: the probe gate above exits 5 on anything but HEALTHY, so this branch is
# unreachable today — it is here so that if that exit is ever removed or bypassed, the JSON
# still cannot say methodology_valid without throttle evidence.
if [ "$PCF_N" = CONFIRMED ] && [ "$PCF_U" = CONFIRMED ] && [ "$THROTTLE_PROBE" = HEALTHY ] && [ "$RUN_COMPLETE" -eq 1 ]; then
    PAGE_CACHE_FLUSHED="CONFIRMED"
    METHODOLOGY_OK=1
elif [ "$THROTTLE_PROBE" != HEALTHY ]; then
    PAGE_CACHE_FLUSHED="control=$PCF_N, treatment=$PCF_U"
    METHODOLOGY_OK=0
    emit "🔴🔴🔴 METHODOLOGY VIOLATION — throttle probe is $THROTTLE_PROBE ($THROTTLE_DETAIL)"
elif [ "$RUN_COMPLETE" -ne 1 ]; then
    PAGE_CACHE_FLUSHED="control=$PCF_N, treatment=$PCF_U"
    METHODOLOGY_OK=0
    emit "🔴🔴🔴 METHODOLOGY VIOLATION — the bench did not complete:$RUN_INCOMPLETE_WHY"
    emit "🔴 A speedup derived from a run whose enumerator or merge failed, or that produced"
    emit "🔴 no solutions sha, is not a measurement. ABSENT means the producer never emitted"
    emit "🔴 the line at all — that is a failure, not a pass."
    emit "🔴 DO NOT paste this entry into PERFORMANCE_HISTORY.md."
else
    PAGE_CACHE_FLUSHED="NOT CONFIRMED (control=$PCF_N [$PCF_DETAIL_N], treatment=$PCF_U [$PCF_DETAIL_U])"
    METHODOLOGY_OK=0
    emit "🔴🔴🔴 METHODOLOGY VIOLATION — page-cache flush NOT confirmed"
    emit "🔴   control:   $PCF_N ($PCF_DETAIL_N)"
    emit "🔴   treatment: $PCF_U ($PCF_DETAIL_U)"
    emit "🔴 The paired runs were NOT cache-isolated from each other. The"
    emit "🔴 speedup below is NOT a valid perf measurement and must NOT be"
    emit "🔴 pasted into PERFORMANCE_HISTORY.md. Re-run on a host with"
    emit "🔴 passwordless sudo, or record the entry as methodology-invalid."
fi

# Speedup math (avoid bc dep; use awk)
SPEEDUP_PCT=$(awk -v n="$ENUM_N_NS" -v u="$ENUM_U_NS" 'BEGIN{ if (u>0 && n>0) printf "%.2f", (n-u)*100.0/n; else print "TBD" }')

emit "STEP 5: Pull artifacts to claude"
# Q-851: this was /tmp/perf_bench_<HHMM>_results, which two benches launched in the same minute
# shared (and a later bench in that minute of another day wrote into). mktemp -d gives each bench
# its own; the path is printed here and in the JSON "artifacts" field. Kept on exit: it is output.
RESULTS_DIR=$(mktemp -d "/tmp/perf_bench_${LAUNCH_ID}_results.XXXXXX") || RESULTS_DIR=""
[ -n "$RESULTS_DIR" ] || emit "🔴 mktemp failed for the results directory; logs NOT pulled"
emit "  results dir: ${RESULTS_DIR:-<none>}"
[ -n "$RESULTS_DIR" ] && for B in N U; do
    RUN_DIR_B=$(bench_field "$B" run_dir)   # Q-847: each run's own mktemp directory
    [ -n "$RUN_DIR_B" ] || continue
    for f in solve.log merge.log; do
        $SCP "$ADMIN@$VM_IP:$RUN_DIR_B/$f" "$RESULTS_DIR/${B}_${f}" >/dev/null 2>&1 || true
    done
done

emit "STEP 6: Teardown"
teardown

# ---------- emit JSON ----------
cat <<EOF

==== PERF_BENCH_RESULT ====
{
  "date_utc": "$(date -u +%FT%TZ)",
  "control_commit": "$CONTROL_COMMIT",
  "treatment_commit": "$TREATMENT_COMMIT",
  "treatment_pgo": $TREATMENT_PGO,
  "scale": "$SCALE",
  "node_limit": $NODE_LIMIT,
  "vm_size": "$VM_SIZE",
  "branch": "$BRANCH_PAIR $BRANCH_ORIENT",
  "threads": $THREADS,
  "page_cache_flushed": "$PAGE_CACHE_FLUSHED",
  "throttle_probe": "$THROTTLE_PROBE",
  "throttle_probe_detail": "$THROTTLE_DETAIL",
  "methodology_valid": $([ "$METHODOLOGY_OK" -eq 1 ] && echo true || echo false),
  "enum_wall_scope": "the --branch run end to end: enumeration plus its own shard reload, sort, dedupe, output write, gzip check and hash; not enumeration-only",
  "sha_scope": "logical (decompressed stream; gzip -dc solutions.bin | sha256sum when gz-framed) — the CANONICAL_HASHES.md convention; container_sha is the on-disk file and is NOT comparable to any anchor",
  "control": {
    "enum_wall_ns": ${ENUM_N_NS:-null},
    "merge_wall_ns": ${MERGE_N_NS:-null},
    "sha": "${SHA_N:-TBD}",
    "container_sha": "${CSHA_N:-TBD}",
    "framing": "${FRAMING_N:-unknown}",
    "records": ${RECS_N:-null},
    "page_cache_flush": "$PCF_N",
    "page_cache_flush_detail": "$PCF_DETAIL_N"
  },
  "treatment": {
    "enum_wall_ns": ${ENUM_U_NS:-null},
    "merge_wall_ns": ${MERGE_U_NS:-null},
    "sha": "${SHA_U:-TBD}",
    "container_sha": "${CSHA_U:-TBD}",
    "framing": "${FRAMING_U:-unknown}",
    "records": ${RECS_U:-null},
    "page_cache_flush": "$PCF_U",
    "page_cache_flush_detail": "$PCF_DETAIL_U"
  },
  "speedup_enum_pct": "${SPEEDUP_PCT}",
  "sha_preserved": $([ -n "${SHA_N:-}" ] && [ "${SHA_N}" = "${SHA_U:-}" ] && [ "${SHA_N}" != ABSENT ] && [ "${SHA_N}" != DECOMPRESS-FAILED ] && echo true || echo false),
  "artifacts": "${RESULTS_DIR:-NONE}/",
  "raw_transcripts": "$RAW_DIR/"
}
==== /PERF_BENCH_RESULT ====
EOF

# The `emit "DONE ..."` line used to sit INSIDE the heredoc above, so it was
# printed as literal text and never executed.
emit "DONE — raw transcripts in $RAW_DIR/"

# Machine-readable verdict, on its own line, for a caller to gate on with
#   scripts/perf_bench.sh ... | grep -qx PERF_BENCH_METHODOLOGY=OK
if [ "$METHODOLOGY_OK" -eq 1 ]; then
    printf '\nPERF_BENCH_METHODOLOGY=OK\n'
    emit "Copy the JSON block above into documentation/PERFORMANCE_HISTORY.md"
    exit 0
else
    printf '\nPERF_BENCH_METHODOLOGY=VIOLATED\n'
    emit "🔴 DO NOT paste this entry into PERFORMANCE_HISTORY.md — see the banner above"
    exit 3
fi
