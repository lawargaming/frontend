import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/profile.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final String _baseUrl = "https://h5r6dkv0-4000.asse.devtunnels.ms/api/profil";

  final Map<String, String> _headers = {
    'Content-Type': 'application/json; charset=UTF-8',
  };

  Future<Profile?> login(String email, String password) async {
    // API Anda tidak memiliki endpoint login.
    // Kita akan meniru logika mock: ambil semua, lalu cari berdasarkan email.
    // INI SANGAT TIDAK AMAN DAN TIDAK EFISIEN UNTUK PRODUKSI.
    // Seharusnya ada endpoint POST /login yang aman.
    try {
      final response = await http.get(Uri.parse(_baseUrl));
      if (response.statusCode == 200) {
        final List<dynamic> allProfilesJson = jsonDecode(response.body);
        final List<Profile> allProfiles = allProfilesJson.map((json) => Profile.fromJson(json)).toList();

        // Temukan user berdasarkan email (dan pura-pura validasi password, meski mock lama tidak)
        final user = allProfiles.firstWhere(
              (p) => p.email == email.toLowerCase(),
          orElse: () => throw Exception('User not found'),
        );

        // TODO: Harusnya ada validasi password di sini jika API login ada.
        // Karena API Anda memiliki hash password, harusnya ada endpoint login.
        // Untuk saat ini, kita anggap email saja cukup.
        return user;
      }
      return null;
    } catch (e) {
      print('Login error: $e');
      return null;
    }
  }

  Future<void> registerDeviceOnLogin(String userId, String deviceId) async {
    // Perhatikan: deviceModel dihapus
    final profile = await getProfileById(userId);
    if (profile == null || profile.devices.any((d) => d.deviceId == deviceId)) return;
    if (profile.devices.length >= profile.maxDevices) return;

    final newDeviceType = profile.devices.isEmpty ? 'primary' : 'secondary';
    profile.devices.add(DeviceItem(deviceId: deviceId, type: newDeviceType));
    profile.deviceHistory.add(DeviceHistoryItem(
        deviceId: deviceId, type: newDeviceType, action: 'added', timestamp: DateTime.now().toUtc()));

    await updateUserProfile(profile);
  }

  Future<List<Profile>> getAllProfiles() async {
    try {
      final response = await http.get(Uri.parse(_baseUrl));
      if (response.statusCode == 200) {
        final List<dynamic> decodedData = jsonDecode(response.body);
        return decodedData
            .map((item) => Profile.fromJson(item))
            .where((p) => p.role != 'admin') // Tetap filter admin
            .toList();
      }
      return [];
    } catch (e) {
      print('getAllProfiles error: $e');
      return [];
    }
  }

  Future<Profile?> getProfileById(String uniqueID) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/$uniqueID'));
      if (response.statusCode == 200) {
        return Profile.fromJson(jsonDecode(response.body));
      }
      return null;
    } catch (e) {
      print('getProfileById error: $e');
      return null;
    }
  }

  Future<bool> createNewUser(String username, String email, String password, int maxPrimary, int maxTotal) async {
    // Asumsi endpoint POST adalah ke base URL
    try {
      // Kita perlu membuat profil sementara untuk dikirim.
      // API mungkin mengabaikan _id dan men-generate yang baru.
      // Kita juga mengirim password, asumsi API akan men-hash-nya.
      final newProfile = {
        'username': username,
        'email': email,
        'password': password, // Mengirim password
        'role': 'client',
        'maxPrimaryDevice': maxPrimary,
        'maxDevice': maxTotal,
        'device': [],
        'deviceHistory': [],
      };

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: _headers,
        body: jsonEncode(newProfile),
      );

      return response.statusCode == 201 || response.statusCode == 200; // 201 Created
    } catch (e) {
      print('createNewUser error: $e');
      return false;
    }
  }

  Future<void> updateUserProfile(Profile updatedProfile) async {
    try {
      final response = await http.put(
        Uri.parse('$_baseUrl/${updatedProfile.uniqueID}'),
        headers: _headers,
        body: jsonEncode(updatedProfile.toJson()),
      );
      if (response.statusCode != 200) {
        print('Update failed: ${response.body}');
      }
    } catch (e) {
      print('updateUserProfile error: $e');
    }
  }
}