// [FILE: lib/services/base_api_service.dart]

import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:produk_coba_coba/config/app_config.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/core/utils/global_navigator.dart'; // [NEW] Untuk popup expired session 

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

    // 🔓 DEBUG ONLY: Bypass SSL certificate verification
    // Fix untuk emulator dengan jam tidak sinkron (certificate is not yet valid)
    if (kDebugMode) {
      (dio.httpClientAdapter as dynamic).onHttpClientCreate = (HttpClient client) {
        client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
        return client;
      };
      Log.w('Dio', '⚠️ SSL verification disabled (DEBUG MODE)');
    }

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
    // 🔍 DEBUG: Log SEMUA detail error untuk diagnosis
    if (kDebugMode) {
      Log.e('Dio', '─── FULL ERROR DETAIL ───');
      Log.e('Dio', 'Type       : ${e.type}');
      Log.e('Dio', 'Message    : ${e.message}');
      Log.e('Dio', 'Error obj  : ${e.error}');
      Log.e('Dio', 'Error type : ${e.error?.runtimeType}');
      Log.e('Dio', 'Status code: ${e.response?.statusCode}');
      Log.e('Dio', 'URL        : ${e.requestOptions.uri}');
      Log.e('Dio', '─────────────────────────');
    }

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

    // Default Dio Error Messages — dengan detail yang lebih informatif
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return "Koneksi timeout. Cek internet Anda.";
      case DioExceptionType.sendTimeout:
        return "Send timeout. Server tidak merespon.";
      case DioExceptionType.receiveTimeout:
        return "Server tidak merespon (Receive Timeout).";
      case DioExceptionType.connectionError:
        return "Tidak ada koneksi ke server. (${e.error?.runtimeType}: ${e.error})";
      case DioExceptionType.badCertificate:
        return "Sertifikat SSL tidak valid. (${e.error})";
      case DioExceptionType.unknown:
        // 🔍 Ini menangkap HandshakeException, SocketException, dll.
        final rootError = e.error;
        if (rootError != null) {
          return "Koneksi gagal: ${rootError.runtimeType} - $rootError";
        }
        return "Koneksi gagal (Unknown Error). Cek URL server dan jaringan.";
      default:
        return "Terjadi kesalahan: ${e.message ?? e.error ?? 'Unknown'}";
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
    Log.w('Auth', 'Session Cleared & Kicking User Out...');
    // Menampilkan Notifikasi Sesi Kadaluwarsa yang Elegan sebelum hapus data
    GlobalNavigator.showSessionExpiredDialog();
    await storage.deleteAll();
  }

  // Helper untuk menentukan URL refresh token berdasarkan tipe user yang sedang login
  Future<bool> _performRefreshToken() async {
    try {
      final refreshToken = await storage.read(key: 'refresh_token');
      // Kita perlu tahu siapa yang login? OWNER atau EMPLOYE (Pengguna)
      // Pastikan saat Login, Anda menyimpan 'auth_type' ke storage.
      final authType = await storage.read(key: 'auth_type');

      if (refreshToken == null) return false;

      // PERBAIKAN: Tentukan URL berdasarkan tipe user
      // Backend memisahkan endpoint refresh untuk Akun dan Pengguna
      String refreshUrl;
      if (authType == 'EMPLOYEE') {
        refreshUrl = '/api/pengguna/auth/refreshtoken';
      } else {
        // Default ke Owner/Akun jika tidak ada tipe spesifik
        refreshUrl = '/api/akun/auth/refreshtoken';
      }

      // Gunakan instance Dio baru (refreshDio) agar tidak loop interceptor
      final refreshDio = Dio(BaseOptions(
        baseUrl: AppConfig.baseApiUrl,
        contentType: Headers.jsonContentType,
      ));

      final response = await refreshDio.post(
        refreshUrl,
        data: {'refreshToken': refreshToken}, // Backend support body.refreshToken
      );

      if (response.statusCode == 200) {
        // Struktur response backend biasanya mengembalikan tokens baru
        final newAccessToken = response.data['accessToken'];
        final newRefreshToken = response.data['refreshToken'];

        if (newAccessToken != null) {
          await storage.write(key: 'access_token', value: newAccessToken);
        }
        // Backend Anda kadang mengembalikan refresh token baru (rotasi), kadang tidak.
        // Cek backend: setRefreshTokenCookie(res, tokens.refreshToken); -> Berarti ada token baru.
        if (newRefreshToken != null) {
          await storage.write(key: 'refresh_token', value: newRefreshToken);
        }

        Log.s('Auth', 'Token Berhasil Di-refresh via $refreshUrl');
        return true;
      }

      return false;
    } catch (e) {
      Log.e('Auth', 'Gagal Refresh Token: ${e.toString()}');
      await baseLogout(); // Logout paksa jika refresh gagal total
      return false;
    }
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