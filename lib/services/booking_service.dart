// [FILE: lib/services/booking_service.dart]

import 'package:dio/dio.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart'; // Custom Exception
import 'package:produk_coba_coba/src/core/utils/logger.dart'; // Logger

// Import Models
import 'package:produk_coba_coba/src/akses_booking/models/tipe_aset.dart';
import 'package:produk_coba_coba/src/akses_booking/models/tarif.dart';
import 'package:produk_coba_coba/src/akses_booking/models/aset.dart';
import 'package:produk_coba_coba/src/akses_booking/models/sesi_booking.dart';

class AsetBookingService extends BaseApiService {
  // Endpoints sesuai server.js
  static const String _pathTipeAset = "/api/tipeaset";
  static const String _pathTarif = "/api/tarif";
  static const String _pathAset = "/api/aset";
  static const String _pathSesiBooking = "/api/sesibooking";

  // --- HELPER: PARSING ERROR DARI BACKEND ---
  String _parseError(Object e, String defaultMessage) {
    if (e is DioException) {
      if (e.response?.data != null) {
        final data = e.response?.data;
        // Backend sering kirim { "message": "..." }
        if (data is Map<String, dynamic> && data.containsKey('message')) {
          return data['message'];
        }
        if (data is String) {
          return data.length > 100 ? "$defaultMessage (Server Error)" : data;
        }
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return "Koneksi Timeout. Periksa internet atau server.";
      }
      return "$defaultMessage. (${e.response?.statusCode ?? '-'})";
    }
    return "$defaultMessage: $e";
  }

  // ===========================================================================
  // MODULE: TIPE ASET
  // ===========================================================================

