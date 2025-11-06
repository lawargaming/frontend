import 'package:json_annotation/json_annotation.dart';

part 'posisi.g.dart';

@JsonSerializable()
class Posisi {
  @JsonKey(name: '_id')
  final String id;

  String namaPosisi;
  String deskripsi;
  String tenantID;

  Posisi({
    required this.id,
    required this.namaPosisi,
    required this.deskripsi,
    required this.tenantID,
  });

  factory Posisi.fromJson(Map<String, dynamic> json) => _$PosisiFromJson(json);
  Map<String, dynamic> toJson() => _$PosisiToJson(this);
}