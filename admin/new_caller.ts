// f/vent/new_caller: makes a vent API key. The key is shown once, in this run's
// result: copy it to the caller; vent keeps only its SHA-256.
// Source: ~/remote/vent-api/admin/new_caller.ts.
import { call, options } from "/f/vent/client.ts";

/**
 * @param name letters, digits, `.`, `_`, `-` and `@`
 * @param grants endpoint globs, such as `funds/*`, or `*` for every endpoint
 * @param budget credits a calendar month (UTC); 0 leaves it unlimited
 * @param rate requests per time, such as 60/m (s, m, h or d)
 * @param timeout how long one run may take, such as 30s
 * @param scan bytes one run may read, such as 10GiB
 * @param rows rows one answer may hold; 0 leaves the server's
 * @param sql whether it may send its own SQL to /v1/sql
 */
export async function main(name: string, grants: string[] = ["*"], budget: number = 0, rate: string = "", timeout: string = "", scan: string = "", rows: number = 0, sql: boolean = false) {
  const opts = options({ budget: budget || undefined, rate, timeout, scan, rows: rows || undefined, sql: sql || undefined });
  const r = await call("POST", "/v1/callers", { name, grants, options: opts });
  return { name: r.name, key: r.key, note: "Shown once: give this key to the caller now. It goes in `Authorization: Bearer <key>`." };
}
