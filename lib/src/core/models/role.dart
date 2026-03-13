// Manual fromJson/toJson - no .g.dart needed

String? _extractId(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

List<String> _extractPermissions(dynamic v) {
  if (v == null) return [];
  if (v is List) {
    return v.map((e) {
      if (e is String) return e;
      if (e is Map) return e['_id'] as String? ?? '';
      return '';
    }).where((e) => e.isNotEmpty).toList();
  }
  return [];
}

class Role {
  String? id;
  final String namaRole;
  final String? deskripsi;
  final String? tenantID;
  final List<String> permissionIDs;

  Role({
    this.id,
    required this.namaRole,
    this.deskripsi,
    this.tenantID,
    this.permissionIDs = const [],
  });

  factory Role.fromJson(Map<String, dynamic> json) => Role(
        id: json['_id'] as String?,
        namaRole: json['namaRole'] as String? ?? '',
        deskripsi: json['deskripsi'] as String?,
        tenantID: _extractId(json['tenantID']),
        permissionIDs: _extractPermissions(json['permissions']),
      );

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'namaRole': namaRole,
      'permissions': permissionIDs,
    };
    if (id != null) data['_id'] = id;
    if (deskripsi != null) data['deskripsi'] = deskripsi;
    if (tenantID != null) data['tenantID'] = tenantID;
    return data;
  }
}