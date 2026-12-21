// f/vent/callers: every vent API key, its grants and limits, and what it spent this month.
// Source: ~/remote/vent-api/admin/callers.ts.
import { call } from "/f/vent/client.ts";

export async function main() {
  const r = await call("GET", "/v1/callers");
  return r.callers.map((c: any) => ({
    name: c.name,
    kind: c.kind,
    grants: c.grants.join(", "),
    budget: c.options.budget ?? "",
    rate: c.options.rate ?? "",
    timeout: c.options.timeout ?? "",
    scan: c.options.scan ?? "",
    rows: c.options.rows ?? "",
    sql: c.options.sql ?? "no",
    month: r.month,
    credits: Math.round(c.month.credits * 1000) / 1000,
    budget_used: c.options.budget ? `${Math.round((100 * c.month.credits) / Number(c.options.budget))}%` : "",
    requests: c.month.requests,
    refused: c.month.refused,
  }));
}
