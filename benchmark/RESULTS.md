# Kết quả benchmark

Số liệu ở bảng 1 và 2 được tạo bằng `python3 make_table.py` từ lần chạy đầy đủ `run_benchmark.sh`. Bảng 3 là số liệu CloudWatch của một lần chạy lại riêng (nhãn C). Ô nào chưa đo thì để trống.

**Điều kiện đo**
- Thời gian (19-12-2026): lần chạy đầy đủ từ khoảng 13:36 đến 13:42 giờ Việt Nam (06:36 đến 06:42 UTC); lần chạy lại vào 13:48 và 13:52 (06:48 và 06:52 UTC).
- Region: us-east-1 (N. Virginia), dùng tài khoản AWS Academy Learner Lab. Account ID có trên các ảnh trong [evidence/](../evidence/README.md).
- EC2: t3.micro, chạy gunicorn với 4 worker kiểu sync. Chương trình đo cũng chạy trên máy này.
- RDS: db.t3.micro, PostgreSQL (server 18.3), ổ gp3 20 GiB. Redis: cache.t3.micro, Redis 7.1.0, 1 node.
- Dữ liệu: 300.000 sản phẩm thuộc 20 danh mục.
- Tải: 20 luồng. Mỗi lần đo kéo dài 30 giây (bảng 1), 60 giây (bảng 2) hoặc 55 giây (bảng 3). TTL ở bảng 1 là 60 giây.
- Hai kịch bản `product` và `mixed` chỉ đọc trong 2.000 sản phẩm đầu, với phân phối lệch (một số sản phẩm được đọc nhiều hơn hẳn). Riêng `mixed` có thêm 10% yêu cầu ghi (write-through).
- Mỗi cấu hình chỉ đo một lần nên không có giá trị trung bình qua nhiều lần. Ngoại lệ là `report`, được đo hai lần (xem bảng 3).

## Bảng 1. Có và không cache

| Kịch bản | Cache | Requests/s | Mean (ms) | P95 (ms) | Hit ratio (app) | Lỗi |
|---|---|---|---|---|---|---|
| report | không | 11,2 | 1736,8 | 2017,7 | 0,0 | 0 |
| report | có | 1195,4 | 16,7 | 19,3 | 1,0 | 0 |
| product | không | 101,2 | 196,6 | 248,0 | 0,0 | 0 |
| product | có | 1288,1 | 15,5 | 19,9 | 0,993 | 0 |

Khi có cache, `report` xử lý được nhiều hơn khoảng 107 lần số requests/s (1195,4 / 11,2), còn thời gian trung bình giảm khoảng 104 lần. Với `product`, cả hai chỉ số đều cải thiện khoảng 12,7 lần.

Lần chạy lại `report` (bảng 3) cho kết quả gần như y hệt: 11,1 và 1206,9 requests/s, tức chênh nhau khoảng 109 lần.

## Bảng 2. Ảnh hưởng của TTL (mixed, 10% ghi)

| TTL (s) | Requests/s | Mean (ms) | P95 (ms) | Hit ratio (app) | Hit ratio (Redis) |
|---|---|---|---|---|---|
| 5 | 550,0 | 36,3 | 72,2 | 0,98 | 0,98 |
| 60 | 563,1 | 35,5 | 70,4 | 0,993 | 0,993 |
| 600 | 574,4 | 34,8 | 69,5 | 0,993 | 0,993 |

## Bảng 3. Tải lên RDS (CloudWatch, lần chạy lại, hai kịch bản đo lúc 06:48 và 06:52 UTC)

| Kịch bản | Requests/s | Mean (ms) | CPU RDS tối đa (%) | DatabaseConnections tối đa |
|---|---|---|---|---|
| report, không cache | 11,1 | 1775,1 | 90,0 | 4 |
| report, có cache | 1206,9 | 16,6 | 4,05 | 0 |
| (mức nghỉ, không tải) | | | 3,5 đến 4,4 | 0 |

- Mỗi lần đo dài 55 giây và bắt đầu đúng giây 00, nên nằm trọn trong một điểm đo 1 phút của CloudWatch (không cache: 06:48 UTC; có cache: 06:52 UTC).
- Điểm CPU của RDS xuất hiện trễ khoảng một phút so với điểm số kết nối: kết nối ghi nhận ở phút 06:48, nhưng đỉnh CPU 90,0% lại nằm ở phút 06:49. Em tính đỉnh này cho lần đo không cache vì các phút xung quanh chỉ ở mức 3 đến 6%. Với lần đo có cache, cả hai phút 06:52 và 06:53 đều khoảng 4%.
- Ở hai phút 06:52 và 06:53 UTC của lần đo có cache, EngineCPUUtilization tối đa của Redis lần lượt là 1,38% và 2,09%.
- Ở lần chạy đầy đủ, cộng các điểm đo theo phút từ 06:36 đến 06:42 UTC được 168.800 lượt CacheHits và 1.368 lượt CacheMisses (hit ratio khoảng 0,992), khớp với con số chương trình đo tự tính. Tuy nhiên, lần đó các kịch bản đổi nhau mỗi 30 giây nên số CPU theo phút bị lẫn vào nhau, không dùng để so sánh từng kịch bản được.

