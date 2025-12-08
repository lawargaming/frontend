import 'package:json_annotation/json_annotation.dart';

part 'pelanggan.g.dart';

// Helper untuk menangani ID MongoDB
String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) return jsonValue['_id'] as String?;
  return null;
}

@JsonSerializable()
class Pelanggan {
  @JsonKey(name: '_id')
  String? id;

  final String namaPelanggan;

  // Enum: 'umum', 'korporat', 'member'
  @JsonKey(defaultValue: 'umum')
  final String tipePelanggan;

  final String? nomorHp;
  final String? email;
  final String? alamat;

  @JsonKey(defaultValue: 0)
  final double saldoPiutang;

  @JsonKey(defaultValue: 0)
  final double poinLoyalitas;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  Pelanggan({
    this.id,
    required this.namaPelanggan,
    required this.tipePelanggan,
    this.nomorHp,
    this.email,
    this.alamat,
    this.saldoPiutang = 0,
    this.poinLoyalitas = 0,
    this.tenantID,
  });

  factory Pelanggan.fromJson(Map<String, dynamic> json) => _$PelangganFromJson(json);
  Map<String, dynamic> toJson() => _$PelangganToJson(this);
}