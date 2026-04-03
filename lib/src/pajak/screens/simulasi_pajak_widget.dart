// [FILE: lib/src/pajak/screens/simulasi_pajak_widget.dart]
//
// Simulasi Pajak — Kalkulasi LOKAL di Frontend
// - Ambil data pajak aktif dari backend via getAll()
// - Hitung secara lokal, logika identik dengan backend #calculateTaxLogic
// - Responsif: Phone / Tablet / Desktop
// - Tidak menggunakan endpoint simulasi backend

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:produk_coba_coba/src/pajak/models/pajak.dart';
import 'package:produk_coba_coba/services/pajak_service.dart';
import 'package:produk_coba_coba/src/shared/widgets/app_overlay_dialog.dart';

// =============================================================================
// MODEL LOKAL — Hasil Kalkulasi
// =============================================================================

class _RincianSimulasi {
  final String namaPajak;
  final double tarifPajak;
  final double jumlah;
  final String model; // 'Inclusive' | 'Exclusive' | 'Compound'

  const _RincianSimulasi({
    required this.namaPajak,
    required this.tarifPajak,
    required this.jumlah,
    required this.model,
  });

  String get tarifLabel {
    final t = tarifPajak;
    return '${t.truncateToDouble() == t ? t.toInt() : t}%';
  }

  String get modelBadge {
    switch (model) {
      case 'Inclusive': return 'INC';
      case 'Compound':  return 'CPD';
      default:          return 'EXC';
    }
  }
}

class _HasilSimulasi {
  final double hargaAwal;
  final double totalPajak;
  final double grandTotal;
  final List<_RincianSimulasi> rincian;

  const _HasilSimulasi({
    required this.hargaAwal,
    required this.totalPajak,
    required this.grandTotal,
    required this.rincian,
  });

  bool get adaPajak => rincian.isNotEmpty;

  /// Pajak Inclusive mengurangi harga dasar (sudah termasuk dalam harga)
  bool get hasInclusive => rincian.any((r) => r.model == 'Inclusive');

  double get netSales {
    if (!hasInclusive) return hargaAwal;
    final inclusiveTotal = rincian
        .where((r) => r.model == 'Inclusive')
        .fold(0.0, (sum, r) => sum + r.jumlah);
    return hargaAwal - inclusiveTotal;
  }
}

// =============================================================================
// KALKULASI LOKAL — Identik dengan backend #calculateTaxLogic
// =============================================================================

_HasilSimulasi _hitungLokal(double hargaDasar, List<Pajak> semuaPajakAktif) {
  if (semuaPajakAktif.isEmpty) {
    return _HasilSimulasi(
      hargaAwal: hargaDasar,
      totalPajak: 0,
      grandTotal: hargaDasar,
      rincian: [],
    );
  }

  // Sort by prioritas ascending (sama dengan backend)
  final sorted = [...semuaPajakAktif]
    ..sort((a, b) => a.prioritas.compareTo(b.prioritas));

  double totalPajak = 0;
  double runningTotal = hargaDasar;
  final rincian = <_RincianSimulasi>[];

  for (final p in sorted) {
    double nilaiPajak = 0;

    if (p.modelPerhitungan == 1) {
      // Inclusive: pajak sudah ada di dalam harga
      nilaiPajak = (runningTotal / (1 + p.tarifPajak / 100)) * (p.tarifPajak / 100);
      // runningTotal TIDAK berubah karena sudah inklusif

    } else if (p.modelPerhitungan == 2) {
      // Exclusive: pajak ditambah dari harga dasar (bukan running)
      nilaiPajak = hargaDasar * (p.tarifPajak / 100);
      runningTotal += nilaiPajak;

    } else if (p.modelPerhitungan == 3) {
      // Compound: pajak dari runningTotal (sudah termasuk pajak sebelumnya)
      nilaiPajak = runningTotal * (p.tarifPajak / 100);
      runningTotal += nilaiPajak;
    }

    totalPajak += nilaiPajak;

    rincian.add(_RincianSimulasi(
      namaPajak: p.namaPajak,
      tarifPajak: p.tarifPajak,
      jumlah: nilaiPajak.roundToDouble(),
      model: p.modelPerhitungan == 1
          ? 'Inclusive'
          : p.modelPerhitungan == 2
              ? 'Exclusive'
              : 'Compound',
    ));
  }

  return _HasilSimulasi(
    hargaAwal: hargaDasar,
    totalPajak: totalPajak.roundToDouble(),
    grandTotal: runningTotal.roundToDouble(),
    rincian: rincian,
  );
}

