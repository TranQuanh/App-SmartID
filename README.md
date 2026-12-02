# CCCD VLM Extraction — SmartID

Trích xuất thông tin thẻ **Căn cước công dân (CCCD)** tiếng Việt bằng
Vision-Language Model fine-tune **QLoRA 4-bit**, kèm ứng dụng di động e-KYC
**SmartID** (đăng nhập, quét 2 mặt thẻ, đối chiếu, nộp hồ sơ, xuất PDF, quản trị).
Model chạy được trên một GPU nhỏ (Colab T4 15GB / L4 24GB).

## Mục lục

- [Cấu trúc dự án](#cấu-trúc-dự-án)
- [Kiến trúc tổng quan](#kiến-trúc-tổng-quan)
- [Backend (FastAPI)](#backend-fastapi)
- [Frontend (Flutter)](#frontend-flutter)
- [Khởi động toàn bộ hệ thống](#khởi-động-toàn-bộ-hệ-thống)
- [Vòng đời ML](#vòng-đời-ml--4-giai-đoạn)
- [Điểm thiết kế nổi bật](#điểm-thiết-kế-nổi-bật)

## Cấu trúc dự án

| Thư mục | Vai trò | Ngôn ngữ |
|---|---|---|
| [`frontend/`](frontend/) | App Flutter SmartID: đăng nhập / đăng ký / quên mật khẩu, quét 2 mặt thẻ, đối chiếu, nộp hồ sơ, xuất PDF, Profile CCCD, khu quản trị (admin) | Dart |
| [`backend/`](backend/) | Service FastAPI: API nghiệp vụ `/api/v1/*` (xác thực JWT, phân quyền, hồ sơ, Profile, nhật ký) + **proxy** `/extract-cccd/*` chuyển ảnh sang máy chủ AI trên Colab | Python |
| [`model/`](model/) | Pipeline ML: gán nhãn → huấn luyện → đánh giá → so sánh kiến trúc | Python |

Thư mục phụ: [`docs/`](docs/) (kiến trúc, kế hoạch so sánh, changelog, phân tích
kết quả), `data/` · `checkpoints/` · `result_*/` (dữ liệu và artifact, không commit).

Ở gốc còn ba thư mục **shim** — `src/`, `app/`, `scripts/` — không chứa mã nguồn,
chỉ trỏ về vị trí thật để mọi lệnh và notebook Colab cũ vẫn chạy nguyên vẹn.
Sửa code ở `model/` và `backend/`, đừng sửa shim.

```
frontend/  lib/{core,data,features}/     ← app Flutter
backend/   main.py  schema.sql  ...       ← FastAPI (shim: app/)
model/     src/  scripts/  notebooks/    ← pipeline ML (shim: src/, scripts/)
docs/      ARCHITECTURE · CHANGELOG · VLM_COMPARISON_PLAN · Discussion
```

## Kiến trúc tổng quan

```
App Flutter ──HTTP/JWT──► Backend FastAPI ──HTTPS (ngrok)──► Inference Server (Colab GPU)
                              │                                InternVL + adapter LoRA
                              ├── PostgreSQL  (tài khoản, hồ sơ, Profile, nhật ký)
                              ├── Redis       (tuỳ chọn: blacklist token, giới hạn tần suất)
                              └── SMTP        (tuỳ chọn: gửi mã quên mật khẩu)
```

- Backend **không tải model**. `/extract-cccd/` xác thực người dùng rồi chuyển
  tiếp ảnh tới `INFERENCE_SERVER_URL`. Ảnh không được lưu trên server.
- Kiểm tra chất lượng ảnh (nhòe, tối, lóa, độ phân giải) chạy **ngay trên app**,
  không gọi backend.

## Backend (FastAPI)

### Yêu cầu

- Python 3.10+
- PostgreSQL 14+ (đã test với 16)
- Redis 6+ — **tuỳ chọn**. Không có Redis backend vẫn chạy; chỉ mất blacklist
  access token khi đăng xuất và giới hạn tần suất của quên mật khẩu.

### Cài đặt

```bash
pip install fastapi "uvicorn[standard]" python-multipart "psycopg[binary]" psycopg_pool \
            redis requests bcrypt PyJWT httpx
```

> `requirements.txt` ở gốc dự án dành cho pipeline ML (có `bitsandbytes`, chỉ
> chạy trên Linux / Colab / WSL). Máy chạy backend chỉ cần các gói ở trên.
> `httpx` chỉ dùng cho smoke test.

### Cơ sở dữ liệu

Tạo database một lần:

```sql
CREATE DATABASE cccd;
```

Khi khởi động, backend tự chạy `backend/schema.sql` (idempotent): tạo 6 bảng
`tblUser`, `tblRefreshToken`, `tblFormType`, `tblScanRecord`, `tblCccdProfile`,
`tblAuditLog`, chạy migration cho DB cũ và seed 3 biểu mẫu. Không cần chạy SQL
bằng tay.

### Cấu hình

Backend đọc biến môi trường, và tự nạp thêm file `backend/.env` nếu có (biến
môi trường đã đặt sẵn được ưu tiên hơn `.env`). `backend/.env` đã được git
ignore; chép từ `backend/.env.example` rồi điền giá trị thật.

| Biến | Mặc định | Ý nghĩa |
|---|---|---|
| `DATABASE_URL` | `postgresql://postgres:postgres@localhost:5432/cccd` | Kết nối PostgreSQL |
| `REDIS_URL` | `redis://localhost:6379/0` | Kết nối Redis (tuỳ chọn) |
| `INFERENCE_SERVER_URL` | URL ngrok mặc định trong `config.py` | Địa chỉ máy chủ AI trên Colab. Đặt rỗng → `/extract-cccd/*` trả 503 |
| `JWT_SECRET` | `dev-secret` | Khoá ký JWT. Nên là chuỗi ngẫu nhiên ≥ 16 ký tự |
| `APP_ENV` | (rỗng) | Đặt `production` → backend **từ chối khởi động** nếu `JWT_SECRET` yếu, và không in mã OTP ra log |
| `ADMIN_USERNAME`, `ADMIN_EMAIL`, `ADMIN_PASSWORD` | (rỗng) | Đặt đủ cả 3 → tạo tài khoản admin đầu tiên khi khởi động (nếu chưa có) |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD`, `SMTP_FROM_NAME` | `smtp.gmail.com`, `587`, rỗng, rỗng, `SmartID` | Gửi mã quên mật khẩu. Để trống `SMTP_USER`/`SMTP_PASSWORD` → không gửi mail, mã OTP in ra console (chỉ khi không phải production) |
| `CORS_ORIGINS` | (rỗng) | Danh sách origin, phân tách dấu phẩy. Để trống → chỉ cho `localhost` / `127.0.0.1` |
| `ACCESS_TTL_MIN`, `REFRESH_TTL_DAYS` | `60`, `30` | Thời hạn access token (phút) và refresh token (ngày) |
| `MAX_LOGIN_FAILS`, `LOCK_MINUTES` | `5`, `15` | Sai mật khẩu bao nhiêu lần thì khoá tạm, khoá bao lâu |
| `MAX_UPLOAD_MB` | `10` | Dung lượng tối đa mỗi ảnh gửi lên `/extract-cccd/` |

**SMTP với Gmail:** bật Xác minh 2 bước cho tài khoản Gmail gửi mail, tạo App
Password tại <https://myaccount.google.com/apppasswords>, rồi điền vào
`backend/.env`:

```
SMTP_USER=smartid.noreply@gmail.com
SMTP_PASSWORD=abcdefghijklmnop
```

### Chạy

Từ **thư mục gốc dự án** (để import được package `backend`):

```powershell
$env:DATABASE_URL = "postgresql://postgres:postgres@localhost:5432/cccd"
$env:JWT_SECRET   = "<chuỗi ngẫu nhiên dài>"
$env:PYTHONIOENCODING = "utf-8"
uvicorn backend.main:app --host 0.0.0.0 --port 8000
```

- `--host 0.0.0.0` cần thiết khi app chạy trên **điện thoại thật** trong cùng mạng LAN.
- Kiểm tra: mở <http://localhost:8000/health> — trả `db`, `redis`, `mail`
  (SMTP đã cấu hình chưa) và địa chỉ máy chủ AI.
- Tài liệu API tương tác (Swagger): <http://localhost:8000/docs>.

### Tạo tài khoản admin

Chọn một trong hai cách:

1. Đặt `ADMIN_USERNAME`, `ADMIN_EMAIL`, `ADMIN_PASSWORD` rồi khởi động backend.
2. Nâng quyền một tài khoản đã đăng ký (người đó phải đăng nhập lại):

   ```sql
   UPDATE tblUser SET role = 'admin', token_version = token_version + 1
   WHERE username = 'ten_dang_nhap';
   ```

Hệ thống chỉ có 2 vai trò: `admin` và `user`.

### API chính

Mọi endpoint nghiệp vụ nằm dưới `/api/v1`. Endpoint đánh dấu 🔒 cần
`Authorization: Bearer <access_token>`, 🛡️ chỉ dành cho admin.

| Nhóm | Endpoint |
|---|---|
| Xác thực | `POST /auth/register`, `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout` 🔒, `GET /auth/me` 🔒, `POST /auth/change-password` 🔒, `POST /auth/forgot-password`, `POST /auth/reset-password` |
| Biểu mẫu | `GET /forms` (chỉ biểu mẫu đang hiện), `GET /forms/all` 🛡️, `PATCH /forms/{slug}/visibility` 🛡️ (chỉ ẩn/hiện, không sửa nội dung) |
| Hồ sơ | `POST /scan-records` 🔒, `GET /scan-records` 🔒 (admin: `?all_users=true`, không trả nội dung CCCD), `GET /scan-records/{id}` 🔒, `PATCH /scan-records/{id}` 🔒, `PATCH /scan-records/{id}/visibility` 🛡️ |
| Profile CCCD | `GET/POST /profiles` 🔒, `PUT/DELETE /profiles/{id}` 🔒 |
| Người dùng | `GET /users` 🛡️, `POST /users` 🛡️, `GET/PUT /users/{id}` 🛡️, `POST /users/{id}/unlock` 🛡️, `POST /users/{id}/revoke-sessions` 🛡️ |
| Nhật ký | `GET /audit-logs` 🛡️ (lọc theo người thực hiện, nhóm hành động, sự kiện bảo mật, khoảng ngày) |
| Trích xuất | `POST /extract-cccd/?side=truoc\|sau` 🔒, `POST /extract-cccd/batch` 🔒 (ngoài `/api/v1`) |
| Hệ thống | `GET /health` |

### Smoke test

Test **xoá sạch dữ liệu** các bảng, nên bắt buộc chạy trên DB riêng có tên kết
thúc bằng `_test` (nếu không, test tự dừng trước khi đụng dữ liệu):

```powershell
# Tạo một lần: CREATE DATABASE cccd_test;
$env:DATABASE_URL = "postgresql://postgres:postgres@localhost:5432/cccd_test"
python backend/smoke_test.py
```

### Các file chính

| File | Nội dung |
|---|---|
| `main.py` | Khởi tạo app, CORS, `/health`, proxy `/extract-cccd/*` |
| `config.py` | Đọc toàn bộ cấu hình (env + `backend/.env`) |
| `schema.sql` | Lược đồ 6 bảng + migration + seed biểu mẫu |
| `db.py`, `redis_client.py` | Pool PostgreSQL; Redis (blacklist token, giới hạn tần suất) |
| `security.py`, `deps.py` | Băm mật khẩu bcrypt, JWT; kiểm tra token và quyền admin |
| `auth.py` | Đăng ký, đăng nhập, khoá tạm, đổi / quên / đặt lại mật khẩu |
| `users.py` | Quản lý tài khoản (admin) |
| `forms.py`, `records.py`, `profiles.py` | Biểu mẫu, hồ sơ, Profile CCCD |
| `audit.py` | Ghi và tra cứu nhật ký (append-only) |
| `mailer.py` | Gửi email OTP qua SMTP |
| `bootstrap.py` | Tạo admin đầu tiên từ biến môi trường |
| `smoke_test.py` | Kiểm thử end-to-end qua `TestClient` |

## Frontend (Flutter)

### Yêu cầu

- Flutter SDK 3.x (Dart 3) — kiểm tra bằng `flutter doctor`
- Android Emulator hoặc điện thoại Android thật (xem [bước 1](#1-chuẩn-bị-thiết-bị-android))

### Cài đặt

```bash
cd frontend
flutter pub get
```

Package chính: `http`, `flutter_secure_storage` (lưu token), `camera`,
`image_picker`, `image` (kiểm tra chất lượng ảnh trên máy), `path_provider`
(dọn ảnh tạm), `pdf` + `printing` (xuất PDF). Nếu thiếu package nào, thêm bằng
`flutter pub add <tên>`.

### Chạy

```bash
flutter devices
flutter run -d <device-id> --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

| Tham số | Mặc định | Ý nghĩa |
|---|---|---|
| `USE_MOCK` | **`true`** | `true` → chạy bằng dữ liệu mẫu, không gọi backend (tự đăng nhập tài khoản demo, trích xuất trả thẻ mẫu, mã quên mật khẩu luôn là `123456`). **Muốn dùng backend thật phải đặt `false`** |
| `API_BASE_URL` | `http://10.0.2.2:8000` | Địa chỉ backend. `10.0.2.2` là `localhost` của máy host nhìn từ Android Emulator. Điện thoại thật: dùng IP LAN của máy chạy uvicorn, ví dụ `http://192.168.1.10:8000` |

### Chức năng

| Tab / màn hình | Chức năng |
|---|---|
| Đăng nhập / Đăng ký | Đăng nhập bằng email hoặc tên đăng nhập; đăng ký có ô nhập lại mật khẩu; tự đăng nhập lại khi còn phiên |
| Quên mật khẩu | Nhận mã 6 số qua email, đặt mật khẩu mới |
| Biểu mẫu | Chọn biểu mẫu → chụp 2 mặt thẻ / dùng Profile / nhập tay → đối chiếu và kiểm tra hợp lệ → xem trước → gửi hồ sơ → xuất PDF |
| Profile | Lưu nhiều Profile CCCD (quét, nhập tay, lấy từ hồ sơ gần nhất), xem, sửa, xoá |
| Hồ sơ | Lịch sử hồ sơ đã nộp, xem chi tiết, sửa, chia sẻ PDF |
| Tài khoản | Thông tin tài khoản, đổi mật khẩu, đăng xuất; admin có thêm mục **Quản trị hệ thống** (Người dùng, Hồ sơ, Biểu mẫu, Nhật ký) |

### Cấu trúc mã nguồn

```
lib/
  main.dart                 ← khởi động, tự đăng nhập, điều hướng khi hết phiên
  core/                     ← cấu hình API, theme, validator, kiểm tra chất lượng ảnh, widget dùng chung
  data/
    api/                    ← client HTTP (auth, trích xuất), lưu token
    models/                 ← IdCardData, FormType, SubmittedRecord, AuthUser
    repositories/           ← gộp kết quả trích xuất 2 mặt thẻ
    session/                ← SessionStore: phiên, biểu mẫu, hồ sơ, Profile
    validation/             ← quy tắc kiểm tra số CCCD, ngày tháng, giới tính
  features/                 ← auth, forms, scan, review, output, records, profile, account, admin, shell
```

## Khởi động toàn bộ hệ thống

Thứ tự khuyến nghị: **thiết bị Android → máy chủ AI (Colab) → backend → app**.

### 1. Chuẩn bị thiết bị Android

**A. Android Studio (đơn giản nhất)**
1. Cài Android Studio từ <https://developer.android.com/studio>.
2. **More Actions** → **Virtual Device Manager** → **Create Virtual Device**.
3. Chọn thiết bị và system image (ví dụ Android 13, x86_64) → **Finish** → bấm ▶ để khởi động.

**B. Chỉ dùng Android SDK Command-line tools (nhẹ hơn)**
1. Tải "Command line tools only", giải nén (ví dụ `C:\Android\cmdline-tools`) và thêm `cmdline-tools\bin` vào PATH.
2. Cài system image, tạo và chạy AVD:
   ```bash
   sdkmanager "platforms;android-33" "system-images;android-33;google_apis;x86_64" "emulator"
   avdmanager create avd -n CCCD_x64_D -k "system-images;android-33;google_apis;x86_64"
   emulator -avd CCCD_x64_D -no-snapshot -gpu angle_indirect -no-boot-anim -camera-back webcam0
   ```
   `-camera-back webcam0` dùng webcam của máy tính làm camera sau, để chụp thẻ thật trên emulator.

**C. Điện thoại Android thật**
- Bật **USB debugging** (Settings → Developer options) và cắm USB; thiết bị sẽ hiện trong `flutter devices`.
- Backend phải chạy với `--host 0.0.0.0`, và app dùng `API_BASE_URL` là IP LAN của máy tính.

### 2. Chạy máy chủ AI trên Google Colab

1. Mở `model/notebooks/04_deployment.ipynb` trên Colab (GPU T4 hoặc L4) và chạy tất cả các cell.
2. Notebook mở máy chủ suy luận qua ngrok và in ra URL công khai.
3. Đặt URL đó cho backend: `$env:INFERENCE_SERVER_URL = "https://xxxx.ngrok-free.dev"`.

Bỏ qua bước này nếu chỉ chạy app ở chế độ mock (`USE_MOCK=true`).

### 3. Chạy backend

Xem [Backend → Chạy](#chạy). Mở <http://localhost:8000/health> để chắc chắn
`db: true`.

### 4. Chạy app

Xem [Frontend → Chạy](#chạy-1).

### Lỗi thường gặp

| Hiện tượng | Nguyên nhân / cách xử lý |
|---|---|
| App không gọi backend, luôn ra thẻ mẫu "NGUYỄN VĂN A" | Đang chạy mock. Thêm `--dart-define=USE_MOCK=false` |
| App báo không kết nối được máy chủ | Sai `API_BASE_URL`; điện thoại thật cần IP LAN và backend chạy `--host 0.0.0.0`; kiểm tra tường lửa Windows cho cổng 8000 |
| `/extract-cccd/` trả 502 / 503 | Colab chưa chạy, URL ngrok đã đổi, hoặc `INFERENCE_SERVER_URL` rỗng |
| Không nhận được mail quên mật khẩu | `SMTP_USER`/`SMTP_PASSWORD` trống (mã đang in ra console uvicorn), sai App Password, mạng chặn cổng 587, hoặc mail vào mục Spam |
| Backend dừng ngay khi khởi động với lỗi `JWT_SECRET` | Đang đặt `APP_ENV=production` mà `JWT_SECRET` yếu |

## Vòng đời ML — 4 giai đoạn

| # | Giai đoạn | Notebook | Module chính |
|---|-----------|----------|--------------|
| 1 | Gán nhãn (human-in-the-loop) | `model/notebooks/01_data_labeling.ipynb` | `model/src/data_pipeline/{auto_label,label_tool}.py` |
| 2 | Fine-tune QLoRA | `model/notebooks/02_finetuning.ipynb` | `model/src/data_pipeline/prepare_dataset.py`, `model/src/models/lora_setup.py`, `model/scripts/train.py` |
| 3 | Đánh giá (FA/CER/F1) | `model/notebooks/03_evaluation.ipynb` | `model/src/utils/metrics.py`, `model/scripts/evaluate.py` |
| 4 | Triển khai API | `model/notebooks/04_deployment.ipynb` | `backend/main.py` |
| 5 | So sánh kiến trúc | `model/notebooks/05_model_comparison.ipynb` | `model/scripts/compare_models.py` |

Cài môi trường ML (Colab / Linux / WSL):

```bash
pip install -r requirements.txt
```

> `bitsandbytes` (4-bit) chỉ chạy trên **Linux / Colab / WSL**, không hỗ trợ
> Windows native.

## Điểm thiết kế nổi bật

- **Một nguồn chân lý cho prompt & schema**: `model/src/utils/cccd_schema.py` —
  prompt và danh sách trường phải giống hệt nhau ở lúc gán nhãn, huấn luyện,
  đánh giá và phục vụ.
- **Một nguồn chân lý cho cấu hình đa model**: `model/src/models/vlm_registry.py` —
  tách rõ cái phải **giống nhau** giữa các kiến trúc (LoRA target, ảnh 1024px)
  khỏi cái **bị kiến trúc ép** (max_length, processor kwargs).
- **Xác thực + phân quyền thật**: JWT (có `token_version`) + refresh token lưu
  dạng hash, bcrypt, khoá tạm sau 5 lần sai, thu hồi mọi phiên khi đổi quyền /
  khoá / đổi mật khẩu, quên mật khẩu bằng OTP email, nhật ký append-only — xem
  [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).
- **Bảo vệ dữ liệu cá nhân**: backend không lưu ảnh thẻ; app xoá ảnh tạm sau
  khi trích xuất; admin chỉ thấy thông tin quản lý hồ sơ, không thấy nội dung CCCD.
- **Vừa một GPU nhỏ**: NF4 + double-quant, đóng băng vision tower, LoRA chỉ trên
  language model; InternVL3.5-2B chạy hết 2.6 GB VRAM.
- **Mọi artifact lưu Google Drive** → Colab ngắt không mất tiến độ.

## Hai điều cần biết trước khi đọc số liệu

- **Split hiện tại chia theo *ảnh*, không theo *thẻ*.** `prepare_dataset.group_key`
  trả về tên file, trong khi 1436 ảnh mặt trước chỉ thuộc 689 thẻ khác nhau ⇒
  77,1% ảnh test có ảnh khác của cùng số CCCD nằm trong tập train. Field Accuracy
  mặt trước vì thế là **ước lượng lạc quan**. Chi tiết và cách khắc phục:
  [docs/Discussion.md](docs/Discussion.md).
- **Nhãn có nhiễu đo được**: 46,3% nhóm ảnh cùng một tấm thẻ được gán nhãn khác
  nhau; phần lỗi còn lại của model tập trung đúng vào những ô đó.

> Khi tài liệu trong `docs/` mâu thuẫn với code, **tin code** — xem mục
> "Docs vs. code drift" trong [CLAUDE.md](CLAUDE.md).
