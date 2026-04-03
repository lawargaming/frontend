// [FILE: lib/services/pembayaran_service.dart]
import 'package:dio/dio.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart';
import 'package:produk_coba_coba/src/akuntansi/models/metode_pembayaran.dart';
import 'package:produk_coba_coba/src/akuntansi/models/pembayaran.dart';

class PembayaranService extends BaseApiService {
  static const String _pathMetode = '/api/metodePembayaran';
  static const String _pathPembayaran = '/api/pembayaran';

  // ===========================================================================
  // PEMBAYARAN LIST (GET ALL)
  // ===========================================================================

  /// Fetches all payment records for a given tenant.
  Future<List<Pembayaran>> getPembayaran(String tenantId) async {
    try {
      Log.i('PembayaranService', 'Fetching pembayaran list for tenant: $tenantId');
      final response = await dio.get(
        _pathPembayaran,
        queryParameters: {'tenantID': tenantId},
      );

      if (response.statusCode == 200 && response.data != null) {
        final rawList = unwrapData(response.data);
        if (rawList is List) {
          final parsed = rawList
              .map((e) => Pembayaran.fromJson(e as Map<String, dynamic>))
              .toList();
          Log.i('PembayaranService', 'Loaded ${parsed.length} pembayaran records');
          return parsed;
        }
      }
      return [];
    } on DioException catch (e) {
      Log.e('PembayaranService', 'DioException getPembayaran', error: e);
      throw Exception(e.message ?? 'Gagal memuat riwayat pembayaran');
    } catch (e) {
      Log.e('PembayaranService', 'Unexpected Error getPembayaran', error: e);
      rethrow;
    }
  }

  // ===========================================================================
  // METODE PEMBAYARAN
  // ===========================================================================

  /// Fetches all active payment methods for a given tenant.
  Future<List<MetodePembayaran>> getMetodePembayaran(String tenantId) async {
    try {
      Log.i('PembayaranService', 'Fetching metode pembayaran for tenant: $tenantId');

      final response = await dio.get(
        _pathMetode,
        queryParameters: {'tenantID': tenantId},
      );

      if (response.statusCode == 200 && response.data != null) {
        final rawList = unwrapData(response.data);
        if (rawList is List) {
          final parsed = rawList
              .map((e) => MetodePembayaran.fromJson(e as Map<String, dynamic>))
              .where((m) => m.isActive)
              .toList();
          Log.i('PembayaranService', 'Loaded ${parsed.length} active metode pembayaran');
          return parsed;
        }
      }
      return [];
    } on DioException catch (e) {
      Log.e('PembayaranService', 'DioException getMetodePembayaran', error: e);
      final msg = e.message ?? e.error?.toString() ?? 'Gagal memuat metode pembayaran';
      throw Exception(msg);
    } catch (e) {
      Log.e('PembayaranService', 'Unexpected Error getMetodePembayaran', error: e);
      rethrow;
    }
  }

