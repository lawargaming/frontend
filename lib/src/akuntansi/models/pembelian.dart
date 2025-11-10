import 'package:json_annotation/json_annotation.dart';

part 'pembelian.g.dart'; // Tambahkan ini

@JsonSerializable() // Tambahkan ini
class ItemPembelian {
  final String? bahanBakuID;
  final int jumlahStok;
  final String satuan;
  final double hargaBeli;

  ItemPembelian({
    this.bahanBakuID,
    required this.jumlahStok,
    required this.satuan,
    required this.hargaBeli,
  });

  // --- UBAH INI ---
  factory ItemPembelian.fromJson(Map<String, dynamic> json) => _$ItemPembelianFromJson(json);
  Map<String, dynamic> toJson() => _$ItemPembelianToJson(this);
// --- AKHIR PERUBAHAN ---
}

@JsonSerializable(explicitToJson: true)
class Pembelian {
  @JsonKey(name: '_id')
  String? id;

  final String tanggal;
  final String? akunKasID;
  final double totalBiaya;
  final String supplier;
  final String? keterangan;
  final List<ItemPembelian> items;
  final String? tenantID;

  // --- PERUBAHAN: Tambahan FK dari diagram ---
  @JsonKey(name: 'dicatatOleh') // Sesuai diagram
  final String? penggunaID;
  final String? nomorFaktur;
  // --- AKHIR PERUBAHAN ---


  Pembelian({
    this.id,
    required this.tanggal,
    this.akunKasID,
    required this.totalBiaya,
    required this.supplier,
    this.keterangan,
    required this.items,
    this.tenantID,
    this.penggunaID, // Tambahkan di konstruktor
    this.nomorFaktur, // Tambahkan di konstruktor
  });

  factory Pembelian.fromJson(Map<String, dynamic> json) => _$PembelianFromJson(json);
  Map<String, dynamic> toJson() => _$PembelianToJson(this);
}