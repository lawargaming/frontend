// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tenant.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Tenant _$TenantFromJson(Map<String, dynamic> json) => Tenant(
  id: json['_id'] as String,
  namaToko: json['namaToko'] as String,
  status: json['status'] as String,
  alamat: json['alamat'] as String?,
);

Map<String, dynamic> _$TenantToJson(Tenant instance) => <String, dynamic>{
  '_id': instance.id,
  'namaToko': instance.namaToko,
  'status': instance.status,
  'alamat': instance.alamat,
};
