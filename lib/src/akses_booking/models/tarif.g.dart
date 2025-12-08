// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tarif.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Tarif _$TarifFromJson(Map<String, dynamic> json) => Tarif(
  id: json['_id'] as String?,
  namaTarif: json['namaTarif'] as String,
  basisPerhitungan: json['basisPerhitungan'] as String,
  harga: (json['harga'] as num).toDouble(),
  durasiMinimum: json['durasiMinimum'] as String,
  tenantID: _fieldFromJsonNullable(json['tenantID']),
  tipeAsetID:
      (json['tipeAsetID'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      [],
);

Map<String, dynamic> _$TarifToJson(Tarif instance) => <String, dynamic>{
  '_id': instance.id,
  'namaTarif': instance.namaTarif,
  'basisPerhitungan': instance.basisPerhitungan,
  'harga': instance.harga,
  'durasiMinimum': instance.durasiMinimum,
  'tenantID': instance.tenantID,
  'tipeAsetID': instance.tipeAsetID,
};
