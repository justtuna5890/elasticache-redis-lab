# Hướng dẫn chạy lại từ đầu

Môi trường: AWS Academy Learner Lab, region us-east-1.

## 1. Dựng hạ tầng (CloudShell)

    git clone https://github.com/justtuna5890/elasticache-redis-lab
    OWNER=<mssv> bash elasticache-redis-lab/infra/setup.sh

Script hỏi mật khẩu RDS, cuối cùng in `DB_HOST` và `REDIS_HOST`.
Nếu tài khoản còn subnet group trùng tên, đổi tiền tố: `OWNER=<mssv> NAME=elasticache-v2 bash ...`.

## 2. Cài app (EC2, kết nối bằng Session Manager)

    bash
    cd ~
    sudo dnf install -y git python3-pip postgresql15 redis6
    git clone https://github.com/justtuna5890/elasticache-redis-lab lab && cd lab/app
    pip3 install --user -r requirements.txt
    export DB_HOST=<...> REDIS_HOST=<...>
    read -rsp "DB password: " DB_PASSWORD; export DB_PASSWORD; echo
    PGPASSWORD="$DB_PASSWORD" psql -h $DB_HOST -U appadmin -d shop -f seed.sql
    python3 -m gunicorn -w 4 -b 127.0.0.1:5000 app:app --daemon

## 3. Thử và đo

    curl localhost:5000/products/1        # lần đầu source=db
    curl localhost:5000/products/1        # lần sau source=cache
    curl localhost:5000/stats             # hit ratio
    cd ../benchmark
    bash test_invalidation.sh             # khoảng 1 phút
    bash run_benchmark.sh                 # có/không cache và quét TTL
    bash run_ttl.sh                       # TTL khi đọc đều, khoảng 13 phút

## 4. Xóa tài nguyên (CloudShell)

    bash elasticache-redis-lab/infra/cleanup.sh
