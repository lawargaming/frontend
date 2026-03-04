import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:intl/intl.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:gap/gap.dart';
import 'package:shimmer/shimmer.dart';

// [NEW] EXPORT & PRINTING PACKAGES
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:csv/csv.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';

// SERVICES
import 'package:produk_coba_coba/services/booking_service.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/services/pelanggan_service.dart';

// MODELS
import 'package:produk_coba_coba/src/akses_booking/models/aset.dart';
import 'package:produk_coba_coba/src/akses_booking/models/sesi_booking.dart';
import 'package:produk_coba_coba/src/modul_pelanggan/models/pelanggan.dart';

class RiwayatSesiTab extends StatefulWidget {
  final String tenantID;
  final DateTime selectedDate;
  const RiwayatSesiTab({super.key, required this.tenantID, required this.selectedDate});

  @override
  State<RiwayatSesiTab> createState() => _RiwayatSesiTabState();
}

class _RiwayatSesiTabState extends State<RiwayatSesiTab> {
  // Services
  final AsetBookingService _service = AsetBookingService();
  final AccountingService _accountingService = AccountingService();
  final PelangganService _pelangganService = PelangganService();

  // Data State
  bool _isLoading = true;
  List<SesiBooking> _allBookings = [];
  List<SesiBooking> _filteredBookings = [];

  final Map<String, Pelanggan> _pelangganMap = {};
  final Map<String, Aset> _asetMap = {};

