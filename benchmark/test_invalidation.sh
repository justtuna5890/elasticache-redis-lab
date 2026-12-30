#!/usr/bin/env bash
# Tuan 3: kiem tra invalidation. Chay tren EC2. Can: export DB_HOST REDIS_HOST DB_PASSWORD
# Script doi gia san pham so 1 (du lieu mau).
set -euo pipefail
: "${DB_HOST:?}" "${REDIS_HOST:?}" "${DB_PASSWORD:?}"
cd "$(dirname "$0")/../app"
B=http://127.0.0.1:5000
TTL=15
pkill -f 'gunicorn.*app:app' || true
sleep 1
CACHE_TTL=$TTL python3 -m gunicorn -w 4 -b 127.0.0.1:5000 app:app --daemon
sleep 3
redis6-cli -h "$REDIS_HOST" FLUSHALL >/dev/null

step() { echo; echo "== $1 ($(date -u +%H:%M:%S) UTC)"; }
get()  { curl -sS "$B$1" | cut -c1-200; echo; }

step "1. Doc lan dau (mong doi source=db)";      get /products/1
step "2. Doc lan hai (mong doi source=cache)";   get /products/1
get /report >/dev/null
step "3. Cap nhat gia qua app (write-through)"
curl -sS -X PUT "$B/products/1" -H 'Content-Type: application/json' -d '{"price": 111.11}'; echo
step "4. Doc san pham (mong doi cache, gia 111.11)"; get /products/1
step "5. Doc report (mong doi db, vi key da bi xoa)"; get /report
step "6. Sua thang trong DB, khong qua app"
PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -U appadmin -d shop -c "UPDATE products SET price=222.22 WHERE id=1"
step "7. Doc ngay (mong doi cache, gia CU 111.11)"; get /products/1
sleep $((TTL + 1))
step "8. Doc sau khi het TTL (mong doi db, gia 222.22)"; get /products/1
