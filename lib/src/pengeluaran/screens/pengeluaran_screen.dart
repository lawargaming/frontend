// [FILE: lib/src/pengeluaran/screens/pengeluaran_screen.dart]
// ═══════════════════════════════════════════════════════════════════
// MANAJEMEN PENGELUARAN — Enterprise Dark-Themed Dashboard
// Redesigned: 2026-03-04 | Responsive: Mobile/Tablet/Desktop
// ═══════════════════════════════════════════════════════════════════


import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:shimmer/shimmer.dart';

// --- MODELS ---
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';

// --- SERVICES & NAVIGATION ---
import 'package:produk_coba_coba/services/auth_service.dart';
import 'package:produk_coba_coba/src/shared/widgets/navigation/master_sidebar.dart';

// ═══════════════════════════════════════════════════════════════════
// CONSTANTS
// ═══════════════════════════════════════════════════════════════════
class _C {
  // Colors
  static const Color bg = Color(0xFFF5F6FA);
  static const Color cardDark = Color(0xFF1E1E1E);
  static const Color cardDarkAlt = Color(0xFF252525);
  static const Color chartBg = Color(0xFF1A1A1A);
  static const Color accentGreen = Color(0xFF4CAF50);
  static const Color accentRed = Color(0xFFE57373);

  // Layout
  static const double sidebarW = 270;
  static const double desktopBP = 1100;
  static const double tabletBP = 800;
  static const Duration animDur = Duration(milliseconds: 350);
  static const Curve animCurve = Curves.easeInOutCubicEmphasized;
}

// ═══════════════════════════════════════════════════════════════════
// MAIN SCREEN
// ═══════════════════════════════════════════════════════════════════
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
  static const _tag = 'PengeluaranScreen';
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _scrollController = ScrollController();
  bool _isSidebarOpen = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (kDebugMode) print('[$_tag] initState: Building Pengeluaran Dashboard');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _isLoading = false);
      if (kDebugMode) print('[$_tag] Post-frame: Loading complete, rendering content');
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    if (kDebugMode) print('[$_tag] dispose: Cleaned up controllers');
    super.dispose();
  }

  // --- Navigation ---
  void _navigateTo(String routeName) {
    if (kDebugMode) print('[$_tag] Navigate: $routeName');
    SidebarNavigationHelper.navigateTo(
      context: context,
      routeName: routeName,
      currentRoute: '/pengeluaran',
      profile: widget.profile,
      tenant: widget.tenant,
      pengguna: widget.pengguna,
      scaffoldKey: _scaffoldKey,
    );
  }

  Future<void> _handleLogout() async {
    await AuthService().logout();
    if (mounted) Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final isDesktop = constraints.maxWidth >= _C.desktopBP;
      final isTablet = constraints.maxWidth >= _C.tabletBP && !isDesktop;
      if (kDebugMode) print('[$_tag] Build: w=${constraints.maxWidth.toInt()}, desktop=$isDesktop, tablet=$isTablet');

      final sidebar = MasterSidebar(
        tenant: widget.tenant,
        pengguna: widget.pengguna,
        activeMenu: SidebarMenu.pengeluaran,
        onNavigate: _navigateTo,
        onLogout: _handleLogout,
      );

      final body = _isLoading
          ? const _Skeleton()
          : _BodyContent(scrollController: _scrollController);

      // ── DESKTOP ──
      if (isDesktop) {
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: _C.bg,
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: _C.animDur,
                curve: _C.animCurve,
                width: _isSidebarOpen ? _C.sidebarW : 0,
                child: ClipRect(
                  child: OverflowBox(
                    minWidth: _C.sidebarW, maxWidth: _C.sidebarW,
                    alignment: Alignment.topLeft,
                    child: sidebar,
                  ),
                ),
              ),
              Expanded(
                child: Column(children: [
                  _DesktopHeader(
                    isSidebarOpen: _isSidebarOpen,
                    onToggleSidebar: () => setState(() => _isSidebarOpen = !_isSidebarOpen),
                  ),
                  Expanded(child: body),
                ]),
              ),
            ],
          ),
        );
      }

      // ── MOBILE / TABLET ──
      return Scaffold(
        key: _scaffoldKey,
        backgroundColor: _C.bg,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: Text("Manajemen Pengeluaran", style: AppTextStyles.w600_16.copyWith(color: Colors.black87)),
          actions: [
            IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_outlined, color: Colors.black54)),
          ],
        ),
        drawer: Drawer(width: constraints.maxWidth * 0.85, child: sidebar),
        body: body,
      );
    });
  }
}

