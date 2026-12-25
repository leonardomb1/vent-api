"""Writes vent's Grafana dashboard (the first argument) from the Prometheus jobs
`vent`, `cloudflared` and `node`: service levels, the Cloudflare tunnel, traffic
and errors, latency, every endpoint, capacity, cache and cost, the local copies, callers and
budgets, the vent processes and the host.
Grafana provisions it from /opt/monitoring/grafana/dashboards.
Run with python3 -I.

Two things about vent's metrics shape every query here:

- Caddy asks each vent for /healthz every second, and vent counts that under
  `endpoint=""` with every other request that names no endpoint. Traffic and
  latency therefore read named endpoints only (`$endpoint`'s All is `.+`). MCP
  protocol calls also name none, so they are missing from the request panels;
  the queries they run are in the cost, kernel and caller ones.
- vent leaves a counter out until it has counted something, so a series appears
  at 1 and increase() never sees that first event. `inc` adds it back. The
  tunnel's answers by code do the same; its other counters start at 0.

Colours: blue for the data, one hue in three steps for percentiles, the
categorical slots in their fixed order for named series, and the status colours
only for states, always with a label. A caller not in CALLERS takes a colour from
Grafana's colour-blind palette, which may differ from chart to chart."""

import json
import sys

AVAILABILITY = 0.995
FAST_SHARE = 0.95
FAST_SECONDS = "2.5"

DS = {"type": "prometheus", "uid": "prometheus"}
BLUE, ORANGE, AQUA, YELLOW, MAGENTA = "#338ced", "#e76624", "#00a888", "#d28e05", "#e24d8b"
STEPS = ["#84b9f3", "#338ced", "#1b64be"]
GOOD, WARN, CRIT, GREY = "#0aac23", "#fbb315", "#dc3c3d", "#9c9c9c"

VENT = 'job="vent",instance=~"$vent"'
EP = VENT + ',endpoint=~"$endpoint"'
ANY = VENT + ',endpoint!=""'
CALLER = VENT + ',caller=~"$caller"'
TUNNEL = 'job="cloudflared"'
RANGE = ("$__range", "$__range_s")
BAR = ("$__interval", "$__interval_ms / 1000")
RATE = ("$__rate_interval", "$__rate_interval_ms / 1000")
VENT_NAMES = {"172.21.0.1:59464": "vent 50203", "172.21.0.1:59465": "vent 50204"}
CALLERS = [("tester", BLUE), ("colleague", ORANGE)]

panels = []
cursor = {"x": 0, "y": 0, "h": 0}


def inc(metric, sel, window, source=VENT):
    """What a counter grew by over the window, first event included: increase(),
    plus the first value of each series that was not there when the window opened.
    A series only counts as new if its process, one of `source`, was being read
    then, or has started since, so a gap in the scrapes is not taken for traffic."""
    w, seconds = window
    s = f"{metric}{{{sel}}}"
    seen = f'((up{{{source}}} offset {w}) == 1 or process_start_time_seconds{{{source}}} > time() - {seconds} - 60)'
    first = f"((min_over_time({s}[{w}]) unless {s} offset {w}) and on(instance) {seen})"
    return f'(label_replace(increase({s}[{w}]), "part", "grown", "", "") or label_replace({first}, "part", "first", "", ""))'


def total(metric, sel, window, by="", source=VENT):
    return f"sum{f' by ({by})' if by else ''} ({inc(metric, sel, window, source)})"


def ratio(part, whole, by=""):
    """part / whole, 0 rather than nothing where only the part is missing."""
    match = f"on({by}) " if by else ""
    return f"(({part}) or {match}0 * ({whole})) / {match}({whole})"


def quantile(q, sel, window, metric="vent_request_duration_seconds", by=""):
    labels = f"le, {by}" if by else "le"
    return f"histogram_quantile({q}, {total(metric + '_bucket', sel, window, labels)})"


def failed_share(window):
    return ratio(total("vent_requests_total", EP + ',code=~"5.."', window), total("vent_requests_total", EP, window))


def fast_share(window):
    sel = EP + ',endpoint!="sql"'
    return ratio(total("vent_request_duration_seconds_bucket", sel + f',le="{FAST_SECONDS}"', window),
                 total("vent_request_duration_seconds_count", sel, window))


def target(expr, legend="", ref="A", **more):
    return {"refId": ref, "expr": expr, "legendFormat": legend, "datasource": DS, **more}


def steps(*pairs):
    return {"mode": "absolute", "steps": [{"color": c, "value": v} for c, v in pairs]}


def place(w, h):
    if cursor["x"] + w > 24:
        cursor.update(x=0, y=cursor["y"] + cursor["h"], h=0)
    pos = {"x": cursor["x"], "y": cursor["y"], "w": w, "h": h}
    cursor.update(x=cursor["x"] + w, h=max(cursor["h"], h))
    return pos


