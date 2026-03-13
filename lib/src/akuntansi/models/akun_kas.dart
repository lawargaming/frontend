// Manual fromJson/toJson - no .g.dart needed
import 'dart:math';

class AkunKas {
  String? id;
  final String akunKasID;
  String namaAkun;
  double saldo;
  String tipeAkun;
  String status;
  String? nomorAkun;
  String? keterangan;
  final String? tenantID;

  AkunKas({
    this.id,
    required this.akunKasID,
    required this.namaAkun,
    required this.saldo,
    required this.tipeAkun,
    required this.status,
    this.nomorAkun,
    this.keterangan,
    this.tenantID,
  });

  factory AkunKas.fromJson(Map<String, dynamic> json) {
    double parseSaldo(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0;
    }

    return AkunKas(
      id: json['_id'] as String?,
      akunKasID: json['akunKasID'] as String? ?? '',
      namaAkun: json['namaAkun'] as String? ?? '',
      saldo: parseSaldo(json['saldo']),
      tipeAkun: json['tipeAkun'] as String? ?? '',
      status: json['status'] as String? ?? 'aktif',
      nomorAkun: json['nomorAkun'] as String?,
      keterangan: json['keterangan'] as String?,
      tenantID: json['tenantID'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'akunKasID': akunKasID,
      'namaAkun': namaAkun,
      'saldo': saldo,
      'tipeAkun': tipeAkun,
      'status': status,
    };
    if (id != null) data['_id'] = id;
    if (nomorAkun != null) data['nomorAkun'] = nomorAkun;
    if (keterangan != null) data['keterangan'] = keterangan;
    if (tenantID != null) data['tenantID'] = tenantID;
    return data;
  }
}

String generateAkunKasID() {
  final random = Random();
  final number = random.nextInt(999).toString().padLeft(3, '0');
  return 'AK$number';
}