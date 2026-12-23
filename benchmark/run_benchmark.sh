#!/usr/bin/env bash
# Chay tren EC2, sau khi da seed DB. Can: export DB_HOST REDIS_HOST DB_PASSWORD
# Dung: bash run_benchmark.sh            (kich ban co/khong cache, roi quet TTL)
#       bash run_benchmark.sh quick      (ban rut gon 10 giay, de thu nhanh)
set -euo pipefail
: "${DB_HOST:?}" "${REDIS_HOST:?}" "${DB_PASSWORD:?}"
cd "$(dirname "$0")"
APP_DIR="$(cd ../app && pwd)"
DUR=30; TTL_DUR=60
[ "${1:-}" = quick ] && { DUR=10; TTL_DUR=10; }

restart_app() {  # $1 = TTL (giay)
  pkill -f 'gunicorn.*app:app' || true
  sleep 1
  (cd "$APP_DIR" && CACHE_TTL="$1" python3 -m gunicorn -w 4 -b 127.0.0.1:5000 app:app --daemon)
  sleep 3
}
flush() { redis6-cli -h "$REDIS_HOST" FLUSHALL >/dev/null; }

echo "== A. Co va khong cache (TTL 60s)"
restart_app 60
for scenario in report product; do
  for cache in 0 1; do
    flush
    python3 loadtest.py --scenario "$scenario" --cache "$cache" --ttl 60 --duration "$DUR" --label A
  done
done

echo "== B. Quet TTL (kich ban mixed, 10% ghi)"
for ttl in 5 60 600; do
  restart_app "$ttl"
  flush
  python3 loadtest.py --scenario mixed --cache 1 --ttl "$ttl" --duration "$TTL_DUR" --label B
done

restart_app 60
python3 make_table.py
