import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:intl/intl.dart';
import 'package:gap/gap.dart';

import 'package:shimmer/shimmer.dart';

// =============================================================================
// INVOICE DATA — passed from InvoiceScreen
// =============================================================================
class InvoiceData {
  final String pelanggan;
  final DateTime tanggalInvoice;
  final DateTime jatuhTempo;
  final String nomorReferensi;
  final List<InvoiceLineItem> items;
  final List<InvoiceTaxItem> taxes;

  const InvoiceData({
    required this.pelanggan,
    required this.tanggalInvoice,
    required this.jatuhTempo,
    required this.nomorReferensi,
    required this.items,
    this.taxes = const [],
  });

  int get subtotal => items.fold(0, (sum, item) => sum + item.subtotal);
  int get totalPajak => taxes.fold(0, (sum, t) => sum + t.jumlah);
  int get total => subtotal + totalPajak;
}

/// Satu baris pajak di invoice (misal: PPN 10% → Rp 2.500)
class InvoiceTaxItem {
  final String namaPajak;
  final double tarif;
  final String model;     // Inklusif / Eksklusif / Compound
  final int jumlah;       // Nominal pajak (Rupiah)

  const InvoiceTaxItem({
    required this.namaPajak,
    required this.tarif,
    this.model = 'Eksklusif',
    required this.jumlah,
  });

  String get tarifLabel => '${tarif.toStringAsFixed(tarif.truncateToDouble() == tarif ? 0 : 1)}%';
}

class InvoiceLineItem {
  final String nama;
  final String kategori;
  final int harga;
  final int qty;

  const InvoiceLineItem({
    required this.nama,
    required this.kategori,
    required this.harga,
    required this.qty,
  });

  int get subtotal => harga * qty;
}

// =============================================================================
// COLORS
// =============================================================================
class _Colors {
  static const Color bgScaffold   = Color(0xFFF4F7FE);
  static const Color primaryBlack = Color(0xFF1B254B);
  static const Color accentBlue   = Color(0xFF4318FF);
  static const Color accentGreen  = Color(0xFF05CD99);
  static const Color accentRed    = Color(0xFFEE5D50);
  static const Color accentOrange = Color(0xFFFFB547);
  static const Color textGrey     = Color(0xFFA3AED0);
  static const Color cardDark     = Color(0xFF1B2559);
  static const Color divider      = Color(0xFFE9EDF7);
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  String _formatRp(int value) {
    final f = NumberFormat('#,##0', 'id_ID');
    return 'Rp ${f.format(value)}';
  }

  String _formatDate(DateTime d) => DateFormat('dd MMMM yyyy', 'id_ID').format(d);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLargeScreen = screenWidth >= 800;
    final invoiceNo = "INV-${DateFormat('yyyyMMdd').format(widget.data.tanggalInvoice)}-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}";

