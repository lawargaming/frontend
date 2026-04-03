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
    // Extract namaAkunKas & akunKasID dari populated dataAkunKas object
    // Backend mengirim: { dataAkunKas: { _id: "...", namaAkun: "..." } }
    // BUKAN: { akunKasID: "..." } di top-level
    String? namaAkunKas;
    String? akunKasID;
    final dataAkunKas = json['dataAkunKas'];
    if (dataAkunKas is Map<String, dynamic>) {
      namaAkunKas = dataAkunKas['namaAkun'] as String?;
      // Primary: ambil dari dataAkunKas._id (populated object)
      akunKasID = dataAkunKas['_id'] as String?;
    }
    // Fallback: jika backend kirim akunKasID langsung sebagai string (tidak di-populate)
    akunKasID ??= json['akunKasID'] as String?;

    return MetodePembayaran(
      id: json['_id'] as String?,
      tenantID: json['tenantID'] as String?,
      namaPembayaran: json['namaPembayaran'] as String? ?? '',
      kategori: json['kategori'] as String? ?? 'manual',
      isAutomated: json['isAutomated'] as bool? ?? false,
      xenditChannelCode: json['xenditChannelCode'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      namaAkunKas: namaAkunKas,
      akunKasID: akunKasID,       // ← pakai variable yg sudah di-extract dari dataAkunKas._id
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
