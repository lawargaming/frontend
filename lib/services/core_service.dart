import 'package:dio/dio.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart';

// Models
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/models/posisi.dart';
import 'package:produk_coba_coba/src/core/models/role.dart';
import 'package:produk_coba_coba/src/core/models/permission.dart';

class CoreService extends BaseApiService {
  static const String _pathTenant = "/api/tenant";
  static const String _pathPengguna = "/api/pengguna";
  static const String _pathPosisi = "/api/posisi";
  static const String _pathRole = "/api/role";
  static const String _pathPermissions = "/api/permission";
  static const String _pathRolePermissions = "/api/rolepermission";

  Future<void> _checkAndSaveToken(dynamic responseData) async {
    Log.i('CoreService', '🔍 Memeriksa Token di Response...');

    Map<String, dynamic> dataMap = {};

    if (responseData is Map<String, dynamic>) {
      dataMap = responseData;
    } else if (responseData is Map) {
      dataMap = Map<String, dynamic>.from(responseData);
    } else {
      Log.w('CoreService', '⚠️ Format response bukan Map, skip cek token.');
      return;
    }

    // Cari token di root level atau di dalam properti 'data'
    String? newToken = dataMap['accessToken'] ?? dataMap['access_token'] ?? dataMap['token'];

    if (newToken == null && dataMap['data'] is Map) {
      final nestedData = dataMap['data'];
      newToken = nestedData['accessToken'] ?? nestedData['access_token'] ?? nestedData['token'];
    }

    if (newToken != null && newToken.isNotEmpty) {
      Log.s('CoreService', '🔄 Token Baru Diterima (Tenant Context).');

      // Simpan ke Storage
      await storage.write(key: 'access_token', value: newToken);

      // Update Header Instance saat ini secara langsung
      dio.options.headers['Authorization'] = 'Bearer $newToken';

      Log.i('CoreService', '✅ Headers & Storage updated. Authorization: Bearer ${newToken.substring(0, 10)}...');
    } else {
      Log.w('CoreService', '⚠️ Token TIDAK ditemukan dalam response ini.');
    }
  }

  Future<String?> findRoleIdByName(String tenantId, String roleName) async {
    try {
      final roles = await getRoles(tenantId);

      final found = roles.firstWhere(
              (r) => r.namaRole.toLowerCase() == roleName.toLowerCase(),
          orElse: () => Role(id: '', namaRole: '', deskripsi: '', tenantID: '')
      );

      return (found.id != null && found.id!.isNotEmpty) ? found.id : null;
    } catch (e) {
      Log.e('CoreService', 'findRoleIdByName Error', error: e);
      return null;
    }
  }

  Future<String?> createRole(String tenantId, String roleName, String deskripsi) async {
    final body = {
      "tenantID": tenantId,
      "namaRole": roleName,
      "deskripsi": deskripsi
    };

    try {
      final response = await dio.post(_pathRole, data: body);
      final data = unwrapData(response.data);
      return data is Map ? (data['_id'] ?? data['data']?['_id']) : null;
    } catch (e) {
      Log.e('CoreService', 'createRole Error', error: e);
      return null;
    }
  }

  Future<String?> getOrCreateRoleId(String tenantId, String roleName, String deskripsi) async {
    String? existingId = await findRoleIdByName(tenantId, roleName);
    if (existingId != null) return existingId;
    return await createRole(tenantId, roleName, deskripsi);
  }

  Future<List<Role>> getRoles(String tenantId) async {
    try {
      final response = await dio.get('$_pathRole/$tenantId');
      final List<dynamic> data = unwrapData(response.data);
      Log.i('CoreService', 'getRoles($tenantId) returned ${data.length} items');
      return data.map((item) => Role.fromJson(item)).toList();
    } catch (e) {
      Log.e('CoreService', 'getRoles Error', error: e);
      return [];
    }
  }

  Future<Pengguna?> createPengguna(Pengguna pengguna, {bool isInitialSetup = false}) async {
    final String endpoint = isInitialSetup ? '/register-owner' : '';
    final url = "$_pathPengguna$endpoint";

    try {
      // ⚠️ CRITICAL FIX: Pastikan kita menggunakan token TERBARU dari storage
      // Ini mencegah masalah jika instance dio masih memegang token lama
      final latestToken = await storage.read(key: 'access_token');
      if (latestToken != null) {
        // Override header khusus untuk request ini saja atau update global
        dio.options.headers['Authorization'] = 'Bearer $latestToken';
        Log.i('CoreService', '🔐 Force update header dengan token storage: ${latestToken.substring(0, 10)}...');
      }

      Map<String, dynamic> bodyRequest;

      if (isInitialSetup) {
        bodyRequest = {
          "nama": pengguna.nama,
          "pin": pengguna.pin,
          "roleID": pengguna.roleID
        };
      } else {
        bodyRequest = pengguna.toJson();
      }

      // Log untuk debugging payload & header
      Log.i('CoreService', '🚀 Sending createPengguna. Headers Auth: ${dio.options.headers['Authorization']}');

      final response = await dio.post(url, data: bodyRequest);

      var rawData = unwrapData(response.data);
      if (response.data is Map && response.data['user'] != null) {
        rawData = response.data['user'];
      }

      return Pengguna.fromJson(rawData);
    } on DioException catch (e) {
      String msg = 'Gagal membuat pengguna';
      if (e.response?.data is Map) {
        msg = e.response?.data['message'] ?? msg;
      }
      Log.e('CoreService', 'Error CreatePengguna: $msg', error: e);
      throw ServerException(msg);
    }
  }

