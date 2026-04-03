import 'package:dio/dio.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart';

// Models
import 'package:produk_coba_coba/src/akuntansi/models/akun_kas.dart';
import 'package:produk_coba_coba/src/akuntansi/models/penjualan.dart';
import 'package:produk_coba_coba/src/akuntansi/models/pembelian.dart';

class AccountingService extends BaseApiService {
  // Gunakan Path relative, Base URL sudah di-set di BaseApiService
  static const String _pathAkunKas = "/api/akunkas";
  static const String _pathPenjualan = "/api/penjualan";
  static const String _pathPembelian = "/api/pembelian";

  // --- HELPER: PARSING ERROR DARI BACKEND ---
  String _parseError(Object e, String defaultMessage) {
    if (e is DioException) {
      // Prioritaskan pesan yang sudah dibersihkan oleh BaseApiService (berisi array validation)
      if (e.message != null && e.message!.trim().isNotEmpty) {
        return e.message!;
      }
      return "$defaultMessage. (${e.response?.statusCode ?? '-'})";
    }
    return "$defaultMessage: $e";
  }

  // ===========================================================================
  // MODULE: AKUN KAS
  // ===========================================================================

  Future<List<AkunKas>> getAkunKas(String tenantID) async {
    try {
      final response = await dio.get(_pathAkunKas, queryParameters: {'tenantID': tenantID});
      final List rawList = unwrapData(response.data);
      return rawList.map((item) => AkunKas.fromJson(item)).toList();
    } catch (e) {
      Log.e('AccountingService', 'getAkunKas Error', error: e);
      throw ServerException(_parseError(e, 'Gagal memuat Akun Kas'));
    }
  }

  Future<AkunKas> createAkunKas(AkunKas kas) async {
    try {
      final response = await dio.post(_pathAkunKas, data: kas.toJson());
      return AkunKas.fromJson(unwrapData(response.data));
    } catch (e) {
      Log.e('AccountingService', 'createAkunKas Error', error: e);
      throw ServerException(_parseError(e, 'Gagal membuat Akun Kas'));
    }
  }

  Future<AkunKas> updateAkunKas(AkunKas kas) async {
    if (kas.akunKasID == null) throw ServerException("ID Akun Kas tidak valid");
    try {
      final response = await dio.put('$_pathAkunKas/${kas.akunKasID}', data: kas.toJson());
      return AkunKas.fromJson(unwrapData(response.data));
    } catch (e) {
      Log.e('AccountingService', 'updateAkunKas Error', error: e);
      throw ServerException(_parseError(e, 'Gagal memperbarui Akun Kas'));
    }
  }

  Future<void> deleteAkunKas(String akunKasID) async {
    try {
      await dio.delete('$_pathAkunKas/$akunKasID');
    } catch (e) {
      Log.e('AccountingService', 'deleteAkunKas Error', error: e);
      throw ServerException(_parseError(e, 'Gagal menghapus Akun Kas'));
    }
  }

  // ===========================================================================
  // MODULE: PENJUALAN
  // ===========================================================================

  Future<List<Penjualan>> getPenjualan(String tenantID) async {
    try {
      final response = await dio.get(_pathPenjualan, queryParameters: {'tenantID': tenantID});
      final List rawList = unwrapData(response.data);
      return rawList.map((item) => Penjualan.fromJson(item)).toList();
    } catch (e) {
      // Jika 404 (Belum ada penjualan), return list kosong agar UI tidak error
      if (e is DioException && e.response?.statusCode == 404) {
        return [];
      }
      Log.e('AccountingService', 'getPenjualan Error', error: e);
      throw ServerException(_parseError(e, 'Gagal memuat Penjualan'));
    }
  }

  // --- GET BY ID (RETURN MODEL) ---
  Future<Penjualan> getPenjualanById(String id) async {
    try {
      // Backend controller getById tidak mewajibkan tenantID di query, tapi bagus untuk konsistensi
      final response = await dio.get('$_pathPenjualan/$id');
      return Penjualan.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException(_parseError(e, 'Gagal memuat detail penjualan'));
    }
  }

