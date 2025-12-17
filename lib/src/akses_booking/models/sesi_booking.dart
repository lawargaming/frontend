import 'package:json_annotation/json_annotation.dart';

part 'sesi_booking.g.dart';

String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String?;
  }
  return null;
}

DateTime? _dateFromJson(dynamic json) {
  if (json == null) return null;
  // Pastikan convert ke Local Time saat diterima dari Backend
  return DateTime.tryParse(json.toString())?.toLocal();
}

DateTime _dateFromJsonNonNull(dynamic json) {
  if (json == null) return DateTime.now();
  return DateTime.tryParse(json.toString())?.toLocal() ?? DateTime.now();
}

@JsonSerializable()
class SesiBooking {
  @JsonKey(name: '_id')
  String? id;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? penggunaID;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? dataPelanggan; // ID Pelanggan

  @JsonKey(name: 'dataAset', fromJson: _fieldFromJsonNullable)
  final String? asetID; // ID Aset

  // [BARU & WAJIB] ID Tarif diperlukan Backend untuk kalkulasi biaya
  @JsonKey(name: 'tarifID', fromJson: _fieldFromJsonNullable)
  final String? tarifID;

  @JsonKey(name: 'dataPenjualan', fromJson: _fieldFromJsonNullable)
  final String? penjualanID;

  @JsonKey(fromJson: _dateFromJsonNonNull)
  final DateTime waktuMulai;

  @JsonKey(fromJson: _dateFromJson)
  final DateTime? waktuSelesai;

  final int? durasiMenit; // Calculated by Backend
  final double? totalBiaya; // Calculated by Backend

  @JsonKey(defaultValue: 'Aktif')
  final String status;

  SesiBooking({
    this.id,
    this.tenantID,
    this.penggunaID,
    this.dataPelanggan,
    this.asetID,
    this.tarifID,
    this.penjualanID,
    required this.waktuMulai,
    this.waktuSelesai,
    this.durasiMenit,
    this.totalBiaya,
    this.status = 'Aktif',
  });

  factory SesiBooking.fromJson(Map<String, dynamic> json) => _$SesiBookingFromJson(json);

  // [CUSTOM TO JSON] Penting untuk Timezone
  Map<String, dynamic> toJson() {
    final data = _$SesiBookingToJson(this);

    // Konversi ke UTC sebelum kirim ke Backend agar konsisten
    data['waktuMulai'] = waktuMulai.toUtc().toIso8601String();
    if (waktuSelesai != null) {
      data['waktuSelesai'] = waktuSelesai!.toUtc().toIso8601String();
    }

    // Jangan kirim field hasil kalkulasi, biarkan backend menghitung
    data.remove('durasiMenit');
    data.remove('totalBiaya');

    return data;
  }
}