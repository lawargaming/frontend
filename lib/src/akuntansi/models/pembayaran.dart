// [FILE: lib/src/akuntansi/models/pembayaran.dart]
// Model Pembayaran — selaras dengan backend _formatOutput()
// Fields: tenantID, akunKasID, penjualanID, metodePembayaranID,
//         noReferensi, tanggalBayar, gatewayPaymentID, qrString,
//         jumlahBayar, status, catatan

class Pembayaran {
  final String? id;
  final String? tenantID;
  final String penjualanID;
  final String metodePembayaranID;
  final String? akunKasID;           // Wajib jika status PAID
  final double jumlahBayar;
  final String status;               // PAID | PENDING | EXPIRED | FAILED
  final String? namaMetodePembayaran;
  final String? kategoriMetode;      // tunai / non-tunai
  final DateTime? tanggalBayar;
  final String? catatan;
  final String? noReferensi;
  final String? namaPelanggan;
  final String? gatewayPaymentID;    // ID dari payment gateway (Xendit, dll)
  final String? qrString;           // String QRIS untuk pembayaran

  Pembayaran({
    this.id,
    this.tenantID,
    required this.penjualanID,
    required this.metodePembayaranID,
    this.akunKasID,
    required this.jumlahBayar,
    this.status = 'PENDING',
    this.namaMetodePembayaran,
    this.kategoriMetode,
    this.tanggalBayar,
    this.catatan,
    this.noReferensi,
    this.namaPelanggan,
    this.gatewayPaymentID,
    this.qrString,
  });

  factory Pembayaran.fromJson(Map<String, dynamic> json) {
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
      akunKasID: json['akunKasID'] as String?,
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
      gatewayPaymentID: json['gatewayPaymentID'] as String?,
      qrString: json['qrString'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'penjualanID': penjualanID,
    'metodePembayaranID': metodePembayaranID,
    'jumlahBayar': jumlahBayar,
    'status': status,
    if (akunKasID != null) 'akunKasID': akunKasID,
    if (tanggalBayar != null) 'tanggalBayar': tanggalBayar!.toUtc().toIso8601String(),
    if (catatan != null && catatan!.isNotEmpty) 'catatan': catatan,
    if (gatewayPaymentID != null) 'gatewayPaymentID': gatewayPaymentID,
    if (qrString != null) 'qrString': qrString,
  };

  /// Helper: true jika status pembayaran sukses
  bool get isPaid => status == 'PAID';

  /// Helper: true jika masih menunggu
  bool get isPending => status == 'PENDING';
}
