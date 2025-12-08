// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'paket_membership.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PaketMembership _$PaketMembershipFromJson(Map<String, dynamic> json) =>
    PaketMembership(
      id: json['_id'] as String?,
      namaPaket: json['namaPaket'] as String,
      harga: (json['harga'] as num).toDouble(),
      durasiHari: (json['durasiHari'] as num).toInt(),
      deskripsi: json['deskripsi'] as String?,
      status: json['status'] as String? ?? 'Aktif',
      tenantID: _fieldFromJsonNullable(json['tenantID']),
    );

Map<String, dynamic> _$PaketMembershipToJson(PaketMembership instance) =>
    <String, dynamic>{
      '_id': instance.id,
      'namaPaket': instance.namaPaket,
      'harga': instance.harga,
      'durasiHari': instance.durasiHari,
      'deskripsi': instance.deskripsi,
      'status': instance.status,
      'tenantID': instance.tenantID,
    };
