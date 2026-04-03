// [FILE: lib/services/pajak_service.dart]
// Service untuk fitur Pajak — CRUD Master Pajak + Assign/Unassign Produk + Simulasi Pajak Per Produk & Per Transaksi

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart';

// Models
import 'package:produk_coba_coba/src/pajak/models/pajak.dart';
import 'package:produk_coba_coba/src/pajak/models/produk_pajak.dart';

class PajakService extends BaseApiService {

  static const String _pathPajak = "/api/pajak";
  static const String _pathProdukPajak = "/api/produkpajak";

  // ===========================================================================
  // MODULE: MASTER PAJAK (CRUD)
  // ===========================================================================

  /// GET /api/pajak — Ambil semua pajak milik tenant
  Future<List<Pajak>> getAll(String tenantID) async {
    try {
      if (kDebugMode) print('📡 [PajakService] Fetching all pajak for tenant: $tenantID');

      final response = await dio.get(
        _pathPajak,
        queryParameters: {'tenantID': tenantID},
      );

      final List rawList = unwrapData(response.data);
      final result = rawList.map((json) => Pajak.fromJson(json)).toList();

      if (kDebugMode) print('✅ [PajakService] Loaded ${result.length} pajak');
      return result;
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? e.message;
      throw ServerException('Gagal memuat daftar pajak: $msg');
    } catch (e) {
      throw ServerException('Error tidak dikenal: $e');
    }
  }

  /// GET /api/pajak/:id — Ambil detail pajak by ID
  Future<Pajak> getById(String id) async {
    try {
      final response = await dio.get('$_pathPajak/$id');
      return Pajak.fromJson(unwrapData(response.data));
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Gagal memuat detail pajak';
      throw ServerException(msg);
    }
  }

  /// POST /api/pajak — Buat pajak baru
  Future<Pajak> create(Pajak pajak) async {
    try {
      if (kDebugMode) print('📝 [PajakService] Creating pajak: ${pajak.namaPajak}');

      final response = await dio.post(_pathPajak, data: pajak.toJson());
      final created = Pajak.fromJson(unwrapData(response.data));

      if (kDebugMode) print('✅ [PajakService] Pajak created: ${created.id}');
      return created;
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Gagal membuat pajak';
      throw ServerException(msg);
    }
  }

  /// PUT /api/pajak/:id — Update pajak
  Future<Pajak> update(Pajak pajak) async {
    try {
      if (kDebugMode) print('📝 [PajakService] Updating pajak: ${pajak.id}');

      final response = await dio.put(
        '$_pathPajak/${pajak.id}',
        data: pajak.toJson(),
      );
      return Pajak.fromJson(unwrapData(response.data));
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Gagal update pajak';
      throw ServerException(msg);
    }
  }

  /// DELETE /api/pajak/:id — Hapus pajak
  Future<void> delete(String id) async {
    try {
      if (kDebugMode) print('🗑️ [PajakService] Deleting pajak: $id');
      await dio.delete('$_pathPajak/$id');
      if (kDebugMode) print('✅ [PajakService] Pajak deleted');
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Gagal hapus pajak';
      throw ServerException(msg);
    }
  }

  /// PUT /api/pajak/:id — Toggle status aktif/non-aktif
  Future<Pajak> toggleStatus(String id, bool isActive) async {
    try {
      final response = await dio.put(
        '$_pathPajak/$id',
        data: {'statusPajak': isActive},
      );
      return Pajak.fromJson(unwrapData(response.data));
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Gagal toggle status pajak';
      throw ServerException(msg);
    }
  }

  // ===========================================================================
  // MODULE: PRODUK PAJAK (Assign / Unassign relasi)
  // ===========================================================================

  /// POST /api/produkpajak — Assign pajak ke produk
  Future<ProdukPajak> assignPajak({
    required String produkID,
    required String pajakID,
  }) async {
    try {
      if (kDebugMode) print('🔗 [PajakService] Assigning pajak $pajakID to produk $produkID');

      final response = await dio.post(
        _pathProdukPajak,
        data: {
          'produkID': produkID,
          'pajakID': pajakID,
        },
      );

      final result = ProdukPajak.fromJson(unwrapData(response.data));
      if (kDebugMode) print('✅ [PajakService] Assigned: ${result.namaPajak}');
      return result;
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Gagal assign pajak ke produk';
      throw ServerException(msg);
    }
  }

