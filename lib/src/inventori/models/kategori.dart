import 'dart:math';
import 'package:json_annotation/json_annotation.dart';

part 'kategori.g.dart';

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

@JsonSerializable()
class Kategori {
  @JsonKey(name: '_id')
  String? id;

  final String namaKategori;
  final String kodeKategori;
  final String? keterangan;

  // --- TERAPKAN HELPER DI SINI ---
  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;
  // --- AKHIR PERBAIKAN ---

  Kategori({
    this.id,
    required this.namaKategori,
    required this.kodeKategori,
    this.keterangan,
    this.tenantID,
  });

  factory Kategori.fromJson(Map<String, dynamic> json) => _$KategoriFromJson(json);
  Map<String, dynamic> toJson() => _$KategoriToJson(this);
}