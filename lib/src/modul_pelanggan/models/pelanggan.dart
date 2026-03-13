// Manual fromJson/toJson - no .g.dart needed

String? _idFromJson(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

class Pelanggan {
  String? id;
  final String namaPelanggan;
  final String tipePelanggan;
  final String? nomorHp;
  final String? email;
  final String? alamat;
  final double saldoPiutang;
  final double poinLoyalitas;
  final String? tenantID;

  Pelanggan({
    this.id,
    required this.namaPelanggan,
    required this.tipePelanggan,
    this.nomorHp,
    this.email,
    this.alamat,
    this.saldoPiutang = 0,
    this.poinLoyalitas = 0,
    this.tenantID,
  });

  factory Pelanggan.fromJson(Map<String, dynamic> json) => Pelanggan(
        id: json['_id'] as String?,
        namaPelanggan: json['namaPelanggan'] as String? ?? '',
        tipePelanggan: json['tipePelanggan'] as String? ?? 'umum',
        nomorHp: json['nomorHp'] as String?,
        email: json['email'] as String?,
        alamat: json['alamat'] as String?,
        saldoPiutang: (json['saldoPiutang'] as num?)?.toDouble() ?? 0,
        poinLoyalitas: (json['poinLoyalitas'] as num?)?.toDouble() ?? 0,
        tenantID: _idFromJson(json['tenantID']),
      );

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'namaPelanggan': namaPelanggan,
      'tipePelanggan': tipePelanggan,
    };
    if (id != null) data['_id'] = id;
    if (nomorHp != null) data['nomorHp'] = nomorHp;
    if (email != null) data['email'] = email;
    if (alamat != null) data['alamat'] = alamat;
    if (saldoPiutang != 0) data['saldoPiutang'] = saldoPiutang;
    if (poinLoyalitas != 0) data['poinLoyalitas'] = poinLoyalitas;
    if (tenantID != null) data['tenantID'] = tenantID;
    return data;
  }
}