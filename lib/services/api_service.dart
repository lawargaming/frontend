
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Model Inti
import '../models/akun.dart';
import '../models/tenant.dart';
import '../models/pengguna.dart';
import '../models/posisi.dart';
// Model Inventori
import '../models/kategori.dart';
import '../models/produk.dart';
import '../models/bahan_baku.dart';
import '../models/resep_item.dart'; // <-- Impor baru
// Model Akuntansi BARU
import '../models/akun_kas.dart';
import '../models/penjualan.dart';
import '../models/pembelian.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // --- URLS DENGAN HOST BARU (l3lcdvk2-4000) ---
  final String _baseAkunUrl = "https://l3lcdvk2-4000.asse.devtunnels.ms/api/akun";
  final String _baseTenantUrl =
      "https://l3lcdvk2-4000.asse.devtunnels.ms/api/tenant";
  final String _basePenggunaUrl =
      "https://l3lcdvk2-4000.asse.devtunnels.ms/api/pengguna";
  final String _basePosisiUrl =
      "https://l3lcdvk2-4000.asse.devtunnels.ms/api/posisi";
  final String _baseKategoriUrl =
      "https://l3lcdvk2-4000.asse.devtunnels.ms/api/kategori";
  final String _baseProdukUrl =
      "https://l3lcdvk2-4000.asse.devtunnels.ms/api/produk";
  final String _baseBahanBakuUrl =
      "https://l3lcdvk2-4000.asse.devtunnels.ms/api/bahanbaku";

  // --- URLS FITUR AKUNTANSI BARU ---
  final String _baseAkunKasUrl =
      "https://l3lcdvk2-4000.asse.devtunnels.ms/api/akunkas";
  final String _basePenjualanUrl =
      "https://l3lcdvk2-4000.asse.devtunnels.ms/api/penjualan";
  final String _basePembelianUrl =
      "https://l3lcdvk2-4000.asse.devtunnels.ms/api/pembelian";
  // --- PENYIMPANAN TOKEN YANG AMAN ---
  final _storage = const FlutterSecureStorage();
  bool _isRefreshing = false; // Mencegah refresh ganda

  // --- HELPER CERDAS UNTUK MEMBUKA WRAPPER "data" ---
  dynamic _unwrapData(String responseBody) {
    try {
      if (kDebugMode) {
        print('[Debug] _unwrapData received: $responseBody');
      }
      final jsonResponse = jsonDecode(responseBody);
      if (jsonResponse is Map<String, dynamic> &&
          jsonResponse.containsKey('data')) {
        if (kDebugMode) {
          print('[Debug] _unwrapData: Ditemukan "data" wrapper, mengembalikan isi.');
        }
        return jsonResponse['data'];
      }
      if (kDebugMode) {
        print('[Debug] _unwrapData: Tidak ditemukan "data" wrapper, mengembalikan respons penuh.');
      }
      return jsonResponse;
    } catch (e) {
      print('Error _unwrapData: $e');
      print('Response Body: $responseBody');
      return null;
    }
  }

  // --- HELPER UNTUK MENDAPATKAN HEADER OTENTIKASI (KARTU KUNCI) ---
  Future<Map<String, String>> _getAuthHeaders() async {
    final token = await _storage.read(key: 'access_token');
    if (token == null) {
      if (kDebugMode) {
        print('[Debug] _getAuthHeaders: Tidak ada token.');
      }
      return {'Content-Type': 'application/json; charset=UTF-8'};
    }
    if (kDebugMode) {
      // Print sebagian kecil token untuk verifikasi
      final displayToken = token.length > 10 ? '...${token.substring(token.length - 10)}' : token;
      print('[Debug] _getAuthHeaders: Menggunakan token $displayToken');
    }
    return {
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $token'
    };
  }

  // --- HELPER UNTUK REFRESH TOKEN (MINTA KUNCI KAMAR BARU) ---
  Future<bool> _refreshToken() async {
    // Mencegah beberapa panggilan refresh secara bersamaan
    if (_isRefreshing) {
      if (kDebugMode) {
        print('[Debug] _refreshToken: Sudah dalam proses refresh, menunggu...');
      }
      // Tambahkan delay kecil untuk menunggu proses refresh yang ada selesai
      await Future.delayed(const Duration(seconds: 2));
      return await _storage.read(key: 'access_token') != null;
    }
    _isRefreshing = true;

    print('--- [ApiService] Access Token kedaluwarsa. Mencoba refresh... ---');
    final refreshToken = await _storage.read(key: 'refresh_token');
    if (refreshToken == null) {
      print('--- [ApiService] Gagal refresh: Tidak ada Refresh Token. ---');
      _isRefreshing = false;
      // TODO: Navigasi ke /login
      return false;
    }

    try {
      final url = Uri.parse('$_baseAkunUrl/auth/refresh-token');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({'token': refreshToken}),
      );

      if (response.statusCode == 200) {
        final newAccessToken = jsonDecode(response.body)['accessToken'];
        await _storage.write(key: 'access_token', value: newAccessToken);
        print('--- [ApiService] Refresh token berhasil. ---');
        _isRefreshing = false;
        return true;
      } else {
        print(
            '--- [ApiService] Gagal refresh. Status: ${response.statusCode} ---');
        // Gagal refresh, token dicabut. Hapus token & paksa login.
        await logout();
        _isRefreshing = false;
        return false;
      }
    } catch (e) {
      print('--- [ApiService] Refresh token error: $e ---');
      _isRefreshing = false;
      return false;
    }
  }

  // --- HTTP WRAPPERS (LOGIKA INTI) ---
  // Ini adalah pengganti http.get()
  Future<http.Response> get(String url) async {
    if (kDebugMode) {
      print('[Debug] Wrapper GET: $url');
    }
    var headers = await _getAuthHeaders();
    var response = await http.get(Uri.parse(url), headers: headers);

    if (response.statusCode == 401) {
      if (kDebugMode) {
        print('[Debug] Wrapper GET: Status 401 diterima. Mencoba refresh token.');
      }
      bool refreshed = await _refreshToken();
      if (refreshed) {
        print('--- [ApiService] Mengulangi panggilan GET ke $url ---');
        headers = await _getAuthHeaders();
        response = await http.get(Uri.parse(url), headers: headers);
      }
    }
    if (kDebugMode) {
      print('[Debug] Wrapper GET: Final Status Code: ${response.statusCode}');
    }
    return response;
  }

  // Ini adalah pengganti http.post()
  Future<http.Response> post(String url, {required String body}) async {
    if (kDebugMode) {
      print('[Debug] Wrapper POST: $url');
    }
    var headers = await _getAuthHeaders();
    var response = await http.post(Uri.parse(url), headers: headers, body: body);

    if (response.statusCode == 401) {
      if (kDebugMode) {
        print('[Debug] Wrapper POST: Status 401 diterima. Mencoba refresh token.');
      }
      bool refreshed = await _refreshToken();
      if (refreshed) {
        print('--- [ApiService] Mengulangi panggilan POST ke $url ---');
        headers = await _getAuthHeaders();
        response =
        await http.post(Uri.parse(url), headers: headers, body: body);
      }
    }
    if (kDebugMode) {
      print('[Debug] Wrapper POST: Final Status Code: ${response.statusCode}');
    }
    return response;
  }

  // Ini adalah pengganti http.put()
  Future<http.Response> put(String url, {required String body}) async {
    if (kDebugMode) {
      print('[Debug] Wrapper PUT: $url');
    }
    var headers = await _getAuthHeaders();
    var response = await http.put(Uri.parse(url), headers: headers, body: body);

    if (response.statusCode == 401) {
      if (kDebugMode) {
        print('[Debug] Wrapper PUT: Status 401 diterima. Mencoba refresh token.');
      }
      bool refreshed = await _refreshToken();
      if (refreshed) {
        print('--- [ApiService] Mengulangi panggilan PUT ke $url ---');
        headers = await _getAuthHeaders();
        response = await http.put(Uri.parse(url), headers: headers, body: body);
      }
    }
    if (kDebugMode) {
      print('[Debug] Wrapper PUT: Final Status Code: ${response.statusCode}');
    }
    return response;
  }

  // Ini adalah pengganti http.delete()
  Future<http.Response> delete(String url) async {
    if (kDebugMode) {
      print('[Debug] Wrapper DELETE: $url');
    }
    var headers = await _getAuthHeaders();
    var response = await http.delete(Uri.parse(url), headers: headers);

    if (response.statusCode == 401) {
      if (kDebugMode) {
        print('[Debug] Wrapper DELETE: Status 401 diterima. Mencoba refresh token.');
      }
      bool refreshed = await _refreshToken();
      if (refreshed) {
        print('--- [ApiService] Mengulangi panggilan DELETE ke $url ---');
        headers = await _getAuthHeaders();
        response = await http.delete(Uri.parse(url), headers: headers);
      }
    }
    if (kDebugMode) {
      print('[Debug] Wrapper DELETE: Final Status Code: ${response.statusCode}');
    }
    return response;
  }

  // --- Auth & Profile (Akun) ---

  Future<Akun> login(String email, String password) async {
    final url = Uri.parse('$_baseAkunUrl/auth/login');
    if (kDebugMode) {
      print('[Debug] login: Mencoba login untuk $email ke $url');
    }
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      // --- PENAMBAHAN DEBUG & VALIDASI ---
      final responseBody = response.body;
      if (kDebugMode) {
        print('[Debug] login: Response Body: $responseBody');
      }
      final data = jsonDecode(responseBody);

      // 1. Validasi Token
      final accessToken = data['accessToken'];
      final refreshToken = data['refreshToken'];
      if (accessToken == null || refreshToken == null) {
        if (kDebugMode) {
          print('[Debug] login: Gagal. Status 200 tapi response tidak mengandung token.');
        }
        throw Exception('Respons login tidak valid (token tidak ada).');
      }

      await _storage.write(key: 'access_token', value: accessToken);
      await _storage.write(key: 'refresh_token', value: refreshToken);
      if (kDebugMode) {
        print('[Debug] login: Token berhasil disimpan.');
      }

      // 2. VALIDASI DATA (INI PERBAIKAN UTAMA)
      final userData = data['data'];
      if (userData == null || userData is! Map<String, dynamic>) {
        if (kDebugMode) {
          print('[Debug] login: GAGAL. Status 200 tapi field "data" (user) adalah null atau bukan Map.');
        }
        // Ini adalah error kritis. Login berhasil tapi tidak ada data profil.
        // Kita harus melempar error agar alur UI tidak lanjut.
        throw Exception('Login berhasil tapi data profil tidak ditemukan dari server.');
      }

      if (kDebugMode) {
        print('[Debug] login: Sukses. Parsing data user: $userData');
      }
      // Hanya jika userData tidak null, kita parsing
      return Akun.fromJson(userData);
      // --- AKHIR PENAMBAHAN ---

    } else {
      if (kDebugMode) {
        print('[Debug] login: Login Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      // Coba parsing pesan error dari backend
      try {
        final errorData = jsonDecode(response.body);
        if (errorData['message'] != null) {
          throw Exception(errorData['message']);
        }
      } catch (e) {
        // Biarkan error di bawah yang berjalan
      }
      throw Exception('Login Gagal. Status: ${response.statusCode}');
    }
  }

  Future<bool> register(String username, String email, String password,
      int maxPrimary, int maxTotal) async {
    final url = Uri.parse('$_baseAkunUrl/auth/register');
    if (kDebugMode) {
      print('[Debug] register: Mencoba register $email ke $url');
    }
    final newProfile = {
      'username': username,
      'email': email,
      'password': password,
      'role': 'client',
      'maxPrimaryDevice': maxPrimary,
      'maxDevice': maxTotal,
      'device': [],
      'deviceHistory': [],
    };
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode(newProfile),
    );
    if (kDebugMode) {
      print('[Debug] register: Selesai. Status: ${response.statusCode}');
    }
    return response.statusCode == 201 || response.statusCode == 200;
  }

  Future<void> logout() async {
    final url = Uri.parse('$_baseAkunUrl/auth/logout');
    final refreshToken = await _storage.read(key: 'refresh_token');
    if (kDebugMode) {
      print('[Debug] logout: Mencoba logout ke $url');
    }
    try {
      await http.post(
        url,
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({'token': refreshToken}),
      );
    } catch (e) {
      print('Logout API call failed: $e');
    }
    // Hapus token dari HP, tidak peduli API berhasil atau tidak
    if (kDebugMode) {
      print('[Debug] logout: Menghapus token lokal.');
    }
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
  }

  Future<Akun> getProfile() async {
    final url = '$_baseAkunUrl/auth/profile';
    if (kDebugMode) {
      print('[Debug] getProfile: (Logged-in User) Memanggil $url');
    }
    final response = await get(url); // Gunakan wrapper
    if (response.statusCode == 200) {
      return Akun.fromJson(_unwrapData(response.body));
    } else {
      if (kDebugMode) {
        print('[Debug] getProfile: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal memuat profil');
    }
  }

  Future<Akun> updateProfile(Akun akun) async {
    final url = '$_baseAkunUrl/auth/profile';
    if (kDebugMode) {
      print('[Debug] updateProfile: (Logged-in User) Memanggil $url');
    }
    final body = jsonEncode(akun.toJson());
    final response = await put(url, body: body); // Gunakan wrapper
    if (response.statusCode == 200) {
      return Akun.fromJson(_unwrapData(response.body));
    } else {
      if (kDebugMode) {
        print('[Debug] updateProfile: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal memperbarui profil');
    }
  }

  // --- FUNGSI MANAJEMEN AKUN (ADMIN) YANG BARU ---
  // (Menggantikan 'Profile' yang error)
  // TODO: Pastikan endpoint URL ini (/admin/users, /admin/user/...)
  // sesuai dengan backend Anda.

  Future<List<Akun>> getAllProfiles() async {
    // Asumsi endpoint admin untuk mendapat semua user
    final url = '$_baseAkunUrl/admin/users';
    if (kDebugMode) {
      print('[Debug] getAllProfiles: (Admin) Memanggil $url');
    }
    final response = await get(url);
    if (response.statusCode == 200) {
      List jsonResponse = _unwrapData(response.body);
      return jsonResponse.map((item) => Akun.fromJson(item)).toList();
    } else {
      if (kDebugMode) {
        print('[Debug] getAllProfiles: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal memuat semua profil');
    }
  }

  Future<Akun> getProfileById(String userId) async {
    // Asumsi endpoint admin untuk mendapat satu user by ID
    final url = '$_baseAkunUrl/admin/user/$userId';
    if (kDebugMode) {
      print('[Debug] getProfileById: (Admin) Memanggil $url');
    }
    final response = await get(url);
    if (response.statusCode == 200) {
      return Akun.fromJson(_unwrapData(response.body));
    } else {
      if (kDebugMode) {
        print('[Debug] getProfileById: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal memuat profil by ID');
    }
  }

  Future<Akun> updateUserProfile(Akun akun) async {
    // Asumsi endpoint admin untuk update user

    // PERBAIKAN: Menggunakan akun.id, bukan akun.uniqueID
    final url = '$_baseAkunUrl/admin/user/${akun.id}';

    if (kDebugMode) {
      print('[Debug] updateUserProfile: (Admin) Memanggil $url');
    }
    final body = jsonEncode(akun.toJson());
    final response = await put(url, body: body);
    if (response.statusCode == 200) {
      return Akun.fromJson(_unwrapData(response.body));
    } else {
      if (kDebugMode) {
        print('[Debug] updateUserProfile: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal memperbarui profil user');
    }
  }

  Future<bool> deleteUser(String userId) async {
    // Asumsi endpoint admin untuk hapus user
    final url = '$_baseAkunUrl/admin/user/$userId';
    if (kDebugMode) {
      print('[Debug] deleteUser: (Admin) Memanggil $url');
    }
    final response = await delete(url);
    // Asumsi 200 atau 204 (No Content) adalah sukses
    if (response.statusCode == 200 || response.statusCode == 204) {
      return true;
    } else {
      if (kDebugMode) {
        print('[Debug] deleteUser: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      return false;
    }
  }
  // --- AKHIR FUNGSI MANAJEMEN AKUN BARU ---


  Future<void> addDevice(String deviceId, String deviceModel) async {
    final url = '$_baseAkunUrl/devices/add';
    final body = jsonEncode({'deviceId': deviceId, 'deviceModel': deviceModel});
    final response = await post(url, body: body);
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Gagal menambah device');
    }
  }

  Future<void> promoteDevice(String deviceId) async {
    final url = '$_baseAkunUrl/device/promote';
    final body = jsonEncode({'deviceId': deviceId});
    final response = await put(url, body: body);
    if (response.statusCode != 200) {
      throw Exception('Gagal promote device');
    }
  }

  Future<void> demoteDevice(String deviceId) async {
    final url = '$_baseAkunUrl/device/demote';
    final body = jsonEncode({'deviceId': deviceId});
    final response = await put(url, body: body);
    if (response.statusCode != 200) {
      throw Exception('Gagal demote device');
    }
  }

  Future<void> removeDevice(String deviceId) async {
    final url = '$_baseAkunUrl/device/remove';
    // HATI-HATI: Rute backend Anda 'delete' tapi mungkin butuh body?
    // Jika 'delete' tidak bisa pakai body, backend harus ubah ke POST
    // Untuk saat ini, kita coba pakai 'delete' wrapper
    // Jika backend mengharapkan body, ini harus diubah ke:
    // final body = jsonEncode({'deviceId': deviceId});
    // final response = await post(url, body: body); // atau PUT

    // Asumsi ID di URL, bukan body
    final response = await delete('$_baseAkunUrl/device/remove/$deviceId');
    if (response.statusCode != 200) {
      throw Exception('Gagal remove device');
    }
  }

  // --- TENANT ---
  // PERBAIKAN: Menggunakan wrapper 'get'
  Future<Tenant?> getTenantById(String tenantId) async {
    final url = '$_baseTenantUrl/$tenantId';
    if (kDebugMode) {
      print('[Debug] getTenantById: Memanggil $url');
    }
    try {
      final response = await get(url); // <-- Gunakan wrapper
      if (response.statusCode == 200) {
        return Tenant.fromJson(_unwrapData(response.body)); // <-- Gunakan Helper
      }
      return null;
    } catch (e) {
      print('getTenantById error: $e');
      return null;
    }
  }

  Future<Tenant?> createTenant(String namaToko, String? alamat) async {
    final url = _baseTenantUrl;
    if (kDebugMode) {
      print('[Debug] createTenant: Memanggil $url');
    }
    try {
      final body =
      jsonEncode({'namaToko': namaToko, 'alamat': alamat, 'status': 'aktif'});
      final response = await post(url, body: body); // Gunakan wrapper

      if (response.statusCode == 201 || response.statusCode == 200) {
        // PERBAIKAN: Backend Anda TIDAK mengirim 'data' wrapper untuk ini.
        // Langsung parse responsnya, jangan panggil _unwrapData.
        return Tenant.fromJson(jsonDecode(response.body));
      }
      if (kDebugMode) {
        print('[Debug] createTenant: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      return null;
    } catch (e) {
      print('createTenant error: $e');
      return null;
    }
  }

  // PERBAIKAN: Menggunakan wrapper 'put'
  Future<bool> updateTenant(Tenant tenant) async {
    final url = '$_baseTenantUrl/${tenant.id}';
    if (kDebugMode) {
      print('[Debug] updateTenant: Memanggil $url');
    }
    try {
      final response = await put( // <-- Gunakan wrapper
        url,
        body: jsonEncode(tenant.toJson()),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('updateTenant error: $e');
      return false;
    }
  }

  // PENGGUNA (STAFF)
  // PERBAIKAN: Menggunakan wrapper 'get'
  Future<List<Pengguna>> getPenggunaForTenant(String tenantId) async {
    final url = _basePenggunaUrl; // Panggil /api/pengguna
    if (kDebugMode) {
      print('--- DEBUG getPenggunaForTenant ---');
      print('Mencoba URL: $url');
    }
    try {
      final response = await get(url); // <-- Gunakan wrapper

      if (kDebugMode) {
        print('Status Code: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        // Gunakan _unwrapData untuk keamanan
        final List<dynamic> allPenggunaJson = _unwrapData(response.body);

        final List<Pengguna> allValidPengguna = []; // Buat daftar kosong
        for (final item in allPenggunaJson) {
          try {
            final pengguna = Pengguna.fromJson(item as Map<String, dynamic>);
            allValidPengguna.add(pengguna);
          } catch (e) {
            print(
                'PERINGATAN: Melewatkan Pengguna karena data tidak valid. Error: $e');
          }
        }

        // Sekarang kita filter dari daftar yang sudah PASTI valid
        final List<Pengguna> filteredList = allValidPengguna
            .where((pengguna) => pengguna.tenantID == tenantId)
            .toList();

        if (kDebugMode) {
          print('Total pengguna dari API: ${allPenggunaJson.length}');
          print(
              'Total pengguna valid (berhasil parse): ${allValidPengguna.length}');
          print(
              'Pengguna setelah filter tenant ($tenantId): ${filteredList.length}');
        }

        return filteredList;
      }
      return [];
    } catch (e) {
      print('getPenggunaForTenant error: $e');
      return [];
    }
  }

  // PERBAIKAN: Menggunakan wrapper 'post'
  Future<Pengguna?> createPengguna(Pengguna pengguna) async {
    final url = _basePenggunaUrl;
    if (kDebugMode) {
      print('--- DEBUG createPengguna ---');
    }
    try {
      final response = await post( // <-- Gunakan wrapper
        url,
        body: jsonEncode(pengguna.toJson()),
      );

      if (kDebugMode) {
        print('Status Code: ${response.statusCode}');
        print('Response Body: ${response.body}');
      }

      if (response.statusCode == 201 || response.statusCode == 200) {
        return Pengguna.fromJson(_unwrapData(response.body));
      }
      return null;
    } catch (e) {
      print('createPengguna error: $e');
      return null;
    }
  }

  // PERBAIKAN: Menggunakan wrapper 'get' (walaupun ini query param)
  Future<bool> verifyPenggunaPin(String penggunaId, String pin) async {
    // URL-nya akan menjadi: .../api/pengguna?id=...&pin=...
    // Ini aneh, seharusnya /auth-pin. Tapi kita ikuti logika lama Anda.
    // Jika 404, URL ini harus diubah.
    final url = Uri.parse(_basePenggunaUrl).replace(
      queryParameters: {
        'id': penggunaId,
        'pin': pin,
      },
    ).toString(); // Ubah ke string untuk wrapper

    if (kDebugMode) {
      print('--- DEBUG verifyPenggunaPin (Metode GET) ---');
      print('Mencoba memverifikasi PIN...');
      print('URL: $url'); // Ini akan mencetak URL baru dengan parameter
    }

    try {
      final response = await get(url); // <-- Gunakan wrapper

      if (kDebugMode) {
        print('Status Code: ${response.statusCode}');
        print('Response Body: ${response.body}');
      }

      if (response.statusCode == 200) {
        final bool success = jsonDecode(response.body)['success'] == true;
        print('Hasil Verifikasi (dari JSON): $success');
        return success;
      }

      print('Verifikasi gagal (Status Code bukan 200).');
      return false;
    } catch (e) {
      print('verifyPenggunaPin error: $e');
      return false;
    }
  }

  // POSISI
  // PERBAIKAN: Menggunakan wrapper 'post'
  Future<Posisi?> createPosisi(Posisi posisi) async {
    final url = _basePosisiUrl;
    if (kDebugMode) {
      print('[Debug] createPosisi: Memanggil $url');
    }
    try {
      final response = await post( // <-- Gunakan wrapper
        url,
        body: jsonEncode(posisi.toJson()),
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        return Posisi.fromJson(_unwrapData(response.body)); // <-- Gunakan Helper
      }
      return null;
    } catch (e) {
      print('createPosisi error: $e');
      return null;
    }
  }

  // --- Kategori ---
  // PERBAIKAN: Menerima tenantID dan menambahkannya sebagai query parameter
  Future<List<Kategori>> getKategori(String tenantID) async {
    final url = '$_baseKategoriUrl?tenantID=$tenantID';
    if (kDebugMode) {
      print('[Debug] getKategori: Memanggil $url');
    }
    final response = await get(url);
    if (response.statusCode == 200) {
      List jsonResponse = _unwrapData(response.body);
      return jsonResponse.map((item) => Kategori.fromJson(item)).toList();
    } else {
      if (kDebugMode) {
        print('[Debug] getKategori: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal memuat kategori');
    }
  }

  Future<Kategori> createKategori(Kategori kategori) async {
    if (kDebugMode) {
      print('[Debug] createKategori: Memanggil $_baseKategoriUrl');
    }
    final response =
    await post(_baseKategoriUrl, body: jsonEncode(kategori.toJson()));
    if (response.statusCode == 201 || response.statusCode == 200) {
      return Kategori.fromJson(_unwrapData(response.body));
    } else {
      if (kDebugMode) {
        print('[Debug] createKategori: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal membuat kategori.');
    }
  }

  Future<Kategori> updateKategori(Kategori kategori) async {
    if (kategori.id == null) {
      throw Exception('Kategori ID wajib ada.');
    }
    final url = '$_baseKategoriUrl/${kategori.id}';
    if (kDebugMode) {
      print('[Debug] updateKategori: Memanggil $url');
    }
    final response = await put(
      url,
      body: jsonEncode(kategori.toJson()),
    );
    if (response.statusCode == 200) {
      return Kategori.fromJson(_unwrapData(response.body));
    } else {
      if (kDebugMode) {
        print('[Debug] updateKategori: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal memperbarui kategori.');
    }
  }

  Future<void> deleteKategori(String id) async {
    final url = '$_baseKategoriUrl/$id';
    if (kDebugMode) {
      print('[Debug] deleteKategori: Memanggil $url');
    }
    final response = await delete(url);
    if (response.statusCode != 200 && response.statusCode != 204) {
      if (kDebugMode) {
        print('[Debug] deleteKategori: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal menghapus kategori');
    }
  }

  // --- Produk ---
  // PERBAIKAN: Menerima tenantID dan menambahkannya sebagai query parameter
  Future<List<Produk>> getProduk(String tenantID) async {
    final url = '$_baseProdukUrl?tenantID=$tenantID';
    if (kDebugMode) {
      print('[Debug] getProduk: Memanggil $url');
    }
    final response = await get(url);
    if (response.statusCode == 200) {
      List jsonResponse = _unwrapData(response.body);
      return jsonResponse.map((item) => Produk.fromJson(item)).toList();
    } else {
      if (kDebugMode) {
        print('[Debug] getProduk: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal memuat produk');
    }
  }

  Future<Produk> createProduk(Produk produk) async {
    if (kDebugMode) {
      print('[Debug] createProduk: Memanggil $_baseProdukUrl');
    }
    final response =
    await post(_baseProdukUrl, body: jsonEncode(produk.toJson()));
    if (response.statusCode == 201 || response.statusCode == 200) {
      return Produk.fromJson(_unwrapData(response.body));
    } else {
      if (kDebugMode) {
        print('[Debug] createProduk: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal membuat produk.');
    }
  }

  Future<Produk> updateProduk(Produk produk) async {
    if (produk.id == null) {
      throw Exception('Produk ID wajib ada.');
    }
    final url = '$_baseProdukUrl/${produk.id}';
    if (kDebugMode) {
      print('[Debug] updateProduk: Memanggil $url');
    }
    final response = await put(
      url,
      body: jsonEncode(produk.toJson()),
    );
    if (response.statusCode == 200) {
      return Produk.fromJson(_unwrapData(response.body));
    } else {
      if (kDebugMode) {
        print('[Debug] updateProduk: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal memperbarui produk.');
    }
  }

  Future<void> deleteProduk(String id) async {
    final url = '$_baseProdukUrl/$id';
    if (kDebugMode) {
      print('[Debug] deleteProduk: Memanggil $url');
    }
    final response = await delete(url);
    if (response.statusCode != 200 && response.statusCode != 204) {
      if (kDebugMode) {
        print('[Debug] deleteProduk: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal menghapus produk');
    }
  }

  // --- BahanBaku ---
  // PERBAIKAN: Menerima tenantID dan menambahkannya sebagai query parameter
  Future<List<BahanBaku>> getBahanBaku(String tenantID) async {
    final url = '$_baseBahanBakuUrl?tenantID=$tenantID';
    if (kDebugMode) {
      print('[Debug] getBahanBaku: Memanggil $url');
    }
    final response = await get(url);
    if (response.statusCode == 200) {
      List jsonResponse = _unwrapData(response.body);
      return jsonResponse.map((item) => BahanBaku.fromJson(item)).toList();
    } else {
      if (kDebugMode) {
        print('[Debug] getBahanBaku: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal memuat bahan baku.');
    }
  }

  Future<BahanBaku> createBahanBaku(BahanBaku bahanBaku) async {
    if (kDebugMode) {
      print('[Debug] createBahanBaku: Memanggil $_baseBahanBakuUrl');
    }
    final response =
    await post(_baseBahanBakuUrl, body: jsonEncode(bahanBaku.toJson()));
    if (response.statusCode == 201 || response.statusCode == 200) {
      return BahanBaku.fromJson(_unwrapData(response.body));
    } else {
      if (kDebugMode) {
        print('[Debug] createBahanBaku: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal membuat bahan baku.');
    }
  }

  Future<BahanBaku> updateBahanBaku(BahanBaku bahanBaku) async {
    if (bahanBaku.id == null) {
      throw Exception('BahanBaku ID wajib ada.');
    }
    final url = '$_baseBahanBakuUrl/${bahanBaku.id}';
    if (kDebugMode) {
      print('[Debug] updateBahanBaku: Memanggil $url');
    }
    final response = await put(
      url,
      body: jsonEncode(bahanBaku.toJson()),
    );
    if (response.statusCode == 200) {
      return BahanBaku.fromJson(_unwrapData(response.body));
    } else {
      if (kDebugMode) {
        print('[Debug] updateBahanBaku: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal memperbarui bahan baku.');
    }
  }

  Future<void> deleteBahanBaku(String id) async {
    final url = '$_baseBahanBakuUrl/$id';
    if (kDebugMode) {
      print('[Debug] deleteBahanBaku: Memanggil $url');
    }
    final response = await delete(url);
    if (response.statusCode != 200 && response.statusCode != 204) {
      if (kDebugMode) {
        print('[Debug] deleteBahanBaku: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      }
      throw Exception('Gagal menghapus bahan baku');
    }
  }

  // --- Akun Kas (Akuntansi) ---
  Future<List<AkunKas>> getAkunKas() async {
    if (kDebugMode) {
      print('[Debug] getAkunKas: Memanggil $_baseAkunKasUrl');
    }
    final response = await get(_baseAkunKasUrl);
    if (response.statusCode == 200) {
      List jsonResponse = _unwrapData(response.body);
      return jsonResponse.map((item) => AkunKas.fromJson(item)).toList();
    } else {
      throw Exception('Gagal memuat Akun Kas');
    }
  }

  Future<AkunKas> createAkunKas(AkunKas kas) async {
    if (kDebugMode) {
      print('[Debug] createAkunKas: Memanggil $_baseAkunKasUrl');
    }
    final response = await post(_baseAkunKasUrl, body: jsonEncode(kas.toJson()));
    if (response.statusCode == 201 || response.statusCode == 200) {
      return AkunKas.fromJson(_unwrapData(response.body));
    } else {
      throw Exception('Gagal membuat Akun Kas');
    }
  }

  Future<AkunKas> updateAkunKas(AkunKas kas) async {
    if (kas.akunKasID.isEmpty) {
      throw Exception('AkunKas ID wajib ada.');
    }
    final url = '$_baseAkunKasUrl/${kas.akunKasID}';
    if (kDebugMode) {
      print('[Debug] updateAkunKas: Memanggil $url');
    }
    final response = await put(
      url,
      body: jsonEncode(kas.toJson()),
    );
    if (response.statusCode == 200) {
      return AkunKas.fromJson(_unwrapData(response.body));
    } else {
      throw Exception('Gagal memperbarui Akun Kas');
    }
  }

  Future<void> deleteAkunKas(String akunKasID) async {
    final url = '$_baseAkunKasUrl/$akunKasID';
    if (kDebugMode) {
      print('[Debug] deleteAkunKas: Memanggil $url');
    }
    final response = await delete(url);
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Gagal menghapus Akun Kas');
    }
  }

  // --- Penjualan ---
  Future<List<Penjualan>> getPenjualan() async {
    if (kDebugMode) {
      print('[Debug] getPenjualan: Memanggil $_basePenjualanUrl');
    }
    final response = await get(_basePenjualanUrl);
    if (response.statusCode == 200) {
      List data = _unwrapData(response.body);
      return data.map((item) => Penjualan.fromJson(item)).toList();
    } else {
      throw Exception('Gagal memuat Penjualan');
    }
  }

  Future<Penjualan> createPenjualan(Penjualan jual) async {
    if (kDebugMode) {
      print('[Debug] createPenjualan: Memanggil $_basePenjualanUrl');
    }
    final response =
    await post(_basePenjualanUrl, body: jsonEncode(jual.toJson()));
    if (response.statusCode == 201 || response.statusCode == 200) {
      return Penjualan.fromJson(_unwrapData(response.body));
    } else {
      throw Exception('Gagal membuat Penjualan');
    }
  }

  Future<Penjualan> updatePenjualan(Penjualan jual) async {
    if (jual.id == null) {
      throw Exception('MongoDB ID wajib ada.');
    }
    final url = '$_basePenjualanUrl/${jual.id}';
    if (kDebugMode) {
      print('[Debug] updatePenjualan: Memanggil $url');
    }
    final response = await put(
      url,
      body: jsonEncode(jual.toJson()),
    );
    if (response.statusCode == 200) {
      return Penjualan.fromJson(_unwrapData(response.body));
    } else {
      throw Exception('Gagal memperbarui Penjualan');
    }
  }

  Future<void> deletePenjualan(String id) async {
    final url = '$_basePenjualanUrl/$id';
    if (kDebugMode) {
      print('[Debug] deletePenjualan: Memanggil $url');
    }
    final response = await delete(url);
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Gagal menghapus Penjualan');
    }
  }

  // --- Pembelian ---
  Future<List<Pembelian>> getPembelian() async {
    if (kDebugMode) {
      print('[Debug] getPembelian: Memanggil $_basePembelianUrl');
    }
    final response = await get(_basePembelianUrl);
    if (response.statusCode == 200) {
      List jsonResponse = _unwrapData(response.body);
      return jsonResponse.map((item) => Pembelian.fromJson(item)).toList();
    } else {
      throw Exception('Gagal memuat Pembelian');
    }
  }

  Future<Pembelian> createPembelian(Pembelian beli) async {
    if (kDebugMode) {
      print('[Debug] createPembelian: Memanggil $_basePembelianUrl');
    }
    final response =
    await post(_basePembelianUrl, body: jsonEncode(beli.toJson()));
    if (response.statusCode == 201 || response.statusCode == 200) {
      return Pembelian.fromJson(_unwrapData(response.body));
    } else {
      throw Exception('Gagal membuat Pembelian');
    }
  }

  Future<Pembelian> updatePembelian(Pembelian beli) async {
    if (beli.id == null) {
      throw Exception('MongoDB ID wajib ada.');
    }
    final url = '$_basePembelianUrl/${beli.id}';
    if (kDebugMode) {
      print('[Debug] updatePembelian: Memanggil $url');
    }
    final response = await put(
      url,
      body: jsonEncode(beli.toJson()),
    );
    if (response.statusCode == 200) {
      return Pembelian.fromJson(_unwrapData(response.body));
    } else {
      throw Exception('Gagal memperbarui Pembelian');
    }
  }

  Future<void> deletePembelian(String id) async {
    final url = '$_basePembelianUrl/$id';
    if (kDebugMode) {
      print('[Debug] deletePembelian: Memanggil $url');
    }
    final response = await delete(url);
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Gagal menghapus Pembelian');
    }
  }
}