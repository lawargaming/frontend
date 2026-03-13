// Manual fromJson/toJson - no .g.dart needed

String? _idFromJson(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

class Aset {
  String? id;
  final String namaAset;
  final String? tipeAsetID;
  final String status;
  final String? tenantID;

  Aset({
    this.id,
    required this.namaAset,
    this.tipeAsetID,
    required this.status,
    this.tenantID,
  });

  factory Aset.fromJson(Map<String, dynamic> json) => Aset(
        id: json['_id'] as String?,
        namaAset: json['namaAset'] as String? ?? '',
        tipeAsetID: _idFromJson(json['tipeAsetID']),
        status: json['status'] as String? ?? 'tersedia',
        tenantID: _idFromJson(json['tenantID']),
      );

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'namaAset': namaAset,
      'status': status,
    };
    if (id != null) data['_id'] = id;
    if (tipeAsetID != null) data['tipeAsetID'] = tipeAsetID;
    if (tenantID != null) data['tenantID'] = tenantID;
    return data;
  }
}