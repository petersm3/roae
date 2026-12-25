#!/usr/bin/env bash
# G4b + G5: build the folded f/g/t catalog one layer at a time, check, store and hash each layer, and resume after
# a loss of the scratch volume.
#
#   build_folded.sh --target workstation --root DIR | (--scratch DIR --catalog DIR --out DIR) [options]
#
# Order: g n -> 0, then f 0 -> n, then t n -> 0. Each layer:
#   build (foldgt/foldooc, one layer per process) -> digest (foldcut digest: sha256 of the folded row stream, the
#   canonical identity, and the four section digests) -> check (foldcut: g: I2 recurrence + row set; f: I1 against g_k;
#   t: I3 + I4/I6) -> store (solve_fold --kc-fold-pack: the layer as a solve.c v2 layer file in the catalog, the 15 TB
#   catalog's own block layout and codec; the packer's sha256 of the raw stream, computed while it compresses, must
#   equal the digest; then (G4c) --kc-fold-verify rebuilds the row stream from the stored file IN PARALLEL and compares
#   it byte for byte with the raw layer still in scratch, whose files must be unchanged since the digest) -> hash
#   (sha256 + md5 of every stored file, the two concurrently) -> record (each stored file read back from the catalog,
#   its md5 kept beside it) -> the layer's done record = the layer is DONE.
# Volumes: --root DIR puts scratch at DIR/scratch, the catalog at DIR/catalog and logs/manifests at DIR/out; --scratch,
#   --catalog and --out override each. The catalog holds the kept layers (the reader's catalog layout: f/, g/, t/,
#   FOLDED_UNIVERSE.txt) and only it; scratch holds raw working layers only and is emptied on every start.
#   If scratch and catalog are on different filesystems, each has its own start minimum and floor
#   (STOP_REASON=DISK_FLOOR_SCRATCH / DISK_FLOOR_CATALOG); on one filesystem the combined check applies (DISK_FLOOR).
# Destination of record: the catalog itself (done records in catalog/done/).
# Resume: local files are never trusted unverified. Every start empties scratch, reads the done records from the
#   destination (an unbroken prefix of the order), and for each input the next layer needs (g_k: g_(k+1); f_k: f_(k-1)
#   and g_k; t_k: t_(k+1), f_k, g_k) checks the catalog's stored files against the done record (size, md5, sha256),
#   and rebuilds the raw rows in scratch (G4c: in parallel), whose size and row count must equal the record. Its sha256 must equal the
#   record too: checked at once (serial, in-order) for f_(k-1), which only a builder reads; for every other input
#   (G4c, "deferred") by the consumer check of this same layer, which hashes the input in-stream against the record
#   (foldcut --child-sha / --g-sha / --f-sha / --gkeys-sha; a mismatch is CHECK_FAIL before the layer can be DONE).
#   A raw copy still in scratch from this run (verified when it was built) is used as is.
#   Any difference with no good copy: RESUME_INPUT_CORRUPT.
#
# Options (defaults in brackets):
#   --pl P1,..,Pn --b0 a,b,c,d,e        universe [n=31: 1..31 ; 2,8,13,7,1]
#   --threads T [nproc]  --mem-mb M [auto]  --chunk-mb C [0 = builder default]  (builders; T also = pack threads)
#                                       auto (2026-11-17, MEM16 audit C0) = 60 % of MemTotal (the n=31 trials ran 307,200 of
#                                       512 GiB and 49,152 of 64 GiB). Before any build the driver computes the builders'
#                                       merge read-buffer floor P x nruns x 2 x maxrow with
#                                       nruns ~ c x T x L / M (Fable finding 27: c measured at n=31, f 1.44, g 2.27, t 3.02)
#                                       for the largest raw f, g, t layers
#                                       and refuses a --mem-mb below it: STOP_REASON=BUILDER_MEM_BELOW_FLOOR (exit 2)
#   --max-layer-bytes B [auto]          the largest raw layer for that floor: auto = n=31 measured f16 1,119 GB, g16 all-states
#                                       544 GB, t16 318 GB; other n: no floor check unless B is given (then used for f, g, t)
#   --check-mem-gb G [80% of RAM]       cap on the layers foldcut holds in memory (CHECK_MEM refusal above it)
#   --zlevel L [6]                      zlib level of the v2 blocks (SOLVE_F1_OOC_GZIP_LEVEL; 6 = the 15 TB catalog's)
#   --verify compare|sha [compare]      per-layer check of the stored layer (G4c): compare = parallel rebuild compared byte
#                                       for byte with the raw layer in scratch; sha = the same plus the rebuilt stream's own
#                                       sha256 (in-order, one core: the G4b-literal check, slower)
#   --v2-stream-sha 0|1 [0]             also compute the engine's provenance-only v2 logical-stream sha256 at finalize (a
#                                       second serial inflate of every block; G4b did it always; 0 records not_computed)
#   --solve-fold BIN                    a prebuilt solve_fold [built by make_solve_fold_r1.sh in this directory]
#   one filesystem:   --min-free-start BYTES [7.0 TiB]  --floor BYTES [0.3 TiB]
#   two filesystems:  --min-free-scratch BYTES [3.2 TiB] --floor-scratch BYTES [0.2 TiB]
#                     --min-free-catalog BYTES [3.0 TiB] --floor-catalog BYTES [0.02 TiB]
#   --poll-s S [30]                     watchdog interval during long steps (free space of both volumes)
#   --step-timeout S [43200]            per-step timeout (lane binaries always run under timeout)
#   --stop-after STAGE:K                stop (BUILD_FOLDED=PARTIAL) once that layer is DONE (for partial-ladder trials)
#   --stop-after g|f|t                  (2026-11-17, one stage per night) stop once that whole STAGE is DONE (its last layer
#                                       g00 / fNN / t00 stored and its done record in the catalog): prints
#                                       STOP_REASON=STOP_AFTER_<stage> and BUILD_FOLDED=PARTIAL, exit 0; the next run (empty
#                                       scratch) resumes from the catalog at the next stage. t = the end.
#   --gate-only                         (2026-11-17) build nothing: read the done records from the
#                                       catalog and run the END-OF-STAGE GATE below, then exit
#   END-OF-STAGE GATE (the end of EVERY run: a --stop-after stage or STAGE:K stop and the end of a full build; and
#     --gate-only). Fixes of Fable's second pass (findings 22-26, 31), 2026-11-17: the layers the catalog must hold
#     are known (every layer of the order up to the --stop-after point, else all 3(n+1)); a missing done record is NO.
#     For each: the done record and every stored file are read back from the catalog and compared with the
#     record (size, md5, sha256; the stored md5 note is not trusted). A done record in any run directory under --out
#     that the catalog lacks is NO. Then the logs of EVERY run directory under --out (builder, check, pack and verify
#     logs, /usr/bin/time records), the driver log (with the gate's line on the layers) and COST_TIME_RECORD.tsv are
#     stored as runlogs/run_<id>.tar.gz, and the verdict as gate/run_<id>.result, each read back and compared. Prints
#     SAFE_TO_DEALLOCATE=YES only if everything matched; else SAFE_TO_DEALLOCATE=NO with the offending names and exit 14.
#   --require-done g|f|t                refuse to start (STOP_REASON=DEST_REQUIRED_STAGE_MISSING, exit 8) unless that stage's
#                                       last layer is DONE in the catalog (the f night: --require-done g; t: f)
#   --mem-floor-only                    print BUILDER_MEM_FLOOR=OK|NONE or the refusal, and exit (no build)
#   An existing UNIVERSE.txt is never overwritten (finding 24).
#   --gdomain all|P [all]               g domain of the KEPT catalog (ALLSTATES_G 2026-11-17, operator decision 2026-11-16):
#                                       all = foldgt --gall rows (every level-k budget slot; magic F1FDGAL2), so the catalog is
#                                       1:1 with the 15 TB f/g/t catalog and all 96 LAYERSHA digests are rebuildable; P = the
#                                       reachable-parity g of G4b-G5 (legacy; F1FDGLY2)
#   --expect-kcd-gall FILE              (gdomain all) reference all-states g KCD1 layer lines;
#                                       --expect-kcd then gates the g layer's REACHABLE KCD1 line (the --gall run writes both)
#   --digest packer|separate [packer]   finding 3b: the identity sha256 and the four section digests are computed by the
#                                       packer from the read it compresses (no separate read of the raw layer); the order is
#                                       then build -> store -> checks -> verify. separate = the G5 order (foldcut digest first).
#   --src DIR                           directory holding verify.c (the merged builders and checks) [the repository layout]
#   --expect-kcd FILE                   reference KCD1 layer lines "L <stage> <k> ...": a layer
#                                       with a reference line must reproduce it byte for byte, else STOP_REASON=EXPECT_MISMATCH
#   --expect-N DEC / --expect-troot DEC  the published N must equal g(root) at g00, and Stage T's t(root) the t00 root
#                                       (finding 4: in-line gates against external references; stop at once)
# Exit codes: 0 DONE/PARTIAL; 2 usage; 3 DISK_START_REFUSED; 5 DISK_FLOOR*; 6 CHECK_FAIL; 7 BUILD_FAIL; 8 DEST_* (store,
#   read-back, md5); 10 RESUME_INPUT_CORRUPT; 11 DEST_UNIVERSE_MISMATCH / DEST_INCONSISTENT; 12 SCRATCH_* refusals;
#   13 EXPECT_MISMATCH; 99 test hook (simulated loss of the machine). Every stop prints STOP_REASON=<name> and BUILD_FOLDED=STOPPED.
# Test hooks act only with FOLDED_TEST=1 (a hook set without it refuses the run; finding 21). Test hooks (environment): FOLDED_TEST_DIE_AT=stage:k:step (exit 99 there; steps: built digested checked compressed
#   uploaded_partial uploaded done), FOLDED_TEST_FREE_FILE=FILE / FOLDED_TEST_FREE_FILE_CATALOG=FILE (free space of the
#   scratch / catalog volume is read from FILE instead of df), FOLDED_TEST_FREE_AT=stage:k:step:BYTES and
#   FOLDED_TEST_FREE_CAT_AT=stage:k:step:BYTES (write BYTES to that file at that point), FOLDED_TEST_SLOW_STEP=TAGPREFIX
#   (a step whose tag starts with it sleeps 6 s first, so the in-step watchdog can be tested), FOLDED_TEST_FLIP_AT=stage:k:OFFSET
#   (flip bit 0 of that byte of the freshly built layer before its digest: the checks must stop the build),
#   FOLDED_TEST_FLIP_INPUT=NAME:OFFSET (flip that byte of input NAME right after it is rebuilt from the catalog: the
#   rebuild's own sha256 check (f_(k-1)) or the consumer check (deferred inputs) must stop the build),
#   FOLDED_TEST_TOUCH_RAW_AT=stage:k (rewrite the fresh raw layer's first segment with the same bytes after the pack: the
#   raw-unchanged guard of the per-layer verify must stop the build), FOLDED_TEST_REGZ_STORE_AT=stage:k (after the pack,
#   re-compress one value block of the stored layer with one bit changed (valid zlib, consistent index): the parallel
#   verify must find that it differs from the raw layer).
# v2 (the driver spec as approved + amendment 1, change set A1.6 items 1-8 and 10):
#   --min-limit-s N [120] --min-rate-bps N [1048576]: every outside command runs under L(size) = min(step timeout,
#   min-limit + size / min-rate), then KILL 10 s later (TM-3, TM-5). A lock on --out/.build_folded.lock, held by every
#   child, keeps a second start out (exit 9). TERM/INT/HUP: children ended, exit 15. Exit codes also: 2 USAGE,
#   BAD_OPTION_VALUE, TRACING_ON, TEST_HOOKS_WITHOUT_SWITCH; 5 DISK_NO_ROOM, DISK_WRITE_FAILED; 14 GATE_NO.
# r1fix (2026-11-22, review round 1): the fixes of step-4 round 1 (Fable F1-F14, Codex R1-R40), each
#   marked by its finding id below.
# r2fix (2026-11-22, review round 2): the fixes of step-4 round 2 (Fable F1-F13 with the N1 ruling, Codex
#   R1-R39): the trap text and the one-command body with its fail-closed tail (N1/F1), each marked by its finding id below.
#   A start that finds every layer and the final records in the catalog, with the stop point t or none, runs the gate
#   only (R14) and ends BUILD_FOLDED=DONE already_complete=1.
# r3fix (2026-11-23, review round 3, spec amendment 4): the verdict record is stored in two steps
#   (PENDING, read back; then YES, last); a stop never stores; the success endings through fin (C10).
# r4fix (2026-11-23, review round 4): both writes of the verdict record checked (D2); the YES line as fin (D7).
# r5fix (2026-11-24, review round 5): every grouped write checked as a whole (K1); check_rec needs rows, bytes, sha256.
# Public cut: the remote-destination path of the driver that ran (its URL options, transfer tools and their checks) is
#   removed; the catalog is the only destination, and --out/tool_private/ (the transfer tools' folder) is never made.
#   Every other check and stop condition is unchanged, except one order. Under --gate-only or --require-done, a
#   destination without UNIVERSE.txt and its .md5 note is refused at the start, before --out, the lock, the scratch or
#   the catalog is created or written: exit 8, STOP_REASON=DEST_REQUIRED_STAGE_MISSING, printed but not logged (no time
#   stamp, no build_folded.log). Measured against the driver (V2 fix notes, h4 cases a-f, n1-n16), that one order also
#   means: (a) the driver writes --out, the catalog marker and the scratch folders before its own refusal; the cut writes
#   none of them, and a scratch it was given is kept as it was; (b) where the driver stops first for another reason, the
#   cut stops with exit 8 instead: SCRATCH_OVERLAP or SCRATCH_NOT_OURS (12), DISK_START_REFUSED (3), ANOTHER_RUN_ACTIVE
#   (9), BAD_OPTION_VALUE such as a missing verify.c (2), or a failed catalog init (BUILD_FAIL, 7); (c) the driver's
#   "without its .md5 sidecar" note is not printed for such a destination; (d) --gate-only then prints
#   SAFE_TO_DEALLOCATE=NO stopped=DEST_REQUIRED_STAGE_MISSING where the driver names its own reason. The driver's two
#   refusals also stay in their place after the second look at UNIVERSE.txt, so a destination whose note is gone by
#   then is still refused there (exit 8), as in the driver. Plain runs, and runs on a destination with a stored
#   UNIVERSE.txt, measured equal apart from tool_private/.
set -uo pipefail
case $- in *x*) set +x; [[ " $* " == *" --gate-only "* ]] && echo "SAFE_TO_DEALLOCATE=NO stopped=TRACING_ON"; echo "BUILD_FOLDED=STOPPED reason=TRACING_ON"; exit 2;; esac   # CR-5: no tracing
set +a; GO0=0; [[ " $* " == *" --gate-only "* ]] && GO0=1   # TM-1 (E28): a --gate-only refusal says NO
# The two operator items of amendment 1 (A1.7), decided 2026-11-20 (DRIVER_SPEC_O1=REREAD, DRIVER_SPEC_O2=APPROVED); each is this one line.
O1_REREAD=1   # O1 (GT-8): 1 = (b), decided: a gate copy of a stored file that completed and does not match is read again inside the 2 retries, counted; 0 = (a) strict: (differs), NO
O2_FINALS=1   # O2 (GT-11): 1 = approved: every whole-build gate, also --gate-only, fetches and re-derives the final records; 0 = end of a build only, against local copies
refuse(){ echo "STOP_REASON=$1 ${2:-}"; [ $GO0 = 1 ] && echo "SAFE_TO_DEALLOCATE=NO stopped=$1"; echo "BUILD_FOLDED=STOPPED reason=$1"; exit "${3:-2}"; }   # TM-1: a refusal at start, before any write or request
# r2fix F4 (TM-7): a signal before the full handler below is set (no child, no transfer yet) is a named stop too. The trap
# text ends in a newline and a ')' for the bash 5.2.21 fault of N1 (see the handler below)
early_signal(){ trap '' TERM INT HUP; [ $GO0 = 1 ] && echo "SAFE_TO_DEALLOCATE=NO stopped=SIGNAL"; echo "BUILD_FOLDED=STOPPED reason=SIGNAL"; exit 15; }
trap $'early_signal\n)' TERM INT HUP
HERE=$(cd "$(dirname "$0")" && pwd); SELF="$HERE/$(basename "$0")"
TiB=1099511627776

