import 'dart:developer' as developer;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// --- IMPORTS MODEL (Sesuaikan dengan project Anda) ---
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';

// --- IMPORTS SCREEN & ARGS ---
import 'package:produk_coba_coba/src/core/screens/user_dashboard_screen.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/booking_dashboard_screen.dart';
import 'package:produk_coba_coba/src/inventori/screens/inventory_hub_screen.dart';
import 'package:produk_coba_coba/src/core/screens/pengguna_list_screen.dart';
import 'package:produk_coba_coba/services/auth_service.dart';

// --- IMPORT MASTER SIDEBAR ---
import 'package:produk_coba_coba/src/shared/widgets/navigation/master_sidebar.dart';

// =============================================================================
// 1. UTILS & THEME CONSTANTS
// =============================================================================

class AppColors {
  static const Color primaryGreen = Color(0xFF4CAF50);
  static const Color darkCard = Color(0xFF1E1E1E);
  static const Color darkBackground = Color(0xFF121212);
  static const Color pageBackground = Color(0xFFF5F6FA);
  static const Color textPrimary = Color(0xFF2D3436);
}

class DashboardConfig {
  static const double tabletBreakpoint = 1100.0;
  static const double sidebarWidth = 270.0;
  static const Duration animationDuration = Duration(milliseconds: 350);
  static const Curve animationCurve = Curves.easeInOutCubicEmphasized;
}

// =============================================================================
// 2. MAIN SCREEN
// =============================================================================

class ExpenseManagementScreen extends StatefulWidget {
  final Tenant tenant;
  final Pengguna pengguna;
  final Akun profile;

  const ExpenseManagementScreen({
    super.key,
    required this.tenant,
    required this.pengguna,
    required this.profile,
  });

  @override
  State<ExpenseManagementScreen> createState() => _ExpenseManagementScreenState();
}

class _ExpenseManagementScreenState extends State<ExpenseManagementScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _scrollController = ScrollController();
  bool _isSidebarOpen = true;

  @override
  void initState() {
    super.initState();
    developer.log('🚀 [INIT] ExpenseManagementScreen initialized', name: 'ExpenseScreen');
  }

  // --- BUSINESS LOGIC ---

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

  // --- NAVIGATION HANDLER ---
  void _navigateTo(String routeName) {
    developer.log('🚀 [NAV] Navigate to $routeName', name: 'ExpenseScreen');
    HapticFeedback.selectionClick();

    if (MediaQuery.of(context).size.width < DashboardConfig.tabletBreakpoint &&
        (_scaffoldKey.currentState?.isDrawerOpen ?? false)) {
      Navigator.pop(context);
    }

    if (routeName == '/pengeluaran') return;

    if (routeName == '/inventaris_hub') {
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => InventoryHubScreen(tenantID: widget.tenant.id)
      ));
      return;
    }

    if (routeName == '/staff_list') {
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => PenggunaListScreen(
              tenantID: widget.tenant.id,
              profile: widget.profile,
              tenant: widget.tenant
          )
      ));
      return;
    }

    if (routeName == '/user_dashboard') {
      Navigator.of(context).pushNamedAndRemoveUntil(
          '/user_dashboard',
              (route) => false,
          arguments: UserDashboardArguments(
              profile: widget.profile,
              tenant: widget.tenant,
              pengguna: widget.pengguna
          )
      );
      return;
    }

    final dashboardArgs = UserDashboardArguments(
      profile: widget.profile,
      tenant: widget.tenant,
      pengguna: widget.pengguna,
    );

    final bookingArgs = BookingDashboardArguments(
        profile: widget.profile,
        tenant: widget.tenant,
        pengguna: widget.pengguna
    );

    Object? argsToSend;
    if (routeName == '/booking_list') {
      argsToSend = bookingArgs;
    } else {
      argsToSend = dashboardArgs;
    }

    Navigator.of(context).pushNamed(routeName, arguments: argsToSend);
  }

  void _showFeatureUnderConstruction(String featureName) {
    HapticFeedback.mediumImpact();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.handyman_rounded, size: 48, color: Colors.orange[700]),
        title: Text('Fitur $featureName'),
        content: const Text('Modul ini sedang dikembangkan.', textAlign: TextAlign.center),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Mengerti'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth >= DashboardConfig.tabletBreakpoint;

        final sidebar = MasterSidebar(
          tenant: widget.tenant,
          pengguna: widget.pengguna,
          activeMenu: SidebarMenu.pengeluaran,
          onNavigate: _navigateTo,
          onLogout: _handleLogout,
          onComingSoon: _showFeatureUnderConstruction,
          isCompact: isLargeScreen,
        );

        // DESKTOP LAYOUT STRUCTURE
        if (isLargeScreen) {
          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: AppColors.pageBackground,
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
                      _ExpenseDesktopHeader(
                        user: widget.pengguna,
                        isSidebarOpen: _isSidebarOpen,
                        onToggleSidebar: () => setState(() => _isSidebarOpen = !_isSidebarOpen),
                      ),
                      Expanded(child: _ExpenseBodyContent(scrollController: _scrollController)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // MOBILE LAYOUT STRUCTURE
        else {
          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: AppColors.pageBackground,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.black87),
              title: Text("Manajemen Pengeluaran", style: GoogleFonts.poppins(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.w600)),
              actions: [
                IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_outlined, color: Colors.black54)),
              ],
            ),
            drawer: Drawer(width: constraints.maxWidth * 0.85, child: sidebar),
            body: _ExpenseBodyContent(scrollController: _scrollController),
          );
        }
      },
    );
  }
}