// ═══════════════════════════════════════════════════════════════════
// DESKTOP HEADER
// ═══════════════════════════════════════════════════════════════════
class _DesktopHeader extends StatelessWidget {
  final bool isSidebarOpen;
  final VoidCallback onToggleSidebar;
  const _DesktopHeader({required this.isSidebarOpen, required this.onToggleSidebar});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(now);
    if (kDebugMode) print('[PengeluaranScreen] Header built: $dateStr');

    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(color: Colors.white),
      child: Row(children: [
        InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onToggleSidebar();
          },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(isSidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded, size: 24),
          ),
        ),
        const SizedBox(width: 16),
        Icon(Icons.calendar_today_rounded, size: 18, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(dateStr, style: AppTextStyles.dmSans15w500),
        const Spacer(),
        Stack(children: [
          Icon(Icons.notifications_outlined, size: 24, color: Colors.grey[600]),
          Positioned(
            right: 0, top: 0,
            child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
          ),
        ]),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// BODY CONTENT
// ═══════════════════════════════════════════════════════════════════
class _BodyContent extends StatelessWidget {
  final ScrollController scrollController;
  const _BodyContent({required this.scrollController});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final isMobile = constraints.maxWidth < _C.tabletBP;
      final pad = isMobile ? 16.0 : 28.0;
      if (kDebugMode) print('[PengeluaranScreen] Body: w=${constraints.maxWidth.toInt()}, mobile=$isMobile');

      return SingleChildScrollView(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(pad, pad, pad, isMobile ? 100 : pad),
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── TITLE + ACTIONS ──
            _buildTitleRow(isMobile),
            SizedBox(height: isMobile ? 16 : 24),

            // ── 4 SUMMARY CARDS ──
            _buildSummaryCards(isMobile),
            SizedBox(height: isMobile ? 16 : 24),

            // ── CHART + DISTRIBUSI ──
            _buildChartSection(isMobile),
            SizedBox(height: isMobile ? 16 : 24),

            // ── JURNAL TRANSAKSI ──
            const _JurnalTransaksiSection(),
          ],
        ),
      );
    });
  }

  Widget _buildTitleRow(bool isMobile) {
    if (kDebugMode) print('[PengeluaranScreen] Rendering: Title row, mobile=$isMobile');
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Manajemen Pengeluaran",
              style: AppTextStyles.heading2.copyWith(fontSize: 20, color: const Color(0xFF1B254B))),
          const SizedBox(height: 12),
          Row(children: [
            _ActionBtn(label: "Laporan", icon: Icons.download_rounded, filled: false, onTap: () {}),
            const SizedBox(width: 8),
            _ActionBtn(label: "Catat", icon: Icons.add, filled: true, onTap: () {}),
          ]),
        ],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text("Manajemen Pengeluaran",
            style: AppTextStyles.heading2.copyWith(fontSize: 22, color: const Color(0xFF1B254B))),
        Row(children: [
          _ActionBtn(label: "Laporan", icon: Icons.download_rounded, filled: false, onTap: () {}),
          const SizedBox(width: 12),
          _ActionBtn(label: "Catat Pengeluaran", icon: Icons.add, filled: true, onTap: () {}),
        ]),
      ],
    );
  }

  Widget _buildSummaryCards(bool isMobile) {
    if (kDebugMode) print('[PengeluaranScreen] Rendering: 4 summary cards');
    final cards = [
      const _SummaryCardData("Pengeluaran\nBulan Ini", "Rp.0,00", "22.41%", "dari bulan lalu", true),
      const _SummaryCardData("Menunggu\nPembayaran", "Rp. 0,00", "22.41%", "dari dari bulan lalu", true),
      const _SummaryCardData("Kategori Terbesar", "Stok Bahan", "22.41%", "dari total pengeluaran", true),
      const _SummaryCardData("Total Transaksi", "42", "8%", "Transaksi hari ini", true),
    ];

    if (isMobile) {
      return Column(children: [
        Row(children: [
          Expanded(child: _SummaryCard(data: cards[0])),
          const SizedBox(width: 12),
          Expanded(child: _SummaryCard(data: cards[1])),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _SummaryCard(data: cards[2])),
          const SizedBox(width: 12),
          Expanded(child: _SummaryCard(data: cards[3])),
        ]),
      ]);
    }

    return Row(
      children: cards.map((c) => Expanded(child: Padding(
        padding: EdgeInsets.only(right: c == cards.last ? 0 : 16),
        child: _SummaryCard(data: c),
      ))).toList(),
    );
  }

  Widget _buildChartSection(bool isMobile) {
    if (kDebugMode) print('[PengeluaranScreen] Rendering: Chart + Distribusi section');
    if (isMobile) {
      return Column(children: [
        const _TrendChartCard(),
        const SizedBox(height: 12),
        const _DistribusiBiayaCard(),
      ]);
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Expanded(flex: 3, child: _TrendChartCard()),
          const SizedBox(width: 16),
          const Expanded(flex: 2, child: _DistribusiBiayaCard()),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ACTION BUTTON
// ═══════════════════════════════════════════════════════════════════
class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;
  const _ActionBtn({required this.label, required this.icon, required this.filled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? _C.cardDark : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: filled ? null : Border.all(color: Colors.grey[300]!),
          ),
          child: Row(children: [
            Icon(icon, size: 16, color: filled ? Colors.white : Colors.black87),
            const SizedBox(width: 8),
            Text(label, style: AppTextStyles.w600_13.copyWith(color: filled ? Colors.white : Colors.black87)),
          ]),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// SUMMARY CARD
// ═══════════════════════════════════════════════════════════════════
class _SummaryCardData {
  final String title, value, percent, subLabel;
  final bool isUp;
  const _SummaryCardData(this.title, this.value, this.percent, this.subLabel, this.isUp);
}

class _SummaryCard extends StatelessWidget {
  final _SummaryCardData data;
  const _SummaryCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _C.cardDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.title, style: AppTextStyles.bodyMedium.copyWith(
            color: Colors.white70, fontSize: 13, height: 1.3,
          )),
          const SizedBox(height: 12),
          Text(data.value, style: AppTextStyles.heading2.copyWith(
            color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700,
          )),
          const SizedBox(height: 14),
          Row(children: [
            Icon(data.isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                size: 14, color: _C.accentGreen),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                "${data.percent} ${data.subLabel}",
                style: AppTextStyles.bodySmall.copyWith(color: _C.accentGreen, fontSize: 11),
                maxLines: 1, overflow: TextOverflow.ellipsis,
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// TREND CHART CARD
// ═══════════════════════════════════════════════════════════════════
class _TrendChartCard extends StatelessWidget {
  const _TrendChartCard();

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) print('[PengeluaranScreen] Rendering: Tren Pengeluaran chart');
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _C.chartBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _C.accentGreen.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.show_chart_rounded, color: _C.accentGreen, size: 18),
            ),
            const SizedBox(width: 12),
            Text("Tren Pengeluaran", style: AppTextStyles.w600_16.copyWith(color: Colors.white)),
          ]),
          const SizedBox(height: 6),
          Text("7 Hari Terakhir", style: AppTextStyles.bodySmall.copyWith(color: Colors.white38, fontSize: 12)),
          const SizedBox(height: 16),

          // Big Value
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text("Rp 14.532.000,00", style: AppTextStyles.heading1.copyWith(
                color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5,
              )),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(children: [
                  const Icon(Icons.trending_up_rounded, size: 16, color: _C.accentGreen),
                  const SizedBox(width: 4),
                  Text("22.41%", style: AppTextStyles.bodySmall.copyWith(color: _C.accentGreen, fontSize: 13, fontWeight: FontWeight.w600)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Line Chart
          SizedBox(
            height: 160,
            child: CustomPaint(
              size: const Size(double.infinity, 160),
              painter: _LineChartPainter(),
            ),
          ),

          // X-axis Labels
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(12, (i) => Text(
              '${12 + i}',
              style: AppTextStyles.bodySmall.copyWith(color: Colors.white30, fontSize: 11),
            )),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// LINE CHART PAINTER
// ═══════════════════════════════════════════════════════════════════
class _LineChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Grid lines
    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Data points
    final dataPoints = [0.6, 0.55, 0.5, 0.45, 0.52, 0.58, 0.68, 0.72, 0.65, 0.75, 0.82, 0.78];
    final path = Path();
    final fillPath = Path();
    final points = <Offset>[];

    for (int i = 0; i < dataPoints.length; i++) {
      final x = size.width * i / (dataPoints.length - 1);
      final y = size.height * (1 - dataPoints[i]);
      points.add(Offset(x, y));
    }

    // Smooth curve through points (Catmull-Rom spline)
    path.moveTo(points.first.dx, points.first.dy);
    fillPath.moveTo(points.first.dx, size.height);
    fillPath.lineTo(points.first.dx, points.first.dy);

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = i > 0 ? points[i - 1] : points[i];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = i < points.length - 2 ? points[i + 2] : points[i + 1];

      final cp1x = p1.dx + (p2.dx - p0.dx) / 6;
      final cp1y = p1.dy + (p2.dy - p0.dy) / 6;
      final cp2x = p2.dx - (p3.dx - p1.dx) / 6;
      final cp2y = p2.dy - (p3.dy - p1.dy) / 6;

      path.cubicTo(cp1x, cp1y, cp2x, cp2y, p2.dx, p2.dy);
      fillPath.cubicTo(cp1x, cp1y, cp2x, cp2y, p2.dx, p2.dy);
    }

    fillPath.lineTo(points.last.dx, size.height);
    fillPath.close();

    // Gradient fill
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _C.accentGreen.withOpacity(0.25),
          _C.accentGreen.withOpacity(0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    // Line stroke
    final linePaint = Paint()
      ..color = _C.accentGreen
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, linePaint);

    // End dot
    final dotPaint = Paint()..color = _C.accentGreen;
    canvas.drawCircle(points.last, 4, dotPaint);
    final glowPaint = Paint()..color = _C.accentGreen.withOpacity(0.3);
    canvas.drawCircle(points.last, 8, glowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ═══════════════════════════════════════════════════════════════════
// DISTRIBUSI BIAYA CARD
// ═══════════════════════════════════════════════════════════════════
class _DistribusiBiayaCard extends StatelessWidget {
  const _DistribusiBiayaCard();

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) print('[PengeluaranScreen] Rendering: Distribusi Biaya panel');
    final items = [
      _DistItem("Stok Bahan", 0.58, "Rp. 85.000.000,00", const Color(0xFF4A90D9)),
      _DistItem("Gaji & Upah", 0.24, "Rp. 35.000.000,00", const Color(0xFF2E5A88)),
      _DistItem("Operasional", 0.10, "Rp. 15.000.000,00", const Color(0xFF1E3D5F)),
      _DistItem("Marketing", 0.05, "Rp. 7.500.000,00", const Color(0xFF163050)),
      _DistItem("Lainnya", 0.03, "Rp. 2.700.000,00", const Color(0xFF0F2540)),
    ];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _C.cardDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text("Distribusi Biaya", style: AppTextStyles.w600_16.copyWith(color: Colors.white)),
            const Spacer(),
            Icon(Icons.autorenew_rounded, size: 18, color: Colors.white38),
          ]),
          const SizedBox(height: 20),
          ...items.map((item) => _DistRow(item: item)),
        ],
      ),
    );
  }
}