# r2fix N1 / Fable F1 (B), TM-1, TM-2: the body of the script is ONE command, main, called once below. Whatever makes bash
# drop the command it is in (the bash 5.2.21 trap fault, an arithmetic or substitution error) leaves main as a whole; the
# lines after `main "$@"` are reached only then, and they end the run as BUILD_FAIL (code 7), never with a success line
main(){
# ---------------- arguments ----------------
TARGET=workstation ROOT="" SCR="" CAT="" OUT="" PL=$(seq -s, 1 31) B0=2,8,13,7,1 THREADS=$(nproc) MEMMB=auto CHUNKMB=0 MAXLB=auto
CHECKMEM=$(awk '/MemTotal/ {printf "%.1f", $2 * 1024 * 0.8 / 1e9}' /proc/meminfo) ZLEVEL=6 SFBIN=""
MINFREE=$((7 * TiB)) FLOOR=$((3 * TiB / 10)) MINSCR=$((32 * TiB / 10)) FLOORSCR=$((2 * TiB / 10)) MINCAT=$((3 * TiB)) FLOORCAT=$((2 * TiB / 100))
POLL=30 STEPTO=43200 STOPAFTER="" SRC="" VERIFY=compare V2SHA=0 EXPKCD="" EXPN="" EXPTR="" GD=all EXPKCDG="" DIGM=packer GATEONLY=0 REQDONE="" FLOORONLY=0
MINL=120 MINR=1048576 CHILD="" CHILD2="" IN_GATE=0 TRETRY=0 MMEV=0 GK="" VFINAL=0 VR="" VHDR=""
usage(){ sed -n '2,/^set -uo pipefail/p' "$SELF" | grep -v '^set -uo' | sed 's/^# \{0,1\}//'; [ $GO0 = 1 ] && echo "SAFE_TO_DEALLOCATE=NO stopped=USAGE"; echo "BUILD_FOLDED=STOPPED reason=USAGE"; exit 2; }
while [ $# -gt 0 ]; do
  case $1 in --gate-only|--mem-floor-only|-h|--help) ;; *) [ $# -ge 2 ] || usage;; esac   # E28: an option without its value
  case $1 in
    --min-limit-s) MINL=$2;; --min-rate-bps) MINR=$2;;
    --target) TARGET=$2;; --root) ROOT=$2;; --scratch) SCR=$2;; --catalog) CAT=$2;; --out) OUT=$2;; --pl) PL=$2;; --b0) B0=$2;;
    --threads) THREADS=$2;; --mem-mb) MEMMB=$2;; --max-layer-bytes) MAXLB=$2;; --chunk-mb) CHUNKMB=$2;; --check-mem-gb) CHECKMEM=$2;; --zlevel) ZLEVEL=$2;; --solve-fold) SFBIN=$2;;
    --min-free-start) MINFREE=$2;; --floor) FLOOR=$2;; --min-free-scratch) MINSCR=$2;; --floor-scratch) FLOORSCR=$2;;
    --min-free-catalog) MINCAT=$2;; --floor-catalog) FLOORCAT=$2;; --poll-s) POLL=$2;; --step-timeout) STEPTO=$2;; --stop-after) STOPAFTER=$2;; --gdomain) GD=$2;; --expect-kcd-gall) EXPKCDG=$2;; --digest) DIGM=$2;; --gate-only) GATEONLY=1; shift; continue;; --mem-floor-only) FLOORONLY=1; shift; continue;; --require-done) REQDONE=$2;;
    --src) SRC=$2;; --expect-kcd) EXPKCD=$2;; --expect-N) EXPN=$2;; --expect-troot) EXPTR=$2;; --verify) VERIFY=$2;; --v2-stream-sha) V2SHA=$2;; -h|--help) usage;; *) echo "unknown argument ${1%%\?*}"; usage;;
  esac; shift 2 || usage
done
[ -n "$ROOT" ] && { SCR=${SCR:-$ROOT/scratch}; CAT=${CAT:-$ROOT/catalog}; OUT=${OUT:-$ROOT/out}; }
[ -n "$SCR" ] && [ -n "$CAT" ] && [ -n "$OUT" ] || usage
case $TARGET in workstation) ;; *) refuse BAD_OPTION_VALUE "--target must be workstation";; esac
num(){ [[ $2 =~ ^(0|[1-9][0-9]{0,18})$ ]] && [ "$2" -ge "$3" ] && [ "$2" -le "$4" ] || refuse BAD_OPTION_VALUE "$1 must be a plain decimal number in $3..$4"; }   # FC-6
num --step-timeout "$STEPTO" 1 604800; num --poll-s "$POLL" 1 3600; num --threads "$THREADS" 1 4096; num --chunk-mb "$CHUNKMB" 0 1048576
for x in "$MINFREE" "$FLOOR" "$MINSCR" "$FLOORSCR" "$MINCAT" "$FLOORCAT"; do num "a free-space option (--min-free-*, --floor*)" "$x" 0 9000000000000000000; done
num --min-limit-s "$MINL" 1 86400; num --min-rate-bps "$MINR" 1 1099511627776
[ "$MAXLB" = auto ] || num --max-layer-bytes "$MAXLB" 1 9000000000000000000
case $ZLEVEL in [1-9]) ;; *) refuse BAD_OPTION_VALUE "--zlevel 1..9";; esac
case $VERIFY in compare|sha) ;; *) refuse BAD_OPTION_VALUE "--verify compare|sha";; esac
case $V2SHA in 0|1) ;; *) refuse BAD_OPTION_VALUE "--v2-stream-sha 0|1";; esac
case $GD in all|P) ;; *) refuse BAD_OPTION_VALUE "--gdomain all|P";; esac
case $DIGM in packer|separate) ;; *) refuse BAD_OPTION_VALUE "--digest packer|separate";; esac
case $REQDONE in ""|g|f|t) ;; *) refuse BAD_OPTION_VALUE "--require-done g|f|t";; esac
x='^([gft]|[gft]:(0|[1-9][0-9]?))?$'; [[ $STOPAFTER =~ $x ]] || refuse BAD_OPTION_VALUE "--stop-after g|f|t|STAGE:K (K plain decimal)"   # E27
[ "$STOPAFTER" = t:0 ] && STOPAFTER=t   # E10: t:0 is the end of the whole build: the final step and the seven final records follow
x='^(0|[1-9][0-9]{0,5})(\.[0-9]{1,3})?$'; [[ $CHECKMEM =~ $x ]] || refuse BAD_OPTION_VALUE "--check-mem-gb: a decimal number of GB (no leading zero; R39)"
[ -z "$EXPN" ] || num --expect-N "$EXPN" 0 9000000000000000000; [ -z "$EXPTR" ] || num --expect-troot "$EXPTR" 0 9000000000000000000   # R39
x='^[1-9][0-9]{0,2}(,[1-9][0-9]{0,2}){1,63}$'; [[ $PL =~ $x ]] || refuse BAD_OPTION_VALUE "--pl: 2 to 64 comma-separated plain decimals"
x='^([0-9]|[1-5][0-9]|6[0-4])(,([0-9]|[1-5][0-9]|6[0-4])){4}$'; [[ $B0 =~ $x ]] || refuse BAD_OPTION_VALUE "--b0: five plain decimals 0..64"
x=$(awk -F, '{p = 1; for (i = 1; i <= 5; i++) p *= $i + 1; print p}' <<<"$B0"); [ "$x" -le 1000000 ] || refuse BAD_OPTION_VALUE "--b0: $x box states; at most 1000000 (E27, R12)"
[ -z "$EXPKCDG" ] || { [ "$GD" = all ] && [ -s "$EXPKCDG" ] && [ -r "$EXPKCDG" ]; } || refuse BAD_OPTION_VALUE "--expect-kcd-gall needs --gdomain all and a nonempty file"
[ -z "$EXPKCD" ] || { [ -s "$EXPKCD" ] && [ -r "$EXPKCD" ]; } || refuse BAD_OPTION_VALUE "--expect-kcd $EXPKCD: missing, empty or unreadable (R32)"
HOOKS=$(env | grep -oE '^(FOLDED_TEST_[A-Z_]+|SOLVE_KC_FOLD_RD_CHUNK_TEST)=' | tr -d = | sort | tr '\n' ' ')   # finding 35: the engine's test knob too
if [ -n "$HOOKS" ] && [ "${FOLDED_TEST:-}" != 1 ]; then refuse TEST_HOOKS_WITHOUT_SWITCH "test hooks set without FOLDED_TEST=1: $HOOKS(refusing: a production run must not carry them)"; fi
N=$(awk -F, '{print NF}' <<<"$PL"); case $STOPAFTER in *:*) [ "${STOPAFTER#*:}" -le "$N" ] || refuse BAD_OPTION_VALUE "--stop-after $STOPAFTER: K is above n=$N (E27)";; esac
[ "$MEMMB" = auto ] && MEMMB=$(awk '/MemTotal/ {printf "%d", $2 * 0.6 / 1024}' /proc/meminfo)
num --mem-mb "$MEMMB" 1 1099511627776
# MEM16 audit C0: the builders' merge read buffers cannot shrink below P x nruns x 2 x maxrow; refuse a cap under that floor
MEMFLOOR=$(timeout -k 10 600 python3 -I - "$PL" "$B0" "$THREADS" "$MEMMB" "$MAXLB" "$GD" <<'PY'
import sys, math
pl, b0s, T, M, maxlb, gd = sys.argv[1].split(','), [int(x) for x in sys.argv[2].split(',')], int(sys.argv[3]), int(sys.argv[4]) * 1048576, sys.argv[5], sys.argv[6]
n = len(pl); rad = [1] * 6
for c in range(5): rad[c + 1] = rad[c] * (b0s[c] + 1)
def lev(k):
    p = [0, 0]
    for B in range(rad[5]):
        d = [(B // rad[c]) % (b0s[c] + 1) for c in range(5)]
        if sum(d) == k: p[(d[0] + d[2]) & 1] += 1
    return p
p = lev(n // 2 + (n % 2)); nb = p[0] + p[1]
if maxlb == 'auto':
    if n != 31: print('none'); sys.exit()
    L = {'f': 1119e9, 'g': 544e9 if gd == 'all' else 272e9, 't': 318e9}
else: L = {x: float(maxlb) for x in 'fgt'}
maxns = max(sum(lev(s)) for s in range(n + 1))   # foldooc maxrow = 8 + nb[k] x 24; foldgt maxrec = 16 + MAXNS x VB
row = {'f': 8 + nb * 24, 'g': 16 + maxns * 24, 't': 16 + maxns * 28}
# Fable finding 27: each builder thread has its own run buffer, so nruns ~ c x T x L / M; c measured at n=31 from the
# trial logs (f16 1.44, g16 all-states 2.27 at 64 threads and 1.90 at 16, t16 3.02; the largest of each is used)
cc = {'f': 1.44, 'g': 2.27, 't': 3.02}
worst = max((T * max(1, math.ceil(cc[x] * T * L[x] / M)) * 2 * row[x], x) for x in 'fgt')
x = worst[1]
print('%d %s %d' % (worst[0], x, math.ceil(T * math.sqrt(2 * row[x] * cc[x] * L[x]) / 1048576)))
PY
) || refuse BAD_OPTION_VALUE "builder memory floor computation failed (--pl, --b0, --threads, --mem-mb?)"
if [ "$MEMFLOOR" != none ]; then read -r FLB FLK FLMIN <<<"$MEMFLOOR"
  [ $FLOORONLY = 1 ] && [ "$FLB" -le $((MEMMB * 1048576)) ] && { echo "BUILDER_MEM_FLOOR=OK --mem-mb $MEMMB: largest merge buffers about $((FLB / 1048576)) MiB ($FLK builder, $THREADS threads; minimum cap about $FLMIN MiB)"; exit 0; }
  if [ "$FLB" -gt $((MEMMB * 1048576)) ]; then refuse BUILDER_MEM_BELOW_FLOOR "--mem-mb $MEMMB: the $FLK builder's merge read buffers need about $((FLB / 1048576)) MiB at the largest layer ($THREADS threads); give --mem-mb >= $FLMIN"; fi; fi   # F6, R30
[ $FLOORONLY = 1 ] && { echo "BUILDER_MEM_FLOOR=NONE (no layer size for n=$N; give --max-layer-bytes)"; exit 0; }
# finding 36: a later night (--require-done) or a gate never starts a destination: no stored UNIVERSE.txt (the file and its
# .md5 note, as dest_md5 judges it) means a wrong destination. Public cut: refused here, before --out (which may lie
# inside the catalog), the scratch or the catalog is created or written; the driver's own refusals follow the second look
if [ $GATEONLY = 1 ] || [ -n "$REQDONE" ]; then
  [ -f "$CAT/UNIVERSE.txt" ] && [ -f "$CAT/.md5/UNIVERSE.txt" ] || refuse DEST_REQUIRED_STAGE_MISSING "$([ $GATEONLY = 1 ] && echo "--gate-only on a destination without UNIVERSE.txt: a gate writes nothing but its logs and verdict (E30, GT-9)" || echo "--require-done $REQDONE: the destination has no UNIVERSE.txt (an empty or mistyped destination); nothing was written there")" 8; fi
mkdir -p "$OUT" || refuse BAD_OPTION_VALUE "cannot create --out"; OUT=$(cd "$OUT" && pwd -P)
# RS-6: one writer at a time. The lock comes before every other write; fd 9 is inherited, so every child holds it too
exec 9>>"$OUT/.build_folded.lock" && python3 -I -c 'import fcntl; fcntl.flock(9, fcntl.LOCK_EX | fcntl.LOCK_NB)' 2>/dev/null \
  || { echo "STOP_REASON=ANOTHER_RUN_ACTIVE"; [ $GO0 = 1 ] && echo "SAFE_TO_DEALLOCATE=NO stopped=ANOTHER_RUN_ACTIVE"; echo "BUILD_FOLDED=STOPPED reason=ANOTHER_RUN_ACTIVE"; exit 9; }
find "$OUT" -maxdepth 3 \( -name '*.tmp.*.part' -o -name 'runlogs_run_*.tar' -o -name '.h1' -o -name '.h2.[sm]' -o -name '.code' -o -name '.head.*' \) -delete 2>/dev/null   # E29, R40: leftovers of a killed run under --out
RUNID=$(date -u +%Y%m%dT%H%M%SZ)_$$; RUN=$OUT/run_$RUNID; mkdir -p "$RUN" "$OUT/bin"; LOG=$OUT/build_folded.log
XR=$RUN/transfer_records.tsv; printf 'utc\top\tname\tbytes\tseconds\tresult\n' > "$XR"   # LG-3
log(){ echo "$(date -u +%FT%TZ) $*" | tee -a "$LOG"; }
STOPPED=0; PENDING_STORED=()
stop(){ local r=$1 code; shift; case $r in DISK_START_REFUSED) code=3;; DISK_FLOOR*|DISK_NO_ROOM|DISK_WRITE_FAILED) code=5;; CHECK_FAIL|CHECK_MEM) code=6;; BUILD_FAIL) code=7;; SIGNAL) code=15;;
    DEST_UNIVERSE_MISMATCH|DEST_INCONSISTENT) code=11;; DEST_PROBE_FAILED|DEST_REQUIRED_STAGE_MISSING) code=8;; GATE_*) code=14;; EXPECT_MISMATCH) code=13;; BAD_OPTION_VALUE) code=2;; DEST_*) code=8;; RESUME_INPUT_CORRUPT) code=10;; SCRATCH_*) code=12;; *) code=1;; esac
  log "STOP_REASON=$r $*"; STOPPED=1
  # r3fix C1, C4 (amendment 4, TM-1, TM-7): a stop starts no transfer. Stopped during the store of the YES record (step 2):
  # the destination's record may say PENDING or YES; logged, and the local record says NO
  if [ "$VFINAL" = 1 ]; then VFINAL=0; log "VERDICT_STORE_UNSETTLED run=$RUNID (stopped while the YES record was being stored; the catalog's gate/run_$RUNID.result may say PENDING or YES: run the gate again alone before the catalog is used)"
    { echo "$VHDR" && echo "SAFE_TO_DEALLOCATE=NO stopped=$r"; } > "$VR" 2>/dev/null || log "the local verdict record could not be rewritten to the NO (r5fix K1; stdout governs)"; fi
  write_record 2>/dev/null
  # --digest packer stores a layer before its checks: a layer that stops before its done record leaves no stored file
  local pf; for pf in "${PENDING_STORED[@]}"; do rm -f "$pf"; done; [ ${#PENDING_STORED[@]} -gt 0 ] && log "removed the stored files of the unfinished layer: ${PENDING_STORED[*]}"   # R10
  { [ $IN_GATE = 1 ] || [ $GATEONLY = 1 ]; } && echo "SAFE_TO_DEALLOCATE=NO stopped=$r"; echo "BUILD_FOLDED=STOPPED reason=$r"; exit $code; }   # TM-1
# TM-7: TERM, INT or HUP ends the child the driver waits for (its time limit sends KILL 10 s later), then a named stop
exec 7>&1 8>&2; FD78=1   # the driver's own stdout and stderr, for the handler: a signal can land inside a redirected tool call
LLF="" LLP=""   # R11: set before the handler that reads them
on_signal(){ trap '' TERM INT HUP; exec 1>&7 2>&8; [ -n "$LLF" ] && exec {LLF}>&-; [ -n "$LLP" ] && kill -TERM "$LLP" 2>/dev/null; [ -n "$CHILD" ] && kill -TERM "$CHILD" 2>/dev/null; [ -n "$CHILD2" ] && kill -TERM "$CHILD2" 2>/dev/null; [ -n "$CHILD$CHILD2" ] && wait $CHILD $CHILD2; stop SIGNAL "a TERM, INT or HUP reached the driver; its children were ended"; }
# N1 / Fable F1 (A), TM-7: bash 5.2.21 runs a pending trap while it reads the next command substitution of the same command,
# and the plain text `on_signal` then fails to parse ("unexpected EOF while looking for matching ')'"): the signal is lost,
# or the command is dropped. The newline and ')' close that parse; in the normal state on_signal runs first and never
# returns (it ends in exit), so the ')' is never read
trap $'on_signal\n)' TERM INT HUP
# ---- v2 helpers. Every outside command that can wait runs under a time limit (TM-3) in the background and is waited on
# (SD-1, SD-2: one at a time, over only when it has ended), so that a TERM reaches the handler at once (TM-7). Its error
# text never goes to a file: only its last line, into the log ----
bg(){ "$@" & CHILD=$!; wait $CHILD; local rc=$?; CHILD=""; return $rc; }
# fuzz_79 / Codex E8, E9: the reader of a tool's error text is opened on a named fd (LLF) with its PID kept (LLP); the fd
# is closed in the tool's own process tree and in the driver before the driver waits for the reader (the driver never
# holds a write end while it waits), its reads are bounded, and the signal handler closes it and ends the reader first
tool(){ local t=$1 o=$2 rc; shift 2; exec {LLF}> >(lastlog "$t"); LLP=$!   # LIMIT OUT|- CMD...
  if [ "$o" = - ]; then bg timeout -k 10 "$t" "$@" >&$LLF 2>&1 {LLF}>&-; else bg timeout -k 10 "$t" "$@" 2>&$LLF > "$o" {LLF}>&-; fi; rc=$?
  exec {LLF}>&-; LLF=""; wait $LLP; LLP=""; return $rc; }
lastlog(){ local l="" x; while IFS= read -r -t $(($1 + 20)) x; do l=$x; done; [ -z "$l" ] || echo "$(date -u +%FT%TZ) tool said: $l" >> "$LOG"; }   # the log file only
nap(){ bg sleep "$1"; }
lim(){ local x=$((MINL + $1 / MINR)); echo $((x < STEPTO ? x : STEPTO)); }   # TM-5: L(size) = min(step_timeout_s, min_limit_s + size / min_rate_bps)
eqv(){ local re='^(0|[1-9][0-9]*)$'; case $1 in sha) re='^[0-9a-f]{64}$';; md5) re='^[0-9a-f]{32}$';; esac; [[ $2 =~ $re ]] && [[ $3 =~ $re ]] && [ "$2" = "$3" ]; }   # AC-4: KIND A B
now_ms(){ local u=${EPOCHREALTIME//[!0-9]/}; echo $((10#$u / 1000)); }
xrec(){ local ms=$(($(now_ms) - $4)); printf '%s\t%s\t%s\t%s\t%d.%03d\t%s\n' "$(date -u +%FT%TZ)" "$1" "$2" "${3:-0}" $((ms / 1000)) $((ms % 1000)) "$5" >> "$XR"; }   # LG-3: OP NAME BYTES T0_MS ok|fail
trylog(){ local k=transport h=${6:-none}; case $5 in 0|22) k=http;; 28) k=stall;; 124|137) k=timeout;; 23) k=disk;; esac; [ -n "${7:-}" ] && k=$7   # LG-2: OP NAME TRY OF RC HTTP [KIND]
  [[ $h =~ ^[1-9][0-9][0-9]$ ]] || h=none; log "TRY_FAILED op=$1 name=$2 try=$3/$4 kind=$k rc=$5 http=$h"; }
