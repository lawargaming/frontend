// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesi_booking.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SesiBooking _$SesiBookingFromJson(Map<String, dynamic> json) => SesiBooking(
  id: json['_id'] as String?,
  tenantID: _fieldFromJsonNullable(json['tenantID']),
  penggunaID: _fieldFromJsonNullable(json['penggunaID']),
  dataPelanggan: _fieldFromJsonNullable(json['dataPelanggan']),
  asetID: _fieldFromJsonNullable(json['dataAset']),
  tarifID: _fieldFromJsonNullable(json['tarifID']),
  penjualanID: _fieldFromJsonNullable(json['dataPenjualan']),
  waktuMulai: _dateFromJsonNonNull(json['waktuMulai']),
  waktuSelesai: _dateFromJson(json['waktuSelesai']),
  durasiMenit: (json['durasiMenit'] as num?)?.toInt(),
  totalBiaya: (json['totalBiaya'] as num?)?.toDouble(),
  status: json['status'] as String? ?? 'Aktif',
);

Map<String, dynamic> _$SesiBookingToJson(SesiBooking instance) =>
    <String, dynamic>{
      '_id': instance.id,
      'tenantID': instance.tenantID,
      'penggunaID': instance.penggunaID,
      'dataPelanggan': instance.dataPelanggan,
      'dataAset': instance.asetID,
      'tarifID': instance.tarifID,
      'dataPenjualan': instance.penjualanID,
      'waktuMulai': instance.waktuMulai.toIso8601String(),
      'waktuSelesai': instance.waktuSelesai?.toIso8601String(),
      'durasiMenit': instance.durasiMenit,
      'totalBiaya': instance.totalBiaya,
      'status': instance.status,
    };
