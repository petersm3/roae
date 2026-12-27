#!/usr/bin/env bash
# Spot health pre-check for Azure Spot (low-priority) capacity.
#
# Answers: "is it currently safe to launch a Spot VM of <sku> in
# <region>?" via three escalating signals:
#   1. Azure-published SKU restrictions (quick; az vm list-skus)
#   2. Regional Spot vCPU quota headroom (quick; az vm list-usage --
#      `lowPriorityCores`, the bucket a Spot launch actually draws on,
#      NOT the per-family row for regular (non-interruptible) capacity)
#   3. Empirical probe — launch a small Spot VM of --probe-sku, see if it
#      provisions within 90s and doesn't immediately evict (definitive;
#      the probe is small and short-lived)
#
# Exit codes:
#   0 = OK to launch
#   2 = WAIT (transient capacity issue; caller retries per time-window
#       policy — see memory `feedback_spot_relaunch_time_window`)
#   3 = HARD-FAIL (region restricted, quota exhausted, or probe error
#       suggesting persistent issue — operator escalation needed)
#   4 = ERROR — THIS CHECK COULD NOT RUN. Not a verdict about capacity:
#       a missing or malformed argument, or an `az` call that failed or returned
#       something unparseable, or (Q-860) no random probe-name suffix
#       could be read from /dev/urandom. Treat it exactly as a HARD-FAIL for the
#       purposes of launching (do not launch), but escalate it as a
#       BROKEN PRECHECK rather than as an Azure capacity signal.
#       (Code 4 existed and was undocumented here until 2026-09-02 —
#       a caller written against this header's 0/2/3 would have fallen
#       through its own case statement on the one code that means
#       "nothing was measured".)
#
# MACHINE-READABLE VERDICT. Every exit path prints exactly one BARE line
#
#     SPOT_PRECHECK=OK | WAIT | HARD-FAIL | ERROR
#
# on stdout, with nothing before or after it on that line, so a caller can
# match it with `grep -qx 'SPOT_PRECHECK=OK'` — never by exit-code convention
# and never by reading the prose. Before 2026-09-02 the only two tokens this
# script emitted were `[precheck] SPOT_PRECHECK=ERROR need_vcpu ...` and
# `SPOT_PRECHECK=ERROR quota-unreadable`: one prefixed, both with trailing
# text, both on stderr, so `grep -qx` could not match either and the OK/WAIT/
# HARD-FAIL paths emitted no token at all. A verdict a matcher cannot read is
# not a verdict.
#
# Usage:
#   spot_health_precheck.sh <region> <target_sku> <need_vcpu> \
#       --resource-group <rg> --probe-sku <size> --vnet <vnet> --nsg <nsg>
#
# Every argument is REQUIRED and none has a default (2026-11-15, operator decision D5, so no
# region, VM size, resource group or network name is built into this public script). A
# missing or empty one prints `missing required argument(s): <names>` and the usage line on
# stderr, then SPOT_PRECHECK=ERROR (rc 4), before anything is read or provisioned. Options
# may come before or after the three positional arguments. The `RG` environment variable an
# earlier version read is no longer consulted (its default was the project's resource group,
# held for this decision by CX-36B-C from Codex (gpt-6-astra) findings F10-001#3, F10-002#4, F10-003#3).
#
# Args:
#   region            the region to check, e.g. <region>
#   target_sku        the VM size the campaign will launch, e.g. <vm-size>
#   need_vcpu         vCPUs the target campaign needs (a plain integer)
#   --resource-group  the resource group the probe VM is created in and deleted from
#   --probe-sku       the small VM size the signal-3 probe launches
#   --vnet            an existing vnet in <region> for the probe (subnet `default`)
#   --nsg             an existing network security group in <region> for the probe
#
# Stdout: one line per signal checked + final OK/WAIT/HARD-FAIL verdict.
# Stderr: errors and probe output.

set -uo pipefail
export LC_ALL=C   # Q-1573: bash's [0-9] follows the locale; in C it is the ten ASCII digits (see need_vcpu below)

