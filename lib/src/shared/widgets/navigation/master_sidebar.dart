// [FILE: lib/src/shared/widgets/navigation/master_sidebar.dart]

import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';

// --- MODELS ---
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/utils/user_extensions.dart';
import 'package:produk_coba_coba/src/core/constants/permission_constants.dart';
import 'package:produk_coba_coba/src/inventori/screens/inventory_hub_screen.dart';
import 'package:produk_coba_coba/src/invoice/screens/invoice_screen.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/pos_screen.dart';
import 'package:produk_coba_coba/src/core/screens/pengguna_list_screen.dart';
import 'package:produk_coba_coba/services/auth_service.dart';
import 'package:produk_coba_coba/src/shared/widgets/app_overlay_dialog.dart';

// --- SCREEN ARG IMPORTS ---
import 'package:produk_coba_coba/src/core/screens/user_dashboard_screen.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/booking_dashboard_screen.dart';
import 'package:produk_coba_coba/src/pajak/screens/pajak_screen.dart';

// =============================================================================
// 0. KEUANGAN DASHBOARD ARGUMENTS
// =============================================================================
class KeuanganDashboardArguments {
  final Akun profile;
  final Tenant tenant;
  final Pengguna pengguna;
  const KeuanganDashboardArguments({
    required this.profile,
    required this.tenant,
    required this.pengguna,
  });
}

// =============================================================================
// 0.1 SIDEBAR NAVIGATION HELPER
// Centralized routing logic — SEMUA dashboard screen memanggil ini.
// Tidak perlu duplikasi _navigateTo() di setiap screen lagi.
// =============================================================================
class SidebarNavigationHelper {
  SidebarNavigationHelper._(); // Prevent instantiation

  /// Tag untuk debug logging
  static const String _tag = 'SidebarNav';

  /// Main navigation handler. Panggil dari setiap screen:
  /// ```dart
  /// SidebarNavigationHelper.navigateTo(
  ///   context: context,
  ///   routeName: routeName,
  ///   currentRoute: '/user_dashboard',
  ///   profile: widget.args.profile,
  ///   tenant: widget.args.tenant,
  ///   pengguna: widget.args.pengguna,
  ///   scaffoldKey: _scaffoldKey,
  /// );
  /// ```
  static void navigateTo({
    required BuildContext context,
    required String routeName,
    required String currentRoute,
    required Akun profile,
    required Tenant tenant,
    required Pengguna pengguna,
    GlobalKey<ScaffoldState>? scaffoldKey,
  }) {
    HapticFeedback.selectionClick();

    if (kDebugMode) {
      developer.log('\u{1F680} [$currentRoute] \u{2192} $routeName', name: _tag);
    }

    // Tutup drawer mobile jika sedang terbuka
    if (scaffoldKey?.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }

    // Sudah di halaman ini → abaikan
    if (routeName == currentRoute) return;

    // ═══════════════════════════════════════════════════
    // CASE 1: Dashboard → clearStack (kembali ke root)
    // ═══════════════════════════════════════════════════
    if (routeName == '/user_dashboard') {
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/user_dashboard',
        (route) => false,
        arguments: UserDashboardArguments(
          profile: profile,
          tenant: tenant,
          pengguna: pengguna,
        ),
      );
      return;
    }

    // ═══════════════════════════════════════════════════
    // CASE 2: Booking → BookingDashboardArguments
    // ═══════════════════════════════════════════════════
    if (routeName == '/booking_list') {
      Navigator.of(context).pushNamed(routeName, arguments: BookingDashboardArguments(
        profile: profile,
        tenant: tenant,
        pengguna: pengguna,
      ));
      return;
    }

    // ═══════════════════════════════════════════════════
    // CASE 3: Keuangan Dashboard → KeuanganDashboardArguments
    // ═══════════════════════════════════════════════════
    if (routeName == '/keuangan_dashboard') {
      Navigator.of(context).pushNamed(routeName, arguments: KeuanganDashboardArguments(
        profile: profile,
        tenant: tenant,
        pengguna: pengguna,
      ));
      return;
    }

    // ═══════════════════════════════════════════════════
    // CASE 4: Pengeluaran → UserDashboardArguments
    // ═══════════════════════════════════════════════════
    if (routeName == '/pengeluaran') {
      Navigator.of(context).pushNamed(routeName, arguments: UserDashboardArguments(
        profile: profile,
        tenant: tenant,
        pengguna: pengguna,
      ));
      return;
    }