class _DistItem {
  final String label;
  final double pct;
  final String nominal;
  final Color color;
  const _DistItem(this.label, this.pct, this.nominal, this.color);
}

class _DistRow extends StatelessWidget {
  final _DistItem item;
  const _DistRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(item.label, style: AppTextStyles.bodyMedium.copyWith(color: Colors.white70, fontSize: 13)),
              Text("${(item.pct * 100).toInt()}%", style: AppTextStyles.w600_13.copyWith(color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: item.pct,
              backgroundColor: Colors.white.withOpacity(0.08),
              valueColor: AlwaysStoppedAnimation(item.color),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(item.nominal, style: AppTextStyles.bodySmall.copyWith(color: Colors.white30, fontSize: 11)),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// JURNAL TRANSAKSI
// ═══════════════════════════════════════════════════════════════════
class _JurnalTransaksiSection extends StatefulWidget {
  const _JurnalTransaksiSection();

  @override
  State<_JurnalTransaksiSection> createState() => _JurnalTransaksiSectionState();
}

class _JurnalTransaksiSectionState extends State<_JurnalTransaksiSection> {
  String _activeFilter = "Semua";

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) print('[PengeluaranScreen] Rendering: Jurnal Transaksi, filter=$_activeFilter');

    return LayoutBuilder(builder: (context, constraints) {
      final isMobile = constraints.maxWidth < _C.tabletBP;

      return Container(
        padding: EdgeInsets.all(isMobile ? 16 : 24),
        decoration: BoxDecoration(
          color: _C.cardDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title + Filters
            _buildFilterBar(isMobile),
            SizedBox(height: isMobile ? 16 : 20),

            // Table or Cards
            if (isMobile)
              _buildMobileCards()
            else
              _buildDesktopTable(),
          ],
        ),
      );
    });
  }

