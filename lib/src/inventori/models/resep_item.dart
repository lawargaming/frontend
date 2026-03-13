// Manual fromJson/toJson - no .g.dart needed

String _fieldFromJson(dynamic v) {
  if (v == null) return '';
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String? ?? '';
  return '';
}

class ResepItem {
  final String bahanBakuID;
  final int jumlah;
  final String satuan;

  ResepItem({
    required this.bahanBakuID,
    required this.jumlah,
    required this.satuan,
  });

  factory ResepItem.fromJson(Map<String, dynamic> json) => ResepItem(
        bahanBakuID: _fieldFromJson(json['bahanBakuID']),
        jumlah: (json['jumlah'] as num?)?.toInt() ?? 0,
        satuan: json['satuan'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'bahanBakuID': bahanBakuID,
        'jumlah': jumlah,
        'satuan': satuan,
      };
}