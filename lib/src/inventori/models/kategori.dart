// Manual fromJson/toJson - no .g.dart needed

String? _idFromJson(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

class Kategori {
  String? id;
  final String namaKategori;
  final String kodeKategori;
  final String? keterangan;
  final String? tenantID;

  Kategori({
    this.id,
    required this.namaKategori,
    required this.kodeKategori,
    this.keterangan,
    this.tenantID,
  });

  factory Kategori.fromJson(Map<String, dynamic> json) => Kategori(
        id: json['_id'] as String?,
        namaKategori: json['namaKategori'] as String? ?? '',
        kodeKategori: json['kodeKategori'] as String? ?? '',
        keterangan: json['keterangan'] as String?,
        tenantID: _idFromJson(json['tenantID']),
      );

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'namaKategori': namaKategori,
      'kodeKategori': kodeKategori,
    };
    if (id != null) data['_id'] = id;
    if (keterangan != null) data['keterangan'] = keterangan;
    if (tenantID != null) data['tenantID'] = tenantID;
    return data;
  }
}