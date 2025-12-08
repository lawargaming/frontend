// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'role.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Role _$RoleFromJson(Map<String, dynamic> json) => Role(
  id: json['_id'] as String?,
  namaRole: json['namaRole'] as String,
  deskripsi: json['deskripsi'] as String?,
  tenantID: _idFromJson(json['tenantID']),
);

Map<String, dynamic> _$RoleToJson(Role instance) => <String, dynamic>{
  '_id': instance.id,
  'namaRole': instance.namaRole,
  'deskripsi': instance.deskripsi,
  'tenantID': instance.tenantID,
};
