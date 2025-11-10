// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'kategori.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Kategori _$KategoriFromJson(Map<String, dynamic> json) => Kategori(
  id: json['_id'] as String?,
  namaKategori: json['namaKategori'] as String,
  kodeKategori: json['kodeKategori'] as String,
  keterangan: json['keterangan'] as String?,
  tenantID: _fieldFromJsonNullable(json['tenantID']),
);

Map<String, dynamic> _$KategoriToJson(Kategori instance) => <String, dynamic>{
  '_id': instance.id,
  'namaKategori': instance.namaKategori,
  'kodeKategori': instance.kodeKategori,
  'keterangan': instance.keterangan,
  'tenantID': instance.tenantID,
};
