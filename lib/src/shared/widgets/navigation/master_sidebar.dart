import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// --- MODELS ---
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';

// --- ENUM UNTUK MENGHINDARI MAGIC STRINGS ---
enum SidebarMenu {
  dashboard,
  pos,
  booking,
  keuangan,
  penjualan,
  pengeluaran,
  inventaris,
  staff,
  pelanggan,
  laporan,
  pengaturan,
  none // Jika tidak ada menu yang aktif
}

class MasterSidebar extends StatelessWidget {
  final Tenant tenant;
  final Pengguna pengguna;
  final SidebarMenu activeMenu;
  final Function(String routeName) onNavigate; // Callback untuk string route
  final Function(Widget screen)? onNavigateWidget; // Callback untuk direct widget push (optional)
  final VoidCallback onLogout;
  final Function(String featureName)? onComingSoon; // Optional callback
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

  // --- INTERNAL PERMISSION LOGIC ---
  // Memindahkan logic _hasAccess ke sini agar tidak berulang di setiap screen
  bool _canAccess(String permissionName) {
    final String role = pengguna.role.toLowerCase();
    if (role.contains('owner') || role.contains('admin')) return true;
    return pengguna.permissions.contains(permissionName);
  }

  void _handleComingSoon(String feature) {
    if (onComingSoon != null) {
      onComingSoon!(feature);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEBEBEB),
      child: Column(
        children: [
          // 1. HEADER TENANT
          Container(
            height: isCompact ? 80 : 100,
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
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ),
                )
              ],
            ),
          ),

          // 2. MENU LIST
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  _SidebarGroup(title: "Menu Utama", children: [
                    _SidebarItem(
                      icon: Icons.grid_view_rounded,
                      label: "Dashboard",
                      isActive: activeMenu == SidebarMenu.dashboard,
                      onTap: () => onNavigate('/user_dashboard'), // Route string standar
                    ),
                    _SidebarItem(
                      icon: Icons.point_of_sale_rounded,
                      label: "Titik Penjualan (POS)",
                      isActive: activeMenu == SidebarMenu.pos,
                      onTap: () => onNavigate('/pos'),
                    ),
                    _SidebarItem(
                      icon: Icons.book_online_rounded,
                      label: "Manajemen Booking",
                      isActive: activeMenu == SidebarMenu.booking,
                      onTap: () => onNavigate('/booking_list'),
                    ),
                  ]),

                  if (_canAccess('lihat-akun-kas') || _canAccess('lihat-penjualan') || _canAccess('lihat-pembelian'))
                    _SidebarGroup(title: "Modul Keuangan", children: [
                      if (_canAccess('lihat-akun-kas'))
                        _SidebarItem(
                          icon: Icons.account_balance_wallet_outlined,
                          label: "Keuangan",
                          isActive: activeMenu == SidebarMenu.keuangan,
                          onTap: () => onNavigate('/akun_kas_list'),
                        ),
                      if (_canAccess('lihat-penjualan'))
                        _SidebarItem(
                          icon: Icons.receipt_long_rounded,
                          label: "Penjualan",
                          isActive: activeMenu == SidebarMenu.penjualan,
                          onTap: () => onNavigate('/penjualan_list'),
                        ),
                      if (_canAccess('lihat-pembelian'))
                        _SidebarItem(
                          icon: Icons.money_off_rounded,
                          label: "Pengeluaran",
                          isActive: activeMenu == SidebarMenu.pengeluaran,
                          onTap: () => onNavigate('/pengeluaran'),
                        ),
                    ]),

                  if (_canAccess('lihat-produk'))
                    _SidebarGroup(title: "Modul Inventaris", children: [
                      // Inventaris biasanya butuh Widget khusus, kita handle check-nya
                      _SidebarItem(
                        icon: Icons.inventory_2_outlined,
                        label: "Inventaris",
                        isActive: activeMenu == SidebarMenu.inventaris,
                        onTap: () {
                          // Logic khusus: jika parent menyediakan callback widget, gunakan itu.
                          // Jika tidak, fallback ke string route (opsional)
                          if (onNavigateWidget != null) {
                            // Note: Kita kirim event string khusus 'INVENTARIS_WIDGET'
                            // atau biarkan parent handle logic-nya via string '/inventaris'
                            onNavigate('/inventaris_hub');
                          } else {
                            onNavigate('/produk_list');
                          }
                        },
                      ),
                    ]),

                  if (_canAccess('kelola-staff'))
                    _SidebarGroup(title: "Modul Staff", children: [
                      _SidebarItem(
                        icon: Icons.people_outline_rounded,
                        label: "Tim & Staff",
                        isActive: activeMenu == SidebarMenu.staff,
                        onTap: () => onNavigate('/staff_list'),
                      ),
                    ]),

                  _SidebarGroup(title: "Lainnya", children: [
                    _SidebarItem(icon: Icons.person_outline, label: "Pelanggan", isActive: activeMenu == SidebarMenu.pelanggan, onTap: () => _handleComingSoon('Pelanggan')),
                    _SidebarItem(icon: Icons.analytics_outlined, label: "Laporan", isActive: activeMenu == SidebarMenu.laporan, onTap: () => _handleComingSoon('Laporan')),
                    _SidebarItem(icon: Icons.settings_outlined, label: "Pengaturan", isActive: activeMenu == SidebarMenu.pengaturan, onTap: () => _handleComingSoon('Pengaturan')),
                  ]),
                ],
              ),
            ),
          ),

          // 3. FOOTER USER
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
                          Text(pengguna.nama, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text(pengguna.role, style: GoogleFonts.poppins(fontSize: 11, color: Colors.black54)),
                        ],
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onLogout();
                  },
                  child: Row(children: [const Icon(Icons.logout_rounded, size: 20), const SizedBox(width: 8), Text("Logout", style: GoogleFonts.poppins(fontWeight: FontWeight.w600))]),
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}

// --- PRIVATE WIDGETS (Internal MasterSidebar only) ---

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
          child: Text(title.toUpperCase(), style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black45, letterSpacing: 1.0)),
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
        boxShadow: isActive ? [] : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: ListTile(
        onTap: () {
          HapticFeedback.lightImpact();
          if (!isActive) onTap(); // Prevent reload if already active
        },
        dense: true,
        visualDensity: VisualDensity.compact,
        leading: Icon(icon, size: 20, color: isActive ? Colors.white : Colors.black87),
        title: Text(label, style: GoogleFonts.poppins(fontSize: 13, fontWeight: isActive ? FontWeight.w600 : FontWeight.w500, color: isActive ? Colors.white : Colors.black87)),
        minLeadingWidth: 24,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
    );
  }
}