// =============================================================================
// THEME
// =============================================================================

class _ST {
  static const bg        = Color(0xFF1C1C1E);
  static const bgCard    = Color(0xFF2C2C2E);
  static const line      = Color(0xFF3A3A3C);
  static const green     = Color(0xFF30D158);
  static const orange    = Color(0xFFFF9F0A);
  static const purple    = Color(0xFFBF5AF2);
  static const cyan      = Color(0xFF64D2FF);
  static const txtPri    = Color(0xFFFFFFFF);
  static const txtSec    = Color(0xFF8E8E93);
  static const txtMuted  = Color(0xFF6C6C70);
}

// =============================================================================
// MAIN WIDGET
// =============================================================================

class SimulasiPajakWidget extends StatefulWidget {
  final String tenantID;

  const SimulasiPajakWidget({super.key, required this.tenantID});

  @override
  State<SimulasiPajakWidget> createState() => _SimulasiPajakWidgetState();
}

class _SimulasiPajakWidgetState extends State<SimulasiPajakWidget> {
  final PajakService          _svc      = PajakService();
  final TextEditingController _ctrl     = TextEditingController();
  final FocusNode             _focus    = FocusNode();
  final NumberFormat          _fmt      = NumberFormat('#,###', 'id_ID');

  // Pajak aktif yang sudah di-fetch dari backend
  List<Pajak> _pajakAktif = [];

  // State
  bool            _loadingPajak = true;
  bool            _calculating  = false;
  _HasilSimulasi? _hasil;
  String?         _errorPajak;
  Timer?          _debounce;

  // ── Nilai numerik dari input ──
  double get _nominal {
    final raw = _ctrl.text.replaceAll('.', '').replaceAll(',', '');
    return double.tryParse(raw) ?? 0.0;
  }

