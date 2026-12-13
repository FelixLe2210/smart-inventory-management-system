# Smart Inventory Management System for Demand Forecasting and Reorder Recommendation

Hệ thống quản lý kho thông minh: theo dõi tồn kho theo thời gian thực, dự báo nhu cầu bán hàng và đề xuất số lượng đặt hàng bằng học máy.

## Chức năng chính

- **Quản lý kho:** sản phẩm, nhóm hàng, nhà cung cấp, kho; nhập, xuất, điều chỉnh, chuyển kho; lịch sử giao dịch với số dư trước và sau.
- **Cảnh báo và thông báo thời gian thực** (WebSocket): tồn thấp, hết hàng, thay đổi đơn đặt hàng.
- **AI #1, dự báo nhu cầu:** dự báo 7, 14 hoặc 30 ngày cho từng sản phẩm, kèm khoảng tin cậy; dùng lịch sử xuất kho thật của hệ thống.
- **AI #2, đề xuất đặt hàng:** tính thời gian giao, tồn an toàn, điểm đặt hàng lại, rủi ro thiếu hàng và số lượng nên đặt; chấp nhận đề xuất sẽ sinh đơn đặt hàng nháp.
- **Đơn đặt hàng:** Nháp, Đã gửi, Nhận một phần, Đã nhận đủ (hoặc Đã hủy); nhận hàng cập nhật tồn kho.
- **Tài khoản và phân quyền:** đăng nhập bằng tên đăng nhập, email, số điện thoại (OTP), Google, Facebook; bốn vai trò ADMIN, MANAGER, STAFF, VIEWER (ADMIN đổi vai trò và khóa tài khoản ngay trên giao diện); khóa tạm thời khi nhập sai mật khẩu nhiều lần.

## Công nghệ

| Lớp | Công nghệ |
|---|---|
| Giao diện | React 18, Vite, Tailwind CSS |
| Backend | Java 17, Spring Boot 3.5, Spring Security (JWT), Flyway, WebSocket |
| Cơ sở dữ liệu | Microsoft SQL Server 2022 |
| Dịch vụ AI | Python, FastAPI, scikit-learn (Random Forest cho dự báo) |
| Triển khai | Docker Compose |

Kết quả đánh giá mô hình trên dữ liệu công khai: `docs/ai/MODEL_EVALUATION_KAGGLE.md`.

## Demo miễn phí trên GitHub Codespaces

Codespaces là môi trường triển khai; hệ thống vẫn chạy bằng Docker Compose bên trong Codespace. Khi dùng bản demo đã triển khai, không cần chạy Docker trên laptop. Cần giữ `docker-compose.yml`, `deploy/compose.codespaces.yml`, các `Dockerfile` và `.dockerignore` để Codespace khởi động lại hoặc build lại được.

Mở repo trên GitHub → **Code → Codespaces → New with options** → chọn máy **4-core**.
Trong terminal Codespace chạy:

```bash
bash deploy/codespaces-demo.sh
```

Script build toàn bộ hệ thống, cấu hình domain, tạo mật khẩu riêng trong `.env.codespaces`,
và nạp dữ liệu mẫu. Mở tab **Ports**, cổng **8081** → **Port Visibility → Public** rồi sao chép link.
Chỉ dùng dữ liệu demo. Dừng Codespace khi xong để tiết kiệm hạn mức miễn phí.
Hướng dẫn và xử lý lỗi: [docs/DEPLOY_CODESPACES.md](docs/DEPLOY_CODESPACES.md).

## Chạy bằng Docker trên máy cá nhân (tùy chọn)

Yêu cầu Docker Desktop.

```bash
cp docker.env.example .env      # đổi mật khẩu và JWT_SECRET trước khi đưa lên máy chủ thật
docker compose up -d --build
```

