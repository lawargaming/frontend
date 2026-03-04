// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'posisi.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Posisi _$PosisiFromJson(Map<String, dynamic> json) => Posisi(
  id: json['_id'] as String?,
  namaPosisi: json['namaPosisi'] as String,
  deskripsi: json['deskripsi'] as String,
  tenantID: json['tenantID'] as String,
  status: json['status'] as String? ?? 'Aktif',
);

Map<String, dynamic> _$PosisiToJson(Posisi instance) => <String, dynamic>{
  '_id': instance.id,
  'namaPosisi': instance.namaPosisi,
  'deskripsi': instance.deskripsi,
  'tenantID': instance.tenantID,
  'status': instance.status,
};
