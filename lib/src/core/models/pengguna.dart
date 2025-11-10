import 'package:json_annotation/json_annotation.dart';

part 'pengguna.g.dart';

// --- HELPER 1: UNTUK FIELD NULLABLE (seperti posisiID) ---
String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) {
    return null;
  }
  if (jsonValue is String) {
    return jsonValue;
  }
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String?;
  }
  return null;
}

// --- HELPER 2: UNTUK FIELD WAJIB (seperti tenantID) ---
String _fieldFromJsonRequired(dynamic jsonValue) {
  if (jsonValue is String) {
    return jsonValue;
  }
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String;
  }
  throw FormatException('Invalid or missing required ID field: $jsonValue');
}

@JsonSerializable()
class Pengguna {
  @JsonKey(name: '_id')
  final String id;


  String nama;

  String role;

  @JsonKey(defaultValue: 'aktif')
  String status;

  String? nomorHp;
  String? fotoKaryawan;

  @JsonKey(fromJson: _fieldFromJsonRequired)
  String tenantID;

  @JsonKey(includeFromJson: false, includeToJson: true)
  String? pin;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  String? posisiID;

  Pengguna({
    required this.id,
    required this.nama,
    required this.role,
    this.status = 'aktif', // <-- PERUBAHAN DI SINI: 'required' dihapus
    required this.tenantID,
    this.nomorHp,
    this.fotoKaryawan,
    this.posisiID,
    this.pin,
  });

  factory Pengguna.fromJson(Map<String, dynamic> json) => _$PenggunaFromJson(json);
  Map<String, dynamic> toJson() => _$PenggunaToJson(this);
}