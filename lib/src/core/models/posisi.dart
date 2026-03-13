// Manual fromJson/toJson - no .g.dart needed

class Posisi {
  final String? id;
  final String namaPosisi;
  final String deskripsi;
  final String tenantID;
  final String status;

  Posisi({
    this.id,
    required this.namaPosisi,
    required this.deskripsi,
    required this.tenantID,
    this.status = 'Aktif',
  });

  factory Posisi.fromJson(Map<String, dynamic> json) => Posisi(
        id: json['_id'] as String?,
        namaPosisi: json['namaPosisi'] as String? ?? '',
        deskripsi: json['deskripsi'] as String? ?? '',
        tenantID: json['tenantID'] as String? ?? '',
        status: json['status'] as String? ?? 'Aktif',
      );

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'namaPosisi': namaPosisi,
      'deskripsi': deskripsi,
      'tenantID': tenantID,
      'status': status,
    };
    if (id != null) data['_id'] = id;
    return data;
  }
}