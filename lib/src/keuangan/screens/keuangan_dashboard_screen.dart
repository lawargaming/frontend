import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:gap/gap.dart';

// --- CORE IMPORTS ---
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/services/auth_service.dart';

// --- ARCHITECTURE IMPORT ---
import 'package:produk_coba_coba/src/shared/widgets/navigation/master_sidebar.dart';

// --- TAB WIDGET IMPORTS ---
import 'package:produk_coba_coba/src/keuangan/widgets/ringkasan_laba_rugi_widget.dart';
import 'package:produk_coba_coba/src/keuangan/widgets/mutasi_arus_kas_widget.dart';
import 'package:produk_coba_coba/src/keuangan/widgets/akun_kas_bank_widget.dart';
import 'package:shimmer/shimmer.dart';

// =============================================================================
// CONSTANTS & COLOR PALETTE (Public — dipakai oleh widget tab files)
// =============================================================================
class KeuanganColors {
  static const Color bgScaffold   = Color(0xFFF4F7FE);
  static const Color primaryBlack = Color(0xFF1B254B);
  static const Color accentGreen  = Color(0xFF05CD99);
  static const Color accentRed    = Color(0xFFEE5D50);
  static const Color textGrey     = Color(0xFFA3AED0);
  static const Color cardDark     = Color(0xFF1B2559);
  static const Color cardDarker   = Color(0xFF111C44);
}

class _KeuanganConfig {
  static const double tabletBreakpoint = 800.0;
  static const double sidebarWidth     = 270.0;
  static const Duration animDuration   = Duration(milliseconds: 300);
  static const Curve animCurve         = Curves.easeOutQuad;
}

// =============================================================================
// MAIN SCREEN
// =============================================================================
class KeuanganDashboardScreen extends StatefulWidget {
  final KeuanganDashboardArguments args;

  const KeuanganDashboardScreen({super.key, required this.args});

  @override
  State<KeuanganDashboardScreen> createState() => _KeuanganDashboardScreenState();
}

class _KeuanganDashboardScreenState extends State<KeuanganDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isSidebarOpen = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('id_ID', null);
    _tabController = TabController(length: 3, vsync: this);
    Log.i('KeuanganDashboard', 'Loaded for Tenant: ${widget.args.tenant.id}');
    
    // Enterprise Pattern: Pindahkan render berat ke frame berikutnya
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- CENTRALIZED NAVIGATION ---
  void _navigateTo(String routeName) {
    SidebarNavigationHelper.navigateTo(
      context: context,
      routeName: routeName,
      currentRoute: '/keuangan_dashboard',
      profile: widget.args.profile,
      tenant: widget.args.tenant,
      pengguna: widget.args.pengguna,
      scaffoldKey: _scaffoldKey,
    );
  }

  Future<void> _handleLogout() async {
    HapticFeedback.mediumImpact();
    await AuthService().logout();
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
    }
  }

  // --- BUILD ---
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth >= _KeuanganConfig.tabletBreakpoint;

        final sidebar = MasterSidebar(
          tenant: widget.args.tenant,
          pengguna: widget.args.pengguna,
          activeMenu: SidebarMenu.keuangan,
          onNavigate: _navigateTo,
          onLogout: _handleLogout,
          isCompact: isLargeScreen && !_isSidebarOpen,
        );

        final bodyContent = _KeuanganBody(
          tabController: _tabController,
          isLargeScreen: isLargeScreen,
          tenantID: widget.args.tenant.id,
        );

        // --- DESKTOP ---
        if (isLargeScreen) {
          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: KeuanganColors.bgScaffold,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RepaintBoundary(
                  child: AnimatedContainer(
                    duration: _KeuanganConfig.animDuration,
                    curve: _KeuanganConfig.animCurve,
                    width: _isSidebarOpen ? _KeuanganConfig.sidebarWidth : 0,
                    child: ClipRect(
                      child: OverflowBox(
                        maxWidth: _KeuanganConfig.sidebarWidth,
                        alignment: Alignment.topLeft,
                        child: sidebar,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _KeuanganDesktopHeader(
                        dateText: DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
                        isSidebarOpen: _isSidebarOpen,
                        onToggleSidebar: () => setState(() => _isSidebarOpen = !_isSidebarOpen),
                      ),
                      Expanded(
                        child: _isLoading ? const _KeuanganSkeleton() : bodyContent,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // --- MOBILE ---
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: KeuanganColors.bgScaffold,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: KeuanganColors.primaryBlack),
            title: Text(
              DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
              style: AppTextStyles.dmSans14w500.copyWith(color: KeuanganColors.primaryBlack, fontWeight: FontWeight.bold),
            ),
            centerTitle: false,
            actions: [
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.notifications_none_rounded, color: KeuanganColors.textGrey),
              ),
              const Gap(8),
            ],
          ),
          drawer: Drawer(width: constraints.maxWidth * 0.85, child: sidebar),
          body: _isLoading ? const _KeuanganSkeleton() : bodyContent,
        );
      },
    );
  }
}

