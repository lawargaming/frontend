import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

// Import Service & Models
import 'package:produk_coba_coba/services/inventory_service.dart';
import 'package:produk_coba_coba/services/auth_service.dart';
import 'package:produk_coba_coba/src/inventori/models/produk.dart';
import 'package:produk_coba_coba/src/inventori/models/kategori.dart';
import 'package:produk_coba_coba/src/inventori/models/bahan_baku.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/shared/widgets/navigation/master_sidebar.dart';
// Import Screens Tujuan
import 'produk_list_screen.dart';
import 'kategori_list_screen.dart';
import 'bahan_baku_list_screen.dart';

class InventoryHubScreen extends StatefulWidget {
  final Akun profile;
  final Tenant tenant;
  final Pengguna pengguna;
  const InventoryHubScreen({
    super.key,
    required this.profile,
    required this.tenant,
    required this.pengguna,
  });

  // Legacy helper
  String get tenantID => tenant.id;

  @override
  State<InventoryHubScreen> createState() => _InventoryHubScreenState();
}

class _InventoryHubScreenState extends State<InventoryHubScreen> {
  final InventoryService _apiService = InventoryService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isSidebarOpen = true;

  // State Statistik
  bool _isLoading = true;
  int _totalProduk = 0;
  int _lowStockProdukCount = 0;
  int _lowStockBahanCount = 0;
  String _errorMsg = '';

  @override
  void initState() {
    super.initState();
    _loadRealTimeStats();
  }

  Future<void> _loadRealTimeStats() async {
    if (!mounted) return;
    print("\n🔄 [InventoryHub] Memulai Sinkronisasi Data..."); // DEBUG START

    setState(() {
      _isLoading = true;
      _errorMsg = '';
    });

    try {
      final results = await Future.wait([
        _apiService.getProduk(widget.tenantID),
        _apiService.getBahanBaku(widget.tenantID),
      ]);

      final produkList = results[0] as List<Produk>;
      final bahanList = results[1] as List<BahanBaku>;

      int lowProdukCount = 0;
      for (var p in produkList) {
        if ((p.stok ?? 0) <= 5) lowProdukCount++;
      }

      int lowBahanCount = 0;
      for (var b in bahanList) {
        if (b.stok <= 5) lowBahanCount++;
      }

      print("📊 [InventoryHub] Data Diterima UI -> Produk: ${produkList.length}, Bahan: ${bahanList.length}");

      if (mounted) {
        setState(() {
          _totalProduk = produkList.length;
          _lowStockProdukCount = lowProdukCount;
          _lowStockBahanCount = lowBahanCount;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("🔥 [InventoryHub] FATAL ERROR: $e"); // DEBUG CRASH
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMsg = 'Gagal sinkronisasi.';
        });
        print("Error loading stats: $e");
      }
    }
  }

  Future<void> _refresh() async {
    HapticFeedback.lightImpact();
    await _loadRealTimeStats();
  }

