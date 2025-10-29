import 'dart:convert';
import 'package:json_annotation/json_annotation.dart';

part 'profile.g.dart';

// Helper function to handle list serialization
List<T> listFromJson<T>(String? json, T Function(Map<String, dynamic>) fromJson) {
  if (json == null) return [];
  return (jsonDecode(json) as List).map((item) => fromJson(item)).toList();
}

@JsonSerializable()
class Profile {
  @JsonKey(name: '_id')
  final String uniqueID;
  String username;
  final String email;
  String role; // Field ini sudah ada

  @JsonKey(name: 'maxPrimaryDevice')
  int maxPrimaryDevices;

  @JsonKey(name: 'maxDevice')
  int maxDevices;

  @JsonKey(name: 'device')
  List<DeviceItem> devices;

  List<DeviceHistoryItem> deviceHistory;

  Profile({
    required this.uniqueID,
    required this.username,
    required this.email,
    this.role = 'client', // <-- PERUBAHAN DI SINI (dari 'user' ke 'client')
    this.maxPrimaryDevices = 1,
    this.maxDevices = 1,
    List<DeviceItem>? devices,
    List<DeviceHistoryItem>? deviceHistory,
  })  : devices = devices ?? [],
        deviceHistory = deviceHistory ?? [];

  factory Profile.fromJson(Map<String, dynamic> json) => _$ProfileFromJson(json);
  Map<String, dynamic> toJson() => _$ProfileToJson(this);
}

@JsonSerializable()
class DeviceItem {
  @JsonKey(name: 'deviceID') // Mapping
  final String deviceId;

  String type;

  // PERHATIAN: deviceModel dihapus karena tidak ada di API Anda
  // final String deviceModel;

  DeviceItem({
    required this.deviceId,
    required this.type,
    // required this.deviceModel,
  });

  factory DeviceItem.fromJson(Map<String, dynamic> json) => _$DeviceItemFromJson(json);
  Map<String, dynamic> toJson() => _$DeviceItemToJson(this);
}

@JsonSerializable()
class DeviceHistoryItem {
  @JsonKey(name: 'deviceID') // Mapping
  final String deviceId;
  final String type;
  final String action;
  final DateTime timestamp;

  DeviceHistoryItem({
    required this.deviceId,
    required this.type,
    required this.action,
    required this.timestamp,
  });

  factory DeviceHistoryItem.fromJson(Map<String, dynamic> json) => _$DeviceHistoryItemFromJson(json);
  Map<String, dynamic> toJson() => _$DeviceHistoryItemToJson(this);
}