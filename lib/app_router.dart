import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/app_state.dart';
import 'package:hotel_booking_app/features/auth/presentation/splash_screen.dart';
import 'package:hotel_booking_app/features/notification/presentation/notification_center_screen.dart';
import 'package:hotel_booking_app/features/payment/presentation/payment_result_screen.dart';
import 'package:hotel_booking_app/features/wallet/presentation/wallet_screen.dart';
import 'package:hotel_booking_app/features/voucher/presentation/voucher_wallet_screen.dart';
import 'package:hotel_booking_app/screens/booking_screen.dart';
import 'package:hotel_booking_app/screens/calendar_detail_screen.dart';
import 'package:hotel_booking_app/screens/calendar_screen.dart';
import 'package:hotel_booking_app/screens/favorite_hotel_screen.dart';
import 'package:hotel_booking_app/screens/filter_hotel_screen.dart';
import 'package:hotel_booking_app/screens/home_screen.dart';
import 'package:hotel_booking_app/screens/hotel_list_screen.dart';
import 'package:hotel_booking_app/screens/locations_screen.dart';
import 'package:hotel_booking_app/data/model/auth/auth_resgister.dart';
import 'package:hotel_booking_app/screens/forgot_password_screen.dart';
import 'package:hotel_booking_app/screens/login_screen.dart';
import 'package:hotel_booking_app/screens/main_menu_screen.dart';
import 'package:hotel_booking_app/screens/map_screen.dart';
import 'package:hotel_booking_app/screens/otp_verification_screen.dart';
import 'package:hotel_booking_app/screens/payment_screen.dart';
import 'package:hotel_booking_app/screens/profile_screen.dart';
import 'package:hotel_booking_app/screens/register_screen.dart';
import 'package:hotel_booking_app/screens/reset_password_screen.dart';
import 'package:hotel_booking_app/screens/review_detail_screen.dart';
import 'package:hotel_booking_app/screens/room_detail_screen.dart';
import 'package:hotel_booking_app/screens/search_hotel_screen.dart';

class AppRouter {
  final AppState appState;
  BookingParams? _lastBookingParams;

  AppRouter({required this.appState});

  // Khởi tạo GoRouter 1 lần duy nhất (không tạo mới trong Widget.build)
  late final GoRouter router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: appState,
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      // Login route (ngoài StatefulShellRoute)
      GoRoute(path: '/', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) {
          return const RegisterScreen();
        },
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) {
          final String initialEmail = state.uri.queryParameters['email'] ?? '';
          return ForgotPasswordScreen(initialEmail: initialEmail);
        },
      ),
      GoRoute(
        path: "/password_reset",
        builder: (context, state) {
          final String email = state.uri.queryParameters['email'] ?? '';
          final bool alreadySent = state.uri.queryParameters['sent'] == '1';
          final AuthRegister? pendingRegister = state.extra is AuthRegister
              ? state.extra as AuthRegister
              : null;

          return OtpVerificationScreen(
            email: email,
            alreadySent: alreadySent,
            pendingRegister: pendingRegister,
          );
        },
      ),
      GoRoute(
        path: "/reset-password",
        builder: (context, state) {
          final String resetToken = (state.extra as String?) ??
              state.uri.queryParameters['resetToken'] ??
              '';
          return ResetPasswordScreen(resetToken: resetToken);
        },
      ),
      GoRoute(
        path: "/accommodation/:accommodationId",
        builder: (context, state) {
          final int accommodationId = int.parse(
            state.pathParameters['accommodationId']!,
          );

          return HotelListScreen(accommodationId: accommodationId);
        },
      ),

      GoRoute(
        path: "/room-type/:roomTypeId",
        builder: (context, state) {
          final int roomTypeId = int.parse(state.pathParameters['roomTypeId']!);

          return RoomDetailScreen(roomTypeId: roomTypeId);
        },
      ),

      GoRoute(
        path: "/reviews",
        builder: (context, state) {
          final int roomTypeId = state.extra as int;
          return ReviewDetailScreen(roomTypeId: roomTypeId);
        },
      ),

      GoRoute(
        path: "/filter",
        builder: (context, state) {
          return const FilterHotelScreen();
        },
      ),

      GoRoute(
        path: "/locations",
        builder: (context, state) {
          // return LocationsScreen();
          return const LocationsScreen();
        },
      ),

      GoRoute(
        path: "/search",
        builder: (context, state) {
          return const SearchHotelScreen();
        },
      ),

      GoRoute(
        path: "/payment",
        builder: (context, state) {
          final BookingParams? incoming = state.extra is BookingParams
              ? state.extra as BookingParams
              : null;
          if (incoming != null) {
            _lastBookingParams = incoming;
          }
          final BookingParams? params = incoming ?? _lastBookingParams;
          if (params == null) {
            return const HomeScreen();
          }
          return PaymentScreen(bookingParams: params);
        },
      ),
      GoRoute(
        path: "/notifications",
        builder: (context, state) => const NotificationCenterScreen(),
      ),
      GoRoute(
        path: "/wallet",
        builder: (context, state) => const WalletScreen(),
      ),
      GoRoute(
        path: "/voucher-wallet",
        builder: (context, state) => const VoucherWalletScreen(),
      ),
      GoRoute(
        path: "/payment-result/:bookingId",
        builder: (context, state) {
          final int bookingId = int.tryParse(state.pathParameters['bookingId'] ?? '') ?? 0;
          return PaymentResultScreen(bookingId: bookingId);
        },
      ),
      GoRoute(
        path: "/booking",
        builder: (context, state) {
          final BookingParams? incoming = state.extra is BookingParams
              ? state.extra as BookingParams
              : null;
          if (incoming != null) {
            _lastBookingParams = incoming;
          }
          final BookingParams? params = incoming ?? _lastBookingParams;
          if (params == null) {
            return const HomeScreen();
          }
          return BookingScreen(bookingParams: params);
        },
      ),

      GoRoute(
        path: "/calendar_detail",
        builder: (context, state) {
          final tabFromQuery = int.tryParse(
            state.uri.queryParameters['tab'] ?? '',
          );
          final tabFromExtra = state.extra is int ? state.extra as int : null;
          return CalendarDetailScreen(
            initialTabIndex: tabFromQuery ?? tabFromExtra ?? 0,
          );
        },
      ),

      GoRoute(path: "/map", builder: (context, state) => const MapScreen()),

      // StatefulShellRoute cho bottom navigation
      // StatefulShellRoute.indexedStack(
      // Không dùng indexdStack
      ShellRoute(
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/calendar',
            builder: (context, state) => const CalendarScreen(),
          ),
          GoRoute(
            path: '/favorites',
            builder: (context, state) => const FavoriteHotelScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
        builder: (context, state, child) {
          // 'child' chính là nội dung của các Route con (Home, Calendar,...)
          return MainMenuScreen(child: child);
        },
      ),
    ],
    redirect: (context, state) {
      final bool isInitialized = appState.initialized;
      final bool isLoggedIn = appState.isLoggedIn;
      final String location = state.matchedLocation;

      if (!isInitialized) {
        return location == '/splash' ? null : '/splash';
      }

      if (location == '/splash') {
        return isLoggedIn ? '/home' : '/';
      }

      // Nếu chưa login và không ở trang login -> redirect về login
      if (!isLoggedIn &&
          (location != '/' &&
              location != '/register' &&
              location != '/forgot-password' &&
              location != '/password_reset' &&
              location != '/reset-password')) {
        return '/';
      }

      // Nếu đã login và đang ở các trang Auth -> redirect về home
      if (isLoggedIn &&
          (location == '/' ||
              location == '/register' ||
              location == '/forgot-password' ||
              location == '/password_reset' ||
              location == '/reset-password')) {
        return '/home';
      }

      // Không redirect
      return null;
    },
  );
}

