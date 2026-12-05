# DESIGN.md — Hệ thống Thiết kế Mobile Customer App (`hotel-booking-app` v2.0)

> **Nền tảng:** Flutter (Android & iOS) — Material 3 (`useMaterial3: true`)  
> **Đối tượng sử dụng:** Khách hàng đặt phòng (`ROLE_CUSTOMER`)  
> **Triết lý cốt lõi:** *Nhẹ nhàng, tin cậy chuẩn du lịch hiện đại (Modern Travel OTA), thao tác 1 tay mượt mà, minh bạch giá & trạng thái đặt phòng.*

---

## 1. Visual Direction & Bảng màu (Color System)

Kế thừa màu nhận diện Sky Blue (`#64BCE3`) từ `lib/main.dart` kết hợp hệ màu trung tính Slate sạch sẽ và màu nhấn hành động độ tương phản cao (khắc phục lỗi thiếu contrast khi chữ trắng đặt trực tiếp trên `#64BCE3`).

> **Quy tắc cứng:** Không dùng mã màu hex thô hoặc sai chuẩn (như lỗi `0xFFF64BCE3` 9 ký tự ở v1.0) trong widget. Luôn dùng `Theme.of(context).colorScheme` hoặc class `AppColors` trong `lib/core/theme/app_colors.dart`.

### 1.1 Brand & Surface Tokens
| Token (`AppColors`) | Hex (`0xFF...`) | Vai trò sử dụng |
| :--- | :--- | :--- |
| **`brandSky`** | `#64BCE3` | Màu nhận diện thương hiệu (Header accent, badge nhẹ, gradient nền phụ) |
| **`primary`** | `#0284C7` | Màu chính cho CTA Button (`ĐẶT PHÒNG`, `THANH TOÁN`), active tab, link *(đạt contrast WCAG AA với chữ trắng `#FFFFFF`)* |
| **`primaryDark`** | `#0369A1` | Trạng thái nhấn (pressed) & tiêu đề nhấn mạnh |
| **`primarySoft`** | `#E0F2FE` | Nền chip tiện ích, highlight nhẹ, tag đang chọn |
| **`accentAmber`** | `#F59E0B` | Sao đánh giá (`★ 4.8`), nhãn ưu đãi nổi bật |
| **`scaffoldBg`** | `#F8FAFC` | Nền màn hình tổng thể (Scaffold background) |
| **`surfaceCard`** | `#FFFFFF` | Nền Card khách sạn, BottomSheet, Form container |
| **`borderSubtle`** | `#E2E8F0` | Viền card mỏng, divider |
| **`textPrimary`** | `#0F172A` | Tiêu đề, tên khách sạn, giá cuối cùng |
| **`textSecondary`** | `#475569` | Mô tả, địa chỉ, thông số phòng |
| **`textMuted`** | `#94A3B8` | Placeholder, giá gốc gạch ngang, metadata phụ |

### 1.2 Ma trận Màu Trạng thái Booking & Payment (Đồng bộ 7+5 trạng thái v2.0)
| Trạng thái | Nhãn hiển thị trên App | Màu chữ (`fg`) | Màu nền (`bg`) |
| :--- | :--- | :--- | :--- |
| `WAITING_FOR_PAYMENT` | Chờ thanh toán *(kèm đếm ngược 15p)* | `#7C3AED` | `#F5F3FF` |
| `CONFIRMED` | Đã xác nhận *(hiển thị QR Check-in)* | `#D97706` | `#FFFBEB` |
| `CHECKED_IN` | Đang lưu trú | `#0284C7` | `#F0F9FF` |
| `CHECKED_OUT` | Đã trả phòng *(cho phép Đánh giá)* | `#059669` | `#ECFDF5` |
| `EXPIRED` | Hết hạn giữ phòng | `#64748B` | `#F1F5F9` |
| `CANCELED` | Đã hủy | `#DC2626` | `#FEF2F2` |
| `NO_SHOW` | Không nhận phòng | `#B91C1C` | `#FFF1F2` |
| `REFUND_PENDING` | Đang hoàn tiền | `#C2410C` | `#FFF7ED` |
| `REFUNDED` | Đã hoàn tiền | `#0F766E` | `#F0FDFA` |

