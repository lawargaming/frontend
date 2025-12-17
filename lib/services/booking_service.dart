import 'package:dio/dio.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';

// Import Models Baru
import 'package:produk_coba_coba/src/akses_booking/models/tipe_aset.dart';
import 'package:produk_coba_coba/src/akses_booking/models/tarif.dart';
import 'package:produk_coba_coba/src/akses_booking/models/aset.dart';
import 'package:produk_coba_coba/src/akses_booking/models/sesi_booking.dart';

class AsetBookingService extends BaseApiService {
  static const String _pathTipeAset = "/api/tipeaset";
  static const String _pathTarif = "/api/tarif";
  static const String _pathAset = "/api/aset";
  static const String _pathSesiBooking = "/api/sesibooking";

  // Note: _parseError sudah tidak diperlukan karena BaseApiService.dio.onError
  // sudah menangani parsing error dari backend secara global.
  // Kita cukup gunakan try-catch standar.

  // ===========================================================================
  // MODULE: TIPE ASET
  // ===========================================================================

  // [FILE: lib/services/booking_service.dart]

  Future<List<TipeAset>> getTipeAset(String tenantID) async {
    try {
      final response = await dio.get(_pathTipeAset, queryParameters: {'tenantID': tenantID});

      // Log respon mentah untuk debug
      // Log.i('BookingService', 'Raw TipeAset: ${response.data}');

      final List raw = unwrapData(response.data);

      return raw.map((e) {
        try {
          return TipeAset.fromJson(e);
        } catch (parseError) {
          // Log error spesifik per item jika gagal parsing
          print("🔥 Gagal parsing item TipeAset: $e\nError: $parseError");
          rethrow; // Lempar ulang agar masuk ke catch bawah
        }
      }).toList();

    } catch (e) {
      // Tampilkan error asli di console (JANGAN DITUTUPI)
      print("❌ CRITICAL ERROR getTipeAset: $e");

      // Tetap lempar ServerException tapi sertakan pesan aslinya
      throw ServerException('Gagal memuat tipe aset: $e');
    }
  }

  Future<TipeAset> createTipeAset(TipeAset tipe) async {
    try {
      final response = await dio.post(_pathTipeAset, data: tipe.toJson());
      return TipeAset.fromJson(unwrapData(response.data));
    } on DioException catch (e) {
      // Error message sudah diproses di BaseApiService, tinggal lempar ulang
      throw ServerException(e.message ?? 'Gagal membuat tipe aset');
    }
  }

  Future<TipeAset> updateTipeAset(TipeAset data) async {
    if (data.id == null) throw ServerException("ID Tipe Aset null");
    try {
      final response = await dio.put(
        '$_pathTipeAset/${data.id}',
        data: data.toJson(),
        // [FIX] Tambahkan queryParameters tenantID agar backend tidak menolak (400)
        queryParameters: {'tenantID': data.tenantID},
      );
      return TipeAset.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal update tipe aset');
    }
  }

  Future<void> deleteTipeAset(String id, String tenantID) async {
    try {
      await dio.delete('$_pathTipeAset/$id', queryParameters: {'tenantID': tenantID});
    } catch (e) {
      throw ServerException('Gagal menghapus tipe aset');
    }
  }

  // ===========================================================================
  // MODULE: TARIF (RULES ENGINE)
  // ===========================================================================

  Future<List<Tarif>> getTarif(String tenantID) async {
    try {
      final response = await dio.get(_pathTarif, queryParameters: {'tenantID': tenantID});
      final List raw = unwrapData(response.data);
      return raw.map((e) => Tarif.fromJson(e)).toList();
    } catch (e) {
      throw ServerException('Gagal memuat daftar tarif');
    }
  }

