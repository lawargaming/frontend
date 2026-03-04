import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:gap/gap.dart';

// --- CORE IMPORTS ---
import 'package:flutter/foundation.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:shimmer/shimmer.dart';
import 'package:produk_coba_coba/services/auth_service.dart';
import 'package:produk_coba_coba/services/pajak_service.dart';
import 'package:produk_coba_coba/src/pajak/models/pajak.dart';

// --- ARCHITECTURE IMPORT ---
import 'package:produk_coba_coba/src/shared/widgets/navigation/master_sidebar.dart';
import 'package:produk_coba_coba/src/invoice/screens/invoice_detail_screen.dart';

// =============================================================================
// CONSTANTS & COLOR PALETTE
// =============================================================================
class _InvoiceColors {
  static const Color bgScaffold   = Color(0xFFF4F7FE);
  static const Color primaryBlack = Color(0xFF1B254B);
  static const Color accentBlue   = Color(0xFF4318FF);
  static const Color accentGreen  = Color(0xFF05CD99);
  static const Color accentRed    = Color(0xFFEE5D50);
  static const Color accentOrange = Color(0xFFFFB547);
  static const Color textGrey     = Color(0xFFA3AED0);
  static const Color cardDark     = Color(0xFF1B2559);
  static const Color cardDarker   = Color(0xFF111C44);
  static const Color divider      = Color(0xFFE9EDF7);
}

class _InvoiceConfig {
  static const double tabletBreakpoint = 800.0;
  static const double sidebarWidth     = 270.0;
  static const Duration animDuration   = Duration(milliseconds: 300);
  static const Curve animCurve         = Curves.easeOutQuad;
}

// =============================================================================
// ARGUMENTS
// =============================================================================
class InvoiceArguments {
  final Akun profile;
  final Tenant tenant;
  final Pengguna pengguna;
  const InvoiceArguments({
    required this.profile,
    required this.tenant,
    required this.pengguna,
  });
}

// =============================================================================
// SAMPLE DATA — Produk
// =============================================================================
class _ProdukItem {
  final String nama;
  final String kategori;
  final int harga;
  const _ProdukItem({required this.nama, required this.kategori, required this.harga});
}

class _DraftItem {
  final _ProdukItem produk;
  int qty;
  _DraftItem({required this.produk, this.qty = 1});
  int get subtotal => produk.harga * qty;
}

const _sampleProduk = [
  _ProdukItem(nama: "Nasi Goreng Spesial", kategori: "Makanan", harga: 25000),
  _ProdukItem(nama: "Es Teh Manis", kategori: "Minuman", harga: 5000),
  _ProdukItem(nama: "Kentang Goreng", kategori: "Camilan", harga: 15000),
  _ProdukItem(nama: "Kopi Susu Gula Aren", kategori: "Minuman", harga: 18000),
  _ProdukItem(nama: "Ayam Penyet", kategori: "Makanan", harga: 22000),
  _ProdukItem(nama: "Jus Alpukat", kategori: "Minuman", harga: 12000),
  _ProdukItem(nama: "Mie Goreng Spesial", kategori: "Makanan", harga: 20000),
  _ProdukItem(nama: "Roti Bakar Coklat", kategori: "Camilan", harga: 10000),
];

const _samplePelanggan = [
  "Pelanggan Umum (Walk-In)",
  "PT. Teknologi Maju",
  "CV. Berkah Abadi",
];

// =============================================================================
// MAIN SCREEN
// =============================================================================
class InvoiceScreen extends StatefulWidget {
  final InvoiceArguments args;
  const InvoiceScreen({super.key, required this.args});

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isSidebarOpen = true;

  // Form state
  String _selectedPelanggan = _samplePelanggan[0];
  late DateTime _tanggalInvoice;
  late DateTime _jatuhTempo;
  final TextEditingController _referensiCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  // Draft items
  final List<_DraftItem> _draftItems = [];

  // Pajak — dynamic from backend
  final PajakService _pajakService = PajakService();
  List<Pajak> _tenantPajak = []; // Active taxes for this tenant
  bool _pajakLoading = true;
  VoidCallback? _bottomSheetSetState;

  // Loading state for skeleton
  bool _isLoading = true;

