// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'penjualan.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ItemPenjualan _$ItemPenjualanFromJson(Map<String, dynamic> json) =>
    ItemPenjualan(
      produkID: json['produkID'] as String,
      jumlah: (json['jumlah'] as num).toInt(),
      hargaSatuan: (json['hargaSatuan'] as num).toDouble(),
      subTotal: (json['subTotal'] as num).toDouble(),
    );

Map<String, dynamic> _$ItemPenjualanToJson(ItemPenjualan instance) =>
    <String, dynamic>{
      'produkID': instance.produkID,
      'jumlah': instance.jumlah,
      'hargaSatuan': instance.hargaSatuan,
      'subTotal': instance.subTotal,
    };

Penjualan _$PenjualanFromJson(Map<String, dynamic> json) => Penjualan(
  id: json['_id'] as String?,
  tanggalPenjualan: json['tanggalPenjualan'] as String,
  nomorFaktur: json['nomorFaktur'] as String,
  totalBiaya: (json['totalBiaya'] as num).toDouble(),
  namaPelanggan: json['namaPelanggan'] as String,
  itemPenjualan: (json['itemPenjualan'] as List<dynamic>)
      .map((e) => ItemPenjualan.fromJson(e as Map<String, dynamic>))
      .toList(),
  tenantID: json['tenantID'] as String?,
  statusPembayaran: json['statusPembayaran'] as String,
  sisaTagihan: (json['sisaTagihan'] as num).toDouble(),
);

Map<String, dynamic> _$PenjualanToJson(Penjualan instance) => <String, dynamic>{
  '_id': instance.id,
  'tanggalPenjualan': instance.tanggalPenjualan,
  'nomorFaktur': instance.nomorFaktur,
  'totalBiaya': instance.totalBiaya,
  'namaPelanggan': instance.namaPelanggan,
  'itemPenjualan': instance.itemPenjualan.map((e) => e.toJson()).toList(),
  'tenantID': instance.tenantID,
  'statusPembayaran': instance.statusPembayaran,
  'sisaTagihan': instance.sisaTagihan,
};
