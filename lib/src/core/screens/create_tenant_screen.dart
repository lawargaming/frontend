import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/services/api_service.dart';
import 'user_dashboard_screen.dart'; // Impor untuk UserDashboardArguments
import 'create_owner_screen.dart'; // Impor baru

class CreateTenantScreen extends StatefulWidget {
  const CreateTenantScreen({super.key});

  @override
  State<CreateTenantScreen> createState() => _CreateTenantScreenState();
}

class _CreateTenantScreenState extends State<CreateTenantScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaTokoController = TextEditingController();
  final _alamatController = TextEditingController();
  bool _isLoading = false;

  final ApiService _dataService = ApiService();
  Akun? _profile;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ambil profile dari argumen navigasi
    _profile = ModalRoute.of(context)!.settings.arguments as Akun?;
  }

  Future<void> _saveTenant() async {
    // 1. Validasi form
    if (!_formKey.currentState!.validate()) {
      if (kDebugMode) {
        print('[Debug] CreateTenantScreen: Form tidak valid.');
      }
      return;
    }
    // 2. Validasi profile
    if (_profile == null) {
      if (kDebugMode) {
        print('[Debug] CreateTenantScreen: Gagal simpan, _profile adalah null.');
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Error: Profile tidak ditemukan. Silakan login ulang.'),
            backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);
    if (kDebugMode) {
      print('[Debug] CreateTenantScreen: Memulai _saveTenant() untuk toko: ${_namaTokoController.text}');
    }

    try {
      // 3. Panggil API untuk membuat tenant
      final Tenant? newTenant = await _dataService.createTenant(
        _namaTokoController.text,
        _alamatController.text.isNotEmpty ? _alamatController.text : null,
      );

      // 4. Handle respons API
      if (newTenant != null) {
        if (kDebugMode) {
          print('[Debug] CreateTenantScreen: Tenant berhasil dibuat. ID: ${newTenant.id}');
          print('[Debug] CreateTenantScreen: MEMULAI WORKAROUND FRONTEND...');
        }

        // --- INI ADALAH WORKAROUND (MEMPERBAIKI KESALAHAN BACKEND) ---
        // 5. Update objek profil lokal dengan ID tenant baru
        _profile!.tenantID = newTenant.id;

        if (kDebugMode) {
          print('[Debug] CreateTenantScreen: Objek profil lokal diupdate: tenantID sekarang ${newTenant.id}');
          print('[Debug] CreateTenantScreen: Memanggil updateProfile() untuk menyimpan paksa ke backend...');
        }

        // 6. Panggil updateProfile() untuk menyimpan Akun yang telah diperbarui ke backend
        // Ini adalah langkah yang "memaksa" backend untuk memperbaiki datanya.
        final Akun updatedProfile = await _dataService.updateProfile(_profile!);

        if (kDebugMode) {
          print('[Debug] CreateTenantScreen: updateProfile() berhasil. Backend sekarang sudah benar.');
          print('[Debug] CreateTenantScreen: Profil yang dikembalikan server: ${updatedProfile.toJson()}');
          print('[Debug] CreateTenantScreen: Navigasi ke /create_owner');
        }
        // --- AKHIR WORKAROUND ---

        if (mounted) {
          Navigator.of(context).pushReplacementNamed(
            '/create_owner',
            arguments: CreateOwnerArguments(
              profile: updatedProfile, // Kirim profil yang sudah benar
              tenant: newTenant,
            ),
          );
        }
      } else {
        // Gagal membuat tenant (API mengembalikan null)
        if (kDebugMode) {
          print('[Debug] CreateTenantScreen: Gagal membuat tenant (API mengembalikan null).');
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Failed to create store.'),
                backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      // Handle jika terjadi error (misal: API mati)
      if (kDebugMode) {
        print('[Debug] CreateTenantScreen: Terjadi error di _saveTenant: $e');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: ${e.toString()}'),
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Welcome!'),
        automaticallyImplyLeading: false, // Sembunyikan tombol back
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Selamat Datang, ${_profile?.username ?? 'User'}!',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text('Silakan daftarkan toko Anda untuk melanjutkan.'),
              const SizedBox(height: 24),
              TextFormField(
                controller: _namaTokoController,
                decoration: const InputDecoration(
                  labelText: 'Nama Toko',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.store),
                ),
                validator: (value) =>
                value!.isEmpty ? 'Nama Toko tidak boleh kosong' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _alamatController,
                decoration: const InputDecoration(
                  labelText: 'Alamat (Opsional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveTenant,
                  child: const Text('Simpan dan Lanjutkan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}