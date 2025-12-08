import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:produk_coba_coba/config/app_config.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';

abstract class BaseApiService {
  @protected
  final storage = const FlutterSecureStorage();

  late final Dio dio;
  bool _isRefreshing = false;

  BaseApiService() {
    _initDio();
  }

  void _initDio() {
    dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseApiUrl,
      connectTimeout: const Duration(milliseconds: AppConfig.connectTimeout),
      receiveTimeout: const Duration(milliseconds: AppConfig.receiveTimeout),
      responseType: ResponseType.json, // Dio otomatis decode JSON
      contentType: Headers.jsonContentType,
    ));

    // --- INTERCEPTOR (JANTUNG DIO) ---
    dio.interceptors.add(
      QueuedInterceptorsWrapper(
        // 1. REQUEST: Selipkan Token & Log
        onRequest: (options, handler) async {
          final token = await storage.read(key: 'access_token');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          Log.i('Dio', '🚀 [${options.method}] ${options.path}');
          return handler.next(options);
        },

        // 2. RESPONSE: Log Sukses
        onResponse: (response, handler) {
          Log.net(response.requestOptions.method, response.requestOptions.path,
              status: response.statusCode,
              body: response.data.toString()
          );
          return handler.next(response);
        },

        // 3. ERROR: Handle 401 & Refresh Token
        onError: (DioException e, handler) async {
          final statusCode = e.response?.statusCode;
          Log.e('Dio', '🔥 Error ${e.requestOptions.path} ($statusCode)', error: e.message);

          // Cek jika error 401 (Unauthorized) dan belum dalam proses refresh
          if (statusCode == 401 && !_isRefreshing) {
            _isRefreshing = true;
            Log.w('Auth', 'Token Expired. Mencoba Refresh...');

            final refreshed = await _refreshToken();
            _isRefreshing = false;

            if (refreshed) {
              // RETRY REQUEST AWAL
              try {
                // Update token di header request yang gagal tadi
                final newToken = await storage.read(key: 'access_token');
                e.requestOptions.headers['Authorization'] = 'Bearer $newToken';

                // Ulangi request
                final cloneReq = await dio.fetch(e.requestOptions);
                return handler.resolve(cloneReq);
              } catch (retryError) {
                // Jika retry gagal juga
                return handler.reject(retryError is DioException ? retryError : e);
              }
            }
          }

          // Lemparkan error ke UI jika bukan 401 atau refresh gagal
          return handler.next(e);
        },
      ),
    );
  }

  // --- HELPER REFRESH TOKEN ---
  Future<bool> _refreshToken() async {
    try {
      final refreshToken = await storage.read(key: 'refresh_token');
      if (refreshToken == null) {
        await baseLogout();
        return false;
      }

      // Kita pakai instance Dio baru untuk refresh agar tidak kena interceptor yang sama (looping)
      final refreshDio = Dio(BaseOptions(baseUrl: AppConfig.baseApiUrl));

      final response = await refreshDio.post(
        '/api/akun/auth/refreshtoken',
        data: {'token': refreshToken},
      );

      if (response.statusCode == 200) {
        final newAccessToken = response.data['accessToken'];
        final newRefreshToken = response.data['refreshToken'];

        await storage.write(key: 'access_token', value: newAccessToken);
        if (newRefreshToken != null) {
          await storage.write(key: 'refresh_token', value: newRefreshToken);
        }
        Log.s('Auth', 'Token Refreshed Successfully');
        return true;
      }

      await baseLogout();
      return false;
    } catch (e) {
      Log.e('Auth', 'Gagal Refresh Token', error: e);
      await baseLogout();
      return false;
    }
  }

  Future<void> baseLogout() async {
    // Logic logout...
    await storage.deleteAll();
    Log.w('Auth', 'Session Cleared');
  }

  // --- HELPER UNWRAP DATA (Compatible with Mongo) ---
  @protected
  dynamic unwrapData(dynamic responseData) {
    if (responseData is Map<String, dynamic>) {
      if (responseData.containsKey('data')) {
        return responseData['data'];
      }
    }
    return responseData;
  }
}