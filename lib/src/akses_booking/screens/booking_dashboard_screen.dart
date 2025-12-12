import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Untuk HapticFeedback
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

// --- SERVICE IMPORTS ---
import 'package:produk_coba_coba/services/booking_service.dart';
import 'package:produk_coba_coba/services/auth_service.dart';

// --- MODEL IMPORTS ---
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';

// --- SCREEN IMPORTS ---
import 'package:produk_coba_coba/src/inventori/screens/inventory_hub_screen.dart';
import 'package:produk_coba_coba/src/core/screens/pengguna_list_screen.dart';

// --- TAB IMPORTS ---
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/timeline_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/riwayat_sesi_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/aset_list_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/tarif_list_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/widgets/create_booking_dialog.dart';

// =============================================================================
// 1. CONFIGURATION & ARGUMENTS
// =============================================================================

class BookingDashboardArguments {
  final Akun profile;
  final Tenant tenant;
  final Pengguna pengguna;
  const BookingDashboardArguments({
    required this.profile,
    required this.tenant,
    required this.pengguna,
  });
}

class DashboardConfig {
  static const double tabletBreakpoint = 800.0;
  static const double sidebarWidth = 270.0;
  static const Duration animationDuration = Duration(milliseconds: 350);
  static const Curve animationCurve = Curves.easeInOutCubicEmphasized;
}

// =============================================================================
// 2. MAIN SCREEN (STATEFUL)
// =============================================================================

class BookingDashboardScreen extends StatefulWidget {
  final BookingDashboardArguments args;

  const BookingDashboardScreen({
    super.key,
    required this.args,
  });

  @override
  State<BookingDashboardScreen> createState() => _BookingDashboardScreenState();
}

