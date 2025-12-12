// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'penjualan.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Penjualan _$PenjualanFromJson(Map<String, dynamic> json) => Penjualan(
  id: json['_id'] as String?,
  tenantID: _fieldFromJsonNullable(json['tenantID']),
  nomorFaktur: json['nomorFaktur'] as String,
  pelangganID: _fieldFromJsonNullable(json['dataPelanggan']),
  jenisPenjualan: json['jenisPenjualan'] as String,
  tanggalPenjualan: _dateFromJson(json['tanggalPenjualan']),
  itemPenjualan:
      (json['itemPenjualan'] as List<dynamic>?)
          ?.map((e) => ItemPenjualan.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  statusPembayaran: json['statusPembayaran'] as String? ?? 'UNPAID',
  totalBiaya: (json['totalHarga'] as num?)?.toDouble() ?? 0,
  sisaTagihan: (json['sisaTagihan'] as num?)?.toDouble() ?? 0,
);

Map<String, dynamic> _$PenjualanToJson(Penjualan instance) => <String, dynamic>{
  '_id': instance.id,
  'tenantID': instance.tenantID,
  'nomorFaktur': instance.nomorFaktur,
  'dataPelanggan': instance.pelangganID,
  'jenisPenjualan': instance.jenisPenjualan,
  'tanggalPenjualan': instance.tanggalPenjualan?.toIso8601String(),
  'itemPenjualan': instance.itemPenjualan.map((e) => e.toJson()).toList(),
  'statusPembayaran': instance.statusPembayaran,
  'totalHarga': instance.totalBiaya,
  'sisaTagihan': instance.sisaTagihan,
};
