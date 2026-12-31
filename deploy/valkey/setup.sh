#!/usr/bin/env bash
# Starts the cache the vents share. The first run makes its password, in
# secrets/valkey.password for vent and, hashed, in secrets/valkey.acl for Valkey, whose
# only user may read and store vent's keys and nothing else.
set -euo pipefail
cd "$(dirname "$0")/../.."
umask 077
if [ ! -s secrets/valkey.password ]; then
  openssl rand -hex 32 > secrets/valkey.password
  hash=$(tr -d '\n' < secrets/valkey.password | sha256sum | cut -d' ' -f1)
  printf 'user default off\nuser vent on #%s ~vent:* resetchannels -@all +get +set +select +ping\n' "$hash" > secrets/valkey.acl
fi
docker compose -f deploy/valkey/docker-compose.yml up -d
