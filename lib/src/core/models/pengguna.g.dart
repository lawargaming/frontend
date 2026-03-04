// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pengguna.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Pengguna _$PenggunaFromJson(Map<String, dynamic> json) => Pengguna(
  id: json['_id'] as String?,
  nama: json['nama'] as String? ?? 'Tanpa Nama',
  nomorHp: json['nomorHp'] as String?,
  pin: json['pin'] as String?,
  roleID: _extractId(json['roleID']),
  roleName: json['roleID'] == null ? 'Staff' : _extractRoleName(json['roleID']),
  posisiID: _extractId(json['posisiID']),
  posisiName: json['posisiID'] == null
      ? '-'
      : _extractPosisiName(json['posisiID']),
  tenantID: _extractId(json['tenantID']),
  status: json['status'] as String? ?? 'aktif',
  fotoKaryawan: json['fotoKaryawan'] as String?,
  tokenVersion: (json['tokenVersion'] as num?)?.toInt() ?? 0,
  permissions: json['roleID'] == null
      ? const []
      : _extractPermissionsFromRole(json['roleID']),
);

Map<String, dynamic> _$PenggunaToJson(Pengguna instance) => <String, dynamic>{
  '_id': instance.id,
  'nama': instance.nama,
  'nomorHp': instance.nomorHp,
  'pin': instance.pin,
  'roleID': instance.roleID,
  'posisiID': instance.posisiID,
  'tenantID': instance.tenantID,
  'status': instance.status,
  'fotoKaryawan': instance.fotoKaryawan,
  'tokenVersion': instance.tokenVersion,
};