Ảnh CloudWatch: [17](../evidence/week2/17-cloudwatch-rds-cpu-connections.jpg) (RDS, lần chạy đầy đủ), [18](../evidence/week2/18-cloudwatch-redis-hits-misses-cpu.jpg) (Redis, lần chạy đầy đủ) và [19](../evidence/week2/19-cloudwatch-rds-report-chay-lai.jpg) (RDS, lần chạy lại).

## Bảng 4. Chi phí ước tính

Đơn giá On-Demand tại us-east-1, tra ngày 25-12-2026. Đây chỉ là **giá tham khảo**: chỉ có giá EC2 lấy từ trang của AWS, giá RDS và ElastiCache lấy từ trang bên thứ ba, còn giá IPv4 công cộng và ổ đĩa chưa được kiểm chứng.

| Hạng mục | Đơn giá | USD/giờ | USD/24 giờ |
|---|---|---|---|
| EC2 t3.micro | 0,0104 USD/giờ | 0,0104 | 0,25 |
| Địa chỉ IPv4 công cộng của EC2 | 0,005 USD/giờ | 0,0050 | 0,12 |
| Ổ EC2 (giả định 8 GiB gp3) | 0,08 USD/GiB/tháng | 0,0009 | 0,02 |
| RDS db.t3.micro, Single-AZ | 0,018 USD/giờ | 0,0180 | 0,43 |
| Ổ RDS 20 GiB gp3 | 0,115 USD/GiB/tháng | 0,0032 | 0,08 |
| ElastiCache cache.t3.micro, 1 node | 0,017 USD/giờ | 0,0170 | 0,41 |
| **Tổng khi chạy đủ** | | **0,0545** | **1,31** |

- Một tháng được tính là 730 giờ.
- Theo bảng trên, thêm Redis làm chi phí tăng khoảng 45% (thêm 0,0170 USD/giờ so với 0,0375 USD/giờ của các phần còn lại). Đổi lại, `report` phục vụ được nhiều yêu cầu hơn khoảng 107 lần và `product` khoảng 12,7 lần.
- Mục "Used" của Learner Lab lần lượt là 0 USD (18-12), 0,3 USD (19-12) và 5,6 USD trên 50 USD (25-12). Đây là số tính chung cho cả lab, em chưa đối chiếu được theo từng dịch vụ.