  Future<List<TipeAset>> getTipeAset(String tenantID) async {
    try {
      final response = await dio.get(_pathTipeAset, queryParameters: {'tenantID': tenantID});
      final List rawList = unwrapData(response.data);
      return rawList.map((json) => TipeAset.fromJson(json)).toList();
    } catch (e) {
      final msg = _parseError(e, 'Gagal memuat Tipe Aset');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  Future<TipeAset> createTipeAset(TipeAset data) async {
    try {
      final response = await dio.post(_pathTipeAset, data: data.toJson());
      final body = response.data;
      if (body is Map<String, dynamic> && body.containsKey('data')) {
        return TipeAset.fromJson(body['data']);
      }
      return TipeAset.fromJson(unwrapData(response.data));
    } catch (e) {
      final msg = _parseError(e, 'Gagal membuat Tipe Aset');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  Future<TipeAset> updateTipeAset(TipeAset data) async {
    if (data.id == null) throw ServerException("ID Tipe Aset tidak valid (null)");
    try {
      final response = await dio.put('$_pathTipeAset/${data.id}', data: data.toJson());
      final responseData = response.data;
      if (responseData is Map<String, dynamic> && responseData.containsKey('data')) {
        return TipeAset.fromJson(responseData['data']);
      }
      return TipeAset.fromJson(unwrapData(response.data));
    } catch (e) {
      final msg = _parseError(e, 'Gagal memperbarui Tipe Aset');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  Future<void> deleteTipeAset(String id, String tenantID) async {
    try {
      // Backend pakai req.query -> queryParameters
      await dio.delete('$_pathTipeAset/$id', queryParameters: {'tenantID': tenantID});
    } catch (e) {
      final msg = _parseError(e, 'Gagal menghapus Tipe Aset');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  // ===========================================================================
  // MODULE: TARIF
  // ===========================================================================

  Future<List<Tarif>> getTarif(String tenantID) async {
    try {
      final response = await dio.get(_pathTarif, queryParameters: {'tenantID': tenantID});
      final List rawList = unwrapData(response.data);
      return rawList.map((json) => Tarif.fromJson(json)).toList();
    } catch (e) {
      final msg = _parseError(e, 'Gagal memuat Tarif');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  Future<Tarif> createTarif(Tarif data) async {
    try {
      final response = await dio.post(_pathTarif, data: data.toJson());
      final responseData = response.data;
      if (responseData is Map<String, dynamic> && responseData.containsKey('data')) {
        return Tarif.fromJson(responseData['data']);
      }
      return Tarif.fromJson(unwrapData(response.data));
    } catch (e) {
      final msg = _parseError(e, 'Gagal membuat Tarif');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  Future<Tarif> updateTarif(Tarif data) async {
    if (data.id == null || data.tenantID == null) throw ServerException("ID/TenantID Tarif tidak valid");
    try {
      final response = await dio.put(
          '$_pathTarif/${data.id}',
          data: data.toJson(),
          queryParameters: {'tenantID': data.tenantID}
      );

      final responseData = response.data;
      if (responseData is Map<String, dynamic> && responseData.containsKey('data')) {
        return Tarif.fromJson(responseData['data']);
      }
      return Tarif.fromJson(unwrapData(response.data));
    } catch (e) {
      final msg = _parseError(e, 'Gagal memperbarui Tarif');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  Future<void> deleteTarif(String id, String tenantID) async {
    try {
      // Backend pakai req.query -> queryParameters
      await dio.delete(
          '$_pathTarif/$id',
          queryParameters: {'tenantID': tenantID}
      );
    } catch (e) {
      final msg = _parseError(e, 'Gagal menghapus Tarif');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  // ===========================================================================
  // MODULE: ASET
  // ===========================================================================

  Future<List<Aset>> getAset(String tenantID) async {
    try {
      final response = await dio.get(_pathAset, queryParameters: {'tenantID': tenantID});
      final List rawList = unwrapData(response.data);
      return rawList.map((json) => Aset.fromJson(json)).toList();
    } catch (e) {
      final msg = _parseError(e, 'Gagal memuat Aset');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  Future<Aset> createAset(Aset data) async {
    try {
      final response = await dio.post(_pathAset, data: data.toJson());
      return Aset.fromJson(unwrapData(response.data));
    } catch (e) {
      final msg = _parseError(e, 'Gagal membuat Aset');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  Future<Aset> updateAset(Aset data) async {
    if (data.id == null) throw ServerException("ID Aset tidak valid");
    try {
      final response = await dio.put('$_pathAset/${data.id}', data: data.toJson());
      return Aset.fromJson(unwrapData(response.data));
    } catch (e) {
      final msg = _parseError(e, 'Gagal memperbarui Aset');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  Future<void> deleteAset(String id) async {
    try {
      // Periksa backend Anda untuk deleteAset. Biasanya konsisten req.query
      // tapi ada kalanya req.body. Kita gunakan queryParameters (Safe default for GET/DELETE params)
      // Jika error 400 lagi, ubah ke data: {'tenantID': ...} khusus aset.
      // Tapi dari pola sebelumnya, sepertinya backend Anda konsisten pakai req.query.
      await dio.delete('$_pathAset/$id');
    } catch (e) {
      final msg = _parseError(e, 'Gagal menghapus Aset');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  // ===========================================================================
  // MODULE: SESI BOOKING
  // ===========================================================================

  Future<List<SesiBooking>> getBooking(String tenantID) async {
    try {
      final response = await dio.get(
          _pathSesiBooking,
          queryParameters: {'tenantID': tenantID}
      );

      final List rawList = unwrapData(response.data);
      return rawList.map((json) => SesiBooking.fromJson(json)).toList();
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 404) {
        return [];
      }
      final msg = _parseError(e, 'Gagal memuat Booking');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  Future<SesiBooking> createBooking(SesiBooking data) async {
    try {
      final response = await dio.post(_pathSesiBooking, data: data.toJson());
      return SesiBooking.fromJson(unwrapData(response.data));
    } catch (e) {
      final msg = _parseError(e, 'Gagal membuat Booking');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  Future<SesiBooking> updateBooking(SesiBooking data) async {
    if (data.id == null) throw ServerException("ID Booking tidak valid");
    try {
      final response = await dio.put('$_pathSesiBooking/${data.id}', data: data.toJson());
      return SesiBooking.fromJson(unwrapData(response.data));
    } catch (e) {
      final msg = _parseError(e, 'Gagal memperbarui Booking');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }

  Future<void> deleteBooking(String id) async {
    try {
      await dio.delete('$_pathSesiBooking/$id');
    } catch (e) {
      final msg = _parseError(e, 'Gagal menghapus Booking');
      Log.e('BookingService', msg);
      throw ServerException(msg);
    }
  }
}