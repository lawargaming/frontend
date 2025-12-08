import 'package:json_annotation/json_annotation.dart';

part 'membership.g.dart';

String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) return jsonValue['_id'] as String?;
  return null;
}

@JsonSerializable()
class Membership {
  @JsonKey(name: '_id')
  String? id;

  @JsonKey(name: 'PelangganID', fromJson: _fieldFromJsonNullable)
  final String? pelangganID;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? paketMembershipID;

  final DateTime tanggalMulai;
  final DateTime tanggalKadaluarsa;

  @JsonKey(defaultValue: 'Aktif')
  final String status; // Aktif, Kadaluarsa

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? penjualanID;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  Membership({
    this.id,
    this.pelangganID,
    this.paketMembershipID,
    required this.tanggalMulai,
    required this.tanggalKadaluarsa,
    required this.status,
    this.penjualanID,
    this.tenantID,
  });

  factory Membership.fromJson(Map<String, dynamic> json) => _$MembershipFromJson(json);
  Map<String, dynamic> toJson() => _$MembershipToJson(this);
}