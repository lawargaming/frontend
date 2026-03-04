import 'dart:convert';
import 'package:json_annotation/json_annotation.dart';

part 'akun.g.dart';

// Helper: Handle response ObjectId yang bisa berupa String atau Map
String? _extractId(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) return jsonValue['_id'] as String?;
  return null;
}

@JsonSerializable()
class Akun {
  @JsonKey(name: '_id')
  final String id;

  @JsonKey(defaultValue: 'Tanpa Nama')
  String username;

  @JsonKey(defaultValue: 'Tanpa Email')
  final String email;

  @JsonKey(defaultValue: 'client')
  String role; // "client" atau "admin"

  @JsonKey(fromJson: _extractId)
  String? roleID; // ID Role untuk Owner Toko

  @JsonKey(defaultValue: 1, name: 'maxPrimaryDevice')
  int maxPrimaryDevices;

  @JsonKey(defaultValue: 1, name: 'maxDevice')
  int maxDevices;

  @JsonKey(name: 'device', defaultValue: [])
  List<DeviceItem> devices;

  @JsonKey(defaultValue: [])
  List<DeviceHistoryItem> deviceHistory;

  @JsonKey(fromJson: _extractId)
  String? tenantID;

  @JsonKey(includeFromJson: false, includeToJson: false)
  List<String> permissions; // Client-side populated permissions (Names, not IDs)

  Akun({
    required this.id,
    required this.username,
    required this.email,
    this.role = 'client',
    this.roleID,
    this.maxPrimaryDevices = 1,
    this.maxDevices = 1,
    List<DeviceItem>? devices,
    List<DeviceHistoryItem>? deviceHistory,
    this.tenantID,
    List<String>? permissions,
  })  : devices = devices ?? [],
        deviceHistory = deviceHistory ?? [],
        permissions = permissions ?? [];

  factory Akun.fromJson(Map<String, dynamic> json) => _$AkunFromJson(json);
  Map<String, dynamic> toJson() => _$AkunToJson(this);
}

@JsonSerializable()
class DeviceItem {
  @JsonKey(name: 'deviceID')
  final String deviceId;
  final String type; // "primary" or "secondary"

  @JsonKey(defaultValue: 0)
  final int tokenVersion;

  final DateTime? lastUsed;

  DeviceItem({
    required this.deviceId,
    required this.type,
    this.tokenVersion = 0,
    this.lastUsed,
  });

  factory DeviceItem.fromJson(Map<String, dynamic> json) => _$DeviceItemFromJson(json);
  Map<String, dynamic> toJson() => _$DeviceItemToJson(this);
}

@JsonSerializable()
class DeviceHistoryItem {
  @JsonKey(name: 'deviceID')
  final String deviceId;
  final String type;
  final String action;
  final DateTime? timestamp;

  DeviceHistoryItem({
    required this.deviceId,
    required this.type,
    required this.action,
    this.timestamp,
  });

  factory DeviceHistoryItem.fromJson(Map<String, dynamic> json) => _$DeviceHistoryItemFromJson(json);
  Map<String, dynamic> toJson() => _$DeviceHistoryItemToJson(this);
}