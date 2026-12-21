"""Calls each endpoint RUNS times and prints vent's own stats for each call:
elapsed ms, whether the answer came from the response cache, and the rows; an
error answer prints its code and message.

usage: time_endpoints.py BASE_URL KEYFILE endpoint [endpoint ...]
"""
import json
import os
import sys
import time
import urllib.request

base, keyfile, endpoints = sys.argv[1], sys.argv[2], sys.argv[3:]
key = open(keyfile).read().strip()
runs = int(os.environ.get("RUNS", "3"))
for ep in endpoints:
    cells = []
    for _ in range(runs):
        req = urllib.request.Request(f"{base}/v1/q/{ep}", headers={"Authorization": "Bearer " + key})
        t0 = time.monotonic()
        try:
            with urllib.request.urlopen(req, timeout=180) as r:
                d = json.load(r)
        except urllib.error.HTTPError as e:
            d = json.load(e)
        wall = (time.monotonic() - t0) * 1000
        if "error" in d:
            cells.append(f"ERR {d['error']['code']}: {d['error']['msg'][:90]}")
            break
        s = d["stats"]
        cells.append(f"{s['elapsed_ms']:>6} ms{' cached' if s.get('cached') else '       '} {len(d['rows']):>4} rows ({wall:.0f} wall)")
    print(f"{ep:<24}" + " | ".join(cells))
