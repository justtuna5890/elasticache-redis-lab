#!/usr/bin/env python3
"""Doc results/results.csv va in bang Markdown de dan vao bao cao (lay dong moi nhat moi muc)."""
import csv
import os

path = os.path.join(os.path.dirname(__file__), "results", "results.csv")
rows = list(csv.DictReader(open(path, encoding="utf8")))


def latest(**kw):
    m = [r for r in rows if all(r[k] == str(v) for k, v in kw.items())]
    return m[-1] if m else None


def cell(r, k, unit=""):
    return (r[k] + unit) if r and r[k] != "" else "..."


print("### Bang 1. Co va khong cache\n")
print("| Kich ban | Cache | Requests/s | Mean (ms) | P95 (ms) | Hit ratio (app) | Loi |")
print("|---|---|---|---|---|---|---|")
for sc in ("report", "product"):
    for c in (0, 1):
        r = latest(label="A", scenario=sc, cache=c)
        print("| %s | %s | %s | %s | %s | %s | %s |" % (
            sc, "co" if c else "khong", cell(r, "rps"), cell(r, "mean_ms"),
            cell(r, "p95_ms"), cell(r, "app_hit_ratio"), cell(r, "errors")))

print("\n### Bang 2. Anh huong cua TTL (mixed, 10% ghi)\n")
print("| TTL (s) | Requests/s | Mean (ms) | P95 (ms) | Hit ratio (app) | Hit ratio (Redis) |")
print("|---|---|---|---|---|---|")
for ttl in (5, 60, 600):
    r = latest(label="B", scenario="mixed", ttl=ttl)
    print("| %s | %s | %s | %s | %s | %s |" % (
        ttl, cell(r, "rps"), cell(r, "mean_ms"), cell(r, "p95_ms"),
        cell(r, "app_hit_ratio"), cell(r, "redis_hit_ratio")))

print("\n### Bang D. TTL, doc deu 5000 khoa, 1% ghi\n")
print("| TTL (s) | Requests/s | Mean (ms) | P95 (ms) | Hit ratio (app) | Hit ratio (Redis) | Loi |")
print("|---|---|---|---|---|---|---|")
for ttl in (5, 30, 120):
    r = latest(label="D", scenario="mixed", ttl=ttl)
    print("| %s | %s | %s | %s | %s | %s | %s |" % (
        ttl, cell(r, "rps"), cell(r, "mean_ms"), cell(r, "p95_ms"),
        cell(r, "app_hit_ratio"), cell(r, "redis_hit_ratio"), cell(r, "errors")))
