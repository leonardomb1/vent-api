// f/vent/client: calls the vent admin API (vent http --admin-listen) from Windmill.
// The API listens on the windmill_default gateway (172.23.0.1:59470, VENT_ADMIN in
// ~/remote/vent-api/deploy/systemd); its bearer token is the secret f/vent/admin_token.
// Source: ~/remote/vent-api/admin/client.ts.
import * as wmill from "windmill-client";

const BASE = "http://172.23.0.1:59470";

export async function call(method: string, path: string, body?: unknown): Promise<any> {
  const token = await wmill.getVariable("f/vent/admin_token");
  const r = await fetch(BASE + path, {
    method,
    headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await r.text();
  const data = text ? JSON.parse(text) : {};
  if (!r.ok) throw new Error(`${r.status}: ${data.error ?? text}`);
  return data;
}

/// An options object for the API from form fields: an empty string leaves an
/// option as it is, "none" takes it off.
export function options(fields: Record<string, string | number | boolean | undefined>): Record<string, unknown> {
  const out: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(fields)) {
    if (v === undefined || v === "") continue;
    out[k] = v === "none" ? null : v;
  }
  return out;
}

export async function main() {
  return await call("GET", "/healthz");
}
