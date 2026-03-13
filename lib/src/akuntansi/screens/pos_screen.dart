import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/services/inventory_service.dart';
import 'package:produk_coba_coba/services/auth_service.dart';
import 'package:produk_coba_coba/src/akuntansi/models/cart_item.dart';
import 'package:produk_coba_coba/src/akuntansi/models/penjualan.dart';
import 'package:produk_coba_coba/src/inventori/models/kategori.dart';
import 'package:produk_coba_coba/src/inventori/models/produk.dart';
import 'package:produk_coba_coba/src/inventori/models/bahan_baku.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/utils/unit_converter.dart';
import 'package:badges/badges.dart' as badges;
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:produk_coba_coba/src/akuntansi/models/item_penjualan.dart';
import 'package:produk_coba_coba/src/akuntansi/widgets/pelanggan_picker_dialog.dart';
import 'package:produk_coba_coba/src/modul_pelanggan/models/pelanggan.dart';
import 'package:produk_coba_coba/src/shared/widgets/navigation/master_sidebar.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/utils/logger.dart';

class PosScreen extends StatefulWidget {
  final Akun profile;
  final Tenant tenant;
  final Pengguna pengguna;

  const PosScreen({
    super.key,
    required this.profile,
    required this.tenant,
    required this.pengguna,
  });

  // Legacy helpers
  String get tenantID => tenant.id;
  String get penggunaID => pengguna.id ?? '';

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  // --- Services ---
  final InventoryService _inventoryService = InventoryService();
  final AccountingService _accountingService = AccountingService();
  final DateFormat _dateFormatter = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
  final NumberFormat _currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  // --- State Data ---
  late Future<bool> _loadDataFuture;
  List<Produk> _masterProdukList = [];
  List<Produk> _filteredProdukList = [];
  List<Kategori> _kategoriList = [];
  List<BahanBaku> _masterBahanBakuList = [];
  List<CartItem> _cart = [];

  // --- State UI & Filter ---
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedKategoriId;
  bool _isProcessingCheckout = false;
  double _totalCart = 0.0;
  String _currentDate = '';
  bool _isSidebarOpen = true;

