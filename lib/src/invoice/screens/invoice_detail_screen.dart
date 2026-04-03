// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:intl/intl.dart';
import 'package:gap/gap.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:produk_coba_coba/src/akuntansi/models/metode_pembayaran.dart';
import 'package:produk_coba_coba/src/akuntansi/models/akun_kas.dart';
import 'package:produk_coba_coba/services/pembayaran_service.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/core/errors/exceptions.dart';
import 'package:produk_coba_coba/src/shared/widgets/app_overlay_dialog.dart';

// =============================================================================
// DATA MODELS — passed from InvoiceScreen
// =============================================================================
class InvoiceData {
  final String? id;
  final String pelanggan;
  final DateTime tanggalInvoice;
  final DateTime? jatuhTempo;
  final String nomorReferensi;
  final List<InvoiceLineItem> items;
  final List<InvoiceTaxItem> taxes;
  final String statusBayar; 
  final double totalTagihan;
  final double totalDibayar;
  final double sisaTagihan;
  final double jumlahPajakTransaksi;
  final double jumlahDiskonTransaksi;

  const InvoiceData({
    this.id,
    required this.pelanggan,
    required this.tanggalInvoice,
    this.jatuhTempo,
    required this.nomorReferensi,
    required this.items,
    this.taxes = const [],
    this.statusBayar = 'UNPAID',
    this.totalTagihan = 0,
    this.totalDibayar = 0,
    this.sisaTagihan = 0,
    this.jumlahPajakTransaksi = 0,
    this.jumlahDiskonTransaksi = 0,
  });

  int get subtotal => items.fold(0, (s, i) => s + i.subtotalValue);
  int get totalDiskon => items.fold(0, (s, i) => s + i.diskon);
  int get totalPajakProduk => items.fold(0, (s, i) => s + i.pajak);
  int get totalPajak => jumlahPajakTransaksi > 0
      ? jumlahPajakTransaksi.round()
      : taxes.fold(0, (s, t) => s + t.jumlah) + totalPajakProduk;
  int get total => totalTagihan > 0 ? totalTagihan.round() : subtotal;
  bool get hasDiskon => jumlahDiskonTransaksi > 0 || items.any((i) => i.diskon > 0);
  bool get hasPajak => jumlahPajakTransaksi > 0 || taxes.isNotEmpty || totalPajakProduk > 0;
  bool get hasPajakProduk => totalPajakProduk > 0;
}

class InvoiceTaxItem {
  final String namaPajak;
  final double tarif;
  final String model;  // 'Inklusif' | 'Eksklusif' | 'Compound'
  final int jumlah;
  const InvoiceTaxItem({required this.namaPajak, required this.tarif, this.model = 'Eksklusif', required this.jumlah});
  String get tarifLabel => '${tarif.toStringAsFixed(tarif.truncateToDouble() == tarif ? 0 : 1)}%';
}

class InvoiceLineItem {
  final String nama;
  final String kategori;
  final int harga;
  final int qty;
  final int subtotalValue;
  final int diskon;
  final int pajak;
  final int totalHargaItem;
  const InvoiceLineItem({
    required this.nama,
    required this.kategori,
    required this.harga,
    required this.qty,
    required this.subtotalValue,
    this.diskon = 0,
    this.pajak = 0,
    required this.totalHargaItem,
  });
}

// =============================================================================
// COLOR PALETTE
// =============================================================================
class _C {
  static const Color bgScaffold  = Color(0xFFF4F7FE);
  static const Color primaryBlack= Color(0xFF1B254B);
  static const Color accentBlue  = Color(0xFF4318FF);
  static const Color accentGreen = Color(0xFF05CD99);
  static const Color accentRed   = Color(0xFFEE5D50);
  static const Color accentOrange= Color(0xFFFFB547);
  static const Color textGrey    = Color(0xFFA3AED0);
  static const Color divider     = Color(0xFFE9EDF7);
}

// =============================================================================
// INVOICE DETAIL SCREEN
// =============================================================================
class InvoiceDetailScreen extends StatefulWidget {
  final InvoiceData data;
  const InvoiceDetailScreen({super.key, required this.data});

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  bool _isLoading = true;

  final PembayaranService _svc = PembayaranService();
  final AccountingService _accountingSvc = AccountingService();
  
  List<MetodePembayaran> _metodeList = [];
  List<AkunKas> _akunKasList = [];
  bool _isLoadingMetode = true;

  // Desktop right-pane form state
  MetodePembayaran? _selectedMetode;
  DateTime _tanggalBayar = DateTime.now();
  TimeOfDay _waktuBayar = TimeOfDay.now();
  final TextEditingController _jumlahCtrl = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _jumlahCtrl.text = widget.data.sisaTagihan.round().toString();

