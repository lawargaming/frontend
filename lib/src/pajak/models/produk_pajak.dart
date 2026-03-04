// [FILE: lib/src/pajak/models/produk_pajak.dart]
// Relasi Produk ↔ Pajak — matches backend produkPajakModel.js

class ProdukPajak {
  final String? id;
  final String produkID;
  final String pajakID;
  final String namaPajak;   // Snapshot nama saat assign
  final String? tenantID;
  final DateTime? createdAt;

  const ProdukPajak({
    this.id,
    required this.produkID,
    required this.pajakID,
    required this.namaPajak,
    this.tenantID,
    this.createdAt,
  });

  factory ProdukPajak.fromJson(Map<String, dynamic> json) {
    return ProdukPajak(
      id: json['_id'] as String?,
      produkID: _extractId(json['produkID']) ?? '',
      pajakID: _extractId(json['pajakID']) ?? '',
      namaPajak: json['namaPajak'] as String? ?? '',
      tenantID: _extractId(json['tenantID']),
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'produkID': produkID,
      'pajakID': pajakID,
    };
    if (tenantID != null) map['tenantID'] = tenantID;
    return map;
  }

  @override
  String toString() => 'ProdukPajak(produk=$produkID, pajak=$namaPajak)';

  static String? _extractId(dynamic value) {
    if (value == null) return null;
    if (value is String) return value;
    if (value is Map<String, dynamic>) return value['_id'] as String?;
    return null;
  }
}