    // ═══════════════════════════════════════════════════
    // CASE 4.5: Invoice → InvoiceArguments
    // ═══════════════════════════════════════════════════
    if (routeName == '/invoice') {
      Navigator.of(context).pushNamed(routeName, arguments: InvoiceArguments(
        profile: profile,
        tenant: tenant,
        pengguna: pengguna,
      ));
      return;
    }

    // ═══════════════════════════════════════════════════
    // CASE 4.6: Riwayat Pembayaran → InvoiceArguments
    // ═══════════════════════════════════════════════════
    if (routeName == '/riwayat_pembayaran') {
      Navigator.of(context).pushNamed(routeName, arguments: InvoiceArguments(
        profile: profile,
        tenant: tenant,
        pengguna: pengguna,
      ));
      return;
    }

    // ═══════════════════════════════════════════════════
    // CASE 5: Direct widget push (tanpa named route)
    // ═══════════════════════════════════════════════════
    if (routeName == '/inventory_hub') {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => InventoryHubScreen(
          profile: profile,
          tenant: tenant,
          pengguna: pengguna,
        ),
      ));
      return;
    }

    if (routeName == '/pos') {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => PosScreen(
          profile: profile,
          tenant: tenant,
          pengguna: pengguna,
        ),
      ));
      return;
    }

    if (routeName == '/staff_list') {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => PenggunaListScreen(
          tenantID: tenant.id,
          profile: profile,
          tenant: tenant,
        ),
      ));
      return;
    }

    // ═══════════════════════════════════════════════════
    // CASE 6: Pajak → PajakScreenArguments
    // ═══════════════════════════════════════════════════
    if (routeName == '/pajak') {
      Navigator.of(context).pushNamed(routeName, arguments: PajakScreenArguments(
        profile: profile,
        tenant: tenant,
        pengguna: pengguna,
      ));
      return;
    }

    // ═══════════════════════════════════════════════════
    // CASE 7: Generic routes (Map-based arguments)
    // ═══════════════════════════════════════════════════
    Navigator.of(context).pushNamed(routeName, arguments: {
      'tenantID': tenant.id,
      'penggunaID': pengguna.id,
    });
  }
}

// --- ENUM ---
enum SidebarMenu {
  dashboard,
  pos,
  booking,
  keuangan,
  penjualan,
  pengeluaran,
  inventaris,
  invoice,
  riwayatPembayaran,
  staff,
  pelanggan,
  laporan,
  pengaturan,
  none
}

// =============================================================================
// 1. MASTER LAYOUT (WRAPPER PRAKTIS UNTUK HALAMAN BARU)
// Gunakan ini untuk halaman standar (List Staff, Produk, Laporan, dll)
// =============================================================================
class MasterLayout extends StatelessWidget {
  final Widget body;
  final String title;
  final SidebarMenu activeMenu;
  final Tenant tenant;
  final Pengguna pengguna;
  final Akun profile;
  final List<Widget>? actions;
  final FloatingActionButton? floatingActionButton;
  final Color? backgroundColor;

  const MasterLayout({
    super.key,
    required this.body,
    required this.title,
    required this.activeMenu,
    required this.tenant,
    required this.pengguna,
    required this.profile,
    this.actions,
    this.floatingActionButton,
    this.backgroundColor,
  });

  void _handleNavigate(BuildContext context, String routeName) {
    SidebarNavigationHelper.navigateTo(
      context: context,
      routeName: routeName,
      currentRoute: '/', // Provide a default or pass it if you want MasterLayout to know
      profile: profile,
      tenant: tenant,
      pengguna: pengguna,
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    HapticFeedback.mediumImpact();
    await AuthService().logout();
    if (context.mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Instance Sidebar
    final sidebar = MasterSidebar(
      tenant: tenant,
      pengguna: pengguna,
      activeMenu: activeMenu,
      onNavigate: (route) => _handleNavigate(context, route),
      onLogout: () => _handleLogout(context),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 800; // Breakpoint Tablet/Desktop

        // --- DESKTOP MODE ---
        if (isDesktop) {
          return Scaffold(
            backgroundColor: backgroundColor ?? const Color(0xFFF5F6FA),
            body: Row(
              children: [
                SizedBox(width: 270, child: sidebar), // Sidebar Menetap
                Expanded(
                  child: Scaffold(
                    appBar: AppBar(title: Text(title), actions: actions, elevation: 0),
                    body: body,
                    floatingActionButton: floatingActionButton,
                  ),
                ),
              ],
            ),
          );
        }

        // --- MOBILE MODE ---
        return Scaffold(
          backgroundColor: backgroundColor ?? const Color(0xFFF5F6FA),
          appBar: AppBar(title: Text(title), actions: actions),
          drawer: Drawer(width: constraints.maxWidth * 0.85, child: sidebar), // Sidebar Geser
          body: body,
          floatingActionButton: floatingActionButton,
        );
      },
    );
  }
}

// =============================================================================
// 2. MASTER SIDEBAR (WIDGET MENU MURNI)
// Digunakan internal oleh MasterLayout, atau manual oleh UserDashboardScreen
// =============================================================================
class MasterSidebar extends StatelessWidget {
  final Tenant tenant;
  final Pengguna pengguna;
  final SidebarMenu activeMenu;
  final Function(String routeName) onNavigate;
  final Function(Widget screen)? onNavigateWidget;
  final VoidCallback onLogout;
  final Function(String featureName)? onComingSoon;
  final bool isCompact;