class _BookingDashboardScreenState extends State<BookingDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AsetBookingService _bookingService = AsetBookingService(); // Keep for future use
  Key _refreshKey = UniqueKey();
  DateTime _selectedDate = DateTime.now();

  // UI State
  bool _isSidebarOpen = true;

  // [FIX]: GlobalKey untuk mengakses Scaffold State tanpa error context
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('id_ID', null);
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- BUSINESS LOGIC ---

  bool _hasAccess(String permissionName) {
    final String role = widget.args.pengguna.role.toLowerCase();
    if (role.contains('owner') || role.contains('admin')) return true;
    return widget.args.pengguna.permissions.contains(permissionName);
  }

  Future<void> _handleLogout() async {
    HapticFeedback.lightImpact();
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text('Apakah Anda yakin ingin keluar dari sesi ini?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService().logout();
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    }
  }

  void _navigateTo(String routeName, {bool direct = false, Widget? screen}) {
    HapticFeedback.selectionClick();
    final isMobile = MediaQuery.of(context).size.width < DashboardConfig.tabletBreakpoint;

    // [FIX]: Gunakan _scaffoldKey untuk cek drawer
    if (isMobile && (_scaffoldKey.currentState?.isDrawerOpen ?? false)) {
      Navigator.pop(context); // Tutup drawer
    }

    if (routeName == '/booking_list') return;

    if (direct && screen != null) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    } else {
      if (routeName == '/user_dashboard') {
        Navigator.pop(context);
      } else {
        Navigator.of(context).pushNamed(
          routeName,
          arguments: {'tenantID': widget.args.tenant.id, 'penggunaID': widget.args.pengguna.id},
        );
      }
    }
  }

  void _showFeatureUnderConstruction(String featureName) {
    HapticFeedback.mediumImpact();
    // [FIX]: Gunakan _scaffoldKey untuk cek drawer
    if (MediaQuery.of(context).size.width < DashboardConfig.tabletBreakpoint) {
      if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
        Navigator.pop(context);
      }
    }
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.handyman_rounded, size: 48, color: Colors.orange[700]),
        title: Text('Fitur $featureName'),
        content: const Text('Modul ini sedang dikembangkan untuk performa terbaik.', textAlign: TextAlign.center),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Mengerti'))],
      ),
    );
  }

  void _onDateChanged(DateTime newDate) {
    setState(() => _selectedDate = newDate);
  }

  void _showCreateReservation() async {
    HapticFeedback.lightImpact();
    final String safeTenantID = widget.args.tenant.id ?? '';
    final String safePenggunaID = widget.args.pengguna.id ?? '';

    if (safeTenantID.isEmpty || safePenggunaID.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error: ID Tenant atau Pengguna tidak valid"), backgroundColor: Colors.red),
      );
      return;
    }

    final result = await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CreateBookingDialog(
        tenantID: safeTenantID,
        penggunaID: safePenggunaID,
        initialDate: _selectedDate,
      ),
    );

    if (result == true) {
      setState(() => _refreshKey = UniqueKey());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Reservasi berhasil dibuat"), backgroundColor: Colors.green),
      );
    }
  }

  // --- RENDER METHOD ---

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth >= DashboardConfig.tabletBreakpoint;

        // --- SIDEBAR ---
        final sidebar = _SidebarContent(
          args: widget.args,
          hasAccess: _hasAccess,
          onLogout: _handleLogout,
          onNavigate: (r) => _navigateTo(r),
          onNavigateWidget: (w) => _navigateTo(w.toString(), direct: true, screen: w),
          onComingSoon: _showFeatureUnderConstruction,
          isCompact: isLargeScreen,
          onDashboardTap: () => _navigateTo('/user_dashboard'),        );

        // --- BODY CONTENT (Reusable) ---
        final bodyContent = Column(
          children: [
            // Toolbar (Date & Filter)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: Colors.white,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - (isLargeScreen && _isSidebarOpen ? DashboardConfig.sidebarWidth + 48 : 32)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Date Navigator
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(onTap: () => _onDateChanged(_selectedDate.subtract(const Duration(days: 1))), child: const Icon(Icons.chevron_left, color: Colors.black)),
                            const SizedBox(width: 8),
                            Text(DateFormat('d MMM yyyy', 'id_ID').format(_selectedDate), style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.w600)),
                            const SizedBox(width: 8),
                            InkWell(onTap: () => _onDateChanged(_selectedDate.add(const Duration(days: 1))), child: const Icon(Icons.chevron_right, color: Colors.black)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Action Buttons
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {},
                            icon: const Icon(Icons.filter_list, size: 16),
                            label: const Text("Filter"),
                            style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.black,
                                side: BorderSide(color: Colors.grey[300]!),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: _showCreateReservation,
                            icon: const Icon(Icons.add_circle_outline, size: 16, color: Colors.white),
                            label: const Text("Reservasi"),
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ),
            ),

            // Tab Bar
            Container(
              color: Colors.white,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey[300]!))),
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  labelColor: Colors.black,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: Colors.black,
                  indicatorWeight: 3,
                  labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  tabs: const [
                    Tab(text: "Dasbor Timeline"),
                    Tab(text: "Riwayat Sesi"),
                    Tab(text: "Aset (Meja/Unit)"),
                    Tab(text: "Tarif Harga"),
                  ],
                ),
              ),
            ),

            // Tab Content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                key: _refreshKey,
                children: [
                  TimelineTab(tenantID: widget.args.tenant.id ?? '', selectedDate: _selectedDate),
                  RiwayatSesiTab(tenantID: widget.args.tenant.id ?? '', selectedDate: _selectedDate),
                  AsetListTab(tenantID: widget.args.tenant.id ?? ''),
                  TarifListTab(tenantID: widget.args.tenant.id ?? ''),
                ],
              ),
            ),
          ],
        );


        if (isLargeScreen) {
          // =======================================================
          // DESKTOP LAYOUT (Row: Sidebar + Body)
          // =======================================================
          return Scaffold(
            // [NOTE]: Key aman dipasang di desktop juga
            key: _scaffoldKey,
            backgroundColor: const Color(0xFFF5F6FA),
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Animated Sidebar
                AnimatedContainer(
                  duration: DashboardConfig.animationDuration,
                  curve: DashboardConfig.animationCurve,
                  width: _isSidebarOpen ? DashboardConfig.sidebarWidth : 0,
                  child: ClipRect(
                    child: OverflowBox(
                      minWidth: DashboardConfig.sidebarWidth,
                      maxWidth: DashboardConfig.sidebarWidth,
                      alignment: Alignment.topLeft,
                      child: sidebar,
                    ),
                  ),
                ),

                // Main Content
                Expanded(
                  child: Column(
                    children: [
                      // Desktop Header
                      _BookingDesktopHeader(
                        dateText: DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
                        isSidebarOpen: _isSidebarOpen,
                        onToggleSidebar: () {
                          HapticFeedback.lightImpact();
                          setState(() => _isSidebarOpen = !_isSidebarOpen);
                        },
                      ),
                      // Body
                      Expanded(child: bodyContent),
                    ],
                  ),
                ),
              ],
            ),
          );
        } else {
          // =======================================================
          // MOBILE LAYOUT (Standard Scaffold)
          // =======================================================
          return Scaffold(
            // [FIX]: Pasang GlobalKey di sini untuk Mobile Scaffold
            key: _scaffoldKey,
            backgroundColor: Colors.white,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.black87),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
                    style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
                  ),
                  Text(
                    "Manajemen Booking",
                    style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                ],
              ),
              actions: [
                IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.notifications_outlined, color: Colors.black54)
                ),
                const SizedBox(width: 16),
              ],
            ),
            drawer: Drawer(width: constraints.maxWidth * 0.85, child: sidebar),
            body: bodyContent,
          );
        }
      },
    );
  }
}


