# AGENTS.md — Hướng dẫn Vận hành AI Agents & Phối hợp Skill (`hotel-booking-app`)

> Tài liệu này là **quy chuẩn làm việc bắt buộc** cho mọi AI Agent (Antigravity, Claude Code, Codex, Cursor, Gemini CLI) khi tái cấu trúc, sửa lỗi hoặc phát triển tính năng mới trên **VnTravel Hotel Booking — Mobile Customer App (`hotel-booking-app`)**.

---

## 1. Bối cảnh Sản phẩm & Kiến trúc Mục tiêu (Product & Stack Context)

- **Vai trò hệ thống:** Ứng dụng di động dành riêng cho **Khách hàng (`ROLE_CUSTOMER`)** — trải nghiệm tìm kiếm, đặt phòng, thanh toán qua **VNPay** hoặc **Ví nội bộ**, giữ vé **QR nhận phòng ngoại tuyến** và theo dõi **Ví / Hoàn tiền / Rút tiền**.
- **Màn hình & Luồng chính:**
  - **Xác thực:** Đăng nhập thường + Google/Firebase OAuth + OTP 6 số + Đặt lại mật khẩu.
  - **Khám phá & Đặt phòng:** Trang chủ (GPS + fallback thành phố mặc định), Tìm kiếm & Lọc đa tiêu chí, Bản đồ lân cận (Google Maps), Yêu thích, Chi tiết Cơ sở lưu trú & Phòng, Đặt phòng (áp mã giảm giá + giữ chỗ 15 phút).
  - **Thanh toán & Ví nội bộ:** Chọn **VNPay** (`POST /api/payments/create-order` → `WebViewScreen` tự chặn `vnp_ReturnUrl` → `PaymentResultScreen` polling `GET /api/payments/bookings/{id}/status`) hoặc **Ví nội bộ** (`provider = "WALLET"`, trừ số dư khả dụng và xác nhận tức thì).
  - **Ví của tôi (`/wallet`):** Xem số dư khả dụng, số dư tạm khóa chờ rút, sổ cái giao dịch (hoàn tiền hủy phòng, hoàn tiền thanh toán trễ, chi trả đặt phòng) và gửi yêu cầu rút tiền về ngân hàng (tối thiểu `50.000 VNĐ`).
  - **Lịch đặt & Hậu mãi:** Hủy phòng theo bậc (`100%`/`50%`/`0%` hoàn tức thì vào Ví), hiển thị mã QR nhận phòng ngoại tuyến, Đánh giá sau trả phòng, Hộp thư Thông báo (FCM + DB), Hồ sơ cá nhân (ảnh đại diện MinIO).
- **Ngăn xếp Công nghệ v2.0 (Target Stack):**
  - **Core:** Flutter (Dart SDK `^3.10.1`), Material 3 (`useMaterial3: true`), Feature-first Clean Architecture (`lib/features/*` + `lib/core/`).
  - **State, DI & Models:** `flutter_riverpod` + `get_it` + parse null-safe (`safeAsInt`, `safeAsDouble`, `safeAsBool`, enum fallback `unknown`).
  - **Networking & Auth:** 1 `Dio` Singleton (`connectTimeout`/`receiveTimeout`, `QueuedInterceptor` tự refresh token, `connectivity_plus`), `flutter_secure_storage` (tuyệt đối **không** dùng `SharedPreferences` lưu JWT và **cấm** `print` token), `go_router` (`StatefulShellRoute` / `ShellRoute` khởi tạo 1 lần ngoài `build()`).
  - **Media, QR & Push:** `cached_network_image` (URL đầy đủ từ MinIO), `qr_flutter` (QR ngoại tuyến từ HMAC token của BE), `webview_flutter` (VNPay), `flutter_local_notifications` + `firebase_messaging`.
  - **Testing & Lint:** `flutter_lints`, Unit tests (`test/core_models_test.dart`) + Widget tests (`test/widget_test.dart`).

---

## 2. Hệ sinh thái Skill đã cài & Cách Phối hợp Tối ưu

Dự án đã cài đặt đồng bộ 2 UI/UX skill chuẩn tại **`.agents/skills/`** (giống `hotel-booking-fe`):
1. **`ui-ux-pro-max`** (`.agents/skills/ui-ux-pro-max/`) — *Mobile UX Intelligence & Flutter Stack Guidelines* (141 UX guidelines, 74 font pairings, Flutter stack rules).
2. **`impeccable`** (`.agents/skills/impeccable/`) — *Native Craft Director & Quality Gate* (`context`, `craft-floor.md`, `android.md`, `ios.md`, `audit.native.md`, `adapt.native.md`, `polish`, `harden`, `clarify`, `critique`).

### Nguyên tắc phân vai (Tránh xung đột giữa 2 skill)
- **`DESIGN.md` là Nguồn Chân lý Thiết kế Duy nhất (Single Source of Truth).** Không chạy `ui-ux-pro-max --design-system` để tự ý thay đổi bảng màu Sky Blue (`#64BCE3`) / Royal Blue (`#005BAA`) hay font/token đã khóa.
- **`ui-ux-pro-max` đóng vai trò "Chuyên gia Tra cứu UX Di động & Flutter":** Dùng khi cần tra cứu pattern UX di động (`--domain ux`) hoặc best practices Flutter (`--stack flutter`).
- **`impeccable` đóng vai trò "Giám đốc Thiết kế Native & Cổng Kiểm duyệt (QA Gate)":** Dùng để nạp ngữ cảnh (`context`), giữ chuẩn sàn chất lượng (`craft-floor.md`), áp dụng chuẩn nền tảng (`android.md`, `ios.md`), và chạy cổng nghiệm thu native (`audit.native.md`, `adapt.native.md`, `polish`, `harden`).

---

