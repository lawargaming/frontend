// Manual fromJson/toJson - no .g.dart needed

String? _idFromJson(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

DateTime? _dateFromJson(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString())?.toLocal();
}

DateTime _dateFromJsonReq(dynamic v) =>
    v != null ? DateTime.tryParse(v.toString())?.toLocal() ?? DateTime.now() : DateTime.now();

class SesiBooking {
  String? id;
  final String? tenantID;
  final String? penggunaID;
  final String? dataPelanggan;
  final String? asetID;
  final String? tarifID;
  final String? penjualanID;
  final DateTime waktuMulai;
  final DateTime? waktuSelesai;
  final int? durasiMenit;
  final double? totalBiaya;
  final String status;

  SesiBooking({
    this.id,
    this.tenantID,
    this.penggunaID,
    this.dataPelanggan,
    this.asetID,
    this.tarifID,
    this.penjualanID,
    required this.waktuMulai,
    this.waktuSelesai,
    this.durasiMenit,
    this.totalBiaya,
    this.status = 'Aktif',
  });

  factory SesiBooking.fromJson(Map<String, dynamic> json) => SesiBooking(
        id: json['_id'] as String?,
        tenantID: _idFromJson(json['tenantID']),
        penggunaID: _idFromJson(json['penggunaID']),
        dataPelanggan: _idFromJson(json['dataPelanggan']),
        asetID: _idFromJson(json['dataAset']),
        tarifID: _idFromJson(json['tarifID']),
        penjualanID: _idFromJson(json['dataPenjualan']),
        waktuMulai: _dateFromJsonReq(json['waktuMulai']),
        waktuSelesai: _dateFromJson(json['waktuSelesai']),
        durasiMenit: json['durasiMenit'] as int?,
        totalBiaya: (json['totalBiaya'] as num?)?.toDouble(),
        status: json['status'] as String? ?? 'Aktif',
      );

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'waktuMulai': waktuMulai.toUtc().toIso8601String(),
      'status': status,
    };
    if (id != null) data['_id'] = id;
    if (tenantID != null) data['tenantID'] = tenantID;
    if (penggunaID != null) data['penggunaID'] = penggunaID;
    if (dataPelanggan != null) data['dataPelanggan'] = dataPelanggan;
    if (asetID != null) data['dataAset'] = asetID;
    if (tarifID != null) data['tarifID'] = tarifID;
    if (penjualanID != null) data['dataPenjualan'] = penjualanID;
    if (waktuSelesai != null) {
      data['waktuSelesai'] = waktuSelesai!.toUtc().toIso8601String();
    }
    // Do NOT send durasiMenit / totalBiaya — backend calculates them
    return data;
  }
}