def add(kind, title, desc, w, h, targets, defaults, options, overrides=(), **more):
    panels.append({"type": kind, "title": title, "description": desc, "datasource": DS, "gridPos": place(w, h),
                   "targets": targets, "options": options,
                   "fieldConfig": {"defaults": defaults, "overrides": list(overrides)}, **more})


def row(title):
    cursor.update(x=0, y=cursor["y"] + cursor["h"], h=0)
    panels.append({"type": "row", "title": title, "collapsed": False, "panels": [], "gridPos": {"x": 0, "y": cursor["y"], "w": 24, "h": 1}})
    cursor.update(y=cursor["y"] + 1)


def by_name(name, **props):
    return {"matcher": {"id": "byName", "options": name}, "properties": [{"id": k, "value": v} for k, v in props.items()]}


def coloured(names_colours):
    return [by_name(n, color={"mode": "fixed", "fixedColor": c}) for n, c in names_colours]


def named_vents():
    return [{"id": "renameByRegex", "options": {"regex": f"(.*){k}(.*)", "renamePattern": f"$1{v}$2"}} for k, v in VENT_NAMES.items()]


def stat(title, desc, expr, unit, w=6, thresholds=None, decimals=None, none="0", h=3):
    d = {"unit": unit, "noValue": none, "color": {"mode": "thresholds"}, "thresholds": thresholds or steps((BLUE, None))}
    if decimals is not None:
        d["decimals"] = decimals
    add("stat", title, desc, w, h, [target(expr, instant=True, range=False)], d,
        {"reduceOptions": {"calcs": ["lastNotNull"]}, "colorMode": "value", "graphMode": "none", "textMode": "value", "justifyMode": "center"})


def lines(title, desc, exprs, unit, w=12, h=8, colours=(), limit=None, limit_colour=WARN, top=None, soft_top=None, log=False, by_vent=False, step="1m", points=200):
    custom = {"lineWidth": 2, "fillOpacity": 0, "pointSize": 5, "showPoints": "auto", "spanNulls": False, "axisSoftMin": 0}
    if soft_top is not None:
        custom["axisSoftMax"] = soft_top
    d = {"unit": unit, "min": 0, "noValue": "Nothing in this range", "custom": custom,
         "color": {"mode": "palette-colorblind"} if len(exprs) > 1 or "{{" in exprs[0][1] else {"mode": "fixed", "fixedColor": BLUE}}
    if log:
        custom.update(scaleDistribution={"type": "log", "log": 10}, axisGridShow=False)
        del d["min"], custom["axisSoftMin"]
    if top is not None:
        d["max"] = top
    if limit is not None:
        custom["thresholdsStyle"] = {"mode": "line"}
        d["thresholds"] = steps(("transparent", None), (limit_colour, limit))
    more = {"transformations": named_vents()} if by_vent else {}
    add("timeseries", title, desc, w, h, [target(e, l, chr(65 + i)) for i, (e, l) in enumerate(exprs)], d,
        {"legend": {"displayMode": "list", "placement": "bottom", "showLegend": len(exprs) > 1 or "{{" in exprs[0][1]},
         "tooltip": {"mode": "multi", "sort": "desc"}}, coloured(colours), interval=step, maxDataPoints=points, **more)


def bars(title, desc, exprs, unit, w=12, h=8, colours=(), step="2m", soft_top=None, none="Nothing in this range"):
    d = {"unit": unit, "min": 0, "decimals": 0 if unit == "short" else None, "noValue": none,
         "color": {"mode": "palette-colorblind"} if len(exprs) > 1 or "{{" in exprs[0][1] else {"mode": "fixed", "fixedColor": BLUE},
         "custom": {"drawStyle": "bars", "barAlignment": -1, "barWidthFactor": 0.8, "lineWidth": 0, "fillOpacity": 90, "showPoints": "never",
                    "stacking": {"mode": "normal", "group": "A"}, "axisSoftMin": 0}}
    if soft_top is not None:
        d["custom"]["axisSoftMax"] = soft_top
    add("timeseries", title, desc, w, h, [target(e, l, chr(65 + i)) for i, (e, l) in enumerate(exprs)], d,
        {"legend": {"displayMode": "list", "placement": "bottom", "showLegend": len(exprs) > 1 or "{{" in exprs[0][1]},
         "tooltip": {"mode": "multi", "sort": "desc", "hideZeros": True}}, coloured(colours), interval=step, maxDataPoints=96)


def ranking(title, desc, expr, unit, w=12, h=8):
    add("barchart", title, desc, w, h, [target(expr, "", instant=True, range=False, format="table")],
        {"unit": unit, "min": 0, "decimals": 0 if unit == "short" else None, "noValue": "Nothing in this range", "color": {"mode": "fixed", "fixedColor": BLUE},
         "custom": {"lineWidth": 0, "fillOpacity": 90, "axisGridShow": False, "axisPlacement": "auto"}},
        {"orientation": "horizontal", "xField": "endpoint", "showValue": "always", "barWidth": 0.6, "groupWidth": 0.7, "barRadius": 0.1, "stacking": "none",
         "legend": {"showLegend": False, "displayMode": "list", "placement": "bottom"}, "tooltip": {"mode": "single"}, "xTickLabelMaxLength": 32, "text": {"valueSize": 12}},
        [by_name("Value", **{"custom.axisPlacement": "hidden"})],
        transformations=[{"id": "organize", "options": {"excludeByName": {"Time": True}}}, {"id": "sortBy", "options": {"sort": [{"field": "Value", "desc": True}]}}])