# D5: every input is an argument with no default. Argument problems are ERROR (rc 4), the code
# for "this check could not run", printed before any `az` call or /dev/urandom read.
usage() {
    echo "usage: spot_health_precheck.sh <region> <target_sku> <need_vcpu> --resource-group <rg> --probe-sku <size> --vnet <vnet> --nsg <nsg>" >&2
}
arg_error() {
    echo "$*" >&2
    usage
    echo "SPOT_PRECHECK=ERROR"
    exit 4
}
POS=(); RG=""; PROBE_SKU=""; PROBE_VNET=""; PROBE_NSG=""
while [ $# -gt 0 ]; do
    case "$1" in
        --resource-group|--probe-sku|--vnet|--nsg)
            [ $# -ge 2 ] || arg_error "missing value for $1"
            case "$1" in
                --resource-group) RG="$2" ;;
                --probe-sku)      PROBE_SKU="$2" ;;
                --vnet)           PROBE_VNET="$2" ;;
                --nsg)            PROBE_NSG="$2" ;;
            esac
            shift 2 ;;
        -*) arg_error "unknown option: $1" ;;
        *) POS+=("$1"); shift ;;
    esac
done
[ "${#POS[@]}" -le 3 ] || arg_error "too many positional arguments (${#POS[@]}); expected <region> <target_sku> <need_vcpu>"
REGION="${POS[0]-}"
TARGET_SKU="${POS[1]-}"
NEED_VCPU="${POS[2]-}"
_missing=""
for _req in "region:$REGION" "target_sku:$TARGET_SKU" "need_vcpu:$NEED_VCPU" "--resource-group:$RG" \
            "--probe-sku:$PROBE_SKU" "--vnet:$PROBE_VNET" "--nsg:$PROBE_NSG"; do
    [ -n "${_req#*:}" ] || _missing="$_missing ${_req%%:*}"
done
[ -z "$_missing" ] || arg_error "missing required argument(s):$_missing (none has a default)"

# Codex v2 / fail-open class: `[ "$FREE" -lt "$NEED_VCPU" ]` ERRORS when NEED_VCPU is
# not an integer ("integer expression expected"), and bash treats a failed test as
# FALSE -- so the script fell through to "signal-2 OK" and printed a green light
# having checked nothing, immediately before a real `az vm create`. Measured with
# NEED_VCPU=128vCPU. Validate the input instead of trusting the caller.
# Q-1573 (2026-12-26): that held only in the C locale. Under en_US.utf8 bash's [!0-9] also passed digits
# such as `１２８` (fullwidth) and `1٣`, the quota test errored, and the script printed "signal-2 OK" with
# 28 vCPU free and went on to signal 3, which creates a probe VM. LC_ALL=C is now exported at the top, the
# case lists the ten ASCII digits, and the quota test is written so that an error gives WAIT.
case "$NEED_VCPU" in
    ''|*[!0123456789]*)
        echo "need_vcpu must be a plain integer, got: $NEED_VCPU" >&2
        echo "SPOT_PRECHECK=ERROR"
        exit 4 ;;
esac
# Codex (gpt-6-astra) F04-022#4 (FV2 D1239): digits alone are not enough -- a value beyond bash's
# integer range makes the later `-lt` error, which reads as false, and the quota check passed. At
# most 6 digits keeps every comparison below in range.
if [ "${#NEED_VCPU}" -gt 6 ]; then
    echo "need_vcpu must be at most 6 digits, got: $NEED_VCPU" >&2
    echo "SPOT_PRECHECK=ERROR"
    exit 4
fi

# Q-860: the probe's name is the ONLY thing cleanup_probe() keys its `az vm delete` on, and RG
# is shared. It was `spot-health-probe-$$`: PIDs collide across hosts (and recycle on one), so
# two concurrent prechecks could create the same name and one run's delete could remove the
# other's probe mid-measurement. The name now carries 8 hex chars (32 bits) read from
# /dev/urandom beside the PID. If that read fails we stop here, before anything is provisioned,
# rather than fall back to the colliding name. Length: 18 + PID (<= 7) + 1 + 8 = at most 34
# chars, inside Azure's 64-char Linux VM name limit, and the derived NIC name (+5) inside 80.
PROBE_RAND=$(od -An -N4 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n')
case "$PROBE_RAND" in
    [0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]) ;;
    *)
        echo "could not read a random probe-name suffix from /dev/urandom (got: '${PROBE_RAND}'); refusing to provision a probe whose name could collide" >&2
        echo "SPOT_PRECHECK=ERROR"
        exit 4 ;;
esac
PROBE_NAME="spot-health-probe-$$-${PROBE_RAND}"
PROBE_TIMEOUT_SEC=90

log() { echo "[$(date -u +%FT%TZ)] $*"; }

