# vent-api

The public data API at vent.greencrest.com.br: its endpoints and how it is run.
The server is [vent](https://github.com/leonardomb1/vent), the engine is
[basalt](https://github.com/leonardomb1/basalt), and the data comes from the
pipelines in [vent-data](https://github.com/leonardomb1/vent-data), through
snapshots on Cloudflare R2.

- `queries/`: one SQL file per endpoint, served at `/v1/q/<path>` and through MCP.
  An edited file is served within 10 seconds.
- `sql/prelude.sql`: the tables `/v1/sql` and the MCP `sql` tool can read. Made by
  `python3 -I ../vent-data/catalog/prelude.py sql/prelude.sql`; needs a restart.
- `admin/`: the Windmill scripts `f/vent/*` that list, make, change and revoke keys.
- `deploy/`: how it runs. `restart.sh` restarts the two vents one at a time,
  `systemd/` holds their unit and options, `caddy/` the proxy, `cloudflared/` the
  tunnel and `grafana/` the dashboard.
- `tools/`: `try.sh` runs an endpoint file without the server; the others time
  endpoints, put load on them and try the MCP tools.

Not in git, and needed to run it:

- `bin/vent`: `vent-x86_64-linux` of a [vent release](https://github.com/leonardomb1/vent/releases), now v0.4.0 (or newer, for `--cache-shared`). `~/bin/basalt` is also needed.
- `secrets/` (mode 700): `reader.env` (R2 read-only keys), `keys.txt` (callers and
  their budgets), `admin.token`, `cloudflared.token`, `valkey.password` and
  `valkey.acl` (made by `deploy/valkey/setup.sh`), and the callers' own keys.
- `usage/` (what each caller has spent) and `logs/`.

Requests go Cloudflare tunnel → Caddy on 127.0.0.1:50205 → vent on 50203 and
50204, which share their answers through a Valkey on 127.0.0.1:56379 and go on without
it when it is down. All of them start on boot: the vents as systemd user services, the
others as Docker containers.

    deploy/restart.sh
    deploy/caddy/run.sh
    deploy/cloudflared/run.sh
    deploy/valkey/setup.sh
    systemctl --user status 'vent@*'

How to change things here: [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

The code is MIT ([LICENSE](LICENSE)). The data is not covered by it: each dataset keeps its
publisher's licence, listed in vent-data's
[catalog](https://github.com/leonardomb1/vent-data/blob/main/catalog/datasets.csv). Some ask for credit, some for
derived data to be shared alike, and some allow no commercial use.
