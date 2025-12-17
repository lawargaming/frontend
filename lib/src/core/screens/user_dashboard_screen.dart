import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// --- IMPORTS ---
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/booking_dashboard_screen.dart';
import 'package:produk_coba_coba/src/core/screens/device_history_screen.dart';
import 'package:produk_coba_coba/services/auth_service.dart';
import 'package:produk_coba_coba/src/inventori/screens/inventory_hub_screen.dart';
import 'package:produk_coba_coba/src/core/screens/pengguna_list_screen.dart';

// --- IMPORT MASTER SIDEBAR ---
import 'package:produk_coba_coba/src/shared/widgets/navigation/master_sidebar.dart';

// =============================================================================
// 1. DATA TRANSFER OBJECT & CONSTANTS
// =============================================================================

class UserDashboardArguments {
  final Akun profile;
  final Tenant tenant;
  final Pengguna pengguna;
  const UserDashboardArguments({
    required this.profile,
    required this.tenant,
    required this.pengguna,
  });
}

class DashboardConfig {
  static const double tabletBreakpoint = 800.0;
  static const double desktopBreakpoint = 1200.0;
  static const double sidebarWidth = 270.0;
  static const Duration animationDuration = Duration(milliseconds: 350);
  static const Curve animationCurve = Curves.easeInOutCubicEmphasized;
}

// =============================================================================
// 2. MAIN SCREEN (STATEFUL)
// =============================================================================

class UserDashboardScreen extends StatefulWidget {
  final UserDashboardArguments args;

  const UserDashboardScreen({super.key, required this.args});

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen> with SingleTickerProviderStateMixin {
  // UI State
  bool _isSidebarOpen = true;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // --- BUSINESS LOGIC ---

  // Helper untuk pengecekan akses di Body (Sidebar sudah punya logic sendiri)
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

  // Centralized Navigation Handler
  void _navigateTo(String routeName) {
    HapticFeedback.selectionClick();
    final isMobile = MediaQuery.of(context).size.width < DashboardConfig.tabletBreakpoint;

    if (isMobile) {
      if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
        Navigator.pop(context);
      }
    }

    // A. HANDLING DIRECT WIDGET PUSH (SPECIAL ROUTES)
    // MasterSidebar mengirim string ID, kita translate ke Widget push di sini
    if (routeName == '/inventaris_hub') {
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => InventoryHubScreen(tenantID: widget.args.tenant.id)
      ));
      return;
    }

    if (routeName == '/staff_list') {
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => PenggunaListScreen(
              tenantID: widget.args.tenant.id,
              profile: widget.args.profile,
              tenant: widget.args.tenant
          )
      ));
      return;
    }

    // B. HANDLING NAMED ROUTES WITH ARGUMENTS
    if (routeName == '/booking_list' || routeName == '/pengeluaran' || routeName == '/user_dashboard') {
      if (routeName == '/user_dashboard') {
        // Sudah di dashboard, tidak perlu navigasi (atau bisa scroll to top)
        return;
      }

      final dashboardArgs = UserDashboardArguments(
        profile: widget.args.profile,
        tenant: widget.args.tenant,
        pengguna: widget.args.pengguna,
      );

      Object? argsToSend;
      if (routeName == '/booking_list') {
        argsToSend = BookingDashboardArguments(
            profile: widget.args.profile,
            tenant: widget.args.tenant,
            pengguna: widget.args.pengguna
        );
      } else {
        argsToSend = dashboardArgs;
      }

      Navigator.of(context).pushNamed(routeName, arguments: argsToSend);
    }
    // C. GENERIC ROUTES (ID ONLY)
    else {
      Navigator.of(context).pushNamed(
        routeName,
        arguments: {'tenantID': widget.args.tenant.id, 'penggunaID': widget.args.pengguna.id},
      );
    }
  }

  void _showFeatureUnderConstruction(String featureName) {
    HapticFeedback.mediumImpact();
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

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // --- RENDER METHOD ---

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
    ));

    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth >= DashboardConfig.tabletBreakpoint;

        // INSTANCE MASTER SIDEBAR
        final sidebar = MasterSidebar(
          tenant: widget.args.tenant,
          pengguna: widget.args.pengguna,
          activeMenu: SidebarMenu.dashboard, // Enum Type Safety
          onNavigate: _navigateTo, // Menggunakan handler terpusat
          onLogout: _handleLogout,
          onComingSoon: _showFeatureUnderConstruction,
          isCompact: isLargeScreen, // Mode compact untuk desktop jika diperlukan
        );

        if (isLargeScreen) {
          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: const Color(0xFFF5F6FA),
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                Expanded(
                  child: Column(
                    children: [
                      _DesktopHeader(
                        user: widget.args.pengguna,
                        isSidebarOpen: _isSidebarOpen,
                        onToggleSidebar: () {
                          HapticFeedback.lightImpact();
                          setState(() => _isSidebarOpen = !_isSidebarOpen);
                        },
                      ),
                      Expanded(
                        child: _DashboardBody(
                          args: widget.args,
                          scrollController: _scrollController,
                          isLargeScreen: true,
                          isSidebarOpen: _isSidebarOpen,
                          hasAccess: _hasAccess,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        } else {
          // Mobile Layout
          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FD),
            extendBodyBehindAppBar: true,
            drawer: Drawer(width: constraints.maxWidth * 0.85, child: sidebar),
            body: _DashboardBody(
              args: widget.args,
              scrollController: _scrollController,
              isLargeScreen: false,
              isSidebarOpen: false,
              hasAccess: _hasAccess,
            ),
          );
        }
      },
    );
  }
}