    Log.d('InvoiceDetail', '╔══════════════════════════════════════════╗');
    Log.d('InvoiceDetail', '║  INVOICE DETAIL SCREEN INIT              ║');
    Log.d('InvoiceDetail', '╚══════════════════════════════════════════╝');
    Log.d('InvoiceDetail', '📝 ID: ${widget.data.id}');
    Log.d('InvoiceDetail', '📝 NoReferensi: ${widget.data.nomorReferensi}');
    Log.d('InvoiceDetail', '📝 Pelanggan: ${widget.data.pelanggan}');
    Log.d('InvoiceDetail', '📝 StatusBayar: ${widget.data.statusBayar}');
    Log.d('InvoiceDetail', '📝 TotalTagihan: ${widget.data.totalTagihan}');
    Log.d('InvoiceDetail', '📝 TotalDibayar: ${widget.data.totalDibayar}');
    Log.d('InvoiceDetail', '📝 SisaTagihan: ${widget.data.sisaTagihan}');
    Log.d('InvoiceDetail', '📝 JumlahPajakTransaksi: ${widget.data.jumlahPajakTransaksi}');
    Log.d('InvoiceDetail', '📝 JumlahDiskonTransaksi: ${widget.data.jumlahDiskonTransaksi}');
    Log.d('InvoiceDetail', '📝 Computed subtotal: ${widget.data.subtotal}');
    Log.d('InvoiceDetail', '📝 Computed totalPajak: ${widget.data.totalPajak}');
    Log.d('InvoiceDetail', '📝 Computed total: ${widget.data.total}');
    Log.d('InvoiceDetail', '📝 hasPajak: ${widget.data.hasPajak}');
    Log.d('InvoiceDetail', '📝 hasDiskon: ${widget.data.hasDiskon}');
    Log.d('InvoiceDetail', '📊 Taxes: ${widget.data.taxes.length}');
    for (final t in widget.data.taxes) {
      Log.d('InvoiceDetail', '  💰 ${t.namaPajak} (${t.tarif}% ${t.model}) = Rp ${t.jumlah}');
    }
    Log.d('InvoiceDetail', '📊 Items: ${widget.data.items.length}');
    for (final item in widget.data.items) {
      Log.d('InvoiceDetail', '  🛒 ${item.nama} ×${item.qty} @ Rp ${item.harga} | sub=${item.subtotalValue} | diskon=${item.diskon} | pajak=${item.pajak} | totalItem=${item.totalHargaItem}');
    }