# The single exit point. The token is printed BARE and LAST so it is the line a
# `grep -qx` matcher reads; the reason goes through log(), which timestamps and
# indents and therefore can never be mistaken for the token.
verdict() {   # <OK|WAIT|HARD-FAIL|ERROR> <exit-code> [reason ...]
    local _v="$1" _rc="$2"; shift 2
    [ "$#" -gt 0 ] && log "  $*"
    echo "SPOT_PRECHECK=$_v"
    exit "$_rc"
}

log "=== Spot health pre-check: $TARGET_SKU in $REGION, need ${NEED_VCPU} vCPU ==="

# ===== Signal 1: SKU restrictions =====
log "Signal 1: Azure-published restrictions for $TARGET_SKU in $REGION"
# SIBLING OF THE CHARGED DEFECT, found sweeping (2026-09-02). Signal 2 was hardened to
# ERROR on an unreadable quota; signal 1 was left reading a DEAD `az` as good news. With a
# stub `az` that fails every call (the "not logged in" case, one `az account clear` away
# on any host), this printed "signal-1 OK: no published restrictions for
# <target_sku>" -- a positive attestation about Azure produced without reaching
# Azure. Today signal 2 catches the same broken `az` a few lines later, so the script still
# exits non-zero; that is luck, not design, and the OK line is false either way.
#
# THE EMPTY-ARRAY CASE IS ALSO NOT "UNRESTRICTED". `--query "[?name=='X'].restrictions"`
# returns `[]` when NO SKU ROW MATCHED -- the SKU is not offered in this region at all, or
# the name is misspelled -- which is the strongest possible reason not to launch, and it
# was folded in with `[[]]` (one row matched, empty restrictions = genuinely fine) into a
# single "OK". Three distinguishable states were being reported as one.
if ! RESTRICTIONS=$(az vm list-skus -l "$REGION" --query "[?name=='$TARGET_SKU'].restrictions" -o json 2>/dev/null); then
    verdict ERROR 4 "signal-1 ERROR: \`az vm list-skus\` failed (not logged in? az missing?). Nothing about $TARGET_SKU was measured."
fi
_R1=$(printf '%s' "$RESTRICTIONS" | tr -d '[:space:]')
case "$_R1" in
    '')
        verdict ERROR 4 "signal-1 ERROR: \`az vm list-skus\` returned NOTHING. An empty answer is not 'no restrictions' -- it is a check that did not run." ;;
    '[]')
        log "  signal-1 HARD-FAIL: no SKU named $TARGET_SKU is offered in $REGION"
        log "  (an empty result set means the SKU/region pair does not exist, or the SKU"
        log "   name is wrong -- either way there is nothing to launch here)"
        verdict HARD-FAIL 3 ;;
    '[[]]')
        log "  signal-1 OK: $TARGET_SKU is offered in $REGION with no published restrictions" ;;
    *)
        # Codex F04-022#5 (FV2 D1234): any answer that was not exactly [] / [[]] used to read OK
        # whenever a case-insensitive grep for the region found nothing, so an error object, a
        # truncated response or restrictions keyed differently all cleared signal 1. The answer is
        # now parsed: it must be a list of per-SKU restriction lists of objects; a restriction whose
        # restrictionInfo.locations (or values) names the region is a HARD-FAIL; any other shape is
        # an ERROR, because nothing was measured.
        R1V=$(python3 -c '
import json, sys
region = sys.argv[1].lower()
try:
    d = json.loads(sys.stdin.read())
except Exception:
    print("BADJSON"); sys.exit(0)
if not isinstance(d, list) or not d or not all(isinstance(x, list) for x in d):
    print("BADSHAPE"); sys.exit(0)
hit = False
for rl in d:
    for r in rl:
        if not isinstance(r, dict):
            print("BADSHAPE"); sys.exit(0)
        ri = r.get("restrictionInfo")
        locs = (ri.get("locations") if isinstance(ri, dict) else None) or []
        vals = r.get("values") or []
        if not isinstance(locs, list) or not isinstance(vals, list):
            print("BADSHAPE"); sys.exit(0)
        if region in [str(v).lower() for v in locs + vals]:
            hit = True
print("REGION" if hit else "ELSEWHERE")
' "$REGION" <<<"$RESTRICTIONS" 2>/dev/null) || R1V=NOPY
        case "$R1V" in
            REGION)
                log "  signal-1 HARD-FAIL: $TARGET_SKU restricted in $REGION"
                log "  restrictions: $RESTRICTIONS"
                verdict HARD-FAIL 3 ;;
            ELSEWHERE)
                log "  signal-1 OK: restrictions present but not in $REGION" ;;
            *)
                verdict ERROR 4 "signal-1 ERROR: the restrictions answer could not be read as a list of restriction lists ($R1V); nothing about $TARGET_SKU in $REGION was measured. Answer: $(printf '%.300s' "$RESTRICTIONS")" ;;
        esac ;;
