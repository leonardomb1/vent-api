"""Keep-alive HTTP or HTTPS load against one URL: N threads for DUR seconds, then the
status counts, errors, req/s and latency percentiles.

usage: edge_load.py URL KEYFILE [threads] [seconds]
"""
import collections
import http.client
import ssl
import sys
import threading
import time
import urllib.parse

url = urllib.parse.urlsplit(sys.argv[1])
key = open(sys.argv[2]).read().strip()
threads = int(sys.argv[3]) if len(sys.argv) > 3 else 16
dur = float(sys.argv[4]) if len(sys.argv) > 4 else 10
target = url.path + ("?" + url.query if url.query else "")
ctx = ssl.create_default_context()
ctx.check_hostname = False
ctx.verify_mode = ssl.CERT_NONE

lock = threading.Lock()
statuses = collections.Counter()
errors = collections.Counter()
lat = []
timeline = collections.Counter()
start = time.monotonic()
stop_at = start + dur


def worker():
    conn = None
    while time.monotonic() < stop_at:
        t0 = time.monotonic()
        try:
            if conn is None:
                conn = (http.client.HTTPSConnection(url.hostname, url.port, context=ctx, timeout=10) if url.scheme == "https"
                        else http.client.HTTPConnection(url.hostname, url.port, timeout=10))
            conn.request("GET", target, headers={"Authorization": "Bearer " + key, "Accept-Encoding": "gzip"})
            r = conn.getresponse()
            r.read()
            dt = time.monotonic() - t0
            with lock:
                statuses[r.status] += 1
                lat.append(dt)
                if r.status != 200:
                    timeline[int(t0 - start)] += 1
            if r.getheader("connection", "").lower() == "close":
                conn.close()
                conn = None
        except Exception as e:
            with lock:
                errors[type(e).__name__] += 1
                timeline[int(t0 - start)] += 1
            if conn is not None:
                conn.close()
            conn = None


ts = [threading.Thread(target=worker) for _ in range(threads)]
for t in ts:
    t.start()
for t in ts:
    t.join()
total = time.monotonic() - start
lat.sort()
n = len(lat)
pct = lambda p: lat[min(n - 1, int(p * n))] * 1000 if n else 0
print(f"{sum(statuses.values())} answers in {total:.1f}s = {sum(statuses.values()) / total:.0f} req/s | "
      f"p50 {pct(0.5):.1f} ms p99 {pct(0.99):.1f} ms max {lat[-1] * 1000 if n else 0:.0f} ms")
print("statuses", dict(statuses), "errors", dict(errors), "failures by second", dict(sorted(timeline.items())))
