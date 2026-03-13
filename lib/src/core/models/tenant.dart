// Manual fromJson/toJson - no .g.dart needed

class Tenant {
  final String id;
  final String namaToko;
  final String status;
  final String? alamat;
  final String? kota;
  final String? kodePos;
  final String? nomorTelepon;
  final String? emailBisnis;
  final String? logoUrl;
  final String? footerStruk;
  final String? idNPWP;
  final double persenPajak;
  final String tipePajak;
  final bool isSetupComplete;

  Tenant({
    required this.id,
    required this.namaToko,
    this.status = 'aktif',
    this.alamat,
    this.kota,
    this.kodePos,
    this.nomorTelepon,
    this.emailBisnis,
    this.logoUrl,
    this.footerStruk,
    this.idNPWP,
    this.persenPajak = 0,
    this.tipePajak = 'Sudah Termasuk (Inclusive)',
    this.isSetupComplete = false,
  });

  factory Tenant.fromJson(Map<String, dynamic> json) => Tenant(
        id: json['_id'] as String? ?? '',
        namaToko: json['namaToko'] as String? ?? '',
        status: json['status'] as String? ?? 'aktif',
        alamat: json['alamat'] as String?,
        kota: json['kota'] as String?,
        kodePos: json['kodePos'] as String?,
        nomorTelepon: json['nomorTelepon'] as String?,
        emailBisnis: json['emailBisnis'] as String?,
        logoUrl: json['logoUrl'] as String?,
        footerStruk: json['footerStruk'] as String?,
        idNPWP: json['idNPWP'] as String?,
        persenPajak: (json['persenPajak'] as num?)?.toDouble() ?? 0,
        tipePajak: json['tipePajak'] as String? ?? 'Sudah Termasuk (Inclusive)',
        isSetupComplete: json['isSetupComplete'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      '_id': id,
      'namaToko': namaToko,
      'status': status,
      'persenPajak': persenPajak,
      'tipePajak': tipePajak,
      'isSetupComplete': isSetupComplete,
    };
    if (alamat != null) data['alamat'] = alamat;
    if (kota != null) data['kota'] = kota;
    if (kodePos != null) data['kodePos'] = kodePos;
    if (nomorTelepon != null) data['nomorTelepon'] = nomorTelepon;
    if (emailBisnis != null) data['emailBisnis'] = emailBisnis;
    if (logoUrl != null) data['logoUrl'] = logoUrl;
    if (footerStruk != null) data['footerStruk'] = footerStruk;
    if (idNPWP != null) data['idNPWP'] = idNPWP;
    return data;
  }
}