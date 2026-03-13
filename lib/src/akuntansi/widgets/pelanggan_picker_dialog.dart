// [FILE: lib/src/akuntansi/widgets/pelanggan_picker_dialog.dart]
// ════════════════════════════════════════════════════════════════════════════
// PELANGGAN PICKER — Enterprise POS Customer Selector
// Menggunakan flutter_typeahead untuk inline search yang TIDAK di-rebuild
// setiap frame animasi keyboard, sehingga TIDAK LAG di perangkat lama.
// ════════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/modul_pelanggan/models/pelanggan.dart';
import 'package:produk_coba_coba/services/pelanggan_service.dart';

// ─── Color Constants ──────────────────────────────────────────────────────────
class _C {
  static const Color bg      = Color(0xFFF4F7FE);
  static const Color dark    = Color(0xFF1B254B);
  static const Color accent  = Color(0xFF4318FF);
  static const Color grey    = Color(0xFFA3AED0);
  static const Color white   = Colors.white;
  static const Color success = Color(0xFF05CD99);
  static const Color error   = Color(0xFFEE5D50);
}

Color _tipeColor(String tipe) {
  switch (tipe.toLowerCase()) {
    case 'member':   return const Color(0xFF4318FF);
    case 'korporat': return const Color(0xFFFFB547);
    default:         return const Color(0xFFA3AED0);
  }
}