  void _navigateTo(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen))
        .then((_) => _loadRealTimeStats());
  }

  // Helper Pesan Status
  String _getStockStatusMessage() {
    if (_lowStockProdukCount > 0 && _lowStockBahanCount > 0) {
      return "Stok Produk & Bahan menipis.";
    } else if (_lowStockProdukCount > 0) {
      return "$_lowStockProdukCount Produk perlu restock.";
    } else if (_lowStockBahanCount > 0) {
      return "$_lowStockBahanCount Bahan Baku kritis.";
    } else {
      return "Semua stok aman terkendali.";
    }
  }

  Future<void> _handleLogout() async {
    await AuthService().logout();
    if (mounted) Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  void _sidebarNavigateTo(String routeName) {
    SidebarNavigationHelper.navigateTo(
      context: context,
      routeName: routeName,
      currentRoute: '/inventory_hub',
      profile: widget.profile,
      tenant: widget.tenant,
      pengguna: widget.pengguna,
      scaffoldKey: _scaffoldKey,
    );
  }

  // Custom onComingSoon dihilangkan agar menggunakan AppOverlayDialog global dari MasterSidebar

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFF8F9FA);
    const primaryDark = Color(0xFF1E293B);

    final int totalLowStockItems = _lowStockProdukCount + _lowStockBahanCount;
    final bool isOverallLowStock = totalLowStockItems > 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth >= 800;

        final sidebar = MasterSidebar(
          tenant: widget.tenant,
          pengguna: widget.pengguna,
          activeMenu: SidebarMenu.inventaris,
          onNavigate: _sidebarNavigateTo,
          onLogout: _handleLogout,
          isCompact: isLargeScreen,
        );

        // ─── DESKTOP ─── 
        if (isLargeScreen) {
          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: bgColor,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOutCubic,
                  width: _isSidebarOpen ? 270 : 0,
                  child: ClipRect(
                    child: OverflowBox(
                      minWidth: 270,
                      maxWidth: 270,
                      alignment: Alignment.topLeft,
                      child: sidebar,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      // Desktop Header
                      Container(
                        height: 64,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: Icon(
                                  _isSidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded,
                                  key: ValueKey(_isSidebarOpen),
                                  color: primaryDark,
                                ),
                              ),
                              onPressed: () => setState(() => _isSidebarOpen = !_isSidebarOpen),
                            ),
                            const SizedBox(width: 16),
                            Text(
                              'Pusat Inventaris',
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16, color: primaryDark),
                            ),
                            const Spacer(),
                            Text(
                              DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
                              style: AppTextStyles.bodyLarge.copyWith(fontSize: 13.0, color: Colors.grey[600]),
                            ),
                            const SizedBox(width: 16),
                            IconButton(
                              icon: const Icon(Icons.notifications_outlined),
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: _buildBody(bgColor, primaryDark, isOverallLowStock),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // ─── MOBILE ───
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: bgColor,
          appBar: AppBar(
            title: Text('Pusat Inventaris', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: primaryDark)),
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: primaryDark),
            centerTitle: true,
            actions: [
              IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh, tooltip: 'Segarkan Data'),
            ],
          ),
          drawer: Drawer(width: constraints.maxWidth * 0.85, child: sidebar),
          body: _buildBody(bgColor, primaryDark, isOverallLowStock),
        );
      },
    );
  }

  Widget _buildBody(Color bgColor, Color primaryDark, bool isOverallLowStock) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double screenWidth = constraints.maxWidth;
          final bool isTablet = screenWidth > 600;
          final bool isDesktop = screenWidth > 1100;

          int crossAxisCount = 2;
          if (isDesktop) crossAxisCount = 4;
          else if (isTablet) crossAxisCount = 3;

          double childAspectRatio = 0.95;
          if (isTablet) childAspectRatio = 1.1;
          if (isDesktop) childAspectRatio = 1.2;

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Ringkasan Operasional",
                  style: AppTextStyles.w600_16.copyWith(fontSize: 14.0, color: Colors.grey[600]),
                ),
                const SizedBox(height: 12),
                if (_errorMsg.isNotEmpty)
                  _buildErrorBanner()
                else
                  Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildStatCard("Total Produk", "$_totalProduk", Colors.blue, Icons.inventory_2_outlined),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            _getStockStatusMessage(),
                            isOverallLowStock ? "Perhatian" : "Aman",
                            isOverallLowStock ? Colors.orange : Colors.green,
                            isOverallLowStock ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                            isAlert: isOverallLowStock,
                          ),
                        ),
                      ],
                    ),
                const SizedBox(height: 32),
                Text(
                  "Manajemen Data",
                  style: AppTextStyles.heading1.copyWith(fontSize: 18.0, color: primaryDark),
                ),
                const SizedBox(height: 16),
                if (_isLoading)
                  _buildHubSkeleton(screenWidth)
                else
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: childAspectRatio,
                    children: [
                      _buildMenuCard(
                        title: "Produk",
                        subtitle: "Jual & Kelola Stok",
                        icon: Icons.inventory_2_outlined,
                        color: Colors.blue,
                        hasAlert: _lowStockProdukCount > 0,
                        alertCount: _lowStockProdukCount,
                        onTap: () => _navigateTo(ProdukListScreen(tenantID: widget.tenantID)),
                      ),
                      _buildMenuCard(
                        title: "Bahan Baku",
                        subtitle: "Resep & Mentahan",
                        icon: Icons.grass_outlined,
                        color: Colors.green,
                        hasAlert: _lowStockBahanCount > 0,
                        alertCount: _lowStockBahanCount,
                        onTap: () => _navigateTo(BahanBakuListScreen(tenantID: widget.tenantID)),
                      ),
                      _buildMenuCard(
                        title: "Kategori",
                        subtitle: "Grup Produk",
                        icon: Icons.category_outlined,
                        color: Colors.purple,
                        onTap: () => _navigateTo(KategoriListScreen(tenantID: widget.tenantID)),
                      ),
                      _buildMenuCard(
                        title: "Laporan",
                        subtitle: "Audit Stok",
                        icon: Icons.analytics_outlined,
                        color: Colors.orange,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Fitur Laporan Stok segera hadir!")),
                          );
                        },
                      ),
                    ],
                  ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- WIDGET ERROR BANNER ---
  Widget _buildErrorBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(width: 12),
          Expanded(child: Text(_errorMsg, style: const TextStyle(color: Colors.red))),
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh, color: Colors.red))
        ],
      ),
    );
  }

  // --- WIDGET STAT CARD (FIXED OVERFLOW) ---
  Widget _buildStatCard(String label, String value, Color color, IconData icon, {bool isAlert = false}) {
    return Container(
      // HAPUS HEIGHT FIXED di sini agar mengikuti IntrinsicHeight parent
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isAlert
            ? Border.all(color: Colors.red.withOpacity(0.5), width: 1.5)
            : Border.all(color: Colors.transparent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween, // Sebar konten atas-bawah
        children: [
          // Icon Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, color: color, size: 20),
              ),
              if (isAlert)
                const Icon(Icons.priority_high_rounded, color: Colors.red, size: 20)
            ],
          ),

          const SizedBox(height: 12),

          // Value & Label (Dibungkus Flexible agar tidak overflow)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gunakan FittedBox agar angka besar mengecil otomatis jika tidak muat
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                    value,
                    style: AppTextStyles.heading1.copyWith(fontSize: 22.0, color: isAlert ? Colors.red : Colors.black87)
                ),
              ),
              const SizedBox(height: 4),
              // Label dengan batasan baris
              Text(
                  label,
                  maxLines: 3, // Izinkan hingga 3 baris untuk pesan panjang
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                      fontSize: 11,
                      height: 1.2,
                      color: isAlert ? Colors.red[400] : Colors.grey[500],
                      fontWeight: isAlert ? FontWeight.w600 : FontWeight.normal
                  )
              ),
            ],
          )
        ],
      ),
    );
  }

  // --- WIDGET MENU CARD (SERAGAM & PROFESIONAL) ---
  Widget _buildMenuCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool hasAlert = false,
    int alertCount = 0,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          elevation: 0,
          child: InkWell(
            onTap: () {
              HapticFeedback.mediumImpact();
              onTap();
            },
            borderRadius: BorderRadius.circular(20),
            splashColor: hasAlert ? Colors.red.withOpacity(0.1) : color.withOpacity(0.1),
            highlightColor: color.withOpacity(0.05),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: hasAlert ? Border.all(color: Colors.red.withOpacity(0.3), width: 1) : null,
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. ICON
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: hasAlert ? Colors.red[50] : color.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: hasAlert ? Colors.red : color, size: 28),
                  ),

                  // Spacer fleksibel agar teks selalu di bawah
                  const Spacer(),

                  // 2. TEXT
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          title,
                          style: AppTextStyles.w600_16.copyWith(fontSize: 16.0, color: Colors.black87)
                      ),
                      const SizedBox(height: 4),
                      Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.poppinsGrey11.copyWith(color: Colors.grey[500])
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        // CORNER BADGE (Smart Alert)
        if (hasAlert)
          Positioned(
            top: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.priority_high, color: Colors.white, size: 12),
                  const SizedBox(width: 2),
                  Text(
                      "$alertCount",
                      style: AppTextStyles.heading1.copyWith(fontSize: 10.0, color: Colors.white)
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHubSkeleton(double screenWidth) {
    double padding = 24.0 * 2;
    double spacing = 16.0;
    double expectedCardWidth = (screenWidth > 600) ? ((screenWidth - padding - spacing) / 2) : (screenWidth - padding);

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children: List.generate(4, (index) => SizedBox(
        width: expectedCardWidth,
        child: Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          padding: const EdgeInsets.all(20),
          child: Shimmer.fromColors(
            baseColor: Colors.grey[200]!,
            highlightColor: Colors.grey[100]!,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14))),
                const SizedBox(height: 16),
                Container(width: 120, height: 18, color: Colors.white),
                const SizedBox(height: 8),
                Container(width: 80, height: 14, color: Colors.white),
              ],
            ),
          ),
        ),
      )),
    );
  }
}