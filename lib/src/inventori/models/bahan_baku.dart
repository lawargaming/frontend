// Manual fromJson/toJson - no .g.dart needed

String? _idFromJson(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

int _stokFromJson(dynamic v) => int.tryParse(v.toString()) ?? 0;

class BahanBaku {
  String? id;
  final String namaBahan;
  final int stok;
  final String satuan;
  final String? tenantID;

  BahanBaku({
    this.id,
    required this.namaBahan,
    required this.stok,
    required this.satuan,
    this.tenantID,
  });

  factory BahanBaku.fromJson(Map<String, dynamic> json) => BahanBaku(
        id: json['_id'] as String?,
        namaBahan: json['namaBahan'] as String? ?? '',
        stok: _stokFromJson(json['stok']),
        satuan: json['satuan'] as String? ?? '',
        tenantID: _idFromJson(json['tenantID']),
      );

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'namaBahan': namaBahan,
      'stok': stok,
      'satuan': satuan,
    };
    if (id != null) data['_id'] = id;
    if (tenantID != null) data['tenantID'] = tenantID;
    return data;
  }
}