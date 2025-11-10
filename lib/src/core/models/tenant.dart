import 'package:json_annotation/json_annotation.dart';

part 'tenant.g.dart'; // File ini akan digenerate

@JsonSerializable()
class Tenant {
  @JsonKey(name: '_id')
  final String id;

  String namaToko;
  String status; // "aktif" atau "non-aktif"
  String? alamat;

  Tenant({
    required this.id,
    required this.namaToko,
    required this.status,
    this.alamat,
  });

  factory Tenant.fromJson(Map<String, dynamic> json) => _$TenantFromJson(json);
  Map<String, dynamic> toJson() => _$TenantToJson(this);
}