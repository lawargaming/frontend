import 'package:json_annotation/json_annotation.dart';
import 'item_penjualan.dart'; // Import item penjualan

part 'penjualan.g.dart';

// --- HELPER PARSING ID ---
String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String?;
  }
  return null;
}

// --- HELPER DATE ---
DateTime? _dateFromJson(dynamic json) {
  if (json == null) return null;
  return DateTime.tryParse(json.toString());
}

@JsonSerializable(explicitToJson: true)
class Penjualan {
  @JsonKey(name: '_id')
  String? id;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  final String nomorFaktur;

  // Backend mengirim "dataPelanggan" (Object/String)
  @JsonKey(name: 'dataPelanggan', fromJson: _fieldFromJsonNullable)
  final String? pelangganID; // Di model kita simpan sebagai ID saja

  final String jenisPenjualan; // 'dine-in', 'takeaway', 'booking'

  @JsonKey(fromJson: _dateFromJson)
  final DateTime? tanggalPenjualan;

  @JsonKey(name: 'itemPenjualan', defaultValue: [])
  final List<ItemPenjualan> itemPenjualan;

  final String statusPembayaran; // 'UNPAID', 'PARTIAL', 'PAID'

  @JsonKey(name: 'totalHarga', defaultValue: 0)
  final double totalBiaya;

  @JsonKey(defaultValue: 0)
  final double sisaTagihan;

  Penjualan({
    this.id,
    this.tenantID,
    required this.nomorFaktur,
    this.pelangganID,
    required this.jenisPenjualan,
    this.tanggalPenjualan,
    required this.itemPenjualan,
    this.statusPembayaran = 'UNPAID',
    required this.totalBiaya,
    this.sisaTagihan = 0,
  });

  factory Penjualan.fromJson(Map<String, dynamic> json) => _$PenjualanFromJson(json);
  Map<String, dynamic> toJson() => _$PenjualanToJson(this);
}