def table(title, desc, columns, h, key, key_title, sort, overrides=(), w=24):
    """One row per `key`, one column per (title, expression, unit, more field settings)."""
    targets, renames, order, fields = [], {key: key_title}, {key: 0}, []
    for i, (name, expr, unit, more) in enumerate(columns):
        ref = chr(65 + i)
        targets.append(target(expr, "", ref, instant=True, range=False, format="table"))
        renames[f"Value #{ref}"], order[f"Value #{ref}"] = name, i + 1
        fields.append(by_name(name, unit=unit, **more))
    add("table", title, desc, w, h, targets,
        {"noValue": "–", "custom": {"align": "auto", "minWidth": 104}, "color": {"mode": "fixed", "fixedColor": BLUE}},
        {"showHeader": True, "cellHeight": "sm", "sortBy": [{"displayName": sort, "desc": True}]}, [*fields, *overrides],
        transformations=[{"id": "merge", "options": {}},
                         {"id": "organize", "options": {"excludeByName": {"Time": True}, "indexByName": order, "renameByName": renames}}])


def service_levels():
    pct = f"{AVAILABILITY:.1%}"
    stat("Tunnel connections", "Connections the tunnel holds to Cloudflare now, 4 for each connector. At 0 the public address is down, or the connector is not answering Prometheus.",
         f"sum(cloudflared_tunnel_ha_connections{{{TUNNEL}}}) or vector(0)", "none", w=5, thresholds=steps((CRIT, None), (WARN, 1), (GOOD, 4)))
    stat("Vents up", "Vents answering Prometheus now. One is enough to serve; with one down there is no spare.",
         f'sum(up{{{VENT}}})', "none", w=4, thresholds=steps((CRIT, None), (WARN, 1), (GOOD, 2)))
    stat(f"Availability (target {pct})", "Share of requests to endpoints, /v1/sql included, answered without a server error (5xx), over the dashboard's range. "
         "Requests that never reached a vent are not seen here; Answered in full, below, covers every request that reached the tunnel.",
         f"1 - ({failed_share(RANGE)})", "percentunit", decimals=2, none="No traffic", thresholds=steps((CRIT, None), (GOOD, AVAILABILITY)))
    stat("Error budget left", f"How much of the allowed server errors ({1 - AVAILABILITY:.1%} of requests) is unspent over the range. 100% is none spent, below 0% is a missed target.",
         f"1 - ({failed_share(RANGE)}) / {1 - AVAILABILITY:.4f}", "percentunit", w=5, decimals=0, none="No traffic", thresholds=steps((CRIT, None), (WARN, 0), (GOOD, 0.5)))
    stat("Requests", "Requests to endpoints, /v1/sql included, over the range. Caddy's health checks are left out.",
         total("vent_requests_total", EP, RANGE), "short", w=4, decimals=0)
    stat("p95 latency, endpoints", "95 in 100 requests to endpoints were answered within this time. /v1/sql is left out: its callers write their own queries.",
         quantile(0.95, EP + ',endpoint!="sql"', RANGE), "s", none="No traffic", decimals=2)
    stat(f"Within {FAST_SECONDS} s (target {FAST_SHARE:.0%})", f"Share of requests to endpoints answered within {FAST_SECONDS} s, /v1/sql left out.",
         fast_share(RANGE), "percentunit", decimals=1, none="No traffic", thresholds=steps((CRIT, None), (WARN, FAST_SHARE - 0.05), (GOOD, FAST_SHARE)))
    stat("Kernels at peak", "The most kernels seen running a query at once over the range, as a share of the limit. Read every 30 s, so short queries are missed. At 100% requests queue.",
         f'max_over_time((sum(vent_kernels{{{VENT},state="busy"}}) / sum(vent_kernels_limit{{{VENT}}}))[$__range:30s])', "percentunit", decimals=0,
         thresholds=steps((GOOD, None), (WARN, 0.7), (CRIT, 0.9)))
    stat("Refused, 429", "Requests turned away over the range because a caller had spent its budget or passed its rate.",
         f'{total("vent_caller_refused_total", CALLER, RANGE)} or vector(0)', "short", decimals=0, thresholds=steps((BLUE, None), (WARN, 1)))