  // --- GET BY ID (RETURN MAP - UTK UI LAMA) ---
  // Digunakan oleh RiwayatSesiTab jika butuh akses data mentah (nama pelanggan populate, dll)
  Future<Map<String, dynamic>?> getPenjualanByIdSimple(String id) async {
    try {
      final response = await dio.get('$_pathPenjualan/$id');
      final data = unwrapData(response.data);
      if (data is Map<String, dynamic>) return data;
      return null;
    } catch (e) {
      return null; // Silent error untuk UI helper
    }
  }

  Future<Penjualan> createPenjualan(Penjualan penjualan) async {
    try {
      final data = penjualan.toJson();
      // Hapus ID jika null agar tidak dikirim ke backend
      data.removeWhere((key, value) => value == null);

      final response = await dio.post(_pathPenjualan, data: data);
      return Penjualan.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException(_parseError(e, 'Gagal membuat penjualan'));
    }
  }

  Future<Penjualan> updatePenjualan(Penjualan penjualan) async {
    if (penjualan.id == null) throw ServerException("ID Penjualan null");
    try {
      final data = penjualan.toJson();
      data.removeWhere((key, value) => value == null);

      final response = await dio.put('$_pathPenjualan/${penjualan.id}', data: data);
      return Penjualan.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException(_parseError(e, 'Gagal update penjualan'));
    }
  }

  Future<void> deletePenjualan(String id) async {
    try {
      await dio.delete('$_pathPenjualan/$id');
    } catch (e) {
      Log.e('AccountingService', 'deletePenjualan Error', error: e);
      throw ServerException(_parseError(e, 'Gagal menghapus Penjualan'));
    }
  }

  /// Void penjualan — menghapus record penjualan dari database.
  /// Backend hanya menerima statusPenjualan DRAFT/FINAL, tidak ada status VOID.
  /// Untuk "void" invoice, kita hapus record-nya via DELETE endpoint.
  Future<void> voidPenjualan(String id) async {
    try {
      await dio.delete('$_pathPenjualan/$id');
      Log.s('AccountingService', 'Penjualan $id berhasil dihapus (void)');
    } catch (e) {
      Log.e('AccountingService', 'voidPenjualan Error', error: e);
      throw ServerException(_parseError(e, 'Gagal void Penjualan'));
    }
  }

  // ===========================================================================
  // MODULE: PEMBELIAN
  // ===========================================================================

  Future<List<Pembelian>> getPembelian(String tenantID) async {
    try {
      final response = await dio.get(_pathPembelian, queryParameters: {'tenantID': tenantID});
      final List rawList = unwrapData(response.data);
      return rawList.map((item) => Pembelian.fromJson(item)).toList();
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 404) {
        return [];
      }
      Log.e('AccountingService', 'getPembelian Error', error: e);
      throw ServerException(_parseError(e, 'Gagal memuat Pembelian'));
    }
  }

  Future<Pembelian> createPembelian(Pembelian beli) async {
    try {
      final response = await dio.post(_pathPembelian, data: beli.toJson());

      final body = response.data;
      if (body is Map<String, dynamic> && body.containsKey('data')) {
        return Pembelian.fromJson(body['data']);
      }
      return Pembelian.fromJson(unwrapData(response.data));
    } catch (e) {
      Log.e('AccountingService', 'createPembelian Error', error: e);
      throw ServerException(_parseError(e, 'Gagal membuat Pembelian'));
    }
  }

  Future<Pembelian> updatePembelian(Pembelian beli) async {
    if (beli.id == null) throw ServerException("ID Pembelian tidak valid");
    try {
      final response = await dio.put('$_pathPembelian/${beli.id}', data: beli.toJson());

      final body = response.data;
      if (body is Map<String, dynamic> && body.containsKey('data')) {
        return Pembelian.fromJson(body['data']);
      }
      return Pembelian.fromJson(unwrapData(response.data));
    } catch (e) {
      Log.e('AccountingService', 'updatePembelian Error', error: e);
      throw ServerException(_parseError(e, 'Gagal memperbarui Pembelian'));
    }
  }

  Future<void> deletePembelian(String id) async {
    try {
      await dio.delete('$_pathPembelian/$id');
    } catch (e) {
      Log.e('AccountingService', 'deletePembelian Error', error: e);
      throw ServerException(_parseError(e, 'Gagal menghapus Pembelian'));
    }
  }

}