Mở `http://localhost:8081`. Ở chế độ phát triển (`SPRING_PROFILES_ACTIVE=dev`, mặc định của compose) hệ thống tự tạo ba tài khoản: `admin / Admin@123`, `tester / Tester@123` (MANAGER), `staff / Staff@123`.

Nạp dữ liệu mẫu (chạy sau khi backend đã khởi động ít nhất một lần):

```bash
docker compose --profile tools run --rm --no-deps db-seed
```

Triển khai thật: đặt `SPRING_PROFILES_ACTIVE=prod` và các biến trong `docs/SECURITY.md`; profile này không tạo tài khoản mẫu.

## Chạy từng thành phần để phát triển

### Cơ sở dữ liệu

SQL Server chạy ở `localhost:1435` (có thể dùng `docker compose up -d mssql db-init`). Flyway tạo bảng khi backend khởi động.

### Backend

Yêu cầu JDK 17.

```bash
cd backend
./mvnw spring-boot:run          # Windows: .\mvnw.cmd spring-boot:run
```

Chạy ở `http://localhost:8080`, profile `dev`. Biến môi trường: `DB_URL`, `DB_USERNAME`, `DB_PASSWORD`, `JWT_SECRET`, `AI_SERVICE_BASE_URL`.

### Dịch vụ AI

Yêu cầu Python 3.11 trở lên.

```bash
cd ai-service
pip install -r requirements.txt
uvicorn app.main:app --port 8000
```

### Giao diện

Yêu cầu Node.js 18 trở lên.

```bash
cd frontend
npm ci
npm run dev
```

Chạy ở `http://localhost:5173`.

## Kiểm thử

```bash
# Mỗi dòng bắt đầu từ thư mục gốc repo (terminal riêng).
(cd backend && ./mvnw test)
(cd ai-service && python -m pytest -q)
(cd frontend && npm test && npm run build)
```

PowerShell: mở terminal tại từng thư mục rồi chạy `.\mvnw.cmd test` (backend), `python -m pytest -q` (AI), `npm test` và `npm run build` (frontend). Kết quả kiểm tra gần nhất: **634 kiểm thử đạt**, frontend build thành công ngày **13/12/2026**; xem [biên bản](docs/SUBMISSION_CHECK.md) để biết phạm vi và giới hạn.

## Dữ liệu và mô hình

- Dữ liệu mẫu để chạy thử: `deploy/sample-data/`.
- Chuẩn bị dữ liệu, huấn luyện và đánh giá mô hình: `docs/DATA_GUIDE.md`.
- Đo sai số theo độ dài dự báo (1 đến 30 ngày): `python -m data_prep.s10_horizon_evaluation` trong `ai-service`.

## Tài liệu

- `docs/USER_MANUAL.md`: hướng dẫn sử dụng.
- `docs/OPERATIONS_GUIDE.md`: vận hành, API chính, triển khai, xử lý lỗi.
- `docs/PRESENTATION_GUIDE.md`: kịch bản trình bày và câu hỏi bảo vệ.
- `docs/SECURITY.md`: phân quyền, khóa đăng nhập, cấu hình production.
- `docs/AUTH_SETUP.md`: cấu hình đăng nhập (Google, Facebook, OTP).
- `docs/REALTIME.md`: kênh thời gian thực.
- `docs/DATA_GUIDE.md`: dữ liệu và mô hình.
- `docs/TEST_REPORT.md`: kết quả kiểm thử.
- `docs/api/API_CONVENTIONS.md`: quy ước API.

## Kiến trúc và cấu trúc thư mục

Trình duyệt gọi React/Nginx; Nginx chuyển API và WebSocket đến Spring Boot. Backend quản lý SQL Server và gọi FastAPI để dự báo, tính đề xuất đặt hàng.

