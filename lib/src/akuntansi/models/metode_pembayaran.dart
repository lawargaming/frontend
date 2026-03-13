// [FILE: lib/src/akuntansi/models/metode_pembayaran.dart]
// Manual fromJson/toJson - no build_runner needed

class MetodePembayaran {
  final String? id;
  final String? tenantID;
  final String namaPembayaran;
  final String kategori; // 'tunai', 'non-tunai'
  final bool isAutomated;
  final String? xenditChannelCode;
  final bool isActive;
  final String? namaAkunKas; // Extracted from populated dataAkunKas
  final String? akunKasID; // Added 

  MetodePembayaran({
    this.id,
    this.tenantID,
    required this.namaPembayaran,
    required this.kategori,
    this.isAutomated = false,
    this.xenditChannelCode,
    this.isActive = true,
    this.namaAkunKas,
    this.akunKasID,
  });

  factory MetodePembayaran.fromJson(Map<String, dynamic> json) {
    // Extract namaAkunKas from populated dataAkunKas object safely
    String? namaAkunKas;
    final dataAkunKas = json['dataAkunKas'];
    if (dataAkunKas is Map<String, dynamic>) {
      namaAkunKas = dataAkunKas['namaAkun'] as String?;
    }

    return MetodePembayaran(
      id: json['_id'] as String?,
      tenantID: json['tenantID'] as String?,
      namaPembayaran: json['namaPembayaran'] as String? ?? '',
      kategori: json['kategori'] as String? ?? 'manual',
      isAutomated: json['isAutomated'] as bool? ?? false,
      xenditChannelCode: json['xenditChannelCode'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      namaAkunKas: namaAkunKas,
      akunKasID: json['akunKasID'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) '_id': id,
    'namaPembayaran': namaPembayaran,
    'kategori': kategori,
    'isAutomated': isAutomated,
    'isActive': isActive,
    if (xenditChannelCode != null) 'xenditChannelCode': xenditChannelCode,
    if (akunKasID != null) 'akunKasID': akunKasID,
  };

  @override
  String toString() => 'MetodePembayaran($namaPembayaran, $kategori)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MetodePembayaran && other.id == id && other.namaPembayaran == namaPembayaran;

  @override
  int get hashCode => Object.hash(id, namaPembayaran);
}
