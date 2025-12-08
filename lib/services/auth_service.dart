import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart';

class AuthService extends BaseApiService {
  static const String _pathAuth = "/api/akun/auth";
  static const String _pathAkunAdmin = "/api/akun/admin";
  static const String _pathDevice = "/api/akun/device";
  static const String _pathPengguna = "/api/pengguna";

  Future<Akun> login(String email, String password, String deviceId) async {
    Log.i('AuthService', 'Logging in: $email');

    final body = {
      'email': email,
      'password': password,
      'deviceID': deviceId
    };

    try {
      final response = await dio.post('$_pathAuth/login', data: body);
      final data = response.data;

      final accessToken = data['accessToken'];
      final refreshToken = data['refreshToken'];

      if (accessToken == null || refreshToken == null) {
        throw AuthException('Respons login tidak valid (token hilang).');
      }

      await storage.write(key: 'access_token', value: accessToken);
      await storage.write(key: 'refresh_token', value: refreshToken);

      Log.s('AuthService', 'Login Berhasil.');

      final userData = data['data'];
      if (userData == null) throw AuthException('Data profil user tidak ditemukan.');

      return Akun.fromJson(userData);

    } on DioException catch (e) {
      // [PERBAIKAN PARSING ERROR YANG LEBIH AMAN]
      String errorMsg = 'Login Gagal';

      if (e.response != null && e.response!.data != null) {
        final data = e.response!.data;

        // Cek jika data adalah Map (JSON normal)
        if (data is Map<String, dynamic>) {
          errorMsg = data['message'] ?? errorMsg;
        }
        // Cek jika data adalah String (HTML error / Plain text)
        else if (data is String) {
          errorMsg = data.length > 100 ? 'Server Error (HTML Response)' : data;
        }
        // Cek jika data adalah List (Jarang, tapi mungkin)
        else if (data is List) {
          errorMsg = data.isNotEmpty ? data.toString() : errorMsg;
        }
      } else if (e.type == DioExceptionType.connectionTimeout) {
        errorMsg = "Koneksi Timeout. Cek internet Anda.";
      } else if (e.type == DioExceptionType.badResponse) {
        errorMsg = "Server Error: ${e.response?.statusCode}";
      }

      Log.e('AuthService', 'Login Error Caught: $errorMsg', error: e);
      throw AuthException(errorMsg);
    }
  }

  // [REVISI] Register dengan Logging Lengkap
  Future<bool> register(String username, String email, String password, int maxPrimary, int maxTotal) async {
    final body = {
      'username': username,
      'email': email,
      'password': password,
      'role': 'client',
      'maxPrimaryDevice': maxPrimary,
      'maxDevice': maxTotal,
      'device': [],
      'deviceHistory': [],
    };

    try {
      // 1. Log Request
      Log.i('AuthService', 'Mencoba Register: $email');

      final response = await dio.post('$_pathAuth/register', data: body);

      // 2. Log Success
      Log.s('AuthService', 'Register Berhasil: ${response.statusCode}');
      return response.statusCode == 201 || response.statusCode == 200;

    } on DioException catch (e) {
      // 3. Ambil Pesan Error Spesifik dari Backend
      String errorMessage = 'Registrasi Gagal';

      if (e.response != null) {
        // Cek body response dari server
        final data = e.response!.data;
        if (data is Map<String, dynamic>) {
          errorMessage = data['message'] ?? errorMessage; // Ambil field "message"
        } else {
          errorMessage = data.toString();
        }
      }

      // 4. PRINT KE LOGCAT (PENTING!)
      // Ini akan muncul di console dengan tag [AuthService]
      Log.e('AuthService', 'Gagal Register ($email). Alasan: $errorMessage', error: e);

      // 5. Lempar pesan error bersih ke UI
      throw AuthException(errorMessage);
    } catch (e) {
      Log.e('AuthService', 'System Error saat Register', error: e);
      throw AuthException('Terjadi kesalahan sistem: $e');
    }
  }

  // Logout
  Future<void> logout() async {
    await super.baseLogout();
  }

  // --- PROFILE (Diri Sendiri) ---

  Future<Akun> getProfile() async {
    try {
      final response = await dio.get('$_pathAuth/akun');
      return Akun.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal memuat profil');
    }
  }

  Future<Akun> updateProfile(Akun akun) async {
    try {
      final response = await dio.put('$_pathAuth/akun', data: akun.toJson());
      // Backend mengembalikan object dalam field 'data'
      final responseData = response.data;
      if (responseData is Map<String, dynamic> && responseData.containsKey('data')) {
        return Akun.fromJson(responseData['data']);
      }
      return Akun.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal update profil');
    }
  }

  // --- ADMIN FUNCTIONS (User Lain) ---

  Future<List<Akun>> getAllProfiles() async {
    try {
      final response = await dio.get('$_pathAkunAdmin/all');
      final List rawList = unwrapData(response.data);
      return rawList.map((item) => Akun.fromJson(item)).toList();
    } catch (e) {
      throw ServerException('Gagal memuat semua profil');
    }
  }

  // [PERBAIKAN] Method ini ditambahkan kembali
  // Karena backend tidak punya endpoint GET /admin/:id, kita ambil semua lalu filter.
  Future<Akun?> getProfileById(String userId) async {
    try {
      final allProfiles = await getAllProfiles();
      return allProfiles.firstWhere((u) => u.id == userId);
    } catch (e) {
      Log.e('AuthService', 'getProfileById not found', error: e);
      return null;
    }
  }

  // [PERBAIKAN] Method ini ditambahkan kembali
  // PERINGATAN: Backend saat ini (akunController.js) hanya punya endpoint update DIRISENDIRI (req.user.id).
  // Jadi jika Admin memanggil ini, yang terupdate adalah Admin itu sendiri, bukan user target.
  // Method ini hanya disediakan agar kode tidak error, tapi logic backend perlu diupdate nanti.
  Future<Akun> updateUserProfile(Akun akun) async {
    return await updateProfile(akun);
  }

  // --- DEVICES ---

  Future<void> addDevice(String deviceId, String deviceModel) async {
    final body = {
      'deviceID': deviceId,
      'type': 'secondary'
    };
    try {
      await dio.post('$_pathDevice/add', data: body);
    } catch (e) {
      throw ServerException('Gagal menambah device');
    }
  }

  Future<void> promoteDevice(String deviceId) async {
    try {
      await dio.put('$_pathDevice/promote', data: {'deviceID': deviceId});
    } catch (e) {
      throw ServerException('Gagal promote device');
    }
  }

  Future<void> demoteDevice(String deviceId) async {
    try {
      await dio.put('$_pathDevice/demote', data: {'deviceID': deviceId});
    } catch (e) {
      throw ServerException('Gagal demote device');
    }
  }

  Future<void> removeDevice(String deviceId) async {
    try {
      await dio.delete('$_pathDevice/remove', data: {'deviceID': deviceId});
    } catch (e) {
      throw ServerException('Gagal remove device');
    }
  }

  // --- STAFF PIN ---
  Future<Map<String, dynamic>> loginPin(String pin, String tenantID) async {
    final body = {'pin': pin, 'tenantID': tenantID};

    try {
      final response = await dio.post('$_pathPengguna/pin-login', data: body);
      final data = response.data;

      if (data['accessToken'] != null) {
        await storage.write(key: 'pengguna_access_token', value: data['accessToken']);
      }
      return data;
    } on DioException catch (e) {
      throw AuthException(e.response?.data['message'] ?? 'Login PIN Gagal');
    }
  }
}