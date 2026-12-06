import 'package:hotel_booking_app/config/app_config.dart';

class MediaUrlResolver {
  MediaUrlResolver._();

  /// Trả về URL đầy đủ cho ảnh MinIO/CDN hoặc fallback nếu rỗng.
  /// Nếu Backend đã trả về full URL (http/https) thì dùng trực tiếp, không ghép lặp baseUrl.
  static String resolve(String? rawPath) {
    if (rawPath == null || rawPath.trim().isEmpty) {
      return '';
    }
    final cleaned = rawPath.trim();
    if (cleaned.startsWith('http://') || cleaned.startsWith('https://')) {
      return cleaned;
    }
    final base = AppConfig.baseUrl.endsWith('/')
        ? AppConfig.baseUrl
        : '${AppConfig.baseUrl}/';
    final normalized = cleaned.startsWith('/') ? cleaned.substring(1) : cleaned;
    return '${base}images/$normalized';
  }

  static bool isSuccessStatusCode(int? statusCode) {
    return statusCode != null && statusCode >= 200 && statusCode < 300;
  }
}
