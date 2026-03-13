// Manual fromJson/toJson - no .g.dart needed

String? _extractId(dynamic v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is Map<String, dynamic>) return v['_id'] as String?;
  return null;
}

DateTime? _dateFromJson(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString());
}

class Akun {
  final String id;
  String username;
  final String email;
  String role;
  String? roleID;
  int maxPrimaryDevices;
  int maxDevices;
  List<DeviceItem> devices;
  List<DeviceHistoryItem> deviceHistory;
  String? tenantID;
  List<String> permissions; // client-side computed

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

  factory Akun.fromJson(Map<String, dynamic> json) {
    final rawDevices = json['device'];
    List<DeviceItem> devs = [];
    if (rawDevices is List) {
      devs = rawDevices.map((e) => DeviceItem.fromJson(e as Map<String, dynamic>)).toList();
    }

    final rawHistory = json['deviceHistory'];
    List<DeviceHistoryItem> history = [];
    if (rawHistory is List) {
      history = rawHistory
          .map((e) => DeviceHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    return Akun(
      id: json['_id'] as String? ?? '',
      username: json['username'] as String? ?? 'Tanpa Nama',
      email: json['email'] as String? ?? 'Tanpa Email',
      role: json['role'] as String? ?? 'client',
      roleID: _extractId(json['roleID']),
      maxPrimaryDevices: json['maxPrimaryDevice'] as int? ?? 1,
      maxDevices: json['maxDevice'] as int? ?? 1,
      devices: devs,
      deviceHistory: history,
      tenantID: _extractId(json['tenantID']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      '_id': id,
      'username': username,
      'email': email,
      'role': role,
      'maxPrimaryDevice': maxPrimaryDevices,
      'maxDevice': maxDevices,
      'device': devices.map((e) => e.toJson()).toList(),
      'deviceHistory': deviceHistory.map((e) => e.toJson()).toList(),
    };
    if (roleID != null) data['roleID'] = roleID;
    if (tenantID != null) data['tenantID'] = tenantID;
    return data;
  }
}

class DeviceItem {
  final String deviceId;
  final String type;
  final int tokenVersion;
  final DateTime? lastUsed;

  DeviceItem({
    required this.deviceId,
    required this.type,
    this.tokenVersion = 0,
    this.lastUsed,
  });

  factory DeviceItem.fromJson(Map<String, dynamic> json) => DeviceItem(
        deviceId: json['deviceID'] as String? ?? '',
        type: json['type'] as String? ?? 'secondary',
        tokenVersion: json['tokenVersion'] as int? ?? 0,
        lastUsed: _dateFromJson(json['lastUsed']),
      );

  Map<String, dynamic> toJson() => {
        'deviceID': deviceId,
        'type': type,
        'tokenVersion': tokenVersion,
        if (lastUsed != null) 'lastUsed': lastUsed!.toIso8601String(),
      };
}

class DeviceHistoryItem {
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

  factory DeviceHistoryItem.fromJson(Map<String, dynamic> json) => DeviceHistoryItem(
        deviceId: json['deviceID'] as String? ?? '',
        type: json['type'] as String? ?? '',
        action: json['action'] as String? ?? '',
        timestamp: _dateFromJson(json['timestamp']),
      );

  Map<String, dynamic> toJson() => {
        'deviceID': deviceId,
        'type': type,
        'action': action,
        if (timestamp != null) 'timestamp': timestamp!.toIso8601String(),
      };
}