// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tipe_aset.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TipeAset _$TipeAsetFromJson(Map<String, dynamic> json) => TipeAset(
  id: json['_id'] as String?,
  namaTipeAset: json['namaTipeAset'] as String,
  deskripsi: json['deskripsi'] as String?,
  tenantID: _fieldFromJsonNullable(json['tenantID']),
  tipeAsetID:
      (json['tipeAsetID'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      [],
);

Map<String, dynamic> _$TipeAsetToJson(TipeAset instance) => <String, dynamic>{
  '_id': instance.id,
  'namaTipeAset': instance.namaTipeAset,
  'deskripsi': instance.deskripsi,
  'tenantID': instance.tenantID,
  'tipeAsetID': instance.tipeAsetID,
};
