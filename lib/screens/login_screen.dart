import 'package:flutter/material.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/tenant.dart';
import '../models/pengguna.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import 'create_owner_screen.dart';
import 'user_dashboard_screen.dart';
import 'pin_lock_screen.dart';
import '../services/api_service.dart';
import '../models/akun.dart';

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


  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text;
    final password = _passwordController.text;

    if (kDebugMode) {
      print('==================================================');
      print('[Debug] LoginScreen: Data yang akan dikirim ke API:');
      print('[Debug] LoginScreen: Email dari Controller: $email');
      print('[Debug] LoginScreen: Password dari Controller: $password');
      print('==================================================');
    }
    // --- AKHIR DEBUG TAMBAHAN ---

    if (kDebugMode) {
      print('[Debug] LoginScreen: Memulai _login()');
    }

    setState(() {
      _isLoading = true;
      _loadingMessage = 'Authenticating...';
    });

    try {
      final Akun updatedProfile = await _dataService.login(email, password);

      if (kDebugMode) {
        print('[DEBUG] LoginScreen: Login API Sukses.');
        // Kita gunakan jsonEncode untuk melihat SEMUA data di dalam objek Akun
        print('[DEBUG] LoginScreen: AKUN DITERIMA: ${updatedProfile.toJson()}');
        print('[DEBUG] LoginScreen: Cek Role: ${updatedProfile.role}');
        print('[DEBUG] LoginScreen: Cek TenantID: ${updatedProfile.tenantID}');
      }

      // (Token sudah disimpan di dalam _dataService.login)
      // --- AKHIR LOGIKA LOGIN BARU ---

      if (mounted) {
        if (updatedProfile.role == 'admin') {
          if (kDebugMode) {
            print('[Debug] LoginScreen: Role Admin, navigasi ke /admin_dashboard');
          }
          Navigator.of(context).pushReplacementNamed('/admin_dashboard');
        } else {
          // --- ALUR CLIENT (TETAP SAMA) ---
          if (kDebugMode) {
            print('[Debug] LoginScreen: Role Client. TenantID: ${updatedProfile.tenantID}');
          }
          if (updatedProfile.tenantID == null) {
            if (kDebugMode) {
              print('[Debug] LoginScreen: TenantID null, navigasi ke /create_tenant');
            }
            Navigator.of(context).pushReplacementNamed(
              '/create_tenant',
              arguments: updatedProfile,
            );
          } else {
            // --- LOGIKA REGISTER DEVICE BARU ---
            if (kDebugMode) {
              print('[Debug] LoginScreen: TenantID ditemukan. Memuat data tenant...');
            }

            setState(() => _loadingMessage = 'Loading store data...');
            final tenant = await _dataService.getTenantById(updatedProfile.tenantID!);
            if (tenant == null) {
              if (kDebugMode) {
                print('[Debug] LoginScreen: Gagal! Data tenant tidak ditemukan (null) untuk ID: ${updatedProfile.tenantID!}');
              }
              throw Exception('Data toko tidak ditemukan.');
            }

            if (kDebugMode) {
              print('[Debug] LoginScreen: Data tenant dimuat: ${tenant.namaToko}');
              print('[Debug] LoginScreen: Memuat pengguna untuk tenant ID: ${tenant.id}...');
            }

            final penggunaList = await _dataService.getPenggunaForTenant(tenant.id);

            if (kDebugMode) {
              print('[Debug] LoginScreen: Memuat pengguna... Ditemukan ${penggunaList.length} pengguna.');
            }

            if (penggunaList.isEmpty) {
              if (kDebugMode) {
                print('[Debug] LoginScreen: Tidak ada pengguna, navigasi ke /create_owner');
              }
              Navigator.of(context).pushReplacementNamed(
                '/create_owner',
                arguments: CreateOwnerArguments(profile: updatedProfile, tenant: tenant),
              );
            } else {
              if (kDebugMode) {
                print('[Debug] LoginScreen: Pengguna ditemukan, navigasi ke /pin_lock');
              }
              Navigator.of(context).pushReplacementNamed(
                '/pin_lock',
                arguments: PinLockArguments(
                  profile: updatedProfile,
                  tenant: tenant,
                  penggunaList: penggunaList,
                ),
              );
            }
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('[Debug] LoginScreen: Terjadi error di _login(): $e');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        if (kDebugMode) {
          print('[Debug] LoginScreen: _login() selesai, _isLoading = false');
        }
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