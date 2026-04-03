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
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/src/akuntansi/models/penjualan.dart';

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

class InvoiceDashboardScreen extends StatefulWidget {
  final InvoiceArguments args;
  const InvoiceDashboardScreen({super.key, required this.args});

  @override
  State<InvoiceDashboardScreen> createState() => _InvoiceDashboardScreenState();
}

class _InvoiceDashboardScreenState extends State<InvoiceDashboardScreen> {
  final AccountingService _accountingService = AccountingService();
  List<Penjualan> _invoices = [];
  bool _isLoading = true;
  String? _error;
  bool _isVoiding = false;

  @override
  void initState() {
    super.initState();
    _fetchInvoices();
  }

  Future<void> _fetchInvoices() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final allPenjualan = await _accountingService.getPenjualan(widget.args.tenant.id);
      final invoicesOnly = allPenjualan.where((p) => p.jenisTransaksi == 'INVOICE').toList();
      invoicesOnly.sort((a, b) => (b.tanggalTransaksi ?? DateTime.now()).compareTo(a.tanggalTransaksi ?? DateTime.now()));

      if (mounted) {
        setState(() {
          _invoices = invoicesOnly;
          _isLoading = false;
        });
        Log.d('InvoiceDashboard', '═══════ FETCH INVOICES SELESAI ═══════');
        Log.d('InvoiceDashboard', '📥 Total invoice: ${invoicesOnly.length}');
        for (int i = 0; i < invoicesOnly.length; i++) {
          final inv = invoicesOnly[i];
          Log.d('InvoiceDashboard', '  [$i] ${inv.noReferensi} | status=${inv.statusBayar} | totalTagihan=${inv.totalTagihan} | pajak=${inv.jumlahPajakTransaksi} | diskon=${inv.jumlahDiskonTransaksi} | pajakTransaksi=${inv.pajakTransaksi.length} entries | sisaTagihan=${inv.sisaTagihan}');
          if (inv.pajakTransaksi.isNotEmpty) {
            for (final t in inv.pajakTransaksi) {
              Log.d('InvoiceDashboard', '      💰 ${t['namaPajak']} ${t['tarifPajak']}% = Rp ${t['jumlah']} (model: ${t['model']})');
            }
          } else {
            Log.w('InvoiceDashboard', '      ⚠️ pajakTransaksi KOSONG!');
          }
        }
      }
    } catch (e) {
      Log.e('InvoiceDashboard', 'Gagal memuat invoice', error: e);
      if (mounted) {
        setState(() {
          _error = 'Gagal memuat daftar tagihan: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _navigateToCreateInvoice() {
    HapticFeedback.lightImpact();
    Navigator.pushNamed(context, '/invoice_create', arguments: widget.args)
        .then((_) => _fetchInvoices());
  }

  // ===========================================================================
  // VOID INVOICE
  // ===========================================================================
  void _confirmVoid(Penjualan inv) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          const Icon(Icons.warning_amber_rounded, color: _C.accentRed, size: 28),
          const SizedBox(width: 12),
          Expanded(child: Text('Void Invoice', style: AppTextStyles.heading6.copyWith(fontWeight: FontWeight.w700, color: _C.primaryBlack))),
        ]),
        content: Text(
          'Invoice ${inv.noReferensi ?? ''} akan divoid dan tidak dapat dikembalikan. Lanjutkan?',
          style: AppTextStyles.bodyMedium.copyWith(color: Colors.grey.shade600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: AppTextStyles.w600_13.copyWith(color: _C.textGrey)),
          ),
          ElevatedButton(
            onPressed: () { Navigator.pop(ctx); _voidInvoice(inv); },
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.accentRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text('Ya, Void', style: AppTextStyles.w600_13.copyWith(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _voidInvoice(Penjualan inv) async {
    if (_isVoiding || inv.id == null) return;

    // Jika invoice sudah PAID, tidak bisa void langsung
    // Harus hapus pembayaran dulu dari Riwayat Pembayaran
    if (inv.statusBayar.toUpperCase() == 'PAID' ||
        inv.statusBayar.toUpperCase() == 'PARTIAL') {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(children: [
              const Icon(Icons.info_outline_rounded, color: _C.accentOrange, size: 28),
              const SizedBox(width: 12),
              Expanded(child: Text('Tidak Dapat Void', style: AppTextStyles.heading6.copyWith(fontWeight: FontWeight.w700, color: _C.primaryBlack))),
            ]),
            content: Text(
              'Invoice ${inv.noReferensi ?? ''} sudah memiliki pembayaran.\n\nUntuk membatalkan invoice ini, harap hapus dulu pembayarannya melalui menu Riwayat Pembayaran.',
              style: AppTextStyles.bodyMedium.copyWith(color: Colors.grey.shade600),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.accentBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text('Mengerti', style: AppTextStyles.w600_13.copyWith(color: Colors.white)),
              ),
            ],
          ),
        );
      }
      return;
    }

    // Invoice UNPAID — aman untuk dihapus (tidak ada pembayaran)
    setState(() => _isVoiding = true);
    try {
      await _accountingService.voidPenjualan(inv.id!);
      Log.s('InvoiceDashboard', 'Invoice ${inv.noReferensi} berhasil divoid');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Invoice ${inv.noReferensi ?? ''} berhasil dihapus', style: AppTextStyles.dmSansW600),
          backgroundColor: _C.accentGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
        _fetchInvoices();
      }
    } catch (e) {
      Log.e('InvoiceDashboard', 'Gagal void invoice', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal hapus invoice: $e', style: AppTextStyles.dmSansW600),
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
  // MOBILE ACTION SHEET
  // ===========================================================================
  void _showMobileActionSheet(Penjualan inv) {
    HapticFeedback.mediumImpact();
    final isVoid = inv.statusPenjualan.toUpperCase() == 'VOID';
    final isPaid = inv.statusBayar.toUpperCase() == 'PAID';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // Handle bar
              Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(children: [
                  const Icon(Icons.receipt_long_rounded, color: _C.accentBlue, size: 22),
                  const SizedBox(width: 10),
                  Expanded(child: Text(
                    inv.noReferensi ?? 'Invoice',
                    style: AppTextStyles.heading6.copyWith(fontWeight: FontWeight.w700, color: _C.primaryBlack, fontSize: 16),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  )),
                  _buildStatusBadge(isVoid ? 'VOID' : inv.statusBayar),
                ]),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: _C.divider),

              // Lanjutkan Pembayaran (jika belum PAID & belum VOID)
              if (!isPaid && !isVoid)
                _sheetAction(
                  icon: Icons.payment_rounded,
                  label: 'Lanjutkan Pembayaran',
                  color: _C.accentBlue,
                  onTap: () { Navigator.pop(ctx); _openInvoiceDetail(inv); },
                ),

              // Detail (selalu tampil)
              _sheetAction(
                icon: Icons.visibility_outlined,
                label: 'Lihat Detail',
                color: _C.primaryBlack,
                onTap: () { Navigator.pop(ctx); _openInvoiceDetail(inv); },
              ),

              // Void (jika belum VOID)
              if (!isVoid)
                _sheetAction(
                  icon: Icons.cancel_outlined,
                  label: 'Void Invoice',
                  color: _C.accentRed,
                  onTap: () { Navigator.pop(ctx); _confirmVoid(inv); },
                ),

              // Kembali
              _sheetAction(
                icon: Icons.arrow_back_rounded,
                label: 'Kembali',
                color: _C.textGrey,
                onTap: () => Navigator.pop(ctx),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _sheetAction({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return ListTile(
      leading: Icon(icon, color: color, size: 22),
      title: Text(label, style: AppTextStyles.w600_13.copyWith(color: color, fontSize: 14)),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      dense: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MasterLayout(
      title: "Invoice",
      activeMenu: SidebarMenu.invoice,
      tenant: widget.args.tenant,
      pengguna: widget.args.pengguna,
      profile: widget.args.profile,
      backgroundColor: _C.bgScaffold,
      body: RefreshIndicator(
        onRefresh: _fetchInvoices,
        color: _C.accentBlue,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 1000;
            final isTablet = constraints.maxWidth >= 600 && constraints.maxWidth < 1000;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(isDesktop ? 32 : (isTablet ? 24 : 16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(isDesktop, isTablet),
                  const SizedBox(height: 24),
                  _buildContent(isMobile: !isDesktop && !isTablet),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDesktop, bool isTablet) {
    final isMobile = !isDesktop && !isTablet;
    return Container(
      width: double.infinity,
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeaderText(),
                const SizedBox(height: 16),
                SizedBox(width: double.infinity, child: _buildCreateButton()),
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: _buildHeaderText()),
                _buildCreateButton(),
              ],
            ),
    );
  }

  Widget _buildHeaderText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Daftar Tagihan (Invoice)",
          style: AppTextStyles.heading5.copyWith(
            fontSize: 24, fontWeight: FontWeight.w700, color: _C.primaryBlack, letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          "Kelola semua tagihan piutang pelanggan Anda.",
          style: AppTextStyles.bodyMedium.copyWith(fontSize: 14, color: _C.textGrey),
        ),
      ],
    );
  }

  Widget _buildCreateButton() {
    return ElevatedButton.icon(
      onPressed: _navigateToCreateInvoice,
      icon: const Icon(Icons.add_rounded, size: 20, color: Colors.white),
      label: const Text("Buat Invoice"),
      style: ElevatedButton.styleFrom(
        backgroundColor: _C.accentBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: AppTextStyles.w600_13.copyWith(fontSize: 14),
      ),
    );
  }

  Widget _buildContent({required bool isMobile}) {
    if (_isLoading) return _buildShimmerTable(isMobile);
    if (_error != null) return _buildErrorState();
    if (_invoices.isEmpty) return _buildEmptyState();
    return isMobile ? _buildMobileList() : _buildDesktopTable();
  }

  // ===========================================================================
  // DESKTOP/TABLET VIEW (DATATABLE)
  // ===========================================================================
  // ignore: deprecated_member_use
  Widget _buildDesktopTable() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.divider, width: 1),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: _C.divider),
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(Colors.white),
          headingTextStyle: AppTextStyles.bold12.copyWith(
            fontWeight: FontWeight.w600, fontSize: 13, color: _C.textGrey, letterSpacing: 0.2,
          ),
          dataTextStyle: AppTextStyles.bodyMedium.copyWith(
            fontSize: 14, fontWeight: FontWeight.w500, color: _C.primaryBlack,
          ),
          horizontalMargin: 24,
          columnSpacing: 24,
          showBottomBorder: false,
          columns: const [
            DataColumn(label: Text('Tanggal')),
            DataColumn(label: Text('No. Faktur')),
            DataColumn(label: Text('Pelanggan')),
            DataColumn(label: Text('Total Tagihan'), numeric: true),
            DataColumn(label: Text('Sisa Tagihan'), numeric: true),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Aksi')),
          ],
          rows: _invoices.map((inv) {
            final isVoid = inv.statusPenjualan.toUpperCase() == 'VOID';
            final isPaid = inv.statusBayar.toUpperCase() == 'PAID';

            return DataRow(cells: [
              DataCell(Text(DateFormat('yyyy-MM-dd').format(inv.tanggalTransaksi ?? DateTime.now()))),
              DataCell(Text(
                inv.noReferensi ?? '-',
                style: AppTextStyles.w600_13.copyWith(fontWeight: FontWeight.w600, color: isVoid ? _C.textGrey : _C.accentBlue),
              )),
              DataCell(Text(inv.namaPelanggan ?? 'Pelanggan Umum', maxLines: 1, overflow: TextOverflow.ellipsis)),
              DataCell(Text(_formatCurrency(inv.totalTagihan))),
              DataCell(Text(_formatCurrency(inv.sisaTagihan))),
              DataCell(_buildStatusBadge(isVoid ? 'VOID' : inv.statusBayar)),
              DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                _miniBtn(icon: Icons.visibility_outlined, label: 'Detail', color: _C.accentBlue, onTap: () => _openInvoiceDetail(inv)),
                if (!isVoid && !isPaid) ...[
                  const SizedBox(width: 6),
                  _miniBtn(icon: Icons.payment_rounded, label: 'Bayar', color: _C.accentGreen, onTap: () => _openInvoiceDetail(inv)),
                ],
                if (!isVoid) ...[
                  const SizedBox(width: 6),
                  _miniBtn(icon: Icons.cancel_outlined, label: 'Void', color: _C.accentRed, onTap: () => _confirmVoid(inv)),
                ],
              ])),
            ]);
          }).toList(),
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
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: AppTextStyles.bold11.copyWith(color: color, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  // ===========================================================================
  // MOBILE VIEW (LIST CARDS)
  // ===========================================================================
  // ignore: deprecated_member_use
  Widget _buildMobileList() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _invoices.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final inv = _invoices[index];
        final isVoid = inv.statusPenjualan.toUpperCase() == 'VOID';
        return Container(
          decoration: BoxDecoration(
            color: isVoid ? Colors.grey.shade50 : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isVoid ? Colors.grey.shade200 : _C.divider),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: InkWell(
            onTap: () => _showMobileActionSheet(inv),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Expanded(child: Text(
                      inv.noReferensi ?? '-',
                      style: AppTextStyles.heading6.copyWith(fontWeight: FontWeight.w700, fontSize: 14, color: isVoid ? _C.textGrey : _C.accentBlue),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    )),
                    _buildStatusBadge(isVoid ? 'VOID' : inv.statusBayar),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    const Icon(Icons.person_outline_rounded, size: 16, color: _C.textGrey),
                    const SizedBox(width: 8),
                    Expanded(child: Text(
                      inv.namaPelanggan ?? 'Pelanggan Umum',
                      style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w500, color: _C.primaryBlack, fontSize: 14),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    )),
                    Text(
                      DateFormat('dd MMM yy').format(inv.tanggalTransaksi ?? DateTime.now()),
                      style: AppTextStyles.bodySmall.copyWith(fontSize: 13, color: _C.textGrey),
                    ),
                  ]),
                  const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: _C.divider)),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text("Total Tagihan", style: AppTextStyles.bodySmall.copyWith(fontSize: 12, color: _C.textGrey)),
                      const SizedBox(height: 2),
                      Text(_formatCurrency(inv.totalTagihan), style: AppTextStyles.w600_13.copyWith(fontWeight: FontWeight.w600, color: _C.primaryBlack)),
                    ]),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text("Sisa", style: AppTextStyles.bodySmall.copyWith(fontSize: 12, color: _C.textGrey)),
                      const SizedBox(height: 2),
                      Text(
                        _formatCurrency(inv.sisaTagihan),
                        style: AppTextStyles.w600_13.copyWith(fontWeight: FontWeight.w700, color: isVoid ? _C.textGrey : (inv.sisaTagihan > 0 ? _C.accentRed : _C.accentGreen)),
                      ),
                    ]),
                  ]),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color txtColor;
    String label = status;

    switch (status.toUpperCase()) {
      case 'PAID':
        bgColor = const Color(0xFFE5F9F1);
        txtColor = _C.accentGreen;
        break;
      case 'UNPAID':
        bgColor = const Color(0xFFFDE8E8);
        txtColor = _C.accentRed;
        break;
      case 'PARTIAL':
        bgColor = const Color(0xFFFFF4DE);
        txtColor = _C.accentOrange;
        break;
      case 'VOID':
        bgColor = Colors.grey.shade200;
        txtColor = Colors.grey.shade600;
        label = 'VOID';
        break;
      default:
        bgColor = _C.divider;
        txtColor = _C.textGrey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(20)),
      child: Text(
        label.toUpperCase(),
        style: AppTextStyles.bold11.copyWith(color: txtColor, fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: 0.5),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 80),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: _C.divider)),
            child: const Icon(Icons.receipt_long_rounded, size: 60, color: _C.textGrey),
          ),
          const SizedBox(height: 24),
          Text("Belum Ada Invoice", style: AppTextStyles.heading5.copyWith(fontSize: 20, fontWeight: FontWeight.w700, color: _C.primaryBlack)),
          const SizedBox(height: 8),
          Text("Daftar tagihan masih kosong. Buat invoice\npertama Anda sekarang.", textAlign: TextAlign.center, style: AppTextStyles.bodyMedium.copyWith(fontSize: 14, color: _C.textGrey)),
          const SizedBox(height: 32),
          _buildCreateButton(),
        ]),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, color: _C.accentRed, size: 48),
          const SizedBox(height: 16),
          Text(_error!, style: AppTextStyles.bodyMedium, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _fetchInvoices,
            icon: const Icon(Icons.refresh),
            label: const Text("Coba Lagi"),
            style: OutlinedButton.styleFrom(foregroundColor: _C.primaryBlack),
          ),
        ]),
      ),
    );
  }

  Widget _buildShimmerTable(bool isMobile) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[200]!,
      highlightColor: Colors.white,
      child: Container(
        width: double.infinity,
        height: isMobile ? 500 : 400,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  String _formatCurrency(num value) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(value);
  }

  /// Bangun InvoiceTaxItem dari data penjualan.
  /// Backend terkadang mengirim `pajakTransaksi[].jumlah = 0` meskipun
  /// `jumlahPajakTransaksi` totalnya benar (misal 1650).
  /// Fungsi ini menghitung ulang jumlah per pajak secara proporsional.
  List<InvoiceTaxItem> _buildTaxItems(Penjualan inv) {
    if (inv.pajakTransaksi.isEmpty) return [];

    final totalPajakTrx = inv.jumlahPajakTransaksi;
    final entries = inv.pajakTransaksi;

    // Cek apakah semua jumlah = 0 (Bug backend: jumlah tidak di-set)
    final allZero = entries.every((t) {
      final j = t['jumlah'];
      return j == null || (j is num && j == 0);
    });

    if (allZero && totalPajakTrx > 0 && entries.isNotEmpty) {
      // Hitung subtotal produk (sebelum pajak transaksi)
      final subtotal = inv.itemPenjualan.fold<double>(0, (s, ip) => s + ip.totalharga);

      // Hitung total tarif untuk distribusi proporsional
      double totalTarif = 0;
      for (final t in entries) {
        final tarif = (t['tarifPajak'] is num) ? (t['tarifPajak'] as num).toDouble() : 0.0;
        totalTarif += tarif;
      }

      return entries.map((t) {
        final tarif = (t['tarifPajak'] is num) ? (t['tarifPajak'] as num).toDouble() : 0.0;
        // Distribusi proporsional berdasarkan tarif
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

    // Normal case: backend sudah kirim jumlah yang benar
    return entries.map((t) => InvoiceTaxItem(
      namaPajak: t['namaPajak']?.toString() ?? 'Pajak',
      tarif: (t['tarifPajak'] is num) ? (t['tarifPajak'] as num).toDouble() : 0,
      model: t['model']?.toString() ?? 'Eksklusif',
      jumlah: (t['jumlah'] is num) ? (t['jumlah'] as num).round() : 0,
    )).toList();
  }

  void _openInvoiceDetail(Penjualan inv) {
    HapticFeedback.lightImpact();

    Log.d('InvoiceDashboard._openDetail', '╔═════════════════════════════════════════╗');
    Log.d('InvoiceDashboard._openDetail', '║ MEMBUKA DETAIL INVOICE                  ║');
    Log.d('InvoiceDashboard._openDetail', '╚═════════════════════════════════════════╝');
    Log.d('InvoiceDashboard._openDetail', '📝 Invoice: ${inv.noReferensi}');
    Log.d('InvoiceDashboard._openDetail', '📝 Pelanggan: ${inv.namaPelanggan}');
    Log.d('InvoiceDashboard._openDetail', '📝 TotalTagihan: ${inv.totalTagihan}');
    Log.d('InvoiceDashboard._openDetail', '📝 TotalDibayar: ${inv.totalDibayar}');
    Log.d('InvoiceDashboard._openDetail', '📝 SisaTagihan: ${inv.sisaTagihan}');
    Log.d('InvoiceDashboard._openDetail', '📝 JumlahPajakTransaksi: ${inv.jumlahPajakTransaksi}');
    Log.d('InvoiceDashboard._openDetail', '📝 JumlahDiskonTransaksi: ${inv.jumlahDiskonTransaksi}');
    Log.d('InvoiceDashboard._openDetail', '📝 PajakTransaksi entries: ${inv.pajakTransaksi.length}');
    for (final t in inv.pajakTransaksi) {
      Log.d('InvoiceDashboard._openDetail', '  💰 ${t['namaPajak']} (${t['tarifPajak']}%) = Rp ${t['jumlah']}  model=${t['model']}');
    }
    Log.d('InvoiceDashboard._openDetail', '📝 Items: ${inv.itemPenjualan.length}');
    for (final ip in inv.itemPenjualan) {
      Log.d('InvoiceDashboard._openDetail', '  🛒 ${ip.namaProduk} ×${ip.jumlah} | sub=${ip.subTotal} | diskon=${ip.jumlahDiskon} | pajak=${ip.jumlahPajak} | total=${ip.totalharga}');
    }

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
      // Map pajak transaksi — handle backend yang kirim jumlah=0 per entry
      // tapi punya jumlahPajakTransaksi total yang benar
      taxes: _buildTaxItems(inv),
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => InvoiceDetailScreen(data: data)),
    ).then((_) => _fetchInvoices());
  }
}
