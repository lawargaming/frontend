import 'package:flutter/material.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/tenant.dart';
import '/src/core/models/pengguna.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import 'create_owner_screen.dart';
import 'user_dashboard_screen.dart';
import 'pin_lock_screen.dart';
import '/services/api_service.dart';
import '/src/core/models/akun.dart';


class _DeviceDetails {
  final String id;
  final String model;
  _DeviceDetails(this.id, this.model);
}


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String _loadingMessage = 'Logging in...';

  final ApiService _dataService = ApiService();
  final _storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    // TODO: Hapus kredensial hardcode ini
    _emailController.text = 'nordu@gmail.com';
    _passwordController.text = '123';
  }
// --- FUNGSI HELPER BARU UNTUK MENDAPATKAN INFO PERANGKAT ---
  Future<_DeviceDetails?> _getDeviceDetails() async {
    final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    String? deviceId;
    String? deviceModel;

    try {
      if (kIsWeb) {
        final WebBrowserInfo webInfo = await deviceInfo.webBrowserInfo;
        deviceId = webInfo.userAgent ?? 'web-browser'; // Gunakan user agent
        deviceModel = webInfo.browserName.toString(); // Misal: "Chrome"
      } else if (Platform.isAndroid) {
        final AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id; // ID unik untuk Android
        deviceModel = androidInfo.model; // Misal: "Pixel 6"
      } else if (Platform.isIOS) {
        final IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor; // ID unik untuk vendor di iOS
        deviceModel = iosInfo.model; // Misal: "iPhone 14 Pro"
      }
    } catch (e) {
      if (kDebugMode) {
        print('[Debug] _getDeviceDetails: Gagal mendapatkan info perangkat: $e');
      }
      return null;
    }

    if (deviceId != null && deviceModel != null) {
      if (kDebugMode) {
        print('[Debug] _getDeviceDetails: ID Perangkat=$deviceId, Model=$deviceModel');
      }
      return _DeviceDetails(deviceId, deviceModel);
    }

    if (kDebugMode) print('[Debug] _getDeviceDetails: Gagal mendapatkan ID atau Model.');
    return null;
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text;
    final password = _passwordController.text;

    if (kDebugMode) {
      print('==================================================');
      print('[DEBUG] LoginScreen: Memulai proses login...');
      print('[DEBUG] LoginScreen: Email: $email');
      print('[DEBUG] LoginScreen: Password: [TERSEMBUNYI]');
      print('==================================================');
    }

    setState(() {
      _isLoading = true;
      _loadingMessage = 'Mengecek perangkat...'; // Pesan baru
    });

    try {
      // --- PERBAIKAN: LOGIKA DEVICE PINDAH KE SINI ---
      // 1. DAPATKAN INFO PERANGKAT SEBELUM LOGIN
      final deviceDetails = await _getDeviceDetails();
      if (deviceDetails == null) {
        if (kDebugMode) print('[DEBUG] LoginScreen: Gagal! Tidak bisa mendapatkan ID perangkat.');
        throw Exception('Gagal mendapatkan ID perangkat. Login dibatalkan.');
      }

      if (kDebugMode) {
        print('[DEBUG] LoginScreen: Info Perangkat: ID=${deviceDetails.id}, Model=${deviceDetails.model}');
      }
      // --- AKHIR PERBAIKAN ---

      setState(() => _loadingMessage = 'Mengautentikasi...');

      // 2. PANGGIL API LOGIN (DENGAN deviceId)
      // Perhatikan parameter ke-3 yang baru
      final Akun profile = await _dataService.login(email, password, deviceDetails.id);

      if (kDebugMode) {
        print('[DEBUG] LoginScreen: Login API Sukses.');
        print('[DEBUG] LoginScreen: AKUN DITERIMA: ${profile.toJson()}');
        print('[DEBUG] LoginScreen: Cek Role: ${profile.role}');
      }

      if (mounted) {
        // 3. LOGIKA NAVIGASI (ROLE ADMIN)
        if (profile.role == 'admin') {
          if (kDebugMode) {
            print('[DEBUG] LoginScreen: Navigasi -> /admin_dashboard (Role adalah admin)');
          }
          Navigator.of(context).pushReplacementNamed('/admin_dashboard');
          return; // Hentikan eksekusi
        }

        // --- ALUR CLIENT (ROLE CLIENT) ---
        // 4. HAPUS LOGIKA DEVICE BINDING LAMA
        // Kita tidak perlu lagi mengecek `isDeviceRegistered` atau `addDevice`.
        // Backend sudah melakukannya di endpoint /login.
        // Kita langsung ke pengecekan tenantID.

        if (kDebugMode) {
          print('[DEBUG] LoginScreen: Role client. Memeriksa tenantID pada profil: ${profile.tenantID}');
        }

        if (profile.tenantID == null) {
          // 5. JIKA TENANT ID NULL
          if (kDebugMode) print('[DEBUG] LoginScreen: Navigasi -> /create_tenant (tenantID adalah null)');
          Navigator.of(context).pushReplacementNamed(
            '/create_tenant',
            arguments: profile, // Kirim profil
          );
        } else {
          // 6. JIKA TENANT ID ADA
          if (kDebugMode) print('[DEBUG] LoginScreen: tenantID DITEMUKAN (${profile.tenantID}). Memuat data tenant...');
          setState(() => _loadingMessage = 'Memuat data toko...');

          final tenant = await _dataService.getTenantById(profile.tenantID!);
          if (tenant == null) {
            if (kDebugMode) print('[DEBUG] LoginScreen: Gagal! Tenant tidak ditemukan (null) untuk ID: ${profile.tenantID!}');
            throw Exception('Data toko tidak ditemukan meski tenantID ada.');
          }

          if (kDebugMode) print('[DEBUG] LoginScreen: Tenant dimuat: ${tenant.namaToko}. Memuat pengguna...');

          final penggunaList = await _dataService.getPenggunaForTenant(tenant.id);

          if (penggunaList.isEmpty) {
            if (kDebugMode) print('[DEBUG] LoginScreen: Navigasi -> /create_owner (Tidak ada pengguna/staf terdaftar)');
            Navigator.of(context).pushReplacementNamed(
              '/create_owner',
              arguments: CreateOwnerArguments(profile: profile, tenant: tenant),
            );
          } else {
            if (kDebugMode) print('[DEBUG] LoginScreen: Navigasi -> /pin_lock (Pengguna ditemukan: ${penggunaList.length})');
            Navigator.of(context).pushReplacementNamed(
              '/pin_lock',
              arguments: PinLockArguments(
                profile: profile, // Kirim profil
                tenant: tenant,
                penggunaList: penggunaList,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (kDebugMode) print('[DEBUG] LoginScreen: Terjadi error di _login(): $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        if (kDebugMode) print('[DEBUG] LoginScreen: _login() selesai, _isLoading = false');
        setState(() => _isLoading = false);
      }
    }
  }

  // ... (build method Anda tetap sama) ...
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- Logo Placeholder ---
                Icon(
                  Icons.storefront_outlined,
                  size: 80,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Selamat Datang',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                Text(
                  'Login ke akun manajemen Anda',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 40),

                // --- Form Login ---
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => v == null || v.isEmpty || !v.contains('@')
                            ? 'Masukkan email yang valid'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        obscureText: true,
                        validator: (v) => v == null || v.isEmpty
                            ? 'Password tidak boleh kosong'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // --- Tombol Login & Indikator Loading ---
                _isLoading
                    ? Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(_loadingMessage),
                  ],
                )
                    : SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _login,
                    child: const Text('Login'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}