// =============================================================================
// 3. HEADER & CONTENT BODY (BENTO GRID IMPLEMENTATION)
// =============================================================================

class _ExpenseDesktopHeader extends StatelessWidget {
  final Pengguna user;
  final bool isSidebarOpen;
  final VoidCallback onToggleSidebar;

  const _ExpenseDesktopHeader({required this.user, required this.isSidebarOpen, required this.onToggleSidebar});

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
          ),
          const SizedBox(width: 16),
          Text("Manajemen Pengeluaran", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _ExpenseBodyContent extends StatelessWidget {
  final ScrollController scrollController;

  const _ExpenseBodyContent({required this.scrollController});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 800;

          return SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER TITLE
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Overview", style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600], fontWeight: FontWeight.w500)),
                        Text("Keuangan & Stok", style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      ],
                    ),
                    InkWell(
                      onTap: (){},
                      borderRadius: BorderRadius.circular(50),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]),
                        child: const Icon(Icons.calendar_today_rounded, size: 20, color: Colors.black87),
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 24),

                // --- BENTO GRID LAYOUT ---

                // ROW 1: Stok (ABS Style) & Transaksi (74% Style)
                // Menggunakan IntrinsicHeight agar tinggi card sama persis
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Card 1: Stok Bahan (ABS System Check Style)
                      Expanded(
                        flex: 1,
                        child: _LightVisualCard(
                          title: "Stok Bahan",
                          subtitle: "Bahan Baku",
                          status: "Aman",
                          icon: Icons.inventory_2_rounded,
                          colorAccent: Colors.blueAccent,
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Card 2: Total Transaksi (74% Style)
                      Expanded(
                        flex: 1,
                        child: _MinimalDarkCard(
                          value: "42",
                          label: "Transaksi\nHari Ini",
                          growth: "+12%",
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ROW 2: Pengeluaran Bulan Ini (Energy Style)
                _PremiumDetailCard(
                  title: "Pengeluaran Bulan Ini",
                  subtitle: "Analisis efisiensi biaya",
                  value: "Rp 14.532.000",
                  icon: Icons.analytics_rounded,
                  gradientColors: const [Color(0xFF1A1A1A), Color(0xFF2C3E50)], // Dark Elegant Gradient
                  accentColor: AppColors.primaryGreen,
                ),

                const SizedBox(height: 16),

                // ROW 3: Menunggu Pembayaran (Energy Style)
                _PremiumDetailCard(
                  title: "Menunggu Pembayaran",
                  subtitle: "Invoice vendor belum lunas",
                  value: "Rp 2.100.000",
                  icon: Icons.pending_actions_rounded,
                  gradientColors: const [Color(0xFF232526), Color(0xFF414345)], // Metallic Gradient
                  accentColor: Colors.orangeAccent,
                ),

                const SizedBox(height: 32),

                Text("Riwayat Terakhir", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const SizedBox(height: 16),
                const _TransactionJournalSection(),
              ],
            ),
          );
        }
    );
  }
}

