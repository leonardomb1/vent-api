#!/usr/bin/env bash
# Times RUNS (4) downloads of one URL, each on a new connection, and prints
# bytes, seconds and MB/s (10^6 bytes) of each, the first warming kernels and
# caches.
#   mbps.sh URL KEY [Accept-Encoding]    (identity)
set -euo pipefail
url=$1
key=$2
enc=${3:-identity}
for i in $(seq "${RUNS:-4}"); do
  curl -sS -k -o /dev/null -H "Authorization: Bearer $key" -H "Accept-Encoding: $enc" \
    -w '%{size_download} %{time_total} %{time_starttransfer}\n' "$url" |
    awk -v enc="$enc" '{ printf "  %-8s %10d bytes %7.3f s (first byte %6.3f s) %8.1f MB/s\n", enc, $1, $2, $3, $1 / $2 / 1e6 }'
done
