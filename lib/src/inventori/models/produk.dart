import 'package:json_annotation/json_annotation.dart';
import 'resep_item.dart';

part 'produk.g.dart';

// Helper ID/Object
String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String?;
  }
  return null;
}

@JsonSerializable(explicitToJson: true)
class Produk {
  @JsonKey(name: '_id')
  String? id;

  final String namaProduk;

  @JsonKey(defaultValue: 0)
  final int? stok;

  @JsonKey(defaultValue: 0)
  final double? hargaDasar;

  @JsonKey(defaultValue: 0)
  final double? hargaJual;

  @JsonKey(name: 'gambarProduk')
  final String? gambar;

  final String? keterangan;

  // Relasi ke Kategori & Tenant
  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? kategoriID;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  // Embedded Array Resep
  @JsonKey(defaultValue: [])
  final List<ResepItem> resep;

  Produk({
    this.id,
    required this.namaProduk,
    this.stok,
    this.hargaDasar,
    this.hargaJual,
    this.kategoriID,
    this.keterangan,
    this.gambar,
    this.tenantID,
    required this.resep,
  });

  factory Produk.fromJson(Map<String, dynamic> json) => _$ProdukFromJson(json);
  Map<String, dynamic> toJson() => _$ProdukToJson(this);
}