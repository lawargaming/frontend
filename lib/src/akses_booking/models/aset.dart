import 'package:json_annotation/json_annotation.dart';

part 'aset.g.dart';

String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) return jsonValue['_id'] as String?;
  return null;
}

@JsonSerializable()
class Aset {
  @JsonKey(name: '_id')
  String? id;

  final String namaAset;

  // Helper ini penting karena tipeAsetID bisa berupa String ID atau Object TipeAset (tergantung populate)
  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tipeAsetID;

  // Enum: "tersedia", "digunakan", "perbaikan"
  @JsonKey(defaultValue: 'tersedia')
  final String status;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  Aset({
    this.id,
    required this.namaAset,
    this.tipeAsetID,
    required this.status,
    this.tenantID,
  });

  factory Aset.fromJson(Map<String, dynamic> json) => _$AsetFromJson(json);
  Map<String, dynamic> toJson() => _$AsetToJson(this);
}