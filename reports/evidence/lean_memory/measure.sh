#!/bin/bash
# How much memory `lean KingWen.lean` and `lean Automorphism.lean` need (backlog Q-1357).
#
# Each run is `cd lean && /usr/bin/time -v lean <File>.lean`, one at a time. The first run of a file has no memory
# cap. The others run inside `systemd-run --scope -p MemoryMax=<cap> -p MemorySwapMax=0`, so the kernel kills the
# run when the memory charged to it would pass the cap, and it cannot swap.
#
# Usage: measure.sh <lean directory of a clone> <output directory> <File.lean> <cap> [<cap> ...]
#   a cap is `none` or a systemd size such as 7200M or 8G (M and G are MiB and GiB)
# Needs: lean on PATH (the toolchain pinned in lean/lean-toolchain), /usr/bin/time, systemd-run, sudo.
# Each run appends one RUN line to <output directory>/summary.txt:
#   rc           exit status of the whole command (0 = lean ended with 0; 143 = stopped after the kill)
#   exit_status  lean's own exit status as /usr/bin/time printed it (NA when the run was killed)
#   max_rss_kB   "Maximum resident set size" from /usr/bin/time, in units of 1024 bytes
#   axioms_lines the number of `#print axioms` reports in lean's output
set -u
LEANDIR=$1; L=$2; f=$3; shift 3
mkdir -p "$L"; S=$L/summary.txt
cd "$LEANDIR" || exit 2
if [ ! -s "$S" ]; then
  { echo "start $(date -u +%FT%TZ) head=$(git rev-parse HEAD)"; echo "nproc=$(nproc)"; echo "--- free -m"; free -m
    echo "--- swapon --show (empty = no swap)"; swapon --show; echo "--- end swapon"
    echo "MemTotal_kB=$(awk '/^MemTotal/{print $2}' /proc/meminfo)"; echo "lean: $(lean --version)"
    echo "systemd: $(systemctl --version | head -1)"; sha256sum KingWen.lean Automorphism.lean lean-toolchain; } >> "$S" 2>&1
fi
for cap in "$@"; do
  tag=${f%.lean}_$cap; s=$(date +%s)
  if [ "$cap" = none ]; then
    timeout 3000 /usr/bin/time -v -o "$L/time_$tag.txt" lean "$f" > "$L/out_$tag.txt" 2>&1; rc=$?
  else
    sudo timeout 3000 systemd-run --scope -q -p MemoryMax="$cap" -p MemorySwapMax=0 --uid="$(id -u)" --gid="$(id -g)" \
      -E HOME="$HOME" -E PATH="$PATH" /usr/bin/time -v -o "$L/time_$tag.txt" lean "$f" > "$L/out_$tag.txt" 2>&1; rc=$?
  fi
  rss=$(awk -F: '/Maximum resident set size/{gsub(/ /,"",$2); print $2}' "$L/time_$tag.txt" 2>/dev/null)
  wall=$(awk '/Elapsed \(wall clock\)/{print $NF}' "$L/time_$tag.txt" 2>/dev/null)
  est=$(awk -F: '/Exit status/{gsub(/ /,"",$2); print $2}' "$L/time_$tag.txt" 2>/dev/null)
  echo "RUN file=$f cap=$cap rc=$rc exit_status=${est:-NA}  wall=${wall:-NA} secs=$(( $(date +%s)-s )) max_rss_kB=${rss:-NA} out_lines=$(wc -l < "$L/out_$tag.txt") axioms_lines=$(grep -c "depends on axioms\|does not depend on any axioms" "$L/out_$tag.txt") oom_kills_since_boot=$(sudo dmesg | grep -c 'Killed process')" >> "$S"
done