```text
.
├── .devcontainer/              # Môi trường GitHub Codespaces
├── .github/workflows/ci.yml    # CI cho ba thành phần
├── ai-service/
│   ├── app/
│   │   ├── api/               # Health, forecast, reorder
│   │   ├── ml/                # Feature, pipeline, model registry/store
│   │   ├── schemas/           # Request/response
│   │   └── services/          # Dự báo và quy tắc đặt hàng
│   ├── data_prep/             # Làm sạch, EDA, baseline, đánh giá
│   ├── tests/                 # pytest
│   ├── requirements.txt
│   └── run_data_prep.py
├── backend/
│   ├── .mvn/wrapper/          # Maven Wrapper: cần giữ khi nộp
│   ├── src/main/java/com/smartinventory/
│   │   ├── config/            # Security, CORS, dữ liệu dev
│   │   ├── controller/        # REST API
│   │   ├── dto/               # Dữ liệu trao đổi API
│   │   ├── exception/         # Xử lý lỗi tập trung
│   │   ├── model/             # Entity JPA
│   │   ├── realtime/          # Sự kiện và WebSocket
│   │   ├── repository/        # Truy vấn dữ liệu
│   │   ├── security/          # JWT, social login, giới hạn đăng nhập
│   │   └── service/           # Nghiệp vụ và tích hợp AI
│   ├── src/main/resources/
│   │   ├── db/migration/      # Flyway migration SQL
│   │   └── application*.yml   # Cấu hình chung, dev, prod
│   ├── src/test/              # JUnit / Spring tests
│   └── pom.xml
├── frontend/
│   ├── src/
│   │   ├── api/               # HTTP client theo nghiệp vụ
│   │   ├── components/        # Layout, auth, thành phần dùng chung
│   │   ├── hooks/             # State và tải dữ liệu
│   │   ├── pages/             # Màn hình nghiệp vụ
│   │   ├── realtime/          # WebSocket
│   │   ├── theme/             # Chế độ sáng/tối
│   │   └── utils/             # Hàm nghiệp vụ và test *.test.mjs
│   ├── scripts/               # Sinh CSS theme
│   ├── nginx.conf             # SPA, reverse proxy API/WebSocket
│   └── package-lock.json      # Khóa dependency cho npm ci
├── deploy/
│   ├── sample-data/           # Seed, reset, xuất dữ liệu AI
│   ├── tests/                 # Test công cụ triển khai
│   ├── codespaces-demo.sh
│   ├── compose.codespaces.yml
│   └── demo_smoke.py
├── docs/
│   ├── ai/                    # Báo cáo mô hình và EDA
│   ├── api/                   # Contract, collection và E2E script
│   └── *.md                   # Sử dụng, vận hành, bảo mật, kiểm thử
├── postman/                   # Cấu hình workspace API
├── data/                      # Dữ liệu cục bộ sinh bởi pipeline
├── models/                    # Model sinh khi chạy
├── docker-compose.yml
├── docker.env.example
└── README.md
```

## Chạy lần đầu và demo

1. Khởi động Docker Desktop ở chế độ Linux containers. Sao chép file cấu hình như hướng dẫn trên; PowerShell dùng `Copy-Item docker.env.example .env`. Giữ cấu hình hiện có nếu đã có `.env`.
2. Chạy `docker compose up -d --build`, kiểm tra `docker compose ps -a`. `db-init` kết thúc với mã 0 là bình thường.
3. Chờ backend hoàn tất Flyway; kiểm tra `curl http://localhost:8080/api/health`, sau đó chạy lệnh `db-seed` ở trên.
4. Mở web và demo: dữ liệu danh mục → nhập/xuất/chuyển kho → cảnh báo → dự báo → đề xuất → đơn đặt hàng → nhận hàng, kiểm tra tồn kho.

| Thành phần | Địa chỉ mặc định |
|---|---|
| Web Docker | `http://localhost:8081` |
| Web Vite | `http://localhost:5173` |
| Backend health | `http://localhost:8080/api/health` |
| AI health khi chạy Python local | `http://localhost:8000/api/health` |
| AI Swagger khi chạy Python local | `http://localhost:8000/docs` |
| SQL Server | `localhost:1435`, database `smart_inventory` |