String _tipeLabel(String tipe) {
  switch (tipe.toLowerCase()) {
    case 'member':   return 'Member';
    case 'korporat': return 'Korporat';
    default:         return 'Umum';
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// SINYAL HAPUS PELANGGAN — direturn saat user menekan "Hapus Pelanggan"
// ═════════════════════════════════════════════════════════════════════════════
class PelangganClearSignal {
  const PelangganClearSignal();
}

// ═════════════════════════════════════════════════════════════════════════════
// PELANGGAN PICKER SHEET — Konten BottomSheet dengan TypeAheadField
// ═════════════════════════════════════════════════════════════════════════════
class PelangganPickerSheet extends StatefulWidget {
  final String tenantID;
  final Pelanggan? currentPelanggan;
  /// [PERF] Cache dari parent screen — skip network fetch jika sudah ada.
  final List<Pelanggan>? preloadedList;

  const PelangganPickerSheet({
    super.key,
    required this.tenantID,
    this.currentPelanggan,
    this.preloadedList,
  });

  @override
  State<PelangganPickerSheet> createState() => _PelangganPickerSheetState();
}

class _PelangganPickerSheetState extends State<PelangganPickerSheet>
    with SingleTickerProviderStateMixin {
  final PelangganService _service = PelangganService();

  // TypeAheadField controller ─── digunakan untuk pre-fill query
  final TextEditingController _searchCtrl = TextEditingController();

  // Cache: list semua pelanggan dimuat sekali saja → filter dilakukan lokal
  List<Pelanggan> _allList = [];
  bool _cacheLoaded = false;

  // Tab 0 = Cari, Tab 1 = Tambah Baru
  late final TabController _tabController;

  // ── Create form state ──────────────────────────────────────────────────
  final _formKey     = GlobalKey<FormState>();
  final _namaCtrl    = TextEditingController();
  final _hpCtrl      = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _alamatCtrl  = TextEditingController();
  String _tipePelanggan = 'umum';
  bool   _isCreating    = false;
  String? _createError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // [PERF] Gunakan cache dari parent jika tersedia — ZERO network delay.
    if (widget.preloadedList != null) {
      _allList = widget.preloadedList!;
      _cacheLoaded = true;
      Log.i('PelangganPicker', 'Using preloaded cache: ${_allList.length} pelanggan');
    } else {
      _preloadPelanggan();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    _namaCtrl.dispose();
    _hpCtrl.dispose();
    _emailCtrl.dispose();
    _alamatCtrl.dispose();
    super.dispose();
  }

  Future<void> _preloadPelanggan() async {
    try {
      final list = await _service.getAllPelanggan(widget.tenantID);
      if (mounted) {
        setState(() {
          _allList     = list;
          _cacheLoaded = true;
        });
        Log.i('PelangganPicker', 'Cache loaded: ${list.length} pelanggan');
      }
    } catch (e) {
      Log.e('PelangganPicker', 'Gagal pra-muat pelanggan', error: e);
      if (mounted) setState(() => _cacheLoaded = true);
    }
  }

  // ── Logika pencarian TypeAhead (SYNCHRONOUS — dari cache lokal) ────────
  // TIDAK ada network call saat mengetik → TIDAK ADA LAG.
  Future<List<Pelanggan>> _suggestionsCallback(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _allList;
    return _allList.where((p) =>
      p.namaPelanggan.toLowerCase().contains(q) ||
      (p.nomorHp ?? '').contains(q) ||
      (p.email ?? '').toLowerCase().contains(q),
    ).toList();
  }

  // ── Buat pelanggan baru ────────────────────────────────────────────────
  Future<void> _handleCreate() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.lightImpact();
    setState(() { _isCreating = true; _createError = null; });

    try {
      final created = await _service.createPelanggan(Pelanggan(
        namaPelanggan: _namaCtrl.text.trim(),
        tipePelanggan: _tipePelanggan,
        nomorHp:  _hpCtrl.text.trim().isEmpty   ? null : _hpCtrl.text.trim(),
        email:    _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        alamat:   _alamatCtrl.text.trim().isEmpty? null : _alamatCtrl.text.trim(),
        tenantID: widget.tenantID,
      ));
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isCreating  = false;
        _createError = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  // ═════════════════════════════════════════════════════════════════════════
  // BUILD
  // ═════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    // Padding bawah untuk keyboard — diletakkan di luar scroll area
    // sehingga hanya komponen ini yang rebuild ketika keyboard muncul,
    // bukan seluruh widget tree.
    // [PERF] viewInsetsOf hanya rebuild saat viewInsets berubah, bukan semua MediaQuery
    final bottomPad = MediaQuery.viewInsetsOf(context).bottom;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Container(
        color: _C.white,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            _buildDragHandle(),
            _buildHeader(),
            _buildTabBar(),
            // Konten — Flexible agar tidak meluap saat keyboard muncul
            Flexible(
              child: TabBarView(
                controller: _tabController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildSearchTab(),
                  _buildCreateTab(),
                ],
              ),
            ),
            // Satu-satunya tempat membaca viewInsets: padding keyboard
            SizedBox(height: bottomPad),
          ],
        ),
      ),
    );
  }

  // ─── Drag handle ──────────────────────────────────────────────────────────
  Widget _buildDragHandle() {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Container(
        width: 40, height: 4,
        decoration: BoxDecoration(
          color: Colors.grey.shade300,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  // ─── Header ───────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _C.accent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.people_alt_rounded, color: _C.accent, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih Pelanggan',
                  style: GoogleFonts.dmSans(fontSize: 17, fontWeight: FontWeight.w700, color: _C.dark),
                ),
                Text(
                  widget.currentPelanggan != null
                      ? 'Saat ini: ${widget.currentPelanggan!.namaPelanggan}'
                      : 'Ketik nama untuk mencari',
                  style: GoogleFonts.dmSans(fontSize: 12, color: _C.grey),
                ),
              ],
            ),
          ),
          if (widget.currentPelanggan != null)
            TextButton.icon(
              onPressed: () => Navigator.of(context).pop(const PelangganClearSignal()),
              icon: const Icon(Icons.person_remove_outlined, size: 16),
              label: const Text('Hapus'),
              style: TextButton.styleFrom(
                foregroundColor: _C.error,
                textStyle: GoogleFonts.dmSans(fontSize: 12),
              ),
            ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded, color: _C.grey),
          ),
        ],
      ),
    );
  }

  // ─── Tab bar ──────────────────────────────────────────────────────────────
  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      decoration: BoxDecoration(color: _C.bg, borderRadius: BorderRadius.circular(12)),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(color: _C.accent, borderRadius: BorderRadius.circular(10)),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: _C.white,
        unselectedLabelColor: _C.grey,
        labelStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w500, fontSize: 13),
        dividerColor: Colors.transparent,
        padding: const EdgeInsets.all(4),
        tabs: const [
          Tab(text: '🔍  Cari Pelanggan'),
          Tab(text: '➕  Tambah Baru'),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // TAB 1: SEARCH — menggunakan TypeAheadField
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildSearchTab() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── TypeAheadField: keyboard → suggestions lokal, NO extra setState ──
          TypeAheadField<Pelanggan>(
            controller: _searchCtrl,
            // suggestionsCallback dipanggil hanya saat teks berubah,
            // BUKAN setiap frame keyboard → ZERO unnecessary rebuilds.
            suggestionsCallback: _suggestionsCallback,
            builder: (context, controller, focusNode) {
              return TextField(
                controller: controller,
                focusNode: focusNode,
                autofocus: true,
                style: GoogleFonts.dmSans(fontSize: 14, color: _C.dark),
                decoration: InputDecoration(
                  hintText: _cacheLoaded
                      ? 'Nama, No. HP, atau Email...'
                      : 'Memuat daftar pelanggan...',
                  hintStyle: GoogleFonts.dmSans(color: _C.grey, fontSize: 13),
                  prefixIcon: const Icon(Icons.search_rounded, color: _C.grey, size: 20),
                  suffixIcon: !_cacheLoaded
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: _C.bg,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _C.accent, width: 1.5),
                  ),
                ),
              );
            },
            // ── Tampilan tiap item suggestion ────────────────────────────────
            itemBuilder: (context, pelanggan) {
              final tipeColor = _tipeColor(pelanggan.tipePelanggan);
              final isSelected = widget.currentPelanggan?.id == pelanggan.id;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? _C.accent.withOpacity(0.05) : _C.white,
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade100),
                  ),
                ),
                child: Row(
                  children: [
                    // Avatar
                    Container(
                      width: 38, height: 38,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [tipeColor.withOpacity(0.7), tipeColor],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        pelanggan.namaPelanggan.isNotEmpty
                            ? pelanggan.namaPelanggan[0].toUpperCase()
                            : '?',
                        style: GoogleFonts.dmSans(
                          color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  pelanggan.namaPelanggan,
                                  style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w700, color: _C.dark),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: tipeColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _tipeLabel(pelanggan.tipePelanggan),
                                  style: GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w700, color: tipeColor),
                                ),
                              ),
                            ],
                          ),
                          if (pelanggan.nomorHp != null && pelanggan.nomorHp!.isNotEmpty)
                            Text(pelanggan.nomorHp!, style: GoogleFonts.dmSans(fontSize: 12, color: _C.grey)),
                        ],
                      ),
                    ),
                    // Centang jika sudah dipilih
                    if (isSelected)
                      Container(
                        width: 22, height: 22,
                        decoration: BoxDecoration(color: _C.accent, borderRadius: BorderRadius.circular(7)),
                        child: const Icon(Icons.check_rounded, color: Colors.white, size: 13),
                      )
                    else
                      const Icon(Icons.chevron_right_rounded, color: _C.grey, size: 18),
                  ],
                ),
              );
            },
            // ── Pilih pelanggan ───────────────────────────────────────────────
            onSelected: (pelanggan) {
              HapticFeedback.selectionClick();
              Log.i('PelangganPicker', 'Dipilih: ${pelanggan.namaPelanggan}');
              Navigator.of(context).pop(pelanggan);
            },
            // ── Konfigurasi tampilan suggestions ─────────────────────────────
            decorationBuilder: (context, child) {
              return Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: child,
                ),
              );
            },
            // Tampilkan saran di bawah field
            direction: VerticalDirection.down,
            // Tampilkan semua saran saat field kosong (langsung lihat semua)
            hideOnEmpty: false,
            // Widget saat tidak ada hasil
            emptyBuilder: (context) => Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.search_off_rounded, color: _C.grey.withOpacity(0.5), size: 18),
                  const SizedBox(width: 10),
                  Text(
                    'Pelanggan tidak ditemukan',
                    style: GoogleFonts.dmSans(color: _C.grey, fontSize: 13),
                  ),
                ],
              ),
            ),
            // Widget loading saat async (seharusnya cepat karena dari cache)
            loadingBuilder: (context) => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
            ),
          ),
          const SizedBox(height: 10),
          // Tombol pintasan: tambah baru jika hasil pencarian kosong
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                if (_searchCtrl.text.isNotEmpty) _namaCtrl.text = _searchCtrl.text;
                _tabController.animateTo(1);
              },
              icon: const Icon(Icons.person_add_outlined, size: 16, color: _C.accent),
              label: Text('Tambah pelanggan baru', style: GoogleFonts.dmSans(color: _C.accent, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // TAB 2: TAMBAH BARU
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildCreateTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Error banner
            if (_createError != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _C.error.withOpacity(0.08),
                  border: Border.all(color: _C.error.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: _C.error, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_createError!, style: GoogleFonts.dmSans(color: _C.error, fontSize: 12))),
                  ],
                ),
              ),

            _lbl('Nama Pelanggan *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _namaCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: _dec('Contoh: Budi Santoso', Icons.person_outline_rounded),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Nama wajib diisi';
                if (v.trim().length < 2) return 'Minimal 2 karakter';
                return null;
              },
              style: GoogleFonts.dmSans(fontSize: 14),
            ),
            const SizedBox(height: 14),

            _lbl('Tipe Pelanggan'),
            const SizedBox(height: 6),
            _buildTipePicker(),
            const SizedBox(height: 14),

            _lbl('No. HP / WhatsApp'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _hpCtrl,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _dec('Contoh: 08123456789', Icons.phone_outlined),
              validator: (v) {
                if (v != null && v.isNotEmpty && v.length < 9) return 'Minimal 9 digit';
                return null;
              },
              style: GoogleFonts.dmSans(fontSize: 14),
            ),
            const SizedBox(height: 14),

            _lbl('Email'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: _dec('Contoh: budi@email.com', Icons.email_outlined),
              validator: (v) {
                if (v != null && v.isNotEmpty) {
                  if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v)) return 'Format email tidak valid';
                }
                return null;
              },
              style: GoogleFonts.dmSans(fontSize: 14),
            ),
            const SizedBox(height: 14),

            _lbl('Alamat'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _alamatCtrl,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: _dec('Alamat lengkap (opsional)', Icons.location_on_outlined),
              style: GoogleFonts.dmSans(fontSize: 14),
            ),
            const SizedBox(height: 24),

            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isCreating ? null : _handleCreate,
                icon: _isCreating
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.person_add_rounded, size: 18),
                label: Text(
                  _isCreating ? 'Menyimpan...' : 'Simpan & Pilih Pelanggan',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.accent,
                  foregroundColor: _C.white,
                  disabledBackgroundColor: _C.accent.withOpacity(0.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lbl(String text) => Text(
    text,
    style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w600, color: _C.dark),
  );

  // Tipe picker — Container biasa (bukan AnimatedContainer) agar tidak lag
  Widget _buildTipePicker() {
    final tipes = ['umum', 'member', 'korporat'];
    return Row(
      children: tipes.map((tipe) {
        final isSelected = _tipePelanggan == tipe;
        final color = _tipeColor(tipe);
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _tipePelanggan = tipe),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? color.withOpacity(0.12) : _C.bg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isSelected ? color : Colors.transparent, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                _tipeLabel(tipe),
                style: GoogleFonts.dmSans(
                  fontSize: 12, fontWeight: FontWeight.w600,
                  color: isSelected ? color : _C.grey,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  InputDecoration _dec(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.dmSans(color: _C.grey, fontSize: 13),
    prefixIcon: Icon(icon, color: _C.grey, size: 18),
    filled: true,
    fillColor: _C.bg,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _C.accent, width: 1.5)),
    errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _C.error, width: 1)),
    focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _C.error, width: 1.5)),
  );
}