hash2(){   # FILE [NAME]: HS (sha256), HM (md5), HB (size), from the file on disk, the two hashes at once (one read pass each);
  # returns 1 with all three empty when a value could not be taken (FC-2: never passed, never compared equal; AC-4)
  local f=$1 t=$RUN/.h2 t0 a b rc=0; t0=$(now_ms); HS="" HM="" HB=$(stat -c %s "$f" 2>/dev/null) || HB=""
  timeout -k 10 "$(lim "${HB:-0}")" sha256sum "$f" > "$t.s" 2>/dev/null & CHILD=$!; timeout -k 10 "$(lim "${HB:-0}")" md5sum "$f" > "$t.m" 2>/dev/null & CHILD2=$!
  wait $CHILD || rc=1; wait $CHILD2 || rc=1; CHILD="" CHILD2=""; a=$(cut -c1-64 "$t.s" 2>/dev/null); b=$(cut -c1-32 "$t.m" 2>/dev/null); rm -f "$t.s" "$t.m"
  xrec hash "${2:-${f##*/}}" "${HB:-0}" "$t0" "$([ $rc = 0 ] && echo ok || echo fail)"
  [ $rc = 0 ] && [[ $a =~ ^[0-9a-f]{64}$ ]] && [[ $b =~ ^[0-9a-f]{32}$ ]] && eqv size "$HB" "$HB" || { HB=""; log "hash of ${f##*/} could not be computed (counts as failed)"; return 1; }
  HS=$a HM=$b; }
shaf(){ local t0 a; t0=$(now_ms); HS=""; HB=$(stat -c %s "$1" 2>/dev/null) || HB=0; tool "$(lim "$HB")" "$RUN/.h1" sha256sum "$1" || { rm -f "$RUN/.h1"; xrec hash "${1##*/}" "$HB" "$t0" fail; return 1; }; a=$(cut -c1-64 "$RUN/.h1" 2>/dev/null); rm -f "$RUN/.h1"
  xrec hash "${1##*/}" "$HB" "$t0" ok; [[ $a =~ ^[0-9a-f]{64}$ ]] && HS=$a; }   # FILE: sha256 alone (a raw layer)
[ -n "$HOOKS" ] && log "TEST HOOKS ACTIVE (FOLDED_TEST=1): $HOOKS"
log "BUILD_FOLDED start run=$RUNID target=$TARGET n=$N builder_mem_floor=${MEMFLOOR:-none} gdomain=$GD digest=$DIGM stop_after=${STOPAFTER:-none} threads=$THREADS mem_mb=$MEMMB check_mem_gb=$CHECKMEM zlevel=$ZLEVEL verify=$VERIFY v2_stream_sha=$V2SHA scratch=$SCR catalog=$CAT out=$OUT dest=<catalog> o1_reread=$O1_REREAD o2_finals=$O2_FINALS"
log "RETRY_COUNTS probe_tries=4 put_tries=3 get_tries=3 gate_get_tries=3"   # A1.3
log "TIME_LIMITS step_timeout_s=$STEPTO min_limit_s=$MINL min_rate_bps=$MINR kill_grace_s=10"
V_CU=$(timeout --version | head -1 | awk '{print $NF}'); V_PY=$(python3 --version 2>&1 | awk '{print $2}'); V_GCC=$(gcc -dumpfullversion 2>/dev/null || gcc -dumpversion)
for x in "$V_CU" "$V_PY" "$V_GCC"; do [[ $x =~ ^[^[:space:]]+$ ]] || stop BUILD_FAIL "a tool version could not be read (SD-5, FC-2)"; done
log "TOOL_VERSIONS bash=${BASH_VERSION} coreutils=$V_CU python3=$V_PY gcc=$V_GCC"

# ---------------- sources and binaries ----------------
if [ -n "$SRC" ]; then C_VER=$SRC/verify.c
else C_VER=$HERE/../../verify.c; fi
[ -f "$C_VER" ] || refuse BAD_OPTION_VALUE "missing source $C_VER"
hash2 "$C_VER" && SHA_VER=$HS && hash2 "$SELF" && SHA_DRV=$HS || stop BUILD_FAIL "a source or the driver could not be hashed (E18, LG-1)"
bg timeout -k 10 1800 gcc -O2 -o "$OUT/bin/verify" "$C_VER" -lz -lpthread -lm 2> "$RUN/gcc.log" || stop BUILD_FAIL "compiler failed (see $RUN/gcc.log)"
VQ=$(printf '%s' "$OUT/bin/verify" | sed "s/'/'\\\\''/g") || stop BUILD_FAIL "mode wrapper path could not be quoted"   # single-quoted for /bin/sh: $ ` " \ and spaces stay literal
for m in foldooc:--fold-build-f foldgt:--fold-build-gt foldcut:--fold-cut; do printf '#!/bin/sh\nexec '\''%s'\'' %s "$@"\n' "$VQ" "${m#*:}" > "$OUT/bin/${m%%:*}" && chmod +x "$OUT/bin/${m%%:*}" || stop BUILD_FAIL "mode wrapper ${m%%:*} could not be written"; done
if [ -z "$SFBIN" ]; then
  if [ ! -x "$OUT/bin/fold/solve_fold_r1" ]; then
    bg timeout -k 10 1800 bash "$HERE/make_solve_fold_r1.sh" "$OUT/bin/fold" > "$RUN/make_solve_fold.log" 2>&1 || stop BUILD_FAIL "solve_fold build failed (see $RUN/make_solve_fold.log)"
  fi
  SFBIN=$OUT/bin/fold/solve_fold_r1; hash2 "$OUT/bin/fold/solve_fold_r1.c" || stop BUILD_FAIL "solve_fold_r1.c could not be hashed (E18)"; SHA_SF=$HS
else hash2 "$SFBIN" || stop BUILD_FAIL "--solve-fold could not be hashed (E18)"; SHA_SF=$HS; fi
FOOC=$OUT/bin/foldooc FGT=$OUT/bin/foldgt FC=$OUT/bin/foldcut SF=$SFBIN
# finding 18: the stored-file hashes depend on the zlib build and the compiler; record both (the identity does not)
printf '#include <zlib.h>\n#include <stdio.h>\nint main(void){puts(zlibVersion());return 0;}\n' > "$RUN/zv.c"
bg timeout -k 10 1800 gcc -o "$OUT/bin/zv" "$RUN/zv.c" -lz 2>> "$RUN/gcc.log" || stop BUILD_FAIL "zlib version probe failed"
ZLIBV=$(timeout -k 10 60 "$OUT/bin/zv") && [ -n "$ZLIBV" ] || stop BUILD_FAIL "zlib version probe failed (F3)"; CCV=$(gcc -dumpfullversion 2>/dev/null || gcc -dumpversion)
export SOLVE_F1_OOC_GZIP_LEVEL=$ZLEVEL SOLVE_KC_FOLD_V2_STREAM_SHA=$V2SHA
[ -n "${FOLDED_TEST_RD_CHUNK:-}" ] && export SOLVE_KC_FOLD_RD_CHUNK_TEST=$FOLDED_TEST_RD_CHUNK   # test hook: the packer's read chunk (bytes)
U="--pl $PL --b0 $B0"
FCG="--gdomain $GD"; GALLB=(); [ "$GD" = all ] && GALLB=(--gall)   # foldcut reads g rows of this domain; foldgt --gall builds them
PKG(){ [ "$1" = g ] && echo "--gdomain $GD"; }                       # the packer's g domain (written into the magic)
log "sources verify.c=$SHA_VER solve_fold=$SHA_SF driver=$SHA_DRV zlib_level=$ZLEVEL"

# ---------------- destination (the catalog directory itself) ----------------
# dest_md5 NAME: sets DM = the stored object's md5 (hex), DL = its size, DMS = 200 (stored) or 404 (absent).
# Call it directly (not inside $(...)), so a stop ends the run.
dest_md5(){
  local name=$1; DM="" DL="" DMS=""
  # finding 34: a local object is stored only as the PAIR file + .md5 sidecar (the sidecar is
    # written after the file is in place, so a kill between the two leaves a file without its sidecar: not stored, redone)
    if [ -f "$CAT/$name" ] && [ -f "$CAT/.md5/$name" ]; then DMS=200; DM=$(cat "$CAT/.md5/$name"); DL=$(stat -c %s "$CAT/$name"); else DMS=404; fi
    [ -f "$CAT/$name" ] && [ ! -f "$CAT/.md5/$name" ] && log "note: $name is in the catalog without its .md5 sidecar (an interrupted store): treated as not stored"
    return 0; }
dest_put(){   # SRC NAME [MD5]: store; it counts as stored only when the catalog then holds it with the md5 the driver took
  # from SRC (given, or computed here) and a size equal to SRC's size (AC-6, every object kind); 3 tries
  local src=$1 name=$2 m=${3:-} try sz rc t0 tmp=$CAT/$2.tmp.$$.part
  [ -n "$m" ] || { hash2 "$src" "$name" || stop DEST_UPLOAD_MD5 "$name: its md5 could not be taken (nothing stored)"; m=$HM; }
  sz=$(stat -c %s "$src" 2>/dev/null)
  for try in 1 2 3; do [ $try = 1 ] || nap $((2 * try - 2)); t0=$(now_ms)   # F7
      mkdir -p "$(dirname "$CAT/$name")" "$(dirname "$CAT/.md5/$name")" || continue
      if [ "$src" != "$CAT/$name" ]; then rm -f "$tmp"; tool "$(lim "${sz:-0}")" /dev/null cp "$src" "$tmp" && mv "$tmp" "$CAT/$name" || { rc=$?; rm -f "$tmp"; trylog put "$name" $try 3 $rc none; continue; }; fi
      # the file under its stored name is read back: its size and md5, before its .md5 note is written (AC-6)
      hash2 "$CAT/$name" "$name" && eqv size "$HB" "$sz" && eqv md5 "$HM" "$m" && echo "$m" > "$CAT/.md5/$name.tmp.$$.part" && mv "$CAT/.md5/$name.tmp.$$.part" "$CAT/.md5/$name" \
        || { rm -f "$CAT/.md5/$name.tmp.$$.part"; trylog put "$name" $try 3 0 none mismatch; continue; }
    dest_md5 "$name"; eqv md5 "$DM" "$m" && eqv size "$DL" "$sz" && return 0
    trylog put "$name" $try 3 0 "$DMS" mismatch; log "upload try $try of $name: stored md5 '$DM' size '$DL' != local $m $sz"
  done
  stop DEST_UPLOAD_MD5 "$name: the stored md5 and length never matched the local file after 3 tries"; }
