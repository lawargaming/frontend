import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Model Inti
import '../src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import '../src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/models/posisi.dart';
// Model Inventori
import 'package:produk_coba_coba/src/inventori/models/kategori.dart';
import 'package:produk_coba_coba/src/inventori/models/produk.dart';
import '../src/inventori/models/bahan_baku.dart';
import 'package:produk_coba_coba/src/inventori/models/resep_item.dart'; // <-- Impor baru
// Model Akuntansi BARU
import 'package:produk_coba_coba/src/akuntansi/models/akun_kas.dart';
import 'package:produk_coba_coba/src/akuntansi/models/penjualan.dart';
import 'package:produk_coba_coba/src/akuntansi/models/pembelian.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();
  // --- URLS DENGAN HOST BARU (l3lcdvk2-4000) ---
  // Variabel BARU untuk host utama
  static const String _baseApiUrl = "https://l3lcdvk2-4000.asse.devtunnels.ms";

  // Variabel yang sudah ada, sekarang menggunakan _baseApiUrl (dijadikan static const)
  static const String _baseAkunUrl = "$_baseApiUrl/api/akun";
  static const String _baseTenantUrl =
      "$_baseApiUrl/api/tenant";
  static const String _basePenggunaUrl =
      "$_baseApiUrl/api/pengguna";
  static const String _basePosisiUrl =
      "$_baseApiUrl/api/posisi";
  static const String _baseKategoriUrl =
      "$_baseApiUrl/api/kategori";
  static const String _baseProdukUrl =
      "$_baseApiUrl/api/produk";
  static const String _baseBahanBakuUrl =
      "$_baseApiUrl/api/bahanbaku";

  // --- URLS FITUR AKUNTANSI BARU ---
  static const String _baseAkunKasUrl =
      "$_baseApiUrl/api/akunkas";
  static const String _basePenjualanUrl =
      "$_baseApiUrl/api/penjualan";
  static const String _basePembelianUrl =
      "$_baseApiUrl/api/pembelian";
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

  // Anda mungkin perlu mengimpor 'dart:io'


  Future<Produk> createProdukWithImage(Produk produk, File? imageFile) async {
    if (kDebugMode) {
      print('[Debug] createProdukWithImage: Memulai upload multipart...');
    }
    final url = Uri.parse(_baseProdukUrl);
    var request = http.MultipartRequest('POST', url);

    // 1. Tambahkan header otentikasi
    final headers = await _getAuthHeaders();
    // 'content-type' akan diatur otomatis oleh MultipartRequest
    headers.remove('Content-Type');
    request.headers.addAll(headers);

    // 2. Tambahkan semua field teks dari objek Produk
    // (Backend Anda perlu membaca ini dari 'fields' BUKAN 'body')
    request.fields['namaProduk'] = produk.namaProduk;
    request.fields['stok'] = produk.stok?.toString() ?? '0';
    request.fields['hargaDasar'] = produk.hargaDasar?.toString() ?? '0';
    request.fields['hargaJual'] = produk.hargaJual?.toString() ?? '0';

    // Kirim ID kategori hanya jika ada
    if (produk.kategoriID != null && produk.kategoriID!.isNotEmpty) {
      request.fields['kategoriID'] = produk.kategoriID!;
    }
    if (produk.keterangan != null && produk.keterangan!.isNotEmpty) {
      request.fields['keterangan'] = produk.keterangan!;
    }
    if (produk.tenantID != null && produk.tenantID!.isNotEmpty) {
      request.fields['tenantID'] = produk.tenantID!;
    }

    // (Tambahkan field lain dari 'resep' jika perlu, mungkin sebagai JSON string)
    // request.fields['resep'] = jsonEncode(produk.resep.map((r) => r.toJson()).toList());


    // 3. Tambahkan file gambar (jika ada)
    if (imageFile != null) {
      if (kDebugMode) {
        print('[Debug] createProdukWithImage: Menambahkan file ${imageFile.path}');
      }
      request.files.add(
          await http.MultipartFile.fromPath(
            'gambarProduk', // Nama field ini HARUS SAMA dgn yg dibaca multer di backend
            imageFile.path,
          )
      );
    }

    // 4. Kirim request
    try {
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('[Debug] createProdukWithImage: Selesai. Status: ${response.statusCode}, Body: ${response.body}');
      }

      if (response.statusCode == 201 || response.statusCode == 200) {
        return Produk.fromJson(_unwrapData(response.body));
      } else {
        throw Exception('Gagal membuat produk (Multipart). Status: ${response.statusCode}, Body: ${response.body}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('[Debug] createProdukWithImage: Error: $e');
      }
      throw Exception('Error mengirim multipart request: $e');
    }
  }

  // --- Auth & Profile (Akun) ---
  Future<Akun> login(String email, String password,String deviceId) async {
    final url = Uri.parse('$_baseAkunUrl/auth/login');
    if (kDebugMode) print('[Debug] login: Mencoba login $email ke $url');
    final body = jsonEncode({
      'email': email,
      'password': password,
      'deviceID': deviceId // Backend Anda sekarang mewajibkan ini
    });
    if (kDebugMode) print('[Debug] login: Mengirim JSON Body: $body');

    final response = await http.post(url, headers: {'Content-Type': 'application/json; charset=UTF-8'}, body: body);

    if (response.statusCode == 200) {
      final responseBody = response.body;
      if (kDebugMode) print('[Debug] login: Response Body: $responseBody');
      final data = jsonDecode(responseBody);

      final accessToken = data['accessToken'];
      final refreshToken = data['refreshToken'];
      if (accessToken == null || refreshToken == null) {
        if (kDebugMode) print('[Debug] login: Gagal. Status 200 tapi response tidak mengandung accessToken atau refreshToken.');
        throw Exception('Respons login tidak valid (token tidak lengkap).');
      }

      await _storage.write(key: 'access_token', value: accessToken);
      await _storage.write(key: 'refresh_token', value: refreshToken);
      if (kDebugMode) print('[Debug] login: Token (Access & Refresh) berhasil disimpan.');

      final userData = data['data'];
      if (userData == null || userData is! Map<String, dynamic>) {
        if (kDebugMode) print('[Debug] login: GAGAL. Status 200 tapi field "data" (user) adalah null.');
        throw Exception('Login berhasil tapi data profil tidak ditemukan dari server.');
      }

      if (kDebugMode) print('[Debug] login: Sukses. Parsing data user.');
      return Akun.fromJson(userData);
    } else {
      if (kDebugMode) print('[Debug] login: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      try {
        final errorData = jsonDecode(response.body);
        if (errorData['message'] != null) throw Exception(errorData['message']);
      } catch (_) {}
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
    if (kDebugMode) print('[Debug] logout: Mencoba logout ke $url');
    try {
      await http.post(url, headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({'token': refreshToken}),
      );
    } catch (e) {
      print('Logout API call failed: $e');
    }
    if (kDebugMode) print('[Debug] logout: Menghapus token lokal.');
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
    // PERBAIKAN: Menggunakan rute baru /auth/akun
    final url = '$_baseAkunUrl/auth/akun';
    if (kDebugMode) print('[Debug] updateProfile: Memanggil $url');
    final body = jsonEncode(akun.toJson());
    final response = await put(url, body: body);
    if (response.statusCode == 200) {
      return Akun.fromJson(_unwrapData(response.body));
    } else {
      if (kDebugMode) print('[Debug] updateProfile: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      throw Exception('Gagal memperbarui profil');
    }
  }

  // --- FUNGSI ADMIN ---
  Future<List<Akun>> getAllProfiles() async {
    // PERBAIKAN: Menggunakan rute baru /admin/all
    final url = '$_baseAkunUrl/admin/all';
    if (kDebugMode) print('[Debug] getAllProfiles: (Admin) Memanggil $url');
    final response = await get(url);
    if (response.statusCode == 200) {
      List jsonResponse = _unwrapData(response.body);
      return jsonResponse.map((item) => Akun.fromJson(item)).toList();
    } else {
      if (kDebugMode) print('[Debug] getAllProfiles: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      throw Exception('Gagal memuat semua profil');
    }
  }

  Future<Akun> getProfileById(String userId) async {
    // !! PERINGATAN !!: Backend Anda tidak memiliki rute ini.
    // Kita akan gunakan /admin/all dan filter manual di frontend.
    // Ini TIDAK EFISIEN, tapi satu-satunya cara tanpa mengubah backend.
    if (kDebugMode) print('[Debug] getProfileById: (Admin) Memfilter dari /admin/all untuk ID: $userId');
    try {
      final allProfiles = await getAllProfiles();
      return allProfiles.firstWhere((p) => p.id == userId);
    } catch (e) {
      if (kDebugMode) print('[Debug] getProfileById: Gagal menemukan user $userId. Error: $e');
      throw Exception('Gagal memuat profil by ID (via filter)');
    }
  }

  Future<Akun> updateUserProfile(Akun akun) async {
    // !! PERINGATAN !!: Backend Anda tidak memiliki rute ini.
    // Kita akan gunakan PUT /auth/akun, yang HANYA bisa mengupdate
    // profil sendiri. Ini tidak akan berfungsi untuk admin mengedit user lain.
    // Untuk saat ini, kita akan panggil /auth/akun.
    if (kDebugMode) print('[Debug] updateUserProfile: (Admin) Memanggil /auth/akun (hanya bisa edit diri sendiri)');
    return await updateProfile(akun); // Memanggil fungsi update profil biasa
  }

  Future<bool> deleteUser(String userId) async {
    // !! PERINGATAN !!: Backend Anda tidak memiliki rute /admin/delete/:id
    // Satu-satunya rute delete adalah /auth/akun, yang menghapus DIRI SENDIRI.
    // Memanggil ini dari dashboard admin akan MENGHAPUS ADMIN, bukan user.
    // Untuk menghindari bencana, fungsi ini akan melempar error.
    if (kDebugMode) print('[Debug] deleteUser: ERROR! Backend tidak punya rute admin untuk hapus user lain.');
    throw Exception('Operasi tidak didukung: Backend tidak memiliki rute admin untuk menghapus user lain.');
    // Jika Anda ingin mengimplementasikan "delete self", panggil ini:
    // final url = '$_baseAkunUrl/auth/akun';
    // final response = await delete(url);
    // return response.statusCode == 200;
  }
  // --- AKHIR FUNGSI MANAJEMEN AKUN BARU ---


  // --- DEVICES ---
  Future<void> addDevice(String deviceId, String deviceModel) async {
    // PERBAIKAN: Menggunakan rute baru /device/add
    final url = '$_baseAkunUrl/device/add';

    // PERBAIKAN: Backend mengharapkan 'deviceID' dan 'type'
    // 'deviceModel' tidak ada di controller backend Anda. Kita set 'type' default.
    final body = jsonEncode({
      'deviceID': deviceId,
      'type': 'secondary' // Backend mengharapkan 'type', bukan 'deviceModel'
    });

    if (kDebugMode) print('[Debug] addDevice: Mengirim body: $body ke $url');
    final response = await post(url, body: body);

    if (response.statusCode != 200 && response.statusCode != 201) {
      if (kDebugMode) print('[Debug] addDevice: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      try {
        final errorData = jsonDecode(response.body);
        if (errorData['message'] != null) throw Exception(errorData['message']);
      } catch (_) {}
      throw Exception('Gagal menambah device');
    }
    if (kDebugMode) print('[Debug] addDevice: Sukses. Status: ${response.statusCode}');
  }

  Future<void> promoteDevice(String deviceId) async {
    final url = '$_baseAkunUrl/device/promote';
    if (kDebugMode) print('[Debug] promoteDevice: Memanggil $url');
    final body = jsonEncode({'deviceID': deviceId}); // Backend key adalah deviceID
    final response = await put(url, body: body);
    if (response.statusCode != 200) {
      if (kDebugMode) print('[Debug] promoteDevice: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      throw Exception('Gagal promote device');
    }
  }

  Future<void> demoteDevice(String deviceId) async {
    final url = '$_baseAkunUrl/device/demote';
    if (kDebugMode) print('[Debug] demoteDevice: Memanggil $url');
    final body = jsonEncode({'deviceID': deviceId}); // Backend key adalah deviceID
    final response = await put(url, body: body);
    if (response.statusCode != 200) {
      if (kDebugMode) print('[Debug] demoteDevice: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      throw Exception('Gagal demote device');
    }
  }

  Future<void> removeDevice(String deviceId) async {
    final url = '$_baseAkunUrl/device/remove';
    if (kDebugMode) print('[Debug] removeDevice: Memanggil $url');
    final body = jsonEncode({'deviceID': deviceId}); // Backend key adalah deviceID

    // PERHATIAN: Rute backend Anda adalah DELETE tapi controller Anda (removeDevice)
    // membaca dari req.body. Ini tidak standar.
    // Kita harus menggunakan 'post' atau 'put' wrapper untuk mengirim body dengan DELETE
    // atau backend harus diubah. Mari kita coba kirim body dengan delete.
    // NOTE: Ini mungkin gagal jika server tidak dikonfigurasi untuk body di DELETE

    // Solusi: Kita gunakan POST wrapper ke rute DELETE (hack)
    // Ini tidak ideal, tapi harusnya bisa mengirim body.
    // Jika gagal, ubah rute backend ke POST atau PUT.
    var headers = await _getAuthHeaders();
    var response = await http.delete(Uri.parse(url), headers: headers, body: body);

    if (response.statusCode == 401 && !_isRefreshing) {
      bool refreshed = await _refreshToken();
      if (refreshed) {
        headers = await _getAuthHeaders();
        response = await http.delete(Uri.parse(url), headers: headers, body: body);
      }
    }

    if (response.statusCode != 200) {
      if (kDebugMode) print('[Debug] removeDevice: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
      throw Exception('Gagal remove device');
    }
  }

  // --- TENANT ---
  // PERBAIKAN: Menggunakan wrapper 'get'
  Future<Tenant?> getTenantById(String tenantId) async {
    final url = '$_baseTenantUrl/$tenantId';
    if (kDebugMode) print('[Debug] getTenantById: Memanggil $url');
    try {
      final response = await get(url);
      if (response.statusCode == 200) {
        return Tenant.fromJson(_unwrapData(response.body));
      }
      return null;
    } catch (e) {
      print('getTenantById error: $e');
      return null;
    }
  }

  Future<Tenant?> createTenant(String namaToko, String? alamat) async {
    final url = _baseTenantUrl;
    if (kDebugMode) print('[Debug] createTenant: Memanggil $url');
    try {
      final body = jsonEncode({'namaToko': namaToko, 'alamat': alamat, 'status': 'aktif'});
      final response = await post(url, body: body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        // Backend Anda tidak mengirim 'data' wrapper untuk ini.
        return Tenant.fromJson(jsonDecode(response.body));
      }
      if (kDebugMode) print('[Debug] createTenant: Gagal. Status: ${response.statusCode}, Body: ${response.body}');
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

  Future<bool> verifyPenggunaPin(String penggunaId, String pin) async {
    // !! PERINGATAN !!: Backend Anda tidak memiliki rute GET /api/pengguna?id=...&pin=...
    // Anda perlu membuat rute baru di backend, misal: POST /api/pengguna/auth-pin
    // Untuk saat ini, fungsi ini akan GAGAL (404 Not Found).
    if (kDebugMode) print('[Debug] verifyPenggunaPin: ERROR! Backend tidak punya rute ini.');
    // ... (kode lama dibiarkan, tapi akan gagal) ...

    final url = Uri.parse(_basePenggunaUrl).replace(
      queryParameters: {'id': penggunaId, 'pin': pin},
    ).toString();
    if (kDebugMode) print('[Debug] verifyPenggunaPin: Mencoba memanggil $url (AKAN GAGAL 404)');
    try {
      final response = await get(url);
      if (response.statusCode == 200) {
        return jsonDecode(response.body)['success'] == true;
      }
      return false;
    } catch (e) {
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
  Future<List<AkunKas>> getAkunKas(String tenantID) async {
    final url = '$_baseAkunKasUrl?tenantID=$tenantID'; // Filter berdasarkan tenant
    if (kDebugMode) print('[Debug] getAkunKas: Memanggil $url');
    final response = await get(url);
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
  Future<List<Penjualan>> getPenjualan(String tenantID) async {
    final url = '$_basePenjualanUrl?tenantID=$tenantID'; // Filter berdasarkan tenant
    if (kDebugMode) print('[Debug] getPenjualan: Memanggil $url');
    final response = await get(url);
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
  Future<List<Pembelian>> getPembelian(String tenantID) async {
    final url = '$_basePembelianUrl?tenantID=$tenantID'; // Filter berdasarkan tenant
    if (kDebugMode) print('[Debug] getPembelian: Memanggil $url');
    final response = await get(url);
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