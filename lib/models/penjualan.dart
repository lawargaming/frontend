import 'package:json_annotation/json_annotation.dart';

part 'penjualan.g.dart'; // Tambahkan ini

@JsonSerializable() // Tambahkan ini
class ItemPenjualan {
  final String produkID;
  final int jumlah;
  final double hargaSatuan;
  final double subTotal;

  ItemPenjualan({
    required this.produkID,
    required this.jumlah,
    required this.hargaSatuan,
    required this.subTotal,
  });

  // --- UBAH INI ---
  factory ItemPenjualan.fromJson(Map<String, dynamic> json) => _$ItemPenjualanFromJson(json);
  Map<String, dynamic> toJson() => _$ItemPenjualanToJson(this);
// --- AKHIR PERUBAHAN ---
}

@JsonSerializable(explicitToJson: true) // Tambahkan ini (dan explicitToJson)
class Penjualan {
  @JsonKey(name: '_id') // Tambahkan ini
  String? id;

  final String tanggalPenjualan;
  final String nomorFaktur;
  final double totalBiaya;
  final String namaPelanggan;
  final List<ItemPenjualan> itemPenjualan;
  final String? tenantID;
  final String statusPembayaran;
  final double sisaTagihan;

  Penjualan({
    this.id,
    required this.tanggalPenjualan,
    required this.nomorFaktur,
    required this.totalBiaya,
    required this.namaPelanggan,
    required this.itemPenjualan,
    this.tenantID,
    required this.statusPembayaran,
    required this.sisaTagihan,
  });

  // --- UBAH INI ---
  factory Penjualan.fromJson(Map<String, dynamic> json) => _$PenjualanFromJson(json);
  Map<String, dynamic> toJson() => _$PenjualanToJson(this);
// --- AKHIR PERUBAHAN ---
}