  Widget _buildFilterBar(bool isMobile) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Jurnal Transaksi", style: AppTextStyles.w600_16.copyWith(color: Colors.white)),
          const SizedBox(height: 12),
          // Search
          _buildSearchField(),
          const SizedBox(height: 12),
          // Filter chips
          Row(children: [
            _FilterChip(label: "Pending", isActive: _activeFilter == "Pending",
                onTap: () => setState(() => _activeFilter = "Pending")),
            const SizedBox(width: 8),
            _FilterChip(label: "Semua", isActive: _activeFilter == "Semua",
                onTap: () => setState(() => _activeFilter = "Semua")),
            const Spacer(),
            _DatePickerBtn(),
          ]),
        ],
      );
    }

    return Row(children: [
      Text("Jurnal Transaksi", style: AppTextStyles.w600_16.copyWith(color: Colors.white)),
      const SizedBox(width: 20),
      SizedBox(width: 220, child: _buildSearchField()),
      const Spacer(),
      _FilterChip(label: "Pending", isActive: _activeFilter == "Pending",
          onTap: () => setState(() => _activeFilter = "Pending")),
      const SizedBox(width: 8),
      _FilterChip(label: "Semua", isActive: _activeFilter == "Semua",
          onTap: () => setState(() => _activeFilter = "Semua")),
      const SizedBox(width: 12),
      _DatePickerBtn(),
    ]);
  }

  Widget _buildSearchField() {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(children: [
        Icon(Icons.search, size: 18, color: Colors.white30),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            style: AppTextStyles.bodyMedium.copyWith(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: "Search...",
              hintStyle: AppTextStyles.bodyMedium.copyWith(color: Colors.white30, fontSize: 13),
              border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ]),
    );
  }

  // ── DESKTOP TABLE ──
  Widget _buildDesktopTable() {
    final rows = _dummyData();
    if (kDebugMode) print('[PengeluaranScreen] Table: ${rows.length} rows');

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 850),
        child: Column(children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: _C.cardDarkAlt,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: const [
              _TH("TRANSAKSI INFO", flex: 3),
              _TH("KATEGORI", flex: 2),
              _TH("STATUS", flex: 1),
              _TH("METODE BAYAR", flex: 2),
              _TH("JUMLAH", flex: 2),
              _TH("AKSI", flex: 1),
            ]),
          ),
          // Rows
          ...rows.map((r) => _DesktopRow(data: r)),
        ]),
      ),
    );
  }

  // ── MOBILE CARDS ──
  Widget _buildMobileCards() {
    final rows = _dummyData();
    return Column(children: rows.map((r) => _MobileCard(data: r)).toList());
  }

  List<_RowData> _dummyData() => List.generate(4, (i) => _RowData(
    title: "Restock Biji Kopi Arabika 50kg",
    supplier: "CV. Kopi Nusantara",
    invoice: "INV/20251002/143030004",
    category: "Stok Bahan",
    status: "Lunas",
    method: "Bank Transfer",
    amount: "Rp. 3.000.000,00",
  ));
}

