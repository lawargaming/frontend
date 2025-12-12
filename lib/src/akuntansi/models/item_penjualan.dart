import 'package:json_annotation/json_annotation.dart';

part 'item_penjualan.g.dart';

// --- HELPER PARSING ID ---
String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String?;
  }
  return null;
}

// --- HELPER UNTUK BACA DISKON (Dual Key) ---
// Backend mengirim 'dataDiskon' tapi minta 'diskonID' saat create
Object? _readDiskonID(Map json, String key) {
  return json['diskonID'] ?? json['dataDiskon'];
}

@JsonSerializable()
class ItemPenjualan {
  @JsonKey(name: 'produkID', fromJson: _fieldFromJsonNullable)
  final String? produkID;

  final String namaProduk;

  @JsonKey(name: 'sesiBookingID', fromJson: _fieldFromJsonNullable)
  final String? sesiBookingID;

  final int jumlah;
  final double hargaJual;

  // Baca dari 'diskonID' atau 'dataDiskon'
  @JsonKey(name: 'diskonID', fromJson: _fieldFromJsonNullable, readValue: _readDiskonID)
  final String? diskonID;

  @JsonKey(defaultValue: 0)
  final double jumlahDiskon;

  @JsonKey(defaultValue: 0)
  final double hargaKotor;

  @JsonKey(name: 'subtotal', defaultValue: 0)
  final double subTotal;

  ItemPenjualan({
    this.produkID,
    required this.namaProduk,
    this.sesiBookingID,
    required this.jumlah,
    required this.hargaJual,
    this.diskonID,
    this.jumlahDiskon = 0,
    this.hargaKotor = 0,
    this.subTotal = 0,
  });

  factory ItemPenjualan.fromJson(Map<String, dynamic> json) => _$ItemPenjualanFromJson(json);
  Map<String, dynamic> toJson() => _$ItemPenjualanToJson(this);
}