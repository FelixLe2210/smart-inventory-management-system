# Kiểm tra trước nộp

Ngày thực hiện: 13/12/2026 (Asia/Saigon).

| Kiểm tra | Kết quả |
|---|---|
| Frontend: `npm test` | 131 passed |
| Frontend: `npm run build` | Thành công |
| Backend: `.\mvnw.cmd -B test` | 259 tests, 0 failures/errors/skipped |
| AI: `python -m pytest -q` | 239 passed |
| Deploy: `python -m unittest discover -s deploy/tests -v` | 5 passed |
| `git diff --check` | Không có lỗi whitespace |

Tổng cộng 634 kiểm thử đạt. Backend dùng JDK 17; AI dùng virtual environment hiện có của máy. Bộ test không thay thế UAT trên trình duyệt và kiểm thử với SQL Server thật. AI có cảnh báo deprecated từ pandas và FastAPI/Starlette; không chặn kiểm thử hiện tại.

## Dọn dẹp và tài liệu

- Xóa placeholder `.gitkeep` trong thư mục đã có nội dung và hai thư mục tài liệu rỗng `docs/architecture`, `docs/database`. Giữ placeholder cho `data/` và `models/`.
- Loại `output/`, coverage và cache công cụ khỏi Git. Giữ bản xuất thuyết trình cục bộ.
- Dọn log backend và cache Python sinh tự động; giữ dependency và dữ liệu/model để tiếp tục chạy demo.
- Bổ sung README: kiến trúc, cây thư mục, quy trình chạy/demo, địa chỉ dịch vụ, môi trường local, vận hành, xử lý lỗi và phạm vi gói nộp.
- Sửa Maven Wrapper Windows: xử lý `Target` rỗng khi thư mục cache Maven không phải symlink. Wrapper đã khởi động và chạy toàn bộ test thành công.
- Chuẩn hóa Maven Wrapper Linux về LF để dùng được khi giải nén ZIP trên Linux/Codespaces.
- Đồng bộ báo cáo kiểm thử chính với 634 test; thêm 5 test công cụ triển khai vào CI.
- Thêm `deploy/package-submission.ps1` để xuất ZIP từ working tree, giữ dotfile cần cho CI/Maven/Codespaces và tạo checksum SHA-256.
- Kiểm tra gói nộp: 472 file nguồn; không có file env bí mật, log, model nhị phân hoặc cache bị cấm; không phát hiện mẫu private key/GitHub token. Kiểm tra mẫu không thay thế kiểm toán bảo mật toàn diện.
- Các liên kết tương đối trong README gốc, README AI, báo cáo này và báo cáo kiểm thử đều trỏ đến file tồn tại.

## Phần cần xác nhận khi Docker hoạt động

Docker Engine chưa chạy trong phiên kiểm tra này; chưa xác nhận lại toàn hệ thống bằng Compose. Chạy từ gốc repo:

Đây là phương án kiểm tra local tùy chọn. Nếu sử dụng bản đã triển khai trên Codespaces, không cần khởi động Docker trên laptop; kiểm tra tại terminal Codespaces bằng `bash deploy/codespaces-demo.sh status` và `bash deploy/codespaces-demo.sh check-public`. Codespaces vẫn sử dụng Docker Compose nên phải giữ các file cấu hình Docker trong mã nguồn.

```bash
docker compose up -d --build
docker compose ps -a
curl http://localhost:8080/api/health
docker compose --profile tools run --rm --no-deps db-seed
```

Sau khi backend sẵn sàng, kiểm tra trên web: đăng nhập, nhập/xuất/chuyển kho, dự báo đủ 7/14/30 ngày, đề xuất đặt hàng và cập nhật realtime. Chỉ seed trên môi trường demo. Biên bản demo cũ trong `DEPLOYMENT_VERIFICATION.md` mang ngày 07/12/2026, không phải kết quả kiểm tra lại ngày hôm nay.