def tunnel():
    row("Cloudflare tunnel, every request from outside (the filters do not apply)")
    count = lambda name, w, sel="": total(name, TUNNEL + sel, w, source=TUNNEL)
    answers = lambda code, w: count("cloudflared_tunnel_response_by_code", w, f',status_code=~"{code}"')
    cut = lambda w: count("cloudflared_tunnel_request_errors", w)
    stat("Answered in full", "Share of the requests the tunnel received over the range that got a whole answer other than a server error (5xx). MCP and wrong paths are included, "
         "and a request the caller gave up on counts against it. While the tunnel is disconnected nothing is counted, so read it with the connections.",
         f"1 - (({answers('5..', RANGE)} or vector(0)) + {cut(RANGE)}) / ({count('cloudflared_tunnel_total_requests', RANGE)} > 0)", "percentunit", decimals=2, none="No traffic",
         thresholds=steps((CRIT, None), (WARN, 0.95), (GOOD, AVAILABILITY)))
    stat("Cut short", "Requests over the range that ended without a whole answer: the caller gave up, or Caddy could not be reached. The tunnel counts the two together; its log says which it was.",
         cut(RANGE), "short", decimals=0, thresholds=steps((GOOD, None), (WARN, 1)))
    stat("Connections lost", "Connections to Cloudflare that closed over the range. The tunnel opens another by itself; many in a short time is a bad network.",
         count("quic_client_closed_connections", RANGE), "short", decimals=0, thresholds=steps((GOOD, None), (WARN, 5)))
    stat("Connector up for", "Time since the tunnel's connector last started.", f"time() - max(process_start_time_seconds{{{TUNNEL}}})", "s", none="Down")
    bars("Requests through the tunnel, by answer", "Everything that came in from outside in each bar's time, MCP included. Cut short is a request the caller gave up on, or that Caddy could not be reached for.",
         [(answers("[123]..", BAR), "Answered"), (answers("4..", BAR), "Client error, 4xx"), (answers("5..", BAR), "Server error, 5xx"), (cut(BAR), "Cut short")], "short",
         colours=[("Answered", BLUE), ("Client error, 4xx", WARN), ("Server error, 5xx", CRIT), ("Cut short", GREY)])
    lines("Connections to Cloudflare", "Connections held, 4 for each connector. Fewer than 4 for long is a network problem; a gap is a stopped connector.",
          [(f"sum(cloudflared_tunnel_ha_connections{{{TUNNEL}}})", "Connections")], "none", w=6, soft_top=5)
    lines("Round trip to Cloudflare", "Smoothed round-trip time of the fastest and the slowest connection to Cloudflare's edge. It adds to every request.",
          [(f"min(quic_client_smoothed_rtt{{{TUNNEL}}})", "Fastest"), (f"max(quic_client_smoothed_rtt{{{TUNNEL}}})", "Slowest")], "ms", w=6,
          colours=[("Fastest", BLUE), ("Slowest", ORANGE)], soft_top=20)


def traffic():
    row("Traffic and errors")
    bars("Requests by result", "Requests to endpoints in each bar's time, by the class of their answer.",
         [(total("vent_requests_total", EP + ',code=~"2..|other"', BAR), "Answered"),
          (total("vent_requests_total", EP + ',code=~"4.."', BAR), "Client error, 4xx"),
          (total("vent_requests_total", EP + ',code=~"5.."', BAR), "Server error, 5xx")], "short",
         colours=[("Answered", BLUE), ("Client error, 4xx", WARN), ("Server error, 5xx", CRIT)])
    kinds = [("Bad request, 400", EP, "400", BLUE), ("Not allowed, 401 403", EP, "401|403", ORANGE), ("Wrong path, 404 405", VENT + ',endpoint=""', "404|405", AQUA),
             ("Refused, 429", EP, "429", YELLOW), ("Other", EP, "40[4-9]|41.|42[0-8]|43.|499", MAGENTA)]
    bars("Client errors by kind", "Answers in the 400s in each bar's time. Wrong paths and methods name no endpoint, so they ignore that filter.",
         [(total("vent_requests_total", sel + f',code=~"{code}"', BAR), name) for name, sel, code, _ in kinds], "short", w=6, colours=[(k[0], k[3]) for k in kinds], soft_top=5)
    kinds = [("Query failed, 500", "500", BLUE), ("Kernel failed, 502", "502", ORANGE), ("Busy or unavailable, 503", "503", AQUA), ("Timed out, 504", "504", YELLOW), ("Other", "50[15]", MAGENTA)]
    bars("Server errors by kind", "Answers in the 500s in each bar's time: the ones that spend the error budget.",
         [(total("vent_requests_total", EP + f',code=~"{code}"', BAR), name) for name, code, _ in kinds], "short", w=6, colours=[(k[0], k[2]) for k in kinds], soft_top=5,
         none="No server errors in this range")
    lines("Error budget burn rate", "How fast server errors spend the budget: 1 spends exactly the budget, 14 for an hour spends 2% of a month's. The hour shows a sudden failure, the six hours a slow one. "
          "With little traffic a single error is a high rate.",
          [(f"({failed_share(('1h', '3600'))}) / {1 - AVAILABILITY:.4f}", "Last hour"), (f"({failed_share(('6h', '21600'))}) / {1 - AVAILABILITY:.4f}", "Last 6 hours")],
          "none", colours=[("Last hour", BLUE), ("Last 6 hours", ORANGE)], limit=1, limit_colour=CRIT, soft_top=2, step="5m")
    ranking("Busiest endpoints", "The 10 endpoints with the most requests over the range, whatever the endpoint filter.",
            f"topk(10, {total('vent_requests_total', ANY, RANGE, 'endpoint')} > 0)", "short")


