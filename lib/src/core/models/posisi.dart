// [TIMPA FILE: lib/src/core/models/posisi.dart]

import 'package:json_annotation/json_annotation.dart';

part 'posisi.g.dart';

@JsonSerializable()
class Posisi {
  @JsonKey(name: '_id')
  final String? id;
  final String namaPosisi;
  final String deskripsi;
  final String tenantID;

  Posisi({
    this.id,
    required this.namaPosisi,
    required this.deskripsi,
    required this.tenantID,
  });

  factory Posisi.fromJson(Map<String, dynamic> json) => _$PosisiFromJson(json);

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'namaPosisi': namaPosisi,
      'deskripsi': deskripsi,
      'tenantID': tenantID,
    };
    if (id != null && id!.isNotEmpty) {
      data['_id'] = id;
    }
    return data;
  }
}