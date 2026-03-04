import 'package:json_annotation/json_annotation.dart';

part 'posisi.g.dart';

@JsonSerializable()
class Posisi {
  @JsonKey(name: '_id')
  final String? id;

  final String namaPosisi;
  final String deskripsi;
  final String tenantID;

  @JsonKey(defaultValue: 'Aktif')
  final String status; // "Aktif" atau "Non-Aktif"

  Posisi({
    this.id,
    required this.namaPosisi,
    required this.deskripsi,
    required this.tenantID,
    this.status = 'Aktif',
  });

  factory Posisi.fromJson(Map<String, dynamic> json) => _$PosisiFromJson(json);

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'namaPosisi': namaPosisi,
      'deskripsi': deskripsi,
      'tenantID': tenantID,
      'status': status,
    };
    if (id != null) data['_id'] = id;
    return data;
  }
}