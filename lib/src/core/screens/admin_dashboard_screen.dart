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
    // --- PERINGATAN ---
    if (kDebugMode) {
      print('[Debug] AdminDashboard: Tombol Hapus Ditekan.');
      print('[Debug] AdminDashboard: FUNGSI INI AKAN GAGAL. Backend tidak memiliki endpoint /admin/delete/:id.');
    }

    // Tampilkan dialog error ke admin
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Operasi Tidak Didukung'),
          content: const Text(
              'Backend Anda saat ini tidak memiliki endpoint untuk admin menghapus pengguna lain. Silakan hubungi developer backend Anda.'),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK'))
          ],
        )
    );

    // --- Logika lama dinonaktifkan untuk mencegah crash ---
    /*
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          // ... (kode dialog Anda) ...
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _deleteUser(profile); // Panggil fungsi delete
              },
            ),
          ],
        );
      },
    );
    */
  }

  Future<void> _deleteUser(Akun profile) async {
    // ... (Logika ini tidak akan terpanggil karena dialog dinonaktifkan) ...
  }

  // --- AKHIR FUNGSI HAPUS ---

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