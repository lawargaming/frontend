import 'package:json_annotation/json_annotation.dart';

part 'role.g.dart';

// Helper untuk menangani response _id dari MongoDB yang kadang objek/string
String? _idFromJson(dynamic json) {
  if (json == null) return null;
  if (json is String) return json;
  if (json is Map<String, dynamic>) return json['_id'] as String?;
  return null;
}

@JsonSerializable()
class Role {
  @JsonKey(name: '_id')
  String? id;

  final String namaRole; // Contoh: "Owner", "Karyawan", "Admin"
  final String? deskripsi;

  @JsonKey(fromJson: _idFromJson)
  final String? tenantID;

  Role({
    this.id,
    required this.namaRole,
    this.deskripsi,
    this.tenantID,
  });

  factory Role.fromJson(Map<String, dynamic> json) => _$RoleFromJson(json);
  Map<String, dynamic> toJson() => _$RoleToJson(this);
}