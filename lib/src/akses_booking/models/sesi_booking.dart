import 'package:json_annotation/json_annotation.dart';

part 'sesi_booking.g.dart';

// --- HELPER 1: PARSING ID (Tetap) ---
String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String?;
  }
  return null;
}

// --- HELPER 2: DATE NULLABLE (Untuk waktuSelesai) ---
DateTime? _dateFromJson(dynamic json) {
  if (json == null) return null;
  return DateTime.tryParse(json.toString());
}

// --- HELPER 3: DATE NON-NULLABLE (BARU: Untuk waktuMulai) ---
// Helper ini menjamin return DateTime (tidak boleh null)
// Jika data backend error/null, kita kembalikan DateTime.now() sebagai fallback agar app tidak crash.
DateTime _dateFromJsonNonNull(dynamic json) {
  if (json == null) {
    return DateTime.now();
  }
  return DateTime.tryParse(json.toString()) ?? DateTime.now();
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
  final String? dataPelanggan;

  @JsonKey(name: 'dataAset', fromJson: _fieldFromJsonNullable)
  final String? asetID;

  @JsonKey(name: 'dataPenjualan', fromJson: _fieldFromJsonNullable)
  final String? penjualanID;

  // [PERBAIKAN] Gunakan helper non-nullable di sini
  @JsonKey(fromJson: _dateFromJsonNonNull)
  final DateTime waktuMulai;

  // [TETAP] Gunakan helper nullable di sini
  @JsonKey(fromJson: _dateFromJson)
  final DateTime? waktuSelesai;

  final int? durasiMenit;
  final double? totalBiaya;
  final String status;

  SesiBooking({
    this.id,
    this.tenantID,
    this.penggunaID,
    this.dataPelanggan,
    this.asetID,
    this.penjualanID,
    required this.waktuMulai,
    this.waktuSelesai,
    this.durasiMenit,
    this.totalBiaya,
    this.status = 'Aktif',
  });

  factory SesiBooking.fromJson(Map<String, dynamic> json) => _$SesiBookingFromJson(json);
  Map<String, dynamic> toJson() => _$SesiBookingToJson(this);
}