  // ── Pelanggan State ──────────────────────────────────────────────────────
  Pelanggan? _selectedPelanggan;

// --- State Dialog Pembayaran ---
  String _orderType = 'Dine In';
  int _paymentMethodIndex = 0;
  final TextEditingController _cashInputController = TextEditingController();
  double _cashChange = 0.0;
  bool _isPaymentProcessing = false;  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      print('[Debug] PosScreen: initState() dipanggil.');
      print('[Debug] PosScreen: Menerima tenantID: ${widget.tenantID}, penggunaID: ${widget.penggunaID}');
    }
    // Muat semua data Kategori dan Produk saat layar pertama kali dibuka
    _loadDataFuture = _loadDependencies();
    _currentDate = _dateFormatter.format(DateTime.now());
    _searchController.addListener(_onSearchChanged);
  }
  @override
  void dispose() {
    // --- BARU: Hapus listener & controller ---
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    // --- AKHIR BARU ---
    super.dispose();
  }

  Future<bool> _loadDependencies({bool forceRefresh = false}) async {
    try {
      if (kDebugMode) print('[Debug] PosScreen: Memulai _loadDependencies()...');
      // Tampilkan loading di grid jika sedang refresh
      if (mounted) setState(() {});

      final kategoriFuture = _inventoryService.getKategori(widget.tenantID, forceRefresh: forceRefresh);
      final produkFuture = _inventoryService.getProduk(widget.tenantID, forceRefresh: forceRefresh);
      final bahanBakuFuture = _inventoryService.getBahanBaku(widget.tenantID, forceRefresh: forceRefresh);

      final results = await Future.wait([kategoriFuture, produkFuture, bahanBakuFuture]);

      if (mounted) {
        setState(() {
          _kategoriList = results[0] as List<Kategori>;
          _masterProdukList = results[1] as List<Produk>;
          _masterBahanBakuList = results[2] as List<BahanBaku>;
          _filteredProdukList = _masterProdukList; // Awalnya tampilkan semua
          if (kDebugMode) {
            print('[Debug] PosScreen: Dependensi berhasil dimuat.');
            print('[Debug] PosScreen: Total Kategori: ${_kategoriList.length}');
            print('[Debug] PosScreen: Total Produk: ${_masterProdukList.length}');
            print('[Debug] PosScreen: Total Bahan Baku: ${_masterBahanBakuList.length}');
          }
        });
      }
      return true;
    } catch (e) {
      if (kDebugMode) print('[Debug] PosScreen: Gagal memuat dependensi: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data: $e'), backgroundColor: Colors.red),
        );
      }
      return false; // Gagal load
    }
  }

  // --- LOGIKA KERANJANG (CART) ---

  void _addToCart(Produk produk) {
    HapticFeedback.lightImpact();

    final int maxStok = produk.stok ?? 0;
    if (maxStok <= 0) {
      if (kDebugMode) print('[Debug] PosScreen: Gagal tambah. Stok ${produk.namaProduk} habis.');
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stok ${produk.namaProduk} sudah habis.'), backgroundColor: Colors.red),
      );
      return;
    }

    final existingItemIndex = _cart.indexWhere((item) => item.produk.id == produk.id);
    int currentQtyInCart = 0;
    if (existingItemIndex != -1) {
      currentQtyInCart = _cart[existingItemIndex].quantity;
    }

    if (currentQtyInCart + 1 > maxStok) {
      if (kDebugMode) print('[Debug] PosScreen: Gagal tambah. Stok ${produk.namaProduk} tidak mencukupi (maks: $maxStok).');
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stok ${produk.namaProduk} tidak mencukupi (tersisa $maxStok).'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() {
      if (existingItemIndex != -1) {
        _cart[existingItemIndex].increment();
        if (kDebugMode) print('[Debug] PosScreen: Tambah kuantitas ${produk.namaProduk}.');
      } else {
        _cart.add(CartItem(produk: produk, quantity: 1));
        if (kDebugMode) print('[Debug] PosScreen: Tambah item baru ${produk.namaProduk}.');
      }
      _calculateTotal();
    });

    // Tampilkan snackbar konfirmasi di HP
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth <= 1200) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${produk.namaProduk} ditambahkan ke keranjang.'),
          duration: const Duration(seconds: 1),
          action: SnackBarAction(
            label: 'Lihat',
            onPressed: _openCartSheet,
          ),
        ),
      );
    }
  }

  void _updateCartItem(int index, bool increment, {StateSetter? setModalState}) {
    HapticFeedback.lightImpact();
    final item = _cart[index];

    if (increment) {
      final int maxStok = item.produk.stok ?? 0;
      if (item.quantity + 1 > maxStok) {
        if (kDebugMode) print('[Debug] PosScreen: Gagal tambah. Stok ${item.produk.namaProduk} tidak mencukupi (maks: $maxStok).');
        HapticFeedback.vibrate();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Stok ${item.produk.namaProduk} tidak mencukupi (tersisa $maxStok).'), backgroundColor: Colors.orange),
        );
        return;
      }
    }

    setState(() {
      if (increment) {
        item.increment();
      } else {
        if (item.decrement()) {
          if (kDebugMode) print('[Debug] PosScreen: Hapus item ${item.produk.namaProduk} dari keranjang.');
          _cart.removeAt(index);
        }
      }
      _calculateTotal();
    });

    // Update UI di dalam modal (jika ada)
    setModalState?.call(() {});
  }

  void _calculateTotal() {
    double total = 0.0;
    for (var item in _cart) {
      total += item.subtotal;
    }
    if (kDebugMode) print('[Debug] PosScreen: Menghitung ulang total: $total');
    setState(() {
      _totalCart = total;
    });
  }

  void _resetCart({StateSetter? setModalState}) {
    HapticFeedback.mediumImpact();
    setState(() {
      _cart.clear();
      _totalCart = 0.0;
      _selectedPelanggan = null; // reset pelanggan juga saat cart direset
    });
    setModalState?.call((){});
    if (kDebugMode) print('[Debug] PosScreen: Keranjang dan pelanggan direset.');
  }

  // --- LOGIKA FILTER ---

  void _filterProduk(String? kategoriId) {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedKategoriId = kategoriId;
      if (kategoriId == null) {
        _filteredProdukList = _masterProdukList;
        if (kDebugMode) print('[Debug] PosScreen: Filter direset (tampilkan semua).');
      } else {
        _filteredProdukList = _masterProdukList
            .where((p) => p.kategoriID == kategoriId)
            .toList();
        if (kDebugMode) print('[Debug] PosScreen: Filter berdasarkan kategori ID: $kategoriId. Ditemukan ${_filteredProdukList.length} produk.');
      }
      _updateFilteredList(); // Panggil filter utama
    });
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    // Cek jika query benar-benar berubah
    if (query != _searchQuery) {
      if (kDebugMode) print('[Debug] PosScreen: Search query changed: $query');
      setState(() {
        _searchQuery = query;
        _updateFilteredList(); // Panggil filter utama
      });
    }
  }

  // --- FUNGSI UTAMA BARU UNTUK FILTER ---
  // Satu fungsi yang menangani filter Kategori DAN Search
  void _updateFilteredList() {
    if (kDebugMode) {
      print('[Debug] PosScreen: Memperbarui filter list. Kategori: $_selectedKategoriId, Search: $_searchQuery');
    }

    List<Produk> tempList = _masterProdukList;

    // 1. Filter berdasarkan Kategori (jika ada)
    if (_selectedKategoriId != null) {
      tempList = tempList.where((p) => p.kategoriID == _selectedKategoriId).toList();
    }

    // 2. Filter berdasarkan Pencarian (jika ada)
    if (_searchQuery.isNotEmpty) {
      tempList = tempList
          .where((p) =>
          p.namaProduk.toLowerCase().contains(_searchQuery))
          .toList();
    }

    // 3. Update UI
    setState(() {
      _filteredProdukList = tempList;
      if (kDebugMode) print('[Debug] PosScreen: Filter selesai. Menampilkan ${_filteredProdukList.length} produk.');
    });
  }
  // --- AKHIR FUNGSI UTAMA BARU ---

  // ─── PELANGGAN PICKER ────────────────────────────────────────────────────
  Future<void> _showPelangganPicker() async {
    HapticFeedback.lightImpact();
    if (kDebugMode) Log.i('PosScreen', 'Membuka PelangganPickerDialog...');

    final result = await PelangganPickerHelper.show(
      context,
      tenantID: widget.tenantID,
      currentPelanggan: _selectedPelanggan,
    );

    if (!mounted) return;

    if (result is Pelanggan) {
      setState(() => _selectedPelanggan = result);
      Log.s('PosScreen', 'Pelanggan dipilih: ${result.namaPelanggan} (ID: ${result.id})');
    } else if (result is PelangganClearSignal) {
      setState(() => _selectedPelanggan = null);
      Log.i('PosScreen', 'Pelanggan dihapus dari sesi POS.');
    }
    // null → dialog ditutup tanpa aksi, tidak perlu setState
  }

  // ─── PELANGGAN INDICATOR WIDGET ──────────────────────────────────────────
  Widget _buildPelangganIndicator() {
    final bool hasPelanggan = _selectedPelanggan != null;

    if (hasPelanggan) {
      // Mode: pelanggan sudah terpilih – tampilkan nama + tombol ganti
      return GestureDetector(
        onTap: _showPelangganPicker,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF4318FF).withOpacity(0.06),
            border: Border.all(color: const Color(0xFF4318FF).withOpacity(0.3)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFF4318FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  _selectedPelanggan!.namaPelanggan.isNotEmpty
                      ? _selectedPelanggan!.namaPelanggan[0].toUpperCase()
                      : '?',
                  style: GoogleFonts.dmSans(
                    color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _selectedPelanggan!.namaPelanggan,
                      style: GoogleFonts.dmSans(
                        fontSize: 12, fontWeight: FontWeight.w700,
                        color: const Color(0xFF1B254B),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      _selectedPelanggan!.nomorHp ?? _selectedPelanggan!.tipePelanggan,
                      style: GoogleFonts.dmSans(fontSize: 10, color: const Color(0xFFA3AED0)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.edit_rounded, color: Color(0xFF4318FF), size: 14),
            ],
          ),
        ),
      );
    }

    // Mode: belum ada pelanggan – tampilkan tombol Cari/Tambah
    return ElevatedButton.icon(
      onPressed: _showPelangganPicker,
      icon: const Icon(Icons.person_search_rounded, size: 16),
      label: const Text('Cari / Tambah Pelanggan'),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1B254B),
        elevation: 0,
        side: const BorderSide(color: Color(0xFFE9EDF7), width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 13),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  // --- LOGIKA CHECKOUT ---

  // [REVISI TOTAL] Dialog Pembayaran Modern (Dummy Logic)
  // [REVISI] Dialog Pembayaran dengan Auto-Fill Nominal
  void _showPaymentDialog({StateSetter? setModalState, double? initialCashAmount}) {
    if (_cart.isEmpty) return;

    // 1. Hitung Total Akhir
    final double pajak = _totalCart * 0.11;
    final double totalFinal = _totalCart + pajak;

    // 2. Reset & Setup State Awal
    _paymentMethodIndex = 0;
    _isPaymentProcessing = false;

    // [LOGIKA BARU] Cek apakah ada nominal dari shortcut
    if (initialCashAmount != null) {
      // Isi text field otomatis
      _cashInputController.text = initialCashAmount.toInt().toString();
      // Hitung kembalian langsung
      _cashChange = initialCashAmount - totalFinal;
    } else {
      // Jika tombol bayar biasa, kosongkan
      _cashInputController.clear();
      _cashChange = 0.0; // Atau bisa diset -totalFinal
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              backgroundColor: Colors.white,
              insetPadding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // --- HEADER ---
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("Pembayaran", style: AppTextStyles.heading3.copyWith(fontSize: 20)),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(context),
                            )
                          ],
                        ),
                      ),
                      const Divider(height: 1),

                      // --- BODY ---
                      Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          children: [
                            // Toggle Dine In / Takeaway
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(12)),
                              child: Row(
                                children: [
                                  _buildOrderTypeButton("Dine In", _orderType == 'Dine In', () => setStateDialog(() => _orderType = 'Dine In')),
                                  _buildOrderTypeButton("Takeaway", _orderType == 'Takeaway', () => setStateDialog(() => _orderType = 'Takeaway')),
                                ],
                              ),
                            ),
                            const SizedBox(height: 32),

                            // Total Tagihan
                            Text("Total Tagihan", style: AppTextStyles.poppinsGrey11.copyWith(color: Colors.grey[600])),
                            const SizedBox(height: 4),
                            Text(
                              _currencyFormatter.format(totalFinal),
                              style: AppTextStyles.heading1.copyWith(fontSize: 32, color: Colors.black),
                            ),
                            const SizedBox(height: 32),

                            // Tab Pembayaran
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _buildPaymentTab(0, "TUNAI", setStateDialog),
                                _buildPaymentTab(1, "QRIS", setStateDialog),
                                _buildPaymentTab(2, "KARTU", setStateDialog),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                                margin: EdgeInsets.only(left: (_paymentMethodIndex * (MediaQuery.sizeOf(context).width < 500 ? 100.0 : 130.0)) + 20),
                                width: 80, height: 3, color: Colors.black,
                              ),
                            ),
                            const Divider(height: 1),
                            const SizedBox(height: 24),

                            // Konten Dinamis
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              child: _buildPaymentContent(totalFinal, setStateDialog, ctx),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
// Tombol Toggle Dine In / Takeaway
  Widget _buildOrderTypeButton(String label, bool isActive, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF333333) : Colors.transparent, // Warna gelap aktif
            borderRadius: BorderRadius.circular(10),
            boxShadow: isActive ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)] : [],
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              color: isActive ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  // Tab Menu (Tunai, QRIS, Kartu)
  Widget _buildPaymentTab(int index, String label, StateSetter setStateDialog) {
    final bool isActive = _paymentMethodIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => setStateDialog(() => _paymentMethodIndex = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: isActive ? Colors.black : Colors.grey[400],
              fontSize: 12, // Kecil tapi tebal
            ),
          ),
        ),
      ),
    );
  }

  // Konten Dinamis (Tunai vs QRIS vs EDC)
  Widget _buildPaymentContent(double totalFinal, StateSetter setStateDialog, BuildContext dialogContext) {
    // --- KONTEN TUNAI ---
    if (_paymentMethodIndex == 0) {
      return Column(
        key: const ValueKey(0),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Align(alignment: Alignment.centerLeft, child: Text("Uang Diterima (Rp)")),
          const SizedBox(height: 8),
          TextField(
            controller: _cashInputController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly], // Perlu formatter uang jika ada
            decoration: InputDecoration(
              filled: true, fillColor: Colors.grey[100],
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
            onChanged: (val) {
              double received = double.tryParse(val) ?? 0;
              setStateDialog(() {
                _cashChange = received - totalFinal;
              });
            },
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(12)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Kembalian:", style: AppTextStyles.w600_13),
                Text(
                  _cashChange >= 0 ? _currencyFormatter.format(_cashChange) : "-",
                  style: AppTextStyles.heading4.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isPaymentProcessing ? null : () => _executePaymentDummy(dialogContext, "Tunai"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isPaymentProcessing
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Selesaikan Pembayaran (TUNAI)"),
            ),
          ),
        ],
      );
    }

    // --- KONTEN QRIS ---
    if (_paymentMethodIndex == 1) {
      return Column(
        key: const ValueKey(1),
        children: [
          Container(
            width: 200, height: 200,
            decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(16)),
            child: _isPaymentProcessing
                ? const Center(child: CircularProgressIndicator())
                : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.qr_code_scanner, size: 64, color: Colors.grey),
                const SizedBox(height: 8),
                Text("Scan QRIS", style: AppTextStyles.bold13.copyWith(color: Colors.grey[600]))
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _isPaymentProcessing ? "Menunggu konfirmasi..." : "Silahkan Scan QRIS",
            style: AppTextStyles.poppinsGrey11.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isPaymentProcessing ? null : () => _simulateAsyncPayment(setStateDialog, dialogContext, "QRIS"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text("Buat QRIS (XENDIT)"),
            ),
          ),
        ],
      );
    }

    // --- KONTEN KARTU (EDC) ---
    return Column(
      key: const ValueKey(2),
      children: [
        Icon(Icons.credit_card, size: 80, color: Colors.grey[400]),
        const SizedBox(height: 16),
        Text(
          "Silakan proses di mesin EDC",
          style: AppTextStyles.poppinsGrey11.copyWith(color: Colors.grey[600]),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _isPaymentProcessing ? null : () => _simulateAsyncPayment(setStateDialog, dialogContext, "EDC"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _isPaymentProcessing
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text("Tandai Lunas (EDC)"),
          ),
        ),
      ],
    );
  }
  // Helper kecil untuk baris rincian di dialog


  Future<void> _processCheckout({StateSetter? setModalState}) async {
    if (kDebugMode) print('[Debug] PosScreen: Memulai _processCheckout...');
    setState(() => _isProcessingCheckout = true);
    setModalState?.call(() {});

    try {
      // --- 1. HITUNG TOTAL FINAL ---
      final double pajak = _totalCart * 0.11;
      final double totalFinal = _totalCart + pajak;

      // --- 2. SIAPKAN ITEM PENJUALAN ---
      // Pastikan import model ItemPenjualan sudah ada
      final List<ItemPenjualan> itemPenjualanList = _cart.map((cartItem) {
        final double hargaJual = cartItem.produk.hargaJual ?? 0.0;
        final double sub = cartItem.subtotal;

        return ItemPenjualan(
            produkID: cartItem.produk.id!,
            namaProduk: cartItem.produk.namaProduk,
            jumlah: cartItem.quantity,
            hargaJual: hargaJual,
            subTotal: sub,
            jumlahDiskon: 0,
            sesiBookingID: null,
        );
      }).toList();

      // --- 3. VALIDASI PELANGGAN (wajib dari backend) ---
      if (_selectedPelanggan == null || (_selectedPelanggan?.id == null)) {
        Log.w('PosScreen', 'Checkout dibatalkan: pelangganID wajib diisi.');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.person_off_rounded, color: Colors.white),
                  SizedBox(width: 10),
                  Expanded(child: Text('Pilih pelanggan terlebih dahulu sebelum melanjutkan pembayaran.')),
                ],
              ),
              backgroundColor: const Color(0xFFEE5D50),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              action: SnackBarAction(
                label: 'Pilih',
                textColor: Colors.white,
                onPressed: _showPelangganPicker,
              ),
            ),
          );
        }
        setState(() => _isProcessingCheckout = false);
        setModalState?.call(() {});
        return;
      }

      // --- 4. BUAT OBJEK PENJUALAN ---
      final now = DateTime.now();
      final newPenjualan = Penjualan(
        tanggalTransaksi: now,
        jenisTransaksi: 'POS',
        jenisPenjualan: _orderType == 'Dine In' ? 'dine-in' : 'takeaway',
        totalDibayar: totalFinal,
        pelangganID: _selectedPelanggan!.id,
        itemPenjualan: itemPenjualanList,
        tenantID: widget.tenantID,
        statusPenjualan: 'FINAL',
        statusBayar: 'PAID',
        sisaTagihan: 0,
      );

      if (kDebugMode) {
        Log.d('PosScreen', 'Payload penjualan: pelangganID=${newPenjualan.pelangganID}, jenisTransaksi=${newPenjualan.jenisTransaksi}, tanggal=${newPenjualan.tanggalTransaksi}');
      }

      // --- 4. KIRIM KE BACKEND ---
      await _accountingService.createPenjualan(newPenjualan);

      // --- 5. ALGORITMA POTONG STOK (FRONTEND AUTO-DEDUCTION) ---
      List<Future<void>> updateStokFutures = [];

      for (var cartItem in _cart) {
        final produkAsli = _masterProdukList.firstWhere((p) => p.id == cartItem.produk.id);
        
        // Cek apakah produk ini memiliki RESEP (Makanan/Minuman Rakitan)
        if (produkAsli.resep.isNotEmpty) {
          if (kDebugMode) print('[Debug] PosScreen: Memotong Bahan Baku untuk HPP ${produkAsli.namaProduk}');
          
          for (var resepItem in produkAsli.resep) {
            try {
              final bahanBakuAsli = _masterBahanBakuList.firstWhere((b) => b.id == resepItem.bahanBakuID);
              
              // 1. Konversi kebutuhan orderan ke Unit Dasar (gram / ml)
              final double qtyTerjual = cartItem.quantity.toDouble();
              final double kebutuhan1PorsiBaseUnit = UnitConverter.toBaseUnit(resepItem.jumlah.toDouble(), resepItem.satuan);
              final double kebutuhanTotalBaseUnit = kebutuhan1PorsiBaseUnit * qtyTerjual;

              // 2. Konversi stok gudang saat ini ke Unit Dasar (gram / ml)
              final double stokSaatIniBaseUnit = UnitConverter.toBaseUnit(bahanBakuAsli.stok.toDouble(), bahanBakuAsli.satuan);

              // 3. Kalkulasi sisa
              double sisaStokBaseUnit = stokSaatIniBaseUnit - kebutuhanTotalBaseUnit;
              if (sisaStokBaseUnit < 0) sisaStokBaseUnit = 0;

              // 4. Kembalikan ke format Satuan Asli Gudang (Kg / Liter / pcs)
              double stokAkhirGudang = sisaStokBaseUnit;
              final String unitAkhir = bahanBakuAsli.satuan.toLowerCase();
              if (unitAkhir == 'kg' || unitAkhir == 'liter') {
                stokAkhirGudang = sisaStokBaseUnit / 1000;
              }

              // 5. Build BahanBaku baru dengan stok final 
              // Catatan: Karena backend minta INT, kita membulatkan sisa stok ke bawah
              final Map<String, dynamic> bbJson = bahanBakuAsli.toJson();
              bbJson['stok'] = stokAkhirGudang.floor();

              final BahanBaku bahanUpdate = BahanBaku.fromJson(bbJson);
              updateStokFutures.add(_inventoryService.updateBahanBaku(bahanUpdate));
            } catch (e) {
              if (kDebugMode) print('[Debug] PosScreen: Error potong resep: $e');
            }
          }
        } 
        // Jika tidak punya resep, potong stok produk langsung (Barang Jadi)
        else {
          final int stokBaru = (produkAsli.stok ?? 0) - cartItem.quantity;
          final int stokFinal = stokBaru < 0 ? 0 : stokBaru;

          final Map<String, dynamic> produkJson = produkAsli.toJson();
          produkJson['stok'] = stokFinal;

          if (produkJson['tenantID'] == null) {
            produkJson['tenantID'] = widget.tenantID;
          }

          final Produk produkUpdate = Produk.fromJson(produkJson);
          updateStokFutures.add(_inventoryService.updateProduk(produkUpdate));
        }
      }

      await Future.wait(updateStokFutures);
      if (kDebugMode) print('[Debug] PosScreen: Stok berhasil diupdate.');

      // --- 6. BERSIHKAN CART, PELANGGAN & REFRESH ---
      if (mounted) {
        setState(() {
          _cart.clear();
          _selectedPelanggan = null; // reset pelanggan setelah transaksi sukses
          _calculateTotal();
        });
        _loadDataFuture = _loadDependencies(forceRefresh: true);
      }

    } catch (e) {
      if (kDebugMode) print('[Debug] PosScreen: GAGAL checkout: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isProcessingCheckout = false);
      setModalState?.call(() {});
    }
  }

  // --- FUNGSI UNTUK MEMBUKA KERANJANG DI HP ---
  void _openCartSheet() {
    if (kDebugMode) print('[Debug] PosScreen: Membuka keranjang di bottom sheet.');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent, // Untuk membuat radius border
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          expand: false,
          builder: (BuildContext context, ScrollController scrollController) {
            return Container(
              decoration: BoxDecoration(
                  color: const Color(0xFF212529), // Samakan dengan warna Cart Background
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    height: 50,
                    alignment: Alignment.center,
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Expanded(
                    child: StatefulBuilder(
                      builder: (BuildContext context, StateSetter setModalState) {
                        return _buildCartWidget(setModalState: setModalState);
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // --- BAGIAN UI (WIDGET BUILD) ---

  // --- SIDEBAR NAVIGATION ---
  void _sidebarNavigateTo(String routeName) {
    SidebarNavigationHelper.navigateTo(
      context: context,
      routeName: routeName,
      currentRoute: '/pos',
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

  // Custom onComingSoon dihilangkan agar menggunakan AppOverlayDialog global dari MasterSidebar

  @override
  Widget build(BuildContext context) {


    return LayoutBuilder(
      builder: (context, outerConstraints) {
        final isLargeScreen = outerConstraints.maxWidth >= 800;

        final sidebar = MasterSidebar(
          tenant: widget.tenant,
          pengguna: widget.pengguna,
          activeMenu: SidebarMenu.pos,
          onNavigate: _sidebarNavigateTo,
          onLogout: _handleLogout,
          isCompact: isLargeScreen,
        );

        // ─── DESKTOP (with sidebar) ───
        if (isLargeScreen) {
          return Scaffold(
            resizeToAvoidBottomInset: false,
            key: _scaffoldKey,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // [PERF] RepaintBoundary: sidebar statis, tidak perlu repaint
                // saat grid produk di-scroll atau cart berubah.
                RepaintBoundary(
                  child: AnimatedContainer(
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
                ),
                Expanded(
                  child: Column(
                    children: [
                      // Desktop Header
                      AppBar(
                        leading: IconButton(
                          icon: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              _isSidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded,
                              key: ValueKey(_isSidebarOpen),
                            ),
                          ),
                          tooltip: 'Toggle Sidebar',
                          onPressed: () => setState(() => _isSidebarOpen = !_isSidebarOpen),
                        ),
                        title: Text(_currentDate, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                        centerTitle: false,
                        elevation: 1.0,
                        actions: [
                          badges.Badge(
                            position: badges.BadgePosition.topEnd(top: 10, end: 10),
                            badgeContent: null,
                            showBadge: true,
                            child: IconButton(
                              icon: const Icon(Icons.notifications_none, size: 28),
                              onPressed: () {},
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                      Expanded(
                        child: _buildPosBody(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            floatingActionButton: const SizedBox.shrink(),
          );
        }

        // ─── MOBILE (with drawer) ───
        return Scaffold(
          key: _scaffoldKey,
          appBar: AppBar(
            title: Text(_currentDate, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            centerTitle: false,
            elevation: 1.0,
            actions: [
              // ── Pelanggan icon di AppBar HP ──
              Tooltip(
                message: _selectedPelanggan != null
                    ? _selectedPelanggan!.namaPelanggan
                    : 'Cari / Tambah Pelanggan',
                child: InkWell(
                  onTap: _showPelangganPicker,
                  borderRadius: BorderRadius.circular(24),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    child: _selectedPelanggan != null
                        ? Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 34, height: 34,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4318FF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  _selectedPelanggan!.namaPelanggan.isNotEmpty
                                      ? _selectedPelanggan!.namaPelanggan[0].toUpperCase()
                                      : '?',
                                  style: GoogleFonts.dmSans(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              // Titik hijau tanda terpilih
                              Positioned(
                                right: 0, top: 0,
                                child: Container(
                                  width: 9, height: 9,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF05CD99),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 1.5),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : const Icon(Icons.person_search_rounded, size: 26),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              badges.Badge(
                position: badges.BadgePosition.topEnd(top: 10, end: 10),
                badgeContent: null,
                showBadge: true,
                child: IconButton(
                  icon: const Icon(Icons.notifications_none, size: 28),
                  onPressed: () {},
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          drawer: Drawer(width: outerConstraints.maxWidth * 0.85, child: sidebar),
          body: _buildPosBody(),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _openCartSheet,
            icon: badges.Badge(
              badgeContent: Text(_cart.length.toString(), style: const TextStyle(color: Colors.white, fontSize: 12)),
              showBadge: _cart.isNotEmpty,
              badgeStyle: badges.BadgeStyle(
                badgeColor: Theme.of(context).colorScheme.error,
                padding: const EdgeInsets.all(6),
              ),
              child: const Icon(Icons.shopping_cart_outlined, color: Colors.white),
            ),
            label: Text(
              _totalCart > 0 ? _currencyFormatter.format(_totalCart) : 'Keranjang',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
          ),
        );
      },
    );
  }

  Widget _buildPosBody() {
    return FutureBuilder<bool>(
      future: _loadDataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _PosSkeleton();
        }
        if (snapshot.hasError || snapshot.data == false) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Gagal memuat data.'),
                ElevatedButton(
                  onPressed: () => setState(() => _loadDataFuture = _loadDependencies()),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth > 1200) {
              return _buildWideLayout();
            } else {
              return _buildNarrowLayout();
            }
          },
        );
      },
    );
  }

  // Layout untuk HP (Narrow)
  Widget _buildNarrowLayout() {

    return Column(
      children: [
        // [PERF] RepaintBoundary: pelanggan bar statis kecuali saat pelanggan berubah
        RepaintBoundary(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Colors.grey[200]!, width: 1)),
            ),
            child: Row(
              children: [
                const Icon(Icons.person_outline_rounded, size: 16, color: Color(0xFFA3AED0)),
                const SizedBox(width: 8),
                Expanded(child: _buildPelangganIndicator()),
              ],
            ),
          ),
        ),
        // [PERF] RepaintBoundary: header & kategori filter
        RepaintBoundary(child: _buildHeaderToggles()),
        RepaintBoundary(child: _buildCategoryFilter()),
        // Grid produk = area scroll utama, tidak perlu boundary (sudah ListView)
        Expanded(child: _buildProductGrid()),
      ],
    );
  }

  // Layout untuk Tablet/Web (Wide)
  Widget _buildWideLayout() {

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // [PERF] RepaintBoundary: area produk (scroll) terisolasi dari cart
        Expanded(
          flex: 6,
          child: RepaintBoundary(
            child: Column(
              children: [
                RepaintBoundary(child: _buildHeaderToggles()),
                RepaintBoundary(child: _buildCategoryFilter()),
                Expanded(child: _buildProductGrid()),
              ],
            ),
          ),
        ),
        VerticalDivider(width: 1, thickness: 1, color: Colors.grey[300]),
        // [PERF] RepaintBoundary: cart terisolasi dari grid produk
        Expanded(
          flex: 4,
          child: RepaintBoundary(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(bottom: BorderSide(color: Colors.grey[200]!, width: 1)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(child: _buildPelangganIndicator()),
                    ],
                  ),
                ),
                Expanded(child: _buildCartWidget(setModalState: null)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Widget "Menu FnB", "Booking Venue", dan "Search Bar"
  Widget _buildHeaderToggles() {

    final theme = Theme.of(context);
    final bool isNarrow = MediaQuery.sizeOf(context).width <= 700;

    // Definisikan search bar sebagai widget terpisah
    Widget searchBarWidget = TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Cari nama produk...',
        prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
        filled: true,
        fillColor: theme.colorScheme.background,
        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
        border: OutlineInputBorder( // Pastikan border konsisten
          borderRadius: BorderRadius.circular(10.0),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.0),
          borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
        ),
      ),
      onSubmitted: (query) => _onSearchChanged(),
    );

    // Definisikan tombol-tombol
    Widget buttonRow = Row(
      mainAxisSize: MainAxisSize.min, // Hanya ambil ruang yang diperlukan tombol
      children: [
        ElevatedButton.icon(
          icon: const Icon(Icons.fastfood_outlined, size: 18),
          label: const Text('Menu FnB'),
          onPressed: () {
            if (kDebugMode) print('[Debug] PosScreen: Tombol "Menu FnB" ditekan.');
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
            textStyle: AppTextStyles.w600_13,
          ),
        ),
        const SizedBox(width: 12),
        ElevatedButton.icon(
          icon: Image.asset('assets/Frame 1.png', width: 20, height: 20, color: theme.colorScheme.secondary),
          label: const Text('Booking Venue'),
          onPressed: () {
            HapticFeedback.mediumImpact();
            if (kDebugMode) print('[Debug] PosScreen: Tombol "Booking Venue" ditekan.');
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Fitur Dalam Perbaikan'),
                content: const Text('Fitur "Booking Venue" sedang dalam tahap pengembangan.'),
                actions: [
                  TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK'))
                ],
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.secondary.withOpacity(0.1),
            foregroundColor: theme.colorScheme.secondary,
            elevation: 0,
            textStyle: AppTextStyles.w600_13,
          ),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
          color: theme.cardColor,
          border: Border(bottom: BorderSide(color: Colors.grey[200]!))),
      child: isNarrow
      // --- LAYOUT HP (VERTICAL) ---
          ? Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          buttonRow,
          const SizedBox(height: 12),
          searchBarWidget, // Langsung sebagai widget
        ],
      )
      // --- LAYOUT TABLET/WEB (HORIZONTAL) ---
          : Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          buttonRow, // Tombol
          const SizedBox(width: 16),
          Expanded(child: searchBarWidget), // Search bar mengisi sisa ruang
        ],
      ),
    );
  }

  // Widget Filter Kategori
  Widget _buildCategoryFilter() {

    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
      child: Row(
        children: [
          Text("Kategori:", style: theme.textTheme.titleMedium),
          const SizedBox(width: 16),

          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: ChoiceChip(
                      label: const Text('Semua'),
                      selected: _selectedKategoriId == null,
                      onSelected: (selected) {
                        if (kDebugMode) print('[Debug] PosScreen: Filter "Semua" dipilih.');
                        _filterProduk(null);
                      },
                      selectedColor: theme.chipTheme.selectedColor,
                      labelStyle: _selectedKategoriId == null
                          ? theme.chipTheme.secondaryLabelStyle // Warna teks putih
                          : theme.chipTheme.labelStyle, // Warna teks default
                    ),
                  ),
                  ..._kategoriList.map((kategori) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: ChoiceChip(
                        label: Text(kategori.namaKategori),
                        selected: _selectedKategoriId == kategori.id,
                        onSelected: (selected) {
                          if (kDebugMode) print('[Debug] PosScreen: Filter kategori "${kategori.namaKategori}" dipilih.');
                          _filterProduk(kategori.id);
                        },
                        selectedColor: theme.chipTheme.selectedColor,
                        labelStyle: _selectedKategoriId == kategori.id
                            ? theme.chipTheme.secondaryLabelStyle
                            : theme.chipTheme.labelStyle,
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget Grid Produk
  Widget _buildProductGrid() {
    if (_filteredProdukList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text('Tidak ada produk ditemukan.', style: AppTextStyles.poppinsGrey11),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;

        // Hitung jumlah kolom responsif
        int crossAxisCount = 2;
        if (width > 600) crossAxisCount = 3;
        if (width > 900) crossAxisCount = 4;
        if (width > 1400) crossAxisCount = 5;

        double childAspectRatio = 0.72;
        if (width > 600 && width < 900) childAspectRatio = 0.8;

        return GridView.builder(
          key: const PageStorageKey('pos_grid'),
          padding: const EdgeInsets.all(16.0),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16.0,
            mainAxisSpacing: 16.0,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: _filteredProdukList.length,
          itemBuilder: (context, index) {
            final produk = _filteredProdukList[index];
            // PERUBAHAN PENTING: Kirim index ke fungsi card
            return _buildProductCard(produk, index);
          },
        );
      },
    );
  }

  // Widget Kartu Produk (Sesuai Mockup Image 1)
  Widget _buildProductCard(Produk produk, int index) {
    final theme = Theme.of(context);
    final bool hasStok = (produk.stok ?? 0) > 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        // Shadow modern yang lebih lembut (Elevation effect)
        // Border merah tipis jika stok habis
        border: Border.all(color: hasStok ? Colors.transparent : Colors.red.withOpacity(0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: hasStok ? () => _addToCart(produk) : null,
          splashColor: theme.colorScheme.primary.withOpacity(0.1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- GAMBAR PRODUK DENGAN HERO ANIMATION ---
              Expanded(
                child: Stack(
                  children: [
                    Hero(
                      tag: 'produk_${produk.id}', // Tag unik untuk animasi terbang
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                          image: (produk.gambar != null && produk.gambar!.isNotEmpty)
                              ? DecorationImage(image: NetworkImage(produk.gambar!), fit: BoxFit.cover)
                              : null,
                        ),
                        child: (produk.gambar == null)
                            ? Center(child: Icon(Icons.fastfood_rounded, color: Colors.grey[300], size: 40))
                            : null,
                      ),
                    ),
                    // Badge "HABIS" jika stok 0
                    if (!hasStok)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'HABIS',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.0),
                        ),
                      ),
                  ],
                ),
              ),

              // --- INFO PRODUK ---
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      produk.namaProduk,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.w600_14.copyWith(color: Colors.black87),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _currencyFormatter.format(produk.hargaJual ?? 0),
                          style: AppTextStyles.bold14.copyWith(color: Colors.blue[800]),
                        ),
                        // Indikator Stok Kecil
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: hasStok ? Colors.green[50] : Colors.red[50],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            "${produk.stok ?? 0}", // Tampilkan sisa stok
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: hasStok ? Colors.green : Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCartWidget({StateSetter? setModalState}) {
    // Deteksi jika ini mode Bottom Sheet (Mobile)
    final bool isBottomSheet = setModalState != null;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF212529), // Dark Background
        // Jika Bottom Sheet, beri radius di atas. Jika Panel Samping, kotak saja.
        borderRadius: isBottomSheet
            ? const BorderRadius.vertical(top: Radius.circular(24))
            : null,
      ),
      child: Column(
        children: [
          // Handle Bar (Hanya untuk Bottom Sheet HP)
          if (isBottomSheet)
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 4),
                width: 40, height: 5,
                decoration: BoxDecoration(color: Colors.grey[600], borderRadius: BorderRadius.circular(10)),
              ),
            ),

          // 1. Header Cart
          _buildCartHeader(),

          Divider(height: 1, thickness: 1, color: Colors.grey[700]),

          // 2. List Items
          Expanded(
            child: _cart.isEmpty
                ? Center(child: Text('Keranjang kosong.', style: TextStyle(color: Colors.grey[500])))
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              itemCount: _cart.length,
              itemBuilder: (context, index) => _buildCartItemTile(
                  _cart[index], index, setModalState: setModalState
              ),
            ),
          ),

          // 3. Panel Checkout (Total & Tombol)
          _buildCheckoutPanel(setModalState: setModalState),
        ],
      ),
    );
  }

  Widget _buildCartHeader() {
    final theme = Theme.of(context);
    final bool hasPelanggan = _selectedPelanggan != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris 1: Judul Order
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order (${_cart.length})',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white, fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Baris 2: Pelanggan Info
          GestureDetector(
            onTap: _showPelangganPicker,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: hasPelanggan
                    ? const Color(0xFF4318FF).withOpacity(0.15)
                    : Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasPelanggan
                      ? const Color(0xFF4318FF).withOpacity(0.5)
                      : Colors.white.withOpacity(0.12),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  if (hasPelanggan) ...[
                    Container(
                      width: 26, height: 26,
                      decoration: BoxDecoration(
                        color: const Color(0xFF4318FF),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _selectedPelanggan!.namaPelanggan.isNotEmpty
                            ? _selectedPelanggan!.namaPelanggan[0].toUpperCase()
                            : '?',
                        style: GoogleFonts.dmSans(
                          color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selectedPelanggan!.namaPelanggan,
                            style: GoogleFonts.dmSans(
                              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (_selectedPelanggan!.nomorHp != null)
                            Text(
                              _selectedPelanggan!.nomorHp!,
                              style: GoogleFonts.dmSans(color: Colors.grey[400], fontSize: 10),
                            ),
                        ],
                      ),
                    ),
                    const Icon(Icons.edit_rounded, color: Color(0xFF4318FF), size: 13),
                  ] else ...[
                    Icon(Icons.person_search_rounded, color: Colors.grey[500], size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Belum ada pelanggan — ketuk untuk memilih',
                        style: GoogleFonts.dmSans(
                          color: Colors.grey[500], fontSize: 11,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: Colors.grey[600], size: 16),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutPanel({StateSetter? setModalState}) {
    final theme = Theme.of(context);
    final double pajak = _totalCart * 0.11;
    final double totalFinal = _totalCart + pajak;

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: const BoxDecoration(
        color: Color(0xFF343A40), // Footer lebih gelap
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Rincian Harga
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Subtotal:', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70)),
              Text(_currencyFormatter.format(_totalCart), style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Pajak (11%):', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70)),
              Text(_currencyFormatter.format(pajak), style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
            ],
          ),
          Divider(height: 24, color: Colors.grey[600]),

          // Total Besar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total:', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
              Text(_currencyFormatter.format(totalFinal), style: theme.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),

          const SizedBox(height: 12),

          // [SMART PAYMENT BUTTONS] - Opsi Cepat Bayar
          _buildSmartPaymentButtons(),

          const SizedBox(height: 16),

          // Tombol Aksi
          Row(
            children: [
              // Reset
              Expanded(
                child: OutlinedButton(
                  onPressed: _cart.isEmpty ? null : () => _resetCart(setModalState: setModalState),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    side: BorderSide(color: theme.colorScheme.error),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 8),
              // Bayar
              Expanded(
                flex: 2, // Tombol bayar lebih lebar
                child: ElevatedButton(
                  onPressed: (_isProcessingCheckout || _cart.isEmpty) ? null : () => _showPaymentDialog(setModalState: setModalState),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF007BFF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    textStyle: AppTextStyles.bold16,
                  ),
                  child: _isProcessingCheckout
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Bayar'),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  // Widget 1 Item di Keranjang (Disesuaikan dengan Mockup Image 1)
  // --- REVISI ITEM KERANJANG (ANIMASI MODERN) ---
  Widget _buildCartItemTile(CartItem item, int index, {StateSetter? setModalState}) {
    final theme = Theme.of(context);

    return Dismissible( // Fitur geser untuk hapus (UX Modern)
      key: Key(item.produk.id!),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (direction) {
        _updateCartItem(index, false); // Logika hapus
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          children: [
            // Gambar Kecil (Opsional, jika ada gambar produk)
            Hero(
              tag: 'produk_${item.produk.id}', // Tag harus sama dengan di grid
              child: Container(
                width: 40, height: 40,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(8),
                    image: item.produk.gambar != null
                        ? DecorationImage(image: NetworkImage(item.produk.gambar!), fit: BoxFit.cover)
                        : null
                ),
                child: item.produk.gambar == null
                    ? const Icon(Icons.fastfood, color: Colors.white24, size: 20)
                    : null,
              ),
            ),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.produk.namaProduk,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                  // Harga per unit
                  Text(
                      "${_currencyFormatter.format(item.produk.hargaJual)} x ${item.quantity}",
                      style: TextStyle(color: Colors.grey[400], fontSize: 11)
                  )
                ],
              ),
            ),

            // Counter Button yang lebih Rapi
            Container(
              height: 32,
              decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[700]!)
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildQtyBtn(Icons.remove, () => _updateCartItem(index, false, setModalState: setModalState)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                        "${item.quantity}",
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)
                    ),
                  ),
                  _buildQtyBtn(Icons.add, () => _updateCartItem(index, true, setModalState: setModalState)),
                ],
              ),
            ),

            const SizedBox(width: 16),

            // Total Harga Item
            Text(
                _currencyFormatter.format(item.subtotal),
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)
            ),
          ],
        ),
      ),
    );
  }

  // Helper kecil untuk tombol +/-
  Widget _buildQtyBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Icon(icon, size: 14, color: Colors.white),
      ),
    );
  }

  // Widget untuk item Booking Order (contoh)
  Widget _buildBookingItemTile(String title, double price, IconData icon, VoidCallback onTap) {
    if (kDebugMode) print('[Debug] PosScreen: Membangun Booking Item Tile untuk $title.');
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
              ),
              Row(
                children: [
                  Text(
                    _currencyFormatter.format(price),
                    style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: onTap,
                    child: Icon(icon, color: Colors.white.withOpacity(0.8), size: 20),
                  ),
                ],
              ),
            ],
          ),
        ),
        Divider(height: 1, thickness: 0.8, color: Colors.grey[700]),
      ],
    );
  }

  // [BARU] Logika Menghitung Saran Uang Pembayaran
  List<double> _calculatePaymentSuggestions(double subtotal) {
    final double pajak = subtotal * 0.11;
    final double totalFinal = subtotal + pajak;

    if (totalFinal <= 0) return [];
    Set<double> suggestions = {totalFinal}; // Uang Pas

    List<double> fractions = [2000, 5000, 10000, 20000, 50000, 100000];

    for (var f in fractions) {
      if (f > totalFinal) {
        suggestions.add(f);
        break;
      }
    }

    double ceil10k = (totalFinal / 10000).ceil() * 10000;
    if (ceil10k > totalFinal) suggestions.add(ceil10k);

    double ceil50k = (totalFinal / 50000).ceil() * 50000;
    if (ceil50k > totalFinal) suggestions.add(ceil50k);

    double ceil100k = (totalFinal / 100000).ceil() * 100000;
    if (ceil100k > totalFinal) suggestions.add(ceil100k);

    return suggestions.toList()..sort();
  }

  // [BARU] Widget Tombol Smart Payment
  // [REVISI] Widget Tombol Smart Payment
  Widget _buildSmartPaymentButtons() {
    final suggestions = _calculatePaymentSuggestions(_totalCart);
    if (suggestions.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: suggestions.length,
        separatorBuilder: (_,__) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final amount = suggestions[index];
          final bool isExact = amount == _totalCart; // Logic Uang Pas tetap sama, hanya display

          // Hitung total dengan pajak untuk perbandingan yang akurat di UI chip jika perlu
          // Tapi di sini kita pakai logic sederhana, amount adalah saran uang yang akan dibayarkan.

          return ActionChip(
            label: Text(
              isExact ? "Uang Pas" : _currencyFormatter.format(amount),
              style: TextStyle(
                  fontSize: 12,
                  color: isExact ? Colors.white : Colors.blue[800],
                  fontWeight: FontWeight.bold
              ),
            ),
            backgroundColor: isExact ? Colors.green : Colors.blue[50],
            side: BorderSide.none,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            onPressed: () {
              HapticFeedback.mediumImpact();

              // [PERUBAHAN DI SINI]
              // Panggil dialog pembayaran dengan membawa nominal uang ini
              // Jadi saat popup muncul, field "Uang Diterima" sudah terisi otomatis
              _showPaymentDialog(
                  setModalState: null,
                  initialCashAmount: amount // Kirim nominal shortcut
              );
            },
          );
        },
      ),
    );
  }