---

## 2. Typography & Định dạng Tiền tệ

- **Font chữ:** `Plus Jakarta Sans` (hoặc `Roboto` / `SF Pro` mặc định hệ thống theo platform).
- **Thang kích thước (`TextTheme`):**
  - **Screen Title:** `20sp–22sp`, `FontWeight.w700`, `#0F172A`.
  - **Section Header / Card Title:** `16sp`, `FontWeight.w600`.
  - **Price Highlight:** `18sp–20sp`, `FontWeight.w700`, `FontFeature.tabularFigures()`, màu `#0284C7`.
  - **Body:** `14sp`, `FontWeight.w400`, `height: 1.45`.
  - **Caption / Badge:** tối thiểu `12sp`, `FontWeight.w500` (cấm text nhỏ hơn `11sp`).
- **Định dạng giá & giảm giá:**
  - Hiển thị tiền VNĐ qua `intl` (`1.250.000 ₫`), giá gốc gạch ngang (`TextDecoration.lineThrough`, `#94A3B8`), badge giảm giá dạng `-15%` (hoặc `-100.000 ₫` cho Voucher).
  - **Tuyệt đối** không tự tính lại công thức chiết khấu trên UI; hiển thị trực tiếp các trường `BigDecimal` từ Backend.

---

## 3. Spacing, Layout & Navigation Patterns

- **Lưới khoảng cách:** Bội số `4dp` (`4`, `8`, `12`, `16`, `20`, `24`). Padding ngang chuẩn của màn hình: `16dp`.
- **Bo góc (Radius):** Card lớn `16dp`, Button & TextField `12dp`, Chip/Badge `8dp`, BottomSheet top radius `20dp`.
- **Vùng chạm tối thiểu (Touch Target):** Tối thiểu **`48×48 dp`** cho mọi `IconButton`, nút yêu thích (tim), thẻ chọn ngày và item danh sách.
- **Navigation Shell (`StatefulShellRoute.indexedStack`):** 4 tab cố định ở Bottom Navigation Bar (giữ nguyên state khi chuyển tab):
  1. `Khám phá` (Home)
  2. `Yêu thích` (Favorites)
  3. `Lịch đặt` (Bookings & QR)
  4. `Tài khoản` (Profile & Notifications)
- **Tích hợp Hình ảnh (MinIO):**
  - Dùng `CachedNetworkImage` với `Shimmer` placeholder khi đang tải và asset PNG/WebP nội bộ (tuyệt đối không dùng `.avif` lỗi) khi ảnh null/404.
  - Thẻ khách sạn trên Home/Search dùng tỷ lệ `16:10` hoặc `16:9` bo góc `12dp`–`16dp`.

---

## 4. Checklist Nghiệm thu Native UI (Pre-Delivery Mobile Gate)

- [ ] **4 Trạng thái Màn hình:** Mọi màn gọi API đều có đủ `Loading` (Shimmer), `Empty` (minh họa + CTA quay lại/xóa lọc), `Error` (thông báo từ `ErrorResponse.message` + nút `Thử lại`), và `Success`.
- [ ] **An toàn Vùng hiển thị:** Bọc `SafeArea` chuẩn trên cả tai thỏ iOS (Dynamic Island/Home Indicator) và thanh điều hướng Android; Form nhập liệu bọc `SingleChildScrollView` + xử lý `viewInsets.bottom` tránh bàn phím che nút Submit.
- [ ] **Chống Double-Tap & Rác:** Nút `Đặt phòng`, `Thanh toán ZaloPay`, `Xác nhận hủy`, `Gửi OTP` khóa lại trong lúc `isLoading == true`.
- [ ] **Offline QR & Chính sách Hủy:** Mã QR check-in render hoàn toàn offline bằng `qr_flutter`; hộp thoại hủy đơn `CONFIRMED` hiển thị rõ mức hoàn tiền (`100%` / `50%` / `0%`) trước khi xác nhận.
- [ ] **Phân tách Trách nhiệm:** Không có chuỗi hardcode `"Demo Accommodation"`, `"4.5 km"`, không có `print(token)`, không còn URL ngrok/IP LAN trong codebase.
