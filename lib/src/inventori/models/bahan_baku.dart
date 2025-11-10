import 'dart:math';
import 'package:json_annotation/json_annotation.dart';

part 'bahan_baku.g.dart';

int _stokFromJson(dynamic json) {
  return int.tryParse(json.toString()) ?? 0;
}

@JsonSerializable()
class BahanBaku {
  @JsonKey(name: '_id')
  String? id;


  // Sesuai JSON: "namaBahan"
  @JsonKey(name: 'namaBahan')
  final String namaBahan;

  // Sesuai JSON: "stok"
  @JsonKey(fromJson: _stokFromJson, name: 'stok')
  final int stok;

  // Sesuai JSON: "satuan"
  @JsonKey(name: 'satuan')
  final String satuan;

  // --- FITUR BARU ---
  final String? tenantID;
  // --- AKHIR FITUR BARU ---

  BahanBaku({
    this.id,
    required this.namaBahan,
    required this.stok,
    required this.satuan,
    this.tenantID, // Tambahkan di constructor
  });

  factory BahanBaku.fromJson(Map<String, dynamic> json) => _$BahanBakuFromJson(json);
  Map<String, dynamic> toJson() => _$BahanBakuToJson(this);
}

// Fungsi helper (tetap sama)
String generateBahanBakuID() {
  final random = Random();
  final number = random.nextInt(999).toString().padLeft(3, '0');
  return 'BB$number';
}