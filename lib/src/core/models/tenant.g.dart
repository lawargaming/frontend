// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tenant.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Tenant _$TenantFromJson(Map<String, dynamic> json) => Tenant(
  id: json['_id'] as String,
  namaToko: json['namaToko'] as String,
  status: json['status'] as String? ?? 'aktif',
  alamat: json['alamat'] as String?,
  kota: json['kota'] as String?,
  kodePos: json['kodePos'] as String?,
  nomorTelepon: json['nomorTelepon'] as String?,
  emailBisnis: json['emailBisnis'] as String?,
  logoUrl: json['logoUrl'] as String?,
  footerStruk: json['footerStruk'] as String?,
  idNPWP: json['idNPWP'] as String?,
  persenPajak: (json['persenPajak'] as num?)?.toDouble() ?? 0,
  tipePajak: json['tipePajak'] as String? ?? 'Sudah Termasuk (Inclusive)',
  isSetupComplete: json['isSetupComplete'] as bool? ?? false,
);

Map<String, dynamic> _$TenantToJson(Tenant instance) => <String, dynamic>{
  '_id': instance.id,
  'namaToko': instance.namaToko,
  'status': instance.status,
  'alamat': instance.alamat,
  'kota': instance.kota,
  'kodePos': instance.kodePos,
  'nomorTelepon': instance.nomorTelepon,
  'emailBisnis': instance.emailBisnis,
  'logoUrl': instance.logoUrl,
  'footerStruk': instance.footerStruk,
  'idNPWP': instance.idNPWP,
  'persenPajak': instance.persenPajak,
  'tipePajak': instance.tipePajak,
  'isSetupComplete': instance.isSetupComplete,
};