// =============================================================================
// 3. WIDGETS (Sidebar & Header)
// =============================================================================

class _BookingDesktopHeader extends StatelessWidget {
  final String dateText;
  final bool isSidebarOpen;
  final VoidCallback onToggleSidebar;

  const _BookingDesktopHeader({
    required this.dateText,
    required this.isSidebarOpen,
    required this.onToggleSidebar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.withOpacity(0.1))),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onToggleSidebar,
            icon: Icon(isSidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded, color: Colors.black87),
            tooltip: "Toggle Sidebar",
          ),
          const SizedBox(width: 16),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dateText,
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
              ),
              Text(
                "Manajemen Booking",
                style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.black87),
              ),
            ],
          ),
          const Spacer(),
          IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_outlined, color: Colors.black54)),
        ],
      ),
    );
  }
}

class _SidebarContent extends StatelessWidget {
  final BookingDashboardArguments args;
  final Function(String) hasAccess;
  final VoidCallback onLogout;
  final Function(String) onNavigate;
  final Function(Widget) onNavigateWidget;
  final Function(String) onComingSoon;
  final VoidCallback onDashboardTap;
  final bool isCompact;

  const _SidebarContent({
    required this.args,
    required this.hasAccess,
    required this.onLogout,
    required this.onNavigate,
    required this.onNavigateWidget,
    required this.onComingSoon,
    required this.onDashboardTap,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEBEBEB),
      child: Column(
        children: [
          // Header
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
                    args.tenant.namaToko,
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ),
                )
              ],
            ),
          ),

          // Menu List
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  _buildMenuSection("Menu Utama", [
                    _MenuItem(icon: Icons.grid_view_rounded, label: "Dashboard", isActive: false, onTap: onDashboardTap), // Navigasi Back
                    _MenuItem(icon: Icons.point_of_sale_rounded, label: "Titik Penjualan (POS)", onTap: () => onNavigate('/pos')),
                    _MenuItem(icon: Icons.book_online_rounded, label: "Manajemen Booking", isActive: true, onTap: () {}), // Aktif
                  ]),

                  if (hasAccess('lihat-akun-kas') || hasAccess('lihat-penjualan'))
                    _buildMenuSection("Modul Keuangan", [
                      if (hasAccess('lihat-akun-kas')) _MenuItem(icon: Icons.account_balance_wallet_outlined, label: "Keuangan", onTap: () => onNavigate('/akun_kas_list')),
                      if (hasAccess('lihat-penjualan')) _MenuItem(icon: Icons.receipt_long_rounded, label: "Penjualan", onTap: () => onNavigate('/penjualan_list')),
                      if (hasAccess('lihat-pembelian')) _MenuItem(icon: Icons.money_off_rounded, label: "Pengeluaran", onTap: () => onNavigate('/pembelian_list')),
                    ]),

                  if (hasAccess('lihat-produk'))
                    _buildMenuSection("Modul Inventaris", [
                      _MenuItem(icon: Icons.inventory_2_outlined, label: "Inventaris", onTap: () => onNavigateWidget(InventoryHubScreen(tenantID: args.tenant.id ?? ''))),
                    ]),

                  if (hasAccess('kelola-staff'))
                    _buildMenuSection("Modul Staff", [
                      _MenuItem(icon: Icons.people_outline_rounded, label: "Tim & Staff", onTap: () => onNavigateWidget(PenggunaListScreen(tenantID: args.tenant.id ?? '', profile: args.profile, tenant: args.tenant))),
                    ]),

                  _buildMenuSection("Lainnya", [
                    _MenuItem(icon: Icons.person_outline, label: "Pelanggan", onTap: () => onComingSoon('Pelanggan')),
                    _MenuItem(icon: Icons.analytics_outlined, label: "Laporan", onTap: () => onComingSoon('Laporan')),
                    _MenuItem(icon: Icons.settings_outlined, label: "Pengaturan", onTap: () => onComingSoon('Pengaturan')),
                  ]),
                ],
              ),
            ),
          ),

          // Footer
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
                          Text(args.pengguna.nama, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text(args.pengguna.role, style: GoogleFonts.poppins(fontSize: 11, color: Colors.black54)),
                        ],
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: onLogout,
                  child: Row(children: [const Icon(Icons.logout_rounded, size: 20), const SizedBox(width: 8), Text("Logout", style: GoogleFonts.poppins(fontWeight: FontWeight.w600))]),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMenuSection(String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 12, bottom: 8, top: 8),
          child: Text(title.toUpperCase(), style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black45, letterSpacing: 1.0)),
        ),
        ...items,
        const SizedBox(height: 8),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;

  const _MenuItem({required this.icon, required this.label, required this.onTap, this.isActive = false});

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
          if (!isActive) onTap();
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