// Simulasi Loading 3 Detik (Untuk QRIS / EDC)
  void _simulateAsyncPayment(StateSetter setStateDialog, BuildContext dialogContext, String method) async {
    setStateDialog(() => _isPaymentProcessing = true);

    // Tunggu 3 detik seolah-olah koneksi ke Xendit/Bank
    await Future.delayed(const Duration(seconds: 3));

    if (mounted) {
      setStateDialog(() => _isPaymentProcessing = false);
      _executePaymentDummy(dialogContext, method);
    }
  }

  // Eksekusi Final (Panggil logic checkout asli)
  void _executePaymentDummy(BuildContext dialogContext, String method) {
    Navigator.pop(dialogContext); // Tutup Dialog UI

    // Tampilkan Sukses UI Sementara
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.check, color: Colors.green, size: 40),
            ),
            const SizedBox(height: 16),
            Text("Pembayaran Berhasil", style: AppTextStyles.heading4.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );

    // Jalankan Logika Stok & API Asli di Background
    // (Fungsi _processCheckout yang sudah Anda miliki sebelumnya)
    _processCheckout(setModalState: null).then((_) {
      Future.delayed(const Duration(seconds: 2), () {
        // 2. Tutup Dialog Sukses (Centang Hijau)
        Navigator.of(context).pop();

        // 3. [PERBAIKAN PENTING] Tutup Bottom Sheet Cart jika sedang terbuka (Mode Mobile)
        // Kita cek apakah width layar < 1200 (batas mobile layout kita)
        if (MediaQuery.sizeOf(context).width <= 1200) {
          // Cek apakah ada bottom sheet yang aktif agar tidak menutup screen utama
          if (Navigator.canPop(context)) {
            Navigator.of(context).pop();
          }
        }
      });
    });
  }
}

