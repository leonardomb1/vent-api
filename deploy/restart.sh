#!/usr/bin/env bash
# Installs the systemd units and restarts the two vents one at a time, waiting
# for each to answer /healthz before the next, so the API stays up. Needed after
# a new bin/vent, a new sql/prelude.sql or a change of options; an edited file in
# queries/ or secrets/keys.txt is picked up by itself.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p ~/.config/systemd/user
ln -sf "$PWD/deploy/systemd/vent@.service" ~/.config/systemd/user/vent@.service
systemctl --user daemon-reload
for port in 50204 50203; do
  systemctl --user enable "vent@$port" 2>/dev/null
  systemctl --user restart "vent@$port"
  for _ in $(seq 60); do
    curl -fsS -m 2 -o /dev/null "http://127.0.0.1:$port/healthz" 2>/dev/null && { echo "vent@$port is up"; continue 2; }
    sleep 1
  done
  echo "vent@$port did not come up; see: journalctl --user -u vent@$port" >&2
  exit 1
done
