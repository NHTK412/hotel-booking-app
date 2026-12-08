import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/app_state.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/data/model/api_response.dart';
import 'package:hotel_booking_app/data/model/auth/auth_resgister.dart';
import 'package:hotel_booking_app/data/model/auth/auth_response.dart';
import 'package:hotel_booking_app/data/model/auth/verify_otp_response.dart';
import 'package:hotel_booking_app/data/repositories/auth_repository.dart';
import 'package:hotel_booking_app/data/service/auth_service.dart';
import 'package:provider/provider.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;
  final bool alreadySent;
  final AuthRegister? pendingRegister;

  const OtpVerificationScreen({
    super.key,
    required this.email,
    this.alreadySent = false,
    this.pendingRegister,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  static const int _otpLength = 6;
  static const Color _primaryBlue = AppColors.primary;
  static const Color _lightBlueBg = AppColors.primarySoft;

  Timer? _timer;
  int _secondsRemaining = 60;
  bool _isSending = false;
  bool _isVerifying = false;

  final List<FocusNode> _focusNodes = List.generate(_otpLength, (_) => FocusNode());
  final List<TextEditingController> _controllers = List.generate(
    _otpLength,
    (_) => TextEditingController(),
  );

  @override
  void initState() {
    super.initState();
    _startTimer(60);
    if (!widget.alreadySent) {
      _sendOtp();
    }
  }

  bool get _isRegisterMode => widget.pendingRegister != null;

  Future<void> _sendOtp() async {
    if (_isSending) return;
    setState(() => _isSending = true);
    try {
      await AuthRepository(AuthService()).sendOtp(
        widget.email,
        purpose: _isRegisterMode ? 'REGISTER' : 'RESET_PASSWORD',
      );
    } on DioException catch (e) {
      if (!mounted) return;
      final String msg = (e.response?.data is Map && e.response?.data['message'] != null)
          ? e.response!.data['message'].toString()
          : "Không thể gửi mã OTP. Vui lòng thử lại sau.";
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Không thể gửi mã OTP. Vui lòng thử lại.")),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _startTimer(int seconds) {
    _timer?.cancel();
    setState(() => _secondsRemaining = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _verifyOtp() async {
    if (_isVerifying) return;
    final String otpCode = _controllers.map((e) => e.text.trim()).join();
    if (otpCode.length < _otpLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng nhập đủ 6 chữ số OTP.")),
      );
      return;
    }

    setState(() => _isVerifying = true);
    try {
      if (_isRegisterMode) {
        final ApiResponse<AuthResponse> response = await AuthRepository(
          AuthService(),
        ).register(widget.pendingRegister!.copyWith(otp: otpCode));
        if (!mounted) return;

        if (response.code != null &&
            response.code! >= 200 &&
            response.code! < 300 &&
            response.data != null) {
          final AuthResponse authResponse = response.data!;
          await context.read<AppState>().logIn(
            authResponse.accessToken ?? "",
            authResponse.userId,
            refreshToken: authResponse.refreshToken,
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Tạo tài khoản thành công! Chào mừng bạn đến với VnTravel."),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response.message ?? "Đăng ký thất bại.")),
          );
        }
        return;
      }

      final ApiResponse<VerifyOtpResponse> response =
          await AuthRepository(AuthService()).verifyOtp(widget.email, otpCode);
      if (!mounted) return;

      final VerifyOtpResponse? verifyData = response.data;
      if (verifyData?.isValid == true &&
          verifyData?.resetToken != null &&
          verifyData!.resetToken!.isNotEmpty) {
        context.push('/reset-password', extra: verifyData.resetToken);
      } else {
        final int? remain = verifyData?.remainingAttempts;
        final String msg = remain != null
            ? "Mã OTP chưa chính xác (còn $remain lần thử)."
            : "Mã OTP không hợp lệ.";
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } on DioException catch (e) {
      if (!mounted) return;
      final String msg = (e.response?.data is Map && e.response?.data['message'] != null)
          ? e.response!.data['message'].toString()
          : "Xác thực OTP thất bại. Vui lòng thử lại.";
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Đã xảy ra lỗi khi xác thực OTP.")),
      );
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _focusNodes) {
      n.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF334155)),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(color: _lightBlueBg, shape: BoxShape.circle),
                child: const Icon(Icons.lock_person_rounded, size: 48, color: _primaryBlue),
              ),
              const SizedBox(height: 20),
              Text(
                _isRegisterMode ? "Xác thực đăng ký" : "Xác thực OTP",
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 8),
              const Text(
                "Mã xác thực 6 chữ số đã được gửi tới email",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 4),
              Text(
                widget.email,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(_otpLength, _buildOtpBox),
              ),
              const SizedBox(height: 28),
              _secondsRemaining > 0
                  ? Text(
                      "Gửi lại mã sau ${_secondsRemaining.toString().padLeft(2, '0')}s",
                      style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
                    )
                  : TextButton(
                      onPressed: _isSending
                          ? null
                          : () {
                              for (final c in _controllers) {
                                c.clear();
                              }
                              _startTimer(60);
                              _sendOtp();
                            },
                      child: const Text(
                        "Gửi lại mã OTP",
                        style: TextStyle(color: _primaryBlue, fontWeight: FontWeight.w600),
                      ),
                    ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isVerifying ? null : _verifyOtp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : Text(
                          _isRegisterMode ? "XÁC NHẬN & TẠO TÀI KHOẢN" : "XÁC THỰC MÃ OTP",
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOtpBox(int index) {
    return Container(
      width: 48,
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _focusNodes[index].hasFocus ? _primaryBlue : const Color(0xFFE2E8F0),
          width: 1.5,
        ),
      ),
      child: Center(
        child: TextField(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          autofocus: index == 0,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          maxLength: 1,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
          decoration: const InputDecoration(
            counterText: "",
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (value) {
            if (value.isNotEmpty) {
              if (index < _otpLength - 1) {
                FocusScope.of(context).requestFocus(_focusNodes[index + 1]);
              } else {
                FocusScope.of(context).unfocus();
              }
            } else if (index > 0) {
              FocusScope.of(context).requestFocus(_focusNodes[index - 1]);
            }
            setState(() {});
          },
          onTap: () => setState(() {}),
        ),
      ),
    );
  }
}
