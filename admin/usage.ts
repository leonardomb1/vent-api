// f/vent/usage: what vent API keys used by UTC day, both vents together.
// Source: ~/remote/vent-api/admin/usage.ts.
import { call } from "/f/vent/client.ts";

/**
 * @param caller one key's name; empty for every key
 * @param from first day, YYYY-MM-DD; empty for the 1st of this month
 * @param to last day, YYYY-MM-DD; empty for today
 */
export async function main(caller: string = "", from: string = "", to: string = "") {
  const q = new URLSearchParams();
  if (caller) q.set("caller", caller);
  if (from) q.set("from", from);
  if (to) q.set("to", to);
  const r = await call("GET", `/v1/usage?${q}`);
  return r.days.map((d: any) => ({
    day: d.day,
    caller: d.caller,
    requests: d.usage.requests,
    refused: d.usage.refused,
    credits: Math.round(d.usage.credits * 1000) / 1000,
    cpu_s: d.usage.cpu_ms / 1000,
    read_mib: Math.round(d.usage.read_bytes / 1048576),
    out_mib: Math.round((d.usage.out_bytes / 1048576) * 10) / 10,
    rows: d.usage.rows,
  }));
}
