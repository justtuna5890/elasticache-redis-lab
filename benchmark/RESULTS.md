# Kết quả benchmark

Số trong bảng 1 và 2 lấy từ `python3 make_table.py` (lần chạy đầy đủ `run_benchmark.sh`). Bảng 3 lấy từ CloudWatch, đo riêng ở lần chạy lại (nhãn C). Ô nào chưa đo thì để trống.

**Điều kiện đo**
- Ngày giờ: 19-12-2026, khoảng 13:36 đến 13:42 giờ Việt Nam (06:36 đến 06:42 UTC) cho lần chạy đầy đủ; 13:48 và 13:52 giờ Việt Nam (06:48 và 06:52 UTC) cho lần chạy lại.
- Region: us-east-1 (N. Virginia), tài khoản AWS Academy Learner Lab. Account ID hiện trên ảnh trong [evidence/](../evidence/README.md).
- EC2: t3.micro, gunicorn 4 worker (kiểu sync); chương trình đo chạy cùng máy
- RDS: db.t3.micro, PostgreSQL (server 18.3), gp3 20 GiB; Redis: cache.t3.micro, Redis 7.1.0, 1 node
- Dữ liệu: 300.000 sản phẩm, 20 danh mục
- Số luồng: 20; mỗi lần đo 30 giây (bảng 1), 60 giây (bảng 2), 55 giây (bảng 3); TTL của bảng 1 là 60 giây
- Kịch bản `product` và `mixed` chỉ đọc 2.000 sản phẩm đầu, phân phối lệch (một số sản phẩm được đọc nhiều hơn hẳn); `mixed` có 10% yêu cầu ghi (write-through)
- Mỗi cấu hình chỉ đo một lần, không có lặp lại để lấy trung bình (trừ `report` được đo hai lần, xem bảng 3)

## Bảng 1. Có và không cache

| Kịch bản | Cache | Requests/s | Mean (ms) | P95 (ms) | Hit ratio (app) | Lỗi |
|---|---|---|---|---|---|---|
| report | không | 11,2 | 1736,8 | 2017,7 | 0,0 | 0 |
| report | có | 1195,4 | 16,7 | 19,3 | 1,0 | 0 |
| product | không | 101,2 | 196,6 | 248,0 | 0,0 | 0 |
| product | có | 1288,1 | 15,5 | 19,9 | 0,993 | 0 |

Tăng tốc `report`: khoảng 107 lần về requests/s (1195,4 / 11,2) và khoảng 104 lần về thời gian trung bình. Tăng tốc `product`: khoảng 12,7 lần cả hai chỉ số.

Lần chạy lại `report` (bảng 3) cho kết quả gần như trùng: 11,1 và 1206,9 requests/s, tức khoảng 109 lần.

## Bảng 2. Ảnh hưởng của TTL (mixed, 10% ghi)

| TTL (s) | Requests/s | Mean (ms) | P95 (ms) | Hit ratio (app) | Hit ratio (Redis) |
|---|---|---|---|---|---|
| 5 | 550,0 | 36,3 | 72,2 | 0,98 | 0,98 |
| 60 | 563,1 | 35,5 | 70,4 | 0,993 | 0,993 |
| 600 | 574,4 | 34,8 | 69,5 | 0,993 | 0,993 |

## Bảng 3. Tải lên RDS (CloudWatch, lần chạy lại, mỗi kịch bản một khoảng riêng cách nhau 2 phút)

| Kịch bản | Requests/s | Mean (ms) | CPU RDS tối đa (%) | DatabaseConnections tối đa |
|---|---|---|---|---|
| report, không cache | 11,1 | 1775,1 | 90,0 | 4 |
| report, có cache | 1206,9 | 16,6 | 4,05 | 0 |
| (mức nghỉ, không tải) | | | 3,5 đến 4,4 | 0 |

- Mỗi lần đo kéo dài 55 giây và bắt đầu đúng giây 00 của một phút, nên nằm gọn trong một điểm đo 1 phút của CloudWatch (không cache: 06:48 UTC; có cache: 06:52 UTC).
- Điểm CPU của RDS trễ khoảng một phút so với điểm số kết nối: kết nối hiện ở phút 06:48, còn đỉnh CPU 90,0% nằm ở phút 06:49. Tôi gán đỉnh đó cho lần đo không cache vì các phút xung quanh chỉ 3 đến 6%. Với lần có cache, hai phút liền kề (06:52 và 06:53) đều khoảng 4%.
- Redis ở hai phút của lần đo có cache (06:52 và 06:53 UTC): EngineCPUUtilization tối đa lần lượt 1,38% và 2,09%.
- Trong lần chạy đầy đủ, tổng theo phút từ 06:36 đến 06:42 UTC là 168.800 lượt CacheHits và 1.368 lượt CacheMisses (hit ratio khoảng 0,992), khớp với hit ratio mà chương trình đo tự tính. Ở lần chạy đầy đủ các kịch bản chuyển nhau mỗi 30 giây nên số CPU theo phút bị lẫn, không dùng để so sánh từng kịch bản.

Ảnh CloudWatch: `evidence/17` (RDS, lần chạy đầy đủ), `evidence/18` (Redis, lần chạy đầy đủ) và `evidence/19` (RDS, lần chạy lại), nộp kèm báo cáo.

## Bảng 4. Chi phí (lấy từ Learner Lab và bảng giá)

Chưa tính. Sẽ điền ở tuần 4 từ số liệu "Used" của Learner Lab và bảng giá.

| Hạng mục | Cách tính | USD |
|---|---|---|
| EC2 t3.micro | giờ chạy x đơn giá | |
| RDS db.t3.micro | | |
| ElastiCache cache.t3.micro | | |
| Tổng | | |

## Nhận xét
- **Cache giúp nhiều nhất ở truy vấn nặng.** `report` (gom nhóm 300.000 dòng) mất khoảng 100 ms khi chạy một mình, nhưng với 20 yêu cầu cùng lúc DB bị nghẽn: CPU RDS lên 90% và độ trễ trung bình gần 1,8 giây. Có cache thì CPU RDS về mức nghỉ (khoảng 4%), không còn kết nối tới DB, và độ trễ còn khoảng 17 ms.
- **Cache giúp ít hơn ở truy vấn nhẹ.** `product` (đọc một dòng theo khóa chính) chỉ nhanh hơn khoảng 12,7 lần, vì mỗi truy vấn không có cache đã khá nhanh.
- **TTL 5, 60 và 600 giây cho kết quả gần nhau** trong phép đo này (hit ratio 0,98 so với 0,993; requests/s 550 đến 574). Nguyên nhân có thể là chỉ đọc 2.000 sản phẩm với phân phối lệch, và write-through luôn ghi giá trị mới vào cache nên các key được đọc nhiều vẫn tươi. Chưa thể kết luận TTL không quan trọng; muốn thấy rõ cần thử với tập khóa lớn hơn và ít ghi hơn.
- **Hạn chế của phép đo:** chương trình đo chạy cùng máy t3.micro với server nên tranh CPU với nhau; mỗi cấu hình đo một lần; CloudWatch chỉ có độ phân giải 1 phút; dữ liệu mẫu do máy sinh ra và giá bị các yêu cầu ghi đổi ngẫu nhiên.

## Số liệu thô (mỗi dòng của `results/results.csv`)

Lấy từ EC2 sau khi chạy; thời gian là UTC của EC2, mỗi dòng ghi lúc kết thúc lần đo.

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

Đơn vị thời gian là mili giây. Ô "Hit (Redis)" để trống khi không dùng cache vì không có lượt đọc nào qua Redis.
