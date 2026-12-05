class VerifyOtpResponse {
  final int? expiresInSeconds;
  final bool? isValid;
  final String? resetToken;
  final int? remainingAttempts;

  VerifyOtpResponse({
    this.expiresInSeconds,
    this.isValid,
    this.resetToken,
    this.remainingAttempts,
  });

  factory VerifyOtpResponse.fromJson(Map<String, dynamic> json) {
    return VerifyOtpResponse(
      expiresInSeconds: (json['expiresInSeconds'] as num?)?.toInt(),
      isValid: json['isValid'] as bool?,
      resetToken: json['resetToken'] as String?,
      remainingAttempts: (json['remainingAttempts'] as num?)?.toInt(),
    );
  }
}
