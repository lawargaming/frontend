// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pelanggan.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Pelanggan _$PelangganFromJson(Map<String, dynamic> json) => Pelanggan(
  id: json['_id'] as String?,
  namaPelanggan: json['namaPelanggan'] as String,
  tipePelanggan: json['tipePelanggan'] as String? ?? 'umum',
  nomorHp: json['nomorHp'] as String?,
  email: json['email'] as String?,
  alamat: json['alamat'] as String?,
  saldoPiutang: (json['saldoPiutang'] as num?)?.toDouble() ?? 0,
  poinLoyalitas: (json['poinLoyalitas'] as num?)?.toDouble() ?? 0,
  tenantID: _fieldFromJsonNullable(json['tenantID']),
);

Map<String, dynamic> _$PelangganToJson(Pelanggan instance) => <String, dynamic>{
  '_id': instance.id,
  'namaPelanggan': instance.namaPelanggan,
  'tipePelanggan': instance.tipePelanggan,
  'nomorHp': instance.nomorHp,
  'email': instance.email,
  'alamat': instance.alamat,
  'saldoPiutang': instance.saldoPiutang,
  'poinLoyalitas': instance.poinLoyalitas,
  'tenantID': instance.tenantID,
};
