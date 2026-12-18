# Thiết kế kiến trúc

Sơ đồ gốc nằm trong [architecture.drawio](architecture.drawio) (mở bằng draw.io / diagrams.net), ảnh xuất ra là `architecture.png`.

![Sơ đồ kiến trúc](architecture.png)

## Các thành phần

| Thành phần | Cấu hình | Vị trí |
|---|---|---|
| VPC | `10.0.0.0/16`, region us-east-1 | Toàn hệ thống |
| Internet Gateway | Gắn vào VPC để public subnet có thể ra và vào Internet | Gắn với VPC |
| Public subnet | `10.0.1.0/24` (us-east-1a), route `0.0.0.0/0` qua Internet Gateway | Trong VPC |
| Private subnet 1 và 2 | `10.0.2.0/24` (1a) và `10.0.3.0/24` (1b), không có route ra Internet | Trong VPC |
| EC2 web app | `t3.micro`, Amazon Linux 2023, Flask + gunicorn, gắn `LabInstanceProfile` | Public subnet |
| RDS PostgreSQL | `db.t3.micro`, 20 GiB gp3, không public, không Multi-AZ, tắt backup tự động | Private subnet |
| ElastiCache Redis | `cache.t3.micro`, Redis 7.1, 1 node, không replica, tắt TLS | Private subnet |
| CloudWatch | Theo dõi hit ratio, CPU và độ trễ | Dịch vụ giám sát chung |

## Security group

| Group | Quy tắc cho phép kết nối vào |
|---|---|
| `app` (EC2) | Không mở port 22, vào máy bằng Session Manager. Port 5000 chỉ mở khi cần demo, và chỉ cho IP của mình |
| `db` (RDS) | TCP 5432, chỉ nhận từ security group `app` |
| `redis` (ElastiCache) | TCP 6379, chỉ nhận từ security group `app` |

## Luồng dữ liệu

1. Người dùng gọi API trên EC2.
2. **Khi đọc (cache-aside):** EC2 hỏi Redis trước. Nếu có thì trả về ngay. Nếu không, EC2 đọc từ RDS rồi ghi kết quả vào Redis kèm TTL.
3. **Khi ghi (write-through):** EC2 cập nhật RDS, sau đó ghi giá trị mới vào Redis và xóa key báo cáo tổng hợp.
4. CloudWatch thu thập metric để tính cache hit ratio.

## Lý do thiết kế

- Redis và RDS nằm ở private subnet nên không ai truy cập trực tiếp từ Internet được, chỉ có EC2 kết nối tới. Đề bài cũng yêu cầu Redis phải ở private subnet.
- DB subnet group cần ít nhất 2 AZ, vì vậy mình tạo 2 private subnet.
- Để tiết kiệm credit của Learner Lab, mình chọn node nhỏ nhất, không bật Multi-AZ và xóa tài nguyên sau mỗi buổi.
- Phân quyền bằng LabRole và LabInstanceProfile, vì Learner Lab không cho tạo IAM user hay role mới.
- Mọi resource đều gắn tag `Project` và `Owner` để dễ theo dõi và dọn dẹp.