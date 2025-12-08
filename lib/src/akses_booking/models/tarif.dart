import 'package:json_annotation/json_annotation.dart';

part 'tarif.g.dart';

String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) return jsonValue['_id'] as String?;
  return null;
}

@JsonSerializable()
class Tarif {
  @JsonKey(name: '_id')
  String? id;

  final String namaTarif;

  // Enum: "per jam", "per sesi"
  final String basisPerhitungan;

  final double harga;
  final String durasiMinimum;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  // Array of TipeAset IDs
  @JsonKey(defaultValue: [])
  final List<String>? tipeAsetID;

  Tarif({
    this.id,
    required this.namaTarif,
    required this.basisPerhitungan,
    required this.harga,
    required this.durasiMinimum,
    this.tenantID,
    this.tipeAsetID,
  });

  factory Tarif.fromJson(Map<String, dynamic> json) => _$TarifFromJson(json);
  Map<String, dynamic> toJson() => _$TarifToJson(this);
}