// =============================================================================
// 3. DASHBOARD BODY (OPTIMIZED SCROLL VIEW)
// =============================================================================

class _DashboardBody extends StatelessWidget {
  final UserDashboardArguments args;
  final ScrollController scrollController;
  final bool isLargeScreen;
  final bool isSidebarOpen;
  final Function(String) hasAccess;

  const _DashboardBody({
    required this.args,
    required this.scrollController,
    required this.isLargeScreen,
    required this.isSidebarOpen,
    required this.hasAccess,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = MediaQuery.of(context).size.width;

    // --- RESPONSIVE GRID LOGIC ---
    // Calculate available width for content (subtracting sidebar if open)
    final double contentWidth = isLargeScreen
        ? (width - (isSidebarOpen ? DashboardConfig.sidebarWidth : 0))
        : width;

    // Metric Cards Logic (Force 4 cols on Desktop/Tablet, 2 on Mobile)
    final int metricCols = isLargeScreen ? 4 : 2;
    // Ratio: Higher on desktop to make cards "shorter/wider", square on mobile
    final double metricRatio = isLargeScreen ? 1.7 : 1.0;

    // Status Cards Logic
    final int statusCols = contentWidth > 900 ? 2 : 1;
    final double statusRatio = contentWidth > 900 ? 1.2 : 0.9;

    return CustomScrollView(
      controller: scrollController,
      physics: const BouncingScrollPhysics(),
      slivers: [
        // Mobile App Bar
        if (!isLargeScreen)
          SliverAppBar(
            floating: true,
            pinned: false,
            snap: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
            title: Text(
              'Dashboard',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface),
            ),
          ),

        // Welcome Section
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: _WelcomeHeader(userName: args.pengguna.nama, isLarge: isLargeScreen),
          ),
        ),

        // Metric Cards (Performance Optimized Grid)
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: metricCols,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: metricRatio,
            ),
            delegate: SliverChildListDelegate.fixed([
              const _MetricCard(title: "Omzet Hari Ini", value: "Rp 0,00", change: "+22.41%", isPositive: true),
              const _MetricCard(title: "Transaksi Hari Ini", value: "0 transaksi", change: "-22.41%", isPositive: false),
              const _MetricCard(title: "Laba Bersih (Kemarin)", value: "Rp 0,00", change: "+22.41%", isPositive: true),
              const _MetricCard(title: "HPP (Kemarin)", value: "Rp 0,00", change: "-22.41%", isPositive: false),
            ]),
          ),
        ),

        // Premium Chart Section (RepaintBoundary for Performance)
        // Wraps complex painting in RepaintBoundary so it doesn't repaint on every scroll frame
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: RepaintBoundary(child: const _PremiumRevenueChart()),
          ),
        ),

        // Status Grids
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          sliver: SliverGrid.count(
            crossAxisCount: statusCols,
            mainAxisSpacing: 20,
            crossAxisSpacing: 20,
            childAspectRatio: statusRatio,
            children: const [
              _StatusVenueCard(),
              _StatusStaffCard(),
            ],
          ),
        ),

        // Device List Section
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 30, 20, 10),
            child: _SectionHeader(
              title: "PERANGKAT AKTIF",
              // Cek akses owner/admin
              actionText: (hasAccess('lihat-riwayat-perangkat') || args.pengguna.role.toLowerCase().contains('owner')) ? "Lihat Riwayat" : null,

              // [FIX]: Gunakan args.profile.deviceHistory untuk history screen
              onAction: () {
                HapticFeedback.lightImpact();
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => DeviceHistoryScreen(history: args.profile.deviceHistory)));
              },
            ),
          ),
        ),

        // Device List Items (Ini tetap menggunakan devices karena menampilkan yang aktif di dashboard)
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
                  (context, index) => _DeviceCard(device: args.profile.devices[index]),
              childCount: args.profile.devices.length,
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }
}