// =============================================================================
// SKELETON LOADING
// =============================================================================
class _KeuanganSkeleton extends StatelessWidget {
  const _KeuanganSkeleton();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isLargeScreen = width >= _KeuanganConfig.tabletBreakpoint;
    final margin = isLargeScreen ? 24.0 : 16.0;

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Skeleton
            Container(
              margin: EdgeInsets.fromLTRB(margin, isLargeScreen ? margin : 12, margin, 0),
              height: isLargeScreen ? 86 : 95,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            ),
            Gap(isLargeScreen ? 16 : 10),

            // Metrics Skeleton
            Padding(
              padding: EdgeInsets.symmetric(horizontal: margin),
              child: isLargeScreen
                  ? Row(
                      children: List.generate(4, (index) => Expanded(
                        child: Container(
                          margin: EdgeInsets.only(right: index < 3 ? 12 : 0),
                          height: 110,
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        ),
                      )),
                    )
                  : Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: Container(height: 95, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)))),
                            const Gap(8),
                            Expanded(child: Container(height: 95, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)))),
                          ],
                        ),
                        const Gap(8),
                        Row(
                          children: [
                            Expanded(child: Container(height: 95, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)))),
                            const Gap(8),
                            Expanded(child: Container(height: 95, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)))),
                          ],
                        ),
                      ],
                    ),
            ),
            Gap(isLargeScreen ? 16 : 10),

            // TabBar Skeleton
            Container(
              margin: EdgeInsets.symmetric(horizontal: margin),
              height: 48,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            ),
            Gap(isLargeScreen ? 20 : 8),

            // Tab Content Skeleton
            Container(
              margin: EdgeInsets.symmetric(horizontal: margin),
              height: 400,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// DESKTOP HEADER
// =============================================================================
class _KeuanganDesktopHeader extends StatelessWidget {
  final String dateText;
  final bool isSidebarOpen;
  final VoidCallback onToggleSidebar;

  const _KeuanganDesktopHeader({
    required this.dateText,
    required this.isSidebarOpen,
    required this.onToggleSidebar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: BoxDecoration(
        color: Colors.white,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onToggleSidebar,
            icon: Icon(
              isSidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded,
              color: KeuanganColors.primaryBlack,
            ),
            tooltip: "Toggle Sidebar",
          ),
          const Gap(24),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Hari Ini", style: AppTextStyles.dmSans12w600.copyWith(color: KeuanganColors.textGrey)),
              Text(dateText, style: AppTextStyles.dmSans16w600.copyWith(color: KeuanganColors.primaryBlack, fontWeight: FontWeight.bold)),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: KeuanganColors.bgScaffold, shape: BoxShape.circle),
            child: const Icon(Icons.search_rounded, size: 20, color: KeuanganColors.textGrey),
          ),
          const Gap(12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: KeuanganColors.bgScaffold, shape: BoxShape.circle),
            child: const Icon(Icons.notifications_none_rounded, size: 20, color: KeuanganColors.textGrey),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// BODY CONTENT (Toolbar + Stats + Tabs)
// =============================================================================
class _KeuanganBody extends StatelessWidget {
  final TabController tabController;
  final bool isLargeScreen;
  final String tenantID;

  const _KeuanganBody({
    required this.tabController,
    required this.isLargeScreen,
    required this.tenantID,
  });

  @override
  Widget build(BuildContext context) {
    final margin = isLargeScreen ? 24.0 : 16.0;

    return Column(
      children: [
        // ─────────────────────────────────────────────
        // 1. TITLE + EXPORT BUTTON
        // ─────────────────────────────────────────────
        Container(
          margin: EdgeInsets.fromLTRB(margin, isLargeScreen ? margin : 12, margin, 0),
          padding: EdgeInsets.symmetric(horizontal: isLargeScreen ? 24 : 16, vertical: isLargeScreen ? 20 : 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: isLargeScreen
              // --- DESKTOP: Title kiri, Button kanan (sejajar) ---
              ? Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Manajemen Keuangan",
                          style: AppTextStyles.dmSans24Bold.copyWith(color: KeuanganColors.primaryBlack, letterSpacing: -0.5),
                        ),
                        Text(
                          "Pantau arus kas, laba rugi, dan saldo Anda",
                          style: AppTextStyles.dmSans14w500.copyWith(color: KeuanganColors.textGrey),
                        ),
                      ],
                    ),
                    const Spacer(),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.download_rounded, size: 18, color: Colors.white),
                        label: const Text("Export Laporan"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: KeuanganColors.primaryBlack,
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: KeuanganColors.primaryBlack.withOpacity(0.3),
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          textStyle: AppTextStyles.dmSansBold,
                        ),
                      ),
                    ),
                  ],
                )
              // --- MOBILE: Title atas, Button bawah ---
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Manajemen Keuangan",
                      style: AppTextStyles.dmSans18Bold.copyWith(color: KeuanganColors.primaryBlack, letterSpacing: -0.5),
                    ),
                    Text(
                      "Pantau arus kas, laba rugi, dan saldo Anda",
                      style: AppTextStyles.dmSans12w600.copyWith(color: KeuanganColors.textGrey, fontWeight: FontWeight.w500),
                    ),
                    const Gap(10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.download_rounded, size: 16, color: Colors.white),
                        label: Text("Export Laporan", style: AppTextStyles.dmSans13.copyWith(color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: KeuanganColors.primaryBlack,
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: KeuanganColors.primaryBlack.withOpacity(0.3),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          textStyle: AppTextStyles.dmSansBold,
                        ),
                      ),
                    ),
                  ],
                ),
        ),

        Gap(isLargeScreen ? 16 : 10),

        // ─────────────────────────────────────────────
        // 2. FOUR STAT CARDS (2x2 Grid)
        // ─────────────────────────────────────────────
        Padding(
          padding: EdgeInsets.symmetric(horizontal: margin),
          child: isLargeScreen
              ? Row(
                  children: [
                    Expanded(child: _StatCard(title: "Total Omzet Bulan Ini", value: "Rp.14.450.340,00", percentage: "+22.41%", isPositive: true)),
                    const Gap(12),
                    Expanded(child: _StatCard(title: "Total Pengeluaran", value: "Rp.14.450.340,00", percentage: "+22.41%", isPositive: true)),
                    const Gap(12),
                    Expanded(child: _StatCard(title: "Laba Bersih", value: "Rp.14.450.340,00", percentage: "+22.41%", isPositive: true)),
                    const Gap(12),
                    Expanded(child: _StatCard(title: "Saldo Kas Total", value: "Rp.14.450.340,00", percentage: "-22.41%", isPositive: false)),
                  ],
                )
              : Column(
                  children: [
                    Row(
                      children: [
                        const Expanded(child: _StatCard(title: "Total Omzet Bulan Ini", value: "Rp.14.450.340,00", percentage: "+22.41%", isPositive: true, compact: true)),
                        const Gap(8),
                        const Expanded(child: _StatCard(title: "Total Pengeluaran", value: "Rp.14.450.340,00", percentage: "+22.41%", isPositive: true, compact: true)),
                      ],
                    ),
                    const Gap(8),
                    Row(
                      children: [
                        const Expanded(child: _StatCard(title: "Laba Bersih", value: "Rp.14.450.340,00", percentage: "+22.41%", isPositive: true, compact: true)),
                        const Gap(8),
                        const Expanded(child: _StatCard(title: "Saldo Kas Total", value: "Rp.14.450.340,00", percentage: "-22.41%", isPositive: false, compact: true)),
                      ],
                    ),
                  ],
                ),
        ),

        Gap(isLargeScreen ? 16 : 10),

        // ─────────────────────────────────────────────
        // 3. TAB BAR (3 tabs like booking)
        // ─────────────────────────────────────────────
        Container(
          margin: EdgeInsets.symmetric(horizontal: margin),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: TabBar(
            controller: tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: KeuanganColors.primaryBlack,
            unselectedLabelColor: KeuanganColors.textGrey,
            indicatorColor: KeuanganColors.accentGreen,
            indicatorSize: TabBarIndicatorSize.label,
            indicatorWeight: 3,
            dividerColor: Colors.transparent,
            labelStyle: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.bold),
            unselectedLabelStyle: AppTextStyles.dmSans14w500,
            tabs: const [
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.show_chart_rounded, size: 16),
                    Gap(6),
                    Text("Ringkasan Laba/Rugi"),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.swap_vert_rounded, size: 16),
                    Gap(6),
                    Text("Mutasi Arus Kas"),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.account_balance_outlined, size: 16),
                    Gap(6),
                    Text("Akun Kas & Bank"),
                  ],
                ),
              ),
            ],
          ),
        ),

        Gap(isLargeScreen ? 20 : 8),

        // ─────────────────────────────────────────────
        // 4. TAB CONTENT
        // ─────────────────────────────────────────────
        Expanded(
          child: RepaintBoundary(
            child: TabBarView(
              controller: tabController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                RingkasanLabaRugiTab(tenantID: tenantID),
                MutasiArusKasTab(tenantID: tenantID),
                AkunKasBankTab(tenantID: tenantID),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// STAT CARD (One of the 4 summary cards — dark style)
// =============================================================================
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String percentage;
  final bool isPositive;
  final bool compact;

  const _StatCard({
    required this.title,
    required this.value,
    required this.percentage,
    required this.isPositive,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [KeuanganColors.cardDark, KeuanganColors.cardDarker],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Title + Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.dmSans13w600Grey.copyWith(fontSize: compact ? 11 : 13, color: Colors.white70, fontWeight: FontWeight.w500),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isPositive
                      ? KeuanganColors.accentGreen.withOpacity(0.15)
                      : KeuanganColors.accentRed.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                      size: 12,
                      color: isPositive ? KeuanganColors.accentGreen : KeuanganColors.accentRed,
                    ),
                    const Gap(2),
                    Text(
                      percentage,
                      style: AppTextStyles.dmSans11w600Grey.copyWith(color: isPositive ? KeuanganColors.accentGreen : KeuanganColors.accentRed, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),

          Gap(compact ? 8 : 16),

          // Value
          Text(
            value,
            style: AppTextStyles.dmSans18Bold.copyWith(fontSize: compact ? 16 : 20, color: Colors.white, letterSpacing: -0.5),
          ),
        ],
      ),
    );
  }
}