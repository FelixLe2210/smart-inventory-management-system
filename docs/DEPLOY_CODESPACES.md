# Demo hội đồng bằng GitHub Codespaces

Chạy React/Nginx, Spring Boot, FastAPI và SQL Server trên máy GitHub bằng Docker Compose.
Đây là môi trường demo theo phiên, không phải hosting chạy liên tục. Không cần thuê VPS hoặc mua domain.

## 1. Đưa cấu hình lên GitHub

Commit/push các file `.devcontainer/devcontainer.json`, `deploy/compose.codespaces.yml`,
`deploy/codespaces-demo.sh`, thay đổi `DevDataSeeder.java` và tài liệu lên nhánh muốn demo.
Không đưa `.env`, `.env.codespaces` hay dữ liệu thật lên GitHub.

Tại terminal repo trên máy bạn (PowerShell hoặc Git Bash), chỉ stage các thay đổi cho demo:

```text
git add -- .gitignore .devcontainer/devcontainer.json deploy/compose.codespaces.yml deploy/codespaces-demo.sh deploy/demo_smoke.py deploy/tests/test_demo_smoke.py frontend/nginx.conf backend/src/main/java/com/smartinventory/config/DevDataSeeder.java backend/src/test/java/com/smartinventory/config/DevDataSeederTest.java docs/DEPLOY_CODESPACES.md README.md
git commit -m "Add GitHub Codespaces demo setup"
git push
```

Nếu nhánh chưa có upstream, dùng `git push -u origin <ten-nhanh-hien-tai>`.

## 2. Tạo Codespace

1. Mở repo trên GitHub → **Code → Codespaces → ⋯ → New with options**.
2. Chọn nhánh đã có cấu hình mới; chọn máy **4-core / 16 GB RAM** nếu được cung cấp.
3. Tạo Codespace và chờ build ứng dụng tự chạy trong bước post-create. Cấu hình có Docker và SSH server để quản lý từ GitHub CLI. Nếu Codespace đã tồn tại từ cấu hình cũ, cần rebuild container hoặc tạo môi trường mới.

Cấu hình repo yêu cầu 4 CPU, 16 GB RAM và 32 GB ổ đĩa. Nếu tài khoản không cung cấp máy phù hợp,
kiểm tra quyền và hạn mức trong Codespaces trước khi demo.

## 3. Khởi động — một lệnh

Codespace mới tự chạy lệnh này sau khi tạo container. Dùng lại khi cần build lại hoặc thử lại sau khi sửa lỗi:

```bash
bash deploy/codespaces-demo.sh
```

Script tạo `.env.codespaces` riêng, giữ lại khi chạy lại, rồi build lần lượt ba ứng dụng,
chờ AI nạp model và backend đăng nhập được, cuối cùng nạp dữ liệu mẫu. Lần đầu cần tải image
và dependencies nên hãy thực hiện từ hôm trước. Chạy lại cùng lệnh để tiếp tục demo.

Sau khi seed, script kiểm tra giao diện và file JavaScript, deep link, đăng nhập,
đọc tồn kho SQL Server, model AI, dự báo 7/14/30 ngày, WebSocket và đề xuất cho SI-MOUSE/SI-WH1.
Chỉ khi các bước này PASS mới in thông báo sẵn sàng. Kiểm tra đề xuất cập nhật bản ghi
recommendation mẫu, không chấp nhận PO và không điều chỉnh tồn kho.

Không dùng lệnh `docker compose up` thông thường trong Codespace này: nó bỏ qua cấu hình demo,
project name và file mật khẩu riêng. Script có thể in log trong lúc build/start; không chia sẻ log nội bộ công khai.

## 4. Đăng nhập và chia sẻ link

1. Mở file `.env.codespaces` trong Explorer (bật hiển thị file ẩn nếu cần).
2. Đăng nhập `admin` bằng giá trị `DEMO_ADMIN_PASSWORD`.
   `tester` dùng `DEMO_MANAGER_PASSWORD`; `staff` dùng `DEMO_STAFF_PASSWORD`.
3. Trong tab **Ports**, mở địa chỉ cổng **8081** để kiểm tra với quyền truy cập riêng tư.
4. Khi sẵn sàng: chuột phải cổng **8081** → **Port Visibility → Public**, copy **Forwarded Address**.
5. Mở link bằng cửa sổ ẩn danh hoặc điện thoại 4G, kiểm tra đăng nhập, xuất/nhập kho, dự báo,
   tạo đề xuất/đơn hàng và realtime giữa hai cửa sổ.

Giữ protocol của cổng là **HTTP** vì Nginx bên trong chạy HTTP; link ngoài GitHub vẫn là HTTPS.
Không chia sẻ mật khẩu admin lên slide công khai. Chỉ dùng dữ liệu demo; tắt đăng ký tự do và OTP trong cấu hình này.
Backend, SQL Server và AI không publish cổng ra Codespace; chỉ forward 8081.
Origin WebSocket được script tính chính xác từ tên Codespace, không phải nhập lại URL.
Danh sách CORS chỉ cho phép domain demo và `http://localhost:8081`, là Origin mà proxy
GitHub chuyển vào khi truy cập domain đó. Không dùng wildcard hoặc tắt kiểm tra CORS.