// =============================================================================
// 4. CUSTOM WIDGETS (VISUAL CARDS)
// =============================================================================

// --- CARD STYLE 1: Light Visual (Seperti "ABS System Check") ---
class _LightVisualCard extends StatelessWidget {
  final String title, subtitle, status;
  final IconData icon;
  final Color colorAccent;

  const _LightVisualCard({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.icon,
    required this.colorAccent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 180),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F8), // Off-white/Light Grey background
        borderRadius: BorderRadius.circular(30), // Rounded khas Bento
        boxShadow: [
          BoxShadow(color: Colors.white, offset: const Offset(-4, -4), blurRadius: 10),
          BoxShadow(color: Colors.black.withOpacity(0.05), offset: const Offset(4, 4), blurRadius: 10),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Content Text
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title.toUpperCase(), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF2D3436), height: 1.1)),
              const SizedBox(height: 4),
              Text(subtitle, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.grey[600])),
            ],
          ),

          // Status Badge (Top Right)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Text(status, style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: colorAccent)),
            ),
          ),

          // 3D Icon Visual (Bottom Right)
          Positioned(
            bottom: -5,
            right: -5,
            child: Transform.rotate(
              angle: -0.2, // Miringkan sedikit agar terlihat 3D
              child: Container(
                height: 70, width: 70,
                decoration: BoxDecoration(
                    color: colorAccent,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(color: colorAccent.withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 8))
                    ]
                ),
                child: Icon(icon, color: Colors.white, size: 36),
              ),
            ),
          )
        ],
      ),
    );
  }
}

// --- CARD STYLE 2: Minimal Dark (Seperti "74% Less Wasted") ---
class _MinimalDarkCard extends StatelessWidget {
  final String value, label, growth;

  const _MinimalDarkCard({
    required this.value,
    required this.label,
    required this.growth,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 180),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF161616), // Hitam pekat (Matte)
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 10))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Header Growth
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(width: 6, height: 6, margin:const EdgeInsets.only(right: 6), decoration: const BoxDecoration(color: AppColors.primaryGreen, shape: BoxShape.circle)),
              Text(growth, style: GoogleFonts.inter(color: AppColors.primaryGreen, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),

          // Main Value & Label
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: GoogleFonts.inter(fontSize: 42, fontWeight: FontWeight.w300, color: Colors.white, height: 1.0)),
              const SizedBox(height: 8),
              Text(label, style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[500], height: 1.3)),
            ],
          )
        ],
      ),
    );
  }
}

// --- CARD STYLE 3: Premium Detail (Seperti "Complete Energy") ---
class _PremiumDetailCard extends StatelessWidget {
  final String title, subtitle, value;
  final IconData icon;
  final List<Color> gradientColors;
  final Color accentColor;

