import 'package:json_annotation/json_annotation.dart';

part 'pengguna.g.dart';

// Helper untuk menangani response roleID yang bisa berupa String ID atau Object Role
String? _roleIdExtractor(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  // Jika dipopulate (berupa Map), ambil _id nya
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String?;
  }
  return null;
}

// Helper untuk mengambil Nama Role jika dipopulate
String _roleNameExtractor(dynamic jsonValue) {
  if (jsonValue is Map<String, dynamic> && jsonValue.containsKey('namaRole')) {
    return jsonValue['namaRole'] as String;
  }
  // Default fallback jika data role tidak dipopulate
  return 'Staff';
}

@JsonSerializable()
class Pengguna {
  final String? id;
  final String nama;
  final String? nomorHp;
  final String? pin;

  final String role; // Nama Role (e.g., "Owner", "Kasir")
  final String roleID;
  final String posisi; // Nama Posisi
  final String? posisiID;
  final String? tenantID;
  final String status;
  final String? fotoKaryawan;
  final int tokenVersion;

  // [BARU] Menyimpan daftar izin akses
  final List<String> permissions;

  Pengguna({
    this.id,
    required this.nama,
    this.nomorHp,
    this.pin,
    this.role = 'User',
    this.roleID = '',
    this.posisi = '-',
    this.posisiID,
    this.tenantID,
    this.status = 'aktif',
    this.fotoKaryawan,
    this.tokenVersion = 0,
    this.permissions = const [],
  });

  factory Pengguna.fromJson(Map<String, dynamic> json) {
    // 1. LOGIKA PARSING ROLE & PERMISSION
    String parsedRoleName = 'User';
    String parsedRoleId = '';
    List<String> parsedPermissions = [];

    if (json['roleID'] is Map) {
      // Jika Role dipopulate (Object)
      final roleObj = json['roleID'];
      parsedRoleName = roleObj['namaRole'] ?? 'User';
      parsedRoleId = roleObj['_id'] ?? '';

      // Ambil permission dari dalam object Role jika ada
      if (roleObj['permissions'] != null) {
        parsedPermissions = List<String>.from(roleObj['permissions']);
      }
    } else if (json['roleID'] is String) {
      parsedRoleId = json['roleID'];
      parsedRoleName = json['roleNameOverride'] ?? 'User';
    }

    // Cek juga jika permission ada di root object pengguna (override)
    if (json['permissions'] != null) {
      // Gabungkan atau timpa
      parsedPermissions = List<String>.from(json['permissions']);
    }

    // 2. LOGIKA PARSING POSISI
    String parsedPosisiName = '-';
    String? parsedPosisiId;

    if (json['posisiID'] is Map) {
      parsedPosisiName = json['posisiID']['namaPosisi'] ?? '-';
      parsedPosisiId = json['posisiID']['_id'];
    } else if (json['posisiID'] is String) {
      parsedPosisiId = json['posisiID'];
    }

    // 3. LOGIKA TENANT
    String? parsedTenantId;
    if (json['tenantID'] is Map) {
      parsedTenantId = json['tenantID']['_id'];
    } else {
      parsedTenantId = json['tenantID'];
    }

    return Pengguna(
      id: json['_id'] ?? json['id'],
      nama: json['nama'] ?? 'Tanpa Nama',
      nomorHp: json['nomorHp'],
      pin: json['pin'],
      role: parsedRoleName,
      roleID: parsedRoleId,
      posisi: parsedPosisiName,
      posisiID: parsedPosisiId,
      tenantID: parsedTenantId,
      status: json['status'] ?? 'aktif',
      fotoKaryawan: json['fotoKaryawan'],
      tokenVersion: json['tokenVersion'] ?? 0,
      permissions: parsedPermissions, // Simpan permission
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'nama': nama,
      'status': status,
      'tokenVersion': tokenVersion,
    };
    if (id != null) data['_id'] = id;
    if (nomorHp != null) data['nomorHp'] = nomorHp;
    if (pin != null) data['pin'] = pin;
    if (roleID.isNotEmpty) data['roleID'] = roleID;
    if (posisiID != null) data['posisiID'] = posisiID;
    if (tenantID != null) data['tenantID'] = tenantID;
    if (fotoKaryawan != null) data['fotoKaryawan'] = fotoKaryawan;
    return data;
  }
}