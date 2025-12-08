// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'aset.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Aset _$AsetFromJson(Map<String, dynamic> json) => Aset(
  id: json['_id'] as String?,
  namaAset: json['namaAset'] as String,
  tipeAsetID: _fieldFromJsonNullable(json['tipeAsetID']),
  status: json['status'] as String? ?? 'tersedia',
  tenantID: _fieldFromJsonNullable(json['tenantID']),
);

Map<String, dynamic> _$AsetToJson(Aset instance) => <String, dynamic>{
  '_id': instance.id,
  'namaAset': instance.namaAset,
  'tipeAsetID': instance.tipeAsetID,
  'status': instance.status,
  'tenantID': instance.tenantID,
};
