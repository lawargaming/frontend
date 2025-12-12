import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';

// Import Service & Models
import 'package:produk_coba_coba/services/inventory_service.dart';
import 'package:produk_coba_coba/src/inventori/models/produk.dart';
import 'package:produk_coba_coba/src/inventori/models/kategori.dart';
import 'package:produk_coba_coba/src/inventori/models/bahan_baku.dart';

// Import Screens Tujuan
import 'produk_list_screen.dart';
import 'kategori_list_screen.dart';
import 'bahan_baku_list_screen.dart';

class InventoryHubScreen extends StatefulWidget {
  final String tenantID;
  const InventoryHubScreen({super.key, required this.tenantID});

  @override
  State<InventoryHubScreen> createState() => _InventoryHubScreenState();
}

class _InventoryHubScreenState extends State<InventoryHubScreen> {
  final InventoryService _apiService = InventoryService();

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

      print("📊 [InventoryHub] Data Diterima UI -> Produk: ${produkList.length}, Bahan: ${bahanList.length}");

      final lowProduk = produkList.where((p) => (p.stok ?? 0) <= 5).length;
      final lowBahan = bahanList.where((b) => b.stok <= 5).length;

      if (mounted) {
        setState(() {
          _totalProduk = produkList.length;
          _lowStockProdukCount = lowProduk;
          _lowStockBahanCount = lowBahan;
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

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFF8F9FA);
    const primaryDark = Color(0xFF1E293B);

    final int totalLowStockItems = _lowStockProdukCount + _lowStockBahanCount;
    final bool isOverallLowStock = totalLowStockItems > 0;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
            'Pusat Inventaris',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: primaryDark)
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: primaryDark),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
            tooltip: "Segarkan Data",
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _refresh,
        child: LayoutBuilder(
            builder: (context, constraints) {
              // --- LOGIKA RESPONSIF ---
              final double screenWidth = constraints.maxWidth;
              final bool isTablet = screenWidth > 600;
              final bool isDesktop = screenWidth > 1100;

              // Menentukan jumlah kolom grid
              int crossAxisCount = 2; // HP
              if (isDesktop) crossAxisCount = 4;
              else if (isTablet) crossAxisCount = 3;

              // Menentukan aspek rasio kartu agar tidak gepeng/panjang
              double childAspectRatio = 0.95; // Default HP
              if (isTablet) childAspectRatio = 1.1; // Tablet agak lebar
              if (isDesktop) childAspectRatio = 1.2; // Desktop lebih lebar

              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- BAGIAN 1: RINGKASAN ASET ---
                    Text(
                      "Ringkasan Operasional",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[600],
                      ),
                    ).animate().fadeIn().slideX(),

                    const SizedBox(height: 12),

                    if (_errorMsg.isNotEmpty)
                      _buildErrorBanner()
                    else
                    // Menggunakan IntrinsicHeight agar kedua kartu sama tinggi otomatis
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                  "Total Produk",
                                  "$_totalProduk",
                                  Colors.blue,
                                  Icons.inventory_2_outlined
                              ),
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
                      ).animate().fadeIn(delay: 200.ms),

                    const SizedBox(height: 32),

                    // --- BAGIAN 2: MANAJEMEN DATA (GRID RESPONSIF) ---
                    Text(
                      "Manajemen Data",
                      style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: primaryDark
                      ),
                    ),
                    const SizedBox(height: 16),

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
                                const SnackBar(content: Text("Fitur Laporan Stok segera hadir!"))
                            );
                          },
                        ),
                      ],
                    ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),

                    const SizedBox(height: 40),
                  ],
                ),
              );
            }
        ),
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
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
        ],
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
                    .animate(onPlay: (loop) => loop.repeat(reverse: true))
                    .fade(duration: 600.ms)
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
                    style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: isAlert ? Colors.red : Colors.black87
                    )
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
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))
                ],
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
                          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)
                      ),
                      const SizedBox(height: 4),
                      Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[500])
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
                boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 2))],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.priority_high, color: Colors.white, size: 12),
                  const SizedBox(width: 2),
                  Text(
                      "$alertCount",
                      style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)
                  ),
                ],
              ),
            ).animate(onPlay: (loop) => loop.repeat(reverse: true)).scale(begin: const Offset(1, 1), end: const Offset(1.1, 1.1), duration: 1000.ms),
          ),
      ],
    );
  }
}