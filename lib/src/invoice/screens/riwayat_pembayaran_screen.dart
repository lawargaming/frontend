// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/shared/widgets/navigation/master_sidebar.dart';
import 'package:produk_coba_coba/src/invoice/screens/invoice_screen.dart';
import 'package:produk_coba_coba/src/invoice/screens/invoice_detail_screen.dart';

// Services & Models
import 'package:produk_coba_coba/services/pembayaran_service.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/src/akuntansi/models/pembayaran.dart';
import 'package:produk_coba_coba/src/akuntansi/models/penjualan.dart';

// =============================================================================
// COLOR PALETTE
// =============================================================================
class _C {
  static const Color bgScaffold   = Color(0xFFF4F7FE);
  static const Color primaryBlack = Color(0xFF1B254B);
  static const Color accentBlue   = Color(0xFF4318FF);
  static const Color accentGreen  = Color(0xFF05CD99);
  static const Color accentRed    = Color(0xFFEE5D50);
  static const Color accentOrange = Color(0xFFFFB547);
  static const Color textGrey     = Color(0xFFA3AED0);
  static const Color divider      = Color(0xFFE9EDF7);
}

// =============================================================================
// RIWAYAT PEMBAYARAN SCREEN
// =============================================================================
class RiwayatPembayaranScreen extends StatefulWidget {
  final InvoiceArguments args;
  const RiwayatPembayaranScreen({super.key, required this.args});

  @override
  State<RiwayatPembayaranScreen> createState() => _RiwayatPembayaranScreenState();
}

class _RiwayatPembayaranScreenState extends State<RiwayatPembayaranScreen> {
  final PembayaranService _pembayaranService = PembayaranService();
  final AccountingService _accountingService = AccountingService();
  List<Pembayaran> _payments = [];
  bool _isLoading = true;
  String? _error;
  bool _isVoiding = false;

  final _rpFmt = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final _dateFmt = DateFormat('yyyy-MM-dd  HH:mm');
  final _dateFmtMobile = DateFormat('dd MMM yy  HH:mm');

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    if (!mounted) return;
    setState(() { _isLoading = true; _error = null; });

