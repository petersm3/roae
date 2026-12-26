#!/usr/bin/env bash
# lib_tr12_prefetch.sh — run the TR-12 reproduction gate's independent child legs at the same time.
# Sourced by the TR-12 reproduction gate (scripts/tr12_repro_gate.sh) right after it has built the
# engine; not executable on its own.
#
# WHAT IT CHANGES, AND WHAT IT DOES NOT
#   The gate runs about twenty child gates and the n=9 battery one after another, and each of them
#   uses one core. On an 8-core machine most of the gate's wall time was spent with seven cores idle
#   (the measured times and how they were measured: documentation/CORRECTIONS.md, CX-37Q-A). This file
#   starts those children in the background, up to TR12_JOBS at a time, as soon as the engine is
#   built. The gate itself is unchanged in order and in logic: at each leg it asks tr12_pf_take for
#   the result of EXACTLY the command line it would have run. If a result for that command line
#   exists, it is used; if not (the leg is not in the list below, the list is stale, the job was
#   killed, or this file is missing), the gate runs the command itself, as it always did.
#   So a stale or wrong list can only cost time, never change a verdict.
#
#   What is the same as running the leg in place:
#     - the command line (the key is the whole argv, quoted with printf %q);
#     - the capture: the job runs `out=$(<argv> 2>&1)` exactly as the gate does, so stdout and
#       stderr are merged in the same pipe and trailing newlines are stripped the same way;
#     - stdin (the job inherits the gate's stdin explicitly, as the gate's own child would), the
#       working directory and the environment (the job is started from the gate's own shell);
#     - the exit status (recorded per job, used as the leg's rc).
#   What is NOT the same:
#     - timing: the children run at the same time, so a child that measured its own wall time
#       would see a different figure (none of the listed children prints a time);
#     - a leg that runs after a failing leg: in place, the gate stopped at the first failing leg and
#       later legs never ran. Here every listed leg has already started. The gate's printed output
#       and exit status are the same, because the gate still reads the results in its own order and
#       stops at the same leg; the extra legs only cost CPU. Before it exits the gate waits for every
#       job it started (tr12_pf_reap, run from the EXIT trap), so no child outlives it.
#   TR12_JOBS=1 (or 0) turns this off: every leg then runs in place, one after another, as before.
#   The default is the number of online CPUs.
#
#   The children only read the tree and write under their own temporary directories (checked when
#   this was added: each child that builds a binary builds it in a mktemp directory, and none writes
#   to a tracked path). The battery writes only under the gate's scratch directory. A child that
#   wrote into the tree would also trip the gate's own INPUT-CHANGED-MID-RUN guard on --stamp.

TR12_PF_DIR=""; TR12_PF_KEYS=(); TR12_PF_PIDS=(); TR12_PF_OUT=""; TR12_PF_RC=""

# tr12_pf_key ARGV... : the job key of one command line (its argv, each word quoted with printf %q).
tr12_pf_key(){ printf '%q ' "$@"; }

