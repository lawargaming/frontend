import 'package:json_annotation/json_annotation.dart';

part 'paket_membership.g.dart';

String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) return jsonValue['_id'] as String?;
  return null;
}

@JsonSerializable()
class PaketMembership {
  @JsonKey(name: '_id')
  String? id;

  final String namaPaket;
  final double harga;
  final int durasiHari;
  final String? deskripsi;

  @JsonKey(defaultValue: 'Aktif')
  final String status; // Aktif, Non-Aktif

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  PaketMembership({
    this.id,
    required this.namaPaket,
    required this.harga,
    required this.durasiHari,
    this.deskripsi,
    required this.status,
    this.tenantID,
  });

  factory PaketMembership.fromJson(Map<String, dynamic> json) => _$PaketMembershipFromJson(json);
  Map<String, dynamic> toJson() => _$PaketMembershipToJson(this);
}