  /// Creates a new payment method (metode pembayaran) for a tenant.
  /// Required: namaPembayaran, kategori ('tunai' | 'non-tunai'), tenantID, akunKasID.
  Future<MetodePembayaran> createMetodePembayaran({
    required String namaPembayaran,
    required String kategori,
    required String tenantID,
    required String akunKasID,
  }) async {
    try {
      Log.i('PembayaranService', 'Creating metode pembayaran: $namaPembayaran ($kategori)');

      final payload = <String, dynamic>{
        'namaPembayaran': namaPembayaran.trim(),
        'kategori': kategori,
        'tenantID': tenantID,
        'akunKasID': akunKasID,
        'isAutomated': false,
        'isActive': true,
      };

      final response = await dio.post(_pathMetode, data: payload);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data != null) {
        final created = MetodePembayaran.fromJson(
          unwrapData(response.data) as Map<String, dynamic>,
        );
        Log.s('PembayaranService', 'Metode pembayaran created: ${created.id}');
        return created;
      }

      throw Exception('Respon server tidak valid saat membuat metode pembayaran');
    } on DioException catch (e) {
      Log.e('PembayaranService', 'DioException createMetodePembayaran', error: e);
      throw Exception(e.message ?? 'Gagal membuat metode pembayaran');
    } catch (e) {
      Log.e('PembayaranService', 'Unexpected Error createMetodePembayaran', error: e);
      rethrow;
    }
  }
  /// Deletes a payment method by its ID.
  Future<void> deleteMetodePembayaran(String id) async {
    try {
      Log.i('PembayaranService', 'Deleting metode pembayaran: $id');
      await dio.delete('$_pathMetode/$id');
      Log.s('PembayaranService', 'Metode pembayaran deleted: $id');
    } on DioException catch (e) {
      Log.e('PembayaranService', 'DioException deleteMetodePembayaran', error: e);
      throw Exception(e.message ?? 'Gagal menghapus metode pembayaran');
    } catch (e) {
      Log.e('PembayaranService', 'Unexpected Error deleteMetodePembayaran', error: e);
      rethrow;
    }
  }


  // ===========================================================================
  // PEMBAYARAN
  // ===========================================================================

  /// Mencatat pembayaran baru terhadap invoice (penjualan).
  ///
  /// Backend wajib menerima `akunKasID` untuk semua pembayaran (validator line 52).
  /// Jika metode pembayaran non-automated → status otomatis PAID oleh backend.
  /// Jika metode pembayaran automated → status otomatis PENDING.
  Future<Pembayaran> createPembayaran({
    required String penjualanID,
    required String metodePembayaranID,
    required String akunKasID,
    required double jumlahBayar,
    String? catatan,
    DateTime? tanggalBayar,
  }) async {
    try {
      Log.i(
        'PembayaranService',
        'Creating pembayaran for penjualan: $penjualanID  |  Amount: $jumlahBayar  |  AkunKas: $akunKasID',
      );

      final payload = <String, dynamic>{
        'penjualanID': penjualanID,
        'metodePembayaranID': metodePembayaranID,
        'akunKasID': akunKasID,
        'jumlahBayar': jumlahBayar,
      };

      if (catatan != null && catatan.isNotEmpty) {
        payload['catatan'] = catatan;
      }
      if (tanggalBayar != null) {
        payload['tanggalBayar'] = tanggalBayar.toUtc().toIso8601String();
      }

      final response = await dio.post(_pathPembayaran, data: payload);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data != null) {
        // Backend bisa return { errors: [...] } untuk validasi gagal (status 200 tapi ada error logis)
        final responseData = response.data;
        if (responseData is Map && responseData.containsKey('errors')) {
          final errors = responseData['errors'];
          final msg = errors is List ? errors.join('\n') : errors.toString();
          throw ServerException(msg);
        }

        final record = Pembayaran.fromJson(
          unwrapData(responseData) as Map<String, dynamic>,
        );
        Log.s('PembayaranService', 'Pembayaran created: ${record.id}');
        return record;
      }

      throw ServerException('Respon server tidak valid saat membuat pembayaran');
    } on DioException catch (e) {
      Log.e('PembayaranService', 'DioException createPembayaran', error: e);
      // Backend controller returns: { errors: [...] } pada status 400
      final msg = _extractBackendErrors(e);
      throw ServerException(msg);
    } on ServerException {
      rethrow;
    } catch (e) {
      Log.e('PembayaranService', 'Unexpected Error createPembayaran', error: e);
      rethrow;
    }
  }

  // ===========================================================================
  // DELETE PEMBAYARAN (void satu record pembayaran)
  // ===========================================================================

  /// Menghapus satu record pembayaran.
  /// Backend otomatis:
  ///   1. Rollback AkunKas.saldo -= jumlahBayar
  ///   2. _syncPenjualan → invoice kembali ke UNPAID jika tidak ada pembayaran lain
  Future<void> deletePembayaran(String pembayaranID) async {
    try {
      Log.i('PembayaranService', 'Deleting pembayaran: $pembayaranID');
      await dio.delete('$_pathPembayaran/$pembayaranID');
      Log.s('PembayaranService', 'Pembayaran $pembayaranID berhasil dihapus');
    } on DioException catch (e) {
      Log.e('PembayaranService', 'DioException deletePembayaran', error: e);
      final msg = _extractBackendErrors(e);
      throw ServerException(msg);
    } catch (e) {
      Log.e('PembayaranService', 'Unexpected Error deletePembayaran', error: e);
      rethrow;
    }
  }

  // ===========================================================================
  // INTERNAL: Extract error messages dari backend
  // ===========================================================================

  /// Backend pembayaran mengembalikan format:
  /// `{ errors: [\"msg1\", \"msg2\"] }` (controller line 80)
  /// `{ message: \"...\" }` (http-errors)
  ///
  /// Fungsi ini mengekstrak pesan yang berguna dari semua format tersebut.
  String _extractBackendErrors(DioException e) {
    final data = e.response?.data;
    if (data == null) {
      return e.message ?? 'Terjadi kesalahan saat menghubungi server';
    }

    if (data is Map) {
      // Format 1: { errors: ["msg1", "msg2"] }
      if (data.containsKey('errors')) {
        final errors = data['errors'];
        if (errors is List && errors.isNotEmpty) {
          return errors.map((e) => e.toString()).join('\n');
        }
        return errors?.toString() ?? 'Validasi gagal';
      }

      // Format 2: { message: "..." } (dari http-errors / createError)
      if (data.containsKey('message')) {
        return data['message']?.toString() ?? 'Terjadi kesalahan';
      }
    }

    return data.toString();
  }
}
