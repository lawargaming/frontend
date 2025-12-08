import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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
  static const String _pathRole = "/api/roles";
  static const String _pathPermissions = "/api/permissions";
  static const String _pathRolePermissions = "/api/rolepermissions";

  // --- ROLE MANAGEMENT ---

  Future<String?> findRoleIdByName(String tenantId, String roleName) async {
    try {
      final response = await dio.get(_pathRole);
      List<dynamic> data = unwrapData(response.data);

      final found = data.firstWhere(
            (item) {
          String itemTenantId = "";
          if (item['tenantID'] is String) {
            itemTenantId = item['tenantID'];
          } else if (item['tenantID'] is Map) {
            itemTenantId = item['tenantID']['_id'];
          }

          return itemTenantId == tenantId &&
              item['namaRole'].toString().toLowerCase() == roleName.toLowerCase();
        },
        orElse: () => null,
      );

      if (found != null) return found['_id'];
      return null;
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
      // Backend kadang return langsung object, kadang { data: object }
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

  Future<List<Role>> getRoles() async {
    try {
      final response = await dio.get(_pathRole);
      final List<dynamic> data = unwrapData(response.data);
      return data.map((item) => Role.fromJson(item)).toList();
    } catch (e) {
      return [];
    }
  }

  // --- PENGGUNA ---

  Future<Pengguna?> createPengguna(Pengguna pengguna, {bool isInitialSetup = false}) async {
    final String endpoint = isInitialSetup ? '/register-owner' : '';
    final url = "$_pathPengguna$endpoint";

    try {
      final response = await dio.post(url, data: pengguna.toJson());

      var rawData = unwrapData(response.data);
      if (response.data is Map && response.data['user'] != null) {
        rawData = response.data['user'];
      }

      return Pengguna.fromJson(rawData);
    } on DioException catch (e) {
      throw ServerException(e.response?.data['message'] ?? 'Gagal membuat pengguna');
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

  Future<bool> verifyPenggunaPin(String penggunaId, String pin, String tenantId) async {
    final url = "$_pathPengguna/pin-login";
    final body = {
      "penggunaID": penggunaId,
      "pin": pin,
      "tenantID": tenantId
    };

    try {
      final response = await dio.post(url, data: body);

      if (response.statusCode == 200) {
        final responseData = response.data;
        String? newToken = responseData['accessToken'] ?? responseData['token'];
        if (newToken == null && responseData['data'] != null) {
          newToken = responseData['data']['accessToken'] ?? responseData['data']['token'];
        }

        if (newToken != null) {
          await storage.write(key: 'access_token', value: newToken);
        }
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // --- TENANT ---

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
      final response = await dio.post(_pathTenant, data: body);
      return Tenant.fromJson(unwrapData(response.data));
    } catch (e) {
      Log.e('CoreService', 'createTenant Error', error: e);
      return null;
    }
  }

  Future<bool> updateTenant(Tenant tenant) async {
    try {
      // Pastikan kirim JSON lengkap
      await dio.put('$_pathTenant/${tenant.id}', data: tenant.toJson());
      return true;
    } catch (e) {
      Log.e('CoreService', 'updateTenant Error', error: e);
      return false;
    }
  }

  // --- POSISI ---

  Future<Posisi?> createPosisi(Posisi posisi) async {
    try {
      final response = await dio.post(_pathPosisi, data: posisi.toJson());
      return Posisi.fromJson(unwrapData(response.data));
    } catch (e) {
      return null;
    }
  }

  // --- PERMISSION ---

  Future<List<Permission>> getAllPermissions() async {
    try {
      final response = await dio.get(_pathPermissions);
      final List rawList = unwrapData(response.data);
      return rawList.map((e) => Permission.fromJson(e)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> assignPermissionsToRole(String tenantID, String roleID, List<String> permissionIDs) async {
    for (var permID in permissionIDs) {
      try {
        await dio.post(_pathRolePermissions, data: {
          "tenantID": tenantID,
          "roleID": roleID,
          "permissionID": permID
        });
      } catch (e) {
        // Ignore error individual permission
      }
    }
  }
}