// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pengguna.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Pengguna _$PenggunaFromJson(Map<String, dynamic> json) => Pengguna(
  id: json['_id'] as String,
  nama: json['nama'] as String,
  role: json['role'] as String,
  status: json['status'] as String? ?? 'aktif',
  tenantID: _fieldFromJsonRequired(json['tenantID']),
  nomorHp: json['nomorHp'] as String?,
  fotoKaryawan: json['fotoKaryawan'] as String?,
  posisiID: _fieldFromJsonNullable(json['posisiID']),
);

Map<String, dynamic> _$PenggunaToJson(Pengguna instance) => <String, dynamic>{
  '_id': instance.id,
  'nama': instance.nama,
  'role': instance.role,
  'status': instance.status,
  'nomorHp': instance.nomorHp,
  'fotoKaryawan': instance.fotoKaryawan,
  'tenantID': instance.tenantID,
  'pin': instance.pin,
  'posisiID': instance.posisiID,
};