// ═════════════════════════════════════════════════════════════════════════════
// HELPER — Satu-satunya entry point yang dipakai oleh pos_screen & invoice_screen
// ═════════════════════════════════════════════════════════════════════════════
// Tetap bernama PelangganPickerHelper.show() agar TIDAK perlu mengubah
// kode di pos_screen.dart maupun invoice_screen.dart.
class PelangganPickerHelper {
  PelangganPickerHelper._();

  /// Tampilkan picker sebagai ModalBottomSheet dengan TypeAheadField.
  ///
  /// Returns:
  ///   - [Pelanggan]            → pelanggan dipilih / baru dibuat
  ///   - [PelangganClearSignal] → user ingin menghapus pelanggan yang dipilih
  ///   - null                   → sheet ditutup tanpa aksi
  static Future<dynamic> show(
    BuildContext context, {
    required String tenantID,
    Pelanggan? currentPelanggan,
    List<Pelanggan>? preloadedList,
  }) {
    return showModalBottomSheet<dynamic>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PelangganPickerSheet(
        tenantID: tenantID,
        currentPelanggan: currentPelanggan,
        preloadedList: preloadedList,
      ),
    );
  }
}

// Alias untuk backward-compatibility
typedef PelangganPickerDialog = PelangganPickerSheet;
