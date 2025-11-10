// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pembelian.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ItemPembelian _$ItemPembelianFromJson(Map<String, dynamic> json) =>
    ItemPembelian(
      bahanBakuID: json['bahanBakuID'] as String?,
      jumlahStok: (json['jumlahStok'] as num).toInt(),
      satuan: json['satuan'] as String,
      hargaBeli: (json['hargaBeli'] as num).toDouble(),
    );

Map<String, dynamic> _$ItemPembelianToJson(ItemPembelian instance) =>
    <String, dynamic>{
      'bahanBakuID': instance.bahanBakuID,
      'jumlahStok': instance.jumlahStok,
      'satuan': instance.satuan,
      'hargaBeli': instance.hargaBeli,
    };

Pembelian _$PembelianFromJson(Map<String, dynamic> json) => Pembelian(
  id: json['_id'] as String?,
  tanggal: json['tanggal'] as String,
  akunKasID: json['akunKasID'] as String?,
  totalBiaya: (json['totalBiaya'] as num).toDouble(),
  supplier: json['supplier'] as String,
  keterangan: json['keterangan'] as String?,
  items: (json['items'] as List<dynamic>)
      .map((e) => ItemPembelian.fromJson(e as Map<String, dynamic>))
      .toList(),
  tenantID: json['tenantID'] as String?,
  penggunaID: json['dicatatOleh'] as String?,
  nomorFaktur: json['nomorFaktur'] as String?,
);

Map<String, dynamic> _$PembelianToJson(Pembelian instance) => <String, dynamic>{
  '_id': instance.id,
  'tanggal': instance.tanggal,
  'akunKasID': instance.akunKasID,
  'totalBiaya': instance.totalBiaya,
  'supplier': instance.supplier,
  'keterangan': instance.keterangan,
  'items': instance.items.map((e) => e.toJson()).toList(),
  'tenantID': instance.tenantID,
  'dicatatOleh': instance.penggunaID,
  'nomorFaktur': instance.nomorFaktur,
};