## 3. Quy trình Làm việc 4 Bước cho Mọi Tác vụ Mobile UI

### Bước 1: Tra cứu Tri thức UX Di động (`ui-ux-pro-max`) — *Khi thiết kế màn mới hoặc xử lý bug UX*
Chạy script tra cứu theo **đúng 1 ý định chính** (2–5 từ khóa + `--domain` hoặc `--stack`):

```powershell
python .agents/skills/ui-ux-pro-max/scripts/search.py "mobile bottom navigation touch target" --domain ux
python .agents/skills/ui-ux-pro-max/scripts/search.py "mobile booking checkout payment" --domain ux
python .agents/skills/ui-ux-pro-max/scripts/search.py "flutter shimmer loading error state" --stack flutter
```

### Bước 2: Nạp Ngữ cảnh Native & Sàn Chất lượng (`impeccable`) — *Bắt buộc trước khi sửa UI*
1. Chạy 1 lần đầu phiên để nạp ngữ cảnh:
   ```powershell
   .\.agents\skills\impeccable\scripts\impeccable.cmd context --target lib/
   ```
   *(Nếu launcher không chạy được, đọc trực tiếp `DESIGN.md` nếu có và không lặp lại lệnh lỗi).*
2. Đọc `.agents/skills/impeccable/reference/craft-floor.md` (và `android.md` / `ios.md` khi chỉnh điều hướng, bottom sheet, safe area) trước khi sửa file UI.
3. Phân biệt Mode theo từng nhóm màn hình:
   - **Trang chủ / Khám phá / Chi tiết Khách sạn:** `Experience` / `Persuade` (ảnh lớn sắc nét, phân cấp giá & ưu đãi rõ, nút đặt phòng nổi bật).
   - **Tìm kiếm / Đặt phòng / Thanh toán / Ví của tôi / Lịch đặt / Hồ sơ:** `Operate` (rõ ràng, chống double-tap, phản hồi trạng thái tức thì, thuần Việt 100%).

### Bước 3: Triển khai Code theo Hợp đồng Backend v2.0 & Chuẩn Flutter
- **Tuyệt đối tuân thủ hợp đồng API v2.0:**
  - Chấp nhận HTTP `200 <= statusCode < 300`, đọc `ErrorResponse.message` (không hardcode 1 câu lỗi chung).
  - Pagination 0-based (`page = 0`, `size = 10`, chỉ gửi `locationId` khi user chọn, kiểm tra `last` / `hasNext`).
  - Media MinIO: hiển thị trực tiếp full URL từ BE qua `MediaUrlResolver.resolve(...)` + `CachedNetworkImage`.
  - **Không để lại mã ZaloPay cũ mồ côi** — mọi luồng thanh toán dùng `PaymentService` / `PaymentRepository` (`VNPAY` hoặc `WALLET`).
- **An toàn Flutter & Native:**
  - Mọi `TextEditingController` / `ScrollController` / `TabController` / `Timer` / `StreamSubscription` phải gọi `dispose()`.
  - Luôn kiểm tra `if (!mounted) return;` trước khi `setState` hoặc điều hướng sau `await`.
  - Hỗ trợ `SafeArea`, kích thước vùng chạm tối thiểu `48×48 dp`, không hardcode secret/key hoặc `print()` debug trong code Dart.
  - Giao diện **100% tiếng Việt tự nhiên**, không để lộ thuật ngữ kỹ thuật nội bộ lên màn hình người dùng.

### Bước 4: Nghiệm thu Chất lượng (`impeccable` Native Gates + Flutter Checks)
1. **Rà soát bằng `impeccable`:**
   - **Mọi PR/Task UI:** Kiểm tra theo `polish` (căn lề, spacing, độ tương phản, typography) và `harden` (Loading, Empty State, Error State có nút Thử lại, tránh bàn phím che form, SafeArea).
   - **Thay đổi lớn (luồng Checkout, Ví, Lịch đặt):** Chạy thêm checklist `.agents/skills/impeccable/reference/audit.native.md` và `adapt.native.md`.
2. **Kiểm tra phân tích & test bắt buộc trước khi commit:**
   ```powershell
   flutter analyze --no-fatal-infos --no-fatal-warnings
   flutter test
   ```
   *(Phải đạt 0 errors và pass 100% test).*

---

## 4. Bảng Tra nhanh Lệnh `impeccable` hay dùng cho Mobile App

| Khi bạn cần... | Dùng lệnh / tham chiếu | Mục đích thực tế trên `hotel-booking-app` |
| :--- | :--- | :--- |
| Thiết kế màn mới (VD: Ví của tôi, Lọc phòng) | `shape` + `ui-ux-pro-max --stack flutter` | Chốt cấu trúc màn hình, luồng tương tác, bottom sheet trước khi code |
| Bắt lỗi edge-case di động (mạng yếu, trống, tràn chữ) | `harden` | Xử lý danh sách rỗng, lỗi `409`/`403`, tên khách sạn dài, bàn phím che ô nhập |
| Rà soát độ mượt & chỉn chu trước khi merge | `polish` | Căn chỉnh card, badge trạng thái, khoảng cách nút bấm, độ tương phản |
| Kiểm định chuẩn Android & iOS (A11y, touch target) | `audit.native.md` + `android.md` / `ios.md` | Kiểm tra vùng chạm `>= 48dp`, SafeArea, độ tương phản chữ, cuộn mượt |
| Chuẩn hóa câu chữ thông báo & xác nhận | `clarify` | Việt hóa tự nhiên thông báo hủy phòng, số dư ví không đủ, kết quả VNPay |
| Tối ưu kích thước màn hình nhỏ / tablet | `adapt.native.md` | Tránh overflow `RenderFlex` trên màn hình 360dp và chế độ chữ lớn |