esac

# ===== Signal 2: regional Spot (low-priority) vCPU quota headroom =====
# 🔴 THIS USED TO READ THE WRONG BUCKET. It queried the VM family's own usage row, the
# bucket for REGULAR (non-interruptible) capacity. A Spot VM does not consume
# family quota and a Regular VM does not consume Spot quota; DEPLOYMENT.md §quota states
# they are two separate buckets. Everything this script does is about a `--priority Spot`
# launch, so the family row is the wrong question and answering it produced false WAITs.
# Measured read-only 2026-09-19 in one region: the family row 4/10 -> FREE=6 -> WAIT at
# NEED_VCPU=128, while `lowPriorityCores` was 0/128, i.e. the full 128 Spot
# cores were free at that moment. (A second region the same day: family 40/130, Spot 64/128.)
log "Signal 2: regional Spot (low-priority) vCPU quota headroom in $REGION"
if ! USAGE_JSON=$(az vm list-usage -l "$REGION" --query "[?name.value=='lowPriorityCores']|[0]" -o json 2>/dev/null); then
    verdict ERROR 4 "signal-2 ERROR: \`az vm list-usage\` failed; Spot quota was not measured."
fi
# az now emits these as QUOTED STRINGS ("currentValue": "8"), not bare numbers. The
# original pattern required an unquoted digit and so matched NOTHING -- which became
# FREE=0 and printed "only 0 free", a false WAIT that would block every launch while
# 122 vCPU were actually free. Accept both forms. (Same class as the known az
# silent-wrong-answer traps: -o tsv rendering null as "None", diskSizeGB vs diskSizeGb.)
# Codex F04-022#6 (FV2 D1236): `\K[0-9]+` read the digit PREFIX of a malformed value ("limit":
# "12abc" -> 12). The whole token must be digits: parsed as JSON, each value a bare integer or a
# string of 1-9 digits, else empty (and the ERROR below).
read -r USED LIMIT < <(python3 -c '
import json, re, sys
try:
    d = json.loads(sys.stdin.read())
except Exception:
    sys.exit(0)
def num(v):
    if isinstance(v, bool): return ""
    if isinstance(v, int) and 0 <= v < 10**9: return str(v)
    if isinstance(v, str) and re.fullmatch(r"[0-9]{1,9}", v): return str(int(v))
    return ""
if isinstance(d, dict):
    u, l = num(d.get("currentValue")), num(d.get("limit"))
    if u and l: print(u, l)
' <<<"$USAGE_JSON" 2>/dev/null) || true
# An unreadable quota is NOT "0 free". Both arms of the old arithmetic silently
# treated a failed `az` call as zero, which happened to fail closed here -- but it
# reported "0 / 0 used" as though measured. A check that cannot see its target must
# ERROR, not report a number it did not obtain.
case "${USED:-}" in ''|*[!0-9]*) USED=""; esac
case "${LIMIT:-}" in ''|*[!0-9]*) LIMIT=""; esac
if [ -z "$USED" ] || [ -z "$LIMIT" ]; then
    log "  signal-2 ERROR: could not read lowPriorityCores quota from az (empty or unparseable)"
    verdict ERROR 4 "refusing to report headroom this check did not measure"
fi
FREE=$((LIMIT - USED))
log "  regional Spot pool (lowPriorityCores): $USED / $LIMIT used; $FREE free"
if ! [ "$FREE" -ge "$NEED_VCPU" ]; then   # Q-1573: a test that errors waits
    log "  signal-2 WAIT: need $NEED_VCPU Spot vCPU but only $FREE free in the region"
    log "  (a deallocated Spot VM still counts -- measured 2026-09-19: one region read"
    log "   lowPriorityCores 64/128 while its only Spot VM, a 64-core one, was deallocated;"
    log "   delete or shrink one to free quota)"
    verdict WAIT 2
fi
log "  signal-2 OK: $FREE vCPU free, enough for $NEED_VCPU"

