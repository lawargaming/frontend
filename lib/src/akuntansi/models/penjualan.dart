// Manual fromJson/toJson - no .g.dart needed
import 'item_penjualan.dart';

// ─── SHARED HELPERS ────────────────────────────────────────────────────
String? _idFromJson(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

List<Map<String, dynamic>> _parsePajakTransaksi(dynamic v) {
  if (v is List) {
    return v.map((e) {
      if (e is Map<String, dynamic>) return e;
      return <String, dynamic>{};
    }).where((m) => m.isNotEmpty).toList();
  }
  return [];
}

DateTime? _dateFromJson(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString());
}

double _numToDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

Map<String, dynamic>? _populatedObjFromJson(dynamic v) {
  if (v is Map<String, dynamic>) return v;
  return null;
}

// ─── MODEL ────────────────────────────────────────────────────────────
class Penjualan {
  String? id;
  final String? tenantID;
  final String? noReferensi;
  final Map<String, dynamic>? dataPengguna;
  final Map<String, dynamic>? dataPelanggan;
  final String? pelangganID;
  final String jenisTransaksi;
  final String jenisPenjualan;
  final DateTime? tanggalTransaksi;
  final DateTime? jatuhTempo;
  final String statusPenjualan;
  final String statusBayar;
  final List<ItemPenjualan> itemPenjualan;
  final double totalHargaProduk;
  final double jumlahDiskonTransaksi;
  final double jumlahPajakTransaksi;
  final List<Map<String, dynamic>> pajakTransaksi; // Tax breakdown from backend
  final double totalTagihan;
  final double totalDibayar;
  final double sisaTagihan;
  final String keterangan;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Penjualan({
    this.id,
    this.tenantID,
    this.noReferensi,
    this.dataPengguna,
    this.dataPelanggan,
    this.pelangganID,
    this.jenisTransaksi = 'POS',
    this.jenisPenjualan = 'dine-in',
    this.tanggalTransaksi,
    this.jatuhTempo,
    this.statusPenjualan = 'DRAFT',
    this.statusBayar = 'UNPAID',
    this.itemPenjualan = const [],
    this.totalHargaProduk = 0,
    this.jumlahDiskonTransaksi = 0,
    this.jumlahPajakTransaksi = 0,
    this.pajakTransaksi = const [],
    this.totalTagihan = 0,
    this.totalDibayar = 0,
    this.sisaTagihan = 0,
    this.keterangan = '',
    this.createdAt,
    this.updatedAt,
  });

  // ── Convenience getters ──────────────────────────────────────────────
  String? get namaPelanggan => dataPelanggan?['namaPelanggan'] as String?;
  String get tipePelanggan => dataPelanggan?['tipePelanggan'] as String? ?? '';
  String get namaPengguna => dataPengguna?['nama'] as String? ?? '-';
  String? get resolvedPelangganID {
    if (pelangganID != null) return pelangganID;
    return dataPelanggan?['_id'] as String?;
  }

  // Nomor faktur alias untuk noReferensi
  String? get nomorFaktur => noReferensi;

  factory Penjualan.fromJson(Map<String, dynamic> json) {
    final rawItems = json['itemPenjualan'];
    List<ItemPenjualan> items = [];
    if (rawItems is List) {
      items = rawItems
          .map((e) => ItemPenjualan.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    return Penjualan(
      id: json['_id'] as String?,
      tenantID: _idFromJson(json['tenantID']),
      noReferensi: json['noReferensi'] as String?,
      dataPengguna: _populatedObjFromJson(json['dataPengguna']),
      dataPelanggan: _populatedObjFromJson(json['dataPelanggan']),
      jenisTransaksi: json['jenisTransaksi'] as String? ?? 'POS',
      jenisPenjualan: json['jenisPenjualan'] as String? ?? 'dine-in',
      tanggalTransaksi: _dateFromJson(json['tanggalTransaksi']),
      jatuhTempo: _dateFromJson(json['jatuhTempo']),
      statusPenjualan: json['statusPenjualan'] as String? ?? 'DRAFT',
      statusBayar: json['statusBayar'] as String? ?? 'UNPAID',
      itemPenjualan: items,
      totalHargaProduk: _numToDouble(json['totalHargaProduk']),
      jumlahDiskonTransaksi: _numToDouble(json['jumlahDiskonTransaksi']),
      jumlahPajakTransaksi: _numToDouble(json['jumlahPajakTransaksi']),
      pajakTransaksi: _parsePajakTransaksi(json['pajakTransaksi']),
      totalTagihan: _numToDouble(json['totalTagihan']),
      totalDibayar: _numToDouble(json['totalDibayar']),
      sisaTagihan: _numToDouble(json['sisaTagihan']),
      keterangan: json['keterangan'] as String? ?? '',
      createdAt: _dateFromJson(json['createdAt']),
      updatedAt: _dateFromJson(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'jenisTransaksi': jenisTransaksi,
      'jenisPenjualan': jenisPenjualan,
      'statusPenjualan': statusPenjualan,
      'keterangan': keterangan,
      'itemPenjualan': itemPenjualan.map((e) => e.toJson()).toList(),
    };

    if (id != null) data['_id'] = id;
    if (tenantID != null) data['tenantID'] = tenantID;
    if (noReferensi != null) data['noReferensi'] = noReferensi;
    if (pelangganID != null) data['pelangganID'] = pelangganID;
    if (tanggalTransaksi != null) {
      data['tanggalTransaksi'] = tanggalTransaksi!.toUtc().toIso8601String();
    }
    if (jatuhTempo != null) {
      data['jatuhTempo'] = jatuhTempo!.toUtc().toIso8601String();
    }

    return data;
  }
}