class BookingParams {
  final int roomTypeId;
  final int? accommodationId;
  final double originalPrice;
  final double discountedPrice;
  final String accommodationName;
  final String roomTypeName;
  final String? customerName;
  final String? customerPhone;
  final String? customerEmail;
  final DateTime? checkInDate;
  final DateTime? checkOutDate;
  final String? checkInTime;
  final String? checkOutTime;

  BookingParams({
    required this.roomTypeId,
    this.accommodationId,
    required this.originalPrice,
    required this.accommodationName,
    required this.discountedPrice,
    required this.roomTypeName,
    this.customerName,
    this.customerPhone,
    this.customerEmail,
    this.checkInDate,
    this.checkOutDate,
    this.checkInTime,
    this.checkOutTime,
  });

  // Thay thế cho hàm updateCustomerInfo
  BookingParams copyWith({
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    DateTime? checkInDate,
    DateTime? checkOutDate,
    String? checkInTime,
    String? checkOutTime,
  }) {
    return BookingParams(
      roomTypeId: roomTypeId,
      accommodationId: accommodationId,
      originalPrice: originalPrice,
      accommodationName: accommodationName,
      roomTypeName: roomTypeName,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerEmail: customerEmail ?? this.customerEmail,
      checkInDate: checkInDate ?? this.checkInDate,
      checkOutDate: checkOutDate ?? this.checkOutDate,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      discountedPrice: discountedPrice,
    );
  }

  factory BookingParams.fromState(GoRouterState state) {
    final qp = state.uri.queryParameters;

    if (state.extra is BookingParams) {
      return state.extra as BookingParams;
    }

    return BookingParams(
      roomTypeId: int.tryParse(qp['roomTypeId'] ?? '') ?? 0,
      accommodationId: int.tryParse(qp['accommodationId'] ?? ''),
      originalPrice: double.tryParse(qp['originalPrice'] ?? '') ?? 0.0,
      accommodationName: qp['accommodationName'] ?? '',
      roomTypeName: qp['roomTypeName'] ?? '',
      discountedPrice: double.tryParse(qp['discountedPrice'] ?? '') ?? 0.0,
    );
  }
}