def latency():
    row("Latency")
    lines("Latency percentiles, endpoints", f"Time from a request's head to its answer, /v1/sql left out. The line is the {FAST_SECONDS} s target for 95 in 100 requests.",
          [(quantile(q, EP + ',endpoint!="sql"', RATE), f"p{int(q * 100)}") for q in (0.5, 0.95, 0.99)], "s",
          colours=[(f"p{p}", c) for p, c in zip((50, 95, 99), STEPS)], limit=float(FAST_SECONDS), log=True, step="5m")
    lines("Latency percentiles, /v1/sql", "The same for callers' own SQL, which has no target: its cost is what they ask for. It ignores the endpoint filter.",
          [(quantile(q, VENT + ',endpoint="sql"', RATE), f"p{int(q * 100)}") for q in (0.5, 0.95, 0.99)], "s",
          colours=[(f"p{p}", c) for p, c in zip((50, 95, 99), STEPS)], log=True, step="5m")
    add("heatmap", "How long requests took", "Requests to endpoints, /v1/sql included, by how long they took. The lighter the cell, the more of them.", 12, 10,
        [target(total("vent_request_duration_seconds_bucket", EP, BAR, "le"), "{{le}}", format="heatmap")],
        {"custom": {"scaleDistribution": {"type": "linear"}}},
        {"calculate": False, "color": {"mode": "scheme", "scheme": "Blues", "steps": 64, "exponent": 0.5, "min": 0, "reverse": False},
         "cellGap": 2, "filterValues": {"le": 0.5}, "legend": {"show": True}, "rowsFrame": {"layout": "auto"},
         "tooltip": {"mode": "single", "yHistogram": True, "showColorScale": True}, "yAxis": {"unit": "s", "axisPlacement": "left"}},
        interval="5m", maxDataPoints=72)
    ranking("Slowest endpoints, p95", "The 10 endpoints with the highest 95th percentile over the range. With few requests it is close to the slowest one. The endpoint filter does not apply.",
            f"topk(10, {quantile(0.95, ANY, RANGE, by='endpoint')} > 0)", "s", h=10)


def endpoints():
    row("Endpoints")
    runs = total("vent_queue_wait_seconds_count", EP, RANGE, "endpoint")
    req = total("vent_requests_total", EP, RANGE, "endpoint")
    hits, misses = (total(f"vent_cache_{x}_total", EP, RANGE, "endpoint") for x in ("hits", "misses"))
    per_run = lambda metric: f"{total(metric, EP, RANGE, 'endpoint')} / on(endpoint) ({runs} > 0)"
    link = by_name("Endpoint", links=[{"title": "Show only this endpoint", "url": "/d/vent?${__url_time_range}&var-endpoint=${__value.text:percentencode}"}], **{"custom.width": 260})
    table("Every endpoint", "One row per endpoint with traffic over the range. Click a name to see the whole dashboard for it. "
          "Per run is per query run by a kernel, MCP calls included; answers from the cache run none.",
          [("Requests", f"{req} > 0", "short", {"decimals": 0}),
           ("4xx", total("vent_requests_total", EP + ',code=~"4.."', RANGE, "endpoint") + " > 0", "short", {"decimals": 0}),
           ("5xx", total("vent_requests_total", EP + ',code=~"5.."', RANGE, "endpoint") + " > 0", "short",
            {"decimals": 0, "custom.cellOptions": {"type": "color-text"}, "color": {"mode": "thresholds"}, "thresholds": steps((GREY, None), (CRIT, 1))}),
           ("p50", quantile(0.5, EP, RANGE, by="endpoint"), "s", {}),
           ("p95", quantile(0.95, EP, RANGE, by="endpoint"), "s", {}),
           ("From cache", f"({hits} or on(endpoint) 0 * {misses}) / on(endpoint) (({hits} or on(endpoint) 0 * {misses}) + on(endpoint) {misses})", "percentunit", {"decimals": 0}),
           ("CPU per run", per_run("vent_kernel_cpu_seconds_total"), "s", {}),
           ("Read per run", per_run("vent_read_bytes_total"), "bytes", {"decimals": 1}),
           ("Rows per run", per_run("vent_rows_total"), "short", {"decimals": 0}),
           ("CPU, total", f"{total('vent_kernel_cpu_seconds_total', EP, RANGE, 'endpoint')} > 0", "s",
            {"decimals": 1, "custom.cellOptions": {"type": "gauge", "mode": "basic", "valueDisplayMode": "text"}, "min": 0, "fieldMinMax": True, "custom.width": 240})],
          12, "endpoint", "Endpoint", "Requests", [link])


