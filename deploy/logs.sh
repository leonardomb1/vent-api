#!/usr/bin/env bash
# Keeps the vents' request logs six months, as the website's privacy policy says:
# they hold callers' IP addresses. Run daily by vent-logs.timer. Each log is set
# aside under its date, the vent told to reopen it, and what is past 183 days
# deleted. Caddy's own logs are kept as long by its roll_keep_for.
#   logs.sh [folder]    (../logs; another is only for trying it, and signals nothing)
set -euo pipefail
cd "$(dirname "$0")/.."
folder=${1:-logs}
day=$(date -u -d yesterday +%F)
for port in 50203 50204; do
  log="$folder/vent-$port.log"
  [ -s "$log" ] && [ ! -e "$folder/vent-$port.$day.log" ] || continue
  mv "$log" "$folder/vent-$port.$day.log"
  [ $# -gt 0 ] || systemctl --user kill -s HUP --kill-whom=main "vent@$port"
done
find "$folder" -maxdepth 1 -name 'vent-*.log*' -mtime +183 -delete
