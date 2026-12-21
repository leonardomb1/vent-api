"""Writes vent's Grafana dashboard (the first argument): the vents' traffic,
cost and callers' budgets, from the Prometheus job `vent`. Grafana provisions it
from /opt/monitoring/grafana/dashboards. Colours are the dataviz reference
palette's dark-mode slots, in fixed order; status thresholds carry their label in
the panel title. Run with python3 -I."""

import json
import sys

DS = {"type": "prometheus", "uid": "prometheus"}
SLOTS = ["#338ced", "#e76624", "#00a888", "#d28e05", "#e24d8b", "#0aac23", "#9887ef", "#eb6263"]
GOOD, WARN, CRIT = "#0aac23", "#d28e05", "#eb6263"

panels = []
y = 0


def stat(title, expr, unit, x, w, desc, thresholds=None):
    steps = thresholds or [{"color": SLOTS[0], "value": None}]
    panels.append({
        "type": "stat", "title": title, "description": desc, "datasource": DS,
        "gridPos": {"x": x, "y": y, "w": w, "h": 4},
        "targets": [{"refId": "A", "expr": expr, "datasource": DS}],
        "fieldConfig": {"defaults": {"unit": unit, "decimals": 2, "color": {"mode": "thresholds"},
                                     "thresholds": {"mode": "absolute", "steps": steps}}, "overrides": []},
        "options": {"reduceOptions": {"calcs": ["lastNotNull"]}, "colorMode": "value", "graphMode": "area", "textMode": "value"},
    })


def series(title, exprs, unit, x, w, desc, h=8, stack=False):
    panels.append({
        "type": "timeseries", "title": title, "description": desc, "datasource": DS,
        "gridPos": {"x": x, "y": y, "w": w, "h": h},
        "targets": [{"refId": chr(65 + i), "expr": e, "legendFormat": lf, "datasource": DS} for i, (e, lf) in enumerate(exprs)],
        "fieldConfig": {"defaults": {"unit": unit, "color": {"mode": "palette-classic-by-name"},
                                     "custom": {"lineWidth": 2, "fillOpacity": 0 if not stack else 60, "pointSize": 8,
                                                "showPoints": "never", "stacking": {"mode": "normal" if stack else "none"},
                                                "gradientMode": "none", "axisSoftMin": 0}},
                        "overrides": []},
        "options": {"legend": {"displayMode": "list", "placement": "bottom", "showLegend": True},
                    "tooltip": {"mode": "multi", "sort": "desc"}},
    })


stat("Requests / s", "sum(rate(vent_requests_total[5m]))", "reqps", 0, 6, "Requests answered by both vents, any status, over 5 minutes.")
stat("5xx share (warn 1%, critical 5%)", "(sum(rate(vent_requests_total{code=~\"5..\"}[5m])) or vector(0)) / clamp_min(sum(rate(vent_requests_total[5m])), 1e-9)", "percentunit", 6, 6,
     "Share of answers that were server errors.", [{"color": GOOD, "value": None}, {"color": WARN, "value": 0.01}, {"color": CRIT, "value": 0.05}])
stat("p95 latency", "histogram_quantile(0.95, sum by (le) (rate(vent_request_duration_seconds_bucket[5m])))", "s", 12, 6, "Time from a request's head to its answer, 95th percentile.")
stat("Refused for budget or rate, 24 h", "sum(increase(vent_caller_refused_total[24h])) or vector(0)", "short", 18, 6, "Requests turned away with 429 in the last day.")
y += 4

panels.append({
    "type": "bargauge", "title": "Budget used this month, by key (warn 80%, critical 100%)",
    "description": "Credits each key with a budget spent this calendar month (UTC) on every vent, against its budget. Both vents report the same month, so the max is taken.",
    "datasource": DS, "gridPos": {"x": 0, "y": y, "w": 8, "h": 8},
    "targets": [{"refId": "A", "expr": "100 * max by (caller) (vent_caller_month_credits) / max by (caller) (vent_caller_budget_credits)", "legendFormat": "{{caller}}", "datasource": DS, "instant": True}],
    "fieldConfig": {"defaults": {"unit": "percent", "min": 0, "max": 100, "decimals": 1, "color": {"mode": "thresholds"},
                                 "thresholds": {"mode": "absolute", "steps": [{"color": SLOTS[0], "value": None}, {"color": WARN, "value": 80}, {"color": CRIT, "value": 100}]}},
                    "overrides": []},
    "options": {"orientation": "horizontal", "displayMode": "basic", "showUnfilled": True, "valueMode": "text", "reduceOptions": {"calcs": ["lastNotNull"]}},
})
series("Credits spent this month, by key", [("max by (caller) (vent_caller_month_credits)", "{{caller}}")], "short", 8, 16,
       "Running total for the calendar month (UTC), every vent counted; it starts again at 0 on the 1st.")
y += 8
series("Requests by key", [("sum by (caller) (rate(vent_caller_requests_total[5m]))", "{{caller}} let through"),
                           ("sum by (caller) (rate(vent_caller_refused_total[5m]))", "{{caller}} refused")], "reqps", 0, 12,
       "Requests each key made, both vents together.")
series("Requests by endpoint, top 8", [("topk(8, sum by (endpoint) (rate(vent_requests_total[5m])))", "{{endpoint}}")], "reqps", 12, 12,
       "The busiest endpoints; /v1/sql counts as endpoint sql.")
y += 8
series("Kernel CPU by endpoint, top 8", [("topk(8, sum by (endpoint) (rate(vent_kernel_cpu_seconds_total[5m])))", "{{endpoint}}")], "s", 0, 12,
       "CPU seconds per second the kernels spent on each endpoint's runs.")
series("Bytes read by endpoint, top 8", [("topk(8, sum by (endpoint) (rate(vent_read_bytes_total[5m])))", "{{endpoint}}")], "Bps", 12, 12,
       "What runs read from R2 and files; a sorted snapshot keeps this low.")
y += 8

for i, p in enumerate(panels):
    p["id"] = i + 1
dash = {
    "uid": "vent", "title": "vent API", "tags": ["vent"], "timezone": "utc", "schemaVersion": 39,
    "refresh": "1m", "time": {"from": "now-24h", "to": "now"}, "editable": True, "panels": panels,
}
with open(sys.argv[1], "w") as f:
    json.dump(dash, f, indent=1)
print(f"{len(panels)} panels -> {sys.argv[1]}")
