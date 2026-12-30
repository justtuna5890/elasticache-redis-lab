#!/usr/bin/env python3
"""Do tai cho app cache (chi dung thu vien chuan, chay duoc tren Amazon Linux 2023).

Vi du:
  python3 loadtest.py --scenario report --cache 0 --duration 30
  python3 loadtest.py --scenario product --cache 1 --duration 60 --ttl 60
Moi lan chay them 1 dong vao results/results.csv.
"""
import argparse
import csv
import json
import os
import random
import threading
import time
import urllib.request
from datetime import datetime

FIELDS = ["timestamp", "label", "scenario", "cache", "ttl", "duration_s", "concurrency",
          "requests", "rps", "mean_ms", "p50_ms", "p95_ms", "p99_ms", "errors",
          "app_hit_ratio", "redis_hit_ratio"]


def call(url, method="GET", body=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.loads(resp.read())


def redis_counters(base):
    s = call(base + "/stats")
    return s["hits"], s["misses"]


def pick_id(max_id, dist="pareto"):
    """pareto: lech rat manh, da so yeu cau roi vao vai san pham dau. uniform: chia deu."""
    if dist == "uniform":
        return random.randint(1, max_id)
    return min(int(random.paretovariate(1.1)), max_id)


def percentile(sorted_vals, p):
    if not sorted_vals:
        return 0.0
    k = min(len(sorted_vals) - 1, int(round(p / 100 * (len(sorted_vals) - 1))))
    return sorted_vals[k]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", default="http://127.0.0.1:5000")
    ap.add_argument("--scenario", choices=["report", "product", "mixed"], required=True)
    ap.add_argument("--cache", type=int, choices=[0, 1], default=1)
    ap.add_argument("--duration", type=int, default=30)
    ap.add_argument("--concurrency", type=int, default=20)
    ap.add_argument("--max-id", type=int, default=2000)
    ap.add_argument("--dist", choices=["pareto", "uniform"], default="pareto")
    ap.add_argument("--write-ratio", type=float, default=0.1, help="chi dung voi mixed")
    ap.add_argument("--ttl", default="", help="chi de ghi vao CSV")
    ap.add_argument("--label", default="")
    ap.add_argument("--out", default=os.path.join(os.path.dirname(__file__), "results", "results.csv"))
    a = ap.parse_args()

    q = "" if a.cache else "?cache=0"
    lat, errors, sources = [], [0], {"cache": 0, "db": 0}
    lock = threading.Lock()
    deadline = time.time() + a.duration
    h0, m0 = redis_counters(a.base)

    def worker():
        while time.time() < deadline:
            t = time.time()
            try:
                if a.scenario == "report":
                    r = call(a.base + "/report" + q)
                elif a.scenario == "product":
                    r = call("%s/products/%d%s" % (a.base, pick_id(a.max_id, a.dist), q))
                elif random.random() < a.write_ratio:
                    r = call("%s/products/%d" % (a.base, pick_id(a.max_id, a.dist)), "PUT",
                             {"price": round(random.uniform(1, 1000), 2)})
                else:
                    r = call("%s/products/%d%s" % (a.base, pick_id(a.max_id, a.dist), q))
                ms = (time.time() - t) * 1000
                with lock:
                    lat.append(ms)
                    if "source" in r:
                        sources[r["source"]] += 1
            except Exception:
                with lock:
                    errors[0] += 1

    threads = [threading.Thread(target=worker) for _ in range(a.concurrency)]
    start = time.time()
    for th in threads:
        th.start()
    for th in threads:
        th.join()
    elapsed = time.time() - start
    h1, m1 = redis_counters(a.base)

    lat.sort()
    n = len(lat)
    reads = sources["cache"] + sources["db"]
    row = {
        "timestamp": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "label": a.label, "scenario": a.scenario, "cache": a.cache, "ttl": a.ttl,
        "duration_s": round(elapsed, 1), "concurrency": a.concurrency, "requests": n,
        "rps": round(n / elapsed, 1) if elapsed else 0,
        "mean_ms": round(sum(lat) / n, 1) if n else 0,
        "p50_ms": round(percentile(lat, 50), 1), "p95_ms": round(percentile(lat, 95), 1),
        "p99_ms": round(percentile(lat, 99), 1), "errors": errors[0],
        "app_hit_ratio": round(sources["cache"] / reads, 3) if reads else "",
        "redis_hit_ratio": round((h1 - h0) / ((h1 - h0) + (m1 - m0)), 3) if (h1 - h0) + (m1 - m0) else "",
    }
    os.makedirs(os.path.dirname(a.out), exist_ok=True)
    new = not os.path.exists(a.out)
    with open(a.out, "a", newline="") as f:
        w = csv.DictWriter(f, fieldnames=FIELDS)
        if new:
            w.writeheader()
        w.writerow(row)
    print(json.dumps(row, ensure_ascii=False))


if __name__ == "__main__":
    main()
