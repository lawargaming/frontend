// Manual fromJson/toJson - no .g.dart needed

String? _idFromJson(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

DateTime _dateFromJsonReq(dynamic v) =>
    v != null ? DateTime.tryParse(v.toString()) ?? DateTime.now() : DateTime.now();

class Membership {
  String? id;
  final String? pelangganID;
  final String? paketMembershipID;
  final DateTime tanggalMulai;
  final DateTime tanggalKadaluarsa;
  final String status;
  final String? penjualanID;
  final String? tenantID;

  Membership({
    this.id,
    this.pelangganID,
    this.paketMembershipID,
    required this.tanggalMulai,
    required this.tanggalKadaluarsa,
    required this.status,
    this.penjualanID,
    this.tenantID,
  });

  factory Membership.fromJson(Map<String, dynamic> json) => Membership(
        id: json['_id'] as String?,
        pelangganID: _idFromJson(json['PelangganID']),
        paketMembershipID: _idFromJson(json['paketMembershipID']),
        tanggalMulai: _dateFromJsonReq(json['tanggalMulai']),
        tanggalKadaluarsa: _dateFromJsonReq(json['tanggalKadaluarsa']),
        status: json['status'] as String? ?? 'Aktif',
        penjualanID: _idFromJson(json['penjualanID']),
        tenantID: _idFromJson(json['tenantID']),
      );

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'tanggalMulai': tanggalMulai.toUtc().toIso8601String(),
      'tanggalKadaluarsa': tanggalKadaluarsa.toUtc().toIso8601String(),
      'status': status,
    };
    if (id != null) data['_id'] = id;
    if (pelangganID != null) data['PelangganID'] = pelangganID;
    if (paketMembershipID != null) data['paketMembershipID'] = paketMembershipID;
    if (penjualanID != null) data['penjualanID'] = penjualanID;
    if (tenantID != null) data['tenantID'] = tenantID;
    return data;
  }
}