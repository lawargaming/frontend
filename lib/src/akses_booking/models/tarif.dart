import 'package:json_annotation/json_annotation.dart';

part 'tarif.g.dart';

// --- HELPER 1: Parsing List ID (Handle String/Object) ---
List<String> _listIdsFromJson(dynamic json) {
  if (json == null) return [];
  if (json is List) {
    return json.map((e) {
      if (e is String) return e;
      if (e is Map<String, dynamic>) return e['_id'] as String? ?? '';
      return '';
    }).where((e) => e.isNotEmpty).toList();
  }
  return [];
}

// --- HELPER 2: Parsing ID Tunggal ---
String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String?;
  }
  return null;
}

// --- HELPER 3: Parsing Angka Aman ---
int _toInt(dynamic json) => int.tryParse(json.toString()) ?? 0;
double _toDouble(dynamic json) => double.tryParse(json.toString()) ?? 0.0;

@JsonSerializable(explicitToJson: true)
class Tarif {
  @JsonKey(name: '_id')
  String? id;

  final String namaTarif;
  final String basisPerhitungan; // "per jam" atau "per sesi"

  @JsonKey(fromJson: _toDouble)
  final double harga;

  @JsonKey(fromJson: _toInt)
  final int durasiMinimum;

  // [UPDATE] Sekarang List<String> karena satu tarif bisa untuk banyak tipe aset
  @JsonKey(fromJson: _listIdsFromJson)
  List<String>? tipeAsetID;

  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  Tarif({
    this.id,
    required this.namaTarif,
    required this.basisPerhitungan,
    required this.harga,
    required this.durasiMinimum,
    this.tipeAsetID,
    this.tenantID,
  });

  factory Tarif.fromJson(Map<String, dynamic> json) => _$TarifFromJson(json);
  Map<String, dynamic> toJson() => _$TarifToJson(this);
}