    _fetchInitialData();
  }

  Future<void> _fetchInitialData() async {
    try {
      final storage = const FlutterSecureStorage();
      final tenantId = await storage.read(key: 'tenantID') ?? '';
      Log.d('InvoiceDetail', '🔑 TenantID: $tenantId');
      
      // Fetch both concurrently
      final results = await Future.wait([
        _svc.getMetodePembayaran(tenantId),
        _accountingSvc.getAkunKas(tenantId),
      ]);
      
      final list = results[0] as List<MetodePembayaran>;
      final kasList = results[1] as List<AkunKas>;

      Log.s('InvoiceDetail', '✅ Loaded ${list.length} metode pembayaran, ${kasList.length} akun kas');
      for (final m in list) {
        Log.d('InvoiceDetail', '  💳 ${m.namaPembayaran} (${m.kategori}) active=${m.isActive}');
      }

      if (mounted) {
        setState(() {
          _metodeList = list;
          _akunKasList = kasList;
          if (list.isNotEmpty) _selectedMetode = list.first;
          _isLoadingMetode = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      Log.e('InvoiceDetail', 'Failed to load initial data', error: e);
      if (mounted) setState(() { _isLoadingMetode = false; _isLoading = false; });
    }
  }

  @override
  void dispose() {
    _jumlahCtrl.dispose();
    super.dispose();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  String _rp(int v) => 'Rp ${NumberFormat('#,##0', 'id_ID').format(v)}';
  String _date(DateTime d) => DateFormat('dd MMMM yyyy', 'id_ID').format(d);

  Color _statusColor(String s) {
    switch (s.toUpperCase()) {
      case 'PAID':    return _C.accentGreen;
      case 'PARTIAL': return _C.accentOrange;
      default:        return _C.accentRed;
    }
  }

  String _statusLabel(String s) {
    switch (s.toUpperCase()) {
      case 'PAID':    return 'LUNAS';
      case 'PARTIAL': return 'SEBAGIAN';
      default:        return 'BELUM BAYAR';
    }
  }

  bool get _isPaid =>
      widget.data.sisaTagihan <= 0 ||
      widget.data.statusBayar.toUpperCase() == 'PAID';

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final isLarge = w >= 1100;
    final isTablet = w >= 700 && w < 1100;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: _C.bgScaffold,
      appBar: _buildAppBar(context, isLarge),
      body: _isLoading
          ? _buildSkeleton(isLarge)
          : SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isLarge ? 32 : (isTablet ? 24 : 16),
                  0,
                  isLarge ? 32 : (isTablet ? 24 : 16),
                  isLarge ? 32 : (isTablet ? 24 : 0),
                ),
                child: isLarge
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 2, child: _buildInvoiceCard(context, true)),
                          const Gap(24),
                          Expanded(
                            flex: 1,
                            child: _isPaid ? _buildPaidPanel() : _buildDesktopPaymentCard(context),
                          ),
                        ],
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.only(top: 16, bottom: 100),
                        child: _buildInvoiceCard(context, false),
                      ),
              ),
            ),
      bottomNavigationBar: isLarge ? null : _buildBottomBar(context),
    );
  }

  // ── AppBar ──────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(BuildContext context, bool isLarge) {
    return AppBar(
      backgroundColor: _C.bgScaffold,
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      title: Padding(
        padding: EdgeInsets.only(left: isLarge ? 32 : 16, top: 8),
        child: InkWell(
          onTap: () {
            Navigator.of(context).popUntil((route) => route.settings.name == '/invoice' || route.isFirst);
          },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: _C.textGrey),
                const Gap(8),
                Text('Kembali ke Daftar', style: AppTextStyles.w600_14.copyWith(color: _C.textGrey)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Sticky Bottom Bar (mobile/tablet) ──────────────────────────────────────
  Widget _buildBottomBar(BuildContext context) {
    final d = widget.data;
    final sc = _statusColor(d.statusBayar);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 20, offset: const Offset(0, -4))],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${d.items.length} Item', style: AppTextStyles.bodySmall.copyWith(color: _C.textGrey)),
                    const Gap(2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(_rp(d.total), style: AppTextStyles.heading4.copyWith(fontSize: 18, fontWeight: FontWeight.w800, color: _C.primaryBlack)),
                    ),
                  ],
                ),
              ),
              const Gap(12),
              _isPaid
                  ? _chip(d.statusBayar, sc, tappable: false)
                  : GestureDetector(
                      onTap: () => _openPaymentModal(context),
                      child: _chip(d.statusBayar, sc, tappable: true),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String status, Color color, {required bool tappable}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        boxShadow: tappable ? [BoxShadow(color: color.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4))] : [],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tappable) ...[const Icon(Icons.payments_outlined, color: Colors.white, size: 18), const Gap(8)],
          Text(
            tappable ? 'Bayar' : _statusLabel(status),
            style: AppTextStyles.bold14.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }

  // ── Open Payment Modal ──────────────────────────────────────────────────────
  void _openPaymentModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _PaymentBottomSheet(
        data: widget.data,
        initialMetodeList: _metodeList,
        akunKasList: _akunKasList,
        isLoadingMetode: _isLoadingMetode,
        onSubmitPayment: ({
          required String metodePembayaranID,
          required String akunKasID,
          required double jumlahBayar,
          required DateTime tanggalBayar,
        }) async {
          await _svc.createPembayaran(
            penjualanID: widget.data.id!,
            metodePembayaranID: metodePembayaranID,
            akunKasID: akunKasID,
            jumlahBayar: jumlahBayar,
            tanggalBayar: tanggalBayar,
          );
        },
        onSuccess: () {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Pembayaran berhasil dicatat!'), backgroundColor: _C.accentGreen),
            );
            Navigator.of(context).popUntil((route) => route.settings.name == '/invoice' || route.isFirst);
          }
        },
      ),
    );
  }

  // ── Invoice Card ────────────────────────────────────────────────────────────
  Widget _buildInvoiceCard(BuildContext context, bool isLarge) {
    final d = widget.data;
    final pad = isLarge ? 32.0 : 20.0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Flexible(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('INVOICE', style: AppTextStyles.heading1.copyWith(fontWeight: FontWeight.w800, color: _C.primaryBlack)),
                ),
                const Gap(4),
                Text(d.nomorReferensi.isNotEmpty ? d.nomorReferensi : '-',
                    style: AppTextStyles.bodyMedium.copyWith(color: _C.textGrey),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
            const Gap(16),
            Flexible(
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _statusColor(d.statusBayar).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(_statusLabel(d.statusBayar),
                      style: AppTextStyles.bold11.copyWith(color: _statusColor(d.statusBayar))),
                ),
                const Gap(12),
                Text('Terbit: ${_date(d.tanggalInvoice)}',
                    style: AppTextStyles.bodySmall.copyWith(color: _C.textGrey), maxLines: 1, overflow: TextOverflow.ellipsis),
                if (d.jatuhTempo != null) ...[
                  const Gap(4),
                  Text('Jatuh Tempo: ${_date(d.jatuhTempo!)}',
                      style: AppTextStyles.bodySmall.copyWith(color: _C.textGrey), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ]),
            ),
          ]),

          const Gap(24),
          const Divider(height: 1, color: _C.divider),
          const Gap(20),

          // Billed To
          Text('DITAGIHKAN KEPADA:',
              style: AppTextStyles.bold11.copyWith(color: _C.textGrey, letterSpacing: 0.5)),
          const Gap(8),
          Row(children: [
            const Icon(Icons.business_rounded, color: _C.primaryBlack, size: 18),
            const Gap(8),
            Expanded(child: Text(d.pelanggan,
                style: AppTextStyles.heading6.copyWith(fontSize: 15, fontWeight: FontWeight.w700, color: _C.primaryBlack),
                maxLines: 2, overflow: TextOverflow.ellipsis)),
          ]),

          const Gap(28),

          // Items table
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _C.divider))),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _C.divider, width: 2))),
                child: Row(children: [
                  Expanded(flex: 4, child: Text('Item', style: AppTextStyles.bold12.copyWith(color: _C.textGrey))),
                  Expanded(flex: 1, child: Text('Qty', style: AppTextStyles.bold12.copyWith(color: _C.textGrey), textAlign: TextAlign.center)),
                  Expanded(flex: 2, child: Text('Harga', style: AppTextStyles.bold12.copyWith(color: _C.textGrey), textAlign: TextAlign.right)),
                  Expanded(flex: 2, child: Text('Subtotal', style: AppTextStyles.bold12.copyWith(color: _C.textGrey), textAlign: TextAlign.right)),
                ]),
              ),
              ...d.items.map((item) => Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _C.divider))),
                child: Row(children: [
                  Expanded(flex: 4, child: Text(item.nama, style: AppTextStyles.bodyMedium.copyWith(color: _C.primaryBlack), maxLines: 2, overflow: TextOverflow.ellipsis)),
                  Expanded(flex: 1, child: Text('${item.qty}', style: AppTextStyles.bodyMedium.copyWith(color: Colors.grey.shade400), textAlign: TextAlign.center)),
                  Expanded(flex: 2, child: Text(_rp(item.harga), style: AppTextStyles.bodySmall.copyWith(color: _C.textGrey), textAlign: TextAlign.right)),
                  Expanded(flex: 2, child: Text(_rp(item.subtotalValue), style: AppTextStyles.w600_13.copyWith(fontWeight: FontWeight.w700, color: _C.primaryBlack), textAlign: TextAlign.right)),
                ]),
              )),
            ]),
          ),

          const Gap(20),

          // Totals — full breakdown
          Align(
            alignment: Alignment.centerRight,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(children: [
                // Subtotal (sebelum diskon & pajak)
                _sumRow('Subtotal:', _rp(d.subtotal)),

                // Diskon
                if (d.hasDiskon) ...[
                  const Gap(8),
                  _sumRow('Diskon:', '- ${_rp(d.totalDiskon > 0 ? d.totalDiskon : d.jumlahDiskonTransaksi.round())}', vc: _C.accentRed),
                ],

                // Pajak Per Produk (dari item.jumlahPajak)
                if (d.hasPajakProduk) ...[
                  const Gap(8),
                  _sumRow('Pajak Per Produk:', _rp(d.totalPajakProduk)),
                ],

                // Per-pajak transaksi breakdown — hanya tampilkan jika ada rincian VALID (jumlah > 0)
                if (d.taxes.isNotEmpty && d.taxes.any((t) => t.jumlah > 0)) ...[
                  const Gap(6),
                  ...d.taxes.where((t) => t.jumlah > 0).map((tax) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: _sumRow('${tax.namaPajak} (${tax.tarifLabel}):', _rp(tax.jumlah)),
                  )),
                ] else if (d.hasPajak && !d.hasPajakProduk) ...[
                  const Gap(8),
                  _sumRow('Pajak:', _rp(d.totalPajak)),
                ],

                // Total Tagihan — bold separator
                const Gap(12),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F7FE),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _C.divider),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Total Tagihan:', style: AppTextStyles.heading6.copyWith(fontSize: 15, fontWeight: FontWeight.w800, color: _C.primaryBlack)),
                    Text(_rp(d.total),
                        style: AppTextStyles.heading6.copyWith(fontSize: 15, fontWeight: FontWeight.w800, color: _C.accentBlue)),
                  ]),
                ),

                // Sudah dibayar
                if (d.totalDibayar > 0) ...[
                  const Gap(10),
                  _sumRow('Sudah Dibayar:', _rp(d.totalDibayar.round()), vc: _C.accentGreen),
                ],

                // Sisa Tagihan
                const Gap(12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: d.sisaTagihan > 0 ? _C.accentRed.withOpacity(0.07) : _C.accentGreen.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Sisa Tagihan:', style: AppTextStyles.heading6.copyWith(fontSize: 15, fontWeight: FontWeight.w800, color: _C.primaryBlack)),
                    Text(_rp(d.sisaTagihan.round()),
                        style: AppTextStyles.heading6.copyWith(fontSize: 15, fontWeight: FontWeight.w800, color: d.sisaTagihan > 0 ? _C.accentRed : _C.accentGreen)),
                  ]),
                ),
              ]),
            ),
          ),

          const Gap(28),
          const Divider(height: 1, color: _C.divider),
          const Gap(20),

          // Print
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fitur cetak akan segera hadir!'))),
              icon: const Icon(Icons.print_outlined, size: 16),
              label: Text('Cetak', style: AppTextStyles.w600_13),
              style: OutlinedButton.styleFrom(
                foregroundColor: _C.primaryBlack,
                side: const BorderSide(color: _C.divider),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Desktop Payment Card (right pane) ──────────────────────────────────────
  Widget _buildDesktopPaymentCard(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _C.divider)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Row(children: [
            const Icon(Icons.payment_rounded, color: _C.accentBlue, size: 20),
            const Gap(8),
            Expanded(child: Text('Penerimaan Pembayaran', style: AppTextStyles.heading6.copyWith(fontSize: 15, fontWeight: FontWeight.w700, color: _C.primaryBlack))),
          ]),
        ),
        const Divider(height: 1, color: _C.divider),
        Padding(
          padding: const EdgeInsets.all(24),
          child: _buildDesktopFormContent(context),
        ),
        const Divider(height: 1, color: _C.divider),
        Padding(
          padding: const EdgeInsets.all(24),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _desktopSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.accentBlue, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text('Simpan Pembayaran', style: AppTextStyles.w600_14),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildDesktopFormContent(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(color: const Color(0xFFF4F7FE), borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          Text('TOTAL BELUM DIBAYAR', style: AppTextStyles.bold11.copyWith(color: _C.accentBlue)),
          const Gap(6),
          FittedBox(fit: BoxFit.scaleDown, child: Text(_rp(widget.data.sisaTagihan.round()), style: AppTextStyles.heading2.copyWith(fontSize: 26, fontWeight: FontWeight.w800, color: _C.accentBlue))),
        ]),
      ),
      const Gap(16),

      _lbl('Tanggal Bayar'), const Gap(8),
      InkWell(
        onTap: () async {
          final now = DateTime.now();
          final minDate = DateTime(now.year, now.month - 3, 1);
          final p = await showDatePicker(context: context, initialDate: _tanggalBayar, firstDate: minDate, lastDate: now);
          if (p != null) setState(() => _tanggalBayar = p);
        },
        borderRadius: BorderRadius.circular(10),
        child: _fbox(Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(DateFormat('dd / MM / yyyy').format(_tanggalBayar), style: AppTextStyles.bodyLarge.copyWith(color: _C.textGrey)),
          const Icon(Icons.calendar_today_rounded, size: 16, color: _C.textGrey),
        ])),
      ),
      const Gap(12),

      _lbl('Waktu Pembayaran'), const Gap(8),
      InkWell(
        onTap: () async {
          final p = await showTimePicker(context: context, initialTime: _waktuBayar);
          if (p != null) setState(() => _waktuBayar = p);
        },
        borderRadius: BorderRadius.circular(10),
        child: _fbox(Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_waktuBayar.format(context), style: AppTextStyles.bodyLarge.copyWith(color: _C.textGrey)),
          const Icon(Icons.access_time_rounded, size: 16, color: _C.textGrey),
        ])),
      ),
      const Gap(12),

      _lbl('Metode Pembayaran'), const Gap(8),
      _isLoadingMetode
          ? const Center(child: CircularProgressIndicator())
          : _metodeList.isEmpty
              ? _emptyMetodeHint()
              : Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(border: Border.all(color: _C.divider), borderRadius: BorderRadius.circular(10)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<MetodePembayaran>(
                      isExpanded: true,
                      value: _selectedMetode,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _C.textGrey),
                      style: AppTextStyles.bodyLarge.copyWith(color: _C.primaryBlack),
                      items: _metodeList.map((m) => DropdownMenuItem(value: m, child: Text(m.namaPembayaran))).toList(),
                      onChanged: (v) { if (v != null) setState(() => _selectedMetode = v); },
                    ),
                  ),
                ),
      const Gap(12),

      _lbl('Jumlah Dibayar (Rp)'), const Gap(8),
      TextFormField(
        controller: _jumlahCtrl,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: AppTextStyles.w600_16.copyWith(fontWeight: FontWeight.w700, color: _C.primaryBlack),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _C.divider)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _C.accentBlue, width: 2)),
        ),
      ),
    ]);
  }

  Future<void> _desktopSubmit() async {
    final sisa = widget.data.sisaTagihan;
    final bayar = double.tryParse(_jumlahCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

    void showValidationError(String m) {
      if (!mounted) return;
      AppOverlayDialog.showWarning(context, title: 'Validasi', message: m);
    }

    if (bayar <= 0) { showValidationError('Jumlah harus lebih dari 0'); return; }
    if (bayar > sisa) { showValidationError('Jumlah melebihi sisa tagihan (Rp ${sisa.round()})'); return; }
    if (_selectedMetode == null) { showValidationError('Pilih metode pembayaran terlebih dahulu'); return; }
    if (widget.data.id == null || widget.data.id!.isEmpty) { showValidationError('ID Invoice tidak ditemukan'); return; }

    // Resolve akunKasID dari metode pembayaran yang dipilih
    final akunKasID = _selectedMetode!.akunKasID;
    if (akunKasID == null || akunKasID.isEmpty) {
      showValidationError('Metode pembayaran "${_selectedMetode!.namaPembayaran}" belum terhubung ke Akun Kas. Silakan atur di pengaturan.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final combined = DateTime(_tanggalBayar.year, _tanggalBayar.month, _tanggalBayar.day, _waktuBayar.hour, _waktuBayar.minute);
      await _svc.createPembayaran(
        penjualanID: widget.data.id!,
        metodePembayaranID: _selectedMetode!.id!,
        akunKasID: akunKasID,
        jumlahBayar: bayar,
        tanggalBayar: combined,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pembayaran berhasil dicatat!'), backgroundColor: _C.accentGreen));
        Navigator.of(context).popUntil((route) => route.settings.name == '/invoice' || route.isFirst);
      }
    } on ServerException catch (e) {
      if (mounted) AppOverlayDialog.showError(context, title: 'Gagal Menyimpan', message: e.message);
    } catch (e) {
      if (mounted) AppOverlayDialog.showError(context, title: 'Error', message: e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // ── Paid Panel ─────────────────────────────────────────────────────────────
  Widget _buildPaidPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _C.divider)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: _C.accentGreen.withOpacity(0.1), shape: BoxShape.circle),
          child: const Icon(Icons.check_circle_rounded, size: 60, color: _C.accentGreen),
        ),
        const Gap(24),
        Text('Lunas', style: AppTextStyles.heading2.copyWith(fontSize: 24, fontWeight: FontWeight.w800, color: _C.primaryBlack)),
        const Gap(8),
        Text('Invoice ini telah dibayar lunas.', style: AppTextStyles.bodyLarge.copyWith(color: _C.textGrey), textAlign: TextAlign.center),
      ]),
    );
  }

  // ── Widgets helpers ──────────────────────────────────────────────────────────
  Widget _emptyMetodeHint() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: _C.accentOrange.withOpacity(0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: _C.accentOrange.withOpacity(0.4))),
    child: Row(children: [
      const Icon(Icons.info_outline_rounded, color: _C.accentOrange, size: 18),
      const Gap(8),
      Expanded(child: Text('Belum ada metode pembayaran.', style: AppTextStyles.bodySmall.copyWith(color: _C.accentOrange))),
    ]),
  );

  Widget _lbl(String t) => Text(t, style: AppTextStyles.w600_12.copyWith(color: _C.primaryBlack));

  Widget _fbox(Widget child) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(border: Border.all(color: _C.divider), borderRadius: BorderRadius.circular(10)),
    child: child,
  );

  Widget _sumRow(String label, String value, {Color? vc}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: AppTextStyles.bodyLarge.copyWith(color: _C.textGrey)),
      Text(value, style: AppTextStyles.w600_14.copyWith(color: vc ?? _C.primaryBlack)),
    ],
  );

  // ── Skeleton ───────────────────────────────────────────────────────────────
  Widget _buildSkeleton(bool isLarge) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade50,
      child: Padding(
        padding: EdgeInsets.all(isLarge ? 32 : 16),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(isLarge ? 32 : 20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(width: 140, height: 30, color: Colors.white),
              Container(width: 70, height: 28, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20))),
            ]),
            const Gap(24),
            Container(width: 200, height: 14, color: Colors.white),
            const Gap(28),
            Container(width: double.infinity, height: 40, color: Colors.white),
            const Gap(8),
            Container(width: double.infinity, height: 52, color: Colors.white),
            Container(width: double.infinity, height: 52, color: Colors.white),
          ]),
        ),
      ),
    );
  }
}

