import 'package:json_annotation/json_annotation.dart';

part 'pengguna.g.dart';

// --- HELPER FUNCTIONS ---

// Mengambil ID baik dari String maupun Object
String? _extractId(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String?;
  }
  return null;
}

// Mengambil Nama Role jika dipopulate, fallback ke default
String _extractRoleName(dynamic jsonValue) {
  if (jsonValue is Map<String, dynamic> && jsonValue.containsKey('namaRole')) {
    return jsonValue['namaRole'] as String;
  }
  return 'Staff'; // Default jika roleID hanya berupa string ID
}

// Mengambil Nama Posisi jika dipopulate
String _extractPosisiName(dynamic jsonValue) {
  if (jsonValue is Map<String, dynamic> && jsonValue.containsKey('namaPosisi')) {
    return jsonValue['namaPosisi'] as String;
  }
  return '-';
}

// Mengambil Permissions dari Role yang dipopulate
List<String> _extractPermissionsFromRole(dynamic jsonValue) {
  if (jsonValue is Map<String, dynamic> && jsonValue['permissions'] is List) {
    return (jsonValue['permissions'] as List).map((e) {
      if (e is String) return e;
      if (e is Map) return e['_id'] as String; // Handle jika permission juga dipopulate
      return '';
    }).where((e) => e.isNotEmpty).toList();
  }
  return [];
}

@JsonSerializable()
class Pengguna {
  @JsonKey(name: '_id')
  final String? id;

  @JsonKey(defaultValue: 'Tanpa Nama')
  final String nama;

  final String? nomorHp;

  // PIN tidak selalu dikembalikan oleh backend demi keamanan, jadi nullable
  final String? pin;

  // --- RELASI (ID & COMPUTED NAME) ---

  @JsonKey(name: 'roleID', fromJson: _extractId)
  final String? roleID;

  @JsonKey(name: 'roleID', fromJson: _extractRoleName, includeToJson: false)
  final String roleName; // Helper untuk UI: "Owner", "Kasir"

  @JsonKey(name: 'posisiID', fromJson: _extractId)
  final String? posisiID;

  @JsonKey(name: 'posisiID', fromJson: _extractPosisiName, includeToJson: false)
  final String posisiName; // Helper untuk UI: "Senior Staff"

  @JsonKey(name: 'tenantID', fromJson: _extractId)
  final String? tenantID;

  // --- STATUS & METADATA ---

  @JsonKey(defaultValue: 'aktif')
  final String status; // "aktif" atau "non-aktif"

  final String? fotoKaryawan;

  @JsonKey(defaultValue: 0)
  final int tokenVersion;

  // List permission yang didapat dari Role (Flattened)
  @JsonKey(name: 'roleID', fromJson: _extractPermissionsFromRole, includeToJson: false)
  final List<String> permissions; // Original IDs from backend

  @JsonKey(includeFromJson: false, includeToJson: false)
  List<String> grantedPermissions; // Client-side mapped Names

  Pengguna({
    this.id,
    required this.nama,
    this.nomorHp,
    this.pin,
    this.roleID,
    this.roleName = 'Staff',
    this.posisiID,
    this.posisiName = '-',
    this.tenantID,
    this.status = 'aktif',
    this.fotoKaryawan,
    this.tokenVersion = 0,
    this.permissions = const [],
    List<String>? grantedPermissions,
  }) : grantedPermissions = grantedPermissions ?? [];

  // Constructor khusus untuk membuat object kosong/baru di UI
  factory Pengguna.empty() {
    return Pengguna(nama: '', status: 'aktif');
  }

  factory Pengguna.fromJson(Map<String, dynamic> json) => _$PenggunaFromJson(json);

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'nama': nama,
      'status': status,
      'tokenVersion': tokenVersion,
    };

    // Hanya kirim field jika tidak null (Clean Payload)
    if (id != null) data['_id'] = id;
    if (nomorHp != null) data['nomorHp'] = nomorHp;
    if (pin != null) data['pin'] = pin;
    if (roleID != null) data['roleID'] = roleID;
    if (posisiID != null) data['posisiID'] = posisiID;
    if (tenantID != null) data['tenantID'] = tenantID;
    if (fotoKaryawan != null) data['fotoKaryawan'] = fotoKaryawan;

    return data;
  }
}