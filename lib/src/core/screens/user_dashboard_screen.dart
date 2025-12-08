import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/screens/device_history_screen.dart';
import 'package:produk_coba_coba/services/auth_service.dart';
import 'package:produk_coba_coba/src/inventori/screens/inventory_hub_screen.dart';

// Import Layar
import 'package:produk_coba_coba/src/inventori/screens/produk_list_screen.dart';
import 'package:produk_coba_coba/src/inventori/screens/kategori_list_screen.dart';
import 'package:produk_coba_coba/src/inventori/screens/bahan_baku_list_screen.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/akun_kas_list_screen.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/penjualan_list_screen.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/pembelian_list_screen.dart';
import 'package:produk_coba_coba/src/core/screens/create_owner_screen.dart';
import 'package:produk_coba_coba/src/core/screens/pengguna_list_screen.dart';

class UserDashboardArguments {
  final Akun profile;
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

  // --- LOGIKA PERMISSION ---
  bool _hasAccess(String permissionName) {
    // 1. Cek apakah Owner (Super Admin) -> Selalu True
    final String role = args.pengguna.role.toLowerCase();
    if (role.contains('owner') || role.contains('admin')) {
      return true;
    }

    // 2. Cek permission list dari Backend
    // Pastikan nama permission di sini SAMA PERSIS dengan di database backend
    return args.pengguna.permissions.contains(permissionName);
  }

  void _logout(BuildContext context) async {
    await AuthService().logout();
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

  void _navigateTo(BuildContext context, String routeName) {
    if (kDebugMode) {
      print('[Debug] UserDashboard: Navigasi ke $routeName');
    }
    Navigator.pop(context);
    Navigator.of(context).pushNamed(
      routeName,
      arguments: {
        'tenantID': args.tenant.id,
        'penggunaID': args.pengguna.id,
      },
    );
  }

  void _navigateToStaffList(BuildContext context) {
    Navigator.pop(context);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PenggunaListScreen(
          tenantID: args.tenant.id,
          profile: args.profile,
          tenant: args.tenant,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isAktif = args.tenant.status == 'aktif';
    final Color statusColor = isAktif ? Colors.green.shade700 : Colors.red.shade700;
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

      // --- SIDEBAR DENGAN PERMISSION CHECK ---
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            UserAccountsDrawerHeader(
              accountName: Text(
                  args.pengguna.nama,
                  style: GoogleFonts.poppins(
                      color: theme.colorScheme.onPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w600
                  )
              ),
              accountEmail: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      args.profile.email,
                      style: GoogleFonts.poppins(
                          color: theme.colorScheme.onPrimary.withOpacity(0.8),
                          fontSize: 12
                      )
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    // Menampilkan ROLE/POSISI yang benar dari backend
                    child: Text(
                      args.pengguna.role.toUpperCase(),
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  )
                ],
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: theme.colorScheme.surface,
                child: Text(
                  args.pengguna.nama.isNotEmpty ? args.pengguna.nama[0].toUpperCase() : 'U',
                  style: theme.textTheme.headlineSmall?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w600),
                ),
              ),
              decoration: BoxDecoration(color: theme.colorScheme.primary),
            ),

            // --- MENU UMUM ---
            // Biasanya POS dan Dashboard bisa diakses semua yang login (atau buat permission khusus)
            _buildDrawerItem(
              context,
              icon: Icons.point_of_sale_outlined,
              text: 'Titik Penjualan (POS)',
              onTap: () => _navigateTo(context, '/pos'),
            ),
            _buildDrawerItem(
              context,
              icon: Icons.dashboard_outlined,
              text: 'Dashboard',
              onTap: () => Navigator.pop(context),
            ),
            // --- LAYANAN UTAMA ---
            _buildDrawerSectionTitle(context, 'Layanan'),

            // [FITUR BARU] Booking (Akses untuk SEMUA role)
            _buildDrawerItem(
              context,
              icon: Icons.calendar_month_outlined, // Ikon Kalender
              text: 'Daftar Booking',
              onTap: () => _navigateTo(context, '/booking_list'),
            ),


            // --- AKUNTANSI GROUP ---
            if (_hasAccess('lihat-akun-kas') || _hasAccess('lihat-penjualan') || _hasAccess('lihat-pembelian'))
              _buildDrawerSectionTitle(context, 'Akuntansi'),

            if (_hasAccess('lihat-akun-kas'))
              _buildDrawerItem(context, icon: Icons.account_balance_wallet_outlined, text: 'Akun Kas', onTap: () => _navigateTo(context, '/akun_kas_list')),

