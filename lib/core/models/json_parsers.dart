double safeAsDouble(dynamic value, {double fallback = 0.0}) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int safeAsInt(dynamic value, {int fallback = 0}) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

String safeAsString(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  return value.toString();
}

bool safeAsBool(dynamic value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.toLowerCase();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  return fallback;
}

DateTime? safeAsDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}

class PagedResponse<T> {
  final List<T> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool last;

  const PagedResponse({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.last,
  });

  factory PagedResponse.fromJson(
    Map<String, dynamic>? json,
    T Function(Map<String, dynamic>) fromItem,
  ) {
    if (json == null) {
      return const PagedResponse(
        content: [],
        page: 0,
        size: 10,
        totalElements: 0,
        totalPages: 0,
        last: true,
      );
    }
    final rawList = json['content'] as List<dynamic>? ?? const [];
    final items = rawList
        .whereType<Map<String, dynamic>>()
        .map(fromItem)
        .toList();
    return PagedResponse<T>(
      content: items,
      page: safeAsInt(json['page']),
      size: safeAsInt(json['size'], fallback: 10),
      totalElements: safeAsInt(json['totalElements']),
      totalPages: safeAsInt(json['totalPages']),
      last: safeAsBool(json['last'], fallback: true),
    );
  }
}

class ApiError {
  final int status;
  final String errorCode;
  final String message;
  final String? traceId;

  const ApiError({
    required this.status,
    required this.errorCode,
    required this.message,
    this.traceId,
  });

  factory ApiError.fromJson(Map<String, dynamic>? json, {int fallbackStatus = 500}) {
    if (json == null) {
      return ApiError(
        status: fallbackStatus,
        errorCode: 'UNKNOWN_ERROR',
        message: 'Đã xảy ra lỗi không xác định.',
      );
    }
    return ApiError(
      status: safeAsInt(json['status'], fallback: fallbackStatus),
      errorCode: safeAsString(json['errorCode'], fallback: 'UNKNOWN_ERROR'),
      message: safeAsString(json['message'], fallback: 'Đã xảy ra lỗi. Vui lòng thử lại.'),
      traceId: json['traceId']?.toString(),
    );
  }
}
