// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bahan_baku.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BahanBaku _$BahanBakuFromJson(Map<String, dynamic> json) => BahanBaku(
  id: json['_id'] as String?,
  namaBahan: json['namaBahan'] as String,
  stok: _stokFromJson(json['stok']),
  satuan: json['satuan'] as String,
  tenantID: _fieldFromJsonNullable(json['tenantID']),
);

Map<String, dynamic> _$BahanBakuToJson(BahanBaku instance) => <String, dynamic>{
  '_id': instance.id,
  'namaBahan': instance.namaBahan,
  'stok': instance.stok,
  'satuan': instance.satuan,
  'tenantID': instance.tenantID,
};
