import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_booking_app/app_state.dart';
import 'package:hotel_booking_app/core/di/service_locator.dart';

final dioProvider = Provider<Dio>((ref) => getIt<Dio>());

final appStateProvider = Provider<AppState>((ref) => getIt<AppState>());
