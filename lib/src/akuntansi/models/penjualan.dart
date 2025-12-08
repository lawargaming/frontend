import 'package:json_annotation/json_annotation.dart';

part 'penjualan.g.dart'; // Tambahkan ini
// Fungsi helper ini SUDAH BENAR. Biarkan saja.
String? _idFromJson(dynamic json) {
  if (json == null) return null;
  if (json is String) return json;
  if (json is Map<String, dynamic>) {
    return json['_id'] as String?;
  }
  return null;
}
@JsonSerializable()
class ItemPenjualan {
  @JsonKey(fromJson: _idFromJson)
  final String? produkID;

  final String namaProduk;
  final int jumlah;
  final double hargaJual;

  // --- PERBAIKAN 1: Case Mismatch ---
  @JsonKey(name: 'subtotal') // Sesuaikan dengan JSON dari backend
  final double subTotal;
  // --- AKHIR PERBAIKAN ---

  // --- PERBAIKAN 2: Field Hilang (dibuat nullable) ---
  final double? hargaKotor; // Dibuat nullable

  @JsonKey(fromJson: _idFromJson)
  final String? sesiBookingID;

  @JsonKey(fromJson: _idFromJson)
  final String? diskonID;

  // Diberi nilai default jika null
  @JsonKey(defaultValue: 0.0)
  final double jumlahDiskon;
  // --- AKHIR PERBAIKAN ---

  ItemPenjualan({
    this.produkID,
    required this.namaProduk,
    required this.jumlah,
    required this.hargaJual,
    required this.subTotal,
    this.hargaKotor, // Dibuat opsional
    this.sesiBookingID,
    this.diskonID,
    this.jumlahDiskon = 0,
  });

  factory ItemPenjualan.fromJson(Map<String, dynamic> json) => _$ItemPenjualanFromJson(json);
  Map<String, dynamic> toJson() => _$ItemPenjualanToJson(this);
}

@JsonSerializable(explicitToJson: true)
class Penjualan {
  @JsonKey(name: '_id', includeIfNull: false)
  String? id;

  final String jenisPenjualan; // Wajib: 'booking', 'dine-in', dll
  final String tanggalPenjualan;
  final String nomorFaktur;

  @JsonKey(name: 'totalHarga')
  final double totalBiaya;

  final String namaPelanggan;

  @JsonKey(name: 'itemPenjualan')
  final List<ItemPenjualan> itemPenjualan;

  @JsonKey(fromJson: _idFromJson)
  final String? tenantID;

  final String statusPembayaran;
  final double sisaTagihan;

  @JsonKey(fromJson: _idFromJson)
  final String? penggunaID;

  @JsonKey(fromJson: _idFromJson)
  final String? sesiBookingID;

  Penjualan({
    this.id,
    required this.tanggalPenjualan,
    required this.nomorFaktur,
    required this.jenisPenjualan, // <--- Tambahkan ini
    required this.totalBiaya,
    required this.namaPelanggan,
    required this.itemPenjualan,
    this.tenantID,
    required this.statusPembayaran,
    required this.sisaTagihan,
    this.penggunaID,
    this.sesiBookingID,
  });

  factory Penjualan.fromJson(Map<String, dynamic> json) => _$PenjualanFromJson(json);
  Map<String, dynamic> toJson() => _$PenjualanToJson(this);
}