Nguồn giá: [Amazon EC2 On-Demand](https://aws.amazon.com/ec2/pricing/on-demand/), [db.t3.micro (Spare Cores)](https://sparecores.com/database/aws/db.t3.micro), [cache.t3.micro (Holori)](https://calculator.holori.com/aws/elasticache/cache.t3.micro).

## Nhận xét
- **Cache hiệu quả nhất với truy vấn nặng.** Khi có 20 yêu cầu cùng lúc, `report` (gom nhóm trên 300.000 dòng) khiến DB bị nghẽn: CPU RDS lên tới 90% và độ trễ trung bình gần 1,8 giây. Bật cache thì CPU RDS trở về mức nghỉ (khoảng 4%), không còn kết nối nào tới DB và độ trễ chỉ còn khoảng 17 ms.
- **Với truy vấn nhẹ, lợi ích ít hơn.** `product` (đọc một dòng theo khóa chính) chỉ nhanh hơn khoảng 12,7 lần, vì bản thân truy vấn này đã khá nhanh dù không có cache.
- **TTL 5, 60 và 600 giây ở bảng 2 cho kết quả gần nhau** vì tải lệch rất mạnh: đa số yêu cầu rơi vào vài sản phẩm đầu, nên các key đó được đọc lại liên tục trước khi hết hạn. Khi đọc đều trên nhiều khóa, TTL ảnh hưởng rõ (bảng 5).
- **Hạn chế của phép đo:** chương trình đo chạy chung máy t3.micro với server nên hai bên tranh CPU của nhau; mỗi cấu hình chỉ đo một lần; CloudWatch chỉ có độ phân giải 1 phút; dữ liệu mẫu do máy sinh ra và giá sản phẩm bị các yêu cầu ghi thay đổi ngẫu nhiên.

## Bảng 5. TTL khi đọc đều

Chạy `run_ttl.sh`: 20 luồng, mỗi TTL đo 240 giây, đọc đều trên 5.000 sản phẩm, 1% yêu cầu ghi, xóa cache trước mỗi lượt. Bắt đầu 12:47:36 UTC (19:47 giờ Việt Nam).

| TTL (s) | Requests | Requests/s | Mean (ms) | P95 (ms) | P99 (ms) | Hit ratio | Lỗi |
|---|---|---|---|---|---|---|---|
| 5 | 26.343 | 109,7 | 182,3 | 224,3 | 329,0 | 0,097 | 0 |
| 30 | 46.870 | 195,2 | 102,4 | 162,2 | 213,9 | 0,53 | 0 |
| 120 | 186.287 | 776,2 | 25,8 | 66,3 | 151,0 | 0,947 | 0 |

- TTL 5 giây: mỗi key hết hạn trước khi được đọc lại nên gần như mọi yêu cầu đều xuống DB.
- TTL 120 giây đạt số requests/s gấp khoảng 7 lần TTL 5 giây.
- Đổi lại, TTL dài làm dữ liệu cũ tồn tại lâu hơn khi DB bị sửa mà không qua app (xem phần kiểm tra invalidation).
- CloudWatch (điểm đo 1 phút, lấy giá trị lớn nhất): CPU RDS khoảng 52 đến 59% trong lượt TTL 5 và 30 giây, khoảng 22 đến 34% trong lượt TTL 120 giây ([23](../evidence/week3/23-cloudwatch-rds-ttl.jpg)). Redis CPU không quá khoảng 3% ([24](../evidence/week3/24-cloudwatch-redis-ttl.jpg)).
- Hạn chế: mỗi TTL chỉ đo một lần; mỗi lượt có cả giai đoạn cache còn trống lúc đầu; chương trình đo chạy chung máy với server.

## Kiểm tra invalidation (TTL 15 giây)

Chạy `test_invalidation.sh` trên sản phẩm số 1.

| Bước | Kết quả |
|---|---|
| Đọc lần đầu, rồi đọc lại | `source=db`, sau đó `source=cache` (giá 646,63) |
| Cập nhật giá qua app (write-through) rồi đọc | `source=cache`, giá mới 111,11 |
| Đọc `report` sau khi cập nhật giá | `source=db` vì key `report` đã bị xóa |
| Sửa giá thẳng trong DB thành 222,22 rồi đọc ngay | `source=cache`, **vẫn giá cũ 111,11** |
| Đọc lại sau khi hết TTL | `source=db`, giá 222,22 |

Kết luận: invalidation chỉ đúng khi mọi thay đổi đi qua app. Thay đổi trực tiếp trong DB chỉ được thấy sau khi key hết TTL, nên TTL là giới hạn trên cho thời gian đọc dữ liệu cũ. Ảnh: [20](../evidence/week3/20-invalidation.jpg), [21](../evidence/week3/21-invalidation-report.jpg).

## Số liệu thô (mỗi dòng của `results/results.csv`)

Lấy từ EC2 sau khi chạy xong. Thời gian là giờ UTC của EC2, ghi lại lúc mỗi lần đo kết thúc.

| Giờ (UTC) | Nhãn | Kịch bản | Cache | TTL | Requests | Requests/s | Mean | P50 | P95 | P99 | Lỗi | Hit (app) | Hit (Redis) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 06:37:01 | A | report | 0 | 60 | 357 | 11,2 | 1736,8 | 1734,8 | 2017,7 | 2303,2 | 0 | 0,0 | |
| 06:37:31 | A | report | 1 | 60 | 35850 | 1195,4 | 16,7 | 16,3 | 19,3 | 21,3 | 0 | 1,0 | 1,0 |
| 06:38:02 | A | product | 0 | 60 | 3078 | 101,2 | 196,6 | 188,5 | 248,0 | 429,7 | 0 | 0,0 | |
| 06:38:32 | A | product | 1 | 60 | 38651 | 1288,1 | 15,5 | 14,7 | 19,9 | 33,9 | 0 | 0,993 | 0,993 |
| 06:39:36 | B | mixed | 1 | 5 | 33014 | 550,0 | 36,3 | 31,0 | 72,2 | 94,9 | 0 | 0,98 | 0,98 |
| 06:40:40 | B | mixed | 1 | 60 | 33796 | 563,1 | 35,5 | 29,7 | 70,4 | 97,0 | 0 | 0,993 | 0,993 |
| 06:41:45 | B | mixed | 1 | 600 | 34484 | 574,4 | 34,8 | 29,4 | 69,5 | 91,3 | 0 | 0,993 | 0,993 |
| 06:48:56 | C | report | 0 | 60 | 628 | 11,1 | 1775,1 | 1723,0 | 2262,7 | 2921,2 | 0 | 0,0 | |
| 06:52:55 | C | report | 1 | 60 | 66381 | 1206,9 | 16,6 | 16,1 | 19,9 | 25,3 | 0 | 1,0 | 1,0 |

Đơn vị thời gian là mili giây. Ô "Hit (Redis)" để trống khi không dùng cache, vì lúc đó không có lượt đọc nào đi qua Redis.