    try {
      final payments = await _pembayaranService.getPembayaran(widget.args.tenant.id);
      if (mounted) {
        setState(() { _payments = payments; _isLoading = false; });
      }
    } catch (e) {
      Log.e('RiwayatPembayaran', 'Gagal memuat data', error: e);
      if (mounted) {
        setState(() { _error = 'Gagal memuat riwayat pembayaran: $e'; _isLoading = false; });
      }
    }
  }

  /// Bangun InvoiceTaxItem — recalculate jumlah jika backend kirim 0
  List<InvoiceTaxItem> _buildTaxItems(Penjualan inv) {
    if (inv.pajakTransaksi.isEmpty) return [];
    final totalPajakTrx = inv.jumlahPajakTransaksi;
    final entries = inv.pajakTransaksi;
    final allZero = entries.every((t) {
      final j = t['jumlah'];
      return j == null || (j is num && j == 0);
    });
    if (allZero && totalPajakTrx > 0 && entries.isNotEmpty) {
      final subtotal = inv.itemPenjualan.fold<double>(0, (s, ip) => s + ip.totalharga);
      double totalTarif = 0;
      for (final t in entries) {
        totalTarif += (t['tarifPajak'] is num) ? (t['tarifPajak'] as num).toDouble() : 0.0;
      }
      return entries.map((t) {
        final tarif = (t['tarifPajak'] is num) ? (t['tarifPajak'] as num).toDouble() : 0.0;
        final jumlah = totalTarif > 0
            ? (totalPajakTrx * (tarif / totalTarif)).round()
            : (subtotal * tarif / 100).round();
        return InvoiceTaxItem(
          namaPajak: t['namaPajak']?.toString() ?? 'Pajak',
          tarif: tarif,
          model: t['model']?.toString() ?? 'Eksklusif',
          jumlah: jumlah,
        );
      }).toList();
    }
    return entries.map((t) => InvoiceTaxItem(
      namaPajak: t['namaPajak']?.toString() ?? 'Pajak',
      tarif: (t['tarifPajak'] is num) ? (t['tarifPajak'] as num).toDouble() : 0,
      model: t['model']?.toString() ?? 'Eksklusif',
      jumlah: (t['jumlah'] is num) ? (t['jumlah'] as num).round() : 0,
    )).toList();
  }

  // ===========================================================================
  // VOID INVOICE (via penjualanID on the payment)
  // ===========================================================================
  void _confirmVoid(Pembayaran pay) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          const Icon(Icons.warning_amber_rounded, color: _C.accentRed, size: 28),
          const SizedBox(width: 12),
          Expanded(child: Text('Hapus Pembayaran', style: AppTextStyles.heading6.copyWith(fontWeight: FontWeight.w700, color: _C.primaryBlack))),
        ]),
        content: Text(
          'Pembayaran sebesar Rp ${NumberFormat('#,##0', 'id_ID').format(pay.jumlahBayar)} untuk invoice ${pay.noReferensi ?? ''} akan dihapus.\n\nSaldo akun kas akan dikembalikan dan invoice akan kembali ke status BELUM BAYAR. Lanjutkan?',
          style: AppTextStyles.bodyMedium.copyWith(color: Colors.grey.shade600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: AppTextStyles.w600_13.copyWith(color: _C.textGrey)),
          ),
          ElevatedButton(
            onPressed: () { Navigator.pop(ctx); _voidPembayaran(pay); },
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.accentRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text('Ya, Hapus', style: AppTextStyles.w600_13.copyWith(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  /// Void = hapus RECORD PEMBAYARAN (bukan invoice/penjualan)
  /// Backend otomatis:
  ///   1. Rollback AkunKas.saldo -= jumlahBayar
  ///   2. Sync Penjualan → invoice kembali UNPAID jika tidak ada pembayaran lain
  Future<void> _voidPembayaran(Pembayaran pay) async {
    if (_isVoiding || pay.id == null || pay.id!.isEmpty) return;
    setState(() => _isVoiding = true);
    try {
      await _pembayaranService.deletePembayaran(pay.id!);
      Log.s('RiwayatPembayaran', 'Pembayaran ${pay.id} (${pay.noReferensi}) berhasil dihapus');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Pembayaran invoice ${pay.noReferensi ?? ''} berhasil dihapus. Invoice kembali ke BELUM BAYAR.', style: AppTextStyles.dmSansW600),
          backgroundColor: _C.accentGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
        _fetchData();
      }
    } catch (e) {
      Log.e('RiwayatPembayaran', 'Gagal hapus pembayaran', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal hapus pembayaran: $e', style: AppTextStyles.dmSansW600),
          backgroundColor: _C.accentRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    } finally {
      if (mounted) setState(() => _isVoiding = false);
    }
  }

  // ===========================================================================
  // VIEW DETAIL — fetch full penjualan then navigate
  // ===========================================================================
  Future<void> _openDetail(Pembayaran pay) async {
    if (pay.penjualanID.isEmpty) return;
    HapticFeedback.lightImpact();

    try {
      // Fetch full penjualan data from backend
      final penjualanList = await _accountingService.getPenjualan(widget.args.tenant.id);
      final inv = penjualanList.firstWhere(
        (p) => p.id == pay.penjualanID,
        orElse: () => throw Exception('Invoice tidak ditemukan'),
      );

      if (!mounted) return;

      final data = InvoiceData(
        id: inv.id,
        pelanggan: inv.namaPelanggan ?? 'Walk-in Customer',
        tanggalInvoice: inv.tanggalTransaksi ?? DateTime.now(),
        jatuhTempo: inv.jatuhTempo ?? DateTime.now(),
        nomorReferensi: inv.noReferensi ?? '-',
        statusBayar: inv.statusBayar,
        totalTagihan: inv.totalTagihan,
        totalDibayar: inv.totalDibayar,
        sisaTagihan: inv.sisaTagihan,
        jumlahPajakTransaksi: inv.jumlahPajakTransaksi,
        jumlahDiskonTransaksi: inv.jumlahDiskonTransaksi,
        items: inv.itemPenjualan.map((ip) => InvoiceLineItem(
          nama: ip.namaProduk,
          kategori: '',
          harga: ip.hargaJual.round(),
          qty: ip.jumlah,
          subtotalValue: ip.subTotal.round(),
          diskon: ip.jumlahDiskon.round(),
          pajak: ip.jumlahPajak.round(),
          totalHargaItem: ip.totalharga.round(),
        )).toList(),
        taxes: _buildTaxItems(inv),
      );

      Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(data: data)))
          .then((_) => _fetchData());
    } catch (e) {
      Log.e('RiwayatPembayaran', 'Gagal membuka detail', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal membuka detail: $e', style: AppTextStyles.dmSansW600),
          backgroundColor: _C.accentRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    }
  }

  // ===========================================================================
  // MOBILE BOTTOM SHEET
  // ===========================================================================
  void _showMobileActionSheet(Pembayaran pay) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(children: [
                  const Icon(Icons.receipt_long_rounded, color: _C.accentBlue, size: 22),
                  const SizedBox(width: 10),
                  Expanded(child: Text(
                    pay.noReferensi ?? 'Pembayaran',
                    style: AppTextStyles.heading6.copyWith(fontWeight: FontWeight.w700, color: _C.primaryBlack, fontSize: 16),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  )),
                  _buildStatusBadge(pay.status),
                ]),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: _C.divider),

              // Detail
              ListTile(
                leading: const Icon(Icons.visibility_outlined, color: _C.accentBlue, size: 22),
                title: Text('Lihat Detail Invoice', style: AppTextStyles.w600_13.copyWith(color: _C.accentBlue, fontSize: 14)),
                onTap: () { Navigator.pop(ctx); _openDetail(pay); },
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                dense: true,
              ),

              // Void
              ListTile(
                leading: const Icon(Icons.cancel_outlined, color: _C.accentRed, size: 22),
                title: Text('Void Invoice', style: AppTextStyles.w600_13.copyWith(color: _C.accentRed, fontSize: 14)),
                onTap: () { Navigator.pop(ctx); _confirmVoid(pay); },
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                dense: true,
              ),

              // Kembali
              ListTile(
                leading: const Icon(Icons.arrow_back_rounded, color: _C.textGrey, size: 22),
                title: Text('Kembali', style: AppTextStyles.w600_13.copyWith(color: _C.textGrey, fontSize: 14)),
                onTap: () => Navigator.pop(ctx),
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                dense: true,
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // BUILD
  // ===========================================================================
  @override
  Widget build(BuildContext context) {
    return MasterLayout(
      title: "Riwayat Pembayaran",
      activeMenu: SidebarMenu.riwayatPembayaran,
      tenant: widget.args.tenant,
      pengguna: widget.args.pengguna,
      profile: widget.args.profile,
      backgroundColor: _C.bgScaffold,
      body: RefreshIndicator(
        onRefresh: _fetchData,
        color: _C.accentBlue,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 1000;
            final isTablet = constraints.maxWidth >= 600 && constraints.maxWidth < 1000;
            final isMobile = !isDesktop && !isTablet;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(isDesktop ? 32 : (isTablet ? 24 : 16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Riwayat Penerimaan Pembayaran",
                    style: AppTextStyles.heading5.copyWith(
                      fontSize: isDesktop ? 24 : 20,
                      fontWeight: FontWeight.w700,
                      color: _C.primaryBlack,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Daftar seluruh transaksi pembayaran masuk dari invoice.",
                    style: AppTextStyles.bodyMedium.copyWith(fontSize: 14, color: _C.textGrey),
                  ),
                  const SizedBox(height: 24),

                  if (_isLoading) _buildShimmer(isMobile)
                  else if (_error != null) _buildError()
                  else if (_payments.isEmpty) _buildEmpty()
                  else if (isMobile) _buildMobileCards()
                  else _buildDesktopTable(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ===========================================================================
  // DESKTOP TABLE
  // ===========================================================================
  Widget _buildDesktopTable() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.divider),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: _C.divider),
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(Colors.white),
          headingTextStyle: AppTextStyles.bold12.copyWith(fontWeight: FontWeight.w600, fontSize: 13, color: _C.textGrey, letterSpacing: 0.2),
          dataTextStyle: AppTextStyles.bodyMedium.copyWith(fontSize: 14, fontWeight: FontWeight.w500, color: _C.primaryBlack),
          horizontalMargin: 24,
          columnSpacing: 20,
          showBottomBorder: false,
          columns: const [
            DataColumn(label: Text('Tanggal & Waktu')),
            DataColumn(label: Text('No. Faktur (Invoice)')),
            DataColumn(label: Text('Pelanggan')),
            DataColumn(label: Text('Metode Bayar')),
            DataColumn(label: Text('Jumlah Diterima'), numeric: true),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Aksi')),
          ],
          rows: _payments.map((pay) => DataRow(cells: [
            DataCell(Text(
              pay.tanggalBayar != null ? _dateFmt.format(pay.tanggalBayar!) : '-',
              style: AppTextStyles.bodySmall.copyWith(color: _C.primaryBlack),
            )),
            DataCell(InkWell(
              onTap: () => _openDetail(pay),
              child: Text(
                pay.noReferensi ?? '-',
                style: AppTextStyles.w600_13.copyWith(color: _C.accentBlue, fontWeight: FontWeight.w600),
              ),
            )),
            DataCell(Text(pay.namaPelanggan ?? 'Pelanggan Umum', maxLines: 1, overflow: TextOverflow.ellipsis)),
            DataCell(_buildMetodeBadge(pay)),
            DataCell(Text(
              _rpFmt.format(pay.jumlahBayar),
              style: AppTextStyles.w600_13.copyWith(fontWeight: FontWeight.w700, color: _C.accentGreen),
            )),
            DataCell(_buildStatusBadge(pay.status)),
            // Aksi column: Detail + Void
            DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
              _miniBtn(icon: Icons.visibility_outlined, label: 'Detail', color: _C.accentBlue, onTap: () => _openDetail(pay)),
              const SizedBox(width: 6),
              _miniBtn(icon: Icons.cancel_outlined, label: 'Void', color: _C.accentRed, onTap: () => _confirmVoid(pay)),
            ])),
          ])).toList(),
        ),
      ),
    );
  }

  Widget _miniBtn({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: AppTextStyles.bold11.copyWith(color: color, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  // ===========================================================================
  // MOBILE CARDS
  // ===========================================================================
  Widget _buildMobileCards() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _payments.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final pay = _payments[index];
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _C.divider),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: InkWell(
            onTap: () => _showMobileActionSheet(pay),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Expanded(child: Text(
                    pay.noReferensi ?? '-',
                    style: AppTextStyles.heading6.copyWith(fontWeight: FontWeight.w700, fontSize: 14, color: _C.accentBlue),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  )),
                  _buildStatusBadge(pay.status),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  const Icon(Icons.person_outline_rounded, size: 16, color: _C.textGrey),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    pay.namaPelanggan ?? 'Pelanggan Umum',
                    style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w500, color: _C.primaryBlack, fontSize: 14),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  )),
                  Text(
                    pay.tanggalBayar != null ? _dateFmtMobile.format(pay.tanggalBayar!) : '-',
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 12, color: _C.textGrey),
                  ),
                ]),
                const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: _C.divider)),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  _buildMetodeBadge(pay),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text("Jumlah Diterima", style: AppTextStyles.bodySmall.copyWith(fontSize: 11, color: _C.textGrey)),
                    const SizedBox(height: 2),
                    Text(
                      _rpFmt.format(pay.jumlahBayar),
                      style: AppTextStyles.w600_13.copyWith(fontWeight: FontWeight.w700, color: _C.accentGreen),
                    ),
                  ]),
                ]),
              ]),
            ),
          ),
        );
      },
    );
  }

  // ===========================================================================
  // BADGE WIDGETS
  // ===========================================================================
  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color txtColor;
    switch (status.toUpperCase()) {
      case 'PAID':
        bgColor = const Color(0xFFE5F9F1);
        txtColor = _C.accentGreen;
        break;
      case 'PENDING':
        bgColor = const Color(0xFFFFF4DE);
        txtColor = _C.accentOrange;
        break;
      case 'EXPIRED':
      case 'FAILED':
        bgColor = const Color(0xFFFDE8E8);
        txtColor = _C.accentRed;
        break;
      default:
        bgColor = _C.divider;
        txtColor = _C.textGrey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(20)),
      child: Text(status.toUpperCase(), style: AppTextStyles.bold11.copyWith(color: txtColor, fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: 0.5)),
    );
  }

  Widget _buildMetodeBadge(Pembayaran pay) {
    final metode = pay.namaMetodePembayaran ?? pay.kategoriMetode ?? 'N/A';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xFFF0F3FA), borderRadius: BorderRadius.circular(8), border: Border.all(color: _C.divider)),
      child: Text(metode, style: AppTextStyles.bold11.copyWith(color: _C.primaryBlack, fontWeight: FontWeight.w500, fontSize: 12)),
    );
  }

  // ===========================================================================
  // STATES
  // ===========================================================================
  Widget _buildShimmer(bool isMobile) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[200]!, highlightColor: Colors.white,
      child: Container(width: double.infinity, height: isMobile ? 400 : 300, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
    );
  }

  Widget _buildError() {
    return Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.error_outline_rounded, color: _C.accentRed, size: 48),
      const SizedBox(height: 16),
      Text(_error!, style: AppTextStyles.bodyMedium, textAlign: TextAlign.center),
      const SizedBox(height: 24),
      OutlinedButton.icon(onPressed: _fetchData, icon: const Icon(Icons.refresh), label: const Text("Coba Lagi"), style: OutlinedButton.styleFrom(foregroundColor: _C.primaryBlack)),
    ])));
  }

  Widget _buildEmpty() {
    return Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 80), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: _C.divider)),
        child: const Icon(Icons.history_rounded, size: 60, color: _C.textGrey),
      ),
      const SizedBox(height: 24),
      Text("Belum Ada Pembayaran", style: AppTextStyles.heading5.copyWith(fontSize: 20, fontWeight: FontWeight.w700, color: _C.primaryBlack)),
      const SizedBox(height: 8),
      Text("Riwayat pembayaran masuk akan\ntampil di sini.", textAlign: TextAlign.center, style: AppTextStyles.bodyMedium.copyWith(fontSize: 14, color: _C.textGrey)),
    ])));
  }
}
