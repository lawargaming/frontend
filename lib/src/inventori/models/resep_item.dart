import 'package:json_annotation/json_annotation.dart';

part 'resep_item.g.dart';

@JsonSerializable()
class ResepItem {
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