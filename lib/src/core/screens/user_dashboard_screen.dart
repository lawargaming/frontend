import 'package:flutter/material.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart'; // Diubah
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/screens/device_history_screen.dart';
import 'package:produk_coba_coba/services/api_service.dart'; // Impor ApiService

// (Import semua layar list Anda)
import 'package:produk_coba_coba/src/inventori/screens/produk_list_screen.dart';
import 'package:produk_coba_coba/src/inventori/screens/kategori_list_screen.dart';
import 'package:produk_coba_coba/src/inventori/screens/bahan_baku_list_screen.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/akun_kas_list_screen.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/penjualan_list_screen.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/pembelian_list_screen.dart';

class UserDashboardArguments {
  final Akun profile; // Diubah
  final Tenant tenant;
  final Pengguna pengguna;
  UserDashboardArguments({
    required this.profile,
    required this.tenant,
    required this.pengguna,
  });
}

class UserDashboardScreen extends StatelessWidget {
  final UserDashboardArguments args;

  const UserDashboardScreen({super.key, required this.args});


  void _logout(BuildContext context) async {
    // Panggil ApiService untuk logout dan hapus token
    await ApiService().logout();
    if (context.mounted) {
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/', (Route<dynamic> route) => false);
    }
  }


  void _navigateToHistory(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            DeviceHistoryScreen(history: args.profile.deviceHistory),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isAktif = args.tenant.status == 'aktif';
    final Color statusColor = isAktif ? Colors.green : Colors.red;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Hi, ${args.pengguna.nama}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => _logout(context),
          ),
        ],
      ),

      // --- SIDEBAR (DRAWER) DIPERBARUI ---
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            UserAccountsDrawerHeader(
              accountName: Text(args.pengguna.nama, style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onPrimary)),
              accountEmail: Text(args.profile.email, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onPrimary.withOpacity(0.8))),
              currentAccountPicture: CircleAvatar(
                backgroundColor: theme.colorScheme.surface,
                child: Text(
                  args.pengguna.nama.isNotEmpty ? args.pengguna.nama[0] : 'U',
                  style: theme.textTheme.headlineSmall?.copyWith(color: theme.colorScheme.primary),
                ),
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
              ),
            ),

            // --- Grup Menu Akuntansi (NAVIGASI DIPERBAIKI) ---
            _buildDrawerSectionTitle(context, 'Akuntansi'),
            _buildDrawerItem(
              icon: Icons.account_balance_wallet_outlined,
              text: 'Akun Kas',
              onTap: () => _navigateTo(context, '/akun_kas_list'),
            ),
            _buildDrawerItem(
              icon: Icons.point_of_sale_outlined,
              text: 'Penjualan',
              onTap: () => _navigateTo(context, '/penjualan_list'),
            ),
            _buildDrawerItem(
              icon: Icons.shopping_cart_outlined,
              text: 'Pembelian',
              onTap: () => _navigateTo(context, '/pembelian_list'),
            ),

            const Divider(indent: 16, endIndent: 16),

            // --- Grup Menu Inventori (NAVIGASI DIPERBAIKI) ---
            _buildDrawerSectionTitle(context, 'Inventori'),
            _buildDrawerItem(
              icon: Icons.shopping_bag_outlined,
              text: 'Produk',
              onTap: () {
                Navigator.pop(context); // Tutup drawer
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (context) => ProdukListScreen(tenantID: args.tenant.id),
                ));
              },
            ),
            _buildDrawerItem(
              icon: Icons.category_outlined,
              text: 'Kategori',
              onTap: () {
                Navigator.pop(context); // Tutup drawer
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (context) => KategoriListScreen(tenantID: args.tenant.id),
                ));
              },
            ),
            _buildDrawerItem(
              icon: Icons.grass_outlined,
              text: 'Bahan Baku',
              onTap: () {
                // INI ADALAH PERBAIKANNYA
                Navigator.pop(context); // Tutup drawer
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (context) => BahanBakuListScreen(tenantID: args.tenant.id),
                ));
              },
            ),

            const Divider(indent: 16, endIndent: 16),

            // --- Grup Menu Akun ---
            _buildDrawerSectionTitle(context, 'Sistem'),
            _buildDrawerItem(
              icon: Icons.history_outlined,
              text: 'Riwayat Perangkat',
              onTap: () {
                Navigator.pop(context); // Tutup drawer
                _navigateToHistory(context);
              },
            ),
            _buildDrawerItem(
              icon: Icons.logout,
              text: 'Logout',
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
      // --- AKHIR DARI SIDEBAR ---

      body: SingleChildScrollView( // <-- DIBUNGKUS SingleChildScrollView
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kartu Status Tenant
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Card(
                color: statusColor.withOpacity(0.1),
                elevation: 0, // Dibuat lebih subtle
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: statusColor.withOpacity(0.5)),
                ),
                child: ListTile(
                  leading: Icon(
                    isAktif ? Icons.check_circle_outline : Icons
                        .cancel_outlined,
                    color: statusColor,
                    size: 32,
                  ),
                  title: Text(
                    args.tenant.namaToko,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'Status: ${args.tenant.status.toUpperCase()}',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(
                        color: statusColor, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),

            // Kartu Info Pengguna
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Card(
                elevation: 0,
                color: theme.colorScheme.primary.withOpacity(0.05),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                      color: theme.colorScheme.primary.withOpacity(0.3)),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    child: const Icon(Icons.person_outline),
                  ),
                  title: Text('Login sebagai: ${args.pengguna.nama}'),
                  subtitle: Text('Posisi: ${args.pengguna.role.toUpperCase()}'),
                ),
              ),
            ),

            // Judul Daftar Perangkat
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 16, 8),
              child: Text(
                'Perangkat Terdaftar (Akun: ${args.profile.username})',
                style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onBackground.withOpacity(0.7)
                ),
              ),
            ),

            // ListView Perangkat
            args.profile.devices.isEmpty
                ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text('Tidak ada perangkat terdaftar.'),
              ),
            )
                : ListView.builder(
              shrinkWrap: true,
              // Penting untuk di dalam Column
              physics: const NeverScrollableScrollPhysics(),
              // Penting
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: args.profile.devices.length,
              itemBuilder: (context, index) {
                final device = args.profile.devices[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Icon(
                      device.type == 'primary'
                          ? Icons.star_rounded
                          : Icons.phone_android_rounded,
                      color: device.type == 'primary'
                          ? Colors.amber[700]
                          : theme.colorScheme.primary,
                    ),
                    title: Text(device.deviceId),
                    subtitle: Text('Tipe: ${device.type}'),
                  ),
                );
              },
            ),
            const SizedBox(height: 100), // Spasi di bawah
          ],
        ),
      ),
      // Floating button tidak diperlukan lagi, sudah ada di sidebar
      // floatingActionButton: ...
    );
  }
  void _navigateTo(BuildContext context, String routeName) {
    Navigator.pop(context); // Tutup drawer
    Navigator.of(context).pushNamed(
      routeName,
      arguments: {
        'tenantID': args.tenant.id,
        'penggunaID': args.pengguna.id,
      },
    );
  }
  // --- WIDGET HELPER UNTUK DRAWER ---

  Widget _buildDrawerSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
      child: Text(
        title.toUpperCase(),
        style: Theme
            .of(context)
            .textTheme
            .bodySmall
            ?.copyWith(
          fontWeight: FontWeight.w600,
          color: Theme
              .of(context)
              .colorScheme
              .primary
              .withOpacity(0.7),
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String text,
    required GestureTapCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(text),
      onTap: onTap,
    );
  }


}