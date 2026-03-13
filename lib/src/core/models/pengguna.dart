// Manual fromJson/toJson - no .g.dart needed

String? _extractId(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

String _extractRoleName(dynamic v) {
  if (v is Map<String, dynamic> && v.containsKey('namaRole')) {
    return v['namaRole'] as String;
  }
  return 'Staff';
}

String _extractPosisiName(dynamic v) {
  if (v is Map<String, dynamic> && v.containsKey('namaPosisi')) {
    return v['namaPosisi'] as String;
  }
  return '-';
}

List<String> _extractPermissionsFromRole(dynamic v) {
  if (v is Map<String, dynamic> && v['permissions'] is List) {
    return (v['permissions'] as List).map((e) {
      if (e is String) return e;
      if (e is Map) return e['_id'] as String? ?? '';
      return '';
    }).where((e) => e.isNotEmpty).toList();
  }
  return [];
}

class Pengguna {
  final String? id;
  final String nama;
  final String? nomorHp;
  final String? pin;
  final String? roleID;
  final String roleName;
  final String? posisiID;
  final String posisiName;
  final String? tenantID;
  final String status;
  final String? fotoKaryawan;
  final int tokenVersion;
  final List<String> permissions;
  List<String> grantedPermissions;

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

  factory Pengguna.empty() => Pengguna(nama: '', status: 'aktif');

  factory Pengguna.fromJson(Map<String, dynamic> json) {
    final rawRole = json['roleID'];

    return Pengguna(
      id: json['_id'] as String?,
      nama: json['nama'] as String? ?? 'Tanpa Nama',
      nomorHp: json['nomorHp'] as String?,
      pin: json['pin'] as String?,
      roleID: _extractId(rawRole),
      roleName: _extractRoleName(rawRole),
      posisiID: _extractId(json['posisiID']),
      posisiName: _extractPosisiName(json['posisiID']),
      tenantID: _extractId(json['tenantID']),
      status: json['status'] as String? ?? 'aktif',
      fotoKaryawan: json['fotoKaryawan'] as String?,
      tokenVersion: json['tokenVersion'] as int? ?? 0,
      permissions: _extractPermissionsFromRole(rawRole),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'nama': nama,
      'status': status,
      'tokenVersion': tokenVersion,
    };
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