  Future<List<Pengguna>> getPenggunaForTenant(String tenantId) async {
    final url = "$_pathPengguna/login-list/$tenantId";
    try {
      final response = await dio.get(url);
      final List<dynamic> rawList = unwrapData(response.data);
      return rawList.map((json) => Pengguna.fromJson(json)).toList();
    } catch (e) {
      Log.e('CoreService', 'getPenggunaForTenant Error', error: e);
      throw ServerException('Gagal memuat list pengguna');
    }
  }

  Future<bool> verifyPenggunaPin(String nama, String pin, String tenantId) async {
    final url = "$_pathPengguna/pin-login"; // Pastikan path ini benar (/api/pengguna/pin-login)

    final body = {
      "nama": nama, // <-- INI YANG PENTING (Backend butuh nama untuk query user)
      "pin": pin,
      "tenantID": tenantId // Opsional tapi baik disertakan untuk konteks
    };

    try {
      final response = await dio.post(url, data: body);

      if (response.statusCode == 200) {
        // Jika sukses, backend mengembalikan token baru. Simpan token tersebut.
        await _checkAndSaveToken(response.data);
        return true;
      }
      return false;
    } catch (e) {
      Log.e('CoreService', 'Verifikasi PIN Gagal', error: e);
      return false;
    }
  }

  Future<Tenant?> getTenantById(String tenantId) async {
    try {
      final response = await dio.get('$_pathTenant/$tenantId');
      return Tenant.fromJson(unwrapData(response.data));
    } catch (e) {
      return null;
    }
  }

  Future<Tenant?> createTenant(String namaToko, String? alamat) async {
    try {
      final body = {'namaToko': namaToko, 'alamat': alamat, 'status': 'aktif'};

      Log.i('CoreService', '🚀 Requesting Create Tenant: $namaToko');
      final response = await dio.post(_pathTenant, data: body);

      // Cek token dulu sebelum return
      await _checkAndSaveToken(response.data);

      return Tenant.fromJson(unwrapData(response.data));
    } catch (e) {
      Log.e('CoreService', 'createTenant Error', error: e);
      return null;
    }
  }

  Future<bool> updateTenant(Tenant tenant) async {
    try {
      await dio.put('$_pathTenant/${tenant.id}', data: tenant.toJson());
      return true;
    } catch (e) {
      Log.e('CoreService', 'updateTenant Error', error: e);
      return false;
    }
  }

  Future<Posisi?> createPosisi(Posisi posisi) async {
    try {
      final response = await dio.post(_pathPosisi, data: posisi.toJson());
      return Posisi.fromJson(unwrapData(response.data));
    } catch (e) {
      return null;
    }
  }

  Future<List<Permission>> getAllPermissions() async {
    try {
      final response = await dio.get(_pathPermissions);
      final List rawList = unwrapData(response.data);
      if (rawList.isNotEmpty) {
        return rawList.map((e) => Permission.fromJson(e)).toList();
      }
    } catch (e) {
      Log.w('CoreService', 'Endpoint permission flat gagal, mencoba grouped...');
    }
    try {
      final response = await dio.get('$_pathPermissions/grouped');
      final List rawGroupedList = unwrapData(response.data);
      List<Permission> allPermissions = [];
      for (var group in rawGroupedList) {
        String groupName = group['_id'] ?? 'Umum';
        List items = group['permissions'] ?? [];

        for (var p in items) {
          final Map<String, dynamic> permissionMap = {
            '_id': p['_id'],
            'nama': p['nama'],
            'grup': groupName,
            'deskripsi': p['deskripsi'],
          };
          allPermissions.add(Permission.fromJson(permissionMap));
        }
      }
      return allPermissions;
    } catch (e) {
      Log.e('CoreService', 'Gagal memuat permissions', error: e);
      return [];
    }
  }

  Future<void> assignPermissionsToRole(String tenantID, String roleID, List<String> permissionIDs) async {
    List<Future> requests = permissionIDs.map((permID) {
      return dio.post(_pathRolePermissions, data: {
        "tenantID": tenantID,
        "roleID": roleID,
        "permissionID": permID
      }).catchError((e) {
        Log.e('CoreService', 'Gagal assign permission: $permID', error: e);
        return Response(requestOptions: RequestOptions(path: ''), statusCode: 500);
      });
    }).toList();

    await Future.wait(requests);
  }
}