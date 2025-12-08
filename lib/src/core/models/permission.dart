import 'package:json_annotation/json_annotation.dart';

part 'permission.g.dart';

@JsonSerializable()
class Permission {
  @JsonKey(name: '_id')
  final String id;
  final String nama;
  final String grup;

  Permission({required this.id, required this.nama, required this.grup});

  factory Permission.fromJson(Map<String, dynamic> json) => _$PermissionFromJson(json);
  Map<String, dynamic> toJson() => _$PermissionToJson(this);
}