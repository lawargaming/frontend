import 'package:json_annotation/json_annotation.dart';

part 'kategori.g.dart';

// --- HELPER UNTUK PARSING ID/OBJECT ---
String? _fieldFromJsonNullable(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String?;
  }
  return null;
}

@JsonSerializable()
class Kategori {
  @JsonKey(name: '_id')
  String? id;

  final String namaKategori;
  final String kodeKategori;
  final String? keterangan;

  // Backend mengirim tenantID sebagai ObjectId (bisa populated/tidak)
  @JsonKey(fromJson: _fieldFromJsonNullable)
  final String? tenantID;

  Kategori({
    this.id,
    required this.namaKategori,
    required this.kodeKategori,
    this.keterangan,
    this.tenantID,
  });

  factory Kategori.fromJson(Map<String, dynamic> json) => _$KategoriFromJson(json);
  Map<String, dynamic> toJson() => _$KategoriToJson(this);
}