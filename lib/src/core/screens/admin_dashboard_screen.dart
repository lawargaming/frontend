// [HARAP TIMPA SELURUH FILE admin_dashboard_screen.dart ANDA DENGAN INI]

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/services/auth_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final AuthService _dataService = AuthService();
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
      _profilesFuture = _dataService.getAllProfiles().catchError((e) {
        if (kDebugMode) {
          print('[Debug] AdminDashboard: Error saat _loadProfiles: $e');
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Gagal memuat list user: $e'),
                backgroundColor: Colors.red),
          );
        }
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
    try {
      await _dataService.logout();
    } catch (e) {
      print('Error saat logout: $e');
    }
    if (mounted) {
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/', (Route<dynamic> route) => false);
    }
  }

  // --- FUNGSI HAPUS (SAAT INI TIDAK DIGUNAKAN) ---
  // Kita tetap simpan logikanya jika nanti backend Anda diupdate
  Future<void> _showDeleteConfirmationDialog(Akun profile) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // User wajib memilih Yes/No
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Konfirmasi Hapus'),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                const Text('Apakah Anda yakin ingin menghapus user ini?'),
                const SizedBox(height: 8),
                Text(
                  '${profile.username} (${profile.email})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  '⚠️ Peringatan: Data yang dihapus tidak dapat dikembalikan dan akses login akan dicabut.',
                  style: TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Batal'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Hapus Permanen'),
              onPressed: () async {
                // Tutup dialog dulu agar UX lebih smooth
                Navigator.of(context).pop();

                // Eksekusi penghapusan
                await _executeDelete(profile.id);
              },
            ),
          ],
        );
      },
    );
  }

  // [ARCHITECT NOTE]: Logika Eksekusi Penghapusan Terpisah
  Future<void> _executeDelete(String userId) async {
    // Tampilkan loading overlay atau indicator jika perlu
    // Disini kita pakai simple scaffold messenger

    try {
      await _dataService.deleteUser(userId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ User berhasil dihapus'),
          backgroundColor: Colors.green,
        ),
      );

      // Refresh list agar user yang dihapus hilang dari layar
      _loadProfiles();

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Gagal menghapus: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // --- AKHIR FUNGSI HAPUS ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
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
                  onTap: () => _navigateToUserDetail(profile.id),

                  // --- PERBAIKAN: Tombol Hapus ---
                  // Kita tetap tampilkan tombolnya, tapi saat ditekan,
                  // ia akan memanggil dialog peringatan.
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    color: Colors.red[700],
                    tooltip: 'Delete User (Not Implemented in Backend)',
                    onPressed: () {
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