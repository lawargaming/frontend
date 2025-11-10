import 'dart:math';
import 'package:json_annotation/json_annotation.dart';
import 'resep_item.dart';

part 'produk.g.dart';

// --- TAMBAHKAN FUNGSI HELPER INI ---
// Helper ini akan membaca ID, baik sebagai String atau Map
String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) {
    return null; // Jika null, kembalikan null
  }
  if (jsonValue is String) {
    return jsonValue; // Kasus 1: ID adalah String
  }
  if (jsonValue is Map<String, dynamic>) {
    // Kasus 2: ID adalah Objek/Map (seperti di log Anda)
    // Kita ambil '_id' dari dalam Map itu.
    return jsonValue['_id'] as String?;
  }
  return null; // Tipe tidak dikenal
}
// --- AKHIR HELPER ---

@JsonSerializable(explicitToJson: true)
class Produk {
  @JsonKey(name: '_id')
  String? id;

  // (Kita sudah hapus 'kodeProduk' sebelumnya, ini sudah benar)

  final String namaProduk;
  final int? stok;
  final double? hargaDasar;
  final double? hargaJual;

  // --- TERAPKAN HELPER DI SINI ---
  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? kategoriID;
  // --- AKHIR PERBAIKAN ---

  final String? keterangan;

  @JsonKey(name: 'gambarProduk')
  final String? gambar;

  // --- TERAPKAN HELPER DI SINI ---
  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;
  // --- AKHIR PERBAIKAN ---

  @JsonKey(defaultValue: [])
  final List<ResepItem> resep;

  Produk({
    this.id,
    required this.namaProduk,
    this.stok,
    this.hargaDasar,
    this.hargaJual,
    this.kategoriID,
    this.keterangan,
    this.gambar,
    this.tenantID,
    required this.resep,
  });

  factory Produk.fromJson(Map<String, dynamic> json) => _$ProdukFromJson(json);
  Map<String, dynamic> toJson() => _$ProdukToJson(this);
}

// Fungsi helper 'generateKodeProduk()' sudah dihapus, ini benar.