  // ── Fetch pajak aktif saat init ──
  @override
  void initState() {
    super.initState();
    _fetchPajakAktif();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _fetchPajakAktif() async {
    setState(() { _loadingPajak = true; _errorPajak = null; });
    try {
      final semua = await _svc.getAll(widget.tenantID);
      if (mounted) {
        setState(() {
          _pajakAktif  = semua.where((p) => p.statusPajak).toList();
          _loadingPajak = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorPajak  = e.toString()
              .replaceAll('Exception: ', '')
              .replaceAll('ServerException: ', '');
          _loadingPajak = false;
        });
      }
    }
  }

  // ── Hitung lokal (tanpa network) ──
  void _hitung() {
    final n = _nominal;
    if (n <= 0) {
      setState(() => _hasil = null);
      return;
    }
    setState(() { _calculating = true; });

    // Kalkulasi sinkron, tapi bungkus microtask agar UI sempat update
    Future.microtask(() {
      final hasil = _hitungLokal(n, _pajakAktif);
      if (mounted) {
        setState(() {
          _hasil       = hasil;
          _calculating = false;
        });
      }
    });
  }

  // ── Format input angka ──
  void _onChanged(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      _ctrl.clear();
      setState(() => _hasil = null);
      return;
    }
    final num       = int.tryParse(digits) ?? 0;
    final formatted = _fmt.format(num);
    _ctrl.value = TextEditingValue(
      text:      formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );

    // Debounce kalkulasi 400ms
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _hitung);
  }

  // ── Hitung tombol ──
  void _onHitung() {
    _debounce?.cancel();
    if (_nominal <= 0) {
      AppOverlayDialog.showError(
        context,
        title: 'Input Tidak Valid',
        message: 'Masukkan nominal lebih dari 0 terlebih dahulu.',
      );
      return;
    }
    _hitung();
  }

  // =============================================================================
  // BUILD
  // =============================================================================

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, constraints) {
      final w = constraints.maxWidth;
      if (w >= 760) return _layoutDesktop();
      return _layoutMobile(isPhone: w < 500);
    });
  }

  // ── Desktop: 2 kolom ──
  Widget _layoutDesktop() {
    return Container(
      decoration: BoxDecoration(
        color: _ST.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: _buildInputSection(compact: false),
            ),
          ),
          Container(width: 1, color: _ST.line),
          Expanded(
            flex: 6,
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: _buildResultSection(compact: false),
            ),
          ),
        ],
      ),
    );
  }

  // ── Mobile / Tablet: stacked ──
  Widget _layoutMobile({required bool isPhone}) {
    return Container(
      decoration: BoxDecoration(
        color: _ST.bg,
        borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
      ),
      child: Padding(
        padding: EdgeInsets.all(isPhone ? 18 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInputSection(compact: isPhone),
            if (_hasil != null || _calculating) ...[
              const SizedBox(height: 16),
              Divider(color: _ST.line, height: 1),
              const SizedBox(height: 16),
              _buildResultSection(compact: isPhone),
            ],
          ],
        ),
      ),
    );
  }

  // =============================================================================
  // INPUT SECTION
  // =============================================================================

  Widget _buildInputSection({required bool compact}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _ST.cyan.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.calculate_rounded,
                  color: _ST.cyan, size: compact ? 18 : 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Simulasi Pajak',
                    style: (compact
                            ? AppTextStyles.dmSans16w600
                            : AppTextStyles.dmSans18Bold)
                        .copyWith(color: _ST.txtPri),
                  ),
                  Text(
                    'Lihat dampak pajak aktif pada harga akhir',
                    style: AppTextStyles.dmSans11Grey
                        .copyWith(color: _ST.txtSec),
                  ),
                ],
              ),
            ),
            // Refresh pajak aktif
            InkWell(
              onTap: () { _fetchPajakAktif(); setState(() => _hasil = null); },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(Icons.refresh_rounded,
                    color: _ST.txtMuted, size: 18),
              ),
            ),
          ],
        ),

        // Info pajak aktif
        if (!_loadingPajak && _errorPajak == null) ...[
          const SizedBox(height: 14),
          _buildPajakAktifChips(compact: compact),
        ],

        SizedBox(height: compact ? 16 : 20),

        // Label
        Text(
          'MASUKKAN NOMINAL',
          style: AppTextStyles.dmSans10w600.copyWith(
            color: _ST.txtSec,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),

        // Input field
        _buildInputField(compact: compact),

        SizedBox(height: compact ? 14 : 18),

        // Tombol Hitung
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: (_loadingPajak || _calculating) ? null : _onHitung,
            style: ElevatedButton.styleFrom(
              backgroundColor: _ST.green,
              foregroundColor: Colors.black87,
              disabledBackgroundColor: _ST.green.withValues(alpha: 0.35),
              padding: EdgeInsets.symmetric(vertical: compact ? 14 : 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: _calculating
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.black54),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.play_arrow_rounded, size: 20),
                      const SizedBox(width: 6),
                      Text('Hitung Simulasi',
                          style: AppTextStyles.dmSans13w600
                              .copyWith(color: Colors.black87)),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildPajakAktifChips({required bool compact}) {
    if (_loadingPajak) {
      return const _ShimmerBox(width: double.infinity, height: 28);
    }
    if (_pajakAktif.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: Colors.orange, size: 14),
            const SizedBox(width: 6),
            Text(
              'Tidak ada pajak aktif',
              style: AppTextStyles.dmSans11w600Grey.copyWith(
                color: Colors.orange,
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: _pajakAktif.map((p) => _buildChip(p)).toList(),
    );
  }

  Widget _buildChip(Pajak p) {
    Color color;
    switch (p.modelPerhitungan) {
      case 1: color = _ST.orange; break;
      case 3: color = _ST.purple; break;
      default: color = _ST.cyan;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5, height: 5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            '${p.namaPajak} ${p.tarifLabel}',
            style: AppTextStyles.dmSans11w600Grey.copyWith(color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField({required bool compact}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD1D5DB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 14 : 16,
              vertical: compact ? 14 : 16,
            ),
            decoration: const BoxDecoration(
              border: Border(right: BorderSide(color: Color(0xFFE5E7EB))),
            ),
            child: Text('Rp',
                style: AppTextStyles.dmSans14w500
                    .copyWith(color: const Color(0xFF6B7280))),
          ),
          Expanded(
            child: TextField(
              controller: _ctrl,
              focusNode: _focus,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.right,
              style: (compact
                      ? AppTextStyles.dmSans16w600
                      : AppTextStyles.dmSans18Bold)
                  .copyWith(color: const Color(0xFF111827)),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: '0',
                hintStyle: (compact
                        ? AppTextStyles.dmSans16w600
                        : AppTextStyles.dmSans18Bold)
                    .copyWith(color: const Color(0xFFCBD5E1)),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: compact ? 14 : 16,
                  vertical: compact ? 14 : 16,
                ),
              ),
              onChanged: _onChanged,
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================================
  // RESULT SECTION
  // =============================================================================

  Widget _buildResultSection({required bool compact}) {
    if (_loadingPajak) {
      return Column(
        children: List.generate(3, (i) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _ShimmerBox(width: double.infinity, height: i == 2 ? 56 : 36),
        )),
      );
    }

    if (_errorPajak != null) {
      return _buildErrorState(compact: compact);
    }

    if (_hasil == null) {
      return _buildPlaceholder(compact: compact);
    }

    return _buildHasil(_hasil!, compact: compact);
  }

  Widget _buildHasil(_HasilSimulasi h, {required bool compact}) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      child: Column(
        key: ValueKey(h.grandTotal),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label
          Row(
            children: [
              Icon(Icons.receipt_long_rounded,
                  color: h.adaPajak ? _ST.cyan : _ST.green,
                  size: compact ? 16 : 18),
              const SizedBox(width: 8),
              Text(
                h.adaPajak ? 'Rincian Pajak' : 'Tidak Ada Pajak Aktif',
                style: AppTextStyles.dmSans13w600
                    .copyWith(color: _ST.txtSec),
              ),
            ],
          ),

          SizedBox(height: compact ? 12 : 16),

          // Breakdown card
          _buildBreakdownCard(h, compact: compact),

          // Net Sales (hanya jika ada inclusive)
          if (h.adaPajak && h.hasInclusive) ...[
            SizedBox(height: compact ? 12 : 16),
            _buildNetSalesCard(h, compact: compact),
          ],

          // Info note
          if (h.adaPajak) ...[
            SizedBox(height: compact ? 10 : 14),
            _buildInfoNote(compact: compact),
          ],
        ],
      ),
    );
  }

  Widget _buildBreakdownCard(_HasilSimulasi h, {required bool compact}) {
    final pad = EdgeInsets.symmetric(
      horizontal: compact ? 14.0 : 18.0,
      vertical: compact ? 11.0 : 13.0,
    );

    return Container(
      decoration: BoxDecoration(
        color: _ST.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _ST.line),
      ),
      child: Column(
        children: [
          // Harga dasar
          Padding(
            padding: pad,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Harga Dasar',
                    style: AppTextStyles.dmSans13
                        .copyWith(color: _ST.txtSec)),
                Text(_fmt.format(h.hargaAwal.round()),
                    style: AppTextStyles.dmSans13w600
                        .copyWith(color: _ST.txtPri)),
              ],
            ),
          ),

          if (h.adaPajak) ...[
            Divider(color: _ST.line, height: 1),

            // Tiap pajak
            ...h.rincian.asMap().entries.map((e) {
              final isLast = e.key == h.rincian.length - 1;
              return Column(
                children: [
                  _buildPajakRow(e.value, pad: pad),
                  if (!isLast) Divider(color: _ST.line, height: 1),
                ],
              );
            }),
          ],

          Divider(color: _ST.line, height: 1),

          // Total bayar
          Container(
            decoration: BoxDecoration(
              color: _ST.green.withValues(alpha: 0.08),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(14)),
            ),
            padding: pad,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total Bayar',
                    style: AppTextStyles.dmSans14w500.copyWith(
                        color: _ST.txtPri, fontWeight: FontWeight.bold)),
                Text(
                  'Rp ${_fmt.format(h.grandTotal.round())}',
                  style: (compact
                          ? AppTextStyles.dmSans16w600
                          : AppTextStyles.dmSans18Bold)
                      .copyWith(color: _ST.green),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPajakRow(_RincianSimulasi r, {required EdgeInsets pad}) {
    final isInclusive = r.model == 'Inclusive';
    final badgeColor = r.model == 'Inclusive'
        ? _ST.orange
        : r.model == 'Compound'
            ? _ST.purple
            : _ST.cyan;
    final valueColor = isInclusive ? _ST.orange : _ST.green;
    final prefix     = isInclusive ? '−' : '+';

    return Padding(
      padding: pad,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              r.modelBadge,
              style: AppTextStyles.dmSans9Grey.copyWith(
                color: badgeColor,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${r.namaPajak} (${r.tarifLabel})',
              style: AppTextStyles.dmSans13.copyWith(color: _ST.txtSec),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$prefix ${_fmt.format(r.jumlah.round())}',
            style: AppTextStyles.dmSans13w600.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }

  Widget _buildNetSalesCard(_HasilSimulasi h, {required bool compact}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 14 : 16),
      decoration: BoxDecoration(
        color: _ST.green.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _ST.green.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, color: _ST.green, size: 14),
              const SizedBox(width: 6),
              Text('Pendapatan Bersih (Net Sales)',
                  style: AppTextStyles.dmSans12w600
                      .copyWith(color: _ST.green)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Rp ${_fmt.format(h.netSales.round())}',
            style: (compact
                    ? AppTextStyles.dmSans18Bold
                    : AppTextStyles.dmSans22Bold)
                .copyWith(color: _ST.txtPri),
          ),
          const SizedBox(height: 4),
          Text(
            'Uang yang masuk sebagai omzet setelah dikurangi pajak Inclusive.',
            style: AppTextStyles.dmSans11Grey.copyWith(
              color: _ST.green.withValues(alpha: 0.75),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoNote({required bool compact}) {
    return Container(
      padding: EdgeInsets.all(compact ? 11 : 14),
      decoration: BoxDecoration(
        color: _ST.bgCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _ST.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline_rounded,
              size: 13, color: _ST.txtMuted),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              'Pastikan pajak sudah dipetakan ke Akun Akuntansi yang benar agar laporan keuangan valid.',
              style: AppTextStyles.dmSans11Grey.copyWith(
                color: _ST.txtMuted, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder({required bool compact}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 24 : 32),
      decoration: BoxDecoration(
        color: _ST.bgCard.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _ST.line),
      ),
      child: Column(
        children: [
          Icon(Icons.analytics_outlined,
              size: compact ? 36 : 48, color: _ST.txtMuted),
          const SizedBox(height: 12),
          Text('Hasil simulasi muncul di sini',
              style: AppTextStyles.dmSans13w600
                  .copyWith(color: _ST.txtSec)),
          const SizedBox(height: 4),
          Text(
            'Masukkan nominal lalu tekan "Hitung Simulasi"',
            style: AppTextStyles.dmSans11Grey
                .copyWith(color: _ST.txtMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState({required bool compact}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, color: Colors.redAccent, size: 32),
          const SizedBox(height: 10),
          Text('Gagal memuat data pajak',
              style: AppTextStyles.dmSans13w600
                  .copyWith(color: Colors.redAccent)),
          const SizedBox(height: 6),
          Text(_errorPajak ?? '',
              style: AppTextStyles.dmSans11Grey
                  .copyWith(color: _ST.txtSec, height: 1.4),
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _fetchPajakAktif,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Coba Lagi'),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// SHIMMER (ringan, tanpa package eksternal)
// =============================================================================

class _ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  const _ShimmerBox({required this.width, required this.height});

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(colors: [
            const Color(0xFF2C2C2E),
            Color.lerp(const Color(0xFF2C2C2E), const Color(0xFF3A3A3C), _ctrl.value)!,
            const Color(0xFF2C2C2E),
          ]),
        ),
      ),
    );
  }
}

// =============================================================================
// BOTTOM SHEET (untuk phone)
// =============================================================================

Future<void> showSimulasiPajakSheet(
  BuildContext context, {
  required String tenantID,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: _ST.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 4),
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: _ST.line,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 12, 8),
              child: Row(
                children: [
                  Icon(Icons.calculate_rounded, color: _ST.cyan, size: 20),
                  const SizedBox(width: 10),
                  Text('Simulasi Pajak',
                      style: AppTextStyles.dmSans16w600
                          .copyWith(color: _ST.txtPri)),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: Icon(Icons.close_rounded,
                        color: _ST.txtSec, size: 22),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            Divider(color: _ST.line, height: 1),
            // Content
            Expanded(
              child: SingleChildScrollView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(16),
                child: SimulasiPajakWidget(tenantID: tenantID),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