def capacity():
    row("Capacity")
    lines("Kernels", "Kernel processes alive and running a query, both vents together, against the most allowed. Idle ones are kept for 30 minutes.",
          [(f"sum(vent_kernels{{{VENT}}})", "Alive"), (f'sum(vent_kernels{{{VENT},state="busy"}})', "Running a query"), (f"sum(vent_kernels_limit{{{VENT}}})", "Limit")],
          "short", w=8, colours=[("Alive", BLUE), ("Running a query", ORANGE), ("Limit", GREY)])
    lines("Requests waiting for a kernel", "Requests queued now, read every 30 s. Anything but short spikes means the kernels, or an endpoint's own limit of 2 per vent, are too few.",
          [(f"sum(vent_queue_waiting{{{EP}}})", "Waiting")], "short", w=8, soft_top=5)
    lines("Wait for a kernel, p95", "Time requests spent before a kernel took them, starting one included.",
          [(quantile(0.95, EP, RATE, "vent_queue_wait_seconds"), "p95")], "s", w=8, step="5m")
    lines("Connections in use", "Connections being served against the slots of each vent. Past the slots, clients wait.",
          [(f"max(vent_connections_open{{{VENT}}})", "Fullest vent"), (f"min(vent_connection_slots{{{VENT}}})", "Slots of a vent")], "short", w=8,
          colours=[("Fullest vent", BLUE), ("Slots of a vent", GREY)])
    lines("Kernel memory", "Resident memory of each vent's kernels together, scan caches included (up to 512 MiB a kernel).",
          [(f"vent_kernels_resident_memory_bytes{{{VENT}}}", "{{instance}}")], "bytes", w=8, by_vent=True,
          colours=[("vent 50203", BLUE), ("vent 50204", ORANGE)])
    bars("Trouble: kernels lost, connections turned away", "Kernels found dead or killed, and connections refused at accept or dropped, in each bar's time. All should stay at zero.",
         [(f"sum(increase(vent_kernels_lost_total{{{EP}}}[$__interval]))", "Kernels lost"),
          (f"sum(increase(vent_connections_refused_total{{{VENT}}}[$__interval]))", "Connections refused"),
          (f"sum(increase(vent_connections_dropped_total{{{VENT}}}[$__interval]))", "Connections dropped")], "short", w=8,
         colours=[("Kernels lost", BLUE), ("Connections refused", ORANGE), ("Connections dropped", AQUA)], soft_top=5)


def cost():
    row("Cache and cost")
    share = lambda kind, w: ratio(total(f"vent_{kind}_hits_total", EP, w), f"({total(f'vent_{kind}_hits_total', EP, w)} or vector(0)) + {total(f'vent_{kind}_misses_total', EP, w)}")
    hour = ("1h", "3600")
    lines("Cache hits, last hour", "Over the hour before each point: the share of requests answered from the response cache (kept 60 s), and the share of file reads the kernels' scan cache served instead of R2.",
          [(share("cache", hour), "Response cache"), (share("scan_cache", hour), "Scan cache")], "percentunit", w=8, top=1, step="5m",
          colours=[("Response cache", BLUE), ("Scan cache", ORANGE)])
    bars("CPU spent on queries", "CPU seconds the kernels spent in each bar's time.",
         [(total("vent_kernel_cpu_seconds_total", EP + ',endpoint!="sql"', BAR), "Endpoints"), (total("vent_kernel_cpu_seconds_total", EP + ',endpoint="sql"', BAR), "/v1/sql")],
         "s", w=8, colours=[("Endpoints", BLUE), ("/v1/sql", ORANGE)])
    bars("Data read", "Bytes queries read from R2 and other sources in each bar's time.",
         [(total("vent_read_bytes_total", EP + ',endpoint!="sql"', BAR), "Endpoints"), (total("vent_read_bytes_total", EP + ',endpoint="sql"', BAR), "/v1/sql")],
         "bytes", w=8, colours=[("Endpoints", BLUE), ("/v1/sql", ORANGE)])
    ranking("Most CPU, by endpoint", "The 10 endpoints that cost the most CPU over the range, whatever the endpoint filter.",
            f"topk(10, {total('vent_kernel_cpu_seconds_total', ANY, RANGE, 'endpoint')} > 0)", "s")
    ranking("Most data read, by endpoint", "The 10 endpoints that read the most over the range. A high one is a candidate for a sorted or smaller snapshot. The endpoint filter does not apply.",
            f"topk(10, {total('vent_read_bytes_total', ANY, RANGE, 'endpoint')} > 0)", "bytes")


