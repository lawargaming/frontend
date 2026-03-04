// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'akun.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Akun _$AkunFromJson(Map<String, dynamic> json) => Akun(
  id: json['_id'] as String,
  username: json['username'] as String? ?? 'Tanpa Nama',
  email: json['email'] as String? ?? 'Tanpa Email',
  role: json['role'] as String? ?? 'client',
  roleID: _extractId(json['roleID']),
  maxPrimaryDevices: (json['maxPrimaryDevice'] as num?)?.toInt() ?? 1,
  maxDevices: (json['maxDevice'] as num?)?.toInt() ?? 1,
  devices:
      (json['device'] as List<dynamic>?)
          ?.map((e) => DeviceItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  deviceHistory:
      (json['deviceHistory'] as List<dynamic>?)
          ?.map((e) => DeviceHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  tenantID: _extractId(json['tenantID']),
);

Map<String, dynamic> _$AkunToJson(Akun instance) => <String, dynamic>{
  '_id': instance.id,
  'username': instance.username,
  'email': instance.email,
  'role': instance.role,
  'roleID': instance.roleID,
  'maxPrimaryDevice': instance.maxPrimaryDevices,
  'maxDevice': instance.maxDevices,
  'device': instance.devices,
  'deviceHistory': instance.deviceHistory,
  'tenantID': instance.tenantID,
};

DeviceItem _$DeviceItemFromJson(Map<String, dynamic> json) => DeviceItem(
  deviceId: json['deviceID'] as String,
  type: json['type'] as String,
  tokenVersion: (json['tokenVersion'] as num?)?.toInt() ?? 0,
  lastUsed: json['lastUsed'] == null
      ? null
      : DateTime.parse(json['lastUsed'] as String),
);

Map<String, dynamic> _$DeviceItemToJson(DeviceItem instance) =>
    <String, dynamic>{
      'deviceID': instance.deviceId,
      'type': instance.type,
      'tokenVersion': instance.tokenVersion,
      'lastUsed': instance.lastUsed?.toIso8601String(),
    };

DeviceHistoryItem _$DeviceHistoryItemFromJson(Map<String, dynamic> json) =>
    DeviceHistoryItem(
      deviceId: json['deviceID'] as String,
      type: json['type'] as String,
      action: json['action'] as String,
      timestamp: json['timestamp'] == null
          ? null
          : DateTime.parse(json['timestamp'] as String),
    );

Map<String, dynamic> _$DeviceHistoryItemToJson(DeviceHistoryItem instance) =>
    <String, dynamic>{
      'deviceID': instance.deviceId,
      'type': instance.type,
      'action': instance.action,
      'timestamp': instance.timestamp?.toIso8601String(),
    };
