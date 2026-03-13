// [FILE: lib/src/akuntansi/models/pembayaran.dart]
// Manual fromJson/toJson - no build_runner needed

class Pembayaran {
  final String? id;
  final String? tenantID;
  final String penjualanID;
  final String metodePembayaranID;
  final double jumlahBayar;
  final String status; // 'PENDING', 'PAID', 'FAILED'
  final String? namaMetodePembayaran; // Populated field
  final String? kategoriMetode; // tunai / non-tunai
  final DateTime? tanggalBayar;
  final String? catatan;
  final String? noReferensi; // No. Faktur dari penjualan
  final String? namaPelanggan; // Nama pelanggan dari penjualan

  Pembayaran({
    this.id,
    this.tenantID,
    required this.penjualanID,
    required this.metodePembayaranID,
    required this.jumlahBayar,
    this.status = 'PENDING',
    this.namaMetodePembayaran,
    this.kategoriMetode,
    this.tanggalBayar,
    this.catatan,
    this.noReferensi,
    this.namaPelanggan,
  });

  factory Pembayaran.fromJson(Map<String, dynamic> json) {
    // Robust numerik parsing untuk field jumlahBayar
    double parseDouble(dynamic value) {
      if (value == null) return 0;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString()) ?? 0;
    }

    // Extract namaMetodePembayaran from populated dataMetode object
    String? namaMetode;
    String? kategori;
    final dataMetode = json['dataMetode'];
    if (dataMetode is Map<String, dynamic>) {
      namaMetode = dataMetode['namaPembayaran'] as String?;
      kategori = dataMetode['kategori'] as String?;
    }

    // Extract noReferensi & namaPelanggan from populated dataPenjualan
    String? noRef = json['noReferensi'] as String?;
    String? namaPelanggan;
    final dataPenjualan = json['dataPenjualan'];
    if (dataPenjualan is Map<String, dynamic>) {
      noRef ??= dataPenjualan['noReferensi'] as String?;
      namaPelanggan = dataPenjualan['namaPelanggan'] as String?;
    }

    return Pembayaran(
      id: json['_id'] as String?,
      tenantID: json['tenantID'] as String?,
      penjualanID: json['penjualanID'] as String? ?? '',
      metodePembayaranID: json['metodePembayaranID'] as String? ?? '',
      jumlahBayar: parseDouble(json['jumlahBayar']),
      status: json['status'] as String? ?? 'PENDING',
      namaMetodePembayaran: namaMetode,
      kategoriMetode: kategori,
      tanggalBayar: json['tanggalBayar'] != null
          ? DateTime.tryParse(json['tanggalBayar'].toString())
          : null,
      catatan: json['catatan'] as String?,
      noReferensi: noRef,
      namaPelanggan: namaPelanggan,
    );
  }

  Map<String, dynamic> toJson() => {
    'penjualanID': penjualanID,
    'metodePembayaranID': metodePembayaranID,
    'jumlahBayar': jumlahBayar,
    'status': status,
    if (tanggalBayar != null) 'tanggalBayar': tanggalBayar!.toUtc().toIso8601String(),
    if (catatan != null && catatan!.isNotEmpty) 'catatan': catatan,
  };
}
