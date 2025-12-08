import 'package:json_annotation/json_annotation.dart';

part 'tipe_aset.g.dart';

// Helper untuk menangani ID yang bisa berupa String atau Object (jika populated)
String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) return jsonValue['_id'] as String?;
  return null;
}

@JsonSerializable()
class TipeAset {
  @JsonKey(name: '_id')
  String? id;

  final String namaTipeAset;
  final String? deskripsi;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  // Di backend: tipeAsetID referensi ke koleksi 'Tarif' (Many-to-Many logic)
  // Kita simpan sebagai List<String> ID-nya saja untuk simplified model
  @JsonKey(defaultValue: [])
  final List<String>? tipeAsetID;

  TipeAset({
    this.id,
    required this.namaTipeAset,
    this.deskripsi,
    this.tenantID,
    this.tipeAsetID,
  });

  factory TipeAset.fromJson(Map<String, dynamic> json) => _$TipeAsetFromJson(json);
  Map<String, dynamic> toJson() => _$TipeAsetToJson(this);
}