  const _PremiumDetailCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.icon,
    required this.gradientColors,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 170),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(color: gradientColors.last.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))
        ],
      ),
      child: Stack(
        children: [
          // Background Abstract Shape (Visual Candy)
          Positioned(
            right: -20,
            bottom: -30,
            child: Opacity(
              opacity: 0.08,
              child: Icon(icon, size: 180, color: Colors.white),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Logo & Text
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: accentColor, size: 22),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(subtitle, style: GoogleFonts.inter(color: Colors.white54, fontSize: 11)),
                          const SizedBox(height: 4),
                          Text(
                            title,
                            style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600
                            ),
                            maxLines: 2,
                          ),
                        ],
                      ),
                    )
                  ],
                ),

                const SizedBox(height: 30),

                // Footer Value & Action
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("TOTAL AMOUNT", style: GoogleFonts.inter(color: Colors.white38, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(value, style: GoogleFonts.inter(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    // Action Button Arrow
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: accentColor.withOpacity(0.4), blurRadius: 10, offset: const Offset(0,4))]
                      ),
                      child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                    )
                  ],
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 5. TRANSACTION JOURNAL (REUSABLE TABLE)
// =============================================================================

class _TransactionJournalSection extends StatelessWidget {
  const _TransactionJournalSection();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 10, offset: const Offset(0,5))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter & Search
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    Icon(Icons.search, color: Colors.grey[400], size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        style: GoogleFonts.inter(color: Colors.black87),
                        decoration: InputDecoration(hintText: "Cari transaksi...", hintStyle: GoogleFonts.inter(color: Colors.grey[400], fontSize: 13), border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
                      ),
                    )
                  ]),
                ),
              ),
              const SizedBox(width: 12),
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.tune_rounded, color: Colors.white, size: 18))
            ],
          ),
          const SizedBox(height: 20),

          // Table with Scroll
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 600),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(children: [
                      SizedBox(width: 200, child: _TableHead("DETAILS")),
                      SizedBox(width: 120, child: _TableHead("CATEGORY", align: TextAlign.center)),
                      SizedBox(width: 100, child: _TableHead("STATUS", align: TextAlign.center)),
                      SizedBox(width: 120, child: _TableHead("AMOUNT", align: TextAlign.end)),
                    ]),
                  ),
                  const Divider(height: 1),
                  const _TransactionRow(
                    title: "Biji Kopi Arabica",
                    subtitle: "Restock • INV-001",
                    category: "Bahan Baku",
                    status: "Lunas",
                    amount: "- Rp 3.000.000",
                    isExpense: true,
                  ),
                  const _TransactionRow(
                    title: "Service Mesin",
                    subtitle: "Maintenance • INV-002",
                    category: "Operasional",
                    status: "Pending",
                    amount: "- Rp 750.000",
                    isExpense: true,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _TableHead(String text, {TextAlign align = TextAlign.start}) {
    return Text(text, textAlign: align, style: GoogleFonts.inter(color: Colors.grey[400], fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1));
  }
}

class _TransactionRow extends StatelessWidget {
  final String title, subtitle, category, status, amount;
  final bool isExpense;

  const _TransactionRow({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.status,
    required this.amount,
    required this.isExpense,
  });

  @override
  Widget build(BuildContext context) {
    Color statusColor = status == "Lunas" ? AppColors.primaryGreen : Colors.orange;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade100))),
      child: Row(children: [
        SizedBox(
            width: 200,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
                  child: Icon(Icons.shopping_bag_outlined, size: 18, color: Colors.grey[700]),
                ),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: GoogleFonts.inter(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(subtitle, style: GoogleFonts.inter(color: Colors.grey[500], fontSize: 11))
                ]),
              ],
            )),
        SizedBox(
            width: 120,
            child: Center(
                child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(20)),
                    child: Text(category, style: GoogleFonts.inter(color: Colors.grey[600], fontSize: 10, fontWeight: FontWeight.w600))))),
        SizedBox(
            width: 100,
            child: Center(
                child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                    child: Text(status, style: GoogleFonts.inter(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold))))),
        SizedBox(width: 120, child: Text(amount, textAlign: TextAlign.end, style: GoogleFonts.inter(color: isExpense ? Colors.redAccent : AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}