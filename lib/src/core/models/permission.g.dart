// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permission.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Permission _$PermissionFromJson(Map<String, dynamic> json) => Permission(
  id: json['_id'] as String,
  nama: json['nama'] as String,
  grup: json['grup'] as String,
  deskripsi: json['deskripsi'] as String?,
);

Map<String, dynamic> _$PermissionToJson(Permission instance) =>
    <String, dynamic>{
      '_id': instance.id,
      'nama': instance.nama,
      'grup': instance.grup,
      'deskripsi': instance.deskripsi,
    };
