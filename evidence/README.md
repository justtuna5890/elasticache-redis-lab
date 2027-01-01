# Bằng chứng

Tài khoản AWS Academy Learner Lab `5048-4819-8650`, region `us-east-1` (N. Virginia). Account ID và region hiện ở góc trên phải mỗi ảnh console.

## Thời gian
- Console AWS không hiện đồng hồ. Với ảnh tuần 1, mốc thời gian là lúc lưu file ảnh: **18-12-2026, khoảng 20:29 đến 20:45 (GMT+7)**. Ảnh 16 chụp trang Learner Lab cùng buổi (bộ đếm phiên còn 03:40).
- Ảnh CloudWatch tuần 2 chụp và đo ngày **19-12-2026**, trục thời gian trên biểu đồ là **UTC**.

## Tuần 1: hạ tầng và tag (`week1/`)
| Ảnh | Nội dung |
|---|---|
| [01](week1/01-vpc.jpg) | VPC `elasticache-ui-vpc`, lọc theo tag Project |
| [02](week1/02-subnets.jpg) | 3 subnet: 1 public, 2 private (1a, 1b) |
| [03](week1/03-internet-gateway.jpg) | Internet Gateway gắn vào VPC |
| [04](week1/04-route-tables.jpg) | Route table public và 2 private |
| [05](week1/05-security-groups.jpg) | 3 security group app, db, redis |
| [06](week1/06-sg-db-inbound-5432.jpg) | SG db: một inbound rule TCP 5432 |
| [07](week1/07-ec2-summary.jpg), [08](week1/08-ec2-tags.jpg) | EC2 t3.micro và tag |
| [09](week1/09-rds.jpg), [14](week1/14-rds-tags.jpg) | RDS PostgreSQL và tag |
| [10](week1/10-elasticache.jpg), [15](week1/15-elasticache-tags.jpg) | ElastiCache Redis 7.1 và tag |
| [11](week1/11-vpc-tags.jpg), [12](week1/12-subnet-private1-tags.jpg), [13](week1/13-sg-app-tags.jpg) | Tag của VPC, subnet private1, SG app |
| [16](week1/16-learner-lab-gio-va-chi-phi.jpg) | Learner Lab: bộ đếm phiên và chi phí |

## Tuần 2: CloudWatch khi đo (`week2/`)
| Ảnh | Nội dung |
|---|---|
| [17](week2/17-cloudwatch-rds-cpu-connections.jpg) | RDS: CPU và số kết nối, lần đo đầy đủ |
| [18](week2/18-cloudwatch-redis-hits-misses-cpu.jpg) | Redis: CacheHits, CacheMisses, CPU |
| [19](week2/19-cloudwatch-rds-report-chay-lai.jpg) | RDS khi chạy lại `report` không cache và có cache |

## Tuần 3: invalidation và TTL, 26-12-2026 (`week3/`)
Thời gian trên ảnh là UTC.

| Ảnh | Nội dung |
|---|---|
| [20](week3/20-invalidation.jpg) | Kiểm tra invalidation, bước 3 đến 8 |
| [21](week3/21-invalidation-report.jpg) | Bước 1, 2 và kiểm tra lại cache `report` |
| [22a](week3/22a-ttl-5-va-30.jpg) | Kết quả đo TTL 5 và 30 giây (chụp khi lượt 120 giây đang chạy) |
| [22](week3/22-ttl-ket-qua.jpg) | Kết quả đo TTL 30 và 120 giây |
| [23](week3/23-cloudwatch-rds-ttl.jpg) | RDS: CPU và số kết nối khi đo TTL |
| [24](week3/24-cloudwatch-redis-ttl.jpg) | Redis: CacheHits, CacheMisses, CPU khi đo TTL |
| [25](week3/25-da-xoa-rds.jpg) | Sau khi dọn: RDS không còn database nào |
| [26](week3/26-da-xoa-redis.jpg) | Sau khi dọn: ElastiCache không còn Redis nào |
| [27](week3/27-da-xoa-ec2.jpg) | Sau khi dọn: EC2 ở trạng thái Terminated |

Ngày 26-12-2026 đã xóa EC2, RDS (không giữ snapshot) và ElastiCache (không backup). VPC, subnet và security group được giữ lại.

## Tuần 4: dựng lại bằng script (`week4/`), ngày 01-01-2027

| Ảnh | Nội dung |
|---|---|
| [28](week4/28-setup-sh.jpg) | `infra/setup.sh` chạy xong trong CloudShell |
| [29](week4/29-invalidation-chay-lai.jpg) | Kiểm tra invalidation trên hạ tầng mới |