Compose không mở cổng AI ra host. Backend gọi AI qua mạng nội bộ. Health backend xác nhận ứng dụng phản hồi; kiểm tra thêm luồng dự báo để xác nhận tích hợp AI.

Khi chạy từng thành phần, dùng terminal riêng; khuyến nghị Node.js 20, Python 3.11 và JDK 17 tương ứng CI. Tạo môi trường Python bằng `python -m venv .venv` trong `ai-service`, kích hoạt bằng `.\.venv\Scripts\Activate.ps1` trên PowerShell hoặc `source .venv/bin/activate` trên Linux/macOS, sau đó cài requirements.

Backend đọc biến môi trường của tiến trình; `.env` gốc được Compose tự đọc. Script `backend/run-backend.ps1` nạp `.env` trong thư mục backend, có thể tạo từ `backend/.env.example`.

## Vận hành và xử lý lỗi

```bash
docker compose logs --tail=100 backend ai-service
docker compose logs --tail=100 mssql db-init
docker compose stop          # Tạm dừng
docker compose start         # Chạy lại container đã tạo
docker compose down          # Gỡ container/mạng, giữ volume
```

- Cổng bị chiếm: đổi `WEB_PORT`, `BACKEND_PORT`, `MSSQL_PORT` trong `.env`. Nếu chạy trực tiếp, cập nhật `DB_URL` và proxy Vite tương ứng.
- Lỗi đăng nhập DB: kiểm tra log SQL Server và `db-init`; sửa `.env` không tự đổi mật khẩu DB đã tồn tại trong volume.
- Web mở nhưng API lỗi: kiểm tra backend health và log frontend/Nginx.
- Dự báo lần đầu chậm: AI tự huấn luyện baseline bằng dữ liệu mô phỏng nếu chưa có model hợp lệ. Baseline phục vụ demo; độ chính xác thực tế cần đánh giá bằng lịch sử bán hàng phù hợp.
- Google/Facebook cần cấu hình OAuth theo `docs/AUTH_SETUP.md`. OTP dev phục vụ thử nghiệm; triển khai thật cần cấu hình SMS và tắt dev mode.

Không dùng `docker compose down -v` để dừng thông thường: tùy chọn này xóa volume SQL Server và model.

## Chuẩn bị mã nguồn nộp

Tạo ZIP sạch bằng PowerShell 7: `pwsh -File deploy/package-submission.ps1`. Gói ZIP và checksum SHA-256 nằm trong `output/`. Script lấy source hiện tại (kể cả file mới không bị ignore), giữ dotfile cần thiết, loại dependency, secrets và đầu ra cục bộ.

Giữ source, test, migration, script triển khai, Dockerfile, Maven Wrapper, lockfile và tài liệu. Loại `.env`, thông tin đăng nhập riêng, dữ liệu thật, `node_modules/`, `.venv/`, `target/`, `dist/`, cache và `output/` khỏi gói mã nguồn. `.gitignore` đã loại các mục này khỏi Git; khi nén thủ công cũng cần loại tương ứng. Bản xuất slide/PDF trong `output/` vẫn được giữ cục bộ.

Chạy từng lệnh kiểm thử ở thư mục thành phần tương ứng, bắt đầu từ gốc repo cho mỗi lệnh. Kiểm thử công cụ triển khai từ gốc: `python -m unittest discover -s deploy/tests -v`. Xem [báo cáo kiểm tra trước nộp](docs/SUBMISSION_CHECK.md).

Tài liệu bổ sung: [Codespaces](docs/DEPLOY_CODESPACES.md), [biên bản demo ngày 07/12/2026](docs/DEPLOYMENT_VERIFICATION.md), [đánh giá theo horizon](docs/ai/HORIZON_EVALUATION.md). Biên bản ghi nhận lần kiểm tra đã thực hiện; URL Codespaces phụ thuộc trạng thái máy demo.