  // --- MOCK DATA PELANGGAN ---
  @override
  void initState() {
    super.initState();
    initializeDateFormatting('id_ID', null);
    _tanggalInvoice = DateTime.now();
    _jatuhTempo = DateTime.now();
    _fetchPajak();
    
    // We remove Future.delayed since optimization is fully complete via Slivers & Cache
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  Future<void> _fetchPajak() async {
    try {
      final all = await _pajakService.getAll(widget.args.tenant.id);
      if (mounted) {
        setState(() {
          _tenantPajak = all.where((p) => p.statusPajak).toList();
          _pajakLoading = false;
          _recalculate(); // initial cache warm-up
        });
        if (kDebugMode) print('📦 [Invoice] Loaded ${_tenantPajak.length} active pajak');
      }
    } catch (e) {
      if (kDebugMode) print('⚠️ [Invoice] Pajak fetch failed: $e');
      if (mounted) setState(() => _pajakLoading = false);
    }
  }

  @override
  void dispose() {
    _referensiCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // --- MEMOIZATION LOGIC ---
  int _cachedSubtotal = 0;
  List<InvoiceTaxItem> _cachedTaxes = [];
  int _cachedTotalPajak = 0;
  int _cachedTotal = 0;

  void _recalculate() {
    // 1. Subtotal
    _cachedSubtotal = _draftItems.fold(0, (sum, item) => sum + item.subtotal);

    // 2. Pajak
    _cachedTaxes.clear();
    if (_tenantPajak.isNotEmpty && _cachedSubtotal > 0) {
      final sorted = List<Pajak>.from(_tenantPajak)..sort((a, b) => a.prioritas.compareTo(b.prioritas));
      double runningBase = _cachedSubtotal.toDouble();

      for (final pajak in sorted) {
        double jumlah;
        if (pajak.modelPerhitungan == 1) { // Inklusif
          jumlah = runningBase - (runningBase / (1 + pajak.tarifPajak / 100));
        } else if (pajak.modelPerhitungan == 3) { // Compound
          jumlah = runningBase * (pajak.tarifPajak / 100);
          runningBase += jumlah;
        } else { // Eksklusif
          jumlah = _cachedSubtotal.toDouble() * (pajak.tarifPajak / 100);
        }

        _cachedTaxes.add(InvoiceTaxItem(
          namaPajak: pajak.namaPajak,
          tarif: pajak.tarifPajak,
          model: pajak.modelLabel,
          jumlah: jumlah.round(),
        ));
      }
    }

    // 3. Totals
    _cachedTotalPajak = _cachedTaxes.fold(0, (sum, t) => sum + t.jumlah);
    _cachedTotal = _cachedSubtotal + _cachedTotalPajak;
  }

  // Legacy API getters linked to cache
  int get _subtotal => _cachedSubtotal;
  List<InvoiceTaxItem> get _calculatedTaxes => _cachedTaxes;
  int get _totalPajak => _cachedTotalPajak;
  int get _total => _cachedTotal;

  // --- ACTIONS ---
  void _addItem(_ProdukItem produk) {
    setState(() {
      final existing = _draftItems.indexWhere((d) => d.produk.nama == produk.nama);
      if (existing >= 0) {
        _draftItems[existing].qty++;
      } else {
        _draftItems.add(_DraftItem(produk: produk));
      }
      _recalculate();
    });
    _bottomSheetSetState?.call();
    HapticFeedback.lightImpact();
  }

  void _removeItem(int index) {
    setState(() {
      _draftItems.removeAt(index);
      _recalculate();
    });
    _bottomSheetSetState?.call();
    HapticFeedback.lightImpact();
  }

  void _updateQty(int index, int delta) {
    setState(() {
      _draftItems[index].qty += delta;
      if (_draftItems[index].qty <= 0) {
        _draftItems.removeAt(index);
      }
      _recalculate();
    });
    _bottomSheetSetState?.call();
    HapticFeedback.selectionClick();
  }

  void _resetDraft() {
    setState(() {
      _draftItems.clear();
      _recalculate();
    });
    _bottomSheetSetState?.call();
    HapticFeedback.mediumImpact();
  }

  void _terbitkan() {
    if (_draftItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Tambahkan item terlebih dahulu!", style: AppTextStyles.dmSansW600),
          backgroundColor: _InvoiceColors.accentRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    final invoiceData = InvoiceData(
      pelanggan: _selectedPelanggan,
      tanggalInvoice: _tanggalInvoice,
      jatuhTempo: _jatuhTempo,
      nomorReferensi: _referensiCtrl.text,
      items: _draftItems.map((d) => InvoiceLineItem(
        nama: d.produk.nama,
        kategori: d.produk.kategori,
        harga: d.produk.harga,
        qty: d.qty,
      )).toList(),
      taxes: _calculatedTaxes, // ✅ Pass dynamic taxes
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => InvoiceDetailScreen(data: invoiceData)),
    ).then((_) => _resetDraft());
  }

  // --- NAVIGATION ---
  void _navigateTo(String routeName) {
    SidebarNavigationHelper.navigateTo(
      context: context,
      routeName: routeName,
      currentRoute: '/invoice',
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

  // --- DATE PICKER ---
  Future<void> _pickDate({required bool isInvoiceDate}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isInvoiceDate ? _tanggalInvoice : _jatuhTempo,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('id', 'ID'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _InvoiceColors.accentBlue,
              onPrimary: Colors.white,
              onSurface: _InvoiceColors.primaryBlack,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isInvoiceDate) {
          _tanggalInvoice = picked;
        } else {
          _jatuhTempo = picked;
        }
      });
    }
  }

  // --- FORMAT ---
  String _formatRp(int value) {
    final f = NumberFormat('#,##0', 'id_ID');
    return 'Rp ${f.format(value)}';
  }

  String _formatDate(DateTime d) => DateFormat('MM / dd / yyyy').format(d);

  // --- BUILD ---
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth >= _InvoiceConfig.tabletBreakpoint;

        final sidebar = MasterSidebar(
          tenant: widget.args.tenant,
          pengguna: widget.args.pengguna,
          activeMenu: SidebarMenu.invoice,
          onNavigate: _navigateTo,
          onLogout: _handleLogout,
          isCompact: isLargeScreen && !_isSidebarOpen,
        );

        // --- DESKTOP ---
        if (isLargeScreen) {
          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: _InvoiceColors.bgScaffold,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RepaintBoundary(
                  child: AnimatedContainer(
                    duration: _InvoiceConfig.animDuration,
                    curve: _InvoiceConfig.animCurve,
                    width: _isSidebarOpen ? _InvoiceConfig.sidebarWidth : 0,
                    child: ClipRect(
                      child: OverflowBox(
                        maxWidth: _InvoiceConfig.sidebarWidth,
                        alignment: Alignment.topLeft,
                        child: sidebar,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _buildDesktopHeader(),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left: Form Area
                            Expanded(
                              flex: 3,
                              child: _buildFormPanel(isLargeScreen: true),
                            ),
                            // Right: Draft Panel
                            SizedBox(
                              width: 340,
                              child: _buildDraftPanel(isLargeScreen: true),
                            ),
                          ],
                        ),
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
          backgroundColor: _InvoiceColors.bgScaffold,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: _InvoiceColors.primaryBlack),
            title: Text(
              "Invoice",
              style: AppTextStyles.dmSansBold.copyWith(fontSize: 16.0, color: _InvoiceColors.primaryBlack),
            ),
            centerTitle: false,
            actions: [
              // Draft badge
              Stack(
                alignment: Alignment.topRight,
                children: [
                  IconButton(
                    onPressed: () => _showMobileDraftSheet(context),
                    icon: const Icon(Icons.receipt_long_rounded, color: _InvoiceColors.primaryBlack),
                  ),
                  if (_draftItems.isNotEmpty)
                    Positioned(
                      right: 6, top: 6,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: _InvoiceColors.accentBlue,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${_draftItems.length}',
                          style: AppTextStyles.dmSans10w600.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
              const Gap(8),
            ],
          ),
          drawer: Drawer(width: constraints.maxWidth * 0.85, child: sidebar),
          body: _isLoading ? _buildFormSkeleton(isLargeScreen: false) : _buildFormPanel(isLargeScreen: false),
          bottomNavigationBar: _isLoading ? const SizedBox.shrink() : _buildMobileBottomBar(context),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // DESKTOP HEADER
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildDesktopHeader() {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: BoxDecoration(
        color: Colors.white,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => setState(() => _isSidebarOpen = !_isSidebarOpen),
            icon: Icon(
              _isSidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded,
              color: _InvoiceColors.primaryBlack,
            ),
            tooltip: "Toggle Sidebar",
          ),
          const Gap(24),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Buat Invoice Baru", style: AppTextStyles.dmSans18Bold.copyWith(color: _InvoiceColors.primaryBlack)),
              Text(
                DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
                style: AppTextStyles.dmSans13.copyWith(color: _InvoiceColors.textGrey),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: _InvoiceColors.bgScaffold, shape: BoxShape.circle),
            child: const Icon(Icons.notifications_none_rounded, size: 20, color: _InvoiceColors.textGrey),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // FORM PANEL (Left side on desktop, full on mobile)
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildFormPanel({required bool isLargeScreen}) {
    final margin = isLargeScreen ? 24.0 : 16.0;
    final filteredProduk = _sampleProduk
        .where((p) => p.nama.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: margin, vertical: margin),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- FORM CARD ---
                Container(
                  padding: EdgeInsets.all(isLargeScreen ? 24 : 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row 1: Pelanggan + Tanggal Invoice
                      if (isLargeScreen)
                        Row(
                          children: [
                            Expanded(child: _buildPelangganField()),
                            const Gap(16),
                            Expanded(child: _buildDateField("Tanggal Invoice", _tanggalInvoice, true, showBadge: true)),
                          ],
                        )
                      else ...[
                        _buildPelangganField(),
                        const Gap(14),
                        _buildDateField("Tanggal Invoice", _tanggalInvoice, true, showBadge: true),
                      ],

                      const Gap(16),

                      // Row 2: Jatuh Tempo + Nomor Referensi
                      if (isLargeScreen)
                        Row(
                          children: [
                            Expanded(child: _buildDateField("Jatuh Tempo (Termin)", _jatuhTempo, false)),
                            const Gap(16),
                            Expanded(child: _buildReferensiField()),
                          ],
                        )
                      else ...[
                        _buildDateField("Jatuh Tempo (Termin)", _jatuhTempo, false),
                        const Gap(14),
                        _buildReferensiField(),
                      ],
                    ],
                  ),
                ),

                const Gap(24),
                // --- TAMBAH ITEM SECTION ---
                Text(
                  "Tambah Item Tagihan",
                  style: AppTextStyles.dmSans18Bold.copyWith(color: _InvoiceColors.primaryBlack),
                ),
                const Gap(12),

                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _InvoiceColors.divider),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: InputDecoration(
                      hintText: "Cari produk berdasarkan nama...",
                      hintStyle: AppTextStyles.dmSans14Color.copyWith(color: _InvoiceColors.textGrey),
                      prefixIcon: const Icon(Icons.search_rounded, color: _InvoiceColors.textGrey, size: 20),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    style: AppTextStyles.dmSans14Color.copyWith(color: _InvoiceColors.primaryBlack),
                  ),
                ),
                const Gap(16),
              ],
            ),
          ),

          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FD),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: Row(
                      children: [
                        Expanded(flex: 3, child: Text("Nama Produk", style: _tableHeaderStyle)),
                        Expanded(flex: 2, child: Text("Kategori", style: _tableHeaderStyle, textAlign: TextAlign.center)),
                        Expanded(flex: 2, child: Text("Harga", style: _tableHeaderStyle, textAlign: TextAlign.right)),
                        SizedBox(width: 60, child: Text("Aksi", style: _tableHeaderStyle, textAlign: TextAlign.center)),
                      ],
                    ),
                  ),

                  // Rows with ListView.builder nested for inner scrolling & lazy rendering inside the container
                  // Or, since it's already in CustomScrollView, we can just use ListView.builder with shrinkWrap
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredProduk.length,
                    itemBuilder: (context, index) => _buildProdukRow(filteredProduk[index]),
                  ),

                  if (filteredProduk.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text("Tidak ada produk ditemukan", style: AppTextStyles.dmSansBold.copyWith(color: _InvoiceColors.textGrey, fontWeight: FontWeight.w400)),
                    ),
                ],
              ),
            ),
          ),
          
          SliverToBoxAdapter(
            child: Column(
              children: [
                const Gap(24),
                // Footer note
                Text(
                  "* Gunakan kolom pencarian untuk menemukan nama produk lebih cepat.",
                  style: AppTextStyles.dmSans12w600.copyWith(color: _InvoiceColors.textGrey, fontWeight: FontWeight.w400, fontStyle: FontStyle.italic),
                ),
                if (!isLargeScreen) const Gap(100), // Extra space for sticky bottom bar
              ],
            ),
          ),
        ],
      ),
    );
  }

  TextStyle get _tableHeaderStyle => AppTextStyles.dmSansBold.copyWith(fontSize: 12.0, color: _InvoiceColors.textGrey,
    letterSpacing: 0.3);

  // --- Produk Row ---
  Widget _buildProdukRow(_ProdukItem produk) {
    final isInDraft = _draftItems.any((d) => d.produk.nama == produk.nama);
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: _InvoiceColors.divider)),
          color: isInDraft ? _InvoiceColors.accentBlue.withOpacity(0.03) : null,
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(produk.nama, style: AppTextStyles.dmSans14w500.copyWith(color: _InvoiceColors.primaryBlack)),
            ),
            Expanded(
              flex: 2,
              child: Center(child: _kategoriChip(produk.kategori)),
            ),
            Expanded(
              flex: 2,
              child: Text(_formatRp(produk.harga), textAlign: TextAlign.right, style: AppTextStyles.dmSans14Color.copyWith(color: _InvoiceColors.primaryBlack)),
            ),
            SizedBox(
              width: 60,
              child: Center(
                child: Material(
                  color: isInDraft ? _InvoiceColors.accentGreen : _InvoiceColors.accentBlue,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    onTap: () => _addItem(produk),
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(Icons.add_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kategoriChip(String kategori) {
    Color chipColor;
    switch (kategori.toLowerCase()) {
      case 'makanan':
        chipColor = _InvoiceColors.accentBlue;
        break;
      case 'minuman':
        chipColor = _InvoiceColors.accentGreen;
        break;
      case 'camilan':
        chipColor = _InvoiceColors.accentOrange;
        break;
      default:
        chipColor = _InvoiceColors.textGrey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        kategori,
        style: AppTextStyles.dmSans12w600.copyWith(color: chipColor),
      ),
    );
  }

  // --- Form Fields ---
  Widget _buildPelangganField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Pilih Pelanggan", style: AppTextStyles.dmSans13w600.copyWith(color: _InvoiceColors.primaryBlack)),
        const Gap(8),
        DropdownButtonFormField<String>(
          value: _selectedPelanggan,
          items: _samplePelanggan.map((p) => DropdownMenuItem(value: p, child: Text(p, style: AppTextStyles.dmSans14))).toList(),
          onChanged: (v) => setState(() => _selectedPelanggan = v!),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.person_search_rounded, size: 20, color: _InvoiceColors.textGrey),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _InvoiceColors.divider)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _InvoiceColors.divider)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _InvoiceColors.accentBlue, width: 2)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
          dropdownColor: Colors.white,
          isExpanded: true,
        ),
      ],
    );
  }

  Widget _buildDateField(String label, DateTime date, bool isInvoiceDate, {bool showBadge = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: AppTextStyles.dmSans13w600.copyWith(color: _InvoiceColors.primaryBlack)),
            if (showBadge) ...[
              const Gap(8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: _InvoiceColors.accentRed.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                child: Text("Bisa Mundur", style: AppTextStyles.dmSans10w600.copyWith(color: _InvoiceColors.accentRed, fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
        const Gap(8),
        InkWell(
          onTap: () => _pickDate(isInvoiceDate: isInvoiceDate),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(color: _InvoiceColors.divider),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(child: Text(_formatDate(date), style: AppTextStyles.dmSans14Color.copyWith(color: _InvoiceColors.primaryBlack))),
                const Icon(Icons.calendar_today_rounded, size: 18, color: _InvoiceColors.textGrey),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReferensiField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Nomor Referensi (PO)", style: AppTextStyles.dmSans13w600.copyWith(color: _InvoiceColors.primaryBlack)),
        const Gap(8),
        TextField(
          controller: _referensiCtrl,
          decoration: InputDecoration(
            hintText: "Contoh: PO-2025/X/001",
            hintStyle: AppTextStyles.dmSans14Color.copyWith(color: _InvoiceColors.textGrey),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _InvoiceColors.divider)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _InvoiceColors.divider)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _InvoiceColors.accentBlue, width: 2)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
          style: AppTextStyles.dmSans14Color.copyWith(color: _InvoiceColors.primaryBlack),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // DRAFT PANEL (Right side on desktop, inline bottom on mobile)
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildDraftPanel({required bool isLargeScreen, bool isModal = false}) {
    return Container(
      margin: isModal ? EdgeInsets.zero : const EdgeInsets.only(right: 24, top: 24, bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: isModal ? BorderRadius.zero : BorderRadius.circular(20),
        boxShadow: isModal ? null : [
          BoxShadow(
            color: const Color(0xFFE0E5F2).withOpacity(0.5),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── HEADER (fixed) ──
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _InvoiceColors.cardDark,
              borderRadius: isModal ? BorderRadius.zero : const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 20),
                const Gap(10),
                Text("Draf Invoice", style: AppTextStyles.dmSans16w600.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
              ],
            ),
          ),

          // ── CUSTOMER (fixed) ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            color: _InvoiceColors.cardDarker,
            child: Row(
              children: [
                Text("Customer:", style: AppTextStyles.dmSans12w600.copyWith(color: Colors.white54, fontWeight: FontWeight.w400)),
                const Gap(8),
                Expanded(
                  child: Text(
                    _selectedPelanggan,
                    style: AppTextStyles.dmSans13.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // ── ITEMS (scrollable, takes remaining space) ──
          if (isLargeScreen)
            Expanded(
              child: _draftItems.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.shopping_cart_outlined, size: 48, color: Colors.grey.shade300),
                          const Gap(12),
                          Text("Belum ada Item dipilih", style: AppTextStyles.dmSans14Color.copyWith(color: _InvoiceColors.textGrey)),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: _draftItems.length,
                      separatorBuilder: (_, __) => Divider(height: 1, color: _InvoiceColors.divider),
                      itemBuilder: (_, i) => _buildDraftItemRow(i),
                    ),
            )
          else
            _draftItems.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.shopping_cart_outlined, size: 48, color: Colors.grey.shade300),
                          const Gap(12),
                          Text("Belum ada Item dipilih", style: AppTextStyles.dmSans14Color.copyWith(color: _InvoiceColors.textGrey)),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _draftItems.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: _InvoiceColors.divider),
                    itemBuilder: (_, i) => _buildDraftItemRow(i),
                  ),

          // ── FOOTER: Subtotal, Pajak, Total, Buttons (PINNED at bottom) ──
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
              border: Border(top: BorderSide(color: _InvoiceColors.divider)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _summaryRow("Subtotal", _formatRp(_subtotal)),
                const Gap(6),
                // Dynamic per-tax breakdown
                if (_pajakLoading)
                  _summaryRow("Pajak", "Loading...")
                else if (_calculatedTaxes.isEmpty)
                  _summaryRow("Pajak", _formatRp(0))
                else
                  ..._calculatedTaxes.map((tax) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: _summaryRow(
                      "${tax.namaPajak} (${tax.tarifLabel})",
                      _formatRp(tax.jumlah),
                    ),
                  )),
                const Gap(10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Total", style: AppTextStyles.dmSans18Bold.copyWith(color: _InvoiceColors.primaryBlack)),
                    Text(_formatRp(_total), style: AppTextStyles.dmSans18Bold.copyWith(color: _InvoiceColors.primaryBlack)),
                  ],
                ),
                const Gap(16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _resetDraft,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _InvoiceColors.primaryBlack,
                          side: BorderSide(color: Colors.grey.shade300),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text("Reset", style: AppTextStyles.dmSansW600),
                      ),
                    ),
                    const Gap(12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _terbitkan,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _InvoiceColors.accentBlue,
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: _InvoiceColors.accentBlue.withOpacity(0.3),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text("Terbitkan\n(Unpaid)", textAlign: TextAlign.center, style: AppTextStyles.dmSans13w600.copyWith(fontWeight: FontWeight.bold, height: 1.3)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDraftItemRow(int index) {
    final item = _draftItems[index];
    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            // Item info
            Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.produk.nama, style: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.w600, color: _InvoiceColors.primaryBlack)),
                Text(_formatRp(item.produk.harga), style: AppTextStyles.dmSans12w600.copyWith(color: _InvoiceColors.textGrey, fontWeight: FontWeight.w400)),
              ],
            ),
          ),
          // Qty controls
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: _InvoiceColors.divider),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => _updateQty(index, -1),
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.remove, size: 16, color: _InvoiceColors.accentRed),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text('${item.qty}', style: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.bold, color: _InvoiceColors.primaryBlack)),
                ),
                InkWell(
                  onTap: () => _updateQty(index, 1),
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.add, size: 16, color: _InvoiceColors.accentGreen),
                  ),
                ),
              ],
            ),
          ),
          const Gap(12),
          // Subtotal
          Text(_formatRp(item.subtotal), style: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.bold, color: _InvoiceColors.primaryBlack)),
          const Gap(8),
            InkWell(
              onTap: () => _removeItem(index),
              child: const Icon(Icons.delete_outline_rounded, size: 18, color: _InvoiceColors.accentRed),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.dmSans13.copyWith(color: _InvoiceColors.textGrey)),
        Text(value, style: AppTextStyles.dmSans14.copyWith(fontSize: 13.0, color: _InvoiceColors.primaryBlack)),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // MOBILE: Bottom Sheet for Draft
  // ═══════════════════════════════════════════════════════════════════════
  void _showMobileDraftSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (bottomSheetContext, setModalState) {
          _bottomSheetSetState = () {
            if (bottomSheetContext.mounted) {
              setModalState(() {});
            }
          };
          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            maxChildSize: 0.95,
            minChildSize: 0.5,
            builder: (_, controller) => Container(
              decoration: const BoxDecoration(
                color: _InvoiceColors.cardDark, // Dark header
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const Gap(12),
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white54, borderRadius: BorderRadius.circular(2))),
                  const Gap(12),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                      child: _buildDraftPanel(isLargeScreen: true, isModal: true),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      _bottomSheetSetState = null;
    });
  }

  // ═══════════════════════════════════════════════════════════════════════
  // MOBILE: Sticky Bottom Bar
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildMobileBottomBar(BuildContext context) {
    if (_draftItems.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "${_draftItems.length} Item",
                    style: AppTextStyles.dmSans14w500.copyWith(fontSize: 13.0, color: _InvoiceColors.textGrey),
                  ),
                  Text(
                    _formatRp(_total),
                    style: AppTextStyles.dmSansBold.copyWith(fontSize: 18.0, color: _InvoiceColors.primaryBlack),
                  ),
                ],
              ),
            ),
            const Gap(16),
            ElevatedButton.icon(
              onPressed: () => _showMobileDraftSheet(context),
              icon: const Icon(Icons.receipt_long_rounded, size: 20, color: Colors.white),
              label: Text("Lihat Draf", style: AppTextStyles.dmSansBold),
              style: ElevatedButton.styleFrom(
                backgroundColor: _InvoiceColors.accentBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // SKELETON LOADER
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildFormSkeleton({required bool isLargeScreen}) {
    final margin = isLargeScreen ? 24.0 : 16.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(margin),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade200,
        highlightColor: Colors.grey.shade50,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Form Card Skeleton
            Container(
              padding: EdgeInsets.all(isLargeScreen ? 24 : 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Row(
                    children: [
                      Expanded(child: Container(height: 56, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)))),
                      const Gap(16),
                      Expanded(child: Container(height: 56, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)))),
                    ],
                  ),
                  const Gap(16),
                  Row(
                    children: [
                      Expanded(child: Container(height: 56, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)))),
                      const Gap(16),
                      Expanded(child: Container(height: 56, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)))),
                    ],
                  ),
                ],
              ),
            ),
            const Gap(24),
            // Title Skeleton
            Container(width: 200, height: 24, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6))),
            const Gap(12),
            // Search field
            Container(height: 50, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14))),
            const Gap(16),
            // Table Skeleton
            Container(height: 300, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20))),
          ],
        ),
      ),
    );
  }
}
