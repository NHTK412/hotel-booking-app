enum BookingStatusEnum {
  waitingForPayment,
  confirmed,
  checkedIn,
  checkedOut,
  canceled,
  expired,
  noShow,
  unknown;

  static BookingStatusEnum fromJson(dynamic raw) {
    if (raw == null) return BookingStatusEnum.unknown;
    switch (raw.toString().trim().toUpperCase()) {
      case 'WAITING_FOR_PAYMENT':
        return BookingStatusEnum.waitingForPayment;
      case 'CONFIRMED':
        return BookingStatusEnum.confirmed;
      case 'CHECKED_IN':
        return BookingStatusEnum.checkedIn;
      case 'CHECKED_OUT':
        return BookingStatusEnum.checkedOut;
      case 'CANCELED':
      case 'CANCELLED':
        return BookingStatusEnum.canceled;
      case 'EXPIRED':
        return BookingStatusEnum.expired;
      case 'NO_SHOW':
        return BookingStatusEnum.noShow;
      default:
        return BookingStatusEnum.unknown;
    }
  }

  String toApiValue() {
    switch (this) {
      case BookingStatusEnum.waitingForPayment:
        return 'WAITING_FOR_PAYMENT';
      case BookingStatusEnum.confirmed:
        return 'CONFIRMED';
      case BookingStatusEnum.checkedIn:
        return 'CHECKED_IN';
      case BookingStatusEnum.checkedOut:
        return 'CHECKED_OUT';
      case BookingStatusEnum.canceled:
        return 'CANCELED';
      case BookingStatusEnum.expired:
        return 'EXPIRED';
      case BookingStatusEnum.noShow:
        return 'NO_SHOW';
      case BookingStatusEnum.unknown:
        return 'UNKNOWN';
    }
  }
}