def copies():
    row("Local copies of the tables (materialized views)")
    view = "max by (view)"
    age = f"(time() - {view} (vent_store_checked_timestamp_seconds{{{VENT}}}))"
    limit = f"{view} (vent_store_limit_seconds{{{VENT}}})"
    off = "Not turned on"
    stat("Oldest check", "Of all copies, the one whose source was checked longest ago, as a share of the age it may have. Past 100% queries of it read R2 again.",
         f"max({age} / on(view) {limit})", "percentunit", w=5, decimals=0, none=off, thresholds=steps((GOOD, None), (WARN, 0.6), (CRIT, 1)))
    stat("Copies in trouble", "Views whose last refresh failed, found the source unreachable or had no room on the disk, on the vent that refreshes.",
         f'count(max by (view) (vent_store_view_outcome{{{VENT},outcome=~"failed|unreachable|skipped"}})) or 0 * count({limit})', "none", w=5, none=off, thresholds=steps((GOOD, None), (CRIT, 1)))
    stat("Reads from copies", "Share of the files and folders queries read over the range that came from this server's disk rather than R2.",
         ratio(total("vent_store_reads_total", VENT + ',from="copy"', RANGE), total("vent_store_reads_total", VENT, RANGE)), "percentunit", w=5, decimals=1, none=off,
         thresholds=steps((CRIT, None), (WARN, 0.8), (GOOD, 0.95)))
    stat("Copied", "Bytes fetched from R2 into copies over the range: what changed.", total("vent_store_copied_bytes_total", VENT, RANGE), "bytes", w=5, decimals=1, none=off)
    stat("Refresher restarts", "Times the process that refreshes the copies ended and was started again over the range.",
         f"{total('vent_store_restarts_total', VENT, RANGE)}", "short", w=4, decimals=0, none=off, thresholds=steps((GOOD, None), (WARN, 1)))


def callers():
    row("Callers and budgets")
    t = lambda metric: total(metric, CALLER, RANGE, "caller")
    spent, budget = f"max by (caller) (vent_caller_month_credits{{{CALLER}}})", f"max by (caller) (vent_caller_budget_credits{{{CALLER}}})"
    elapsed = "scalar(clamp_min(day_of_month() - 1 + hour() / 24 + minute() / 1440, 0.05))"
    gauge = {"decimals": 0, "min": 0, "max": 1, "custom.cellOptions": {"type": "gauge", "mode": "basic", "valueDisplayMode": "text"}, "custom.width": 240,
             "color": {"mode": "thresholds"}, "thresholds": steps((BLUE, None), (WARN, 0.8), (CRIT, 1))}
    table("Every caller", "What each key used over the range, MCP calls included, and the credits it has spent this calendar month (UTC) on both vents. "
          "Projected is the month's total at its average pace so far. A bar turns amber at 80% of the budget and red at 100%.",
          [("Requests", f"{t('vent_caller_requests_total')} > 0", "short", {"decimals": 0}),
           ("Refused", f"{t('vent_caller_refused_total')} > 0", "short", {"decimals": 0}),
           ("CPU", f"{t('vent_caller_cpu_seconds_total')} > 0", "s", {"decimals": 1}),
           ("Read", f"{t('vent_caller_read_bytes_total')} > 0", "bytes", {"decimals": 1}),
           ("Answered", f"{t('vent_caller_result_bytes_total')} > 0", "bytes", {"decimals": 1}),
           ("Rows", f"{t('vent_caller_rows_total')} > 0", "short", {"decimals": 0}),
           ("Credits, month", spent, "short", {"decimals": 1}),
           ("Budget", budget, "locale", {"decimals": 0}),
           ("Projected", f"{spent} * scalar(days_in_month()) / {elapsed}", "short", {"decimals": 0}),
           ("Budget used", f"{spent} / on(caller) {budget}", "percentunit", gauge)],
          6, "caller", "Caller", "Budget used")
    bars("Requests by caller", "Requests each key had let through in each bar's time, MCP calls included.",
         [(total("vent_caller_requests_total", CALLER, BAR, "caller"), "{{caller}}")], "short", w=8, colours=CALLERS)
    bars("Credits spent, by caller", "Credits each key with a budget spent in each bar's time: 1 a CPU second, 1 a GiB read, 1 a GiB answered.",
         [(f"max by (caller) (clamp_min(delta(vent_caller_month_credits{{{CALLER}}}[$__interval]), 0))", "{{caller}}")], "none", w=8, colours=CALLERS)
    lines("Budget used this month", "Each key's credits against its own budget, back to 0 on the 1st (UTC). At the line it is refused.",
          [(f"{spent} / on(caller) {budget}", "{{caller}}")], "percentunit", w=8, limit=1, limit_colour=CRIT, step="5m", colours=CALLERS)


