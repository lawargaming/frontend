// [HARAP SALIN DAN TIMPA SELURUH FILE admin_dashboard_screen.dart ANDA DENGAN INI]

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:produk_coba_coba/models/akun.dart'; // <-- Pastikan ini diimpor
import 'package:produk_coba_coba/services/api_service.dart';
// import 'package:produk_coba_coba/models/tenant.dart'; // (Tidak digunakan di sini)

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final ApiService _dataService = ApiService();
  // PERBAIKAN: Ganti 'Profile' menjadi 'Akun'
  late Future<List<Akun>> _profilesFuture;

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  void _loadProfiles() {
    if (kDebugMode) {
      print('[Debug] AdminDashboard: Memulai _loadProfiles()');
    }
    setState(() {
      _profilesFuture = _dataService.getAllProfiles()
          .catchError((e) {
        // Menangkap error jika API gagal
        if (kDebugMode) {
          print('[Debug] AdminDashboard: Error saat _loadProfiles: $e');
        }
        // Tampilkan pesan error ke user jika perlu
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal memuat list user: $e'), backgroundColor: Colors.red),
          );
        }
        // Kembalikan list kosong agar FutureBuilder tidak error
        return Future.value(<Akun>[]);
      });
    });
  }

  void _navigateToCreateUser() {
    Navigator.of(context).pushNamed('/create_user').then((_) {
      _loadProfiles();
    });
  }

  void _navigateToUserDetail(String userId) {
    Navigator.of(context).pushNamed('/user_detail', arguments: userId).then((_) {
      _loadProfiles();
    });
  }

  void _logout() async {
    // Panggil API logout sebelum pindah halaman
    try {
      await _dataService.logout();
    } catch (e) {
      print('Error saat logout: $e');
    }
    // Navigate back to the login screen and remove all previous routes.
    if (mounted) {
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/', (Route<dynamic> route) => false);
    }
  }

  // --- FUNGSI BARU UNTUK KONFIRMASI HAPUS ---
  // PERBAIKAN: Ganti 'Profile' menjadi 'Akun'
  Future<void> _showDeleteConfirmationDialog(Akun profile) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // User harus memilih
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Deletion'),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                const Text('Are you sure you want to delete this user?'),
                Text(
                  '${profile.username} (${profile.email})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                const Text(
                  'This action cannot be undone.',
                  style: TextStyle(
                      color: Colors.red, fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(dialogContext).pop(); // Tutup dialog
              },
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
              onPressed: () {
                Navigator.of(dialogContext).pop(); // Tutup dialog
                _deleteUser(profile); // Lanjutkan ke proses hapus
              },
            ),
          ],
        );
      },
    );
  }

  // --- FUNGSI BARU UNTUK PROSES HAPUS ---
  // PERBAIKAN: Ganti 'Profile' menjadi 'Akun'
  Future<void> _deleteUser(Akun profile) async {
    // 1. Tampilkan feedback "Loading"
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleting ${profile.username}...'),
        duration: const Duration(seconds: 30), // Tahan sampai proses selesai
      ),
    );
    if (kDebugMode) {
      print('[Debug] AdminDashboard: Memulai _deleteUser() untuk ${profile.id}');
    }

    // 2. Panggil API
    try {
      final bool success = await _dataService.deleteUser(profile.id);

      // 3. Sembunyikan "Loading"
      messenger.hideCurrentSnackBar();

      // 4. Tampilkan hasil dan muat ulang data
      if (success) {
        if (kDebugMode) {
          print('[Debug] AdminDashboard: Sukses menghapus ${profile.id}');
        }
        messenger.showSnackBar(
          SnackBar(
            content: Text('${profile.username} deleted successfully.'),
            backgroundColor: Colors.green,
          ),
        );
        // Muat ulang daftar profil untuk menghapus user dari UI
        _loadProfiles();
      } else {
        if (kDebugMode) {
          print('[Debug] AdminDashboard: Gagal menghapus ${profile.id} (API return false)');
        }
        messenger.showSnackBar(
          SnackBar(
            content: Text('Failed to delete ${profile.username}.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('[Debug] AdminDashboard: Error _deleteUser: $e');
      }
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error deleting ${profile.username}: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      // PERBAIKAN: Ganti 'Profile' menjadi 'Akun'
      body: FutureBuilder<List<Akun>>(
        future: _profilesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No users found.'));
          }

          final profiles = snapshot.data!;
          return ListView.builder(
            itemCount: profiles.length,
            itemBuilder: (context, index) {
              final profile = profiles[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(profile.username),
                  subtitle: Text(profile.email),
                  // Pastikan model Akun Anda memiliki 'uniqueID'
                  onTap: () => _navigateToUserDetail(profile.id),
                  // --- TAMBAHAN TOMBOL HAPUS DI SINI ---
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    color: Colors.red[700],
                    tooltip: 'Delete User',
                    onPressed: () {
                      // Panggil dialog konfirmasi
                      _showDeleteConfirmationDialog(profile);
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToCreateUser,
        tooltip: 'Add User',
        child: const Icon(Icons.add),
      ),
    );
  }
}