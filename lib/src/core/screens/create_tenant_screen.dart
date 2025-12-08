import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart'; // Animasi
import 'package:another_stepper/another_stepper.dart'; // Stepper UI

import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/services/core_service.dart';
import 'package:produk_coba_coba/services/auth_service.dart';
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

  Future<void> _saveTenant() async {
    // 1. Validasi Form & Profile
    if (!_formKey.currentState!.validate() || _profile == null) {
      HapticFeedback.heavyImpact();
      if (kDebugMode) {
        print('[Debug] CreateTenantScreen: Form tidak valid atau profile null.');
      }
      if (_profile == null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: Data profil pengguna tidak ditemukan.')),
        );
      }
      return;
    }

    setState(() => _isLoading = true);
    HapticFeedback.lightImpact();
    if (kDebugMode) print('[Debug] CreateTenantScreen: Memulai _saveTenant()...');

    try {
      // 2. Panggil API Create Tenant
      final Tenant? newTenant = await _coreService.createTenant(
        _namaTokoController.text,
        _alamatController.text.isNotEmpty ? _alamatController.text : null,
      );

      if (newTenant != null) {
        if (kDebugMode) print('[Debug] CreateTenantScreen: Tenant dibuat. Memulai update profil...');

        // 3. Update Profile dengan Tenant ID (Workaround Backend)
        _profile!.tenantID = newTenant.id;
        final Akun updatedProfile = await _authService.updateProfile(_profile!);

        if (kDebugMode) print('[Debug] CreateTenantScreen: Workaround sukses. Navigasi ke /create_owner');

        if (mounted) {
          // 4. Navigasi ke Create Owner Screen
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  CreateOwnerScreen(
                    args: CreateOwnerArguments(
                      profile: updatedProfile,
                      tenant: newTenant,
                    ),
                    isNewTenantSetup: true, // Menandakan ini setup awal
                  ),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeTransition(opacity: animation, child: child);
              },
              transitionDuration: const Duration(milliseconds: 300),
            ),
          );
        }
      } else {
        throw Exception('Gagal membuat tenant (API mengembalikan null).');
      }
    } catch (e) {
      HapticFeedback.heavyImpact();
      if (kDebugMode) print('[Debug] CreateTenantScreen: Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal memproses data: ${e.toString()}'),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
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
              ).animate().fadeIn(delay: 200.ms),

              const SizedBox(height: 32),

              // --- HEADER TEXT ---
              Text(
                'Selamat Datang, ${_profile?.username ?? 'User'}!',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ).animate().fadeIn(delay: 300.ms).slideX(begin: -0.1),

              const SizedBox(height: 8),
              Text(
                'Langkah 1: Daftarkan Toko Anda',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.secondary,
                ),
              ).animate().fadeIn(delay: 400.ms).slideX(begin: -0.1),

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
                    ).animate().fadeIn(delay: 500.ms, duration: 400.ms),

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
                    ).animate().fadeIn(delay: 600.ms, duration: 400.ms),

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
                    ).animate().fadeIn(delay: 700.ms).slideY(begin: 0.2),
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