#!/usr/bin/env bash
# Starts the Caddy in front of the vent API as the container vent-caddy,
# on the host network (it binds 127.0.0.1:50205 and reaches the two vents on
# 127.0.0.1:50203 and :50204). It comes back after a reboot.
# Stop it with: docker rm -f vent-caddy.
set -euo pipefail
cd "$(dirname "$0")"

docker rm -f vent-caddy >/dev/null 2>&1 || true

docker run -d --name vent-caddy --network host --restart unless-stopped \
  -v "$PWD/Caddyfile:/etc/caddy/Caddyfile:ro" \
  -v "$(realpath ../../logs/caddy):/logs" \
  --log-opt max-size=10m --log-opt max-file=3 \
  --entrypoint caddy greencrest-caddy:latest \
  run --config /etc/caddy/Caddyfile --adapter caddyfile
