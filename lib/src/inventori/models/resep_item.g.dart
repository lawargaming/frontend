// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'resep_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ResepItem _$ResepItemFromJson(Map<String, dynamic> json) => ResepItem(
  bahanBakuID: _fieldFromJson(json['bahanBakuID']),
  jumlah: (json['jumlah'] as num).toInt(),
  satuan: json['satuan'] as String,
);

Map<String, dynamic> _$ResepItemToJson(ResepItem instance) => <String, dynamic>{
  'bahanBakuID': instance.bahanBakuID,
  'jumlah': instance.jumlah,
  'satuan': instance.satuan,
};