// =============================================================================
// PAYMENT BOTTOM SHEET — mobile full-screen modal
// =============================================================================
class _PaymentBottomSheet extends StatefulWidget {
  final InvoiceData data;
  final List<MetodePembayaran> initialMetodeList;
  final List<AkunKas> akunKasList;
  final bool isLoadingMetode;
  final Future<void> Function({
    required String metodePembayaranID,
    required String akunKasID,
    required double jumlahBayar,
    required DateTime tanggalBayar,
  }) onSubmitPayment;
  final VoidCallback onSuccess;

  const _PaymentBottomSheet({
    required this.data,
    required this.initialMetodeList,
    required this.akunKasList,
    required this.isLoadingMetode,
    required this.onSubmitPayment,
    required this.onSuccess,
  });

  @override
  State<_PaymentBottomSheet> createState() => _PaymentBottomSheetState();
}

class _PaymentBottomSheetState extends State<_PaymentBottomSheet> {
  final TextEditingController _jumlahCtrl = TextEditingController();
  DateTime _tanggalBayar = DateTime.now();
  TimeOfDay _waktuBayar  = TimeOfDay.now();
  MetodePembayaran? _selectedMetode;
  bool _isSubmitting = false;

  late List<MetodePembayaran> _metodeList;
  final PembayaranService _svc = PembayaranService();

