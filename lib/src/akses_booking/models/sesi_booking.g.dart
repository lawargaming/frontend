// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesi_booking.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SesiBooking _$SesiBookingFromJson(Map<String, dynamic> json) => SesiBooking(
  id: json['_id'] as String?,
  penjualanID: _fieldFromJsonNullable(json['penjualanID']),
  asetID: _fieldFromJsonNullable(json['asetID']),
  waktuMulai: DateTime.parse(json['waktuMulai'] as String),
  waktuSelesai: json['waktuSelesai'] == null
      ? null
      : DateTime.parse(json['waktuSelesai'] as String),
  status: json['status'] as String? ?? 'Aktif',
  durasiMenit: (json['durasiMenit'] as num?)?.toInt(),
  totalBiaya: (json['totalBiaya'] as num?)?.toDouble(),
  penggunaID: _fieldFromJsonNullable(json['penggunaID']),
  tenantID: _fieldFromJsonNullable(json['tenantID']),
);

Map<String, dynamic> _$SesiBookingToJson(SesiBooking instance) =>
    <String, dynamic>{
      '_id': instance.id,
      'penjualanID': instance.penjualanID,
      'asetID': instance.asetID,
      'waktuMulai': instance.waktuMulai.toIso8601String(),
      'waktuSelesai': instance.waktuSelesai?.toIso8601String(),
      'status': instance.status,
      'durasiMenit': instance.durasiMenit,
      'totalBiaya': instance.totalBiaya,
      'penggunaID': instance.penggunaID,
      'tenantID': instance.tenantID,
    };
