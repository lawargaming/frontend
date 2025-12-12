import 'package:json_annotation/json_annotation.dart';

part 'bahan_baku.g.dart';

// Helper Stok (Backend number -> Dart int)
int _stokFromJson(dynamic json) {
  return int.tryParse(json.toString()) ?? 0;
}

// Helper ID/Object
String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String?;
  }
  return null;
}

@JsonSerializable()
class BahanBaku {
  @JsonKey(name: '_id')
  String? id;

  final String namaBahan;

  @JsonKey(fromJson: _stokFromJson)
  final int stok;

  final String satuan;

  // Backend mengirim tenantID sebagai ObjectId
  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  BahanBaku({
    this.id,
    required this.namaBahan,
    required this.stok,
    required this.satuan,
    this.tenantID,
  });

  factory BahanBaku.fromJson(Map<String, dynamic> json) => _$BahanBakuFromJson(json);
  Map<String, dynamic> toJson() => _$BahanBakuToJson(this);
}