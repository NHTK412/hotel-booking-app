# DESIGN.md — Hệ thống Thiết kế Mobile App (`hotel-booking-app` v2.0)

> **Đồng bộ thương hiệu:** Chung hệ màu **Trust Blue (`#1E40AF`) + Slate + Amber** với Web Portal (`hotel-booking-fe/DESIGN.md`).  
> **Single Source of Truth:** Mọi màu sắc và cấu hình Material 3 tập trung tại [`lib/core/theme/app_colors.dart`](lib/core/theme/app_colors.dart) và [`lib/core/theme/app_theme.dart`](lib/core/theme/app_theme.dart).

---

## 1. Quy tắc Cứng (Zero Hardcoded Hex)
- **Tuyệt đối không dùng lại mã màu cũ** `#64BCE3` / `#65BCE3` (độ tương phản chữ trắng thấp ~2.1:1).
- Mọi widget mới hoặc cập nhật phải tham chiếu `AppColors.*` hoặc `Theme.of(context).colorScheme`.
- Mọi nhãn, nút bấm, thông báo hướng người dùng cuối viết **100% tiếng Việt tự nhiên**, không để lộ thuật ngữ kỹ thuật.
- Mọi nút thao tác chính phải đạt chiều cao tối thiểu `48dp` (`minimumSize: Size(0, 48)`), tôn trọng `SafeArea` ở cả thanh điều hướng đáy và sticky CTA bar.

---

## 2. Bảng Màu Chuẩn (`AppColors`)

| Token | Hex | Vai trò |
| :--- | :--- | :--- |
| `AppColors.primary` | `#1E40AF` | Nút hành động chính (CTA), tab đang chọn, giá cuối, icon chủ đạo |
| `AppColors.primaryDark` | `#1E3A8A` | Nhấn mạnh / trạng thái active sâu |
| `AppColors.primarySoft` | `#EFF6FF` | Nền pill đang chọn, hộp icon tiện ích, highlight nhẹ |
| `AppColors.accent` / `star` | `#F59E0B` / `#D97706` | Sao đánh giá, badge hạng sao |
| `AppColors.background` | `#F8FAFC` | Nền màn hình tổng thể (Slate 50) |
| `AppColors.surface` | `#FFFFFF` | Nền thẻ, bottom sheet, thanh điều hướng |
| `AppColors.border` | `#E2E8F0` | Viền card, đường phân cách |
| `AppColors.textPrimary` | `#0F172A` | Tiêu đề, tên phòng/khách sạn, số liệu quan trọng |
| `AppColors.textSecondary` | `#475569` | Địa chỉ, mô tả phụ, nhãn thông số |
| `AppColors.textMuted` | `#94A3B8` | Placeholder, metadata phụ |
| `AppColors.success` | `#10B981` | Thành công, đã trả phòng, đã xác thực |
| `AppColors.danger` | `#DC2626` | Ưu đãi giảm giá (`-10%`), hủy phòng, lỗi |
| `AppColors.info` | `#0284C7` | Đang lưu trú, thông tin hệ thống |
| `AppColors.waitingPayment` | `#7C3AED` | Trạng thái chờ thanh toán |

---

## 3. Quy chuẩn Bố cục Màn hình Chính
- **Hero Detail (Chi tiết phòng / khách sạn):** `SliverAppBar` tràn viền vuốt ngang nhiều ảnh + thanh đáy 2 cột (`Giá / đêm` bên trái | nút CTA `#1E40AF` bên phải).
- **Bản đồ (OpenStreetMap `flutter_map`):** Thanh chọn nhanh nổi trên đầu (`Gần tôi` + `Tỉnh/Thành phố` + `Quận/Huyện`), marker dạng thẻ giá đổi màu `AppColors.primary` khi chọn.
- **Thẻ danh sách (Card):** Bo góc `16px`, viền mảnh `1px AppColors.border`, ảnh bo góc rõ ràng, tách riêng tên phòng/khách sạn khỏi khối giá để tuyệt đối không dính chữ.
