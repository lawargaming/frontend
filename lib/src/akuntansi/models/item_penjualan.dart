// Manual fromJson/toJson - no .g.dart needed

String? _idFromJson(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

double _numToDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

class ItemPenjualan {
  final String? sesiBookingID;
  final String? produkID;
  final String namaProduk;
  final int jumlah;
  final double hargaJual;
  final double subTotal;
  final double jumlahDiskon;
  final double total;
  final double jumlahPajak;
  final double totalharga;

  ItemPenjualan({
    this.sesiBookingID,
    this.produkID,
    required this.namaProduk,
    required this.jumlah,
    this.hargaJual = 0,
    this.subTotal = 0,
    this.jumlahDiskon = 0,
    this.total = 0,
    this.jumlahPajak = 0,
    this.totalharga = 0,
  });

  factory ItemPenjualan.fromJson(Map<String, dynamic> json) {
    return ItemPenjualan(
      sesiBookingID: _idFromJson(json['sesiBookingID']),
      produkID: _idFromJson(json['produkID']),
      namaProduk: json['namaProduk'] as String? ?? '',
      jumlah: (json['jumlah'] as num?)?.toInt() ?? 0,
      hargaJual: _numToDouble(json['hargaJual']),
      subTotal: _numToDouble(json['subTotal']),
      jumlahDiskon: _numToDouble(json['jumlahDiskon']),
      total: _numToDouble(json['total']),
      jumlahPajak: _numToDouble(json['jumlahPajak']),
      totalharga: _numToDouble(json['totalharga']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'namaProduk': namaProduk,
      'jumlah': jumlah,
      'hargaJual': hargaJual,
    };
    if (sesiBookingID != null) data['sesiBookingID'] = sesiBookingID;
    if (produkID != null) data['produkID'] = produkID;
    return data;
  }
}