  /// GET /api/produkpajak/:produkID — Ambil daftar pajak yang terpasang di produk
  Future<List<ProdukPajak>> getPajakByProduk(String produkID) async {
    try {
      final response = await dio.get('$_pathProdukPajak/$produkID');
      final List rawList = unwrapData(response.data);
      return rawList.map((json) => ProdukPajak.fromJson(json)).toList();
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Gagal memuat pajak produk';
      throw ServerException(msg);
    }
  }

  /// DELETE /api/produkpajak/:id — Lepas pajak dari produk
  Future<void> unassignPajak(String id) async {
    try {
      if (kDebugMode) print('🔓 [PajakService] Unassigning produk-pajak: $id');
      await dio.delete('$_pathProdukPajak/$id');
      if (kDebugMode) print('✅ [PajakService] Unassigned');
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Gagal lepas pajak dari produk';
      throw ServerException(msg);
    }
  }

  // ===========================================================================
  // MODULE: SIMULASI PAJAK
  // ===========================================================================

  /// POST /api/pajak/simulasi-produk — Simulasi/preview kalkulasi pajak per produk
  /// Mengirim produkID + harga, backend menghitung pajak yang terpasang pada produk tersebut.
  /// Returns: { hargaAwal, totalPajak, grandTotal, rincian: [...] }
  Future<HasilPajakProduk> hitungPajakProduk({
    required String produkID,
    required double harga,
  }) async {
    try {
      if (kDebugMode) print('🧮 [PajakService] Simulasi pajak produk: $produkID @ Rp $harga');

      final response = await dio.post(
        '$_pathPajak/simulasi-produk',
        data: {
          'produkID': produkID,
          'harga': harga,
        },
      );

      final raw = unwrapData(response.data);
      final result = HasilPajakProduk.fromJson(raw);

      if (kDebugMode) {
        print('✅ [PajakService] SimulasiProduk: hargaAwal=${result.hargaAwal} | totalPajak=${result.totalPajak} | grandTotal=${result.grandTotal} | rincian=${result.rincian.length}');
      }
      return result;
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Gagal simulasi pajak produk';
      throw ServerException(msg);
    }
  }

  /// POST /api/pajak/simulasi-transaksi — Simulasi/preview kalkulasi pajak per transaksi
  /// Mengirim subtotal transaksi, backend mengambil 1 pajak transaksi aktif milik tenant
  /// dan menghitung hasilnya.
  /// Returns: { hargaAwal, totalPajak, grandTotal, rincian: [...] }
  Future<HasilPajakTransaksi> hitungPajakTransaksi({
    required double subtotal,
  }) async {
    try {
      if (kDebugMode) print('🧮 [PajakService] Simulasi pajak transaksi @ subtotal: Rp $subtotal');

      final response = await dio.post(
        '$_pathPajak/simulasi-transaksi',
        data: {
          'subtotal': subtotal,
        },
      );

      final raw = unwrapData(response.data);
      final result = HasilPajakTransaksi.fromJson(raw);

      if (kDebugMode) {
        print('✅ [PajakService] SimulasiTransaksi: hargaAwal=${result.hargaAwal} | totalPajak=${result.totalPajak} | grandTotal=${result.grandTotal}');
      }
      return result;
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Gagal simulasi pajak transaksi';
      throw ServerException(msg);
    }
  }
}

// =============================================================================
// MODELS: Hasil Simulasi Pajak
// =============================================================================

/// Hasil simulasi pajak per-produk dari backend (/api/pajak/simulasi-produk)
class HasilPajakProduk {
  final double hargaAwal;
  final double totalPajak;
  final double grandTotal;
  final List<RincianPajakProduk> rincian;

