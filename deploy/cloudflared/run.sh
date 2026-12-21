#!/usr/bin/env bash
# Starts one connector (replica) of the Cloudflare tunnel `vent`, which carries
# only vent.greencrest.com.br, separate from the production tunnel: container
# vent-cloudflared-N, post-quantum to the edge like production's, its token read
# from secrets/cloudflared.token (one line, mode 600). The tunnel's route sends the name to
# http://127.0.0.1:50205 on every connector, here vent-caddy's tunnel
# listener, so it runs on the host network. It comes back
# after a reboot. Stop it with: docker rm -f vent-cloudflared-N.
#   run.sh [N]    (1)
set -euo pipefail
cd "$(dirname "$0")"

n=${1:-1}
token=$(realpath ../../secrets/cloudflared.token)
[ -s "$token" ] || { echo "no token in $token" >&2; exit 1; }
chmod 600 "$token"
docker rm -f "vent-cloudflared-$n" >/dev/null 2>&1 || true
docker run -d --name "vent-cloudflared-$n" --network host --restart unless-stopped --user "$(id -u):$(id -g)" \
  -v "$token:/token:ro" \
  --log-opt max-size=10m --log-opt max-file=3 \
  cloudflare/cloudflared:2026.12.0 \
  tunnel --no-autoupdate --metrics "127.0.0.1:$((20240 + n))" run --post-quantum --token-file /token
