// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pengguna.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Pengguna _$PenggunaFromJson(Map<String, dynamic> json) => Pengguna(
  id: json['id'] as String?,
  nama: json['nama'] as String,
  nomorHp: json['nomorHp'] as String?,
  pin: json['pin'] as String?,
  role: json['role'] as String? ?? 'User',
  roleID: json['roleID'] as String? ?? '',
  posisi: json['posisi'] as String? ?? '-',
  posisiID: json['posisiID'] as String?,
  tenantID: json['tenantID'] as String?,
  status: json['status'] as String? ?? 'aktif',
  fotoKaryawan: json['fotoKaryawan'] as String?,
  tokenVersion: (json['tokenVersion'] as num?)?.toInt() ?? 0,
  permissions:
      (json['permissions'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
);

Map<String, dynamic> _$PenggunaToJson(Pengguna instance) => <String, dynamic>{
  'id': instance.id,
  'nama': instance.nama,
  'nomorHp': instance.nomorHp,
  'pin': instance.pin,
  'role': instance.role,
  'roleID': instance.roleID,
  'posisi': instance.posisi,
  'posisiID': instance.posisiID,
  'tenantID': instance.tenantID,
  'status': instance.status,
  'fotoKaryawan': instance.fotoKaryawan,
  'tokenVersion': instance.tokenVersion,
  'permissions': instance.permissions,
};
