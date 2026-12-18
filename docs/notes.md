# Ghi chú học dịch vụ

## Amazon ElastiCache (Redis)
- Đây là dịch vụ cache lưu trong bộ nhớ, đặt phía trước database để giảm tải thời gian phản hồi.
- Cluster được tạo trong một cache subnet group, gồm các subnet của VPC. Trong lab này em dùng 2 private subnet.
- App truy cập qua endpoint và port 6379, còn quyền truy cập được kiểm soát bằng security group.
- Với lab, chỉ cần 1 node `cache.t3.micro` (loại nhỏ nhất, không có replica), Redis 7.1, tắt cluster mode và Multi-AZ. Bản dựng có mã hóa lưu trữ (at-rest) và tắt mã hóa đường truyền (TLS) vì app kết nối không dùng TLS.
- Trên CloudWatch cần chú ý các chỉ số `CacheHits`, `CacheMisses`, `CPUUtilization` và `FreeableMemory`. Hit ratio tính bằng CacheHits / (CacheHits + CacheMisses).

## Amazon RDS PostgreSQL
- RDS là database được quản lý sẵn, AWS lo việc vá lỗi và hạ tầng bên dưới; backup tự động có thể bật, nhưng trong lab em tắt (retention = 0) vì dữ liệu mẫu có thể nạp lại bằng `seed.sql`. Instance được tạo trong **DB subnet group**, yêu cầu ít nhất 2 AZ.
- Để tiết kiệm credit, lab dùng `db.t3.micro`, ổ 20 GiB gp3 (có mã hóa lưu trữ mặc định), không public và không bật Multi-AZ.
- App kết nối đến database qua endpoint, port 5432.

## Amazon EC2
- EC2 là máy chủ chạy web app (Flask + gunicorn), dùng loại `t3.micro` và đặt ở public subnet.
- Instance được gắn `LabInstanceProfile` (chính là LabRole), nên em vào máy bằng Session Manager mà không cần mở port 22.

## Amazon CloudWatch
- CloudWatch thu thập metric từ EC2, RDS và ElastiCache. Em dùng nó để theo dõi hit ratio và mức dùng CPU.

## Hai mẫu sử dụng cache

| | Cache-aside | Write-through |
|---|---|---|
| Khi đọc | Hỏi cache trước. Nếu không có thì đọc DB rồi ghi kết quả vào cache | Giống cache-aside |
| Khi ghi | Chỉ ghi vào DB (thường kèm xóa key cũ trong cache) | Ghi vào DB, sau đó ghi luôn giá trị mới vào cache |
| Ưu điểm | Đơn giản, chỉ cache những dữ liệu thật sự được đọc | Sau khi ghi, cache luôn có dữ liệu mới |
| Nhược điểm | Lần đọc đầu tiên chậm, dữ liệu có thể cũ cho đến khi hết TTL | Ghi chậm hơn, và cache có thể chứa cả dữ liệu ít ai đọc |

## TTL và invalidation
- **TTL** là thời gian sống của một key. TTL ngắn thì dữ liệu luôn mới nhưng hit ratio thấp, TTL dài thì ngược lại.
- **Invalidation** là xóa hoặc cập nhật key khi dữ liệu gốc thay đổi. Ví dụ trong app: khi sửa giá sản phẩm, em ghi đè key `product:<id>` (kiểu write-through) và xóa key `report`, vì số liệu tổng hợp lúc này đã lỗi thời.
- Sang tuần 3, em sẽ thử vài mức TTL (5 giây, 60 giây và 600 giây, đúng như script đo `run_benchmark.sh`) rồi so sánh hit ratio.

## Lưu ý về Learner Lab
- Chỉ được dùng region us-east-1 hoặc us-west-2.
- Phải dùng LabRole, không được tạo IAM user hay role mới.
- EC2 chỉ được chọn từ cỡ nano đến large.
- Nhớ xóa tài nguyên sau mỗi buổi để đỡ tốn credit.
- Mọi resource đều phải gắn tag `Project` và `Owner`.
