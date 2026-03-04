import 'package:dio/dio.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';

// Import Models Baru
import 'package:produk_coba_coba/src/akses_booking/models/tipe_aset.dart';
import 'package:produk_coba_coba/src/akses_booking/models/tarif.dart';
import 'package:produk_coba_coba/src/akses_booking/models/aset.dart';
import 'package:produk_coba_coba/src/akses_booking/models/sesi_booking.dart';
import 'package:flutter/foundation.dart'; // [NEW] For compute() Isolate

// --- ISOLATE PARSERS (Must be top-level functions) ---
List<SesiBooking> _parseBookingJsonList(List dynamicList) => dynamicList.map((json) => SesiBooking.fromJson(json)).toList();
List<TipeAset> _parseTipeAsetJsonList(List dynamicList) => dynamicList.map((json) => TipeAset.fromJson(json)).toList();
List<Tarif> _parseTarifJsonList(List dynamicList) => dynamicList.map((json) => Tarif.fromJson(json)).toList();
List<Aset> _parseAsetJsonList(List dynamicList) => dynamicList.map((json) => Aset.fromJson(json)).toList();

class AsetBookingService extends BaseApiService {
  static const String _pathTipeAset = "/api/tipeaset";
  static const String _pathTarif = "/api/tarif";
  static const String _pathAset = "/api/aset";
  static const String _pathSesiBooking = "/api/sesibooking";

  // --- IN-MEMORY CACHE (Frontend Memoization) ---
  // Mencegah tembakan API berulang saat user pindah-pindah tab untuk data statis
  List<TipeAset>? _cachedTipeAset;
  List<Tarif>? _cachedTarif;
  List<Aset>? _cachedAset;
  
  // Instance CancelToken untuk menggagalkan request booking ganda
  CancelToken? _bookingReqToken;

  // ===========================================================================
  // MODULE: TIPE ASET
  // ===========================================================================

  // [FILE: lib/services/booking_service.dart]

  Future<List<TipeAset>> getTipeAset(String tenantID) async {
    // 1. Cek Cache (0 ms)
    if (_cachedTipeAset != null) return _cachedTipeAset!;
    
    try {
      final response = await dio.get(_pathTipeAset, queryParameters: {'tenantID': tenantID});
      final List raw = unwrapData(response.data);
      
      // 2. Lempar kalkulasi berat parsing Json array ke Background Isolate
      _cachedTipeAset = await compute(_parseTipeAsetJsonList, raw);
      return _cachedTipeAset!;
    } catch (e) {
      print("❌ CRITICAL ERROR getTipeAset: $e");
      throw ServerException('Gagal memuat tipe aset: $e');
    }
  }

  Future<TipeAset> createTipeAset(TipeAset tipe) async {
    try {
      final response = await dio.post(_pathTipeAset, data: tipe.toJson());
      _cachedTipeAset = null; // Invalidate cache
      return TipeAset.fromJson(unwrapData(response.data));
    } on DioException catch (e) {
      throw ServerException(e.message ?? 'Gagal membuat tipe aset');
    }
  }

  Future<TipeAset> updateTipeAset(TipeAset data) async {
    if (data.id == null) throw ServerException("ID Tipe Aset null");
    try {
      final response = await dio.put(
        '$_pathTipeAset/${data.id}',
        data: data.toJson(),
        queryParameters: {'tenantID': data.tenantID},
      );
      _cachedTipeAset = null; // Invalidate cache
      return TipeAset.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal update tipe aset');
    }
  }

  Future<void> deleteTipeAset(String id, String tenantID) async {
    try {
      await dio.delete('$_pathTipeAset/$id', queryParameters: {'tenantID': tenantID});
      _cachedTipeAset = null; // Invalidate cache
    } catch (e) {
      throw ServerException('Gagal menghapus tipe aset');
    }
  }

  // ===========================================================================
  // MODULE: TARIF (RULES ENGINE)
  // ===========================================================================

  Future<List<Tarif>> getTarif(String tenantID) async {
    if (_cachedTarif != null) return _cachedTarif!;
    
    try {
      final response = await dio.get(_pathTarif, queryParameters: {'tenantID': tenantID});
      final List raw = unwrapData(response.data);
      _cachedTarif = await compute(_parseTarifJsonList, raw);
      return _cachedTarif!;
    } catch (e) {
      throw ServerException('Gagal memuat daftar tarif');
    }
  }

  Future<Tarif> createTarif(Tarif tarif) async {
    if (tarif.jamMulai.isEmpty || tarif.jamSelesai.isEmpty) {
      throw ServerException("Jam operasional tarif wajib diisi (Format HH:mm)");
    }
    try {
      final response = await dio.post(_pathTarif, data: tarif.toJson());
      _cachedTarif = null; // Invalidate cache
      return Tarif.fromJson(unwrapData(response.data));
    } on DioException catch (e) {
      throw ServerException(e.message ?? 'Gagal membuat tarif');
    }
  }

  Future<Tarif> updateTarif(Tarif tarif) async {
    try {
      final response = await dio.put(
        '$_pathTarif/${tarif.id}',
        data: tarif.toJson(),
        queryParameters: {'tenantID': tarif.tenantID},
      );
      _cachedTarif = null; // Invalidate cache
      return Tarif.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal update tarif');
    }
  }

  Future<void> deleteTarif(String id, String tenantID) async {
    try {
      await dio.delete('$_pathTarif/$id', queryParameters: {'tenantID': tenantID});
      _cachedTarif = null; // Invalidate cache
    } catch (e) {
      throw ServerException('Gagal menghapus tarif');
    }
  }

