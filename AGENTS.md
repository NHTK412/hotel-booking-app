# AGENTS.md — Hướng dẫn Vận hành AI Agents & Phối hợp Skill (`hotel-booking-app`)

> Tài liệu này là **quy chuẩn làm việc bắt buộc** cho mọi AI Agent khi tái cấu trúc, sửa lỗi hoặc phát triển tính năng mới trên **VnTravel Hotel Booking — Mobile Customer App (`hotel-booking-app`)**.

---

## 1. Bối cảnh Sản phẩm & Kiến trúc Mục tiêu (Product & Stack Context)

- **Vai trò hệ thống:** Ứng dụng di động dành riêng cho **Khách hàng (`ROLE_CUSTOMER`)** — trải nghiệm tìm kiếm, đặt phòng, thanh toán ZaloPay, giữ vé QR Check-in offline và theo dõi hoàn tiền.
- **Màn hình & Luồng chính:** Auth (Local + Google/Firebase OAuth + OTP 6 số + Reset Password), Trang chủ (GPS + fallback thành phố mặc định), Tìm kiếm & Lọc đa tiêu chí, Bản đồ lân cận (Google Maps), Yêu thích, Chi tiết Khách sạn & Phòng, Đặt phòng (áp Voucher + giữ phòng 15 phút), Thanh toán (ZaloPay WebView + Deep Link `hotelbooking://payment-result` + Polling), Lịch đặt & Hủy phòng (Tiered Refund `100%`/`50%`/`0%` + QR Check-in offline), Đánh giá, Hộp thư Thông báo (FCM + DB), Hồ sơ cá nhân (MinIO avatar).
- **Ngăn xếp Công nghệ v2.0 (Target Stack):**
  - **Core:** Flutter (Dart SDK `^3.10.1`), Material 3 (`useMaterial3: true`), Feature-first Clean Architecture (`lib/features/*` + `lib/core/`).
  - **State, DI & Models:** `flutter_riverpod` (hoặc `flutter_bloc`) + `get_it` + `freezed` / `json_serializable` (parse `num?.toDouble()` an toàn, enum fallback `unknown`).
  - **Networking & Auth:** 1 `Dio` Singleton (`connectTimeout`/`receiveTimeout`, `QueuedInterceptor` tự refresh token, `connectivity_plus`), `flutter_secure_storage` (tuyệt đối **không** dùng `SharedPreferences` lưu JWT và **cấm** `print` token), `go_router` (`StatefulShellRoute.indexedStack` khởi tạo 1 lần ngoài `build()`).
  - **Media, QR & Push:** `cached_network_image` (URL đầy đủ từ MinIO), `qr_flutter` (QR offline từ HMAC token của BE), `flutter_local_notifications` + `firebase_messaging`, `--dart-define` cho `API_BASE_URL` & Maps key.
  - **Testing & Lint:** `flutter_lints`, Unit tests (Interceptor, Models, Notifiers, Refund policy) + Widget tests.

---

## 2. Hệ sinh thái Skill đã cài & Cách Phối hợp Tối ưu

Dự án đã cài đặt 2 UI/UX skill tại `skills/`:
1. **`ui-ux-pro-max`** (`skills/ui-ux-pro-max/`) — *Mobile UX Intelligence & Flutter Stack Guidelines*.
2. **`impeccable`** (`skills/impeccable/`) — *Native Craft Director & Quality Gate* (`context`, `craft-floor`, `audit.native.md`, `adapt.native.md`, `polish`, `harden`).

### Nguyên tắc phân vai (Tránh xung đột giữa 2 skill)
- **`DESIGN.md` là Nguồn Chân lý Thiết kế Duy nhất.** Không chạy `ui-ux-pro-max --design-system` để tự ý thay đổi bảng màu Sky Blue (`#64BCE3`) / Royal Blue (`#1e40af`) hay font/token đã khóa trong `DESIGN.md`.
- **`ui-ux-pro-max`:** Dùng để tra cứu pattern UX di động & Flutter (`--domain ux`, `--stack flutter`).
- **`impeccable`:** Dùng để nạp ngữ cảnh (`context`), kiểm soát sàn chất lượng (`craft-floor.md`), và chạy cổng nghiệm thu native (`audit.native.md`, `adapt.native.md`, `polish`, `harden`).