  const MasterSidebar({
    super.key,
    required this.tenant,
    required this.pengguna,
    required this.activeMenu,
    required this.onNavigate,
    required this.onLogout,
    this.onNavigateWidget,
    this.onComingSoon,
    this.isCompact = false,
  });

  void _handleComingSoon(BuildContext context, String feature) {
    if (onComingSoon != null) {
      onComingSoon!(feature);
    } else {
      AppOverlayDialog.showWarning(
        context,
        title: "Segera Hadir! 🚧",
        message: "Fitur $feature sedang dalam tahap pengembangan. Nantikan update selanjutnya!",
        buttonText: "Mengerti",
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEBEBEB),
      child: Column(
        children: [
          // ── HEADER TENANT ──
          Container(
            height: 100,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            color: const Color(0xFF212121),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.store_rounded, color: Colors.black, size: 20),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    tenant.namaToko,
                    style: AppTextStyles.poppinsWhite16w600,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ),
                )
              ],
            ),
          ),

          // ── MENU LIST ──
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              physics: const ClampingScrollPhysics(),
              child: Column(
                children: [
                  _SidebarGroup(title: "Menu Utama", children: [
                    _SidebarItem(
                      icon: Icons.grid_view_rounded,
                      label: "Dashboard",
                      isActive: activeMenu == SidebarMenu.dashboard,
                      onTap: () => onNavigate('/user_dashboard'),
                    ),
                    if (pengguna.can(PermissionConstants.aksesPos))
                      _SidebarItem(
                        icon: Icons.point_of_sale_rounded,
                        label: "Titik Penjualan (POS)",
                        isActive: activeMenu == SidebarMenu.pos,
                        onTap: () => onNavigate('/pos'),
                      ),
                    if (pengguna.can(PermissionConstants.kelolaBooking))
                      _SidebarItem(
                        icon: Icons.book_online_rounded,
                        label: "Manajemen Booking",
                        isActive: activeMenu == SidebarMenu.booking,
                        onTap: () => onNavigate('/booking_list'),
                      ),
                  ]),

                  if (pengguna.can(PermissionConstants.kelolaAkunKas) || pengguna.can(PermissionConstants.kelolaPenjualan) || pengguna.can(PermissionConstants.kelolaBebanOperasional))
                    _SidebarGroup(title: "Modul Keuangan", children: [
                      if (pengguna.can(PermissionConstants.kelolaAkunKas))
                        _SidebarItem(
                          icon: Icons.account_balance_wallet_outlined,
                          label: "Keuangan",
                          isActive: activeMenu == SidebarMenu.keuangan,
                          onTap: () => onNavigate('/keuangan_dashboard'),
                        ),
                      if (pengguna.can(PermissionConstants.kelolaPenjualan))
                        _SidebarItem(
                          icon: Icons.receipt_long_rounded,
                          label: "Penjualan",
                          isActive: activeMenu == SidebarMenu.penjualan,
                          onTap: () => _handleComingSoon(context, 'Penjualan'),
                        ),
                      if (pengguna.can(PermissionConstants.kelolaBebanOperasional))
                        _SidebarItem(
                          icon: Icons.money_off_rounded,
                          label: "Pengeluaran",
                          isActive: activeMenu == SidebarMenu.pengeluaran,
                          onTap: () => onNavigate('/pengeluaran'),
                        ),
                    ]),

                  if (pengguna.can(PermissionConstants.kelolaProduk))
                    _SidebarGroup(title: "Modul Inventaris", children: [
                      _SidebarItem(
                        icon: Icons.inventory_2_outlined,
                        label: 'Inventaris',
                        isActive: activeMenu == SidebarMenu.inventaris,
                        onTap: () => onNavigate('/inventory_hub'),
                      ),
                      _SidebarItem(
                        icon: Icons.receipt_long_rounded,
                        label: 'Invoice',
                        isActive: activeMenu == SidebarMenu.invoice,
                        onTap: () => onNavigate('/invoice'),
                      ),
                      _SidebarItem(
                        icon: Icons.history_rounded,
                        label: 'Riwayat Pembayaran',
                        isActive: activeMenu == SidebarMenu.riwayatPembayaran,
                        onTap: () => onNavigate('/riwayat_pembayaran'),
                      ),
                    ]),

                  if (pengguna.can(PermissionConstants.kelolaStaff))
                    _SidebarGroup(title: "Modul Staff", children: [
                      _SidebarItem(
                        icon: Icons.people_outline_rounded,
                        label: "Tim & Staff",
                        isActive: activeMenu == SidebarMenu.staff,
                        onTap: () => _handleComingSoon(context, 'Tim & Staff'),
                      ),
                    ]),

                  _SidebarGroup(title: "Modul Pelanggan", children: [
                    if (pengguna.can(PermissionConstants.kelolaPelanggan))
                      _SidebarItem(icon: Icons.person_outline, label: "Pelanggan", isActive: activeMenu == SidebarMenu.pelanggan, onTap: () => _handleComingSoon(context, 'Pelanggan')),
                  ]),

                  _SidebarGroup(title: "Modul Laporan", children: [
                    if (pengguna.can(PermissionConstants.laporanPenjualan))
                      _SidebarItem(icon: Icons.analytics_outlined, label: "Laporan", isActive: activeMenu == SidebarMenu.laporan, onTap: () => _handleComingSoon(context, 'Laporan')),
                  ]),

                  _SidebarGroup(title: "Modul Pengaturan", children: [
                    _SidebarItem(
                      icon: Icons.receipt_long_outlined,
                      label: "Pajak & Biaya Layanan",
                      isActive: activeMenu == SidebarMenu.pengaturan,
                      onTap: () => onNavigate('/pajak'),
                    ),
                  ]),
                ],
              ),
            ),
          ),

          // ── FOOTER USER ──
          Container(
            padding: const EdgeInsets.all(20),
            color: const Color(0xFFE0E0E0),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(radius: 20, backgroundColor: Colors.grey[600], child: const Icon(Icons.person, color: Colors.white, size: 20)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(pengguna.nama, style: AppTextStyles.bold13),
                          Text(pengguna.roleDisplay, style: AppTextStyles.poppinsGrey54_11),
                        ],
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    final confirmed = await AppOverlayDialog.showConfirm(
                      context,
                      title: 'Konfirmasi Logout',
                      message: 'Apakah Anda yakin ingin keluar dari sesi ini?',
                      confirmText: 'Logout',
                      cancelText: 'Batal',
                      confirmColor: const Color(0xFFEF4444),
                    );
                    if (confirmed) onLogout();
                  },
                  child: Row(children: [const Icon(Icons.logout_rounded, size: 20), const SizedBox(width: 8), Text("Logout", style: AppTextStyles.w600_13)]),
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}

// --- PRIVATE WIDGETS ---
class _SidebarGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SidebarGroup({required this.title, required this.children});
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 12, bottom: 8, top: 8),
          child: Text(title.toUpperCase(), style: AppTextStyles.caption),
          ),
        ...children,
        const SizedBox(height: 8),
      ],
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;
  const _SidebarItem({required this.icon, required this.label, required this.onTap, this.isActive = false});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFF333333) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        
      ),
      child: ListTile(
        onTap: () {
          HapticFeedback.lightImpact();
          if (!isActive) onTap();
        },
        dense: true,
        visualDensity: VisualDensity.compact,
        leading: Icon(icon, size: 20, color: isActive ? Colors.white : Colors.black87),
        title: Text(label, style: AppTextStyles.bodyMedium.copyWith(fontWeight: isActive ? FontWeight.w600 : FontWeight.w500, color: isActive ? Colors.white : Colors.black87)),
        minLeadingWidth: 24,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
    );
  }
}