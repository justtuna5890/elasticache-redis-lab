import json
import os

import psycopg2
import redis
from flask import Flask, jsonify, request

app = Flask(__name__)
TTL = int(os.getenv("CACHE_TTL", "60"))
cache = redis.Redis(host=os.environ["REDIS_HOST"], port=6379, decode_responses=True)


def db():
    return psycopg2.connect(
        host=os.environ["DB_HOST"],
        dbname="shop",
        user="appadmin",
        password=os.environ["DB_PASSWORD"],
    )


def query(sql, args=()):
    conn = db()
    try:
        with conn, conn.cursor() as cur:
            cur.execute(sql, args)
            cols = [c[0] for c in cur.description]
            return [dict(zip(cols, row)) for row in cur.fetchall()]
    finally:
        conn.close()


def cache_aside(key, loader):
    """Doc cache truoc; neu hut thi doc DB roi ghi vao cache kem TTL."""
    if request.args.get("cache") == "0":
        return jsonify(source="db", data=loader())
    hit = cache.get(key)
    if hit is not None:
        return jsonify(source="cache", data=json.loads(hit))
    data = loader()
    cache.setex(key, TTL, json.dumps(data))
    return jsonify(source="db", data=data)


@app.get("/products/<int:pid>")
def get_product(pid):
    def load():
        return query("SELECT id, name, category, price::float FROM products WHERE id=%s", (pid,))

    return cache_aside(f"product:{pid}", load)


@app.get("/report")
def report():
    def load():
        return query(
            "SELECT category, COUNT(*) AS total, AVG(price)::float AS avg_price "
            "FROM products GROUP BY category ORDER BY category"
        )

    return cache_aside("report", load)


@app.put("/products/<int:pid>")
def update_product(pid):
    """Write-through: ghi DB xong thi ghi luon gia tri moi vao cache."""
    price = request.get_json()["price"]
    rows = query(
        "UPDATE products SET price=%s WHERE id=%s RETURNING id, name, category, price::float",
        (price, pid),
    )
    if not rows:
        return jsonify(error="not found"), 404
    cache.setex(f"product:{pid}", TTL, json.dumps(rows))
    cache.delete("report")  # bao cao tong hop bi cu nen xoa (invalidation)
    return jsonify(data=rows)


@app.get("/stats")
def stats():
    info = cache.info("stats")
    hits, misses = info["keyspace_hits"], info["keyspace_misses"]
    total = hits + misses
    return jsonify(hits=hits, misses=misses, hit_ratio=hits / total if total else 0)
