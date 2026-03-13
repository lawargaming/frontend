// Manual fromJson/toJson - no .g.dart needed
import 'resep_item.dart';

String? _idFromJson(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

class Produk {
  String? id;
  final String namaProduk;
  final int? stok;
  final double? hargaDasar;
  final double? hargaJual;
  final String? gambar;
  final String? keterangan;
  final String? kategoriID;
  final String? tenantID;
  final List<ResepItem> resep;

  Produk({
    this.id,
    required this.namaProduk,
    this.stok,
    this.hargaDasar,
    this.hargaJual,
    this.gambar,
    this.keterangan,
    this.kategoriID,
    this.tenantID,
    required this.resep,
  });

  factory Produk.fromJson(Map<String, dynamic> json) {
    final rawResep = json['resep'];
    List<ResepItem> resep = [];
    if (rawResep is List) {
      resep = rawResep.map((e) => ResepItem.fromJson(e as Map<String, dynamic>)).toList();
    }

    return Produk(
      id: json['_id'] as String?,
      namaProduk: json['namaProduk'] as String? ?? '',
      stok: json['stok'] as int? ?? 0,
      hargaDasar: (json['hargaDasar'] as num?)?.toDouble() ?? 0,
      hargaJual: (json['hargaJual'] as num?)?.toDouble() ?? 0,
      gambar: json['gambarProduk'] as String?,
      keterangan: json['keterangan'] as String?,
      kategoriID: _idFromJson(json['kategoriID']),
      tenantID: _idFromJson(json['tenantID']),
      resep: resep,
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'namaProduk': namaProduk,
      'resep': resep.map((e) => e.toJson()).toList(),
    };
    if (id != null) data['_id'] = id;
    if (stok != null) data['stok'] = stok;
    if (hargaDasar != null) data['hargaDasar'] = hargaDasar;
    if (hargaJual != null) data['hargaJual'] = hargaJual;
    if (gambar != null) data['gambarProduk'] = gambar;
    if (keterangan != null) data['keterangan'] = keterangan;
    if (kategoriID != null) data['kategoriID'] = kategoriID;
    if (tenantID != null) data['tenantID'] = tenantID;
    return data;
  }
}