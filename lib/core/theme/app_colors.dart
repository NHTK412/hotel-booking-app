import 'package:flutter/material.dart';

/// Bảng màu chuẩn duy nhất (Single Source of Truth) cho toàn bộ Mobile App.
/// Đồng bộ 100% hệ màu Trust Blue + Slate + Amber từ Web Portal (DESIGN.md).
abstract final class AppColors {
  // --- Brand / Primary (Trust Blue) ---
  static const Color primary = Color(0xFF1E40AF);
  static const Color primaryHover = Color(0xFF1D4ED8);
  static const Color primaryDark = Color(0xFF1E3A8A);
  static const Color primaryLight = Color(0xFF2563EB);
  static const Color primarySoft = Color(0xFFEFF6FF);
  static const Color primaryBorder = Color(0xFFBFDBFE);

  // --- Accent (Amber / Rating Stars) ---
  static const Color accent = Color(0xFFF59E0B);
  static const Color star = Color(0xFFD97706);
  static const Color starText = Color(0xFFB45309);
  static const Color starSoft = Color(0xFFFFFBEB);
  static const Color starBorder = Color(0xFFFDE68A);

  // --- Surfaces & Neutrals (Slate) ---
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFF8FAFC);
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderSoft = Color(0xFFF1F5F9);

  // --- Typography ---
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textBody = Color(0xFF334155);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);

  // --- Semantic Statuses ---
  static const Color success = Color(0xFF10B981);
  static const Color successText = Color(0xFF059669);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color successBorder = Color(0xFFA7F3D0);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningText = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);

  static const Color info = Color(0xFF0284C7);
  static const Color infoSoft = Color(0xFFF0F9FF);
  static const Color infoBorder = Color(0xFFBAE6FD);

  // --- Trạng thái chờ thanh toán (Waiting for Payment) ---
  static const Color waitingPayment = Color(0xFF7C3AED);
  static const Color waitingPaymentSoft = Color(0xFFF5F3FF);
  static const Color waitingPaymentBorder = Color(0xFFDDD6FE);

  // --- Trạng thái hoàn tiền ---
  static const Color refundPending = Color(0xFFC2410C);
  static const Color refundPendingSoft = Color(0xFFFFF7ED);
  static const Color refunded = Color(0xFF0F766E);
  static const Color refundedSoft = Color(0xFFF0FDFA);
}