  String _rp(int v) => 'Rp ${NumberFormat('#,##0', 'id_ID').format(v)}';

  @override
  void initState() {
    super.initState();
    _jumlahCtrl.text = widget.data.sisaTagihan.round().toString();
    _metodeList = List.from(widget.initialMetodeList);
    if (_metodeList.isNotEmpty) _selectedMetode = _metodeList.first;
  }

  @override
  void dispose() {
    _jumlahCtrl.dispose();
    super.dispose();
  }

  // ── Quick-add metode pembayaran ─────────────────────────────────────────────
  void _showAddMetodeDialog() {
    final namaCtrl = TextEditingController();
    String kategori = 'tunai';
    AkunKas? selectedKas = widget.akunKasList.isNotEmpty ? widget.akunKasList.first : null;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                // Header
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: const Color(0xFFF0ECFF), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.add_card_rounded, color: _C.accentBlue, size: 20),
                  ),
                  const Gap(12),
                  Expanded(child: Text('Tambah Metode Bayar', style: AppTextStyles.heading6.copyWith(fontSize: 15, fontWeight: FontWeight.w700, color: _C.primaryBlack))),
                  IconButton(
                    onPressed: isSaving ? null : () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded, size: 20, color: _C.textGrey),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ]),

                const Gap(20),
                const Divider(height: 1, color: _C.divider),
                const Gap(20),

                // Nama
                Text('Nama Metode *', style: AppTextStyles.w600_12.copyWith(color: _C.primaryBlack)),
                const Gap(8),
                TextField(
                  controller: namaCtrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  style: AppTextStyles.bodyLarge.copyWith(color: _C.primaryBlack),
                  decoration: InputDecoration(
                    hintText: 'Contoh: BCA Transfer, Cash, OVO...',
                    hintStyle: AppTextStyles.bodyMedium.copyWith(color: _C.textGrey),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _C.divider)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _C.accentBlue, width: 2)),
                  ),
                ),

                const Gap(16),

                // Kategori toggle
                Text('Jenis *', style: AppTextStyles.w600_12.copyWith(color: _C.primaryBlack)),
                const Gap(8),
                Row(children: [
                  Expanded(child: _toggleBtn('Tunai', Icons.payments_rounded, 'tunai', kategori, () => setDlg(() => kategori = 'tunai'))),
                  const Gap(10),
                  Expanded(child: _toggleBtn('Non-tunai', Icons.credit_card_rounded, 'non-tunai', kategori, () => setDlg(() => kategori = 'non-tunai'))),
                ]),

                const Gap(16),

                // Akun Kas Dropdown
                Text('Pilih Akun Kas *', style: AppTextStyles.w600_12.copyWith(color: _C.primaryBlack)),
                const Gap(8),
                if (widget.akunKasList.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: _C.accentRed.withOpacity(0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: _C.accentRed.withOpacity(0.4))),
                    child: Row(children: [
                      const Icon(Icons.warning_amber_rounded, color: _C.accentRed, size: 18),
                      const Gap(8),
                      Expanded(child: Text('Akun Kas kosong. Harap buat Akun Kas terlebih dahulu.', style: AppTextStyles.bodySmall.copyWith(color: _C.accentRed))),
                    ]),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(border: Border.all(color: _C.divider), borderRadius: BorderRadius.circular(10)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<AkunKas>(
                        isExpanded: true,
                        value: selectedKas,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _C.textGrey),
                        style: AppTextStyles.bodyLarge.copyWith(color: _C.primaryBlack),
                        items: widget.akunKasList.map((k) => DropdownMenuItem(
                          value: k,
                          child: Text('${k.namaAkun} - ${k.tipeAkun}', overflow: TextOverflow.ellipsis),
                        )).toList(),
                        onChanged: (v) { if (v != null) setDlg(() => selectedKas = v); },
                      ),
                    ),
                  ),

                const Gap(24),

                // Save button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isSaving ? null : () async {
                      final nama = namaCtrl.text.trim();
                      if (nama.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Nama metode tidak boleh kosong'), backgroundColor: _C.accentRed, behavior: SnackBarBehavior.floating),
                        );
                        return;
                      }
                      if (selectedKas == null || selectedKas!.id == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Akun Kas wajib dipilih'), backgroundColor: _C.accentRed, behavior: SnackBarBehavior.floating),
                        );
                        return;
                      }
                      
                      setDlg(() => isSaving = true);
                      try {
                        final storage = const FlutterSecureStorage();
                        final tenantID = await storage.read(key: 'tenantID') ?? '';
                        final created = await _svc.createMetodePembayaran(
                          namaPembayaran: nama,
                          kategori: kategori,
                          tenantID: tenantID,
                          akunKasID: selectedKas!.id!,
                        );
                        if (mounted) {
                          Navigator.pop(ctx);
                          setState(() {
                            _metodeList.add(created);
                            _selectedMetode = created;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('✅ ${created.namaPembayaran} berhasil ditambahkan'), backgroundColor: _C.accentGreen, behavior: SnackBarBehavior.floating),
                          );
                        }
                      } catch (e) {
                        setDlg(() => isSaving = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: _C.accentRed, behavior: SnackBarBehavior.floating),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _C.accentBlue, foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    child: isSaving
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text('Simpan', style: AppTextStyles.bold14),
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _toggleBtn(String label, IconData icon, String value, String current, VoidCallback onTap) {
    final selected = value == current;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? _C.accentBlue : Colors.white,
          border: Border.all(color: selected ? _C.accentBlue : _C.divider),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 16, color: selected ? Colors.white : _C.textGrey),
          const Gap(6),
          Text(label, style: AppTextStyles.w600_13.copyWith(color: selected ? Colors.white : _C.textGrey)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    return Container(
      constraints: BoxConstraints(maxHeight: mq.size.height * 0.92),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 44, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFF0ECFF), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.payments_rounded, color: _C.accentBlue, size: 22),
              ),
              const Gap(12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Penerimaan Pembayaran', style: AppTextStyles.w600_16.copyWith(fontWeight: FontWeight.w700, color: _C.primaryBlack)),
                Text('Pencatatan kas manual', style: AppTextStyles.bodySmall.copyWith(color: _C.textGrey)),
              ])),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: _C.textGrey)),
            ]),
          ),

          const Divider(height: 24, color: _C.divider),

          // Scrollable form
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Total box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(color: const Color(0xFFF4F7FE), borderRadius: BorderRadius.circular(12)),
                  child: Column(children: [
                    Text('TOTAL BELUM DIBAYAR', style: AppTextStyles.bold11.copyWith(color: _C.accentBlue)),
                    const Gap(6),
                    FittedBox(fit: BoxFit.scaleDown, child: Text(_rp(widget.data.sisaTagihan.round()), style: AppTextStyles.heading2.copyWith(fontSize: 26, fontWeight: FontWeight.w800, color: _C.accentBlue))),
                  ]),
                ),
                const Gap(20),

                // Tanggal
                _fLabel('Tanggal Bayar'), const Gap(8),
                InkWell(
                  onTap: () async {
                    final now = DateTime.now();
                    final minDate = DateTime(now.year, now.month - 3, 1);
                    final p = await showDatePicker(context: context, initialDate: _tanggalBayar, firstDate: minDate, lastDate: now);
                    if (p != null) setState(() => _tanggalBayar = p);
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: _fbox(Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(DateFormat('dd / MM / yyyy').format(_tanggalBayar), style: AppTextStyles.bodyLarge.copyWith(color: _C.textGrey)),
                    const Icon(Icons.calendar_today_rounded, size: 16, color: _C.textGrey),
                  ])),
                ),
                const Gap(16),

                // Waktu
                _fLabel('Waktu Pembayaran'), const Gap(8),
                InkWell(
                  onTap: () async {
                    final p = await showTimePicker(context: context, initialTime: _waktuBayar);
                    if (p != null) setState(() => _waktuBayar = p);
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: _fbox(Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(_waktuBayar.format(context), style: AppTextStyles.bodyLarge.copyWith(color: _C.textGrey)),
                    const Icon(Icons.access_time_rounded, size: 16, color: _C.textGrey),
                  ])),
                ),
                const Gap(16),

                // Metode label
                _fLabel('Metode Pembayaran'),
                const Gap(8),

                // Dropdown or hint
                widget.isLoadingMetode
                    ? const Center(child: CircularProgressIndicator())
                    : _metodeList.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: _C.accentOrange.withOpacity(0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: _C.accentOrange.withOpacity(0.4))),
                            child: Row(children: [
                              const Icon(Icons.info_outline_rounded, color: _C.accentOrange, size: 18),
                              const Gap(10),
                              Expanded(child: Text('Belum ada metode pembayaran. Silakan buat di menu Pengaturan.', style: AppTextStyles.bodySmall.copyWith(color: _C.accentOrange))),
                            ]),
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(border: Border.all(color: _C.divider), borderRadius: BorderRadius.circular(10)),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<MetodePembayaran>(
                                isExpanded: true,
                                value: _selectedMetode,
                                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _C.textGrey),
                                style: AppTextStyles.bodyLarge.copyWith(color: _C.primaryBlack),
                                items: _metodeList.map((m) => DropdownMenuItem(
                                  value: m,
                                  child: Row(children: [
                                    Icon(m.kategori == 'tunai' ? Icons.payments_rounded : Icons.credit_card_rounded, size: 16, color: _C.textGrey),
                                    const Gap(8),
                                    Expanded(child: Text(m.namaPembayaran, overflow: TextOverflow.ellipsis)),
                                  ]),
                                )).toList(),
                                onChanged: (v) { if (v != null) setState(() => _selectedMetode = v); },
                              ),
                            ),
                          ),
                const Gap(16),

                // Jumlah
                _fLabel('Jumlah Dibayar (Rp)'), const Gap(8),
                TextFormField(
                  controller: _jumlahCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: AppTextStyles.w600_16.copyWith(fontWeight: FontWeight.w700, color: _C.primaryBlack),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _C.divider)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _C.accentBlue, width: 2)),
                  ),
                ),

                const Gap(28),
              ]),
            ),
          ),

          // Submit pinned at bottom
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _handleSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.accentBlue, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text('Simpan Pembayaran', style: AppTextStyles.heading6.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSubmit() async {
    final sisa  = widget.data.sisaTagihan;
    final bayar = double.tryParse(_jumlahCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

    void showValidationError(String m) {
      if (!mounted) return;
      AppOverlayDialog.showWarning(context, title: 'Validasi', message: m);
    }

    if (bayar <= 0)   { showValidationError('Jumlah bayar harus lebih dari 0'); return; }
    if (bayar > sisa)  { showValidationError('Jumlah melebihi sisa tagihan (Rp ${sisa.round()})'); return; }
    if (_selectedMetode == null) { showValidationError('Pilih metode pembayaran terlebih dahulu'); return; }
    if (widget.data.id == null || widget.data.id!.isEmpty) { showValidationError('ID Invoice tidak tersedia. Buka ulang dari daftar.'); return; }

    // Resolve akunKasID dari metode pembayaran yang dipilih
    final akunKasID = _selectedMetode!.akunKasID;
    if (akunKasID == null || akunKasID.isEmpty) {
      showValidationError('Metode pembayaran "${_selectedMetode!.namaPembayaran}" belum terhubung ke Akun Kas.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final combined = DateTime(_tanggalBayar.year, _tanggalBayar.month, _tanggalBayar.day, _waktuBayar.hour, _waktuBayar.minute);
      await widget.onSubmitPayment(
        metodePembayaranID: _selectedMetode!.id!,
        akunKasID: akunKasID,
        jumlahBayar: bayar,
        tanggalBayar: combined,
      );
      if (mounted) {
        Navigator.pop(context);
        widget.onSuccess();
      }
    } on ServerException catch (e) {
      if (mounted) AppOverlayDialog.showError(context, title: 'Gagal Menyimpan', message: e.message);
    } catch (e) {
      if (mounted) AppOverlayDialog.showError(context, title: 'Error', message: e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _fLabel(String t) => Text(t, style: AppTextStyles.w600_12.copyWith(color: _C.primaryBlack));

  Widget _fbox(Widget child) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(border: Border.all(color: _C.divider), borderRadius: BorderRadius.circular(10)),
    child: child,
  );
}
