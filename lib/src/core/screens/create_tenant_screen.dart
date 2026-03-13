import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:another_stepper/another_stepper.dart'; // Stepper UI
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/services/core_service.dart';
import 'package:produk_coba_coba/services/auth_service.dart';
import '../utils/logger.dart';
import 'create_owner_screen.dart';

// Argument Class untuk menerima data dari screen sebelumnya
class CreateTenantArguments {
  final Akun profile;

  CreateTenantArguments({required this.profile});
}

class CreateTenantScreen extends StatefulWidget {
  final CreateTenantArguments? args;

  const CreateTenantScreen({super.key, this.args});

  @override
  State<CreateTenantScreen> createState() => _CreateTenantScreenState();
}

class _CreateTenantScreenState extends State<CreateTenantScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaTokoController = TextEditingController();
  final _alamatController = TextEditingController();
  bool _isLoading = false;

  final CoreService _coreService = CoreService();
  final AuthService _authService = AuthService();

  Akun? _profile;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // LOGIKA PENGAMBILAN ARGUMEN YANG LEBIH AMAN
    // 1. Cek apakah ada args dari Constructor
    if (widget.args != null) {
      _profile = widget.args!.profile;
    }
    // 2. Jika tidak, cek dari ModalRoute (pushNamed)
    else {
      final routeArgs = ModalRoute.of(context)?.settings.arguments;
      if (routeArgs is CreateTenantArguments) {
        _profile = routeArgs.profile;
      } else if (routeArgs is Akun) {
        // Fallback jika yang dikirim langsung object Akun
        _profile = routeArgs;
      }
    }
  }

  // [GANTI FUNGSI INI DI create_tenant_screen.dart]
  Future<void> _saveTenant() async {
    // 1. Validasi Form
    if (!_formKey.currentState!.validate()) return;
    // Pastikan _profile atau widget.args valid
    final currentProfile = widget.args?.profile;
    if (currentProfile == null) return;

    setState(() => _isLoading = true);
    HapticFeedback.lightImpact();

    try {
      // 2. Panggil API Create Tenant MANUAL
      // Kita akses instance dio dari service agar bisa menangkap response full (termasuk tokens)
      final response = await _coreService.dio.post(
        '/api/tenant',
        data: {
          'namaToko': _namaTokoController.text,
          'alamat': _alamatController.text.isNotEmpty ? _alamatController.text : null,
          'status': 'aktif',
        },
      );

      // 3. Tangkap Response & Token Baru
      final data = response.data; // Dio otomatis decode JSON

      // Parse data tenant
      final tenantData = Tenant.fromJson(data['data']);

      // Ambil Token Baru yang mengandung TenantID (CRITICAL STEP)
      final tokens = data['tokens'];

      // 4. Swap Token di Storage (Simpan Token Baru)
      if (tokens != null) {
        // Pastikan import: import 'package:flutter_secure_storage/flutter_secure_storage.dart';
        const storage = FlutterSecureStorage();

        final newAccess = tokens['accessToken'];
        final newRefresh = tokens['refreshToken'];

        if (newAccess != null) {
          await storage.write(key: 'access_token', value: newAccess);
        }
        if (newRefresh != null) {
          await storage.write(key: 'refresh_token', value: newRefresh);
        }

        Log.i('CreateTenant', '🔄 Token SWAP Berhasil. Context Tenant tersimpan.');
      } else {
        throw Exception("Backend tidak mengembalikan token baru. Hubungi developer.");
      }

      // 5. Navigasi ke Setup Owner
      // Token di storage sudah baru, jadi screen berikutnya aman dari Error 403
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                CreateOwnerScreen(
                  args: CreateOwnerArguments(
                    profile: currentProfile,
                    tenant: tenantData,
                  ),
                ),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
          ),
        );
      }
    } catch (e) {
      Log.e('CreateTenant', 'Gagal membuat toko', error: e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat toko: ${e.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _namaTokoController.dispose();
    _alamatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // --- KONFIGURASI STEPPER ---
    List<StepperData> stepperData = [
      StepperData(
        title: StepperText(
            "Buat Toko",
            textStyle: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600)
        ),
        subtitle: StepperText(
            "Informasi dasar toko",
            textStyle: const TextStyle(color: Colors.grey)
        ),
        iconWidget: Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(30),
          ),
          padding: const EdgeInsets.all(8),
          child: const Icon(Icons.storefront, color: Colors.white),
        ),
      ),
      StepperData(
        title: StepperText(
            "Buat Akun Owner",
            textStyle: TextStyle(color: Colors.grey[400])
        ),
        subtitle: StepperText(
            "Akun pengelola",
            textStyle: TextStyle(color: Colors.grey[400])
        ),
        iconWidget: Container(
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(30),
          ),
          padding: const EdgeInsets.all(8),
          child: Icon(Icons.person_add_alt_1, color: Colors.grey[600]),
        ),
      ),
    ];

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- VISUALISASI STEPPER ---
              SizedBox(
                height: 80, // Tinggi disesuaikan agar proporsional
                child: AnotherStepper(
                  stepperList: stepperData,
                  stepperDirection: Axis.horizontal,
                  activeBarColor: theme.colorScheme.primary,
                  inActiveBarColor: Colors.grey[300]!,
                  activeIndex: 0, // Index 0 = Langkah Pertama
                  barThickness: 4,
                ),
              ),

              const SizedBox(height: 32),

              // --- HEADER TEXT ---
              Text(
                'Selamat Datang, ${_profile?.username ?? 'User'}!',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),

              const SizedBox(height: 8),
              Text(
                'Langkah 1: Daftarkan Toko Anda',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.secondary,
                ),
              ),

              const SizedBox(height: 32),

              // --- FORM INPUT ---
              Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Field Nama Toko
                    TextFormField(
                      controller: _namaTokoController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Nama Toko',
                        hintText: 'Contoh: Toko Berkah Jaya',
                        prefixIcon: const Icon(Icons.store),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.grey.withOpacity(0.05),
                      ),
                      validator: (value) =>
                      value!.isEmpty ? 'Nama Toko wajib diisi' : null,
                    ),

                    const SizedBox(height: 20),

                    // Field Alamat
                    TextFormField(
                      controller: _alamatController,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Alamat Lengkap (Opsional)',
                        hintText: 'Jalan, Kota...',
                        prefixIcon: const Icon(Icons.location_on_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.grey.withOpacity(0.05),
                      ),
                      maxLines: 3,
                    ),

                    const SizedBox(height: 40),

                    // --- TOMBOL PROSES ---
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: theme.colorScheme.primary,
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _isLoading ? null : _saveTenant,
                      child: _isLoading
                          ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 3,
                        ),
                      )
                          : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Lanjut ke Akun Owner',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(Icons.arrow_forward_rounded, size: 20, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}