// =============================================================================
// 4. COMPONENTS (WIDGETS) - OPTIMIZED & STYLED
// =============================================================================

class _DesktopHeader extends StatelessWidget {
  final Pengguna user;
  final bool isSidebarOpen;
  final VoidCallback onToggleSidebar;

  const _DesktopHeader({required this.user, required this.isSidebarOpen, required this.onToggleSidebar});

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
          Text("Dashboard", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.black87)),
          const Spacer(),
          IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_outlined, color: Colors.black54)),
          const SizedBox(width: 12),
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.grey[200],
            child: Text(user.nama.isNotEmpty ? user.nama[0] : 'U', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.black87)),
          ),
        ],
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  final String userName;
  final bool isLarge;

  const _WelcomeHeader({required this.userName, required this.isLarge});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Halo, ${userName.split(' ')[0]}! 👋',
          style: GoogleFonts.poppins(
            fontSize: isLarge ? 28 : 24,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            letterSpacing: -0.5,
          ),
        ),
        Text(
          'Kamis, 6 November 2025',
          style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600]),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String change;
  final bool isPositive;

  const _MetricCard({required this.title, required this.value, required this.change, required this.isPositive});

  @override
  Widget build(BuildContext context) {
    final color = isPositive ? const Color(0xFF00C853) : const Color(0xFFD32F2F);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04), // Soft Shadow
              blurRadius: 10,
              offset: const Offset(0, 4)
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey[600]), maxLines: 1),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF2D2D2D))),
              ),
            ),
          ),
          Row(
            children: [
              Icon(isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded, size: 16, color: color),
              const SizedBox(width: 4),
              Text(change, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
            ],
          )
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PREMIUM CHART (Dark Mode Style)
// -----------------------------------------------------------------------------
class _PremiumRevenueChart extends StatelessWidget {
  const _PremiumRevenueChart();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E), // Deep Dark Background (Sesuai Referensi)
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.bar_chart_rounded, color: Color(0xFF00E676), size: 20),
              ),
              const SizedBox(width: 12),
              Text("Pendapatan Bulan Ini", style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text("Rp 14.532.000,00", style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: -0.5)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFF00E676).withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                child: Text("+22.41%", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF00E676))),
              ),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 180,
            width: double.infinity,
            child: CustomPaint(painter: _HighFidelityChartPainter()),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: ['12', '14', '16', '18', '20', '22', '24'].map((e) =>
                Text(e, style: GoogleFonts.poppins(color: Colors.white30, fontSize: 11))
            ).toList(),
          ),
        ],
      ),
    );
  }
}

