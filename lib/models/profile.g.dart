// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Profile _$ProfileFromJson(Map<String, dynamic> json) => Profile(
  uniqueID: json['_id'] as String,
  username: json['username'] as String,
  email: json['email'] as String,
  role: json['role'] as String? ?? 'client',
  maxPrimaryDevices: (json['maxPrimaryDevice'] as num?)?.toInt() ?? 1,
  maxDevices: (json['maxDevice'] as num?)?.toInt() ?? 1,
  devices: (json['device'] as List<dynamic>?)
      ?.map((e) => DeviceItem.fromJson(e as Map<String, dynamic>))
      .toList(),
  deviceHistory: (json['deviceHistory'] as List<dynamic>?)
      ?.map((e) => DeviceHistoryItem.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$ProfileToJson(Profile instance) => <String, dynamic>{
  '_id': instance.uniqueID,
  'username': instance.username,
  'email': instance.email,
  'role': instance.role,
  'maxPrimaryDevice': instance.maxPrimaryDevices,
  'maxDevice': instance.maxDevices,
  'device': instance.devices,
  'deviceHistory': instance.deviceHistory,
};

DeviceItem _$DeviceItemFromJson(Map<String, dynamic> json) => DeviceItem(
  deviceId: json['deviceID'] as String,
  type: json['type'] as String,
);

Map<String, dynamic> _$DeviceItemToJson(DeviceItem instance) =>
    <String, dynamic>{'deviceID': instance.deviceId, 'type': instance.type};

DeviceHistoryItem _$DeviceHistoryItemFromJson(Map<String, dynamic> json) =>
    DeviceHistoryItem(
      deviceId: json['deviceID'] as String,
      type: json['type'] as String,
      action: json['action'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );

Map<String, dynamic> _$DeviceHistoryItemToJson(DeviceHistoryItem instance) =>
    <String, dynamic>{
      'deviceID': instance.deviceId,
      'type': instance.type,
      'action': instance.action,
      'timestamp': instance.timestamp.toIso8601String(),
    };
