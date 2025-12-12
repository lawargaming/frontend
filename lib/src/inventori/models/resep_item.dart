import 'package:json_annotation/json_annotation.dart';

part 'resep_item.g.dart';

// [PERBAIKAN] Ubah return type jadi String (bukan String?)
// dan berikan default value '' jika null.
String _fieldFromJson(dynamic jsonValue) {
  if (jsonValue == null) return '';
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String? ?? '';
  }
  return '';
}

@JsonSerializable()
class ResepItem {
  // Backend: "bahanBakuID" (ObjectId ref BahanBaku)
  // [PERBAIKAN] Gunakan helper yang baru (_fieldFromJson)
  @JsonKey(name: 'bahanBakuID', fromJson: _fieldFromJson)
  final String bahanBakuID;

  final int jumlah;
  final String satuan;

  ResepItem({
    required this.bahanBakuID,
    required this.jumlah,
    required this.satuan,
  });

  factory ResepItem.fromJson(Map<String, dynamic> json) => _$ResepItemFromJson(json);
  Map<String, dynamic> toJson() => _$ResepItemToJson(this);
}