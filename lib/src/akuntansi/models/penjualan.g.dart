// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'penjualan.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ItemPenjualan _$ItemPenjualanFromJson(Map<String, dynamic> json) =>
    ItemPenjualan(
      produkID: _idFromJson(json['produkID']),
      namaProduk: json['namaProduk'] as String,
      jumlah: (json['jumlah'] as num).toInt(),
      hargaJual: (json['hargaJual'] as num).toDouble(),
      subTotal: (json['subtotal'] as num).toDouble(),
      hargaKotor: (json['hargaKotor'] as num?)?.toDouble(),
      sesiBookingID: _idFromJson(json['sesiBookingID']),
      diskonID: _idFromJson(json['diskonID']),
      jumlahDiskon: (json['jumlahDiskon'] as num?)?.toDouble() ?? 0.0,
    );

Map<String, dynamic> _$ItemPenjualanToJson(ItemPenjualan instance) =>
    <String, dynamic>{
      'produkID': instance.produkID,
      'namaProduk': instance.namaProduk,
      'jumlah': instance.jumlah,
      'hargaJual': instance.hargaJual,
      'subtotal': instance.subTotal,
      'hargaKotor': instance.hargaKotor,
      'sesiBookingID': instance.sesiBookingID,
      'diskonID': instance.diskonID,
      'jumlahDiskon': instance.jumlahDiskon,
    };

Penjualan _$PenjualanFromJson(Map<String, dynamic> json) => Penjualan(
  id: json['_id'] as String?,
  tanggalPenjualan: json['tanggalPenjualan'] as String,
  nomorFaktur: json['nomorFaktur'] as String,
  jenisPenjualan: json['jenisPenjualan'] as String,
  totalBiaya: (json['totalHarga'] as num).toDouble(),
  namaPelanggan: json['namaPelanggan'] as String,
  itemPenjualan: (json['itemPenjualan'] as List<dynamic>)
      .map((e) => ItemPenjualan.fromJson(e as Map<String, dynamic>))
      .toList(),
  tenantID: _idFromJson(json['tenantID']),
  statusPembayaran: json['statusPembayaran'] as String,
  sisaTagihan: (json['sisaTagihan'] as num).toDouble(),
  penggunaID: _idFromJson(json['penggunaID']),
  sesiBookingID: _idFromJson(json['sesiBookingID']),
);

Map<String, dynamic> _$PenjualanToJson(Penjualan instance) => <String, dynamic>{
  '_id': ?instance.id,
  'jenisPenjualan': instance.jenisPenjualan,
  'tanggalPenjualan': instance.tanggalPenjualan,
  'nomorFaktur': instance.nomorFaktur,
  'totalHarga': instance.totalBiaya,
  'namaPelanggan': instance.namaPelanggan,
  'itemPenjualan': instance.itemPenjualan.map((e) => e.toJson()).toList(),
  'tenantID': instance.tenantID,
  'statusPembayaran': instance.statusPembayaran,
  'sisaTagihan': instance.sisaTagihan,
  'penggunaID': instance.penggunaID,
  'sesiBookingID': instance.sesiBookingID,
};