def processes():
    row("Vent processes")
    add("state-timeline", "Up or down", "Whether each vent answered Prometheus.", 12, 6, [target(f"up{{{VENT}}}", "{{instance}}")],
        {"color": {"mode": "palette-classic"}, "custom": {"fillOpacity": 80, "lineWidth": 0},
         "mappings": [{"type": "value", "options": {"0": {"text": "Down", "color": CRIT, "index": 0}, "1": {"text": "Up", "color": GOOD, "index": 1}}}]},
        {"mergeValues": True, "showValue": "auto", "rowHeight": 0.7, "legend": {"showLegend": False}, "tooltip": {"mode": "single"}},
        interval="1m", transformations=named_vents())
    stat("Up for", "Time since the vent that started last did.", f"time() - max(process_start_time_seconds{{{VENT}}})", "s", w=4, h=6, none="–")
    stat("Restarts", "Starts of either vent over the range. Each is also marked on every chart.",
         f"sum(changes(process_start_time_seconds{{{VENT}}}[$__range]))", "short", w=4, h=6, decimals=0)
    stat("Failed reloads", "Changes to the endpoints' folder, the keys file or the certificate that a vent refused, over the range. The old version keeps being served.",
         total("vent_reloads_total", VENT + ',result="failed"', RANGE) + " or vector(0)", "short", w=4, h=6, decimals=0,
         thresholds=steps((GOOD, None), (WARN, 1)))
    pair = [("vent 50203", BLUE), ("vent 50204", ORANGE)]
    lines("CPU, vent itself", "Share of one core each vent process uses, its kernels apart.", [(f"rate(process_cpu_seconds_total{{{VENT}}}[$__rate_interval])", "{{instance}}")], "percentunit", w=8, by_vent=True, colours=pair)
    lines("Memory, vent itself", "Resident memory of each vent process, its kernels apart. A steady climb is a leak.", [(f"process_resident_memory_bytes{{{VENT}}}", "{{instance}}")], "bytes", w=8, by_vent=True, colours=pair)
    lines("Open files", "File descriptors each vent holds. A steady climb is a leak.", [(f"process_open_fds{{{VENT}}}", "{{instance}}")], "short", w=8, by_vent=True, colours=pair)


def host():
    row("Host, shared with everything else on greencrest")
    n = 'job="node"'
    lines("CPU used", "Share of the host's 16 threads in use.", [(f'1 - avg(rate(node_cpu_seconds_total{{{n},mode="idle"}}[$__rate_interval]))', "CPU")], "percentunit", w=5, top=1, limit=0.9)
    lines("Memory used", "Share of the host's memory in use, cache that can be freed not counted.", [(f"1 - node_memory_MemAvailable_bytes{{{n}}} / node_memory_MemTotal_bytes{{{n}}}", "Memory")], "percentunit", w=5, top=1, limit=0.9)
    lines("Disk used", "Share of the root filesystem in use.", [(f'1 - node_filesystem_avail_bytes{{{n},mountpoint="/"}} / node_filesystem_size_bytes{{{n},mountpoint="/"}}', "Disk")], "percentunit", w=5, top=1, limit=0.85)
    lines("Disk busy", "Share of the time the busiest NVMe disk was working.", [(f'max(rate(node_disk_io_time_seconds_total{{{n},device=~"nvme.*"}}[$__rate_interval]))', "Disk")], "percentunit", w=5, top=1, limit=0.9)
    stat("RAID disks missing", "Disks the arrays should have and do not. Above 0, one more failure loses the data on this host.",
         f"sum(node_md_disks_required{{{n}}}) - sum(node_md_disks{{{n},state=\"active\"}})", "short", w=4, h=8, decimals=0, thresholds=steps((GOOD, None), (CRIT, 1)))


service_levels()
tunnel()
traffic()
latency()
endpoints()
capacity()
cost()
copies()
callers()
processes()
host()
for i, p in enumerate(panels):
    p["id"] = i + 1


def variable(name, label, all_value, **more):
    return {"name": name, "label": label, "multi": True, "includeAll": True, "allValue": all_value, "current": {"text": ["All"], "value": ["$__all"]}, **more}


def label_values(expr):
    return {"type": "query", "datasource": DS, "query": {"query": expr, "refId": "v"}, "definition": expr, "refresh": 2, "sort": 1}


dash = {
    "uid": "vent", "title": "vent API", "tags": ["vent"], "timezone": "utc", "schemaVersion": 41, "graphTooltip": 1,
    "refresh": "1m", "time": {"from": "now-24h", "to": "now"}, "editable": True, "panels": panels,
    "templating": {"list": [
        variable("endpoint", "Endpoint", ".+", **label_values('label_values(vent_requests_total{job="vent",endpoint!=""}, endpoint)')),
        variable("caller", "Caller", ".*", **label_values('label_values({__name__=~"vent_caller_.+",job="vent"}, caller)')),
        variable("vent", "Vent", ".*", type="custom", query=", ".join(f"{v} : {k}" for k, v in VENT_NAMES.items())),
    ]},
    "annotations": {"list": [{
        "name": "Restarts", "enable": True, "iconColor": "rgba(156, 156, 156, 0.3)", "datasource": DS, "step": "60s", "useValueForTime": True,
        "expr": 'process_start_time_seconds{job=~"vent|cloudflared"} * 1000', "titleFormat": "{{job}} started", "textFormat": "{{instance}}",
    }]},
}
with open(sys.argv[1], "w") as f:
    json.dump(dash, f, indent=1)
print(f"{len(panels)} panels -> {sys.argv[1]}")