// --- SHIMMER SKELETON POS ---
class _PosSkeleton extends StatelessWidget {
  const _PosSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final bool isLargeScreen = width > 1200;

    int crossAxisCount = 2;
    if (width > 600) crossAxisCount = 3;
    if (width > 900) crossAxisCount = 4;
    if (width > 1400) crossAxisCount = 5;

    Widget buildGrid() {
      return GridView.builder(
        padding: const EdgeInsets.all(16.0),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16.0,
          mainAxisSpacing: 16.0,
          childAspectRatio: (width > 600 && width < 900) ? 0.8 : 0.72,
        ),
        itemCount: 15,
        itemBuilder: (context, index) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Shimmer.fromColors(
              baseColor: Colors.grey[200]!,
              highlightColor: Colors.grey[100]!,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 100, height: 14, color: Colors.white),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(width: 60, height: 16, color: Colors.white),
                            Container(width: 24, height: 14, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4))),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    if (isLargeScreen) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 6,
            child: Column(
              children: [
                Container(height: 70, color: Colors.white, margin: const EdgeInsets.only(bottom: 1)),
                Container(height: 60, color: Colors.white),
                Expanded(child: buildGrid()),
              ],
            ),
          ),
          VerticalDivider(width: 1, thickness: 1, color: Colors.grey[300]),
          Expanded(
            flex: 4,
            child: Container(color: const Color(0xFF212529)), // Dark Cart panel empty
          ),
        ],
      );
    } else {
      return Column(
        children: [
          Container(height: 70, color: Colors.white, margin: const EdgeInsets.only(bottom: 1)),
          Container(height: 60, color: Colors.white),
          Expanded(child: buildGrid()),
        ],
      );
    }
  }
}

