// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'item_penjualan.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ItemPenjualan _$ItemPenjualanFromJson(Map<String, dynamic> json) =>
    ItemPenjualan(
      produkID: _fieldFromJsonNullable(json['produkID']),
      namaProduk: json['namaProduk'] as String,
      sesiBookingID: _fieldFromJsonNullable(json['sesiBookingID']),
      jumlah: (json['jumlah'] as num).toInt(),
      hargaJual: (json['hargaJual'] as num).toDouble(),
      diskonID: _fieldFromJsonNullable(_readDiskonID(json, 'diskonID')),
      jumlahDiskon: (json['jumlahDiskon'] as num?)?.toDouble() ?? 0,
      hargaKotor: (json['hargaKotor'] as num?)?.toDouble() ?? 0,
      subTotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
    );

Map<String, dynamic> _$ItemPenjualanToJson(ItemPenjualan instance) =>
    <String, dynamic>{
      'produkID': instance.produkID,
      'namaProduk': instance.namaProduk,
      'sesiBookingID': instance.sesiBookingID,
      'jumlah': instance.jumlah,
      'hargaJual': instance.hargaJual,
      'diskonID': instance.diskonID,
      'jumlahDiskon': instance.jumlahDiskon,
      'hargaKotor': instance.hargaKotor,
      'subtotal': instance.subTotal,
    };
