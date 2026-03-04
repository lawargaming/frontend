import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/services/core_service.dart';
import 'package:produk_coba_coba/src/core/screens/create_owner_screen.dart';

class PenggunaListScreen extends StatefulWidget {
  final String tenantID;
  final Akun profile;
  final Tenant tenant;

  const PenggunaListScreen({
    super.key,
    required this.tenantID,
    required this.profile,
    required this.tenant,
  });

  @override
  State<PenggunaListScreen> createState() => _PenggunaListScreenState();
}

class _PenggunaListScreenState extends State<PenggunaListScreen> {
  final CoreService _coreService = CoreService();
  late Future<List<Pengguna>> _penggunaFuture;

  @override
  void initState() {
    super.initState();
    _loadPengguna();
  }

  void _loadPengguna() {
    setState(() {
      _penggunaFuture = _coreService.getPenggunaForTenant(widget.tenantID);
    });
  }

  void _navigateToAddStaff() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CreateOwnerScreen(
          args: CreateOwnerArguments(
            profile: widget.profile,
            tenant: widget.tenant,
          ),
          isNewTenantSetup: false,
        ),
      ),
    );
    _loadPengguna();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Staff / Pengguna'),
        elevation: 0,
      ),
      body: FutureBuilder<List<Pengguna>>(
        future: _penggunaFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Belum ada staff.'));
          }

          final listPengguna = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: listPengguna.length,
            itemBuilder: (context, index) {
              final user = listPengguna[index];
              // Cek role untuk UI (Case Insensitive)
              final bool isOwner = user.roleName.toLowerCase().contains('owner');

              return Card(
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade200)
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: isOwner ? Colors.blue : Colors.blue.shade100,
                    child: Icon(
                      isOwner ? Icons.verified_user : Icons.person,
                      color: isOwner ? Colors.white : Colors.blue,
                    ),
                  ),
                  title: Text(
                    user.nama,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      // [PERBAIKAN] Menampilkan Posisi yang benar dari model
                      Text(
                        'Posisi: ${user.posisiName}',
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                      // Tampilkan Role juga jika perlu
                      Text(
                        'Role: ${user.roleName}',
                        style: TextStyle(color: Colors.grey[500], fontSize: 12),
                      ),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () {
                    // Placeholder action
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddStaff,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text("Tambah Staff"),
        backgroundColor: const Color(0xFF212529), // Sesuaikan dengan tema dark
        foregroundColor: Colors.white,
      ),
    );
  }
}