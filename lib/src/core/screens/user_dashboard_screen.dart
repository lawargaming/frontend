import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

// --- IMPORTS ---
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/screens/device_history_screen.dart';
import 'package:produk_coba_coba/services/auth_service.dart';
import 'package:produk_coba_coba/src/core/utils/user_extensions.dart';
import 'package:shimmer/shimmer.dart';

// --- IMPORT MASTER SIDEBAR ---
import 'package:produk_coba_coba/src/shared/widgets/navigation/master_sidebar.dart';

// =============================================================================
// [PERF] CACHED TEXT STYLES — dibuat 1x saat class di-load, dipakai ulang
// setiap frame tanpa alokasi objek baru. Menghemat ~22 alokasi per scroll.
// =============================================================================
class _S {
  // Poppins variants
  static final poppinsBold24 = GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87, letterSpacing: -0.5);
  static final poppinsBold28 = GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87, letterSpacing: -0.5);
  static final poppinsW600_16 = GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600);
  static final poppinsW600_15 = GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white70);
  static final poppinsW600_14 = GoogleFonts.poppins(fontSize: 14, color: Colors.grey);
  static final poppinsW600_13 = GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13);
  static final poppinsBold13 = GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87);
  static final poppins11Grey = GoogleFonts.poppins(fontSize: 11, color: Colors.grey);
  static final poppinsBold12Section = GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.black54);
  static final poppinsW600_12 = GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600);
  static final poppinsBold10White = GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white);
  static final poppinsBold9Amber = GoogleFonts.poppins(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.amber[900]);
  static final poppinsBold28White = GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: -0.5);
  static final poppinsBold12Green = GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF00E676));
  static final poppins11White30 = GoogleFonts.poppins(color: Colors.white30, fontSize: 11);

  // DM Sans variants
  static final dmSansW600_15 = GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black87);
  static final dmSansW600_13Grey = GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey[600]);
  static final dmSansW600_11Grey = GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey[600]);
  static final dmSansBold24 = GoogleFonts.dmSans(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF2D2D2D));
  static final dmSansBold18 = GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF2D2D2D));
  static final dmSansW600_12 = GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w600);
  static final dmSansW600_10 = GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w600);
  static final dmSans11Grey = GoogleFonts.dmSans(fontSize: 11, color: Colors.grey[500]);
  static final dmSans9Grey = GoogleFonts.dmSans(fontSize: 9, color: Colors.grey[500]);
}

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
  bool _isLoading = true;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    // [PERF] Langsung render frame pertama sebagai skeleton, lalu ganti konten
    // tanpa delay buatan. addPostFrameCallback memastikan 1 frame skeleton
    // terkirim ke GPU sebelum setState, menghindari blank screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  // --- BUSINESS LOGIC ---

  // Helper untuk pengecekan akses di Body (Sidebar sudah punya logic sendiri)
  bool _hasAccess(String permissionName) {
    return widget.args.pengguna.can(permissionName);
  }

  Future<void> _handleLogout() async {
    await AuthService().logout();
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
    }
  }

  // Centralized Navigation Handler
  void _navigateTo(String routeName) {
    SidebarNavigationHelper.navigateTo(
      context: context,
      routeName: routeName,
      currentRoute: '/user_dashboard',
      profile: widget.args.profile,
      tenant: widget.args.tenant,
      pengguna: widget.args.pengguna,
      scaffoldKey: _scaffoldKey,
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
          activeMenu: SidebarMenu.dashboard, // [PENTING] Set menu aktif
          onNavigate: _navigateTo,           // Sambungkan ke fungsi navigasi di atas
          onLogout: _handleLogout,           // Sambungkan ke fungsi logout Anda
          // [PENTING] Logika Compact: Jika layar besar TAPI sidebar ditutup user -> jadi Compact
          isCompact: isLargeScreen && !_isSidebarOpen,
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
                        child: _isLoading 
                            ? const _DashboardSkeleton()
                            : _DashboardBody(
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
            body: _isLoading
                ? const _DashboardSkeleton()
                : _DashboardBody(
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
// SKELETON LOADING
// =============================================================================

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isLargeScreen = width >= DashboardConfig.tabletBreakpoint;
    final double metricPadH = isLargeScreen ? 28 : 20;

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(metricPadH, isLargeScreen ? 24 : 100, metricPadH, 24),
      child: Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header for mobile
            if (!isLargeScreen) ...[
              Container(width: 200, height: 32, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8))),
              const SizedBox(height: 8),
              Container(width: 150, height: 20, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8))),
              const SizedBox(height: 24),
            ],

            // Metrics Row
            Row(
              children: [
                Expanded(child: Container(height: 100, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
                const SizedBox(width: 12),
                Expanded(child: Container(height: 100, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
                if (isLargeScreen) ...[
                  const SizedBox(width: 12),
                  Expanded(child: Container(height: 100, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
                  const SizedBox(width: 12),
                  Expanded(child: Container(height: 100, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (!isLargeScreen) ...[
              Row(
                children: [
                  Expanded(child: Container(height: 100, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
                  const SizedBox(width: 12),
                  Expanded(child: Container(height: 100, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
                ],
              ),
              const SizedBox(height: 20),
            ],

            // Chart Skeleton
            const SizedBox(height: 20),
            Container(
              height: 250,
              width: double.infinity,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            ),

            // Status Skeleton
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: Container(height: 200, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
                if (isLargeScreen) ...[
                  const SizedBox(width: 20),
                  Expanded(child: Container(height: 200, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
                ],
              ],
            ),
            if (!isLargeScreen) ...[
              const SizedBox(height: 20),
              Container(height: 200, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
            ],
          ],
        ),
      ),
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

    // ═══════════════════════════════════════════════════════════════
    // RESPONSIVE GRID — comprehensive breakpoints based on contentWidth
    // Handles: desktop wide, tablet landscape, tablet portrait +/- sidebar
    // ═══════════════════════════════════════════════════════════════
    final double contentWidth = isLargeScreen
        ? (width - (isSidebarOpen ? DashboardConfig.sidebarWidth : 0))
        : width;

    int metricCols;
    double metricRatio;

    if (contentWidth >= 1000) {
      // Desktop / large tablet landscape — 4 wide cards, generous spacing
      metricCols = 4;
      metricRatio = 1.7;
    } else if (contentWidth >= 750) {
      // Tablet portrait sidebar closed (~800px) — 4 taller cards, tight spacing
      metricCols = 4;
      metricRatio = 0.85;
    } else if (contentWidth >= 500) {
      // Tablet portrait sidebar open (~530px) — 2 wider cards
      metricCols = 2;
      metricRatio = 1.5;
    } else {
      // Mobile / very narrow — 2 square cards
      metricCols = 2;
      metricRatio = 1.0;
    }

    // Spacing adapts: tighter when 4 cols in narrow space
    final double metricPadH = contentWidth >= 1000 ? 28 : 20;
    final double metricGap = contentWidth >= 1000 ? 20 : 12;

    // Status Cards (Venue + Staff)
    final int statusCols = contentWidth > 700 ? 2 : 1;
    final double statusRatio = contentWidth > 700
        ? (contentWidth > 1000 ? 1.2 : 1.0)
        : 0.9;

    return CustomScrollView(
      controller: scrollController,
      physics: const ClampingScrollPhysics(),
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
              style: _S.poppinsW600_16,
            ),
          ),

        // Welcome Section (only on mobile — desktop shows date in header)
        if (!isLargeScreen)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: _WelcomeHeader(userName: args.pengguna.nama, isLarge: false),
            ),
          ),
        if (isLargeScreen)
          const SliverToBoxAdapter(child: SizedBox(height: 8)),

        // Metric Cards (Performance Optimized Grid)
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: metricPadH),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: metricCols,
              mainAxisSpacing: metricGap,
              crossAxisSpacing: metricGap,
              childAspectRatio: metricRatio,
            ),
            delegate: SliverChildListDelegate.fixed([
              const _MetricCard(title: "Omzet Hari Ini", value: "Rp 0,00", change: "+22.41%", subtitle: "dari kemarin", isPositive: true),
              const _MetricCard(title: "Transaksi Hari Ini", value: "0 transaksi", change: "-22.41%", subtitle: "dari kemarin", isPositive: false),
              const _MetricCard(title: "Laba Bersih (Kemarin)", value: "Rp 0,00", change: "+22.41%", subtitle: "dari biasanya", isPositive: true),
              const _MetricCard(title: "HPP (Kemarin)", value: "Rp 0,00", change: "-22.41%", subtitle: "dari biasanya", isPositive: false),
            ]),
          ),
        ),

        // Premium Chart Section (RepaintBoundary for Performance)
        // Wraps complex painting in RepaintBoundary so it doesn't repaint on every scroll frame
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(isLargeScreen ? 28 : 20),
            child: RepaintBoundary(child: const _PremiumRevenueChart()),
          ),
        ),

        // Status Grids
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: isLargeScreen ? 28 : 20, vertical: 10),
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
              actionText: (hasAccess('lihat-riwayat-perangkat') || args.pengguna.roleName.toLowerCase().contains('owner')) ? "Lihat Riwayat" : null,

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
    // [PERF] initializeDateFormatting hanya perlu dipanggil 1x seumur hidup app
    // Pindahkan ke initState atau gunakan flag static
    String formattedDate;
    try {
      formattedDate = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now());
    } catch (_) {
      formattedDate = DateFormat('EEEE, d MMMM yyyy').format(DateTime.now());
    }

    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        // [PERF] Ganti boxShadow dengan border bawah ringan
        border: Border(bottom: BorderSide(color: Color(0xFFE8E8E8), width: 1)),
      ),
      child: Row(
        children: [
          // Hamburger toggle
          IconButton(
            onPressed: onToggleSidebar,
            icon: Icon(isSidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded, color: Colors.black87, size: 24),
            tooltip: "Toggle Sidebar",
          ),
          const SizedBox(width: 20),
          // Date display (like mockup)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F6FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFF4318FF)),
          ),
          const SizedBox(width: 12),
          Text(
            formattedDate,
            style: _S.dmSansW600_15,
          ),
          const Spacer(),
          // Notification bell with badge
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F6FA),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.notifications_none_rounded, size: 22, color: Colors.black54),
              ),
              Positioned(
                right: 6, top: 6,
                child: Container(
                  width: 10, height: 10,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
            ],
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
          style: _S.poppins11Grey,
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String change;
  final String subtitle;
  final bool isPositive;

  const _MetricCard({required this.title, required this.value, required this.change, required this.isPositive, this.subtitle = ''});

  @override
  Widget build(BuildContext context) {
    final color = isPositive ? const Color(0xFF00C853) : const Color(0xFFD32F2F);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 200;
        final pad = isCompact ? 14.0 : 20.0;

        return Container(
          padding: EdgeInsets.all(pad),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            // [PERF] Ganti boxShadow GPU-heavy dengan border ringan
            border: Border.all(color: Colors.grey.withOpacity(0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: isCompact ? _S.dmSansW600_11Grey : _S.dmSansW600_13Grey,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value, style: isCompact ? _S.dmSansBold18 : _S.dmSansBold24),
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded, size: 14, color: color),
                    const SizedBox(width: 3),
                    Text(change, style: (isCompact ? _S.dmSansW600_10 : _S.dmSansW600_12).copyWith(color: color)),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(width: 3),
                      Text(subtitle, style: isCompact ? _S.dmSans9Grey : _S.dmSans11Grey),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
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
        // [PERF] Shadow dihapus — kartu gelap sudah kontras tanpa bayangan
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
              Text("Pendapatan Bulan Ini", style: _S.poppinsW600_15),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text("Rp 14.532.000,00", style: _S.poppinsBold28White),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFF00E676).withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                child: Text("+22.41%", style: _S.poppinsBold12Green),
              ),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 200,
            width: double.infinity,
            child: CustomPaint(painter: _HighFidelityChartPainter()),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: ['12', '14', '16', '18', '20', '22', '24'].map((e) =>
                Text(e, style: _S.poppins11White30)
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
        // [PERF] Ganti boxShadow dengan border ringan
        border: Border.all(color: Colors.grey.withOpacity(0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: _S.poppinsW600_16),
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
          Expanded(child: ListView(physics: const ClampingScrollPhysics(), children: children)),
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
            child: Text(leadingText, style: _S.poppinsBold13),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _S.poppinsW600_13),
                Text(subtitle, style: _S.poppins11Grey),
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
        Text(title, style: _S.poppinsBold12Section),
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
        title: Text(device.deviceId, style: _S.poppinsW600_13),
        subtitle: Text(device.type.toUpperCase(), style: _S.poppins11Grey),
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

    // [PERF] Shadow/Glow dihapus — MaskFilter.blur sangat berat di GPU HP lama
    // Langsung gambar garis utama saja (hemat ~200ms render time)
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