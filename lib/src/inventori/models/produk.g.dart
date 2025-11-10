// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'produk.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Produk _$ProdukFromJson(Map<String, dynamic> json) => Produk(
  id: json['_id'] as String?,
  namaProduk: json['namaProduk'] as String,
  stok: (json['stok'] as num?)?.toInt(),
  hargaDasar: (json['hargaDasar'] as num?)?.toDouble(),
  hargaJual: (json['hargaJual'] as num?)?.toDouble(),
  kategoriID: _fieldFromJsonNullable(json['kategoriID']),
  keterangan: json['keterangan'] as String?,
  gambar: json['gambarProduk'] as String?,
  tenantID: _fieldFromJsonNullable(json['tenantID']),
  resep:
      (json['resep'] as List<dynamic>?)
          ?.map((e) => ResepItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
);

Map<String, dynamic> _$ProdukToJson(Produk instance) => <String, dynamic>{
  '_id': instance.id,
  'namaProduk': instance.namaProduk,
  'stok': instance.stok,
  'hargaDasar': instance.hargaDasar,
  'hargaJual': instance.hargaJual,
  'kategoriID': instance.kategoriID,
  'keterangan': instance.keterangan,
  'gambarProduk': instance.gambar,
  'tenantID': instance.tenantID,
  'resep': instance.resep.map((e) => e.toJson()).toList(),
};