  // ===========================================================================
  // MODULE: ASET
  // ===========================================================================

  Future<List<Aset>> getAset(String tenantID) async {
    if (_cachedAset != null) return _cachedAset!;
    
    try {
      final response = await dio.get(_pathAset, queryParameters: {'tenantID': tenantID});
      final List raw = unwrapData(response.data);
      _cachedAset = await compute(_parseAsetJsonList, raw);
      return _cachedAset!;
    } catch (e) {
      throw ServerException('Gagal memuat aset');
    }
  }

  Future<Aset> createAset(Aset data) async {
    try {
      final response = await dio.post(_pathAset, data: data.toJson());
      _cachedAset = null; // Invalidate cache
      return Aset.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal membuat aset');
    }
  }

  Future<Aset> updateAset(Aset data) async {
    try {
      final Map<String, dynamic> payload = data.toJson();
      payload.remove('tenantID');

      final response = await dio.put(
          '$_pathAset/${data.id}',
          data: payload,
          queryParameters: {'tenantID': data.tenantID}
      );
      _cachedAset = null; // Invalidate cache
      return Aset.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal update aset');
    }
  }

  Future<void> deleteAset(String id, String tenantID) async {
    try {
      await dio.delete('$_pathAset/$id', queryParameters: {'tenantID': tenantID});
      _cachedAset = null; // Invalidate cache
    } catch (e) {
      throw ServerException('Gagal hapus aset');
    }
  }

  // ===========================================================================
  // MODULE: SESI BOOKING (CORE TRANSACTION)
  // ===========================================================================

  Future<List<SesiBooking>> getBooking(String tenantID, {DateTime? date}) async {
    Log.i('BookingService', 'START getBooking | Tenant: $tenantID | Date: $date');
    
    // 3. Batalkan request sebelumnya yang masih berjalan (Cancellation Token)
    if (_bookingReqToken != null && !_bookingReqToken!.isCancelled) {
      _bookingReqToken!.cancel('Request dibatalkan karena tab/tanggal diganti dengan cepat.');
    }
    _bookingReqToken = CancelToken();

    try {
      final params = <String, dynamic>{'tenantID': tenantID};
      if (date != null) {
        params['tanggal'] = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      }
      Log.d('BookingService', 'getBooking Params: $params');
      final response = await dio.get(
        _pathSesiBooking, 
        queryParameters: params,
        cancelToken: _bookingReqToken, // Inject cancel token
      );
      final List rawList = unwrapData(response.data);
      Log.d('BookingService', 'getBooking Response Success. Items count: ${rawList.length}');
      
      // Enterprise Pattern: Pindahkan kalkulasi parsing JSON berat ke Isolate 
      final results = await compute(_parseBookingJsonList, rawList);
      Log.i('BookingService', 'END getBooking | Parsed ${results.length} SesiBooking successfully.');
      return results;
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) {
        Log.w('BookingService', 'getBooking CANCELLED secara preemptif, hemat memori.');
        throw ServerException('cancelled');
      }
      // Handle empty data gracefully
      if (e is DioException && e.response?.statusCode == 404) {
        Log.w('BookingService', 'getBooking 404: Tidak ada data (Normal untuk list kosong)');
        return [];
      }
      Log.e('BookingService', 'getBooking ERROR', error: e);
      throw ServerException('Gagal memuat data booking');
    }
  }

  Future<SesiBooking> createBooking(SesiBooking data) async {
    Log.i('BookingService', 'START createBooking');
    try {
      Log.d('BookingService', 'createBooking Payload: ${data.toJson()}');
      final response = await dio.post(_pathSesiBooking, data: data.toJson());
      Log.d('BookingService', 'createBooking API Response: ${response.data}');
      // Backend otomatis hitung durasi & biaya, lalu kembalikan object lengkap
      final result = SesiBooking.fromJson(unwrapData(response.data));
      Log.i('BookingService', 'END createBooking | Success ID: ${result.id}');
      return result;
    } on DioException catch (e) {
      Log.e('BookingService', 'createBooking DIO ERROR: ${e.response?.data}', error: e);
      // Error seperti "Jadwal bentrok" atau "Tarif tidak valid" akan muncul disini
      throw ServerException(e.message ?? 'Gagal membuat booking');
    } catch (e) {
       Log.e('BookingService', 'createBooking UNKNOWN ERROR', error: e);
       throw ServerException('Terjadi kesalahan tidak dikenal saat membuat booking');
    }
  }

  Future<SesiBooking> updateBooking(SesiBooking data) async {
    Log.i('BookingService', 'START updateBooking | ID: ${data.id}');
    try {
      Log.d('BookingService', 'updateBooking Payload: ${data.toJson()}');
      final response = await dio.put('$_pathSesiBooking/${data.id}', data: data.toJson());
      Log.d('BookingService', 'updateBooking API Response: ${response.data}');
      final result = SesiBooking.fromJson(unwrapData(response.data));
      Log.i('BookingService', 'END updateBooking | Success ID: ${result.id}');
      return result;
    } catch (e) {
      Log.e('BookingService', 'updateBooking ERROR', error: e);
      throw ServerException('Gagal update booking');
    }
  }

  Future<void> deleteBooking(String id) async {
    Log.i('BookingService', 'START deleteBooking | ID: $id');
    try {
      await dio.delete('$_pathSesiBooking/$id');
      Log.i('BookingService', 'END deleteBooking | Success ID: $id');
    } catch (e) {
      Log.e('BookingService', 'deleteBooking ERROR', error: e);
      throw ServerException('Gagal hapus booking');
    }
  }
}