            if (_hasAccess('lihat-penjualan'))
              _buildDrawerItem(context, icon: Icons.receipt_long_outlined, text: 'Penjualan', onTap: () => _navigateTo(context, '/penjualan_list')),

            if (_hasAccess('lihat-pembelian'))
              _buildDrawerItem(context, icon: Icons.shopping_cart_outlined, text: 'Pembelian', onTap: () => _navigateTo(context, '/pembelian_list')),


            const Divider(indent: 16, endIndent: 16),

            // --- INVENTORI GROUP ---
            // --- REVISI KONSEP 1: PUSAT INVENTARIS (HUB) ---
            if (_hasAccess('lihat-produk') || _hasAccess('lihat-kategori') || _hasAccess('lihat-bahan-baku'))
              _buildDrawerSectionTitle(context, 'Inventori'),

            if (_hasAccess('lihat-produk') || _hasAccess('lihat-kategori') || _hasAccess('lihat-bahan-baku'))
              _buildDrawerItem(
                context,
                icon: Icons.grid_view_rounded, // Ikon Grid yang lebih merepresentasikan dashboard
                text: 'Pusat Inventaris',      // Nama baru yang lebih profesional
                onTap: () {
                  Navigator.pop(context); // Tutup Drawer
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => InventoryHubScreen(tenantID: args.tenant.id),
                    ),
                  );
                },
              ),
            const Divider(indent: 16, endIndent: 16),

            // --- MANAJEMEN TOKO GROUP ---
            _buildDrawerSectionTitle(context, 'Manajemen Toko'),

            // [MENU KELOLA STAFF]
            // Akan muncul jika Owner ATAU punya permission 'kelola-staff'
            if (_hasAccess('kelola-staff'))
              _buildDrawerItem(
                context,
                icon: Icons.people_alt_outlined,
                text: 'Kelola Staff / Pengguna',
                onTap: () => _navigateToStaffList(context),
              ),

            // Riwayat Perangkat biasanya untuk Owner
            if (_hasAccess('lihat-riwayat-perangkat') || args.pengguna.role.toLowerCase().contains('owner'))
              _buildDrawerItem(
                context,
                icon: Icons.history_outlined,
                text: 'Riwayat Perangkat',
                onTap: () => _navigateToHistory(context),
              ),

            _buildDrawerItem(
              context,
              icon: Icons.logout_outlined,
              text: 'Logout',
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),

      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kartu Status Tenant
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Card(
                color: statusColor.withOpacity(0.1),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: statusColor.withOpacity(0.5)),
                ),
                child: ListTile(
                  leading: Icon(isAktif ? Icons.check_circle_outline : Icons.cancel_outlined, color: statusColor, size: 32),
                  title: Text(args.tenant.namaToko, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  subtitle: Text('Status: ${args.tenant.status.toUpperCase()}', style: theme.textTheme.bodyMedium?.copyWith(color: statusColor, fontWeight: FontWeight.w600)),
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
                  side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.3)),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    child: const Icon(Icons.person_outline),
                  ),
                  title: Text('Login sebagai: ${args.pengguna.nama}'),
                  // [PERBAIKAN UI] Menampilkan Posisi/Role yang benar
                  subtitle: Text(
                      'Posisi: ${args.pengguna.posisi != '-' ? args.pengguna.posisi : args.pengguna.role}',
                      style: const TextStyle(fontWeight: FontWeight.bold)
                  ),
                ),
              ),
            ),

            // List Perangkat
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 16, 8),
              child: Text(
                'Perangkat Terdaftar',
                style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onBackground.withOpacity(0.7)),
              ),
            ),
            args.profile.devices.isEmpty
                ? const Center(child: Padding(padding: EdgeInsets.all(32.0), child: Text('Tidak ada perangkat terdaftar.')))
                : ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: args.profile.devices.length,
              itemBuilder: (context, index) {
                final device = args.profile.devices[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Icon(
                      device.type == 'primary' ? Icons.star_rounded : Icons.phone_android_rounded,
                      color: device.type == 'primary' ? Colors.amber[700] : theme.colorScheme.primary,
                    ),
                    title: Text(device.deviceId),
                    subtitle: Text('Tipe: ${device.type}'),
                  ),
                );
              },
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 20.0, 16.0, 8.0),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
        ),
      ),
    );
  }

  Widget _buildDrawerItem(BuildContext context, {required IconData icon, required String text, required GestureTapCallback onTap}) {
    return ListTileTheme(
      selectedColor: Theme.of(context).colorScheme.primary,
      child: ListTile(
        leading: Icon(icon),
        title: Text(text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        horizontalTitleGap: 8,
      ),
    );
  }
}