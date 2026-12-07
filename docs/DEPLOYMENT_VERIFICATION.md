# Smart Inventory — bản demo công khai

Ngày kiểm tra: 07/12/2026 (UTC+07:00).

## Truy cập

- Ứng dụng: https://smart-inventory-live-v6r5qp6gg6vh7g-8081.app.github.dev
- Mở lại máy demo: https://smart-inventory-live-v6r5qp6gg6vh7g.github.dev
- Codespace: `smart-inventory-live-v6r5qp6gg6vh7g`.
- Nhánh: `codex/deploy-demo-20261206`.
- Tài khoản demo có mật khẩu riêng. Thông tin được lưu riêng trên laptop trong `.review/deployment/DEMO_ACCESS.txt`; không đưa vào repo.

## Kết quả đã thực hiện

Frontend/Nginx, Spring Boot, FastAPI và SQL Server đều có trạng thái healthy.
Kiểm tra từ laptop qua URL HTTPS công khai đã PASS đủ 9 nhóm:

1. Bundle JavaScript và đường dẫn SPA.
2. Health backend; đăng ký tự do và đăng nhập điện thoại được tắt cho demo công khai.
3. Đăng nhập admin bằng mật khẩu riêng; đọc tồn kho từ SQL Server và dữ liệu SI-*.
4. Backend kết nối được model của AI service.
5. Dự báo đủ 7 ngày, giá trị hữu hạn và không âm.
6. Dự báo đủ 14 ngày.
7. Dự báo đủ 30 ngày.
8. WebSocket xác thực qua HTTPS: CONNECTED và PONG.
9. Tính đề xuất đặt hàng cho SI-MOUSE/SI-WH1; không chấp nhận PO hoặc điều chỉnh tồn kho trong smoke check.

Đã sửa CORS theo Origin thực tế mà proxy Codespaces chuyển vào: `http://localhost:8081`.
Backend đã được tạo lại và các kiểm tra sau đó đều đạt; Nginx tự cập nhật địa chỉ container.
Kết quả này không thay thế toàn bộ UAT trên trình duyệt, load test hoặc xác nhận vận hành production.

## Mở lại và dừng

Máy hiện có thời gian tự nghỉ **30 phút không hoạt động**. URL ngừng phục vụ khi Codespace dừng.
Trước buổi bảo vệ, mở link máy demo ở trên và chờ post-start tự chạy `resume`.
Trong terminal Codespaces có thể chạy:

```bash
bash deploy/codespaces-demo.sh resume
bash deploy/codespaces-demo.sh check-public
bash deploy/codespaces-demo.sh status
```

Lần đầu đã build xong; tiếp tục dùng cùng Codespace và volume. Không cần tạo máy mới để mở lại.
Sau buổi demo, chọn Stop codespace trên GitHub để dừng tính giờ compute.
Storage vẫn được đo khi máy dừng. Giữ mức chi tiêu trả phí Codespaces ở 0 USD như đã xác nhận.
Đây là demo theo hạn mức miễn phí, không phải hosting 24/7 hoặc cam kết SLA.

## Sao lưu

SQL Server đã tạo bản backup COPY_ONLY với CHECKSUM; model và cấu hình riêng cũng đã được lưu.
Archive đã tải về laptop tại `.review/deployment/smart-inventory-backup-20261207.tar.gz`.
Đã kiểm tra SHA-256 của đủ 4 tệp trong archive. Chưa thực hiện một lần restore hoàn chỉnh.
Archive có chứa secrets; chỉ giữ riêng, không nộp lên cổng tài liệu hoặc commit Git.

## Giới hạn cấu hình

Đăng nhập bằng tài khoản/mật khẩu và các luồng kho/AI nêu trên đã được kiểm tra.
Google, Facebook và SMS cần cấu hình nhà cung cấp riêng; không bật khi chưa có cấu hình đó.
Dữ liệu SI-* là dữ liệu mô phỏng. Model khởi tạo trên máy mới là baseline demo;
không coi đây là bằng chứng đã kiểm định trên dữ liệu doanh nghiệp.
