#!/usr/bin/env bash
# Q-374 SE validation: 12 independent-seed replicates of the Davis (2012) mass
# estimator at 10^7 probes each, run SERIALLY. Seeds are the explicit list 1..12.
# Reproduce (from the repo root, with ./solve built from solve.c as documented in
# documentation/SOLVE.md; the estimator needs a >=16 MB stack):
#   ulimit -s unlimited; export OUT=$(mktemp -d); bash reports/evidence/q374_se_replicates/run_replicates.sh
# Thread count is PART OF THE SAMPLE (per-worker seed = base ^ ((i+1)*0x9E3779B97F4A7C15));
# the archived replicates ran at SOLVE_THREADS=2. Output is byte-identical only at
# identical (probes, threads, seed).
set -u
BIN=${BIN:-./solve}
OUT=${OUT:-$(mktemp -d)} || exit 2; echo "REPLICATES_OUT=$OUT"   # Q-1350: the default is a fresh directory, never the shipped replicates beside this script
PROBES=${PROBES:-10000000}
fails=0   # D860 (Codex F02-010#3): never inherit a count from the environment
for SEED in 1 2 3 4 5 6 7 8 9 10 11 12; do
  f=$(printf '%s/rep%02d_seed%d.out' "$OUT" "$SEED" "$SEED")
  SOLVE_THREADS=2 SOLVE_KNUTH_SCORE_DAV=1 SOLVE_KNUTH_SEED=$SEED \
    "$BIN" --estimate-knuth "$PROBES" > "$f" 2>&1; rc=$?; [ "$rc" -eq 0 ] || fails=$(( ${fails:-0} + 1 ))
  echo "REPLICATE seed=$SEED rc=$rc file=$f $(date -u +%FT%TZ)"
done
# G5b (Codex F02-010#6): the launcher's status was the last echo's, 0 even when all 12 calls failed.
[ "${fails:-0}" -eq 0 ] || { echo "REPLICATES FAILED: ${fails} of 12 estimator call(s) exited nonzero"; exit 1; }