Mật khẩu demo chỉ áp dụng khi tạo tài khoản lần đầu. Sửa file env không đổi mật khẩu tài khoản đã tồn tại.
Không xóa file `.env.codespaces` khi còn database; giữ cả thông tin xác thực và dữ liệu.

## 5. AI và dữ liệu

Database mới chứa dữ liệu mẫu SI-* mô phỏng. Model `.joblib` trên laptop không được Git theo dõi;
với volume model trống, AI tự train baseline bằng dữ liệu mô phỏng. Không trình bày baseline này
như model đã được kiểm định trên dữ liệu thật/Kaggle.

Nếu cần đúng model đã chuẩn bị, chỉ chuyển artifact do bạn tin cậy vào Codespace rồi copy
vào volume và khởi động lại AI bằng đúng project/config của script. Cần thử tương thích phiên bản
scikit-learn trước buổi bảo vệ. Không cần bước này để chạy demo baseline mặc định.

SQL Server Developer trong cấu hình này chỉ dùng cho phát triển/kiểm thử/demo, không dùng cho khách hàng thật.

## 6. Dừng và tiếp tục

```bash
bash deploy/codespaces-demo.sh stop
```

Lệnh này giữ volume nhưng **chưa dừng máy Codespace**. Sau đó mở menu Codespaces trên GitHub
và chọn **Stop codespace** để dừng tính giờ compute. Storage vẫn được tính khi Codespace tồn tại.
Muốn demo tiếp, mở lại cùng Codespace và chạy lệnh khởi động. Codespace có thể tự dừng khi không hoạt động;
mở trước buổi bảo vệ 20–30 phút. Link không hoạt động khi Codespace đã dừng.

Cấu hình `postStartCommand` tự gọi `resume` khi mở lại Codespace đã triển khai.
Lệnh này dùng image và volume hiện có, không build lại hoặc đổi mật khẩu. Healthcheck
chờ SQL Server/AI/backend sẵn sàng; Nginx tự phân giải lại địa chỉ backend sau khi container được tạo lại.

Kiểm tra hoặc sao lưu theo nhu cầu:

```bash
bash deploy/codespaces-demo.sh status
bash deploy/codespaces-demo.sh check
bash deploy/codespaces-demo.sh check-public  # sau khi chuyển port 8081 sang Public
bash deploy/codespaces-demo.sh verify        # thêm bước tính lại recommendation mẫu
bash deploy/codespaces-demo.sh backup
```

`check` đọc dữ liệu và tính dự báo, không thay đổi tồn kho hoặc PO. `verify` tính lại đề xuất
cho SI-MOUSE/SI-WH1. `backup` tạo `.demo-backups/<UTC>/` gồm SQL Server `.bak` có CHECKSUM,
model, revision và file env riêng. Tải bản sao lưu về laptop; thư mục có secrets nên không commit
hay đưa lên cổng nộp. Sao lưu này chưa thay thế một lần kiểm thử khôi phục thành công.
Log container được xoay vòng (5 MB × 2 mỗi dịch vụ) để tránh chiếm hết disk khi demo lâu.

Đừng xóa Codespace hoặc volume nếu cần giữ dữ liệu. Chỉ xóa Codespace sau khi đã lưu mọi thứ cần giữ.

GitHub Free cá nhân hiện có 120 core-hours và 15 GB-month mỗi tháng: máy 4-core tương đương
khoảng 30 giờ chạy nếu chưa tiêu hạn mức khác. Đây không phải 30 giờ hosting miễn phí bảo đảm;
storage/image/data cũng sử dụng quota. Kiểm tra **Settings → Billing and licensing → Usage** trước khi demo.
Giữ ngân sách Codespaces trả phí ở **0 USD** và bật dừng khi đạt hạn mức, hoặc không thêm
phương thức thanh toán. Nếu hết quota, dừng triển khai; không nâng gói hoặc bật thanh toán tự động.

## 7. Xử lý lỗi

```bash
bash deploy/codespaces-demo.sh logs
```

- Docker chưa sẵn sàng: chờ Codespace khởi động, hoặc rebuild container nếu đang dùng cấu hình cũ.
- Hết RAM/disk: kiểm tra machine type và storage trong Codespaces; không xóa volume để chữa lỗi.
- 502 lúc đầu: backend/Flyway/AI có thể chưa sẵn sàng; xem logs, chạy lại script sau khi sửa nguyên nhân.
- Đăng nhập thất bại trên DB cũ: kiểm tra mật khẩu đã dùng lần đầu, không đổi ngẫu nhiên secrets trong env.
- Realtime không nối: kiểm tra đang chạy bằng script và dùng URL cổng 8081 của chính Codespace đó.
- Link yêu cầu GitHub login: cổng vẫn Private; chuyển Public khi muốn chia sẻ cho hội đồng.
- Hết hạn mức: kiểm tra quota, dùng bản Docker trên laptop làm phương án dự phòng.

## Tham khảo

- [Dev containers](https://docs.github.com/en/codespaces/setting-up-your-project-for-codespaces/adding-a-dev-container-configuration/introduction-to-dev-containers)
- [Port forwarding](https://docs.github.com/en/codespaces/developing-in-a-codespace/forwarding-ports-in-your-codespace)
- [Codespaces quota/billing](https://docs.github.com/en/billing/concepts/product-billing/github-codespaces)