  // Colors Palette (Dark Theme from Mockup)
  final Color _bgScaffold = Colors.white; // Background Luar Dashboard
  final Color _cardBg = const Color(0xFF424242); // Background Kartu Gelap (Slightly lighter than header)
  final Color _tableHeaderBg = const Color(0xFF2B2B2B); // Header tabel lebih gelap
  final Color _primaryText = Colors.white;
  final Color _secondaryText = const Color(0xFFE0E0E0);
  final Color _dividerColor = const Color(0xFFE0E0E0); // Garis putih pembatas
  final Color _accentColor = Colors.white;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    super.dispose();
  }



  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // Dihapus 600ms delay agar data dari cache / local isolate bisa ter-render instant (0ms)

      final results = await Future.wait([
        _service.getBooking(widget.tenantID, date: widget.selectedDate), // [OPTIMIZED] Server-Side Date Filtering
        _service.getAset(widget.tenantID),
      ]);

      final filtered = results[0] as List<SesiBooking>;
      final allAsets = results[1] as List<Aset>;

      for (var aset in allAsets) {
        if (aset.id != null) _asetMap[aset.id!] = aset;
      }

      filtered.sort((a, b) => b.waktuMulai.compareTo(a.waktuMulai));

      if (mounted) {
        setState(() {
          _allBookings = filtered;
          _filteredBookings = filtered;
          _isLoading = false;
        });
        _fetchCustomerDetails(filtered);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchCustomerDetails(List<SesiBooking> bookings) async {
    if (bookings.isEmpty) return;
    try {
      final allPelanggan = await _pelangganService.getAllPelanggan(widget.tenantID);
      final cacheMap = {for (var p in allPelanggan) p.id: p};

      for (var booking in bookings) {
        if (booking.penjualanID == null) continue;
        try {
          if (booking.dataPelanggan!.isNotEmpty && cacheMap.containsKey(booking.dataPelanggan)) {
            setState(() => _pelangganMap[booking.id!] = cacheMap[booking.dataPelanggan]!);
            continue;
          }
          final penjualanData = await _accountingService.getPenjualanByIdSimple(booking.penjualanID!);
          if (penjualanData != null && penjualanData is Map<String, dynamic>) {
            final rawPelanggan = penjualanData['dataPelanggan'];
            Pelanggan? p;
            if (rawPelanggan is Map<String, dynamic>) {
              p = Pelanggan(
                  id: rawPelanggan['_id'] ?? rawPelanggan['id'] ?? '',
                  namaPelanggan: rawPelanggan['namaPelanggan'] ?? 'Unknown',
                  tipePelanggan: rawPelanggan['tipePelanggan'] ?? 'umum',
                  tenantID: widget.tenantID
              );
            } else if (rawPelanggan is String) {
              p = cacheMap[rawPelanggan];
            }
            if (p != null && booking.id != null && mounted) {
              setState(() => _pelangganMap[booking.id!] = p!);
            }
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  // ===========================================================================
  // 🖨️ PDF & CSV GENERATOR
  // ===========================================================================

  Future<void> _exportCSV() async {
    try {
      List<List<dynamic>> rows = [];
      rows.add(["ID Booking", "Waktu", "Pelanggan", "Tipe Pelanggan", "Aset/Unit", "Durasi (Menit)", "Total Biaya", "Status"]);

      for (var b in _filteredBookings) {
        final p = _pelangganMap[b.id];
        final a = _asetMap[b.asetID];
        rows.add([
          b.id?.substring(0,6) ?? "-",
          DateFormat('HH:mm').format(b.waktuMulai.toLocal()),
          p?.namaPelanggan ?? "-",
          p?.tipePelanggan ?? "-",
          a?.namaAset ?? "-",
          b.durasiMenit,
          b.totalBiaya,
          b.status
        ]);
      }

      String csvData = const ListToCsvConverter().convert(rows);
      final directory = await getTemporaryDirectory();
      final path = "${directory.path}/Laporan_Sesi_${DateFormat('yyyyMMdd').format(widget.selectedDate)}.csv";
      final file = File(path);
      await file.writeAsString(csvData);
      await Share.shareXFiles([XFile(path)], text: 'Laporan Booking CSV');
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal export CSV: $e")));
    }
  }

  Future<void> _printInvoice(SesiBooking booking) async {
    final doc = pw.Document();
    final pelanggan = _pelangganMap[booking.id];
    final aset = _asetMap[booking.asetID];
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm');
    final fontRegular = await PdfGoogleFonts.poppinsRegular();
    final fontBold = await PdfGoogleFonts.poppinsBold();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(10),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(child: pw.Text("RENTAL & BOOKING", style: pw.TextStyle(font: fontBold, fontSize: 14))),
              pw.Center(child: pw.Text("INVOICE", style: pw.TextStyle(font: fontRegular, fontSize: 10, color: PdfColors.blue))),
              pw.Divider(thickness: 0.5),
              _buildPdfRow("No", booking.id?.substring(0, 6).toUpperCase() ?? "-", fontBold),
              _buildPdfRow("Tgl", dateFormat.format(booking.waktuMulai.toLocal()), fontRegular),
              _buildPdfRow("Cust", pelanggan?.namaPelanggan ?? "Umum", fontRegular),
              pw.SizedBox(height: 10),
              pw.Text("Detail:", style: pw.TextStyle(font: fontBold, fontSize: 10)),
              _buildPdfRow(aset?.namaAset ?? "-", "${booking.durasiMenit} Menit", fontRegular),
              pw.SizedBox(height: 5),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text("TOTAL", style: pw.TextStyle(font: fontBold, fontSize: 12)),
                    pw.Text(currency.format(booking.totalBiaya ?? 0), style: pw.TextStyle(font: fontBold, fontSize: 12)),
                  ]
              ),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 10),
              pw.Center(child: pw.Text("Terima Kasih", style: pw.TextStyle(font: fontRegular, fontSize: 9, color: PdfColors.grey700))),
            ],
          );
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => doc.save(), name: 'Struk_${booking.id}');
  }

  Future<void> _printDailyReport() async {
    final doc = pw.Document();
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: '', decimalDigits: 0);
    final dateStr = DateFormat('dd MMMM yyyy', 'id_ID').format(widget.selectedDate);
    final fontRegular = await PdfGoogleFonts.poppinsRegular();
    final fontBold = await PdfGoogleFonts.poppinsBold();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: fontRegular, bold: fontBold),
        build: (pw.Context context) {
          return [
            pw.Header(level: 0, child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text("Laporan Harian", style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.Text(dateStr, style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey)),
            ])),
            pw.SizedBox(height: 20),
            pw.Table.fromTextArray(
                headers: ["Waktu", "Pelanggan", "Unit", "Durasi", "Total"],
                data: _filteredBookings.map((b) => [
                  DateFormat('HH:mm').format(b.waktuMulai.toLocal()),
                  _pelangganMap[b.id]?.namaPelanggan ?? "-",
                  _asetMap[b.asetID]?.namaAset ?? "-",
                  "${b.durasiMenit}m",
                  currency.format(b.totalBiaya ?? 0)
                ]).toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, font: fontBold),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
                cellStyle: pw.TextStyle(font: fontRegular, fontSize: 10)
            ),
          ];
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => doc.save(), name: 'Laporan_Harian_$dateStr');
  }

  pw.Widget _buildPdfRow(String label, String value, pw.Font font) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey700)),
          pw.Text(value, style: pw.TextStyle(font: font, fontSize: 10)),
        ],
      ),
    );
  }

  // ===========================================================================
  // UI BUILD 
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isMobile = constraints.maxWidth < 800;

        return Container(
          color: _bgScaffold, // Outer gap color
          padding: const EdgeInsets.all(24), // Margin luar
          child: Container(
            decoration: BoxDecoration(
                color: _cardBg, // Dark background
                borderRadius: BorderRadius.circular(16), 
                border: Border.all(color: _dividerColor, width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- HEADER SECTION ---
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                       Text("Riwayat Sesi", style: AppTextStyles.bodyLarge.copyWith(color: _primaryText, fontSize: 20, fontWeight: FontWeight.bold)),
                       _buildExportButton(),
                    ],
                  ),
                ),

                // --- CONTENT LIST ---
                Expanded(
                  child: _isLoading
                      ? _buildShimmerList()
                      : _filteredBookings.isEmpty
                      ? _buildEmptyState()
                      : isMobile
                      ? _buildMobileList()
                      : _buildDesktopTable(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- WIDGET KOMPONEN ---

  // _searchField removed to match mockup

  Widget _buildExportButton() {
    return InkWell(
      onTap: _exportCSV,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Text("Export CSV", style: AppTextStyles.bodyLarge.copyWith(fontSize: 13.0, color: _secondaryText)),
      ),
    );
  }

  // --- LOADING SHIMMER ---
  Widget _buildShimmerList() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: 6,
        separatorBuilder: (_, __) => const Gap(16),
        itemBuilder: (_, __) => Container(
          height: 60,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // --- DESKTOP TABLE ---
  Widget _buildDesktopTable() {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp. ', decimalDigits: 2);
    final DateFormat formatterObj = DateFormat('dd MMMM yyyy', 'id_ID');

    return Padding(
      padding: const EdgeInsets.only(left: 24, right: 24, bottom: 24),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: _dividerColor, width: 1.5),
          borderRadius: BorderRadius.circular(8),
        ),
        clipBehavior: Clip.antiAlias, // Clips table edges neatly into rounded border
        child: Theme(
          data: Theme.of(context).copyWith(
            dividerColor: _dividerColor, // Tabel Line Warna terang
          ),
          child: DataTable2(
            columnSpacing: 12,
            horizontalMargin: 24, 
            minWidth: 900,
            headingRowColor: WidgetStateProperty.all(_tableHeaderBg),
            headingTextStyle: AppTextStyles.bodyLarge.copyWith(color: _primaryText, fontSize: 13, fontWeight: FontWeight.bold),
            dataRowColor: WidgetStateProperty.all(_cardBg),
            dividerThickness: 1.5,
      
        columns: const [
          DataColumn2(label: Center(child: Text('Tanggal')), size: ColumnSize.L),
          DataColumn2(label: Center(child: Text('Pelanggan')), size: ColumnSize.L),
          DataColumn2(label: Center(child: Text('Aset')), size: ColumnSize.L),
          DataColumn2(label: Center(child: Text('Durasi')), size: ColumnSize.S),
          DataColumn2(label: Center(child: Text('Total')), size: ColumnSize.M),
          DataColumn2(label: Center(child: Text('Status')), size: ColumnSize.S),
        ],
      
        rows: _filteredBookings.map((b) {
          final pelanggan = _pelangganMap[b.id];
          final namaPelanggan = pelanggan?.namaPelanggan ?? "Memuat...";
          final asetObj = _asetMap[b.asetID];
          final namaAset = asetObj?.namaAset ?? "-";
          
          final localStart = b.waktuMulai.toLocal();
          final formattedDate = formatterObj.format(localStart); 
          
          final int duration = b.durasiMenit ?? 0;
          final String durasiString = (duration > 0 && duration % 60 == 0) ? "${duration ~/ 60} Jam" : "${duration} Menit";
      
          return DataRow(
            cells: [
              DataCell(Center(child: Text(formattedDate, style: AppTextStyles.bodyLarge.copyWith(fontSize: 13.0, color: _secondaryText)))),
              DataCell(Center(child: Text(namaPelanggan, style: AppTextStyles.bodyLarge.copyWith(fontSize: 13.0, color: _secondaryText)))),
              DataCell(Center(child: Text(namaAset, style: AppTextStyles.bodyLarge.copyWith(fontSize: 13.0, color: _secondaryText)))),
              DataCell(Center(child: Text(durasiString, style: AppTextStyles.bodyLarge.copyWith(fontSize: 13.0, color: _secondaryText)))),
              DataCell(Center(child: Text(currency.format(b.totalBiaya ?? 0), style: AppTextStyles.bodyLarge.copyWith(fontSize: 13.0, color: _secondaryText)))),
              DataCell(Center(child: _buildStatusBadge(b.status))),
            ],
          );
        }).toList(),
      ),
      ),
     ),
    );
  }

  // --- MOBILE LIST ---
  Widget _buildMobileList() {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp. ', decimalDigits: 2);
    final DateFormat formatterObj = DateFormat('dd MMMM yyyy HH:mm', 'id_ID');

    return ListView.separated(
      padding: const EdgeInsets.all(24), 
      itemCount: _filteredBookings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final b = _filteredBookings[index];
        final pelanggan = _pelangganMap[b.id];
        final namaPelanggan = pelanggan?.namaPelanggan ?? "Memuat...";
        final asetObj = _asetMap[b.asetID];
        final namaAset = asetObj?.namaAset ?? "-";
        
        final localStart = b.waktuMulai.toLocal();
        final formattedDate = formatterObj.format(localStart); 
        
        final int duration = b.durasiMenit ?? 0;
        final String durasiString = (duration > 0 && duration % 60 == 0) ? "${duration ~/ 60} Jam" : "${duration} Menit";

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _dividerColor), // Flat dark border
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(formattedDate, style: AppTextStyles.heading1.copyWith(color: _primaryText, fontSize: 14.0)),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.print_rounded, size: 20, color: Colors.white54),
                    onPressed: () => _printInvoice(b),
                  )
                ],
              ),
              const SizedBox(height: 8),
              Text("$namaPelanggan • $namaAset", style: AppTextStyles.bodyLarge.copyWith(fontSize: 13.0, color: _secondaryText)),
              const SizedBox(height: 12),
              Divider(height: 1, color: _dividerColor),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Text("Durasi: $durasiString", style: AppTextStyles.bodyLarge.copyWith(fontSize: 13.0, color: _secondaryText)),
                   Text(currency.format(b.totalBiaya ?? 0), style: AppTextStyles.heading1.copyWith(color: _primaryText, fontSize: 14.0)),
                ],
              ),
              const SizedBox(height: 12),
              _buildStatusBadge(b.status),
            ],
          ),
        );
      },
    );
  }

  // --- HELPERS ---

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_rounded, size: 64, color: Colors.grey[200]),
          const SizedBox(height: 16),
          Text("Belum ada transaksi", style: GoogleFonts.dmSans(color: Colors.grey[400], fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color text = Colors.white;
    String label = status.toUpperCase();

    // Map the status to Mockup styles
    switch (status.toLowerCase()) {
      case 'aktif':
        bg = const Color(0xFFC0CA33); // Yellow (PARTIAL approx)
        label = "PARTIAL"; // Forcing label to match mockup style 
        break;
      case 'selesai':
        bg = const Color(0xFF2E7D32); // Green (PAID approx)
        label = "PAID";
        break;
      case 'batal':
      case 'unpaid':
        bg = const Color(0xFFB71C1C); // Red (UNPAID approx)
        label = "UNPAID";
        break;
      default:
        bg = const Color(0xFF555555); // Fallback
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: AppTextStyles.bodyLarge.copyWith(color: text, fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }
}