import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_booking_app/app_router.dart';
import 'package:hotel_booking_app/app_state.dart';
import 'package:hotel_booking_app/core/di/service_locator.dart';
import 'package:provider/provider.dart' as legacy_provider;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  setupServiceLocator();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  final appState = getIt<AppState>();
  // Khởi chạy nạp token từ SecureStorage ngay sau khi đăng ký DI
  appState.loadToken();

  runApp(
    ProviderScope(
      child: legacy_provider.ChangeNotifierProvider.value(
        value: appState,
        child: MyApp(appRouter: getIt<AppRouter>()),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  final AppRouter? appRouter;

  const MyApp({super.key, this.appRouter});

  @override
  Widget build(BuildContext context) {
    final resolvedRouter = appRouter ??
        (getIt.isRegistered<AppRouter>()
            ? getIt<AppRouter>()
            : AppRouter(appState: AppState.instance));
    return MaterialApp.router(
      title: 'Hotel Booking',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF64BCE3),
          primary: const Color(0xFF64BCE3),
        ),
        useMaterial3: true,
      ),
      routerConfig: resolvedRouter.router,
    );
  }
}
