import 'package:json_annotation/json_annotation.dart';

part 'sesi_booking.g.dart';

String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) return jsonValue['_id'] as String?;
  return null;
}

@JsonSerializable()
class SesiBooking {
  @JsonKey(name: '_id')
  String? id;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? penjualanID;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? asetID;

  final DateTime waktuMulai;
  final DateTime? waktuSelesai;

  // Enum: "Aktif", "Selesai", "Batal"
  @JsonKey(defaultValue: 'Aktif')
  final String status;

  final int? durasiMenit;
  final double? totalBiaya;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? penggunaID;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  SesiBooking({
    this.id,
    this.penjualanID,
    this.asetID,
    required this.waktuMulai,
    this.waktuSelesai,
    required this.status,
    this.durasiMenit,
    this.totalBiaya,
    this.penggunaID,
    this.tenantID,
  });

  factory SesiBooking.fromJson(Map<String, dynamic> json) => _$SesiBookingFromJson(json);
  Map<String, dynamic> toJson() => _$SesiBookingToJson(this);
}