// f/vent/revoke_caller: revokes a vent API key: from the next request on, it gets 401.
// Source: ~/remote/vent-api/admin/revoke_caller.ts.
import { call } from "/f/vent/client.ts";

/**
 * @param name the key to revoke, as f/vent/callers lists it
 * @param confirm tick to revoke it; nothing happens otherwise
 */
export async function main(name: string, confirm: boolean = false) {
  if (!confirm) return { revoked: false, note: "Tick confirm to revoke the key." };
  await call("DELETE", `/v1/callers/${encodeURIComponent(name)}`);
  return { revoked: true, name };
}
