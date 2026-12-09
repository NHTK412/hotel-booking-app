# Hotel Booking — Ứng Dụng Di Động Khách Hàng (Mobile App)

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-Android%20%7C%20iOS-02569B.svg?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.10-0175C2.svg?logo=dart&logoColor=white)](https://dart.dev/)
[![Riverpod](https://img.shields.io/badge/State-Riverpod%20%2B%20get__it-00A8E8.svg)](https://riverpod.dev/)
[![GoRouter](https://img.shields.io/badge/Routing-GoRouter-02569B.svg)](https://pub.dev/packages/go_router)
[![OpenStreetMap](https://img.shields.io/badge/Map-OpenStreetMap-7EBC6F.svg?logo=openstreetmap&logoColor=white)](https://pub.dev/packages/flutter_map)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%2B%20FCM-FFCA28.svg?logo=firebase&logoColor=black)](https://firebase.google.com/)

Ứng dụng di động dành cho **Khách hàng** trong hệ thống **Hotel Booking**, hỗ trợ toàn bộ hành trình đặt phòng trên điện thoại: tìm kiếm khách sạn trên bản đồ, lưu và áp mã giảm giá, thanh toán trực tuyến hoặc bằng ví nội bộ, nhận mã QR để check-in tại quầy ngay cả khi không có mạng và theo dõi thông báo đơn đặt phòng.

> Thuộc dự án [**Hotel Booking (Kho mã nguồn gốc)**](https://github.com/NHTK412/hotel-booking) · [Backend API](https://github.com/NHTK412/hotel-booking-be) · [Web Portal](https://github.com/NHTK412/hotel_booking_fe)

---

## Mục Lục

- [Tính Năng Dành Cho Khách Hàng](#tính-năng-dành-cho-khách-hàng)
- [Hành Trình Đặt Phòng Trên Ứng Dụng](#hành-trình-đặt-phòng-trên-ứng-dụng)
- [Hướng Dẫn Cài Đặt & Chạy Ứng Dụng](#hướng-dẫn-cài-đặt--chạy-ứng-dụng)
- [Kiểm Thử & Kiểm Tra Mã Nguồn](#kiểm-thử--kiểm-tra-mã-nguồn)
- [Các Bài Toán Kỹ Thuật Đã Giải Quyết](#các-bài-toán-kỹ-thuật-đã-giải-quyết)
- [Công Nghệ & Cấu Trúc Thư Mục](#công-nghệ--cấu-trúc-thư-mục)
- [Ảnh Chụp Màn Hình](#ảnh-chụp-màn-hình)
- [Giấy Phép](#giấy-phép)

---

## Tính Năng Dành Cho Khách Hàng

- **Tài khoản & Đăng nhập:** Đăng ký, đăng nhập bằng email/mật khẩu hoặc tài khoản Google; quên mật khẩu xác thực qua mã OTP 6 số gửi về email.
- **Tìm kiếm & Bản đồ:** Tìm khách sạn theo 34 tỉnh/thành phố, ngày nhận/trả phòng, khoảng giá và số lượng khách; xem vị trí trực quan trên bản đồ **OpenStreetMap**.
- **Đặt phòng & Ví Voucher:** Giữ chỗ 15 phút khi thanh toán; lưu mã ưu đãi vào **Ví Voucher** cá nhân và áp mã giảm giá của khách sạn hoặc mã trợ giá từ sàn.
- **Thanh toán linh hoạt:** Thanh toán qua cổng **VNPay** ngay trong ứng dụng hoặc trừ trực tiếp từ **Ví nội bộ**; theo dõi lịch sử giao dịch ví và số tiền hoàn.
- **Mã QR Check-in không cần mạng & Hủy phòng:** Hiển thị mã QR Check-in ngay cả khi thiết bị mất kết nối Internet; hỗ trợ hủy phòng kèm xem trước mức tiền được hoàn theo chính sách.
- **Đánh giá & Thông báo:** Gửi đánh giá sau khi lưu trú; nhận thông báo đẩy qua **Firebase** và xem lại toàn bộ thông báo (đã đọc/chưa đọc) trong Trung tâm Thông báo.

---

## Hành Trình Đặt Phòng Trên Ứng Dụng

```mermaid
flowchart LR
    A["Tìm khách sạn\n& xem bản đồ"] --> B["Chọn phòng\n& áp Ví Voucher"]
    B --> C["Thanh toán qua\nVNPay hoặc Ví"]
    C --> D["Nhận mã QR Check-in\n(xem được offline)"]
    D --> E["Nhận phòng tại quầy\n& gửi đánh giá"]
```

---

## Hướng Dẫn Cài Đặt & Chạy Ứng Dụng

### Yêu cầu
- Đã cài đặt **Flutter SDK**, **Android Studio** (cho Android) hoặc **Xcode** (cho iOS).
- Máy chủ **Backend API** (`hotel-booking-be`) đang chạy cục bộ (mặc định cổng `8080`).

### Các bước thực hiện

```bash
# 1. Tải mã nguồn
git clone https://github.com/NHTK412/hotel-booking-app.git
cd hotel-booking-app

# 2. Cài đặt các thư viện cần thiết
flutter pub get

# 3. Chuẩn bị file cấu hình Firebase từ file mẫu
cp lib/firebase_options.example.dart lib/firebase_options.dart
# Sao chép file google-services.json vào android/app/
# (và GoogleService-Info.plist vào ios/Runner/ nếu chạy trên iOS)
```

Chạy ứng dụng và truyền địa chỉ Backend qua `--dart-define`:

```bash
# Chạy trên Android Emulator (10.0.2.2 trỏ về localhost của máy tính)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1/

# Chạy trên điện thoại thật hoặc iOS Simulator (thay <LOCAL_IP> bằng IP mạng LAN của máy chạy Backend)
flutter run --dart-define=API_BASE_URL=http://<LOCAL_IP>:8080/api/v1/
```

> **Dùng thử nhanh:** Khi Backend được bật `MOCK_DATA=true`, bạn có thể đăng nhập ngay bằng tài khoản khách hàng mẫu `customer.demo@hotelbooking.local` / `Demo@123456`.

---

## Kiểm Thử & Kiểm Tra Mã Nguồn

```bash
# Kiểm tra phân tích tĩnh (đảm bảo 0 lỗi)
flutter analyze --no-fatal-infos --no-fatal-warnings

# Chạy bộ kiểm thử Unit & Widget Test
flutter test
```

---

## Các Bài Toán Kỹ Thuật Đã Giải Quyết

| Bài toán | Cách xử lý |
| :--- | :--- |
| **Lưu token an toàn & tự làm mới phiên đăng nhập** | Lưu thông tin phiên trong bộ nhớ mã hóa (`flutter_secure_storage`) và cài hàng đợi làm mới token trong **Dio Interceptor** để không làm gián đoạn thao tác của khách khi token hết hạn. |
| **Khách đến quầy lễ tân nhưng điện thoại không có mạng** | Lưu cục bộ mã QR Check-in đã được ký số từ máy chủ và hiển thị bằng `qr_flutter`, kết hợp `connectivity_plus` để nhận biết trạng thái mạng. |
| **Cập nhật kết quả thanh toán VNPay ngay lập tức** | Mở luồng thanh toán qua WebView / Deep Link và tự động kiểm tra trạng thái thanh toán (**Status Polling**) để chuyển màn hình ngay khi giao dịch hoàn tất. |
| **Hiển thị bản đồ & xử lý khi khách từ chối quyền vị trí** | Dùng **OpenStreetMap** (`flutter_map`) tránh phụ thuộc khóa bản đồ tính phí; xử lý phương án dự phòng an toàn khi thiết bị tắt GPS. |

---

## Công Nghệ & Cấu Trúc Thư Mục

**Công nghệ sử dụng:** Flutter, Dart, Riverpod, `get_it`, GoRouter, Dio, `flutter_secure_storage`, `flutter_map` (OpenStreetMap), `geolocator`, `qr_flutter`, `webview_flutter`, Firebase Auth & Cloud Messaging, `connectivity_plus`.

```text
hotel-booking-app/
├── android/                        # Cấu hình build cho Android
├── ios/                            # Cấu hình build cho iOS
├── assets/images/                  # Logo, màn hình chờ và hình ảnh tĩnh
├── DESIGN.md                       # Quy chuẩn thiết kế giao diện ứng dụng
├── .env.example                    # Mẫu biến môi trường cho --dart-define
├── pubspec.yaml                    # Danh sách thư viện Flutter
├── test/                           # Kiểm thử đơn vị và giao diện (Unit & Widget Test)
└── lib/
    ├── main.dart                   # Điểm khởi chạy ứng dụng
    ├── app_router.dart             # Khai báo đường dẫn và điều hướng (GoRouter)
    ├── app_state.dart              # Trạng thái đăng nhập toàn ứng dụng
    ├── fcm_initializer.dart        # Lắng nghe thông báo đẩy Firebase
    ├── firebase_options.example.dart # Mẫu cấu hình Firebase
    ├── core/                       # Cấu hình mạng (Dio), chuẩn hóa đường dẫn ảnh MinIO, giao diện
    ├── config/                     # Cấu hình địa chỉ máy chủ API
    ├── data/                       # Mô hình dữ liệu và các dịch vụ gọi API
    ├── features/                   # Chia thư mục theo từng nhóm tính năng
    │   ├── auth/                   # Đăng nhập, đăng ký, OTP, Google Sign-In
    │   ├── booking/                # Đặt phòng, lịch sử đơn, mã QR, hủy phòng
    │   ├── notification/           # Trung tâm thông báo
    │   ├── payment/                # Thanh toán VNPay & kiểm tra trạng thái
    │   ├── voucher/                # Kho ưu đãi và Ví Voucher
    │   └── wallet/                 # Ví khách hàng và lịch sử giao dịch
    ├── components/                 # Các thành phần giao diện tái sử dụng
    └── screens/                    # Các màn hình chính (Trang chủ, Tìm kiếm, Bản đồ, Hồ sơ)
```

---

## Ảnh Chụp Màn Hình

| Đăng Nhập | Trang Chủ & Khám Phá | Chi Tiết Khách Sạn | Chi Tiết Phòng |
| :---: | :---: | :---: | :---: |
| ![Đăng nhập](screenshots/app-login.png) | ![Trang chủ](screenshots/app-home.png) | ![Chi tiết khách sạn](screenshots/app-hotel-detail.png) | ![Chi tiết phòng](screenshots/app-room-detail.png) |

| Thông Tin Đặt Phòng | Thanh Toán | Lịch Đặt Phòng | Chi Tiết Đơn & QR |
| :---: | :---: | :---: | :---: |
| ![Thông tin đặt phòng](screenshots/app-booking-info.png) | ![Thanh toán](screenshots/app-payment.png) | ![Lịch đặt phòng](screenshots/app-booking-history.png) | ![Chi tiết đơn đặt phòng](screenshots/app-booking-detail.png) |

---

## Giấy Phép

Dự án được phát hành theo giấy phép **MIT**. Xem chi tiết tại tệp [LICENSE](LICENSE).
