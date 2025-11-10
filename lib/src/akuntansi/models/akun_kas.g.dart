// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'akun_kas.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AkunKas _$AkunKasFromJson(Map<String, dynamic> json) => AkunKas(
  id: json['_id'] as String?,
  akunKasID: json['akunKasID'] as String,
  namaAkun: json['namaAkun'] as String,
  saldo: (json['saldo'] as num).toDouble(),
  tipeAkun: json['tipeAkun'] as String,
  status: json['status'] as String,
  nomorAkun: json['nomorAkun'] as String?,
  keterangan: json['keterangan'] as String?,
  tenantID: json['tenantID'] as String?,
);

Map<String, dynamic> _$AkunKasToJson(AkunKas instance) => <String, dynamic>{
  '_id': instance.id,
  'akunKasID': instance.akunKasID,
  'namaAkun': instance.namaAkun,
  'saldo': instance.saldo,
  'tipeAkun': instance.tipeAkun,
  'status': instance.status,
  'nomorAkun': instance.nomorAkun,
  'keterangan': instance.keterangan,
  'tenantID': instance.tenantID,
};
