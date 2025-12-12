// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tarif.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Tarif _$TarifFromJson(Map<String, dynamic> json) => Tarif(
  id: json['_id'] as String?,
  namaTarif: json['namaTarif'] as String,
  basisPerhitungan: json['basisPerhitungan'] as String,
  harga: _toDouble(json['harga']),
  durasiMinimum: _toInt(json['durasiMinimum']),
  tipeAsetID: _listIdsFromJson(json['tipeAsetID']),
  tenantID: _fieldFromJsonNullable(json['tenantID']),
);

Map<String, dynamic> _$TarifToJson(Tarif instance) => <String, dynamic>{
  '_id': instance.id,
  'namaTarif': instance.namaTarif,
  'basisPerhitungan': instance.basisPerhitungan,
  'harga': instance.harga,
  'durasiMinimum': instance.durasiMinimum,
  'tipeAsetID': instance.tipeAsetID,
  'tenantID': instance.tenantID,
};