    return Scaffold(
      backgroundColor: _Colors.bgScaffold,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: _isLoading ? Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 200, height: 24, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4))),
        ) : Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _Colors.accentGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.check_circle_rounded, color: _Colors.accentGreen, size: 20),
            ),
            const Gap(12),
            Expanded(
              child: Text(
                "Invoice Berhasil Diterbitkan",
                style: AppTextStyles.dmSansBold.copyWith(fontSize: 15.0, color: _Colors.primaryBlack),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          _isLoading ? Shimmer.fromColors(
            baseColor: Colors.grey.shade300,
            highlightColor: Colors.grey.shade100,
            child: Container(margin: const EdgeInsets.only(right: 16), width: 70, height: 26, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8))),
          ) : Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _Colors.accentOrange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              "UNPAID",
              style: AppTextStyles.dmSansBold.copyWith(fontSize: 12.0, color: _Colors.accentOrange),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isLargeScreen ? 700 : double.infinity),
          child: _isLoading ? _buildInvoiceSkeleton(isLargeScreen: isLargeScreen) : SingleChildScrollView(
            padding: EdgeInsets.all(isLargeScreen ? 32 : 16),
            child: Column(
              children: [
                // ── INVOICE CARD ──
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(isLargeScreen ? 32 : 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── HEADER ──
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("INVOICE", style: GoogleFonts.dmSans(fontSize: 28, fontWeight: FontWeight.w900, color: _Colors.primaryBlack, letterSpacing: 2)),
                                const Gap(4),
                                Text(invoiceNo, style: AppTextStyles.dmSansW600.copyWith(fontSize: 14.0, color: _Colors.accentBlue)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _Colors.accentBlue.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.receipt_long_rounded, size: 28, color: _Colors.accentBlue),
                          ),
                        ],
                      ),

                      const Gap(24),
                      Divider(color: _Colors.divider),
                      const Gap(16),

                      // ── INFO SECTION ──
                      if (isLargeScreen)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _infoColumn("Pelanggan", widget.data.pelanggan)),
                            Expanded(child: _infoColumn("Tanggal Invoice", _formatDate(widget.data.tanggalInvoice))),
                            Expanded(child: _infoColumn("Jatuh Tempo", _formatDate(widget.data.jatuhTempo))),
                            if (widget.data.nomorReferensi.isNotEmpty)
                              Expanded(child: _infoColumn("No. Referensi", widget.data.nomorReferensi)),
                          ],
                        )
                      else
                        Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: _infoColumn("Pelanggan", widget.data.pelanggan)),
                                Expanded(child: _infoColumn("Tanggal", _formatDate(widget.data.tanggalInvoice))),
                              ],
                            ),
                            const Gap(12),
                            Row(
                              children: [
                                Expanded(child: _infoColumn("Jatuh Tempo", _formatDate(widget.data.jatuhTempo))),
                                if (widget.data.nomorReferensi.isNotEmpty)
                                  Expanded(child: _infoColumn("No. Referensi", widget.data.nomorReferensi)),
                              ],
                            ),
                          ],
                        ),

                      const Gap(24),

                      // ── ITEMS TABLE ──
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _Colors.divider),
                        ),
                        child: Column(
                          children: [
                            // Table Header
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: _Colors.cardDark,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
                              ),
                              child: Row(
                                children: [
                                  Expanded(flex: 4, child: Text("Item", style: _headerTextStyle)),
                                  Expanded(flex: 1, child: Text("Qty", style: _headerTextStyle, textAlign: TextAlign.center)),
                                  Expanded(flex: 2, child: Text("Harga", style: _headerTextStyle, textAlign: TextAlign.right)),
                                  Expanded(flex: 2, child: Text("Subtotal", style: _headerTextStyle, textAlign: TextAlign.right)),
                                ],
                              ),
                            ),

                            // Table Rows
                            ...widget.data.items.map((item) {
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  border: Border(bottom: BorderSide(color: _Colors.divider)),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 4,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(item.nama, style: AppTextStyles.dmSansBold.copyWith(fontSize: 13.0, color: _Colors.primaryBlack)),
                                          const Gap(4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(color: _Colors.accentBlue.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                                            child: Text(item.kategori, style: AppTextStyles.dmSansBold.copyWith(fontSize: 10.0, color: _Colors.accentBlue)),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(flex: 1, child: Text("${item.qty}", style: AppTextStyles.dmSans14.copyWith(fontSize: 13.0, color: _Colors.primaryBlack), textAlign: TextAlign.center)),
                                    Expanded(flex: 2, child: Text(_formatRp(item.harga), style: AppTextStyles.dmSans14.copyWith(fontSize: 13.0, color: _Colors.textGrey), textAlign: TextAlign.right)),
                                    Expanded(flex: 2, child: Text(_formatRp(item.subtotal), style: AppTextStyles.dmSansBold.copyWith(fontSize: 13.0, color: _Colors.primaryBlack), textAlign: TextAlign.right)),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),

                      const Gap(24),

                      // ── TOTALS ──
                      Align(
                        alignment: Alignment.centerRight,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 340),
                          child: Column(
                            children: [
                              // Subtotal
                              _summaryRow("Subtotal", _formatRp(widget.data.subtotal)),
                              const Gap(8),

                              // Dynamic Pajak Rows
                              ...widget.data.taxes.map((t) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _summaryRow("${t.namaPajak} (${t.tarifLabel})", _formatRp(t.jumlah)),
                                  )),

                              const Gap(16),
                              Divider(color: _Colors.divider),
                              const Gap(16),

                              // Total
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text("TOTAL", style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.w900, color: _Colors.primaryBlack, letterSpacing: 1)),
                                  Text(_formatRp(widget.data.total), style: GoogleFonts.dmSans(fontSize: 20, fontWeight: FontWeight.w900, color: _Colors.accentBlue)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const Gap(24),
                      Divider(color: _Colors.divider),
                      const Gap(12),

                      // ── FOOTER NOTE ──
                      Center(
                        child: Text(
                          "Invoice akan dikirim ke pelanggan melalui email/WhatsApp.",
                          style: AppTextStyles.dmSans14.copyWith(fontSize: 12.0, color: _Colors.textGrey, fontStyle: FontStyle.italic),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),

                const Gap(24),

                // ── ACTION BUTTONS ──
                _buildActionButtons(context, isLargeScreen),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── ACTION BUTTONS ──
  Widget _buildActionButtons(BuildContext context, bool isLargeScreen) {
    if (isLargeScreen) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildButton(
            context,
            icon: Icons.arrow_back_rounded,
            label: "Kembali",
            color: _Colors.textGrey,
            outlined: true,
            onTap: () => Navigator.pop(context),
          ),
          const Gap(16),
          _buildButton(
            context,
            icon: Icons.print_rounded,
            label: "Cetak Struk",
            color: _Colors.accentGreen,
            outlined: false,
            onTap: () {
              HapticFeedback.mediumImpact();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Fitur cetak struk akan segera hadir!", style: GoogleFonts.dmSans()),
                  backgroundColor: _Colors.accentGreen,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
          ),
          const Gap(16),
          _buildButton(
            context,
            icon: Icons.add_circle_outline_rounded,
            label: "Transaksi Baru",
            color: _Colors.accentBlue,
            outlined: false,
            onTap: () => Navigator.pop(context),
          ),
        ],
      );
    }

    // Mobile: stacked
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildButton(
                context,
                icon: Icons.arrow_back_rounded,
                label: "Kembali",
                color: _Colors.textGrey,
                outlined: true,
                onTap: () => Navigator.pop(context),
              ),
            ),
            const Gap(12),
            Expanded(
              flex: 2,
              child: _buildButton(
                context,
                icon: Icons.print_rounded,
                label: "Cetak Struk",
                color: _Colors.accentGreen,
                outlined: false,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Fitur cetak struk akan segera hadir!", style: GoogleFonts.dmSans()),
                      backgroundColor: _Colors.accentGreen,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        const Gap(12),
        SizedBox(
          width: double.infinity,
          child: _buildButton(
            context,
            icon: Icons.add_circle_outline_rounded,
            label: "Transaksi Baru",
            color: _Colors.accentBlue,
            outlined: false,
            onTap: () => Navigator.pop(context),
          ),
        ),
      ],
    );
  }

  Widget _buildButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required bool outlined,
    required VoidCallback onTap,
  }) {
    if (outlined) {
      return OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label, style: AppTextStyles.dmSansW600),
        style: OutlinedButton.styleFrom(
          foregroundColor: _Colors.primaryBlack,
          side: BorderSide(color: Colors.grey.shade300),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
    }
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label, style: AppTextStyles.dmSansBold),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 4,
        shadowColor: color.withOpacity(0.3),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Widget _buildInvoiceSkeleton({required bool isLargeScreen}) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(isLargeScreen ? 32 : 16),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade200,
        highlightColor: Colors.grey.shade50,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(isLargeScreen ? 32 : 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Placeholder
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(width: 150, height: 32, color: Colors.white),
                      const Gap(8),
                      Container(width: 200, height: 16, color: Colors.white),
                    ],
                  ),
                  Container(width: 56, height: 56, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
                ],
              ),
              const Gap(24),
              Divider(color: Colors.grey.shade300),
              const Gap(16),
              // Info Section Placeholder
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 80, height: 12, color: Colors.white), const Gap(6), Container(width: 120, height: 16, color: Colors.white)])),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 80, height: 12, color: Colors.white), const Gap(6), Container(width: 120, height: 16, color: Colors.white)])),
                ],
              ),
              const Gap(32),
              // Table Placeholder
              Container(width: double.infinity, height: 40, color: Colors.white),
              const Gap(8),
              Container(width: double.infinity, height: 60, color: Colors.white),
              Container(width: double.infinity, height: 60, color: Colors.white),
              const Gap(24),
              // Summary Placeholder
              Align(
                alignment: Alignment.centerRight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(width: 200, height: 16, color: Colors.white),
                    const Gap(8),
                    Container(width: 200, height: 16, color: Colors.white),
                    const Gap(16),
                    Container(width: 250, height: 24, color: Colors.white),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── HELPERS ──
  TextStyle get _headerTextStyle => AppTextStyles.dmSansBold.copyWith(fontSize: 12.0, color: Colors.white70, letterSpacing: 0.5);

  Widget _infoColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.dmSansBold.copyWith(fontSize: 11.0, color: _Colors.textGrey, letterSpacing: 0.5)),
        const Gap(4),
        Text(value, style: AppTextStyles.dmSansW600.copyWith(fontSize: 14.0, color: _Colors.primaryBlack)),
      ],
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.dmSans14.copyWith(fontSize: 14.0, color: _Colors.textGrey)),
        Text(value, style: AppTextStyles.dmSans14w500.copyWith(fontSize: 14.0, color: _Colors.primaryBlack)),
      ],
    );
  }

  Widget _kategoriChip(String kategori) {
    Color chipColor;
    switch (kategori.toLowerCase()) {
      case 'makanan': chipColor = _Colors.accentBlue; break;
      case 'minuman': chipColor = _Colors.accentGreen; break;
      case 'camilan': chipColor = _Colors.accentOrange; break;
      default: chipColor = _Colors.textGrey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: chipColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(kategori, style: AppTextStyles.dmSansW600.copyWith(fontSize: 10.0, color: chipColor)),
    );
  }
}