room(){   # NAME BYTES PATH: DK-2, before every copy out of the catalog: the volume written to has its floor + BYTES free (else DISK_NO_ROOM)
  local f fl=$FLOOR; f=$(free_of scratch); if [ $SEP = 1 ]; then case $3 in "$CAT"/*) f=$(free_of catalog); fl=$FLOORCAT;; *) fl=$FLOORSCR;; esac; fi
  case $3 in "$SCR"/*|"$CAT"/*) ;; *) f=$(df -B1 --output=avail "$(dirname "$3")" 2>/dev/null | tail -1 | tr -d ' ');; esac   # E25: --out's own volume (same floor)
  [ "$f" -ge "$fl" ] 2>/dev/null && [ $((f - fl)) -ge "$2" ] || stop DISK_NO_ROOM "before the download of $1: free ${f:-?} bytes < floor $fl + $2 bytes"; }
dest_get(){   # NAME DST SIZE|- SHA|- MD5: fetch to a temporary name beside DST (OW-1, DK-4); renamed to DST only when the file
  # on disk has SIZE, SHA and MD5 (AC-1; "-" = not known: a done record's sha256). 3 tries, each from an empty file (AC-8)
  local name=$1 dst=$2 b=$3 sh=$4 m=$5 try rc http t0 t=$2.tmp.$$.part
  for try in 1 2 3; do [ $try = 1 ] || nap $((2 * try - 2)); rm -f "$t" "$RUN/.code"; t0=$(now_ms); http=none   # F7
    room "$name" "${b/-/0}" "$dst"
    tool "$(lim "${b/-/0}")" /dev/null cp "$CAT/$name" "$t"; rc=$?
    xrec get "$name" "$(stat -c %s "$t" 2>/dev/null)" "$t0" "$([ $rc = 0 ] && echo ok || echo fail)"; [ $rc = 0 ] || { trylog get "$name" $try 3 $rc "$http"; continue; }
    if hash2 "$t" "$name"; then { [ "$b" = - ] || eqv size "$HB" "$b"; } && { [ "$sh" = - ] || eqv sha "$HS" "$sh"; } && eqv md5 "$HM" "$m" && mv "$t" "$dst" && return 0; rc=mismatch; else rc=tool; fi
    trylog get "$name" $try 3 0 "$http" $rc; log "fetch try $try of $name: size/sha256/md5 ${HB:-?}/${HS:0:16}/${HM:-?} != expected $b/${sh:0:16}/$m"
  done
  rm -f "$t"; return 1; }

# ---------------- volumes, disk guards, steps, hooks ----------------
mkdir -p "$SCR" "$CAT" || stop SCRATCH_UNUSABLE "cannot create $SCR or $CAT"; SCR=$(cd "$SCR" && pwd -P); CAT=$(cd "$CAT" && pwd -P)   # R2: physical paths
[ "$SCR" != "$CAT" ] && [ "$SCR" != "$OUT" ] && [ "$CAT" != "$OUT" ] || stop SCRATCH_OVERLAP "scratch, catalog and out must be three different directories (E4)"
for a in "$SCR" "$CAT"; do for b in "$SCR" "$CAT" "$OUT"; do [ "$a" = "$b" ] && continue; case "$b/" in "$a/"*) stop SCRATCH_OVERLAP "$b is inside $a (scratch, catalog and out must be disjoint)";; esac; done; done
SEP=0; [ "$(stat -c %d "$SCR")" != "$(stat -c %d "$CAT")" ] && SEP=1
free_of(){ # scratch|catalog
  local ff dir; if [ "$1" = scratch ]; then ff=${FOLDED_TEST_FREE_FILE:-}; dir=$SCR; else ff=${FOLDED_TEST_FREE_FILE_CATALOG:-}; dir=$CAT; fi
  if [ -n "$ff" ] && [ -f "$ff" ]; then cat "$ff"; else df -B1 --output=avail "$dir" | tail -1 | tr -d ' '; fi; }
PEAK_SCR=0; LAYER_PEAK_SCR=0; PEAK_CAT=0
sample_scratch(){ local u; u=$(du -sb "$SCR" 2>/dev/null | cut -f1); u=${u:-0}; [ "$u" -gt "$PEAK_SCR" ] && PEAK_SCR=$u; [ "$u" -gt "$LAYER_PEAK_SCR" ] && LAYER_PEAK_SCR=$u; return 0; }
floor_hit(){ # prints the STOP_REASON and detail of a floor breach, nothing if none
  local f; f=$(free_of scratch)
  [[ $f =~ ^[0-9]+$ ]] || { echo "DISK_FLOOR free space of the scratch volume could not be read (E14)"; return 0; }
  if [ $SEP = 0 ]; then [ "$f" -lt "$FLOOR" ] && echo "DISK_FLOOR scratch+catalog free $f bytes < floor $FLOOR bytes"
  else [ "$f" -lt "$FLOORSCR" ] && { echo "DISK_FLOOR_SCRATCH scratch free $f bytes < floor $FLOORSCR bytes"; return 0; }
       f=$(free_of catalog); [[ $f =~ ^[0-9]+$ ]] || { echo "DISK_FLOOR_CATALOG free space of the catalog volume could not be read (R29)"; return 0; }; [ "$f" -lt "$FLOORCAT" ] && echo "DISK_FLOOR_CATALOG catalog free $f bytes < floor $FLOORCAT bytes"; fi; return 0; }
guard(){ local h; sample_scratch; h=$(floor_hit); [ -n "$h" ] && stop ${h%% *} "at $1: ${h#* }"; return 0; }
hook(){ local tag="$1:$2:$3"
  if [ -n "${FOLDED_TEST_FREE_AT:-}" ] && [ "${FOLDED_TEST_FREE_AT%:*}" = "$tag" ]; then echo "${FOLDED_TEST_FREE_AT##*:}" > "$FOLDED_TEST_FREE_FILE"; log "TEST HOOK: scratch free space set to ${FOLDED_TEST_FREE_AT##*:} at $tag"; fi
  if [ -n "${FOLDED_TEST_FREE_CAT_AT:-}" ] && [ "${FOLDED_TEST_FREE_CAT_AT%:*}" = "$tag" ]; then echo "${FOLDED_TEST_FREE_CAT_AT##*:}" > "$FOLDED_TEST_FREE_FILE_CATALOG"; log "TEST HOOK: catalog free space set to ${FOLDED_TEST_FREE_CAT_AT##*:} at $tag"; fi
  if [ "${FOLDED_TEST_DIE_AT:-}" = "$tag" ]; then log "TEST HOOK: simulated loss of the machine at $tag"; echo "BUILD_FOLDED=EVICTED_TEST"; exit 99; fi; return 0; }
STEP_RSS=0; LAYER_RSS=0
run_step(){   # TAG LOGFILE CMD...: runs under timeout + /usr/bin/time; watchdog on both volumes; returns the command's status
  local tag=$1 lf=$2; shift 2; local tf="$RUN/.time" i h=""
  local pre=(); [ -n "${FOLDED_TEST_SLOW_STEP:-}" ] && [[ "$tag" == "$FOLDED_TEST_SLOW_STEP"* ]] && pre=(bash -c 'sleep 6; exec "$@"' _)   # test hook
  rm -f "$tf"; timeout -k 10 "$STEPTO" /usr/bin/time -f '%M
elapsed_s=%e user_s=%U sys_s=%S' -o "$tf" "${pre[@]}" "$@" > "$lf" 2>&1 &
  local pid=$!; CHILD=$pid
  while kill -0 "$pid" 2>/dev/null; do
    for ((i = 0; i < 5 * POLL; i++)); do kill -0 "$pid" 2>/dev/null || break; sleep 0.2; done
    kill -0 "$pid" 2>/dev/null || break
    sample_scratch; h=$(floor_hit)
    if [ -n "$h" ]; then kill -TERM "$pid" 2>/dev/null; break; fi
  done
  wait "$pid"; local rc=$?; CHILD=""
  STEP_RSS=$(grep -E '^[0-9]+$' "$tf" 2>/dev/null | tail -1); STEP_RSS=${STEP_RSS:-0}; [ "$STEP_RSS" -gt "$LAYER_RSS" ] && LAYER_RSS=$STEP_RSS
  printf '%s\t%s\t%s\t%s\t%s\n' "$(date -u +%FT%TZ)" "$tag" "$rc" "$STEP_RSS" "$(grep -E '^[0-9]+$' -v "$tf" 2>/dev/null | tr '\n' ' ')" >> "$RUN/time_records.tsv"   # /usr/bin/time, every step
  sample_scratch
  [ -n "$h" ] && stop ${h%% *} "during $tag: ${h#* } (step stopped: timeout pid $pid)"
  return $rc; }

# ---------------- the order and the done records ----------------
order(){ local k; for ((k = N; k >= 0; k--)); do echo "g $k"; done; for ((k = 0; k <= N; k++)); do echo "f $k"; done; for ((k = N; k >= 0; k--)); do echo "t $k"; done; }
nm(){ printf '%s%02d' "$1" "$2"; }
kdir(){ echo "$1"; }                                  # catalog subdirectory of a stage (f, g, t)
pfx(){ case $1 in f) echo f1c5;; g) echo g;; t) echo t;; esac; }
DONED=$RUN/done; mkdir -p "$DONED"
rec(){ sed -n "s/^$2=//p" "$DONED/$1.done" | head -1; }   # NAME FIELD
rec_of(){ sed -n "s/^$2=//p" "$1" | head -1; }            # FILE FIELD
files_of(){ local p kk; p=$(pfx $1); kk=$(printf %02d $2); echo "$1/${p}_layer_$kk.bin $1/${p}_erows_$kk.bin$([ $1 = t ] && echo " t/t_marks_$kk.bin")"; }   # S K: the driver's own names
recf(){ awk -F'[ ]' -v n="$2" '$1 == "file" && $2 == n {print $3, $4, $5; exit}' "$1"; }   # FILE NAME: size sha256 md5 of a name the driver built; F5: single spaces only, as check_rec reads the line
check_rec(){   # FILE S K, AC-5: the whole record before any use: first line, last line, one stage and one k line, the universe,
  # and one file line per stored file, in order, named exactly as the driver builds the names, each with valid values
  local f=$1 w rel b sh m x l names=""
  [ "$(head -1 "$f")" = "FOLDED_DONE v2" ] && [ "$(tail -1 "$f")" = END ] && [ "$(grep -c '^stage=' "$f")" = 1 ] && [ "$(rec_of "$f" stage)" = "$2" ] \
    && [ "$(grep -c '^k=' "$f")" = 1 ] && [ "$(rec_of "$f" k)" = "$3" ] && [ "$(rec_of "$f" universe)" = "$UNIV" ] \
    && [ "$(grep -c '^rows=' "$f")" = 1 ] && [ "$(grep -c '^bytes=' "$f")" = 1 ] && [ "$(grep -c '^sha256=' "$f")" = 1 ] \
    && eqv size "$(rec_of "$f" rows)" "$(rec_of "$f" rows)" && eqv size "$(rec_of "$f" bytes)" "$(rec_of "$f" bytes)" && eqv sha "$(rec_of "$f" sha256)" "$(rec_of "$f" sha256)" || return 1   # r5fix K1
  # F5: a line that starts with "file" but not "file ", or with white space, is malformed (recf would read it otherwise); a
  # file line must be exactly "file REL SIZE SHA256 MD5" with single spaces
  while IFS= read -r l; do case $l in "file "*) ;; file*|[[:space:]]*) return 1;; *) continue;; esac
    while IFS=' ' read -r w rel b sh m x; do [ "$w" = file ] || continue; [ -z "$x" ] && [ "$l" = "file $rel $b $sh $m" ] && eqv size "$b" "$b" && eqv sha "$sh" "$sh" && eqv md5 "$m" "$m" || return 1; names="$names $rel"; done <<<"$l"; done < "$f"
  [ "${names# }" = "$(files_of $2 $3)" ]; }
declare -gA ISDONE   # global: main is a function (N1)

# ---------------- start: scratch, catalog, free space, universe, done prefix ----------------
ls -A "$SCR" "$CAT" > /dev/null || stop SCRATCH_UNUSABLE "cannot list $SCR or $CAT (E14)"
x=$(ls -A "$SCR") || stop SCRATCH_UNUSABLE "cannot list $SCR for the ownership test (R1, E14: a failed listing is not an empty one)"
if [ -n "$x" ] && [ ! -f "$SCR/.build_folded_scratch" ]; then stop SCRATCH_NOT_OURS "$SCR is not empty and has no .build_folded_scratch marker; refusing to empty it"; fi
x=$(ls -A "$CAT") || stop SCRATCH_UNUSABLE "cannot list $CAT for the ownership test (R1, E14)"
if [ -n "$x" ] && [ ! -f "$CAT/.build_folded_catalog" ]; then stop SCRATCH_NOT_OURS "catalog $CAT is not empty and has no .build_folded_catalog marker"; fi
find "$SCR" -mindepth 1 -delete || stop SCRATCH_UNUSABLE "cannot empty $SCR"
echo "build_folded scratch; emptied on every start" > "$SCR/.build_folded_scratch"
mkdir -p "$SCR/gs" "$SCR/fs" "$SCR/ts" || stop SCRATCH_UNUSABLE "cannot create the scratch layout"
proj_line(){ if [ "$N" = 31 ]; then echo "projected at n=31 (not measured for this format): scratch working peak about 3.0-3.3 TB (2.7-3.0 TiB; f pass 3.0 TB measured + one raw g_k up to 0.27 TB); kept catalog about 3.0-3.7 TB (2.7-3.4 TiB)"; else echo "no size projection for n=$N (projections exist for n=31 only)"; fi; }
if [ $SEP = 0 ]; then
  F0=$(free_of scratch); log "volumes: scratch and catalog share one filesystem; free $F0 bytes (start minimum $MINFREE, floor $FLOOR); $(proj_line); combined peak projected 5.5-6.5 TB at n=31"
  [[ $F0 =~ ^[0-9]+$ ]] || stop DISK_START_REFUSED "free space of the scratch+catalog volume could not be read (R29)"
  [ "$F0" -lt "$MINFREE" ] && stop DISK_START_REFUSED "scratch+catalog free $F0 bytes < required $MINFREE bytes"
else
  F0=$(free_of scratch); F1=$(free_of catalog)
  log "volumes: separate filesystems; scratch free $F0 bytes (start minimum $MINSCR, floor $FLOORSCR); catalog free $F1 bytes (start minimum $MINCAT, floor $FLOORCAT); $(proj_line)"
  [[ $F0 =~ ^[0-9]+$ ]] && [[ $F1 =~ ^[0-9]+$ ]] || stop DISK_START_REFUSED "free space of the scratch or the catalog volume could not be read (R29)"
  [ "$F0" -lt "$MINSCR" ] && stop DISK_START_REFUSED "scratch volume free $F0 bytes < required $MINSCR bytes"
  [ "$F1" -lt "$MINCAT" ] && stop DISK_START_REFUSED "catalog volume free $F1 bytes < required $MINCAT bytes"
fi
echo "build_folded catalog (the folded f/g/t catalog; FOLDED_MANIFEST.tsv lists its files)" > "$CAT/.build_folded_catalog"
find "$CAT" -name '*.tmp' -delete 2>/dev/null; find "$CAT" -name '*.part' -delete 2>/dev/null
bg timeout -k 10 600 "$SF" --kc-fold-init "$CAT" $U > "$RUN/init.log" 2>&1 || stop BUILD_FAIL "catalog init: $(tail -1 "$RUN/init.log")"
UNIV="pl=$PL b0=$B0 gdomain=$GD format=FOLDV2 blk=65536 zlevel=$ZLEVEL zlib=$ZLIBV gcc=$CCV v2sha=$V2SHA verify_c=$SHA_VER solve_fold=$SHA_SF"
dest_md5 UNIVERSE.txt; um=$DM
# finding 36: a later night (--require-done) never starts a destination: a 404 here means a wrong destination; nothing is written
[ "$DMS" = 404 ] && [ $GATEONLY = 1 ] && stop DEST_REQUIRED_STAGE_MISSING "--gate-only on a destination without UNIVERSE.txt: a gate writes nothing but its logs and verdict (E30, GT-9)"
[ "$DMS" = 404 ] && [ -n "$REQDONE" ] && stop DEST_REQUIRED_STAGE_MISSING "--require-done $REQDONE: the destination has no UNIVERSE.txt (an empty or mistyped destination); nothing was written there"
if [ "$DMS" = 200 ]; then   # finding 24: an existing UNIVERSE.txt is never overwritten (only a definite 404 starts a destination)
  dest_get UNIVERSE.txt "$RUN/UNIVERSE.txt" "$DL" - "$um" || stop DEST_DOWNLOAD "UNIVERSE.txt"
  [ "$(head -1 "$RUN/UNIVERSE.txt")" = "$UNIV" ] || stop DEST_UNIVERSE_MISMATCH "the destination was built with: $(head -1 "$RUN/UNIVERSE.txt") ; this run: $UNIV"
else { echo "$UNIV" && echo "first_run=$RUNID target=$TARGET"; } > "$RUN/UNIVERSE.txt" || stop DISK_WRITE_FAILED "UNIVERSE.txt could not be written (r5fix K1)"; dest_put "$RUN/UNIVERSE.txt" UNIVERSE.txt; fi
NEXT="" ; GAP=0; NDONE=0; NSCAN=0
while read -r s k <&3; do NSCAN=$((NSCAN + 1)); name=$(nm $s $k); dest_md5 "done/$name.done"; m=$DM
  if [ "$DMS" = 404 ]; then [ -z "$NEXT" ] && NEXT="$s $k"; GAP=1; continue; fi
  [ $GAP = 1 ] && stop DEST_INCONSISTENT "done/$name.done exists after the first missing layer ($NEXT); the done records must be an unbroken prefix of the order"
  dest_get "done/$name.done" "$DONED/$name.done" "$DL" - "$m" || stop RESUME_INPUT_CORRUPT "done/$name.done: the fetched record never had its stored size and md5 $m"
  # AC-5: checked whole before any use; --gate-only does not stop here: its gate checks the record again and names it (GT-7)
  check_rec "$DONED/$name.done" $s $k || [ $GATEONLY = 1 ] || stop RESUME_INPUT_CORRUPT "done/$name.done is malformed or from another universe (AC-5)"
  ISDONE[$name]=1; NDONE=$((NDONE + 1))
done 3< <(order)
[ $NSCAN = $((3 * N + 3)) ] || stop BUILD_FAIL "the start scan read $NSCAN of the $((3 * N + 3)) layers of the order (R3): nothing is built or removed"
[ -n "$NEXT" ] && log "destination holds $NDONE done layers; next: $NEXT" || log "destination holds all $NDONE layers"
if [ -n "$REQDONE" ]; then   # finding 24: a later night must find the earlier stage complete at the destination, or not start
  rl=$(case $REQDONE in g) echo g00;; f) nm f $N;; t) echo t00;; esac)
  [ -n "${ISDONE[$rl]:-}" ] || stop DEST_REQUIRED_STAGE_MISSING "--require-done $REQDONE: done/$rl.done is not at the destination (it holds $NDONE done layers)"
  log "--require-done $REQDONE: stage $REQDONE complete at the destination (done/$rl.done)"; fi

# ---------------- inputs: stored files in the catalog (verified) ----------------
FETCH_S=0
need_store(){   # NAME: every stored file of the layer is in the catalog with the done record's size, md5 and sha256 (AC-2);
  # paths and request names are the driver's own (AC-5): the record gives the three values only
  local name=$1 t0=$SECONDS rel b sh m got=0
  guard "fetch $name"
  for rel in $(files_of ${name:0:1} $((10#${name:1}))); do read -r b sh m <<<"$(recf "$DONED/$name.done" "$rel")"
    local f=$CAT/$rel
    if [ -f "$f" ] && [ "$(stat -c %s "$f")" = "$b" ] && hash2 "$f" "$rel" && eqv sha "$HS" "$sh" && eqv md5 "$HM" "$m"; then continue; fi
    stop RESUME_INPUT_CORRUPT "$rel: the catalog copy differs from the done record (size/md5/sha256) and there is no other copy"
  done
  FETCH_S=$((FETCH_S + SECONDS - t0)); [ $got -gt 0 ] && log "fetched $name from the destination ($got files, verified)"; return 0; }
need_raw(){   # NAME sha|deferred: the layer's raw rows in $SCR/<s>s/NAME (seg_0000.bin + DONE), rebuilt from the catalog in parallel
  local name=$1 mode=$2 s=${1:0:1} k=$((10#${1:1})); local L=$SCR/${s}s/$name
  [ -f "$L/DONE" ] && [ -f "$L/.verified" ] && return 0
  need_store "$name"; rm -rf "$L"; mkdir -p "$L"; local t0=$SECONDS
  run_step "materialize $name" "$RUN/mat_$name.log" env OMP_NUM_THREADS="$THREADS" "$SF" --kc-fold-unpack $s $k "$CAT/$(kdir $s)" --out "$L/seg_0000.bin" --no-sha || stop RESUME_INPUT_CORRUPT "$name: rebuilding the rows failed ($(grep -v '^\[f1' "$RUN/mat_$name.log" | tail -2 | tr '\n' ' '))"
  local ul; ul=$(grep '^FOLD_UNPACK kind=' "$RUN/mat_$name.log")
  if [ -n "${FOLDED_TEST_FLIP_INPUT:-}" ] && [ "${FOLDED_TEST_FLIP_INPUT%:*}" = "$name" ]; then   # test hook: a bad rebuild
    python3 -c "import sys; p, o = sys.argv[1], int(sys.argv[2]); b = bytearray(open(p, 'rb').read()); b[o] ^= 1; open(p, 'wb').write(b)" "$L/seg_0000.bin" "${FOLDED_TEST_FLIP_INPUT##*:}"
    log "TEST HOOK: flipped bit 0 of byte ${FOLDED_TEST_FLIP_INPUT##*:} of the rebuilt $name"; fi
  eqv size "$(stat -c %s "$L/seg_0000.bin")" "$(rec $name bytes)" && eqv size "$(field "$ul" bytes)" "$(rec $name bytes)" && eqv size "$(field "$ul" rows)" "$(rec $name rows)" || stop RESUME_INPUT_CORRUPT "$name: rebuilt size or row count differs from the done record"
  [ "$(field "$ul" stream_sha256)" = deferred ] || stop RESUME_INPUT_CORRUPT "$name: unexpected rebuild output"
  if [ "$mode" = sha ]; then   # the written file itself (coreutils sha256sum: faster than the in-process hash, and covers the write)
    shaf "$L/seg_0000.bin" && eqv sha "$HS" "$(rec $name sha256)" || stop RESUME_INPUT_CORRUPT "$name: rebuilt sha256 differs from the done record"
    echo "k=$k nseg=1 rows=$(rec $name rows) bytes=$(rec $name bytes)" > "$L/DONE"; touch "$L/.verified"; FETCH_S=$((FETCH_S + SECONDS - t0))
    log "rebuilt $name raw rows from the catalog (parallel; sha256 verified)"
  else
    echo "k=$k nseg=1 rows=$(rec $name rows) bytes=$(rec $name bytes)" > "$L/DONE"; touch "$L/.verified"; FETCH_S=$((FETCH_S + SECONDS - t0))
    log "rebuilt $name raw rows from the catalog (parallel; size and rows verified; sha256 deferred to this layer's consumer check, in-stream against the record)"
  fi; }

# ---------------- record ----------------
write_record(){   # COST_TIME_RECORD.tsv from the done records (every attempt's numbers are in them) + this run's state
  # R7: every write of the group is checked, not only the last (a short write in the middle is a failed record)
  local f=$OUT/COST_TIME_RECORD.tsv s k name wf=0
  { echo "# COST_TIME_RECORD folded f/g/t build (private). written $(date -u +%FT%TZ) by run $RUNID ; target=$TARGET host_nproc=$(nproc) host_mem_bytes=$(awk '/MemTotal/ {print $2 * 1024}' /proc/meminfo) threads=$THREADS mem_mb=$MEMMB zlevel=$ZLEVEL volumes=$([ $SEP = 1 ] && echo separate || echo shared)" || wf=1
    echo "# universe: $UNIV" || wf=1
    echo "# this run: done layers at start $NDONE ; stopped=$STOPPED ; peak scratch this run $PEAK_SCR bytes ; catalog bytes now $(du -sb "$CAT" 2>/dev/null | cut -f1)" || wf=1
    printf 'stage\tlayers_done\twall_s\tbuild_s\tdigest_s\tcheck_s\tcompress_s\tupload_s\tfetch_s\tpeak_rss_kb\tpeak_scratch_bytes\truns\n' || wf=1
    for s in g f t; do
      ls "$DONED"/$s??.done > /dev/null 2>&1 || { printf '%s\t0\t0\t0\t0\t0\t0\t0\t0\t0\t0\t-\n' $s || wf=1; continue; }
      awk -F= -v s=$s 'FNR == 1 {L++} /^time_/ {split($1, a, "_"); t[a[2]] += $2} /^peak_rss_kb=/ {if ($2 > r) r = $2} /^peak_scratch_bytes=/ {if ($2 > p) p = $2} /^run_id=/ {R[$2] = 1}
        END {n = 0; for (x in R) n++; printf "%s\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\n", s, L, t["wall"], t["build"], t["digest"], t["check"], t["compress"], t["upload"], t["fetch"], r, p, n}' "$DONED"/$s??.done || wf=1
    done
    printf '\n# per layer\nlayer\trun_id\twall_s\tbuild_s\tdigest_s\tcheck_s\tcompress_s\tupload_s\tfetch_s\tpeak_rss_kb\tpeak_scratch_bytes\n' || wf=1
    while read -r s k; do name=$(nm $s $k); [ -f "$DONED/$name.done" ] || continue
      printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' $name "$(rec $name run_id)" "$(rec $name time_wall)" "$(rec $name time_build)" "$(rec $name time_digest)" "$(rec $name time_check)" \
        "$(rec $name time_compress)" "$(rec $name time_upload)" "$(rec $name time_fetch)" "$(rec $name peak_rss_kb)" "$(rec $name peak_scratch_bytes)" || wf=1; done < <(order)
  } > "$f" && [ $wf = 0 ] || return 1; }

# ---------------- one layer ----------------
field(){ grep -oE " $2=[^ ]*" <<<" $1" | head -1 | cut -d= -f2; }
# a check step's output goes to OUT, and its exit status adds a CHECK_STEP token (a crashed check has no PASS line)
ckstep(){ local tag=$1 out=$2 ck=$3; shift 3; run_step "$tag" "$out" "$@"; local rc=$?; NCK=$((NCK + 1)); cat "$out" >> "$ck" || stop DISK_WRITE_FAILED "$tag: the check record $ck could not be written (E5)"
  if [ $rc = 0 ]; then echo "CHECK_STEP_RC=PASS" >> "$ck"; else echo "CHECK_STEP_RC=FAIL" >> "$ck"; fi || stop DISK_WRITE_FAILED "$tag: the check record $ck could not be written (R4)"; return 0; }
check_or_stop(){ local f=$1 what=$2
  [ "$(grep -c '^CHECK_STEP_RC=PASS$' "$f")" = "$NCK" ] || stop CHECK_FAIL "$what: $NCK check steps ran and not every one left its PASS token (R4)"
  grep -q '^CHECK_MEM=REFUSED' "$f" && stop CHECK_MEM "$what: $(grep CHECK_MEM "$f")"
  { grep -q '=FAIL$' "$f" || ! grep -q '^CHECK_.*=PASS$' "$f"; } && stop CHECK_FAIL "$what: $(grep -E '=FAIL$|FATAL|MISMATCH|^I[0-9] layer|^CHECK_FS' "$f" | head -4 | tr '\n' ' ')"
  return 0; }
do_layer(){
  local s=$1 k=$2 name kk L t0=$SECONDS tb td tc tz tu; name=$(nm $s $k); kk=$(printf %02d $k); L=$SCR/${s}s/$name
  LAYER_RSS=0; LAYER_PEAK_SCR=0; FETCH_S=0
  log "layer $name: start"
  # inputs (rebuilt from the catalog only when this run did not make them)
  case $s in
    # mode: sha = verified at once (read by a builder only); deferred = hashed in-stream by this layer's check against
    # the record (g_(k+1): rec --child-sha; g_k for f: cut --g-sha; t_(k+1): rec --child-sha; f_k: cut --f-sha; g_k for t: rec --gkeys-sha)
    g) [ $k -lt $N ] && need_raw $(nm g $((k + 1))) deferred ;;
    f) [ $k -gt 0 ] && need_raw $(nm f $((k - 1))) sha; need_raw $(nm g $k) deferred ;;
    t) [ $k -lt $N ] && need_raw $(nm t $((k + 1))) deferred; need_raw $(nm f $k) deferred; need_raw $(nm g $k) deferred ;;
  esac
  guard "$name build"
  # 1. build one layer
  local bo=$RUN/b_$name; rm -rf "$L" "$bo"; tb=$SECONDS
  local res=(--resume); { [ $s = f ] && [ $k = 0 ]; } || { [ $s != f ] && [ $k = $N ]; } && res=()
  local cm=(); [ "$CHUNKMB" != 0 ] && cm=(--chunk-mb "$CHUNKMB")
  local RGB; RGB=$(awk -v f="$([ $SEP = 1 ] && echo $FLOORSCR || echo $FLOOR)" 'BEGIN {printf "%.3f", f / 1e9}')
  case $s in
    g) run_step "build $name" "$RUN/build_$name.log" "$FGT" --kind g "${GALLB[@]}" $U --scratch "$SCR/gs" --out "$bo" --to $k --keep "${res[@]}" --threads "$THREADS" --mem-mb "$MEMMB" "${cm[@]}" --reserve-gb "$RGB" ;;
    f) run_step "build $name" "$RUN/build_$name.log" "$FOOC" $U --scratch "$SCR/fs" --out "$bo" --to $k --keep "${res[@]}" --threads "$THREADS" --mem-mb "$MEMMB" "${cm[@]}" --reserve-gb "$RGB" ;;
    t) run_step "build $name" "$RUN/build_$name.log" "$FGT" --kind t $U --scratch "$SCR/ts" --f-scratch "$SCR/fs" --out "$bo" --to $k --keep "${res[@]}" --threads "$THREADS" --mem-mb "$MEMMB" "${cm[@]}" --reserve-gb "$RGB" ;;
  esac
  local brc=$?; local blog=$RUN/build_$name.log
  if grep -q "STOP before layer $k" "$blog"; then stop "$([ $SEP = 1 ] && echo DISK_FLOOR_SCRATCH || echo DISK_FLOOR)" "$name: the builder's own disk guard: $(grep 'STOP before' "$blog" | head -1)"; fi
  [ $brc = 0 ] && [ -f "$L/DONE" ] || stop BUILD_FAIL "$name: builder rc=$brc ($(tail -2 "$blog" | tr '\n' ' '))"
  local lline; if [ $s = f ]; then lline=$(grep -E "FOLDOOC layer k=$k:" "$blog" | tail -1); else lline=$(grep -E "FOLDGT $s layer k=$k:" "$blog" | tail -1); fi
  [ -n "$lline" ] || stop BUILD_FAIL "$name: no layer line in the builder log"
  # the layer's KCD1 (identity file): for an all-states g the --gall digest file (every slot); the reachable-domain file
  # of the same run is kept beside it (kcdP lines, kcd1_reach) so both n=31 references can gate the layer
  local kcd="$bo/digests_${s}_ooc.txt" kcdr=""; { [ $s = g ] && [ "$GD" = all ]; } && { kcdr=$kcd; kcd="$bo/digests_gall_ooc.txt"; }
  grep -E "^[BL] $s $k " "$kcd" > "$RUN/kcd_$name.txt"; : > "$RUN/kcdP_$name.txt"; [ -n "$kcdr" ] && grep -E "^[BL] $s $k " "$kcdr" > "$RUN/kcdP_$name.txt"
  local kcdl kcdlr=-; kcdl=$(grep -E "^L $s $k " "$RUN/kcd_$name.txt" | awk '{print $NF}'); [ -n "$kcdl" ] || stop BUILD_FAIL "$name: no KCD1 layer line"
  [ -n "$kcdr" ] && { kcdlr=$(grep -E "^L $s $k " "$RUN/kcdP_$name.txt" | awk '{print $NF}'); [ -n "$kcdlr" ] || stop BUILD_FAIL "$name: no reachable KCD1 layer line"; }
  expkcd(){ local ref=$1 got=$2 what=$3 xl gl; xl=$(grep -E "^L $s $k " "$ref"); [ $? -le 1 ] || stop EXPECT_MISMATCH "$name: the reference $ref could not be read (R32)"; xl=${xl%%$'\n'*}; gl=$(grep -E "^L $s $k " "$got" | head -1)
    if [ -n "$xl" ]; then [ "$xl" = "$gl" ] || stop EXPECT_MISMATCH "$name: ${what:+$what }KCD1 layer line differs from the reference ($ref): built '${gl:0:90}...' reference '${xl:0:90}...'"
      log "layer $name: ${what:+$what }KCD1 layer line == reference (EXPECT_KCD${what:+_$what}_$name=PASS)"; fi; }
  if [ -n "$EXPKCD" ]; then   # finding 4: an external reference for this layer must be reproduced byte for byte
    if [ -n "$kcdr" ]; then expkcd "$EXPKCD" "$RUN/kcdP_$name.txt" REACH; else expkcd "$EXPKCD" "$RUN/kcd_$name.txt" ""; fi; fi
  [ -n "$EXPKCDG" ] && [ -n "$kcdr" ] && expkcd "$EXPKCDG" "$RUN/kcd_$name.txt" GALL
  if [ -n "${FOLDED_TEST_FLIP_AT:-}" ] && [ "${FOLDED_TEST_FLIP_AT%:*}" = "$s:$k" ]; then   # test hook: corrupt the fresh layer
    local fo=${FOLDED_TEST_FLIP_AT##*:}; python3 -c "import sys; p, o = sys.argv[1], int(sys.argv[2]); b = bytearray(open(p, 'rb').read()); b[o] ^= 1; open(p, 'wb').write(b)" "$L/seg_0000.bin" "$fo"
    log "TEST HOOK: flipped bit 0 of byte $fo of $name/seg_0000.bin"; fi
  tb=$((SECONDS - tb)); hook $s $k built
  rawsig(){ find "$L" -maxdepth 1 -name 'seg_*.bin' -printf '%f %s %i %T@\n' | sort; }
  local RSIG; RSIG=$(rawsig) && [ -n "$RSIG" ] || stop CHECK_FAIL "$name: the raw layer files could not be listed (R33)"   # the raw files the digest, the checks, the packer and the verify all read: unchanged throughout
  # 2. digest: the identity sha256 + four section digests. --digest packer (finding 3b, default): computed by the packer
  # from the one read it compresses (FOLD_PACK_DIGEST), so the store comes before the checks and the layer is read once
  # less; --digest separate: foldcut digest first (the G5 order). Either way the layer is DONE only after every check.
  local KD=$CAT/$(kdir $s) P pk dl SHA BYTES ROWS; P=$(pfx $s); tz=0
  pack_layer(){ local t0p=$SECONDS; guard "$name compress"
    run_step "compress $name" "$RUN/z_$name.log" env OMP_NUM_THREADS="$THREADS" "$SF" --kc-fold-pack $s $k "$L" "$KD" $U $(PKG $s) || stop BUILD_FAIL "$name: storing failed ($(grep -v '^\[f1' "$RUN/z_$name.log" | tail -2 | tr '\n' ' '))"
    pk=$(grep '^FOLD_PACK kind=' "$RUN/z_$name.log"); tz=$((tz + SECONDS - t0p)); }
  PENDING_STORED=("$KD/${P}_layer_$kk.bin" "$KD/${P}_erows_$kk.bin"); [ $s = t ] && PENDING_STORED+=("$KD/t_marks_$kk.bin")   # until the done record (R10: an array)
  td=$SECONDS
  if [ "$DIGM" = separate ]; then
    run_step "digest $name" "$RUN/digest_$name.txt" "$FC" digest $U $FCG --kind $s --k $k --in "$L" || stop CHECK_FAIL "$name: digest failed ($(tail -1 "$RUN/digest_$name.txt"))"
    dl=$(grep '^DIGEST ' "$RUN/digest_$name.txt")
  else
    pack_layer; dl=$(grep '^FOLD_PACK_DIGEST ' "$RUN/z_$name.log"); [ -n "$dl" ] || stop CHECK_FAIL "$name: the packer printed no FOLD_PACK_DIGEST line"
  fi
  SHA=$(field "$dl" sha256); BYTES=$(field "$dl" bytes); ROWS=$(field "$dl" rows)
  eqv sha "$SHA" "$SHA" && eqv size "$ROWS" "$ROWS" && eqv size "$BYTES" "$BYTES" && grep -q "rows=$ROWS bytes=$BYTES" "$L/DONE" || stop CHECK_FAIL "$name: digest rows/bytes ($ROWS/$BYTES) differ from the builder ($(cat "$L/DONE"))"
  touch "$L/.verified"; td=$((SECONDS - td)); [ "$DIGM" = packer ] && td=0; hook $s $k digested   # packer: inside time_compress
  # 3. checks (every streamed or held input is verified against its recorded sha256 in the stream)
  tc=$SECONDS; local ck=$RUN/check_$name.txt; : > "$ck"; NCK=0; local CU=($U $FCG --threads "$THREADS" --mem-gb "$CHECKMEM") o
  case $s in
    g) local ch=(); if [ $k -lt $N ]; then o=$(nm g $((k + 1))); ch=(--child "$SCR/gs/$o" --child-sha "$(rec $o sha256)" --child-bytes "$(rec $o bytes)"); fi
       ckstep "check rec $name" "$RUN/c1_$name.txt" "$ck" "$FC" rec "${CU[@]}" --kind g --k $k --cur "$L" --cur-sha "$SHA" "${ch[@]}"
       ckstep "check rowset $name" "$RUN/c2_$name.txt" "$ck" "$FC" rowset "${CU[@]}" --k $k --g "$L" --g-sha "$SHA" ;;
    f) o=$(nm g $k); local NV; NV=$(grep -h '^check REC kind=g k=0 ' "$DONED/g00.done" | grep -oE ' root=[0-9]+' | cut -d= -f2)
       [ -n "$NV" ] || stop CHECK_FAIL "$name: no N (g root) in the g00 done record"
       ckstep "check cut $name" "$RUN/c1_$name.txt" "$ck" "$FC" cut "${CU[@]}" --k $k --f "$L" --f-sha "$SHA" --g "$SCR/gs/$o" --g-sha "$(rec $o sha256)" --g-bytes "$(rec $o bytes)" --N "$NV" ;;
    t) local ch=(); if [ $k -lt $N ]; then o=$(nm t $((k + 1))); ch=(--child "$SCR/ts/$o" --child-sha "$(rec $o sha256)" --child-bytes "$(rec $o bytes)"); fi
       local g f TAIL; g=$(nm g $k); f=$(nm f $k)
       TAIL=$(timeout -k 10 60 "$FC" add 0 $(cat "$DONED"/t??.done 2>/dev/null | grep -h '^check CUT ' | awk -v k=$k '{for (i = 2; i <= NF; i++) {split($i, a, "="); v[a[1]] = a[2]} if (v["k"] + 0 > k + 0) print v["Fs"]}')) || stop CHECK_FAIL "$name: tail sum"
       ckstep "check rec $name" "$RUN/c1_$name.txt" "$ck" "$FC" rec "${CU[@]}" --kind t --k $k --cur "$L" --cur-sha "$SHA" --gkeys "$SCR/gs/$g" --gkeys-sha "$(rec $g sha256)" --gkeys-bytes "$(rec $g bytes)" "${ch[@]}"
       ckstep "check cut $name" "$RUN/c2_$name.txt" "$ck" "$FC" cut "${CU[@]}" --k $k --f "$SCR/fs/$f" --f-sha "$(rec $f sha256)" --t "$L" --t-sha "$SHA" --t-bytes "$BYTES" --tail "$TAIL"
       local fsf fst; fsf=$(grep -h '^check CUT ' "$DONED/$f.done" | grep -oE ' Fs=[0-9]+' | cut -d= -f2); fst=$(grep '^CUT ' "$RUN/c2_$name.txt" | grep -oE ' Fs=[0-9]+' | cut -d= -f2)
       if [ -n "$fsf" ] && [ "$fsf" = "$fst" ]; then echo "CHECK_FS_CROSS_K$k=PASS" >> "$ck" || stop DISK_WRITE_FAILED "$name: the check record $ck could not be written (R24)"
       else { echo "CHECK_FS_CROSS f pass Fs=$fsf t pass Fs=$fst" >> "$ck" && echo "CHECK_FS_CROSS_K$k=FAIL" >> "$ck"; } || stop DISK_WRITE_FAILED "$name: the Fs cross-check failed and its FAIL could not be written (R24)"; fi ;;
  esac
  check_or_stop "$ck" "$name"
  if [ $k = 0 ] && { { [ $s = g ] && [ -n "$EXPN" ]; } || { [ $s = t ] && [ -n "$EXPTR" ]; }; }; then   # finding 4: published N / t(root)
    local rt want; rt=$(grep -h "^REC kind=$s k=0 " "$ck" | grep -oE ' root=[0-9]+' | cut -d= -f2); want=$([ $s = g ] && echo "$EXPN" || echo "$EXPTR")
    [ -n "$rt" ] && [ "$rt" = "$want" ] || stop EXPECT_MISMATCH "$name: root ${rt:-none} != the published $([ $s = g ] && echo N || echo 't(root)') $want"
    log "layer $name: root == the published $([ $s = g ] && echo N || echo 't(root)') (EXPECT_ROOT_$name=PASS)"; fi
  tc=$((SECONDS - tc)); hook $s $k checked
  # 4. store (--digest separate: now; packer: done above), then rebuild the rows from it
  [ "$DIGM" = separate ] && pack_layer
  local tz0=$SECONDS
  eqv sha "$(field "$pk" raw_sha256)" "$SHA" && eqv size "$(field "$pk" raw_bytes)" "$BYTES" || stop CHECK_FAIL "$name: the packer read a different stream (sha $(field "$pk" raw_sha256)) than the digest ($SHA)"
  if [ $s = g ]; then [ "$(field "$pk" gdomain)" = "$GD" ] || stop CHECK_FAIL "$name: the packer stored g domain '$(field "$pk" gdomain)', this build is --gdomain $GD"; fi
  if [ -n "${FOLDED_TEST_TOUCH_RAW_AT:-}" ] && [ "$FOLDED_TEST_TOUCH_RAW_AT" = "$s:$k" ]; then   # test hook: the raw rewritten in place
    local sg; sg=$(find "$L" -maxdepth 1 -name 'seg_*.bin' | sort | head -1); cp "$sg" "$sg.x" && sleep 1.1 && cat "$sg.x" > "$sg" && rm -f "$sg.x"; log "TEST HOOK: rewrote $sg in place after the pack"; fi
  if [ -n "${FOLDED_TEST_REGZ_STORE_AT:-}" ] && [ "$FOLDED_TEST_REGZ_STORE_AT" = "$s:$k" ]; then   # test hook: a stored block differs from the raw
    log "TEST HOOK: $(python3 "$HERE/mut.py" regz "$KD/${P}_layer_$kk.bin")"; fi
  # G4c: the stored layer rebuilt in parallel and compared byte for byte with the raw layer in scratch (the bytes whose
  # sha256 the packer just computed and the digest recorded); --verify sha also requires the rebuilt stream's own sha256
  local vs=(); [ "$VERIFY" = sha ] && vs=(--sha)
  run_step "verify store $name" "$RUN/zv_$name.log" env OMP_NUM_THREADS="$THREADS" "$SF" --kc-fold-verify $s $k "$KD" "$L" "${vs[@]}" || stop CHECK_FAIL "$name: the stored layer does not verify against the raw layer ($(grep -v '^\[f1' "$RUN/zv_$name.log" | grep -v '^FOLD_VERIFY kind' | tail -2 | tr '\n' ' '))"
  local ul; ul=$(grep '^FOLD_VERIFY kind=' "$RUN/zv_$name.log")
  { [ "$(field "$ul" compare)" = EQUAL ] && eqv size "$(field "$ul" bytes)" "$BYTES" && eqv size "$(field "$ul" raw_bytes)" "$BYTES" && eqv size "$(field "$ul" rows)" "$ROWS" \
    && { [ "$VERIFY" = compare ] || eqv sha "$(field "$ul" stream_sha256)" "$SHA"; }; } || stop CHECK_FAIL "$name: the stored layer rebuilds to $(field "$ul" bytes) bytes / $(field "$ul" rows) rows (compare $(field "$ul" compare), sha $(field "$ul" stream_sha256)); the digest is $BYTES / $ROWS / $SHA"
  x=$(rawsig) && [ "$x" = "$RSIG" ] || stop CHECK_FAIL "$name: the raw layer files changed between the digest and the verify (name size inode mtime)"
  local files=$RUN/files_$name.txt rel; : > "$files"
  for rel in $(files_of $s $k); do
    [ -f "$CAT/$rel" ] || stop BUILD_FAIL "$name: $rel was not written"
    hash2 "$CAT/$rel" "$rel" || stop CHECK_FAIL "$name: $rel could not be hashed (FC-2)"; printf 'file %s %s %s %s\n' "$rel" "$HB" "$HS" "$HM" >> "$files" || stop DISK_WRITE_FAILED "$name: the file list could not be written (E12)"; done
  tz=$((tz + SECONDS - tz0)); hook $s $k compressed
  # 5. raw copies no longer needed (inputs rebuilt for this layer included)
  case $s in
    g) [ $k -lt $N ] && rm -rf "$SCR/gs/$(nm g $((k + 1)))"; [ $k = 0 ] && rm -rf "$L" ;;
    f) [ $k -gt 0 ] && rm -rf "$SCR/fs/$(nm f $((k - 1)))"; rm -rf "$SCR/gs/$(nm g $k)" ;;
    t) rm -rf "$SCR/fs/$(nm f $k)" "$SCR/gs/$(nm g $k)"; [ $k -lt $N ] && rm -rf "$SCR/ts/$(nm t $((k + 1)))"; [ $k = 0 ] && rm -rf "$L" ;;
  esac
  # 6. record every stored file in the catalog, md5-verified
  tu=$SECONDS; local first=1
  dest_md5 "done/$name.done"; [ "$DMS" = 404 ] || stop DEST_INCONSISTENT "done/$name.done appeared at the destination after the start scan (OW-5: another writer?); nothing of $name was uploaded"
  local nup=0; while read -r _ rel _ _ m <&5; do guard "$name upload"; dest_put "$CAT/$rel" "$rel" "$m"; nup=$((nup + 1)); [ $first = 1 ] && { first=0; hook $s $k uploaded_partial; }; done 5< "$files"
  [ "$nup" = "$(files_of $s $k | wc -w)" ] || stop BUILD_FAIL "$name: $nup of its stored files were uploaded (R5): no done record"
  hook $s $k uploaded
  # 7. the done record, stored last = the layer is DONE
  local dr=$RUN/$name.done; sample_scratch
  # r5fix K1: the record is written by a subshell under errexit, its status taken alone (not in a || list, where bash
  # ignores -e): any write of the group that fails, not only the last, is DISK_WRITE_FAILED
  ( set -e; echo "FOLDED_DONE v2"; echo "stage=$s"; echo "k=$k"; echo "universe=$UNIV"; echo "run_id=$RUNID"; echo "target=$TARGET"; echo "threads=$THREADS"
    echo "rows=$ROWS"; echo "bytes=$BYTES"; echo "sha256=$SHA"
    for x in masks sec_masks sec_off sec_keys sec_vals; do echo "$x=$(field "$dl" $x)"; done
    echo "kcd1=$kcdl"; echo "kcd1_reach=$kcdlr"; echo "gdomain=$([ $s = g ] && echo $GD || echo -)"; echo "digest_by=$DIGM"
    for x in entries_folded entries_unfolded states mass_unfolded mass_full; do echo "$x=$(grep -oE " $x=[0-9]+" <<<"$lline" | head -1 | cut -d= -f2)"; done
    echo "v2_masks=$(field "$pk" masks)"; echo "v2_entries=$(field "$pk" entries)"; echo "v2_blocks=$(field "$pk" blocks)"; echo "v2_level=$(field "$pk" level)"
    echo "v2_empty_rows=$(field "$pk" empty_rows)"; echo "v2_stream_sha256=$(field "$pk" v2_stream_sha256)"
    cat "$files"; sed 's/^/kcd /' "$RUN/kcd_$name.txt"; sed 's/^/kcdP /' "$RUN/kcdP_$name.txt"; grep -E '^(CUT|REC|ROWSET|CHECK_)' "$ck" | sed 's/^/check /'
    echo "time_build=$tb"; echo "time_digest=$td"; echo "time_check=$tc"; echo "time_compress=$tz"; echo "time_upload=$((SECONDS - tu))"; echo "time_fetch=$FETCH_S"
    echo "time_wall=$((SECONDS - t0))"; echo "peak_rss_kb=$LAYER_RSS"; echo "peak_scratch_bytes=$LAYER_PEAK_SCR"; echo "END" ) > "$dr"; local drc=$?
  [ $drc = 0 ] || stop DISK_WRITE_FAILED "$name: the done record could not be written (E12; r5fix K1: every write of the group)"
  check_rec "$dr" $s $k || stop CHECK_FAIL "$name: the done record just written is not a whole record (E12, AC-5)"
  PENDING_STORED=(); dest_put "$dr" "done/$name.done"   # F1/R1 (E3): cleared before the record's store starts: every stored file is at the destination, checked; a stop from here on removes nothing
  if [ -n "${FOLDED_TEST_ALTER_DONE_AT:-}" ] && [ "$FOLDED_TEST_ALTER_DONE_AT" = "$s:$k" ]; then   # test hook: the destination's done record changes later
    cp "$dr" "$RUN/alt.done"; echo "# altered by a test hook" >> "$RUN/alt.done"; dest_put "$RUN/alt.done" "done/$name.done"; log "TEST HOOK: the destination's done/$name.done replaced by an altered copy"; fi
  tool "$(lim 0)" /dev/null cp "$dr" "$DONED/$name.done" || stop BUILD_FAIL "$name: the done record could not be kept in $DONED"; ISDONE[$name]=1
  log "layer $name: DONE rows=$ROWS bytes=$BYTES sha256=$SHA stored_bytes=$(awk '{s += $3} END {print s}' "$files") v2_entries=$(field "$pk" entries) blocks=$(field "$pk" blocks) wall=$((SECONDS - t0))s"
  hook $s $k done; write_record; }

# ---------------- the end-of-stage gate ----------------
gfetch(){   # NAME DST SIZE|- SHA|- MD5|-: the catalog's copy of NAME into DST, judged on the file on disk (GT-2).
  # D1: a fetch that failed is tried again, 3 tries in all, each logged and
  # counted (transport_retries); a completed copy that does not match is counted (mismatch_events) and is (differs) at
  # once, or, under O1 (b), read again inside the same 3 tries. On failure GK = the kind of GT-7
  local name=$1 dst=$2 b=$3 sh=$4 m=$5 try rc http t0; GK=""
  for try in 1 2 3; do [ $try = 1 ] || nap $((2 * try - 2)); rm -f "$dst" "$RUN/.code"; t0=$(now_ms); http=none   # F7
    room "$name" "${b/-/0}" "$dst"
    [ -f "$CAT/$name" ] || http=404; tool "$(lim "${b/-/0}")" /dev/null cp "$CAT/$name" "$dst"; rc=$?
    [[ $http =~ ^[1-9][0-9][0-9]$ ]] || http=none
    xrec gate_get "$name" "$(stat -c %s "$dst" 2>/dev/null)" "$t0" "$([ $rc = 0 ] && echo ok || echo fail)"
    if [ $rc != 0 ]; then [ "$http" = 404 ] && { trylog gate_get "$name" $try 3 $rc 404; GK=missing; return 1; }   # R27
      trylog gate_get "$name" $try 3 $rc $http; GK="fetch-failed:rc=$rc,http=$http"; [ $try -lt 3 ] && TRETRY=$((TRETRY + 1)); continue; fi
    GK=differs; hash2 "$dst" "$name" || { trylog gate_get "$name" $try 3 0 $http tool; continue; }   # could not check: a failed try, not a mismatch
    { [ "$b" = - ] || eqv size "$HB" "$b"; } && { [ "$sh" = - ] || eqv sha "$HS" "$sh"; } && { [ "$m" = - ] || eqv md5 "$HM" "$m"; } && { GK=""; return 0; }
    MMEV=$((MMEV + 1)); trylog gate_get "$name" $try 3 0 $http mismatch
    [ $O1_REREAD = 1 ] && [ $try -lt 3 ] || return 1   # O1 (b): read again; under (a) (differs) at once
  done; return 1; }
gate_last(){   # the last layer the destination must hold at this gate: by --stop-after (stage or STAGE:K), else the whole order
  case $STOPAFTER in g) echo "g 0";; f) echo "f $N";; t|"") echo "t 0";; *) echo "${STOPAFTER%%:*} ${STOPAFTER##*:}";; esac; }
mkman(){   # MANIFEST FILELIST: both made from the done records in $DONED, in the order
  # F9: every write checked (not only the last of each group); status 1 when one failed
  local s k name x wf=0; { printf 'layer\tstage\tk\trows\tentries_folded\tentries_unfolded\tstates\tmass_unfolded\tmass_full\tbytes\tsha256_decompressed\tsec_masks\tsec_off\tsec_keys\tsec_vals\tkcd1' || wf=1
    printf '\tv2_masks\tv2_entries\tv2_blocks\tv2_level\tv2_empty_rows\tv2_stream_sha256\tlayer_file\tlayer_file_bytes\tlayer_file_sha256\tlayer_file_md5\n' || wf=1
    while read -r s k; do name=$(nm $s $k); printf '%s' $name || wf=1; for x in stage k rows entries_folded entries_unfolded states mass_unfolded mass_full bytes sha256 sec_masks sec_off sec_keys sec_vals kcd1 v2_masks v2_entries v2_blocks v2_level v2_empty_rows v2_stream_sha256; do printf '\t%s' "$(rec $name $x)" || wf=1; done
      grep '^file ' "$DONED/$name.done" | grep '_layer_' | awk '{printf "\t%s\t%s\t%s\t%s", $2, $3, $4, $5}' || wf=1; printf '\n' || wf=1; done < <(order); } > "$1" && [ $wf = 0 ] || return 1
  { printf 'layer\tfile\tbytes\tsha256\tmd5\n' || wf=1
    while read -r s k; do name=$(nm $s $k); grep '^file ' "$DONED/$name.done" | awk -v L=$name '{printf "%s\t%s\t%s\t%s\t%s\n", L, $2, $3, $4, $5}' || wf=1; done < <(order); } > "$2" && [ $wf = 0 ]; }
finals_check(){   # O2 (GT-11 as proposed in A1.7): the seven final records fetched now; a missing one is NO; the manifest and
  # the file list must have the sha256 and md5 of their stored hash files and equal the ones made again from the done records
  # this gate fetched (equal to $DONED, checked above); local copies equal where they exist; the summary holds FOLDCUT=PASS
  # R27: the manifest, the file list and their hash files are made again here, exactly as the final step writes them, and
  # each is fetched against those values (a mismatch is counted and, under O1, read again); the summary has no reference
  # on an empty machine: fetched, then its content checked
  local x f a; mkman "$G/m" "$G/ft" || stop CHECK_FAIL "the manifest could not be made again from the done records (R27)"
  for x in m:FOLDED_MANIFEST.tsv ft:FOLDED_FILES.tsv; do hash2 "$G/${x%%:*}" || stop CHECK_FAIL "${x#*:} made again could not be hashed (R27)"
    { echo "$HS  ${x#*:}" > "$G/${x%%:*}.sha256" && echo "$HM  ${x#*:}" > "$G/${x%%:*}.md5"; } || stop DISK_WRITE_FAILED "the gate's hash files could not be written (R27)"; done
  for x in m:FOLDED_MANIFEST.tsv m.sha256:FOLDED_MANIFEST.tsv.sha256 m.md5:FOLDED_MANIFEST.tsv.md5 ft:FOLDED_FILES.tsv ft.sha256:FOLDED_FILES.tsv.sha256 ft.md5:FOLDED_FILES.tsv.md5 -:FOLDCUT_SUMMARY.txt; do
    f=${x%%:*}; x=${x#*:}
    if [ "$f" = - ]; then gfetch "$x" "$G/F_$x" - - - || { bad="$bad $x($GK)"; continue; }
    else hash2 "$G/$f" || stop CHECK_FAIL "$x made again could not be hashed (R27)"; gfetch "$x" "$G/F_$x" "$HB" "$HS" "$HM" || { bad="$bad $x($GK)"; continue; }; fi
    [ -f "$OUT/$x" ] || continue; hash2 "$OUT/$x" && a=$HS && hash2 "$G/F_$x" && eqv sha "$a" "$HS" || bad="$bad $x(local-copy-differs)"; done
  [ -f "$G/F_FOLDCUT_SUMMARY.txt" ] && ! grep -qx FOLDCUT=PASS "$G/F_FOLDCUT_SUMMARY.txt" && bad="$bad FOLDCUT_SUMMARY.txt(differs)"; return 0; }
vput(){   # LINE: r3fix (amendment 4, GT-6): the verdict record ($VR: $VHDR, then LINE) written, then stored and checked (AC-6)
  { echo "$VHDR" && echo "$1"; } > "$VR" || stop DISK_WRITE_FAILED "the verdict record could not be written (E13; r4fix D2: both writes)"
  { mkdir -p "$CAT/gate" && tool "$(lim 0)" /dev/null cp "$VR" "$CAT/gate/run_$RUNID.result"; } || stop DEST_UPLOAD_MD5 "gate/run_$RUNID.result could not be stored in the catalog"; }
stage_gate(){   # WHY: every expected layer DONE in the catalog (judged from the catalog), the logs stored; the verdict
  local why=$1 bad="" info="" nl=0 nf=0 nexp=0 nef=0 nloc=0 G=$SCR/.gate name rel b sh m t0=$SECONDS last vl x; mkdir -p "$G"; last=$(gate_last); IN_GATE=1; TRETRY=0 MMEV=0
  log "END_OF_STAGE_GATE start ($why): every expected layer up to ${last/ /} DONE at the catalog, its stored files and done record read back from it and compared"
  while read -r s k <&6; do name=$(nm $s $k); nexp=$((nexp + 1)); nef=$((nef + $([ $s = t ] && echo 3 || echo 2)))
    # finding 25: the gate knows which layers it must see; a missing done record is a NO, whatever the prefix scan found
    if [ ! -f "$DONED/$name.done" ]; then bad="$bad done/$name.done(missing)"; [ "$s $k" = "$last" ] && break; continue; fi
    # GT-3, AC-5: the destination's own record, fetched now and checked whole, equal to the copy this run used; it gives
    # the values, the driver the names
    hash2 "$DONED/$name.done" || stop CHECK_FAIL "$name: its done record could not be hashed"
    if ! gfetch "done/$name.done" "$G/r" "$HB" "$HS" "$HM"; then bad="$bad done/$name.done($GK)"
    elif ! check_rec "$G/r" $s $k; then bad="$bad done/$name.done(record-malformed)"
    elif ! { x=$HM; dest_md5 "done/$name.done"; eqv md5 "$DM" "$x"; }; then bad="$bad done/$name.done(differs)"   # E33: AC-5, the destination's own md5
    else nl=$((nl + 1))
      for rel in $(files_of $s $k); do read -r b sh m <<<"$(recf "$G/r" "$rel")"
        # finding 22: the stored copy is what must be right; a second copy is checked only where one exists
        if gfetch "$rel" "$G/${rel//\//_}" "$b" "$sh" "$m"; then nf=$((nf + 1)); else bad="$bad $rel($GK)"; fi; rm -f "$G/${rel//\//_}"
        if [ -f "$CAT/$rel" ]; then { [ "$(stat -c %s "$CAT/$rel")" = "$b" ] && hash2 "$CAT/$rel" "$rel" && eqv sha "$HS" "$sh" && eqv md5 "$HM" "$m"; } || bad="$bad $rel(local-copy-differs)"
        else nloc=$((nloc + 1)); fi
      done; fi
    [ "$s $k" = "$last" ] && break
  done 6< <(order)
  [ $nloc -gt 0 ] && info="$info $nloc stored files of DONE layers are on the destination only (no local copy: an earlier attempt or machine built them)"
  # a done record of an earlier attempt on this machine that the destination does not hold is a local-only result
  local d; for d in "$OUT"/run_*/done/*.done; do [ -f "$d" ] || continue; name=$(basename "$d" .done)
    [ -n "${ISDONE[$name]:-}" ] && continue; dest_md5 "done/$name.done"; [ "$DMS" = 200 ] || bad="$bad done/$name.done(local-only)"; done
  GK=""; hash2 "$RUN/UNIVERSE.txt" && gfetch UNIVERSE.txt "$G/x" "$HB" "$HS" "$HM" && [ "$(head -1 "$G/x")" = "$UNIV" ] || bad="$bad UNIVERSE.txt(${GK:-differs})"
  # E2: the expected numbers of layers and files, by arithmetic from the stop point, must equal what the walk counted
  local wl wf; case $last in "g "*) wl=$((N - ${last#g } + 1)); wf=$((2 * wl));; "f "*) wl=$((N + 2 + ${last#f })); wf=$((2 * wl));; *) wl=$((3 * N + 3 - ${last#t })); wf=$((2 * (2 * N + 2) + 3 * (wl - 2 * N - 2)));; esac
  [ "$nexp" = "$wl" ] && [ "$nl" = "$wl" ] && [ "$nef" = "$wf" ] && [ "$nf" = "$wf" ] || bad="$bad expected-set(missing)"
  if [ $O2_FINALS = 1 ] && [ "$last" = "t 0" ]; then finals_check   # O2: every whole-build gate, also --gate-only (E10)
  elif [ "$why" = "end of the build${why#end of the build}" ] && [ -f "$OUT/FOLDED_MANIFEST.tsv" ]; then   # the final records too
    for x in FOLDED_MANIFEST.tsv FOLDED_MANIFEST.tsv.sha256 FOLDED_MANIFEST.tsv.md5 FOLDED_FILES.tsv FOLDED_FILES.tsv.sha256 FOLDED_FILES.tsv.md5 FOLDCUT_SUMMARY.txt; do
      GK=""; hash2 "$OUT/$x" && gfetch "$x" "$G/x" "$HB" "$HS" "$HM" || bad="$bad $x(${GK:-differs})"; done; fi
  # this line is stored with the logs (finding 23: the stored log holds the gate's own verdict on the layers)
  log "END_OF_STAGE_GATE layers: $([ -z "$bad" ] && echo PASS || echo FAIL) expected=$nexp done=$nl files=$nf${info:+ ; note:$info}${bad:+ ; offending:$bad} [$((SECONDS - t0)) s]"
  # finding 23: the logs of EVERY attempt under --out (all run_* directories: builder logs, checks, pack/verify logs,
  # /usr/bin/time records), the driver log and the cost/time record; cumulative, so a later gate stores them all again
  write_record || stop DISK_WRITE_FAILED "COST_TIME_RECORD.tsv could not be written (E13)"; local tg=$OUT/runlogs_run_$RUNID.tar.gz runs al tl=""; runs=$(cd "$OUT" && ls -d run_* 2>/dev/null | sort) || bad="$bad run_*(log-not-in-upload)"; rm -f "$tg" "${tg%.gz}"
  [ -z "$(find "$OUT" -maxdepth 1 -name 'run_*' ! -type d)" ] || bad="$bad run_*(log-not-in-upload)"   # R7: a listing that failed, or a run_* that is not a directory
  grep -qx "run_$RUNID" <<<"$runs" || bad="$bad run_$RUNID(log-not-in-upload)"   # E14: a failed listing is not an empty one
  al=$(lim "$(cd "$OUT" && du -scb build_folded.log COST_TIME_RECORD.tsv $runs 2>/dev/null | tail -1 | cut -f1)")
  tool "$al" /dev/null tar -C "$OUT" -cf "${tg%.gz}" build_folded.log COST_TIME_RECORD.tsv $runs && tool "$al" /dev/null gzip -9 "${tg%.gz}" && tool "$al" "$G/tl" tar -tzf "$tg" && tl=$(cut -d/ -f1 "$G/tl" | sort -u)
  for x in $runs build_folded.log; do grep -qx "$x" <<<"$tl" || bad="$bad $x(log-not-in-upload)"; done
  if [ -f "$tg" ]; then mkdir -p "$CAT/runlogs"; tool "$al" /dev/null cp "$tg" "$CAT/runlogs/run_$RUNID.tar.gz"; fi
  GK=""; hash2 "$tg" && gfetch "runlogs/run_$RUNID.tar.gz" "$G/x" "$HB" "$HS" "$HM" || bad="$bad runlogs/run_$RUNID.tar.gz(${GK:-differs})"
  # the verdict itself, after the logs: a small record in the catalog, read back and compared
  # r3fix (amendment 4, GT-6, GT-8; C1, C4): the verdict is stored in two steps. Step 1: a provisional record (PENDING, or the
  # NO line when the gate already says NO), stored and read back in full. Step 2, only when everything passed: the YES record,
  # stored and checked, the last transfer of the run. A stop never stores (TM-7); a stop in step 2 is VERDICT_STORE_UNSETTLED
  local vr=$OUT/gate_run_$RUNID.result; VR=$vr
  VHDR="END_OF_STAGE_GATE run=$RUNID why=$why expected=$nexp done=$nl files=$nf runlogs=runlogs/run_$RUNID.tar.gz logged_runs=$(echo $runs | wc -w)"
  if [ -z "$bad" ]; then vl="SAFE_TO_DEALLOCATE=PENDING provisional record, not a verdict (GT-6 step 1; anything but a YES line here is NO)"
  else vl="SAFE_TO_DEALLOCATE=NO transport_retries=$TRETRY mismatch_events=$MMEV offending:$bad"; fi
  vput "$vl"
  GK=""; hash2 "$vr" && gfetch "gate/run_$RUNID.result" "$G/x" "$HB" "$HS" "$HM" || bad="$bad gate/run_$RUNID.result(${GK:-differs})"
  rm -rf "$G"
  if [ -z "$bad" ]; then   # step 2; GT-8: the counts as they stand after the provisional record's read-back
    vl="SAFE_TO_DEALLOCATE=YES expected=$nexp layers=$nl expected_files=$nef files=$nf transport_retries=$TRETRY mismatch_events=$MMEV${info:+ note:$info}"   # The final SAFE_TO_DEALLOCATE=YES record is stored and is not read back. The read-back that the gate reports is of the provisional record written just before it.
    VFINAL=1; vput "$vl"
    trap '' TERM INT HUP; VFINAL=0   # TM-1 (F13b, R30: no signal between the YES and the BUILD_FOLDED= line): the caller's BUILD_FOLDED= line follows directly
    log "END_OF_STAGE_GATE PASS: expected $nexp, $nl done layers, $nf stored files, their done records, UNIVERSE.txt, runlogs/run_$RUNID.tar.gz ($(echo $runs | wc -w) run directories) and gate/run_$RUNID.result equal at the destination (size, md5, sha256)"
    echo "$vl" || exit 7; IN_GATE=0; return 0; fi   # r4fix D7: a YES line that cannot be written is not a success (code 7, as fin)
  vl="SAFE_TO_DEALLOCATE=NO transport_retries=$TRETRY mismatch_events=$MMEV offending:$bad"
  [ "$(sed -n 2p "$vr" 2>/dev/null)" = "$vl" ] || vput "$vl"   # the stored record: the NO with the final counts (never YES)
  log "END_OF_STAGE_GATE FAIL:$bad"; log "STOP_REASON=GATE_NO"; STOPPED=1; write_record; echo "$vl"; echo "BUILD_FOLDED=STOPPED reason=GATE_NO"; exit 14; }
fin(){ echo "$1" || exit 7; exit 0; }   # r3fix C10: a success line that cannot be written is not a success (code 7, the tail's code)
if [ $GATEONLY = 1 ]; then stage_gate "--gate-only"; [ -n "$STOPAFTER" ] && fin "BUILD_FOLDED=PARTIAL stop_after=$STOPAFTER gate_only=1" || fin "BUILD_FOLDED=DONE gate_only=1"; fi

# ---------------- main loop ----------------
NMAIN=0
while read -r s k <&3; do NMAIN=$((NMAIN + 1)); name=$(nm $s $k)
  if [ -n "${ISDONE[$name]:-}" ]; then [ "$STOPAFTER" = "$s:$k" ] || continue   # E1: the stop point itself already DONE: gate, build nothing past it
    write_record; log "stop-after $STOPAFTER: already DONE at the destination"; stage_gate "stop after $STOPAFTER (already complete)"; fin "BUILD_FOLDED=PARTIAL stop_after=$STOPAFTER"; fi
  if [ "$STOPAFTER" = g ] && [ $s != g ] || { [ "$STOPAFTER" = f ] && [ $s = t ]; }; then   # the stage was already complete at start
    write_record; log "STOP_REASON=STOP_AFTER_${STOPAFTER^^} stage $STOPAFTER was already complete at the destination; nothing to do"
    echo "STOP_REASON=STOP_AFTER_${STOPAFTER^^}"; stage_gate "stop after $STOPAFTER (already complete)"; fin "BUILD_FOLDED=PARTIAL stop_after=$STOPAFTER"; fi
  do_layer $s $k
  if [ -n "$STOPAFTER" ] && [ "$STOPAFTER" = "$s:$k" ]; then write_record; log "stop-after $STOPAFTER reached"; stage_gate "stop after $STOPAFTER"; fin "BUILD_FOLDED=PARTIAL stop_after=$STOPAFTER"; fi
  # one stage per night: the stage's last layer (g00, fNN, t00) is DONE (stored, its done record in the
  # destination); stop cleanly. t's last layer is the end of the build, so --stop-after t runs the final step.
  if [ "$STOPAFTER" != t ] && { { [ "$STOPAFTER" = g ] && [ "$s:$k" = g:0 ]; } || { [ "$STOPAFTER" = f ] && [ "$s:$k" = "f:$N" ]; }; }; then
    write_record; log "STOP_REASON=STOP_AFTER_${STOPAFTER^^} stage $STOPAFTER complete ($(ls "$DONED" | grep -c '\.done$') layers DONE at the destination); the next run resumes at the next stage"
    echo "STOP_REASON=STOP_AFTER_${STOPAFTER^^}"; stage_gate "stop after $STOPAFTER"; fin "BUILD_FOLDED=PARTIAL stop_after=$STOPAFTER"; fi
done 3< <(order)
[ $NMAIN = $((3 * N + 3)) ] || stop BUILD_FAIL "the main loop read $NMAIN of the $((3 * N + 3)) layers of the order (R3)"
if [ "$STOPAFTER" = g ] || [ "$STOPAFTER" = f ]; then   # F5, R13 (RS-7): every layer was DONE at the start: build nothing, run the stage's gate only
  write_record; log "STOP_REASON=STOP_AFTER_${STOPAFTER^^} every layer was already complete at the destination; nothing to do"
  echo "STOP_REASON=STOP_AFTER_${STOPAFTER^^}"; stage_gate "stop after $STOPAFTER (already complete)"; fin "BUILD_FOLDED=PARTIAL stop_after=$STOPAFTER"; fi
# R14, F11 (RS-7): the stop point is t (t:0 is t) or none, and every layer and the eight final records were at the destination
# at the start: build nothing, fetch nothing for the final step, write no final record: the end-of-build gate only (under
# O2 it fetches and checks the seven final records). A final record missing (a run ended inside the final step) runs
# the final step as before
finals_at_dest(){ local x; for x in FOLDED_MANIFEST.tsv FOLDED_MANIFEST.tsv.sha256 FOLDED_MANIFEST.tsv.md5 FOLDED_FILES.tsv FOLDED_FILES.tsv.sha256 FOLDED_FILES.tsv.md5 FOLDCUT_SUMMARY.txt COST_TIME_RECORD.tsv; do
  dest_md5 "$x"; [ "$DMS" = 200 ] || return 1; done; return 0; }
if [ "$NDONE" = $((3 * N + 3)) ] && finals_at_dest; then
  write_record; log "every layer and the eight final records were already at the destination; nothing to build or store: the end-of-build gate only (R14, RS-7)"
  stage_gate "end of the build (already complete)"; fin "BUILD_FOLDED=DONE already_complete=1"; fi

# ---------------- final: every object at the destination and in the catalog, all checks, the manifest ----------------
while read -r s k <&3; do need_store "$(nm $s $k)"; done 3< <(order)   # every stored file checked against its done record
bad=0
while read -r s k <&3; do name=$(nm $s $k)
  hash2 "$DONED/$name.done" && dest_md5 "done/$name.done" && eqv md5 "$DM" "$HM" || { log "final: done/$name.done md5 differs at the destination"; bad=$((bad + 1)); }
  for rel in $(files_of $s $k); do read -r b sh m <<<"$(recf "$DONED/$name.done" "$rel")"
    dest_md5 "$rel"; got=$DM; eqv md5 "$got" "$m" && eqv size "$DL" "$b" || { log "final: $rel stored md5 '$got' size '$DL' != recorded $m $b"; bad=$((bad + 1)); }
    hash2 "$CAT/$rel" "$rel" && eqv md5 "$HM" "$m" || { log "final: catalog $rel content md5 differs"; bad=$((bad + 1)); }
  done
done 3< <(order)
[ $bad = 0 ] || stop DEST_FINAL_MD5 "$bad objects at the destination or in the catalog differ from the done records"
grep -h '^check ' "$DONED"/*.done | sed 's/^check //' > "$RUN/all_checks.txt"
bg timeout -k 10 "$(lim 0)" "$FC" summarize $U "$RUN/all_checks.txt" > "$OUT/FOLDCUT_SUMMARY.txt" && grep -qx FOLDCUT=PASS "$OUT/FOLDCUT_SUMMARY.txt" || stop CHECK_FAIL "summary over all layers: $(grep -v '^I[0-9].*: 0' "$OUT/FOLDCUT_SUMMARY.txt" | tr '\n' ' ')"
M=$OUT/FOLDED_MANIFEST.tsv FT=$OUT/FOLDED_FILES.tsv; mkman "$M" "$FT" || stop DISK_WRITE_FAILED "the manifest or the file list could not be written (F9)"
for x in "$M" "$FT"; do hash2 "$x" || stop CHECK_FAIL "$x could not be hashed"; { echo "$HS  $(basename "$x")" > "$x.sha256" && echo "$HM  $(basename "$x")" > "$x.md5"; } || stop DISK_WRITE_FAILED "$x: its hash files could not be written (F9)"; done
write_record || stop DISK_WRITE_FAILED "COST_TIME_RECORD.tsv could not be written (R7)"
for x in FOLDED_MANIFEST.tsv FOLDED_MANIFEST.tsv.sha256 FOLDED_MANIFEST.tsv.md5 FOLDED_FILES.tsv FOLDED_FILES.tsv.sha256 FOLDED_FILES.tsv.md5 FOLDCUT_SUMMARY.txt COST_TIME_RECORD.tsv; do
  dest_put "$OUT/$x" "$x"; done
log "every layer DONE and md5-verified at the destination; FOLDCUT=PASS; manifest sha256 $(cut -c1-64 "$M.sha256")"
stage_gate "end of the build${STOPAFTER:+ (stop after $STOPAFTER)}"   # finding 26: every build ends with the gate
fin "BUILD_FOLDED=DONE manifest=$M catalog=$CAT"
}
main "$@"
# N1 / Fable F1 (B), TM-1, TM-2: reached only when bash dropped the command it was in and so left main: never a success line.
# Output back to the driver's own, the error-text reader and the children ended, the stop named BUILD_FAIL (code 7), with
# the NO line when a gate was asked for or begun; each line here is a command of its own, so a drop in one still reaches the next
trap '' TERM INT HUP; [ "${FD78:-0}" = 1 ] && exec 1>&7 2>&8
[ -n "${LLF:-}" ] && exec {LLF}>&-; [ -n "${LLP:-}" ] && kill -TERM "$LLP" 2>/dev/null; [ -n "${CHILD:-}" ] && kill -TERM "$CHILD" 2>/dev/null; [ -n "${CHILD2:-}" ] && kill -TERM "$CHILD2" 2>/dev/null
[ -n "${CHILD:-}${CHILD2:-}" ] && wait ${CHILD:-} ${CHILD2:-}   # SD-3: each kill names a child from $! (as on_signal)
if declare -F stop > /dev/null && [ -n "${LOG:-}" ]; then stop BUILD_FAIL "bash dropped a command of the driver (N1, TM-1): the run left its body; nothing after that command ran"; fi
{ [ "${GO0:-0}" = 1 ] || [ "${IN_GATE:-0}" = 1 ]; } && echo "SAFE_TO_DEALLOCATE=NO stopped=BUILD_FAIL"; echo "BUILD_FOLDED=STOPPED reason=BUILD_FAIL"; exit 7