  Future<Tarif> createTarif(Tarif tarif) async {
    // Validasi Client-Side Sederhana sebelum kirim (Optional)
    if (tarif.jamMulai.isEmpty || tarif.jamSelesai.isEmpty) {
      throw ServerException("Jam operasional tarif wajib diisi (Format HH:mm)");
    }

    try {
      final response = await dio.post(_pathTarif, data: tarif.toJson());
      return Tarif.fromJson(unwrapData(response.data));
    } on DioException catch (e) {
      // Pesan error array dari 'tarifValidator.js' akan muncul rapi di sini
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
      return Tarif.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal update tarif');
    }
  }

  Future<void> deleteTarif(String id, String tenantID) async {
    try {
      await dio.delete('$_pathTarif/$id', queryParameters: {'tenantID': tenantID});
    } catch (e) {
      throw ServerException('Gagal menghapus tarif');
    }
  }

  // ===========================================================================
  // MODULE: ASET
  // ===========================================================================

  Future<List<Aset>> getAset(String tenantID) async {
    try {
      final response = await dio.get(_pathAset, queryParameters: {'tenantID': tenantID});
      final List raw = unwrapData(response.data);
      return raw.map((e) => Aset.fromJson(e)).toList();
    } catch (e) {
      throw ServerException('Gagal memuat aset');
    }
  }

  Future<Aset> createAset(Aset data) async {
    try {
      final response = await dio.post(_pathAset, data: data.toJson());
      return Aset.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal membuat aset');
    }
  }

  Future<Aset> updateAset(Aset data) async {
    try {
      // [FIX] Buat salinan Map dan HAPUS tenantID dari body
      // Backend mewajibkan tenantID di queryParams, tapi MELARANG di body saat update
      final Map<String, dynamic> payload = data.toJson();
      payload.remove('tenantID');

      final response = await dio.put(
          '$_pathAset/${data.id}',
          data: payload, // Kirim payload yang sudah bersih tanpa tenantID
          queryParameters: {'tenantID': data.tenantID} // TenantID tetap dikirim di sini (Query Params)
      );
      return Aset.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal update aset');
    }
  }

  Future<void> deleteAset(String id, String tenantID) async {
    try {
      await dio.delete('$_pathAset/$id', queryParameters: {'tenantID': tenantID});
    } catch (e) {
      throw ServerException('Gagal hapus aset');
    }
  }

  // ===========================================================================
  // MODULE: SESI BOOKING (CORE TRANSACTION)
  // ===========================================================================

  Future<List<SesiBooking>> getBooking(String tenantID) async {
    try {
      final response = await dio.get(_pathSesiBooking, queryParameters: {'tenantID': tenantID});
      final List rawList = unwrapData(response.data);
      return rawList.map((json) => SesiBooking.fromJson(json)).toList();
    } catch (e) {
      // Handle empty data gracefully
      if (e is DioException && e.response?.statusCode == 404) return [];
      throw ServerException('Gagal memuat data booking');
    }
  }

  Future<SesiBooking> createBooking(SesiBooking data) async {
    try {
      Log.i('BookingService', 'Creating Booking: ${data.waktuMulai} -> ${data.waktuSelesai}');

      final response = await dio.post(_pathSesiBooking, data: data.toJson());
      // Backend otomatis hitung durasi & biaya, lalu kembalikan object lengkap
      return SesiBooking.fromJson(unwrapData(response.data));
    } on DioException catch (e) {
      // Error seperti "Jadwal bentrok" atau "Tarif tidak valid" akan muncul disini
      throw ServerException(e.message ?? 'Gagal membuat booking');
    }
  }

  Future<SesiBooking> updateBooking(SesiBooking data) async {
    try {
      final response = await dio.put('$_pathSesiBooking/${data.id}', data: data.toJson());
      return SesiBooking.fromJson(unwrapData(response.data));
    } catch (e) {
      throw ServerException('Gagal update booking');
    }
  }

  Future<void> deleteBooking(String id) async {
    try {
      await dio.delete('$_pathSesiBooking/$id');
    } catch (e) {
      throw ServerException('Gagal hapus booking');
    }
  }
}