class _StatusVenueCard extends StatelessWidget {
  const _StatusVenueCard();
  @override
  Widget build(BuildContext context) {
    return _BaseStatusCard(
      title: "Status Venue",
      children: [
        _ListItem(leadingText: "A1", title: "Julius Ahmad", subtitle: "Sisa 43 menit", tag: "umum"),
        _ListItem(leadingText: "A5", title: "Rina Wati", subtitle: "Sisa 12 menit", tag: "umum"),
        _ListItem(leadingText: "B1", title: "Kosong", subtitle: "-", tag: "member", isEmpty: true),
      ],
    );
  }
}

class _StatusStaffCard extends StatelessWidget {
  const _StatusStaffCard();
  @override
  Widget build(BuildContext context) {
    return _BaseStatusCard(
      title: "Status Staff",
      children: [
        _ListItem(leadingText: "JA", title: "Julius Ahmad", subtitle: "Koki", tag: "masuk", tagColor: Colors.green),
        _ListItem(leadingText: "BD", title: "Budi Santoso", subtitle: "Kasir", tag: "sakit", tagColor: Colors.orange),
        _ListItem(leadingText: "SN", title: "Sinta Nur", subtitle: "Waitress", tag: "cuti", tagColor: Colors.blue),
      ],
    );
  }
}

class _BaseStatusCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _BaseStatusCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          Container(
            height: 40,
            decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(10)),
            child: const TextField(
              decoration: InputDecoration(
                hintText: "Cari...", border: InputBorder.none,
                prefixIcon: Icon(Icons.search, size: 20, color: Colors.grey),
                contentPadding: EdgeInsets.only(bottom: 10),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(child: ListView(physics: const BouncingScrollPhysics(), children: children)),
        ],
      ),
    );
  }
}

class _ListItem extends StatelessWidget {
  final String leadingText;
  final String title;
  final String subtitle;
  final String tag;
  final Color tagColor;
  final bool isEmpty;

  const _ListItem({
    required this.leadingText,
    required this.title,
    required this.subtitle,
    required this.tag,
    this.tagColor = Colors.grey,
    this.isEmpty = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 42, height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isEmpty ? Colors.grey[100] : Colors.white,
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(10), // Rounded Square look
            ),
            child: Text(leadingText, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                Text(subtitle, style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: tagColor == Colors.grey ? Colors.grey[200] : tagColor, borderRadius: BorderRadius.circular(6)),
            child: Text(tag.toUpperCase(), style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold, color: tagColor == Colors.grey ? Colors.grey[700] : Colors.white)),
          )
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onAction;

  const _SectionHeader({required this.title, this.actionText, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.black54)),
        if (actionText != null)
          InkWell(
            onTap: onAction,
            child: Text(actionText!, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: Theme.of(context).primaryColor)),
          ),
      ],
    );
  }
}

class _DeviceCard extends StatelessWidget {
  final dynamic device;
  const _DeviceCard({required this.device});

  @override
  Widget build(BuildContext context) {
    final isPrimary = device.type == 'primary';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isPrimary ? Colors.amber.withOpacity(0.1) : Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(isPrimary ? Icons.star_rounded : Icons.smartphone_rounded, color: isPrimary ? Colors.amber[800] : Colors.grey[700]),
        ),
        title: Text(device.deviceId, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
        subtitle: Text(device.type.toUpperCase(), style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey)),
        trailing: isPrimary
            ? Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: Colors.amber[50], borderRadius: BorderRadius.circular(4)), child: Text('UTAMA', style: GoogleFonts.poppins(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.amber[900])))
            : const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
      ),
    );
  }
}

