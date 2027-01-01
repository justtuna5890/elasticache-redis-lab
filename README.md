# Speeding Up an Application with Amazon ElastiCache (Redis)

Đồ án cuối kỳ môn Điện toán đám mây (HK1 2026-2027), GVHD: TS. Huỳnh Xuân Phụng.
Đề tài #206, nhóm 1 sinh viên (24110370). Môi trường: AWS Academy Learner Lab, region us-east-1, LabRole.

## Mục tiêu
Dùng cache-aside và write-through với Amazon ElastiCache (Redis) để giảm tải cho RDS PostgreSQL, rồi đo hiệu quả: so sánh có/không cache, hit ratio, ảnh hưởng của TTL và cách invalidation.

## Kiến trúc
EC2 (Flask + gunicorn) ở public subnet; RDS PostgreSQL và ElastiCache Redis ở private subnet, chỉ nhận kết nối từ security group của EC2. Chi tiết và sơ đồ: [docs/architecture.md](docs/architecture.md).

![Sơ đồ kiến trúc](docs/architecture.png)

Cách dựng và chạy lại: [docs/huong-dan-chay.md](docs/huong-dan-chay.md).

## Cấu trúc thư mục
| Thư mục | Nội dung | Trạng thái |
|---|---|---|
| `docs/notes.md` | Ghi chú các dịch vụ và hai mẫu cache | Xong (tuần 1) |
| `docs/architecture.md`, `architecture.drawio`, `architecture.png` | Thiết kế và sơ đồ kiến trúc | Xong (tuần 1) |
| `docs/worklogs/` | Worklog theo ngày: việc làm và số giờ | Cập nhật theo tuần |
| `infra/setup.sh`, `infra/cleanup.sh` | Script AWS CLI dựng và xóa hạ tầng cùng cấu hình | `setup.sh` chạy thành công ngày 01-01-2027; `cleanup.sh` **chưa chạy thử** |
| `evidence/` | Ảnh console: hạ tầng và tag (tuần 1), CloudWatch (tuần 2), TTL, invalidation và xác nhận đã xóa (tuần 3) | Xem [evidence/README.md](evidence/README.md) |
| `app/` | Ứng dụng Flask: cache-aside và write-through, kèm `seed.sql` 300.000 dòng | Đã chạy trên EC2 ngày 19-12-2026 |
| `benchmark/` | Bộ đo tải, đo TTL, kiểm tra invalidation và [kết quả](benchmark/RESULTS.md) | Đo ngày 19-12 và 26-12-2026; chi phí là ước tính |

## Về hạ tầng và script
- Hạ tầng thực tế trong báo cáo tuần 1 được dựng **bằng giao diện AWS Console** (tài nguyên có hậu tố `-ui`, tag `Project=elasticache-lab`, `Owner=<mssv>`).
- EC2, RDS và ElastiCache đã **xóa ngày 26-12-2026**; VPC, subnet và security group được giữ lại.