# tr12_pf_launch ARGV... : start one capture job (`out=$(ARGV 2>&1)`), waiting for a free slot first.
tr12_pf_launch(){
  local k i d
  k=$(tr12_pf_key "$@"); i=${#TR12_PF_KEYS[@]}; d="$TR12_PF_DIR/j$i"
  mkdir "$d" 2>/dev/null || return 1
  while [ "$(jobs -pr | wc -l)" -ge "$TR12_PF_J" ]; do wait -n 2>/dev/null; [ "$?" -ne 127 ] || break; done
  ( _o=$("$@" 2>&1); _r=$?; printf '%s' "$_o" > "$d/out" && printf '%s\n' "$_r" > "$d/rc.tmp" && mv "$d/rc.tmp" "$d/rc" ) <&0 &
  TR12_PF_KEYS+=("$k"); TR12_PF_PIDS+=($!)
}

# tr12_pf_launch_battery : the n=9 battery, writing where the gate's own call writes ($WORK/out, $WORK/repro.log).
tr12_pf_launch_battery(){
  local k i d
  k="battery $(tr12_pf_key ./scripts/tr12_repro.sh --n9 --solve "$WORK/solve" --out "$WORK/out")"
  i=${#TR12_PF_KEYS[@]}; d="$TR12_PF_DIR/j$i"
  mkdir "$d" 2>/dev/null || return 1
  while [ "$(jobs -pr | wc -l)" -ge "$TR12_PF_J" ]; do wait -n 2>/dev/null; [ "$?" -ne 127 ] || break; done
  ( ./scripts/tr12_repro.sh --n9 --solve "$WORK/solve" --out "$WORK/out" >"$WORK/repro.log" 2>&1; _r=$?
    printf '%s\n' "$_r" > "$d/rc.tmp" && mv "$d/rc.tmp" "$d/rc" ) <&0 &
  TR12_PF_KEYS+=("$k"); TR12_PF_PIDS+=($!)
}

# tr12_pf_find KEY : index of the job with that key on stdout; rc 1 if there is none.
tr12_pf_find(){ local i; for i in "${!TR12_PF_KEYS[@]}"; do [ "${TR12_PF_KEYS[$i]}" = "$1" ] && { printf '%s\n' "$i"; return 0; }; done; return 1; }

# tr12_pf_take ARGV... : wait for the job of exactly this command line and set TR12_PF_OUT / TR12_PF_RC.
# rc 1 = no usable result (no such job, or it ended without recording a status): run the leg in place.
tr12_pf_take(){
  local i d
  [ -n "$TR12_PF_DIR" ] || return 1
  i=$(tr12_pf_find "$(tr12_pf_key "$@")") || return 1
  d="$TR12_PF_DIR/j$i"
  wait "${TR12_PF_PIDS[$i]}" 2>/dev/null
  [ -f "$d/rc" ] && [ -f "$d/out" ] || return 1
  TR12_PF_RC=$(cat "$d/rc") && [[ "$TR12_PF_RC" =~ ^[0-9]+$ ]] || return 1
  TR12_PF_OUT=$(cat "$d/out") || return 1
  return 0
}

# tr12_pf_take_battery : the same for the battery; on rc 1 its partial output has been removed, so the
# gate's own call starts from the same empty state it always did.
tr12_pf_take_battery(){
  local i d
  [ -n "$TR12_PF_DIR" ] || return 1
  i=$(tr12_pf_find "battery $(tr12_pf_key ./scripts/tr12_repro.sh --n9 --solve "$WORK/solve" --out "$WORK/out")") || return 1
  d="$TR12_PF_DIR/j$i"
  wait "${TR12_PF_PIDS[$i]}" 2>/dev/null
  if [ -f "$d/rc" ] && TR12_PF_RC=$(cat "$d/rc") && [[ "$TR12_PF_RC" =~ ^[0-9]+$ ]]; then return 0; fi
  rm -rf "$WORK/out" "$WORK/repro.log"; return 1
}

# tr12_pf_reap : wait for every job started here (the gate's EXIT trap runs it before removing $WORK).
tr12_pf_reap(){ local p; for p in "${TR12_PF_PIDS[@]}"; do wait "$p" 2>/dev/null; done; return 0; }

# tr12_pf_launch_all : start every listed leg, the longest first (measured order, SPEEDGEN profile).
# Each line is the gate's own command line for that leg, word for word.
tr12_pf_launch_all(){
  TR12_PF_J=${TR12_JOBS:-$(nproc 2>/dev/null || echo 1)}
  [[ "$TR12_PF_J" =~ ^[0-9]+$ ]] && [ "$TR12_PF_J" -ge 2 ] || return 0
  TR12_PF_DIR="$WORK/prefetch"; mkdir "$TR12_PF_DIR" 2>/dev/null || { TR12_PF_DIR=""; return 0; }
  local _t=""; eval "set -- $(trap -p EXIT)"; [ "$#" -lt 3 ] || _t=$3   # the gate's own EXIT trap, kept after the reap
  trap "tr12_pf_reap; $_t" EXIT
  tr12_pf_launch env Q326_QS_SOLVE="$WORK/solve" bash ./scripts/q326_kc_query_surface_gate.sh
  tr12_pf_launch_battery
  tr12_pf_launch env Q7WIT_SOLVE="$WORK/solve" bash ./scripts/d5_08_q6_q10a_shell_gate.sh
  tr12_pf_launch env Q326_SOLVE="$WORK/solve" bash ./scripts/q326_kc_unrank_m0_gate.sh
  tr12_pf_launch env Q7WIT_SOLVE="$WORK/solve" bash ./scripts/d5_04_q7_witnesses_gate.sh
  tr12_pf_launch bash ./scripts/q7ranks_parse_gate.sh
  tr12_pf_launch bash ./scripts/q2_witness_gate.sh
  tr12_pf_launch env Q422_SOLVE="$WORK/solve" bash ./scripts/q422_ratio_columns_gate.sh
  tr12_pf_launch bash ./scripts/n3_measured_nulls_gate.sh
  tr12_pf_launch env Q314_SOLVE="$WORK/solve" bash ./scripts/q314_mod48_gate.sh
  tr12_pf_launch bash ./scripts/q433_xa_cert_gate.sh
  tr12_pf_launch bash ./scripts/tr8_merge_pool_integrity_gate.sh
  tr12_pf_launch env SOLVE="$WORK/solve" bash ./scripts/kc_writer_devfull_gate.sh
  tr12_pf_launch env Q7WIT_SOLVE="$WORK/solve" bash ./scripts/d5_03_ls_w0_exact_gate.sh
  tr12_pf_launch env Q7WIT_SOLVE="$WORK/solve" bash ./scripts/d5_02_q8_chi2_gallery_gate.sh
  tr12_pf_launch bash ./scripts/q3_reader_exactness_gate.sh
  tr12_pf_launch bash ./scripts/xa_exact_verdict_gate.sh
  tr12_pf_launch bash ./scripts/a2_slot_verdict_gate.sh
  tr12_pf_launch bash ./scripts/d5_01_q1c_skip_gate.sh
  tr12_pf_launch bash ./scripts/a5_orbit_membership_gate.sh
  return 0
}
