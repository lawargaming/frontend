// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'membership.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Membership _$MembershipFromJson(Map<String, dynamic> json) => Membership(
  id: json['_id'] as String?,
  pelangganID: _fieldFromJsonNullable(json['PelangganID']),
  paketMembershipID: _fieldFromJsonNullable(json['paketMembershipID']),
  tanggalMulai: DateTime.parse(json['tanggalMulai'] as String),
  tanggalKadaluarsa: DateTime.parse(json['tanggalKadaluarsa'] as String),
  status: json['status'] as String? ?? 'Aktif',
  penjualanID: _fieldFromJsonNullable(json['penjualanID']),
  tenantID: _fieldFromJsonNullable(json['tenantID']),
);

Map<String, dynamic> _$MembershipToJson(Membership instance) =>
    <String, dynamic>{
      '_id': instance.id,
      'PelangganID': instance.pelangganID,
      'paketMembershipID': instance.paketMembershipID,
      'tanggalMulai': instance.tanggalMulai.toIso8601String(),
      'tanggalKadaluarsa': instance.tanggalKadaluarsa.toIso8601String(),
      'status': instance.status,
      'penjualanID': instance.penjualanID,
      'tenantID': instance.tenantID,
    };