  const HasilPajakProduk({
    required this.hargaAwal,
    required this.totalPajak,
    required this.grandTotal,
    required this.rincian,
  });

  factory HasilPajakProduk.fromJson(Map<String, dynamic> json) {
    final rawRincian = json['rincian'] as List? ?? [];
    return HasilPajakProduk(
      hargaAwal: (json['hargaAwal'] as num?)?.toDouble() ?? 0,
      totalPajak: (json['totalPajak'] as num?)?.toDouble() ?? 0,
      grandTotal: (json['grandTotal'] as num?)?.toDouble() ?? 0,
      rincian: rawRincian.map((r) => RincianPajakProduk.fromJson(r)).toList(),
    );
  }

  bool get adaPajak => rincian.isNotEmpty;
}

/// Rincian tiap pajak dalam hasil simulasi produk
class RincianPajakProduk {
  final String? id;
  final String namaPajak;
  final double tarifPajak;
  final double jumlah;
  final String model; // 'Inclusive' | 'Exclusive' | 'Compound'

  const RincianPajakProduk({
    this.id,
    required this.namaPajak,
    required this.tarifPajak,
    required this.jumlah,
    required this.model,
  });

  factory RincianPajakProduk.fromJson(Map<String, dynamic> json) {
    return RincianPajakProduk(
      id: json['_id'] as String?,
      namaPajak: json['namaPajak'] as String? ?? '',
      tarifPajak: (json['tarifPajak'] as num?)?.toDouble() ?? 0,
      jumlah: (json['jumlah'] as num?)?.toDouble() ?? 0,
      model: json['model'] as String? ?? 'Exclusive',
    );
  }

  String get tarifLabel => '${tarifPajak.toStringAsFixed(tarifPajak.truncateToDouble() == tarifPajak ? 0 : 1)}%';
}

// =============================================================================

/// Hasil simulasi pajak per-transaksi dari backend (/api/pajak/simulasi-transaksi)
class HasilPajakTransaksi {
  final double hargaAwal;   // subtotal yang dikirim
  final double totalPajak;
  final double grandTotal;
  final List<RincianPajakTransaksi> rincian;

  const HasilPajakTransaksi({
    required this.hargaAwal,
    required this.totalPajak,
    required this.grandTotal,
    required this.rincian,
  });

  factory HasilPajakTransaksi.fromJson(Map<String, dynamic> json) {
    final rawRincian = json['rincian'] as List? ?? [];
    return HasilPajakTransaksi(
      hargaAwal: (json['hargaAwal'] as num?)?.toDouble() ?? 0,
      totalPajak: (json['totalPajak'] as num?)?.toDouble() ?? 0,
      grandTotal: (json['grandTotal'] as num?)?.toDouble() ?? 0,
      rincian: rawRincian.map((r) => RincianPajakTransaksi.fromJson(r)).toList(),
    );
  }

  /// true jika ada pajak transaksi yang aktif untuk tenant ini
  bool get adaPajakTransaksi => rincian.isNotEmpty;
}

/// Rincian pajak dalam hasil simulasi transaksi
class RincianPajakTransaksi {
  final String? id;
  final String namaPajak;
  final double tarifPajak;
  final double jumlah;
  final String model; // 'Inclusive' | 'Exclusive' | 'Compound'

  const RincianPajakTransaksi({
    this.id,
    required this.namaPajak,
    required this.tarifPajak,
    required this.jumlah,
    required this.model,
  });

  factory RincianPajakTransaksi.fromJson(Map<String, dynamic> json) {
    return RincianPajakTransaksi(
      id: json['_id'] as String?,
      namaPajak: json['namaPajak'] as String? ?? '',
      tarifPajak: (json['tarifPajak'] as num?)?.toDouble() ?? 0,
      jumlah: (json['jumlah'] as num?)?.toDouble() ?? 0,
      model: json['model'] as String? ?? 'Exclusive',
    );
  }

  String get tarifLabel => '${tarifPajak.toStringAsFixed(tarifPajak.truncateToDouble() == tarifPajak ? 0 : 1)}%';
}
