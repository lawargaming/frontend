import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:gap/gap.dart';
import 'package:shimmer/shimmer.dart';

// --- CORE ---
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';


// --- SERVICES ---
import 'package:produk_coba_coba/services/inventory_service.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/services/pajak_service.dart';
import 'package:produk_coba_coba/services/pelanggan_service.dart';


// --- MODELS ---
import 'package:produk_coba_coba/src/inventori/models/produk.dart';
import 'package:produk_coba_coba/src/akuntansi/models/penjualan.dart';
import 'package:produk_coba_coba/src/akuntansi/models/item_penjualan.dart';
import 'package:produk_coba_coba/src/modul_pelanggan/models/pelanggan.dart';
import 'package:produk_coba_coba/src/pajak/models/pajak.dart';

// --- WIDGETS ---
import 'package:produk_coba_coba/src/akuntansi/widgets/pelanggan_picker_dialog.dart';
import 'package:produk_coba_coba/src/invoice/screens/invoice_detail_screen.dart';

// =============================================================================
// CONSTANTS & COLOR PALETTE
// =============================================================================
class _C {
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

class _Cfg {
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
    required this.profile, required this.tenant, required this.pengguna,
  });
}

// =============================================================================
// DRAFT ITEM — wrapper lokal untuk cart invoice
// =============================================================================
class _DraftItem {
  final Produk produk;
  int qty;
  // Per-produk tax preview (dari API hitung pajak produk)
  HasilPajakProduk? taxPreview;
  bool taxLoading = false;
  _DraftItem({required this.produk, this.qty = 1});
  double get subtotal => (produk.hargaJual ?? 0) * qty;
  double get pajakProduk => (taxPreview?.totalPajak ?? 0) * qty;
  double get grandTotalItem => subtotal + pajakProduk;
}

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

  // --- Services ---
  final InventoryService _inventoryService = InventoryService();
  final AccountingService _accountingService = AccountingService();
  final PajakService _pajakService = PajakService();
  final PelangganService _pelangganService = PelangganService();

  // --- Data ---
  List<Produk> _produkList = [];
  bool _isLoading = true;
  String? _loadError;

  // --- Pelanggan ---
  Pelanggan? _selectedPelanggan;
  /// [PERF] Cache pelanggan — pre-loaded di initState, pass ke picker.
  List<Pelanggan> _pelangganCache = [];

  // --- Form ---
  late DateTime _tanggalInvoice;
  late DateTime _jatuhTempo;
  final TextEditingController _referensiCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _keteranganCtrl = TextEditingController();
  String _searchQuery = '';

  // --- Draft items ---
  final List<_DraftItem> _draftItems = [];
  VoidCallback? _bottomSheetSetState;

  // --- Pajak ---
  List<Pajak> _tenantPajak = [];
  bool _pajakLoading = true;

  // --- Terbitkan loading ---
  bool _isPublishing = false;
  /// Guard SINKRON — mencegah double/triple tap sebelum setState sempat rebuild
  bool _isTerbitkanRunning = false;

  // --- Memoized totals ---
  double _cachedSubtotal = 0;
  List<InvoiceTaxItem> _cachedTaxes = [];
  double _cachedTotalPajak = 0;
  double _cachedTotalPajakProduk = 0;
  double _cachedTotal = 0;
  bool _isHitungPajakRunning = false;

  // --- Format ---
  final _rpFmt = NumberFormat('#,##0', 'id_ID');
  String _formatRp(double value) => 'Rp ${_rpFmt.format(value)}';
  String _formatDate(DateTime d) => DateFormat('MM / dd / yyyy').format(d);

  // =========================================================================
  // LIFECYCLE
  // =========================================================================
  @override
  void initState() {
    super.initState();
    initializeDateFormatting('id_ID', null);
    _tanggalInvoice = DateTime.now();
    _jatuhTempo = DateTime.now().add(const Duration(days: 30));
    _loadData();
  }

  @override
  void dispose() {
    _referensiCtrl.dispose();
    _searchCtrl.dispose();
    _keteranganCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final tenantID = widget.args.tenant.id;
      // [PERF] Pre-load pelanggan bersamaan — tidak perlu fetch ulang saat picker dibuka.
      final results = await Future.wait([
        _inventoryService.getProduk(tenantID),
        _pajakService.getAll(tenantID),
        _pelangganService.getAllPelanggan(tenantID),
      ]);
      if (mounted) {
        setState(() {
          _produkList = results[0] as List<Produk>;
          _tenantPajak = (results[1] as List<Pajak>).where((p) => p.statusPajak).toList();
          _pelangganCache = results[2] as List<Pelanggan>;
          _pajakLoading = false;
          _isLoading = false;
          _recalculate();
        });
        Log.s('Invoice', 'Loaded ${_produkList.length} produk, ${_tenantPajak.length} pajak, ${_pelangganCache.length} pelanggan');
      }
    } catch (e) {
      Log.e('Invoice', 'Load data failed', error: e);
      if (mounted) setState(() { _loadError = e.toString(); _isLoading = false; _pajakLoading = false; });
    }
  }

  // =========================================================================
  // RECALCULATE (memoized pajak + hitung pajak per-produk)
  // =========================================================================
  void _recalculate() {
    _cachedSubtotal = _draftItems.fold(0.0, (sum, item) => sum + item.subtotal);
    _cachedTaxes.clear();

    // ── PAJAK PER PRODUK (hitung dulu sebelum pajak transaksi) ──
    _cachedTotalPajakProduk = _draftItems.fold(0.0, (sum, item) => sum + item.pajakProduk);

    // ── PAJAK PER TRANSAKSI ──
    // Base = subtotal + pajak per produk (sama seperti backend: totalHargaProduk)
    final totalHargaProduk = _cachedSubtotal + _cachedTotalPajakProduk;
    final perTransaksiTaxes = _tenantPajak.where((p) => p.tipePajak == false).toList();

    if (perTransaksiTaxes.isNotEmpty && totalHargaProduk > 0) {
      final sorted = List<Pajak>.from(perTransaksiTaxes)..sort((a, b) => a.prioritas.compareTo(b.prioritas));
      double runningBase = totalHargaProduk;
      for (final pajak in sorted) {
        double jumlah;
        if (pajak.modelPerhitungan == 1) {
          jumlah = runningBase - (runningBase / (1 + pajak.tarifPajak / 100));
        } else if (pajak.modelPerhitungan == 3) {
          jumlah = runningBase * (pajak.tarifPajak / 100);
          runningBase += jumlah;
        } else {
          jumlah = totalHargaProduk * (pajak.tarifPajak / 100);
        }
        _cachedTaxes.add(InvoiceTaxItem(namaPajak: pajak.namaPajak, tarif: pajak.tarifPajak, model: pajak.modelLabel, jumlah: jumlah.round()));
      }
    }

    _cachedTotalPajak = _cachedTaxes.fold(0.0, (sum, t) => sum + t.jumlah) + _cachedTotalPajakProduk;
    _cachedTotal = _cachedSubtotal + _cachedTotalPajak;
    // [PERF] Single summary log — 15+ debug lines removed
    Log.d('Invoice._recalculate', '📊 items=${_draftItems.length} sub=$_cachedSubtotal pjkProd=$_cachedTotalPajakProduk pjkTrx=${_cachedTaxes.fold(0.0, (s, t) => s + t.jumlah)} total=$_cachedTotal');

    // Trigger hitung pajak per-produk jika belum ada cache
    _runHitungPajakProduk();
  }

  /// Panggil API hitung pajak untuk setiap item yang belum punya taxPreview
  Future<void> _runHitungPajakProduk() async {
    if (_isHitungPajakRunning) return;
    _isHitungPajakRunning = true;

    final itemsPerluHitung = _draftItems.where((d) => d.taxPreview == null && d.produk.id != null && !d.taxLoading).toList();
    if (itemsPerluHitung.isEmpty) {
      _isHitungPajakRunning = false;
      return;
    }

    // [PERF] Single summary log instead of box art
    Log.d('Invoice._runHitungPajakProduk', '🔄 Hitung pajak untuk ${itemsPerluHitung.length} item');

    for (final item in itemsPerluHitung) {
      item.taxLoading = true;
    }

    try {
      final futures = itemsPerluHitung.map((d) async {
        try {
          final hargaSatuan = d.produk.hargaJual ?? 0;
          final result = await _pajakService.hitungPajakProduk(
            produkID: d.produk.id!,
            harga: hargaSatuan,
          );
          d.taxPreview = result;
          d.taxLoading = false;
          // [PERF] Compact log: 1 line per item
          Log.d('Invoice._runHitungPajakProduk', '  ✅ ${d.produk.namaProduk}: pajak=${result.totalPajak} (${result.rincian.length} rincian)');
        } catch (e) {
          d.taxLoading = false;
          Log.e('Invoice._runHitungPajakProduk', '❌ Gagal hitung pajak ${d.produk.namaProduk}: $e');
        }
      });

      await Future.wait(futures);

      // Recalculate SEMUA (termasuk pajak transaksi) dengan pajak produk yang baru
      // Tidak infinite loop karena _runHitungPajakProduk akan skip item yang sudah punya taxPreview
      if (mounted) {
        setState(() {
          _recalculate();
        });
      }
    } finally {
      _isHitungPajakRunning = false;
    }
  }

  double get _subtotal => _cachedSubtotal;
  List<InvoiceTaxItem> get _calculatedTaxes => _cachedTaxes;
  double get _totalPajak => _cachedTotalPajak;
  double get _totalPajakProduk => _cachedTotalPajakProduk;
  double get _total => _cachedTotal;

  // =========================================================================
  // ACTIONS: Tambah / Hapus / Update Item
  // =========================================================================
  void _addItem(Produk produk) {
    setState(() {
      final idx = _draftItems.indexWhere((d) => d.produk.id == produk.id);
      if (idx >= 0) {
        _draftItems[idx].qty++;
      } else {
        // Item baru — taxPreview null, akan di-fetch oleh _runHitungPajakProduk
        _draftItems.add(_DraftItem(produk: produk));
      }
      _recalculate();
    });
    _bottomSheetSetState?.call();
    HapticFeedback.lightImpact();
  }

  void _removeItem(int index) {
    setState(() { _draftItems.removeAt(index); _recalculate(); });
    _bottomSheetSetState?.call();
    HapticFeedback.lightImpact();
  }

  void _updateQty(int index, int delta) {
    setState(() {
      _draftItems[index].qty += delta;
      if (_draftItems[index].qty <= 0) _draftItems.removeAt(index);
      _recalculate();
    });
    _bottomSheetSetState?.call();
    HapticFeedback.selectionClick();
  }

  void _resetDraft() {
    setState(() { _draftItems.clear(); _recalculate(); });
    _bottomSheetSetState?.call();
    HapticFeedback.mediumImpact();
  }

  // =========================================================================
  // PELANGGAN PICKER
  // =========================================================================
  Future<void> _showPelangganPicker() async {
    final result = await PelangganPickerHelper.show(
      context, tenantID: widget.args.tenant.id,
      currentPelanggan: _selectedPelanggan,
      preloadedList: _pelangganCache, // [PERF] Pass cache → ZERO network delay
    );
    if (result is Pelanggan) {
      setState(() => _selectedPelanggan = result);
    } else if (result is PelangganClearSignal) {
      setState(() => _selectedPelanggan = null);
    }
  }

  // =========================================================================
  // TERBITKAN — kirim ke backend
  // =========================================================================
  Future<void> _terbitkan() async {
    // ─── GUARD SINKRON: blokir sebelum setState rebuild ──────────────────────
    if (_isTerbitkanRunning) {
      Log.w('Invoice', '_terbitkan() sudah berjalan, permintaan duplikat diabaikan.');
      return;
    }
    _isTerbitkanRunning = true;

    // ─── VALIDASI ─────────────────────────────────────────────────────────────
    if (_draftItems.isEmpty) {
      _isTerbitkanRunning = false;
      _showSnack('Tambahkan item terlebih dahulu!', _C.accentRed);
      return;
    }
    if (_selectedPelanggan == null || _selectedPelanggan?.id == null) {
      _isTerbitkanRunning = false;
      _showSnack('Pilih pelanggan terlebih dahulu.', _C.accentRed);
      return;
    }

    setState(() => _isPublishing = true);

    try {
      // Build items
      final items = _draftItems.map((d) => ItemPenjualan(
        produkID: d.produk.id!,
        namaProduk: d.produk.namaProduk,
        jumlah: d.qty,
        hargaJual: d.produk.hargaJual ?? 0,
        subTotal: d.subtotal,
        jumlahDiskon: 0,
      )).toList();

      // noReferensi: hanya kirim jika user isi (trim kosong = null = backend auto-gen)
      final noRef = _referensiCtrl.text.trim();

      // Build Penjualan
      final penjualan = Penjualan(
        tenantID: widget.args.tenant.id,
        pelangganID: _selectedPelanggan!.id,
        jenisTransaksi: 'INVOICE',
        jenisPenjualan: 'dine-in',
        tanggalTransaksi: _tanggalInvoice,
        jatuhTempo: _jatuhTempo,
        noReferensi: noRef.isNotEmpty ? noRef : null,
        keterangan: _keteranganCtrl.text.trim(),
        itemPenjualan: items,
        statusPenjualan: 'DRAFT',
      );

      Log.d('Invoice._terbitkan', '╔══════════════════════════════════════════╗');
      Log.d('Invoice._terbitkan', '║  MENGIRIM INVOICE KE BACKEND             ║');
      Log.d('Invoice._terbitkan', '╚══════════════════════════════════════════╝');
      Log.d('Invoice._terbitkan', '📤 Pelanggan: ${_selectedPelanggan!.namaPelanggan} (${_selectedPelanggan!.id})');
      Log.d('Invoice._terbitkan', '📤 Items: ${items.length}');
      for (final item in items) {
        Log.d('Invoice._terbitkan', '  🛒 ${item.namaProduk} × ${item.jumlah} @ ${item.hargaJual} = ${item.subTotal}');
      }
      Log.d('Invoice._terbitkan', '📤 Frontend Subtotal: $_cachedSubtotal');
      Log.d('Invoice._terbitkan', '📤 Frontend TotalPajak: $_cachedTotalPajak');
      Log.d('Invoice._terbitkan', '📤 Frontend GrandTotal: $_cachedTotal');
      Log.d('Invoice._terbitkan', '📤 Frontend Taxes: ${_cachedTaxes.length}');
      for (final t in _cachedTaxes) {
        Log.d('Invoice._terbitkan', '  💰 ${t.namaPajak} (${t.tarif}% ${t.model}) = Rp ${t.jumlah}');
      }
      Log.d('Invoice._terbitkan', '📤 Payload JSON keys: ${penjualan.toJson().keys.toList()}');

      final created = await _accountingService.createPenjualan(penjualan);

      Log.s('Invoice._terbitkan', '╔══════════════════════════════════════════╗');
      Log.s('Invoice._terbitkan', '║  RESPONSE DARI BACKEND                   ║');
      Log.s('Invoice._terbitkan', '╚══════════════════════════════════════════╝');
      Log.s('Invoice._terbitkan', '📥 ID: ${created.id}');
      Log.s('Invoice._terbitkan', '📥 NoReferensi: ${created.noReferensi}');
      Log.s('Invoice._terbitkan', '📥 StatusBayar: ${created.statusBayar}');
      Log.s('Invoice._terbitkan', '📥 TotalHargaProduk: ${created.totalHargaProduk}');
      Log.s('Invoice._terbitkan', '📥 JumlahDiskonTransaksi: ${created.jumlahDiskonTransaksi}');
      Log.s('Invoice._terbitkan', '📥 JumlahPajakTransaksi: ${created.jumlahPajakTransaksi}');
      Log.s('Invoice._terbitkan', '📥 TotalTagihan: ${created.totalTagihan}');
      Log.s('Invoice._terbitkan', '📥 TotalDibayar: ${created.totalDibayar}');
      Log.s('Invoice._terbitkan', '📥 SisaTagihan: ${created.sisaTagihan}');
      Log.s('Invoice._terbitkan', '📥 PajakTransaksi (dari backend): ${created.pajakTransaksi.length} entries');
      for (final t in created.pajakTransaksi) {
        Log.s('Invoice._terbitkan', '  💰 ${t['namaPajak']} (${t['tarifPajak']}%) = Rp ${t['jumlah']}  model=${t['model']}');
      }
      Log.s('Invoice._terbitkan', '📥 Items dari backend: ${created.itemPenjualan.length}');
      for (final ip in created.itemPenjualan) {
        Log.s('Invoice._terbitkan', '  🛒 ${ip.namaProduk} × ${ip.jumlah} | sub=${ip.subTotal} | diskon=${ip.jumlahDiskon} | pajak=${ip.jumlahPajak} | total=${ip.totalharga}');
      }

      if (mounted) {
        setState(() => _isPublishing = false);

        // Navigate ke detail
        final data = InvoiceData(
          id: created.id,
          pelanggan: _selectedPelanggan!.namaPelanggan,
          tanggalInvoice: _tanggalInvoice,
          jatuhTempo: _jatuhTempo,
          nomorReferensi: created.noReferensi ?? '',
          statusBayar: created.statusBayar,
          totalTagihan: created.totalTagihan,
          totalDibayar: created.totalDibayar,
          sisaTagihan: created.sisaTagihan,
          jumlahPajakTransaksi: created.jumlahPajakTransaksi,
          jumlahDiskonTransaksi: created.jumlahDiskonTransaksi,
          items: created.itemPenjualan.map((ip) => InvoiceLineItem(
            nama: ip.namaProduk,
            kategori: '',
            harga: ip.hargaJual.round(),
            qty: ip.jumlah,
            subtotalValue: ip.subTotal.round(),
            diskon: ip.jumlahDiskon.round(),
            pajak: ip.jumlahPajak.round(),
            totalHargaItem: ip.totalharga.round(),
          )).toList(),
          taxes: created.pajakTransaksi.isNotEmpty
              ? created.pajakTransaksi.map((t) => InvoiceTaxItem(
                  namaPajak: t['namaPajak']?.toString() ?? 'Pajak',
                  tarif: (t['tarifPajak'] is num) ? (t['tarifPajak'] as num).toDouble() : 0,
                  model: t['model']?.toString() ?? 'Eksklusif',
                  jumlah: (t['jumlah'] is num) ? (t['jumlah'] as num).round() : 0,
                )).toList()
              : _calculatedTaxes,
        );

        Log.d('Invoice._terbitkan', '🔀 Navigasi ke InvoiceDetailScreen dengan:');
        Log.d('Invoice._terbitkan', '   totalTagihan=${data.totalTagihan} | totalPajak=${data.totalPajak} | subtotal=${data.subtotal} | taxes=${data.taxes.length}');

        // Navigate ke detail (Gunakan pushReplacement agar form hilang dari stack dan pop mengarah ke Dashboard)
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(data: data)));
      }
    } catch (e) {
      Log.e('Invoice', 'Gagal terbitkan invoice', error: e);
      if (mounted) {
        setState(() => _isPublishing = false);
        _showSnack('Gagal: $e', _C.accentRed);
      }
    } finally {
      // Reset guard SELALU — apapun hasilnya (sukses, error, atau widget unmounted)
      _isTerbitkanRunning = false;
      if (mounted && _isPublishing) setState(() => _isPublishing = false);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: AppTextStyles.dmSansW600),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // =========================================================================
  // NAVIGATION
  // =========================================================================
  Future<void> _pickDate({required bool isInvoiceDate}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isInvoiceDate ? _tanggalInvoice : _jatuhTempo,
      firstDate: DateTime(2020), lastDate: DateTime(2030),
      locale: const Locale('id', 'ID'),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(colorScheme: const ColorScheme.light(
          primary: _C.accentBlue, onPrimary: Colors.white, onSurface: _C.primaryBlack,
        )),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isInvoiceDate) { _tanggalInvoice = picked; } else { _jatuhTempo = picked; }
      });
    }
  }

  // =========================================================================
  // BUILD
  // =========================================================================
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final isLarge = constraints.maxWidth >= _Cfg.tabletBreakpoint;

      return Scaffold(
        resizeToAvoidBottomInset: false,
        key: _scaffoldKey,
        backgroundColor: _C.bgScaffold,
        appBar: AppBar(
          backgroundColor: Colors.white, elevation: 0,
          leading: IconButton(
             icon: const Icon(Icons.arrow_back_rounded, color: _C.primaryBlack),
             onPressed: () => Navigator.pop(context),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Buat Invoice Baru", style: AppTextStyles.dmSansBold.copyWith(fontSize: 16.0, color: _C.primaryBlack)),
              if (isLarge) Text(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()), style: AppTextStyles.dmSans13.copyWith(color: _C.textGrey, fontSize: 13)),
            ]
          ),
          centerTitle: false,
          actions: [
            if (!isLarge) ...[
              Stack(alignment: Alignment.topRight, children: [
                IconButton(onPressed: () => _showMobileDraftSheet(context), icon: const Icon(Icons.receipt_long_rounded, color: _C.primaryBlack)),
                if (_draftItems.isNotEmpty)
                  Positioned(right: 6, top: 6, child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: _C.accentBlue, shape: BoxShape.circle),
                    child: Text('${_draftItems.length}', style: AppTextStyles.dmSans10w600.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                  )),
              ]),
              const Gap(8),
            ]
          ],
        ),
        body: _isLoading 
            ? _buildFormSkeleton(isLargeScreen: isLarge)
            : _loadError != null
                ? _buildErrorWidget()
                : (isLarge 
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: RepaintBoundary(child: _buildFormPanel(isLargeScreen: true))),
                          SizedBox(width: 340, child: RepaintBoundary(child: _buildDraftPanel(isLargeScreen: true))),
                        ],
                      )
                    : _buildFormPanel(isLargeScreen: false)
                  ),
        bottomNavigationBar: (!isLarge && !_isLoading && _loadError == null) ? _buildMobileBottomBar(context) : const SizedBox.shrink(),
      );
    });
  }

  Widget _buildErrorWidget() {
    return Center(child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.error_outline_rounded, size: 48, color: _C.accentRed),
        const Gap(16),
        Text('Gagal memuat data', style: AppTextStyles.dmSans18Bold.copyWith(color: _C.primaryBlack)),
        const Gap(8),
        Text(_loadError ?? '', style: AppTextStyles.dmSans14Color.copyWith(color: _C.textGrey), textAlign: TextAlign.center),
        const Gap(20),
        ElevatedButton.icon(
          onPressed: () { setState(() { _isLoading = true; _loadError = null; }); _loadData(); },
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Coba Lagi'),
          style: ElevatedButton.styleFrom(backgroundColor: _C.accentBlue, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        ),
      ]),
    ));
  }

  // ═══════════════════════════════════════════════════════════════════════
  // FORM PANEL
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildFormPanel({required bool isLargeScreen}) {
    final margin = isLargeScreen ? 24.0 : 16.0;
    final filteredProduk = _produkList.where((p) =>
        p.namaProduk.toLowerCase().contains(_searchQuery.toLowerCase())).toList();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: margin, vertical: margin),
      child: CustomScrollView(slivers: [
        SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // --- FORM CARD ---
          Container(
            padding: EdgeInsets.all(isLargeScreen ? 24 : 16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (isLargeScreen)
                Row(children: [
                  Expanded(child: _buildPelangganField()),
                  const Gap(16),
                  Expanded(child: _buildDateField("Tanggal Invoice", _tanggalInvoice, true, showBadge: true)),
                ])
              else ...[
                _buildPelangganField(),
                const Gap(14),
                _buildDateField("Tanggal Invoice", _tanggalInvoice, true, showBadge: true),
              ],
              const Gap(16),
              if (isLargeScreen)
                Row(children: [
                  Expanded(child: _buildDateField("Jatuh Tempo (Termin)", _jatuhTempo, false)),
                  const Gap(16),
                  Expanded(child: _buildReferensiField()),
                ])
              else ...[
                _buildDateField("Jatuh Tempo (Termin)", _jatuhTempo, false),
                const Gap(14),
                _buildReferensiField(),
              ],
              const Gap(16),
              _buildKeteranganField(),
            ]),
          ),
          const Gap(24),
          Text("Tambah Item Tagihan", style: AppTextStyles.dmSans18Bold.copyWith(color: _C.primaryBlack)),
          const Gap(12),

          // Search
          Container(
            decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _C.divider),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: "Cari produk berdasarkan nama...",
                hintStyle: AppTextStyles.dmSans14Color.copyWith(color: _C.textGrey),
                prefixIcon: const Icon(Icons.search_rounded, color: _C.textGrey, size: 20),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              style: AppTextStyles.dmSans14Color.copyWith(color: _C.primaryBlack),
            ),
          ),
          const Gap(16),
        ])),

        // --- PRODUK TABLE ---
        SliverToBoxAdapter(child: Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: Color(0xFFF8F9FD),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(children: [
                Expanded(flex: 3, child: Text("Nama Produk", style: _tableHeaderStyle)),
                Expanded(flex: 2, child: Text("Harga", style: _tableHeaderStyle, textAlign: TextAlign.right)),
                SizedBox(width: 60, child: Text("Aksi", style: _tableHeaderStyle, textAlign: TextAlign.center)),
              ]),
            ),
            ListView.builder(
              shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredProduk.length,
              itemBuilder: (_, i) => _buildProdukRow(filteredProduk[i]),
            ),
            if (filteredProduk.isEmpty)
              Padding(padding: const EdgeInsets.all(32),
                  child: Text("Tidak ada produk ditemukan", style: AppTextStyles.dmSansBold.copyWith(color: _C.textGrey, fontWeight: FontWeight.w400))),
          ]),
        )),
        SliverToBoxAdapter(child: Column(children: [
          const Gap(24),
          Text("* Gunakan kolom pencarian untuk menemukan nama produk lebih cepat.",
              style: AppTextStyles.dmSans12w600.copyWith(color: _C.textGrey, fontWeight: FontWeight.w400, fontStyle: FontStyle.italic)),
          if (!isLargeScreen) const Gap(100),
        ])),
      ]),
    );
  }

  TextStyle get _tableHeaderStyle => AppTextStyles.dmSansBold.copyWith(fontSize: 12.0, color: _C.textGrey, letterSpacing: 0.3);

  Widget _buildProdukRow(Produk produk) {
    final isInDraft = _draftItems.any((d) => d.produk.id == produk.id);
    return RepaintBoundary(child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: _C.divider)),
        color: isInDraft ? _C.accentBlue.withOpacity(0.03) : null,
      ),
      child: Row(children: [
        Expanded(flex: 3, child: Text(produk.namaProduk, style: AppTextStyles.dmSans14w500.copyWith(color: _C.primaryBlack))),
        Expanded(flex: 2, child: Text(_formatRp((produk.hargaJual ?? 0).toDouble()), textAlign: TextAlign.right, style: AppTextStyles.dmSans14Color.copyWith(color: _C.primaryBlack))),
        SizedBox(width: 60, child: Center(child: Material(
          color: isInDraft ? _C.accentGreen : _C.accentBlue,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: () => _addItem(produk),
            borderRadius: BorderRadius.circular(8),
            child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.add_rounded, color: Colors.white, size: 18)),
          ),
        ))),
      ]),
    ));
  }

  Widget _kategoriChip(String kategori) {
    Color c;
    switch (kategori.toLowerCase()) {
      case 'makanan': c = _C.accentBlue; break;
      case 'minuman': c = _C.accentGreen; break;
      case 'camilan': c = _C.accentOrange; break;
      default: c = _C.textGrey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(kategori, style: AppTextStyles.dmSans12w600.copyWith(color: c)),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // FORM FIELDS
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildPelangganField() {
    final hasPel = _selectedPelanggan != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text("Pilih Pelanggan", style: AppTextStyles.dmSans13w600.copyWith(color: _C.primaryBlack)),
      const Gap(8),
      InkWell(
        onTap: _showPelangganPicker,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(color: hasPel ? _C.accentBlue : _C.divider, width: hasPel ? 1.5 : 1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Icon(hasPel ? Icons.person_rounded : Icons.person_search_rounded, size: 20, color: hasPel ? _C.accentBlue : _C.textGrey),
            const Gap(10),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  hasPel ? _selectedPelanggan!.namaPelanggan : 'Ketuk untuk memilih pelanggan',
                  style: GoogleFonts.dmSans(
                    fontSize: 13, fontWeight: hasPel ? FontWeight.w600 : FontWeight.w400,
                    color: hasPel ? _C.primaryBlack : _C.textGrey,
                    fontStyle: hasPel ? FontStyle.normal : FontStyle.italic,
                  ),
                ),
                if (hasPel && _selectedPelanggan!.nomorHp != null)
                  Text(_selectedPelanggan!.nomorHp!, style: GoogleFonts.dmSans(fontSize: 11, color: _C.textGrey)),
              ],
            )),
            if (hasPel) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: _C.accentBlue.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                child: Text(_selectedPelanggan!.tipePelanggan ?? 'Umum', style: GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w700, color: _C.accentBlue)),
              ),
              const Gap(6),
            ],
            Icon(Icons.chevron_right_rounded, size: 18, color: _C.textGrey),
          ]),
        ),
      ),
    ]);
  }

  Widget _buildDateField(String label, DateTime date, bool isInvoiceDate, {bool showBadge = false}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(label, style: AppTextStyles.dmSans13w600.copyWith(color: _C.primaryBlack)),
        if (showBadge) ...[
          const Gap(8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: _C.accentRed.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
            child: Text("Bisa Mundur", style: AppTextStyles.dmSans10w600.copyWith(color: _C.accentRed, fontWeight: FontWeight.bold)),
          ),
        ],
      ]),
      const Gap(8),
      InkWell(
        onTap: () => _pickDate(isInvoiceDate: isInvoiceDate),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(border: Border.all(color: _C.divider), borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Expanded(child: Text(_formatDate(date), style: AppTextStyles.dmSans14Color.copyWith(color: _C.primaryBlack))),
            const Icon(Icons.calendar_today_rounded, size: 18, color: _C.textGrey),
          ]),
        ),
      ),
    ]);
  }

  Widget _buildReferensiField() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text("Nomor Referensi (PO)", style: AppTextStyles.dmSans13w600.copyWith(color: _C.primaryBlack)),
      const Gap(8),
      TextField(
        controller: _referensiCtrl,
        decoration: InputDecoration(
          hintText: "Opsional — auto dari backend",
          hintStyle: AppTextStyles.dmSans14Color.copyWith(color: _C.textGrey),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _C.divider)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _C.divider)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _C.accentBlue, width: 2)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
        style: AppTextStyles.dmSans14Color.copyWith(color: _C.primaryBlack),
      ),
    ]);
  }

  Widget _buildKeteranganField() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text("Keterangan (opsional)", style: AppTextStyles.dmSans13w600.copyWith(color: _C.primaryBlack)),
      const Gap(8),
      TextField(
        controller: _keteranganCtrl,
        maxLines: 2, minLines: 1,
        decoration: InputDecoration(
          hintText: "Catatan untuk pelanggan...",
          hintStyle: AppTextStyles.dmSans14Color.copyWith(color: _C.textGrey),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _C.divider)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _C.divider)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _C.accentBlue, width: 2)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
        style: AppTextStyles.dmSans14Color.copyWith(color: _C.primaryBlack),
      ),
    ]);
  }

  // ═══════════════════════════════════════════════════════════════════════
  // DRAFT PANEL
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildDraftPanel({required bool isLargeScreen, bool isModal = false}) {
    return Container(
      margin: isModal ? EdgeInsets.zero : const EdgeInsets.only(right: 24, top: 24, bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: isModal ? BorderRadius.zero : BorderRadius.circular(20),
        boxShadow: isModal ? null : [BoxShadow(color: const Color(0xFFE0E5F2).withOpacity(0.5), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(children: [
        // Header
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: _C.cardDark, borderRadius: isModal ? BorderRadius.zero : const BorderRadius.vertical(top: Radius.circular(20))),
          child: Row(children: [
            const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 20),
            const Gap(10),
            Text("Draf Invoice", style: AppTextStyles.dmSans16w600.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
          ]),
        ),

        // Customer line
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          color: _C.cardDarker,
          child: Row(children: [
            Text("Customer:", style: AppTextStyles.dmSans12w600.copyWith(color: Colors.white54, fontWeight: FontWeight.w400)),
            const Gap(8),
            Expanded(child: Text(
              _selectedPelanggan?.namaPelanggan ?? 'Belum dipilih',
              style: AppTextStyles.dmSans13.copyWith(
                color: _selectedPelanggan != null ? Colors.white : Colors.white38,
                fontWeight: FontWeight.bold,
                fontStyle: _selectedPelanggan != null ? FontStyle.normal : FontStyle.italic,
              ),
              textAlign: TextAlign.right, overflow: TextOverflow.ellipsis,
            )),
          ]),
        ),

        // Items
        if (isLargeScreen)
          Expanded(
            child: _draftItems.isEmpty
                ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.shopping_cart_outlined, size: 48, color: Colors.grey.shade300),
                    const Gap(12),
                    Text("Belum ada Item dipilih", style: AppTextStyles.dmSans14Color.copyWith(color: _C.textGrey)),
                  ]))
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _draftItems.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: _C.divider),
                    itemBuilder: (_, i) => _buildDraftItemRow(i),
                  ),
          )
        else
          _draftItems.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.shopping_cart_outlined, size: 48, color: Colors.grey.shade300),
                    const Gap(12),
                    Text("Belum ada Item dipilih", style: AppTextStyles.dmSans14Color.copyWith(color: _C.textGrey)),
                  ])),
                )
              : ListView.separated(
                  shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _draftItems.length,
                  separatorBuilder: (_, __) => Divider(height: 1, color: _C.divider),
                  itemBuilder: (_, i) => _buildDraftItemRow(i),
                ),

        // Footer
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
            border: Border(top: BorderSide(color: _C.divider)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _summaryRow("Subtotal", _formatRp(_subtotal)),
            const Gap(6),
            if (_pajakLoading)
              _summaryRow("Pajak", "Loading...")
            else ...[
              // Per-Transaksi taxes
              if (_calculatedTaxes.isNotEmpty)
                ..._calculatedTaxes.map((tax) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: _summaryRow("🏢 ${tax.namaPajak} (${tax.tarifLabel})", _formatRp(tax.jumlah.toDouble())),
                )),
              // Per-Produk tax total
              if (_totalPajakProduk > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: _summaryRow("📦 Pajak Per Produk", _formatRp(_totalPajakProduk)),
                ),
              if (_calculatedTaxes.isEmpty && _totalPajakProduk == 0)
                _summaryRow("Pajak", _formatRp(0)),
            ],
            const Gap(10),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text("Total", style: AppTextStyles.dmSans18Bold.copyWith(color: _C.primaryBlack)),
              Text(_formatRp(_total), style: AppTextStyles.dmSans18Bold.copyWith(color: _C.primaryBlack)),
            ]),
            const Gap(16),
            Row(children: [
              Expanded(child: OutlinedButton(
                onPressed: _resetDraft,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _C.primaryBlack, side: BorderSide(color: Colors.grey.shade300),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text("Reset", style: AppTextStyles.dmSansW600),
              )),
              const Gap(12),
              Expanded(flex: 2, child: ElevatedButton(
                onPressed: _isPublishing ? null : _terbitkan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.accentBlue, foregroundColor: Colors.white, elevation: 4,
                  shadowColor: _C.accentBlue.withOpacity(0.3),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isPublishing
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text("Terbitkan\n(Unpaid)", textAlign: TextAlign.center, style: AppTextStyles.dmSans13w600.copyWith(fontWeight: FontWeight.bold, height: 1.3)),
              )),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _buildDraftItemRow(int index) {
    final item = _draftItems[index];
    final hasTax = item.taxPreview != null && item.taxPreview!.totalPajak > 0;
    return RepaintBoundary(child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.produk.namaProduk, style: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.w600, color: _C.primaryBlack)),
              Text(_formatRp((item.produk.hargaJual ?? 0).toDouble()), style: AppTextStyles.dmSans12w600.copyWith(color: _C.textGrey, fontWeight: FontWeight.w400)),
            ])),
            Container(
              decoration: BoxDecoration(border: Border.all(color: _C.divider), borderRadius: BorderRadius.circular(8)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                InkWell(onTap: () => _updateQty(index, -1), child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.remove, size: 16, color: _C.accentRed))),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('${item.qty}', style: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.bold, color: _C.primaryBlack))),
                InkWell(onTap: () => _updateQty(index, 1), child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.add, size: 16, color: _C.accentGreen))),
              ]),
            ),
            const Gap(12),
            Text(_formatRp(item.subtotal), style: AppTextStyles.dmSans14w500.copyWith(fontWeight: FontWeight.bold, color: _C.primaryBlack)),
            const Gap(8),
            InkWell(onTap: () => _removeItem(index), child: const Icon(Icons.delete_outline_rounded, size: 18, color: _C.accentRed)),
          ]),
          // Per-item pajak badge
          if (item.taxLoading)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(children: [
                SizedBox(width: 10, height: 10, child: CircularProgressIndicator(strokeWidth: 1.5, color: _C.textGrey)),
                const Gap(6),
                Text('Menghitung pajak...', style: AppTextStyles.dmSans12w600.copyWith(color: _C.textGrey, fontWeight: FontWeight.w400, fontSize: 10)),
              ]),
            )
          else if (hasTax)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: item.taxPreview!.rincian.map((r) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F4FF),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFD0DBFF)),
                  ),
                  child: Text(
                    '${r.namaPajak} ${r.tarifPajak.toStringAsFixed(0)}% = ${_formatRp(r.jumlah * item.qty)}',
                    style: AppTextStyles.dmSans12w600.copyWith(color: const Color(0xFF4361EE), fontWeight: FontWeight.w600, fontSize: 9),
                  ),
                )).toList(),
              ),
            ),
        ],
      ),
    ));
  }

  Widget _summaryRow(String label, String value) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: AppTextStyles.dmSans13.copyWith(color: _C.textGrey)),
      Text(value, style: AppTextStyles.dmSans14.copyWith(fontSize: 13.0, color: _C.primaryBlack)),
    ]);
  }

  // ═══════════════════════════════════════════════════════════════════════
  // MOBILE BOTTOM SHEET & BAR
  // ═══════════════════════════════════════════════════════════════════════
  void _showMobileDraftSheet(BuildContext context) {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(builder: (ctx, setModalState) {
        _bottomSheetSetState = () { if (ctx.mounted) setModalState(() {}); };
        return DraggableScrollableSheet(
          initialChildSize: 0.85, maxChildSize: 0.95, minChildSize: 0.5,
          builder: (_, controller) => Container(
            decoration: const BoxDecoration(color: _C.cardDark, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
            child: Column(children: [
              const Gap(12),
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white54, borderRadius: BorderRadius.circular(2))),
              const Gap(12),
              Expanded(child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: _buildDraftPanel(isLargeScreen: true, isModal: true),
              )),
            ]),
          ),
        );
      }),
    ).whenComplete(() => _bottomSheetSetState = null);
  }

  Widget _buildMobileBottomBar(BuildContext context) {
    if (_draftItems.isEmpty) return const SizedBox.shrink();
    return RepaintBoundary(child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(color: Colors.white),
      child: SafeArea(child: Row(children: [
        Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("${_draftItems.length} Item", style: AppTextStyles.dmSans14w500.copyWith(fontSize: 13.0, color: _C.textGrey)),
          Text(_formatRp(_total), style: AppTextStyles.dmSansBold.copyWith(fontSize: 18.0, color: _C.primaryBlack)),
        ])),
        const Gap(16),
        ElevatedButton.icon(
          onPressed: () => _showMobileDraftSheet(context),
          icon: const Icon(Icons.receipt_long_rounded, size: 20, color: Colors.white),
          label: Text("Lihat Draf", style: AppTextStyles.dmSansBold),
          style: ElevatedButton.styleFrom(
            backgroundColor: _C.accentBlue, foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ])),
    ));
  }

  // ═══════════════════════════════════════════════════════════════════════
  // SKELETON
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildFormSkeleton({required bool isLargeScreen}) {
    final margin = isLargeScreen ? 24.0 : 16.0;
    return SingleChildScrollView(
      padding: EdgeInsets.all(margin),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade200, highlightColor: Colors.grey.shade50,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: EdgeInsets.all(isLargeScreen ? 24 : 16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Container(height: 56, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)))),
                const Gap(16),
                Expanded(child: Container(height: 56, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)))),
              ]),
              const Gap(16),
              Row(children: [
                Expanded(child: Container(height: 56, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)))),
                const Gap(16),
                Expanded(child: Container(height: 56, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)))),
              ]),
            ]),
          ),
          const Gap(24),
          Container(width: 200, height: 24, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6))),
          const Gap(12),
          Container(height: 50, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14))),
          const Gap(16),
          Container(height: 300, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20))),
        ]),
      ),
    );
  }
}
