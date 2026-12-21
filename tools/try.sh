#!/usr/bin/env bash
# Runs endpoint files with basalt directly, their PARAMs at their defaults, with
# the R2 reader's keys, and shows the first rows or the error of each.
#   try.sh queries/brazil/*.sql
set -uo pipefail
cd "$(dirname "$0")/.."
set -a
. secrets/reader.env
set +a
for f in "$@"; do
  echo "######## $f"
  s=$(date +%s%N)
  ~/bin/basalt run "$f" 2>&1 | head -"${ROWS:-8}" | cut -c1-"${COLS:-220}"
  echo "   ($(( ($(date +%s%N) - s) / 1000000 )) ms)"
done