// =============================================================================
// 5. HIGH-PERFORMANCE PAINTERS & SIDEBAR
// =============================================================================

class _HighFidelityChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF00E676)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final path = Path();
    // Simulate real data points with Cubic Bezier for smooth curves
    path.moveTo(0, size.height * 0.7);

    // Control points for organic look
    path.cubicTo(
        size.width * 0.1, size.height * 0.6,
        size.width * 0.15, size.height * 0.8,
        size.width * 0.25, size.height * 0.65
    );
    path.cubicTo(
        size.width * 0.35, size.height * 0.5,
        size.width * 0.45, size.height * 0.2, // Peak
        size.width * 0.6, size.height * 0.4
    );
    path.cubicTo(
        size.width * 0.75, size.height * 0.6,
        size.width * 0.85, size.height * 0.3,
        size.width, size.height * 0.5
    );

    // Draw Shadow/Glow
    final shadowPaint = Paint()
      ..color = const Color(0xFF00E676).withOpacity(0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    canvas.drawPath(path, shadowPaint);
    canvas.drawPath(path, paint);

    // Gradient Fill
    final fillPath = Path.from(path);
    fillPath.lineTo(size.width, size.height);
    fillPath.lineTo(0, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        colors: [const Color(0xFF00E676).withOpacity(0.2), Colors.transparent],
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SidebarContent extends StatelessWidget {
  final UserDashboardArguments args;
  final Function(String) hasAccess;
  final VoidCallback onLogout;
  final Function(String) onNavigate;
  final Function(Widget) onNavigateWidget;
  final Function(String) onComingSoon;
  final bool isCompact;

  const _SidebarContent({
    required this.args,
    required this.hasAccess,
    required this.onLogout,
    required this.onNavigate,
    required this.onNavigateWidget,
    required this.onComingSoon,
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
                    _MenuItem(icon: Icons.grid_view_rounded, label: "Dashboard", isActive: true, onTap: () {}),
                    _MenuItem(icon: Icons.point_of_sale_rounded, label: "Titik Penjualan (POS)", onTap: () => onNavigate('/pos')),
                    _MenuItem(icon: Icons.book_online_rounded, label: "Manajemen Booking", onTap: () => onNavigate('/booking_list')),
                  ]),

                  if (hasAccess('lihat-akun-kas') || hasAccess('lihat-penjualan'))
                    _buildMenuSection("Modul Keuangan", [
                      if (hasAccess('lihat-akun-kas')) _MenuItem(icon: Icons.account_balance_wallet_outlined, label: "Keuangan", onTap: () => onNavigate('/akun_kas_list')),
                      if (hasAccess('lihat-penjualan')) _MenuItem(icon: Icons.receipt_long_rounded, label: "Penjualan", onTap: () => onNavigate('/penjualan_list')),
                      if (hasAccess('lihat-pembelian')) _MenuItem(icon: Icons.money_off_rounded, label: "Pengeluaran", onTap: () => onNavigate('/pengeluaran')),
                    ]),

                  if (hasAccess('lihat-produk'))
                    _buildMenuSection("Modul Inventaris", [
                      _MenuItem(icon: Icons.inventory_2_outlined, label: "Inventaris", onTap: () => onNavigateWidget(InventoryHubScreen(tenantID: args.tenant.id))),
                    ]),

                  if (hasAccess('kelola-staff'))
                    _buildMenuSection("Modul Staff", [
                      _MenuItem(icon: Icons.people_outline_rounded, label: "Tim & Staff", onTap: () => onNavigateWidget(PenggunaListScreen(tenantID: args.tenant.id, profile: args.profile, tenant: args.tenant))),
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
          HapticFeedback.lightImpact(); // Haptic feedback on menu click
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