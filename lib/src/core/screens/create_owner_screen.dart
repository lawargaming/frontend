import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/models/posisi.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/services/api_service.dart';
import 'package:produk_coba_coba/src/core/screens/user_dashboard_screen.dart';

// Argumen (tetap sama)
class CreateOwnerArguments {
  final Akun profile;
  final Tenant tenant;
  CreateOwnerArguments({required this.profile, required this.tenant});
}

class CreateOwnerScreen extends StatefulWidget {
  const CreateOwnerScreen({super.key});

  @override
  State<CreateOwnerScreen> createState() => _CreateOwnerScreenState();
}

class _CreateOwnerScreenState extends State<CreateOwnerScreen> {
  final _formKey = GlobalKey<FormState>();

  // Kontroler
  final _namaController = TextEditingController();
  final _nomorHpController = TextEditingController();
  final _pinController = TextEditingController();
  final _pinConfirmController = TextEditingController();
  final _namaPosisiController = TextEditingController();
  final _deskripsiPosisiController = TextEditingController();

  String _selectedRole = 'owner';

  late CreateOwnerArguments _args;
  bool _isLoading = false;
  final ApiService _dataService = ApiService();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _args = ModalRoute.of(context)!.settings.arguments as CreateOwnerArguments;
  }

  Future<void> _saveOwner() async {
    if (!_formKey.currentState!.validate()) {
      if (kDebugMode) {
        print('[Debug] CreateOwnerScreen: Form tidak valid.');
      }
      return;
    }
    setState(() => _isLoading = true);
    if (kDebugMode) {
      print('[Debug] CreateOwnerScreen: Memulai _saveOwner()');
    }

    try {
      // 1. Buat Posisi
      if (kDebugMode) {
        print('[Debug] CreateOwnerScreen: Mencoba membuat Posisi: ${_namaPosisiController.text} untuk Tenant: ${_args.tenant.id}');
      }
      final newPosisi = Posisi(
        id: '',
        namaPosisi: _namaPosisiController.text,
        deskripsi: _deskripsiPosisiController.text,
        tenantID: _args.tenant.id,
      );
      final createdPosisi = await _dataService.createPosisi(newPosisi);

      if (createdPosisi == null) {
        if (kDebugMode) {
          print('[Debug] CreateOwnerScreen: Gagal! createPosisi() mengembalikan null.');
        }
        throw Exception('Gagal membuat Posisi.');
      }
      if (kDebugMode) {
        print('[Debug] CreateOwnerScreen: Posisi dibuat. ID: ${createdPosisi.id}');
      }


      // 2. Buat Pengguna
      if (kDebugMode) {
        print('[Debug] CreateOwnerScreen: Mencoba membuat Pengguna: ${_namaController.text} untuk Posisi: ${createdPosisi.id}');
      }
      final newPengguna = Pengguna(
        id: '', // ID akan di-generate oleh DB
        nama: _namaController.text,
        role: _selectedRole,
        // status: 'aktif', // (Otomatis)
        nomorHp: _nomorHpController.text.isNotEmpty
            ? _nomorHpController.text
            : null,
        tenantID: _args.tenant.id,
        posisiID: createdPosisi.id,
        pin: _pinController.text, // PIN akan di-hash di backend
      );
      final createdPengguna = await _dataService.createPengguna(newPengguna);

      if (createdPengguna == null) {
        if (kDebugMode) {
          print('[Debug] CreateOwnerScreen: Gagal! createPengguna() mengembalikan null.');
        }
        throw Exception('Gagal membuat Pengguna Owner.');
      }
      if (kDebugMode) {
        print('[Debug] CreateOwnerScreen: Pengguna dibuat. ID: ${createdPengguna.id}');
      }


      // 3. Navigasi ke Dashboard
      if (mounted) {
        if (kDebugMode) {
          print('[Debug] CreateOwnerScreen: Sukses. Navigasi ke /user_dashboard');
        }
        Navigator.of(context).pushReplacementNamed(
          '/user_dashboard',
          arguments: UserDashboardArguments(
            profile: _args.profile,
            tenant: _args.tenant,
            pengguna: createdPengguna,
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('[Debug] CreateOwnerScreen: Error: $e');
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
    _namaController.dispose();
    _nomorHpController.dispose();
    _pinController.dispose();
    _pinConfirmController.dispose();
    _namaPosisiController.dispose();
    _deskripsiPosisiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Langkah 2 dari 2: Buat Akun'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Buat Akun Pengguna',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                  'Ini adalah akun pertama Anda. Anda dapat menambahkan akun lain nanti.'),

              const SizedBox(height: 24),
              const Text('Data Diri Pengguna', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const Divider(),
              const SizedBox(height: 16),

              TextFormField(
                controller: _namaController,
                decoration: const InputDecoration(
                  labelText: 'Nama Lengkap',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (v) => v!.isEmpty ? 'Nama tidak boleh kosong' : null,
              ),
              const SizedBox(height: 16),

              // --- PEMILIHAN PERAN (UI BARU) ---
              const Text('Pilih Peran Akun Ini', style: TextStyle(fontSize: 14)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                style: SegmentedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                segments: const [
                  ButtonSegment<String>(
                    value: 'owner',
                    label: Text('Owner'),
                    icon: Icon(Icons.verified_user),
                  ),
                  ButtonSegment<String>(
                    value: 'admin',
                    label: Text('Admin'),
                    icon: Icon(Icons.shield),
                  ),
                  ButtonSegment<String>(
                    value: 'staff',
                    label: Text('Staff'),
                    icon: Icon(Icons.badge),
                  ),
                ],
                selected: {_selectedRole},
                onSelectionChanged: (Set<String> newSelection) {
                  setState(() {
                    _selectedRole = newSelection.first;
                  });
                },
              ),
              const SizedBox(height: 8),
              // Pesan bantuan untuk peran
              if (_selectedRole == 'owner')
                const Text(
                  'Owner memiliki akses penuh dan kontrol tertinggi atas toko.',
                  style: TextStyle(color: Colors.grey),
                ),
              // --- AKHIR PEMILIHAN PERAN ---

              const SizedBox(height: 16),
              TextFormField(
                controller: _nomorHpController,
                decoration: const InputDecoration(
                  labelText: 'Nomor HP (Opsional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pinController,
                decoration: const InputDecoration(
                  labelText: 'Buat 6-Digit PIN',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.password),
                ),
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) => v!.length != 6 ? 'PIN harus 6 digit' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pinConfirmController,
                decoration: const InputDecoration(
                  labelText: 'Konfirmasi PIN',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.password),
                ),
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  if (v != _pinController.text) {
                    return 'PIN tidak cocok';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 24),
              const Text('Posisi Jabatan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const Divider(),
              const SizedBox(height: 16),

              TextFormField(
                controller: _namaPosisiController,
                decoration: const InputDecoration(
                  labelText: 'Nama Posisi (Contoh: Pemilik, Kasir)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.work_outline),
                ),
                validator: (v) => v!.isEmpty ? 'Nama Posisi tidak boleh kosong' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _deskripsiPosisiController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Posisi',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description_outlined),
                ),
                maxLines: 2,
                validator: (v) => v!.isEmpty ? 'Deskripsi tidak boleh kosong' : null,
              ),

              const SizedBox(height: 32),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(16)),
                  onPressed: _saveOwner,
                  child: const Text('Selesai & Masuk'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}