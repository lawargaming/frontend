import 'dart:convert';
import 'package:json_annotation/json_annotation.dart';

part 'akun.g.dart';

List<T> listFromJson<T>(String? json, T Function(Map<String, dynamic>) fromJson) {
  if (json == null) return [];
  return (jsonDecode(json) as List).map((item) => fromJson(item)).toList();
}

String? _tenantIdFromJson(dynamic jsonValue) {
  if (jsonValue == null) return null;
  if (jsonValue is String) return jsonValue;
  if (jsonValue is Map<String, dynamic>) {
    return jsonValue['_id'] as String?;
  }
  return null;
}

@JsonSerializable()
class Akun { // <-- NAMA KELAS DIUBAH
  @JsonKey(name: '_id')
  final String id; // Diubah dari uniqueID

  @JsonKey(defaultValue: 'Tanpa Nama')
  String username;

  @JsonKey(defaultValue: 'Tanpa Email')
  final String email;

  @JsonKey(defaultValue: 'client')
  String role;

  @JsonKey(defaultValue: 1, name: 'maxPrimaryDevice')
  int maxPrimaryDevices;

  @JsonKey(defaultValue: 1, name: 'maxDevice')
  int maxDevices;

  @JsonKey(name: 'device', defaultValue: [])
  List<DeviceItem> devices;

  @JsonKey(defaultValue: [])
  List<DeviceHistoryItem> deviceHistory;

  @JsonKey(fromJson: _tenantIdFromJson)
  String? tenantID;

  Akun({ // <-- KONSTRUKTOR DIUBAH
    required this.id,
    required this.username,
    required this.email,
    this.role = 'client',
    this.maxPrimaryDevices = 1,
    this.maxDevices = 1,
    List<DeviceItem>? devices,
    List<DeviceHistoryItem>? deviceHistory,
    this.tenantID,
  })  : devices = devices ?? [],
        deviceHistory = deviceHistory ?? [];

  factory Akun.fromJson(Map<String, dynamic> json) => _$AkunFromJson(json);
  Map<String, dynamic> toJson() => _$AkunToJson(this);
}

// --- Sisa file tetap sama ---

@JsonSerializable()
class DeviceItem {
  @JsonKey(name: 'deviceID')
  final String deviceId;
  String type;

  DeviceItem({
    required this.deviceId,
    required this.type,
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
  final String timestamp;

  DeviceHistoryItem({
    required this.deviceId,
    required this.type,
    required this.action,
    required this.timestamp,
  });

  factory DeviceHistoryItem.fromJson(Map<String, dynamic> json) => _$DeviceHistoryItemFromJson(json);
  Map<String, dynamic> toJson() => _$DeviceHistoryItemToJson(this);
}