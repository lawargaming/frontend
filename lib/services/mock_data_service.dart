import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/profile.dart';

class MockDataService {
  static final MockDataService _instance = MockDataService._internal();
  factory MockDataService() => _instance;
  MockDataService._internal();

  List<Profile> _profiles = [];
  static const String _storageKey = "profiles_data";

  Future<void> init() async {
    await _loadProfilesFromDisk();
    if (_profiles.isEmpty) {
      _loadDefaultData();
      await _saveProfilesToDisk();
    }
  }

  Future<void> _saveProfilesToDisk() async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedData = jsonEncode(_profiles.map((p) => p.toJson()).toList());
    await prefs.setString(_storageKey, encodedData);
  }

  Future<void> _loadProfilesFromDisk() async {
    final prefs = await SharedPreferences.getInstance();
    final String? encodedData = prefs.getString(_storageKey);
    if (encodedData != null) {
      final List<dynamic> decodedData = jsonDecode(encodedData);
      _profiles = decodedData.map((item) => Profile.fromJson(item)).toList();
    }
  }

  void _loadDefaultData() {
     _profiles = [
      Profile(
        uniqueID: 'admin01',
        username: 'Super Admin',
        email: 'admin@example.com',
        role: 'admin',
        maxPrimaryDevices: 3,
        maxDevices: 3,
      ),
      Profile(
        uniqueID: 'user01',
        username: 'John Doe',
        email: 'john.doe@example.com',
        role: 'user',
        maxPrimaryDevices: 1,
        maxDevices: 2,
        devices: [
          DeviceItem(deviceId: 'Device-ABC-123', type: 'primary'),
        ],
        deviceHistory: [
          DeviceHistoryItem(
              deviceId: 'Device-ABC-123',
              type: 'secondary',
              action: 'added',
              timestamp: DateTime.now().subtract(const Duration(days: 10))),
        ],
      ),
    ];
  }

  Future<Profile?> login(String email, String password) async {
    await Future.delayed(const Duration(seconds: 1));
    try {
      final user = _profiles.firstWhere((p) => p.email == email.toLowerCase());
      return user;
    } catch (e) {
      return null;
    }
  }

  Future<void> registerDeviceOnLogin(String userId, String deviceId, String deviceModel) async {
    final profile = await getProfileById(userId);
    if (profile == null || profile.devices.any((d) => d.deviceId == deviceId)) return;
    if (profile.devices.length >= profile.maxDevices) return;

    final newDeviceType = profile.devices.isEmpty ? 'primary' : 'secondary';
    profile.devices.add(DeviceItem(deviceId: deviceId, type: newDeviceType));
    profile.deviceHistory.add(DeviceHistoryItem(
        deviceId: deviceId, type: newDeviceType, action: 'added', timestamp: DateTime.now()));
    
    await updateUserProfile(profile);
  }

  Future<List<Profile>> getAllProfiles() async {
    return _profiles.where((p) => p.role != 'admin').toList();
  }

  Future<Profile?> getProfileById(String uniqueID) async {
    try {
      return _profiles.firstWhere((p) => p.uniqueID == uniqueID);
    } catch (e) {
      return null;
    }
  }

  Future<bool> createNewUser(String username, String email, String password, int maxPrimary, int maxTotal) async {
    if (_profiles.any((p) => p.email == email.toLowerCase())) return false;
    
    _profiles.add(Profile(
        uniqueID: 'user${DateTime.now().millisecondsSinceEpoch}',
        username: username, email: email,
        maxPrimaryDevices: maxPrimary, maxDevices: maxTotal));
        
    await _saveProfilesToDisk();
    return true;
  }

  Future<void> updateUserProfile(Profile updatedProfile) async {
    final index = _profiles.indexWhere((p) => p.uniqueID == updatedProfile.uniqueID);
    if (index != -1) {
      _profiles[index] = updatedProfile;
      await _saveProfilesToDisk();
    }
  }
}