# ===== Signal 3: empirical probe (a small --probe-sku Spot VM) =====
log "Signal 3: empirical probe — provisioning $PROBE_SKU Spot for ${PROBE_TIMEOUT_SEC}s timeout"

# Cleanup on exit
cleanup_probe() {
    az vm delete -g "$RG" -n "$PROBE_NAME" --yes --no-wait 2>/dev/null || true
    # also remove any orphan NIC/IP/disk if they were created
    az network nic delete -g "$RG" -n "${PROBE_NAME}VMNic" --no-wait 2>/dev/null || true
}
trap cleanup_probe EXIT

PROBE_START=$(date +%s)
az vm create \
    --resource-group "$RG" \
    --name "$PROBE_NAME" \
    --location "$REGION" \
    --size "$PROBE_SKU" \
    --priority Spot \
    --eviction-policy Delete \
    --max-price -1 \
    --image Ubuntu2404 \
    --admin-username solver \
    --ssh-key-values "$HOME/.ssh/id_rsa.pub" \
    --vnet-name "$PROBE_VNET" \
    --subnet default \
    --nsg "$PROBE_NSG" \
    --public-ip-address "" \
    --os-disk-size-gb 32 \
    --tags purpose=spot_health_probe \
    --no-wait > /dev/null 2>&1 || \
    verdict HARD-FAIL 3 "signal-3 HARD-FAIL: \`az vm create\` was REJECTED outright (not a capacity decline -- a bad SKU, RG, vnet/subnet/NSG name, or missing ssh key). The probe never existed, so the polling loop below would have timed out and reported WAIT, i.e. 'transient capacity', for a configuration error."

# Poll for the VM to reach "VM running" within the timeout
PROBE_OK=0
while [ $(($(date +%s) - PROBE_START)) -lt "$PROBE_TIMEOUT_SEC" ]; do
    sleep 10
    # 🔴 `az vm show --query 'instanceView.statuses[...]' -d` returns EMPTY with rc 0 --
    # `-d` flattens the power state into the top-level `powerState` field and does not
    # expose an `instanceView` member to the JMESPath query, so the old form could never
    # equal "VM running" and every poll fell through to WAIT. Measured read-only
    # 2026-09-19 against a running VM: old form -> empty, `--query 'powerState' -d` ->
    # "VM running". (`az vm get-instance-view` is the other working form; it needs no -d.)
    POW=$(az vm show -g "$RG" -n "$PROBE_NAME" --query 'powerState' -d -o tsv 2>/dev/null)
    PROV=$(az vm show -g "$RG" -n "$PROBE_NAME" --query 'provisioningState' -o tsv 2>/dev/null)
    log "  probe poll: prov=$PROV pow=$POW"
    if [ "$PROV" = "Succeeded" ] && [ "$POW" = "VM running" ]; then
        PROBE_OK=1
        break
    fi
    if [ "$PROV" = "Failed" ]; then
        log "  signal-3 WAIT: probe provisioning FAILED (Azure declined Spot allocation)"
        verdict WAIT 2
    fi
done

if [ "$PROBE_OK" -eq 0 ]; then
    log "  signal-3 WAIT: probe did not reach 'VM running' within ${PROBE_TIMEOUT_SEC}s"
    verdict WAIT 2
fi

# Probe survived initial provisioning; quickly check it's still running
# (catches the immediate-evict-after-allocation case)
sleep 15
FINAL_POW=$(az vm show -g "$RG" -n "$PROBE_NAME" --query 'powerState' -d -o tsv 2>/dev/null)
if [ "$FINAL_POW" != "VM running" ]; then
    log "  signal-3 WAIT: probe evicted within 15s of provisioning (Spot capacity unstable)"
    verdict WAIT 2
fi
log "  signal-3 OK (advisory): a $PROBE_SKU probe ran for 15s without eviction"

# ===== Verdict =====
# Codex F04-022#8 (FV2 D1237): the probe is a SMALL VM ($PROBE_SKU); its allocation is a capacity
# signal for the region, not evidence that $TARGET_SKU will allocate (probing the target itself
# would mean a full launch). The OK below rests on signals 1-2; signal 3 can only veto (WAIT).
log "  SPOT_PROBE_SKU=$PROBE_SKU (signal 3 is a capacity signal, not clearance for $TARGET_SKU)"
log "=== VERDICT: OK — signals 1-2 clear $TARGET_SKU Spot in $REGION (published restrictions, quota); signal 3 is advisory, not clearance for $TARGET_SKU ==="
verdict OK 0
