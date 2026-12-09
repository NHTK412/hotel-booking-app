import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/features/payment/presentation/payment_result_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebViewScreen extends StatefulWidget {
  final String url;
  final int? bookingId;

  const WebViewScreen({super.key, required this.url, this.bookingId});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController controller;
  bool _hasHandledReturn = false;
  int _loadingProgress = 0;

  @override
  void initState() {
    super.initState();

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (mounted) {
              setState(() => _loadingProgress = progress);
            }
          },
          onPageFinished: (String url) async {
            // Loại bỏ khoảng trắng thừa phía trên trang thanh toán VNPay trên Android WebView
            if (url.contains('vnpayment.vn')) {
              try {
                await controller.runJavaScript('''
                  (function() {
                    var style = document.getElementById('vntravel-vnpay-fix');
                    if (!style) {
                      style = document.createElement('style');
                      style.id = 'vntravel-vnpay-fix';
                      style.innerHTML =
                        'html, body { margin-top: 0 !important; padding-top: 0 !important; } ' +
                        '.main, .box-main, .wrapper, .container, header, .header { margin-top: 0 !important; padding-top: 0 !important; }';
                      document.head.appendChild(style);
                    }
                  })();
                ''');
              } catch (_) {}
            }
          },
          onNavigationRequest: (NavigationRequest request) async {
            final uri = Uri.tryParse(request.url);
            if (uri == null) {
              return NavigationDecision.navigate;
            }

            // 1. Chặn vnp_ReturnUrl từ cổng VNPay để chuyển sang màn hình Polling kết quả
            final bool isVnPayReturn =
                uri.path.contains('/payments/vnpay/return') ||
                uri.queryParameters.containsKey('vnp_ResponseCode') ||
                uri.scheme == 'hotelbooking';
            if (isVnPayReturn) {
              _navigateToPaymentResult();
              return NavigationDecision.prevent;
            }

            // 2. Cho phép mở ứng dụng ngân hàng / ví bên ngoài qua scheme không phải http/https
            if (uri.scheme != 'http' && uri.scheme != 'https') {
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  void _navigateToPaymentResult() {
    if (_hasHandledReturn || !mounted) return;
    _hasHandledReturn = true;

    if (widget.bookingId != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => PaymentResultScreen(bookingId: widget.bookingId!),
        ),
      );
    } else {
      context.go('/calendar');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        title: const Text('Thanh toán VNPay'),
        centerTitle: true,
        leading: IconButton(
          onPressed: () {
            if (widget.bookingId != null) {
              _navigateToPaymentResult();
            } else {
              context.go('/calendar');
            }
          },
          icon: const Icon(Icons.arrow_back_ios_new),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: Color(0xFFE5E7EB)),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: Stack(
          children: [
            WebViewWidget(controller: controller),
            if (_loadingProgress < 100)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(
                  value: _loadingProgress > 0 ? _loadingProgress / 100.0 : null,
                  minHeight: 2,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
