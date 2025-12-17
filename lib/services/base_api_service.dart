// [FILE: lib/services/base_api_service.dart]

import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:produk_coba_coba/config/app_config.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart'; // Pastikan path ini benar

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
      baseUrl: AppConfig.baseApiUrl, // Pastikan ini mengarah ke http://IP_LAPTOP:4000
      connectTimeout: const Duration(milliseconds: AppConfig.connectTimeout),
      receiveTimeout: const Duration(milliseconds: AppConfig.receiveTimeout),
      responseType: ResponseType.json,
      contentType: Headers.jsonContentType,
      validateStatus: (status) {
        // Biarkan Dio menganggap 400/401/403/404/500 sebagai valid response sementara
        // agar kita bisa handle body error-nya manual di Interceptor/Try-Catch
        return status != null && status < 505;
      },
    ));

    dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await storage.read(key: 'access_token');
          // Inject Token jika ada
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          // [UPDATE] Inject TenantID jika tersimpan (Penting untuk Multi-Tenant)
          final tenantID = await storage.read(key: 'tenantID');
          if (tenantID != null && !options.queryParameters.containsKey('tenantID')) {
            // Opsional: Inject ke query param otomatis jika method GET
            if(options.method == 'GET') {
              options.queryParameters['tenantID'] = tenantID;
            }
          }

          Log.i('Dio', '🚀 [${options.method}] ${options.path}');
          return handler.next(options);
        },

        onResponse: (response, handler) {
          // Cek status code manual karena validateStatus kita loose
          if (response.statusCode! >= 200 && response.statusCode! < 300) {
            Log.net(response.requestOptions.method, response.requestOptions.path,
                status: response.statusCode,
                body: response.data.toString()
            );
            return handler.next(response);
          } else {
            // Jika status error (4xx, 5xx), lempar ke onError manual
            return handler.reject(
              DioException(
                requestOptions: response.requestOptions,
                response: response,
                type: DioExceptionType.badResponse,
                error: response.data,
              ),
              true, // handler.next tidak dipanggil, lari ke catch/onError
            );
          }
        },

        onError: (DioException e, handler) async {
          final statusCode = e.response?.statusCode;

          // [LOGIC BARU] Parsing Error Message dari Backend
          final cleanMessage = _extractErrorMessage(e);
          Log.e('Dio', '🔥 Error ${e.requestOptions.path} ($statusCode)', error: cleanMessage);

          // Handle 401 Unauthorized (Token Expired)
          if (statusCode == 401 && !_isRefreshing) {
            _isRefreshing = true;
            Log.w('Auth', 'Token Expired. Mencoba Refresh...');

            final refreshed = await _refreshToken();
            _isRefreshing = false;

            if (refreshed) {
              try {
                final newToken = await storage.read(key: 'access_token');
                e.requestOptions.headers['Authorization'] = 'Bearer $newToken';
                final cloneReq = await dio.fetch(e.requestOptions);
                return handler.resolve(cloneReq);
              } catch (retryError) {
                return handler.reject(retryError is DioException ? retryError : e);
              }
            }
          }

          // Override error message Dio dengan pesan backend yang sudah dibersihkan
          final customError = DioException(
            requestOptions: e.requestOptions,
            response: e.response,
            type: e.type,
            message: cleanMessage, // Pesan ini akan muncul di UI
          );

          return handler.next(customError);
        },
      ),
    );
  }

  // --- [CORE] ERROR PARSER SESUAI BACKEND VALIDATOR ---
  String _extractErrorMessage(DioException e) {
    if (e.response?.data != null) {
      final data = e.response?.data;

      // Kasus 1: Error dari Validator Array (validators/*.js)
      // Format: { "errors": ["Email salah", "Password pendek"] }
      if (data is Map<String, dynamic> && data['errors'] is List) {
        final List errors = data['errors'];
        return errors.join('\n'); // Gabungkan jadi satu string multi-line
      }

      // Kasus 2: Error Message Biasa (createError(400, "Pesan"))
      // Format: { "message": "Login gagal" }
      if (data is Map<String, dynamic> && data['message'] != null) {
        return data['message'];
      }

      // Kasus 3: Error String Langsung
      if (data is String) {
        // Cegah HTML error (misal dari Nginx/Express default error page) masuk ke UI
        return data.length > 200 ? "Terjadi kesalahan server (500)" : data;
      }
    }

    // Default Dio Error Messages
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return "Koneksi timeout. Cek internet Anda.";
      case DioExceptionType.receiveTimeout:
        return "Server tidak merespon (Receive Timeout).";
      case DioExceptionType.connectionError:
        return "Tidak ada koneksi internet.";
      default:
        return "Terjadi kesalahan: ${e.message}";
    }
  }

  Future<bool> _refreshToken() async {
    try {
      final refreshToken = await storage.read(key: 'refresh_token');
      // [UPDATE] Device ID juga wajib untuk refresh token di akunService.js
      final deviceID = await storage.read(key: 'device_id');

      if (refreshToken == null) {
        await baseLogout();
        return false;
      }

      final refreshDio = Dio(BaseOptions(baseUrl: AppConfig.baseApiUrl));

      // Endpoint refresh: akunRoute.js -> akunController.js -> akunService.js
      final response = await refreshDio.post(
        '/api/akun/auth/refreshtoken',
        data: {
          'token': refreshToken, // Sesuai akunService.js line 88
          // 'refreshToken': refreshToken // Alternatif jika controller baca body.refreshToken
        },
      );

      if (response.statusCode == 200) {
        // Backend return: { accessToken, refreshToken }
        final newAccessToken = response.data['accessToken'];
        final newRefreshToken = response.data['refreshToken'];

        if(newAccessToken != null) await storage.write(key: 'access_token', value: newAccessToken);
        if(newRefreshToken != null) await storage.write(key: 'refresh_token', value: newRefreshToken);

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
    await storage.deleteAll();
    Log.w('Auth', 'Session Cleared');
  }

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