// Manual fromJson/toJson - no .g.dart needed

String? _idFromJson(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

class PaketMembership {
  String? id;
  final String namaPaket;
  final double harga;
  final int durasiHari;
  final String? deskripsi;
  final String status;
  final String? tenantID;

  PaketMembership({
    this.id,
    required this.namaPaket,
    required this.harga,
    required this.durasiHari,
    this.deskripsi,
    required this.status,
    this.tenantID,
  });

  factory PaketMembership.fromJson(Map<String, dynamic> json) => PaketMembership(
        id: json['_id'] as String?,
        namaPaket: json['namaPaket'] as String? ?? '',
        harga: (json['harga'] as num?)?.toDouble() ?? 0,
        durasiHari: json['durasiHari'] as int? ?? 0,
        deskripsi: json['deskripsi'] as String?,
        status: json['status'] as String? ?? 'Aktif',
        tenantID: _idFromJson(json['tenantID']),
      );

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'namaPaket': namaPaket,
      'harga': harga,
      'durasiHari': durasiHari,
      'status': status,
    };
    if (id != null) data['_id'] = id;
    if (deskripsi != null) data['deskripsi'] = deskripsi;
    if (tenantID != null) data['tenantID'] = tenantID;
    return data;
  }
}