// ── Data model ──
class _RowData {
  final String title, supplier, invoice, category, status, method, amount;
  const _RowData({
    required this.title, required this.supplier, required this.invoice,
    required this.category, required this.status, required this.method, required this.amount,
  });
}

// ── Table header cell ──
class _TH extends StatelessWidget {
  final String text;
  final int flex;
  const _TH(this.text, {this.flex = 1});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(text, style: AppTextStyles.bodySmall.copyWith(
        color: Colors.white38, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5,
      )),
    );
  }
}

// ── Desktop Row ──
class _DesktopRow extends StatelessWidget {
  final _RowData data;
  const _DesktopRow({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05))),
      ),
      child: Row(children: [
        // Info
        Expanded(flex: 3, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(data.title, style: AppTextStyles.w600_13.copyWith(color: Colors.white, fontSize: 13)),
            const SizedBox(height: 4),
            Row(children: [
              Icon(Icons.store_rounded, size: 12, color: Colors.white30),
              const SizedBox(width: 4),
              Text(data.supplier, style: AppTextStyles.bodySmall.copyWith(color: Colors.white38, fontSize: 11)),
            ]),
            const SizedBox(height: 2),
            Row(children: [
              Icon(Icons.receipt_outlined, size: 12, color: Colors.white30),
              const SizedBox(width: 4),
              Text(data.invoice, style: AppTextStyles.bodySmall.copyWith(color: Colors.white30, fontSize: 10)),
            ]),
          ],
        )),
        // Kategori
        Expanded(flex: 2, child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 6, height: 6, decoration: BoxDecoration(color: _C.accentGreen, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(data.category, style: AppTextStyles.bodySmall.copyWith(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
            ]),
          ),
        ])),
        // Status
        Expanded(flex: 1, child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _C.accentGreen.withOpacity(0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(data.status, textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(color: _C.accentGreen, fontSize: 11, fontWeight: FontWeight.w600)),
        )),
        // Metode
        Expanded(flex: 2, child: Row(children: [
          const SizedBox(width: 12),
          Icon(Icons.account_balance_rounded, size: 14, color: Colors.white30),
          const SizedBox(width: 6),
          Text(data.method, style: AppTextStyles.bodySmall.copyWith(color: Colors.white54, fontSize: 12)),
        ])),
        // Jumlah
        Expanded(flex: 2, child: Text(data.amount,
            style: AppTextStyles.w600_13.copyWith(color: Colors.white, fontSize: 13))),
        // Aksi
        Expanded(flex: 1, child: Row(children: [
          _IconAction(icon: Icons.edit_outlined, onTap: () {}),
          const SizedBox(width: 4),
          _IconAction(icon: Icons.delete_outline_rounded, onTap: () {}, isDanger: true),
        ])),
      ]),
    );
  }
}