---

## 3. Quy trình Làm việc 4 Bước cho Mọi Tác vụ Mobile UI

### Bước 1: Tra cứu Tri thức UX Di động (`ui-ux-pro-max`)
Chạy script tra cứu theo đúng 1 ý định chính (2–5 từ khóa):

```powershell
python skills/ui-ux-pro-max/scripts/search.py "mobile bottom navigation touch target" --domain ux
python skills/ui-ux-pro-max/scripts/search.py "mobile booking checkout stepper" --domain ux
python skills/ui-ux-pro-max/scripts/search.py "flutter image shimmer skeleton" --stack flutter
```

### Bước 2: Nạp Ngữ cảnh Native & Sàn Chất lượng (`impeccable`)
1. Chạy 1 lần đầu phiên:
   ```powershell
   .\skills\impeccable\scripts\impeccable.cmd context --target lib/
   ```
   *(Nếu launcher không chạy được, đọc trực tiếp `DESIGN.md` và không lặp lại lệnh lỗi).*
2. Đọc `skills/impeccable/reference/craft-floor.md` ngay trước khi sửa code UI.
3. Chú ý phân biệt Mode theo màn hình:
   - **Home / Khám phá / Chi tiết Khách sạn:** `Experience` / `Persuade` (ảnh lớn sắc nét, phân cấp giá & ưu đãi rõ, CTA đặt phòng nổi bật).
   - **Tìm kiếm / Đặt phòng / Thanh toán / Lịch đặt / Hồ sơ:** `Operate` (rõ ràng, không double-tap, feedback trạng thái tức thì).

### Bước 3: Triển khai Code theo `DESIGN.md` & Hợp đồng v2.0
- **Tuyệt đối tuân thủ hợp đồng API v2.0:**
  - Prefix `/api/v1/...`, chấp nhận HTTP `200 <= statusCode < 300`, đọc `ErrorResponse.message` (không hardcode 1 câu lỗi chung).
  - Pagination 0-based (`page = 0`, `size = 10`, chỉ gửi `locationId` khi user chọn, check `data.hasNext`).
  - Media MinIO: hiển thị trực tiếp full URL từ BE qua `CachedNetworkImage` — **xóa sạch** logic nối `${baseUrl}images/...`.
  - Giá tiền & Giảm giá: hiển thị đúng breakdown `BigDecimal` từ BE (`originalPrice`, `discountPercent`, `roomDiscountAmount`, `voucherDiscountAmount`, `finalPrice`).
- **An toàn Flutter & Native:**
  - Mọi `TextEditingController` / `ScrollController` / `StreamSubscription` phải gọi `dispose()`.
  - Luôn kiểm tra `if (!mounted) return;` (hoặc quản lý qua Riverpod/Bloc) trước khi cập nhật UI sau `await`.
  - Hỗ trợ `SafeArea`, kích thước chạm tối thiểu `48×48 dp`, không hardcode URL ngrok/IP LAN hoặc API key trong code Dart/XML.

### Bước 4: Nghiệm thu Chất lượng (`impeccable` Native Gates + Flutter Checks)
1. Rà soát theo `skills/impeccable/reference/audit.native.md`, `adapt.native.md`, `polish` và `harden` (Loading Shimmer, Empty State, Error State có nút Thử lại, Keyboard avoidance ở Form, Notch/SafeArea iOS & Android).
2. Chạy kiểm tra bắt buộc trước khi commit:
   ```powershell
   flutter analyze
   flutter test
   ```
   *(Phải đạt 0 errors/warnings và pass 100% test).*
