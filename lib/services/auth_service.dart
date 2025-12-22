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

  // [PERBAIKAN BESAR: STRATEGI 2-LANGKAH]
  Future<Akun> login(String email, String password, String deviceId) async {
    Log.i('AuthService', 'Logging in: $email');

    final body = {
      'email': email,
      'password': password,
      'deviceID': deviceId
    };

    try {
      // LANGKAH 1: Ambil Token
      final response = await dio.post('$_pathAuth/login', data: body);
      final data = response.data;

      final accessToken = data['accessToken'];
      final refreshToken = data['refreshToken'];

      if (accessToken == null || refreshToken == null) {
        throw AuthException('Respons login tidak valid (token hilang).');
      }

      // Simpan Token agar request selanjutnya ter-autentikasi
      await storage.write(key: 'access_token', value: accessToken);
      await storage.write(key: 'refresh_token', value: refreshToken);

      Log.s('AuthService', 'Token didapat. Mengambil profil user...');

      // LANGKAH 2: Ambil Data User (Fetch Profile)
      // Kita panggil endpoint getProfile() karena respon login tidak membawa data user.
      try {
        final userProfile = await getProfile();
        Log.s('AuthService', 'Profil berhasil dimuat: ${userProfile.email}');
        return userProfile;
      } catch (e) {
        Log.e('AuthService', 'Gagal mengambil profil setelah login', error: e);
        // Jika gagal ambil profil, token tidak berguna. Hapus token.
        await logout();
        throw AuthException('Login berhasil, namun gagal memuat data profil. Silakan coba lagi.');
      }

    } on DioException catch (e) {
      String errorMsg = 'Login Gagal';

      if (e.response != null && e.response!.data != null) {
        final data = e.response!.data;
        if (data is Map<String, dynamic>) {
          errorMsg = data['message'] ?? errorMsg;
        } else if (data is String) {
          errorMsg = data.length > 100 ? 'Server Error' : data;
        }
      } else if (e.type == DioExceptionType.connectionTimeout) {
        errorMsg = "Koneksi Timeout";
      }

      Log.e('AuthService', 'Login Error: $errorMsg', error: e);
      throw AuthException(errorMsg);
    }
  }

  // --- REGISTER (Tetap sama) ---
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
      Log.i('AuthService', 'Register: $email');
      final response = await dio.post('$_pathAuth/register', data: body);
      return response.statusCode == 201 || response.statusCode == 200;
    } on DioException catch (e) {
      String errorMessage = 'Registrasi Gagal';
      if (e.response != null && e.response!.data is Map) {
        errorMessage = e.response!.data['message'] ?? errorMessage;
      }
      throw AuthException(errorMessage);
    } catch (e) {
      throw AuthException('Terjadi kesalahan sistem: $e');
    }
  }

  // Logout
  Future<void> logout() async {
    await super.baseLogout();
  }

  // --- PROFILE (Penting untuk Langkah 2) ---

  Future<Akun> getProfile() async {
    try {
      // Pastikan route ini benar sesuai backend (/api/akun/auth/akun)
      final response = await dio.get('$_pathAuth/akun');

      // Menggunakan unwrapData (asumsi data user dibungkus dalam field 'data')
      // Jika backend mengirim raw json tanpa wrapper 'data' untuk endpoint ini,
      // ubah menjadi: return Akun.fromJson(response.data);
      return Akun.fromJson(unwrapData(response.data));
    } catch (e) {
      Log.e('AuthService', 'Error getProfile', error: e);
      throw ServerException('Gagal memuat profil');
    }
  }

  // ... (Sisa fungsi updateProfile, admin, devices tetap sama seperti sebelumnya) ...

  Future<Akun> updateProfile(Akun akun) async {
    try {
      final response = await dio.put('$_pathAuth/akun', data: akun.toJson());
      final responseData = response.data;
      if (responseData is Map<String, dynamic> && responseData.containsKey('data')) {
        return Akun.fromJson(responseData['data']);
      }
      return Akun.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal update profil');
    }
  }

  Future<List<Akun>> getAllProfiles() async {
    try {
      final response = await dio.get('$_pathAkunAdmin/all');
      final List rawList = unwrapData(response.data);
      return rawList.map((item) => Akun.fromJson(item)).toList();
    } catch (e) {
      throw ServerException('Gagal memuat semua profil');
    }
  }

  Future<Akun?> getProfileById(String userId) async {
    try {
      final allProfiles = await getAllProfiles();
      return allProfiles.firstWhere((u) => u.id == userId);
    } catch (e) {
      return null;
    }
  }

  Future<Akun> updateUserProfile(Akun akun) async {
    return await updateProfile(akun);
  }

  Future<void> addDevice(String deviceId, String deviceModel) async {
    try {
      await dio.post('$_pathDevice/add', data: {'deviceID': deviceId, 'type': 'secondary'});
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