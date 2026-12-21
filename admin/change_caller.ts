// f/vent/change_caller: changes a vent API key's grants or limits. A field left
// empty stays as it is; "none" takes that limit off.
// Source: ~/remote/vent-api/admin/change_caller.ts.
import { call, options } from "/f/vent/client.ts";

/**
 * @param name the key to change, as f/vent/callers lists it
 * @param grants endpoint globs to replace its grants with; empty keeps them
 * @param budget credits a calendar month (UTC), or none
 * @param rate requests per time, such as 60/m, or none
 * @param timeout how long one run may take, such as 30s, or none
 * @param scan bytes one run may read, such as 10GiB, or none
 * @param rows rows one answer may hold, or none
 * @param sql yes or no: whether it may send its own SQL
 */
export async function main(name: string, grants: string[] = [], budget: string = "", rate: string = "", timeout: string = "", scan: string = "", rows: string = "", sql: string = "") {
  const opts = options({ budget, rate, timeout, scan, rows, sql });
  const body: Record<string, unknown> = { options: opts };
  if (grants.length > 0) body.grants = grants;
  return await call("PATCH", `/v1/callers/${encodeURIComponent(name)}`, body);
}
