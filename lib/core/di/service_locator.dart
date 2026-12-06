import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:hotel_booking_app/app_router.dart';
import 'package:hotel_booking_app/app_state.dart';
import 'package:hotel_booking_app/core/network/app_client.dart';
import 'package:hotel_booking_app/core/storage/secure_token_storage.dart';

final GetIt getIt = GetIt.instance;

void setupServiceLocator() {
  if (!getIt.isRegistered<SecureTokenStorage>()) {
    getIt.registerSingleton<SecureTokenStorage>(SecureTokenStorage.instance);
  }
  if (!getIt.isRegistered<Connectivity>()) {
    getIt.registerLazySingleton<Connectivity>(() => Connectivity());
  }
  if (!getIt.isRegistered<ApiClient>()) {
    getIt.registerSingleton<ApiClient>(ApiClient());
  }
  if (!getIt.isRegistered<Dio>()) {
    getIt.registerSingleton<Dio>(getIt<ApiClient>().dio);
  }
  if (!getIt.isRegistered<AppState>()) {
    getIt.registerSingleton<AppState>(AppState.instance);
  }
  if (!getIt.isRegistered<AppRouter>()) {
    getIt.registerSingleton<AppRouter>(AppRouter(appState: getIt<AppState>()));
  }
}