// ── Mobile Card ──
class _MobileCard extends StatelessWidget {
  final _RowData data;
  const _MobileCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.cardDarkAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(data.title, style: AppTextStyles.w600_13.copyWith(color: Colors.white))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: _C.accentGreen.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
              child: Text(data.status, style: AppTextStyles.bodySmall.copyWith(color: _C.accentGreen, fontSize: 10, fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 8),
          Text(data.supplier, style: AppTextStyles.bodySmall.copyWith(color: Colors.white38, fontSize: 11)),
          Text(data.invoice, style: AppTextStyles.bodySmall.copyWith(color: Colors.white24, fontSize: 10)),
          const SizedBox(height: 12),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
              child: Text(data.category, style: AppTextStyles.bodySmall.copyWith(color: Colors.white54, fontSize: 10)),
            ),
            const SizedBox(width: 8),
            Text(data.method, style: AppTextStyles.bodySmall.copyWith(color: Colors.white30, fontSize: 10)),
            const Spacer(),
            Text(data.amount, style: AppTextStyles.w600_13.copyWith(color: Colors.white, fontSize: 14)),
          ]),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// SHARED SMALL WIDGETS
// ═══════════════════════════════════════════════════════════════════
class _FilterChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive ? Colors.white : Colors.white.withOpacity(0.08),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(label, style: AppTextStyles.w600_13.copyWith(
            color: isActive ? Colors.black87 : Colors.white54,
            fontSize: 12,
          )),
        ),
      ),
    );
  }
}

class _DatePickerBtn extends StatelessWidget {
  const _DatePickerBtn();

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('d MMM yyyy').format(DateTime.now());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(children: [
        Icon(Icons.calendar_today_rounded, size: 14, color: Colors.white54),
        const SizedBox(width: 8),
        Text(dateStr, style: AppTextStyles.bodySmall.copyWith(color: Colors.white54, fontSize: 12)),
        const SizedBox(width: 4),
        Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Colors.white38),
      ]),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isDanger;
  const _IconAction({required this.icon, required this.onTap, this.isDanger = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 18, color: isDanger ? _C.accentRed : Colors.white38),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// SKELETON LOADING
// ═══════════════════════════════════════════════════════════════════
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      child: Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(width: 220, height: 28, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8))),
              Row(children: [
                Container(width: 90, height: 36, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8))),
                const SizedBox(width: 12),
                Container(width: 140, height: 36, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8))),
              ]),
            ]),
            const SizedBox(height: 24),

            // Summary cards
            Row(children: List.generate(4, (i) => Expanded(
              child: Container(
                height: 120, margin: EdgeInsets.only(right: i < 3 ? 16 : 0),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              ),
            ))),
            const SizedBox(height: 24),

            // Chart + Distribusi
            Row(children: [
              Expanded(flex: 3, child: Container(height: 320, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: Container(height: 320, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
            ]),
            const SizedBox(height: 24),

            // Table
            Container(height: 350, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
          ],
        ),
      ),
    );
  }
}