import 'package:json_annotation/json_annotation.dart';

part 'role.g.dart';

String? _extractId(dynamic json) {
  if (json == null) return null;
  if (json is String) return json;
  if (json is Map<String, dynamic>) return json['_id'] as String?;
  return null;
}

List<String> _extractPermissions(dynamic jsonValue) {
  if (jsonValue == null) return [];
  if (jsonValue is List) {
    return jsonValue.map((e) {
      if (e is String) return e;
      if (e is Map) return e['_id'] as String; // Handle populated permission
      return '';
    }).where((e) => e.isNotEmpty).toList();
  }
  return [];
}

@JsonSerializable()
class Role {
  @JsonKey(name: '_id')
  String? id;

  final String namaRole;
  final String? deskripsi;

  @JsonKey(fromJson: _extractId)
  final String? tenantID;

  @JsonKey(name: 'permissions', fromJson: _extractPermissions, defaultValue: [])
  final List<String> permissionIDs;

  Role({
    this.id,
    required this.namaRole,
    this.deskripsi,
    this.tenantID,
    this.permissionIDs = const [],
  });

  factory Role.fromJson(Map<String, dynamic> json) => _$RoleFromJson(json);
  Map<String, dynamic> toJson() => _$RoleToJson(this);
}