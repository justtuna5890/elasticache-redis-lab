#!/usr/bin/env bash
# Tuan 3: TTL anh huong the nao khi doc deu tren nhieu khoa. Chay tren EC2.
# Can: export DB_HOST REDIS_HOST DB_PASSWORD
# Dung: bash run_ttl.sh          (moi TTL do 240 giay, tong khoang 13 phut)
#       bash run_ttl.sh quick    (15 giay, chi de thu script)
set -euo pipefail
: "${DB_HOST:?}" "${REDIS_HOST:?}" "${DB_PASSWORD:?}"
cd "$(dirname "$0")"
APP_DIR="$(cd ../app && pwd)"
DUR=240
[ "${1:-}" = quick ] && DUR=15

for ttl in 5 30 120; do
  pkill -f 'gunicorn.*app:app' || true
  sleep 1
  (cd "$APP_DIR" && CACHE_TTL="$ttl" python3 -m gunicorn -w 4 -b 127.0.0.1:5000 app:app --daemon)
  sleep 3
  redis6-cli -h "$REDIS_HOST" FLUSHALL >/dev/null
  echo "== TTL ${ttl}s, bat dau $(date -u +%H:%M:%S) UTC"
  python3 loadtest.py --scenario mixed --cache 1 --ttl "$ttl" --duration "$DUR" \
    --max-id 5000 --dist uniform --write-ratio 0.01 --label D
done
