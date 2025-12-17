import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:data_table_2/data_table_2.dart';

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

  final TextEditingController _searchCtrl = TextEditingController();

  // Colors Palette
  final Color _primaryText = const Color(0xFF1B254B);
  final Color _secondaryText = const Color(0xFFA3AED0);
  final Color _accentColor = const Color(0xFF4318FF);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _filterData(String query) {
    if (query.isEmpty) {
      setState(() => _filteredBookings = _allBookings);
      return;
    }
    final lowerQuery = query.toLowerCase();
    setState(() {
      _filteredBookings = _allBookings.where((b) {
        final pelangganName = _pelangganMap[b.id]?.namaPelanggan.toLowerCase() ?? "";
        final asetName = _asetMap[b.asetID]?.namaAset.toLowerCase() ?? "";
        return pelangganName.contains(lowerQuery) || asetName.contains(lowerQuery);
      }).toList();
    });
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _service.getBooking(widget.tenantID),
        _service.getAset(widget.tenantID),
      ]);

      final allBookings = results[0] as List<SesiBooking>;
      final allAsets = results[1] as List<Aset>;

      for (var aset in allAsets) {
        if (aset.id != null) _asetMap[aset.id!] = aset;
      }

      final filtered = allBookings.where((b) {
        final startLocal = b.waktuMulai.toLocal();
        return startLocal.year == widget.selectedDate.year &&
            startLocal.month == widget.selectedDate.month &&
            startLocal.day == widget.selectedDate.day;
      }).toList();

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
  // 🖨️ PDF & CSV GENERATOR FUNCTIONS (REVISED)
  // ===========================================================================

  // 1. Generate & Share CSV (Excel)
  Future<void> _exportCSV() async {
    try {
      List<List<dynamic>> rows = [];

      // Header CSV
      rows.add([
        "ID Booking",
        "Waktu",
        "Pelanggan",
        "Tipe Pelanggan",
        "Aset/Unit",
        "Durasi (Menit)",
        "Total Biaya",
        "Status"
      ]);

      // Data Rows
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

      // Save to temp file and Share
      final directory = await getTemporaryDirectory();
      // Gunakan nama file unik agar tidak bentrok
      final path = "${directory.path}/Laporan_Sesi_${DateTime.now().millisecondsSinceEpoch}.csv";
      final file = File(path);
      await file.writeAsString(csvData);

      // ShareXFiles adalah metode terbaru share_plus v10
      await Share.shareXFiles([XFile(path)], text: 'Laporan Booking CSV');

    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal export CSV: $e")));
    }
  }

  // 2. Generate PDF Invoice (Fixed Font & Unicode)
  Future<void> _printInvoice(SesiBooking booking) async {
    // [CONFIG] DEBUG MODE
    const bool isDebug = kDebugMode;

    // 1. Console Debugging
    if (isDebug) {
      print("🖨️ [PRINT-DEBUG] Memulai proses cetak Struk...");
      print("   - ID: ${booking.id}");
    }

    final doc = pw.Document();

    final pelanggan = _pelangganMap[booking.id];
    final aset = _asetMap[booking.asetID];
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm');

    // [FIX] Menggunakan Google Fonts agar support Unicode & Desain Bagus
    // Pastikan internet aktif di Emulator saat pertama kali print untuk download font
    final fontRegular = await PdfGoogleFonts.poppinsRegular();
    final fontBold = await PdfGoogleFonts.poppinsBold();

    // 2. Visual Debug Helper
    pw.Widget debugContainer(pw.Widget child, {PdfColor color = PdfColors.red}) {
      if (!isDebug) return child;
      return pw.Container(
        decoration: pw.BoxDecoration(border: pw.Border.all(color: color, width: 0.5)),
        child: child,
      );
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80, // Kertas Struk 80mm
        margin: const pw.EdgeInsets.all(10),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              debugContainer(
                pw.Center(child: pw.Text("RENTAL & BOOKING", style: pw.TextStyle(font: fontBold, fontSize: 14))),
              ),
              debugContainer(
                pw.Center(child: pw.Text("INVOICE", style: pw.TextStyle(font: fontRegular, fontSize: 10))),
                color: PdfColors.blue,
              ),
              pw.Divider(thickness: 0.5),

              // Info Utama
              debugContainer(
                  pw.Column(
                      children: [
                        _buildPdfRow("No", booking.id?.substring(0, 6).toUpperCase() ?? "-", fontBold),
                        _buildPdfRow("Tgl", dateFormat.format(booking.waktuMulai.toLocal()), fontRegular),
                        _buildPdfRow("Cust", pelanggan?.namaPelanggan ?? "Umum", fontRegular),
                      ]
                  )
              ),
              pw.SizedBox(height: 10),

              // Detail Item
              pw.Text("Detail:", style: pw.TextStyle(font: fontBold, fontSize: 10)),
              debugContainer(
                  pw.Column(
                      children: [
                        _buildPdfRow(aset?.namaAset ?? "-", "${booking.durasiMenit} Menit", fontRegular),
                        _buildPdfRow("Status", booking.status.toUpperCase(), fontRegular),
                      ]
                  ),
                  color: PdfColors.green
              ),

              pw.SizedBox(height: 5),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),

              // Total
              debugContainer(
                  pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text("TOTAL", style: pw.TextStyle(font: fontBold, fontSize: 12)),
                        pw.Text(currency.format(booking.totalBiaya ?? 0), style: pw.TextStyle(font: fontBold, fontSize: 12)),
                      ]
                  ),
                  color: PdfColors.orange
              ),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),

              pw.SizedBox(height: 10),

              // Footer
              debugContainer(
                pw.Center(child: pw.Text("Terima Kasih", style: pw.TextStyle(font: fontRegular, fontSize: 9, color: PdfColors.grey700))),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: 'Struk_${booking.id}',
    );
  }

  // 3. Generate PDF Report (Rekap Harian - A4 - Fixed Fonts)
  Future<void> _printDailyReport() async {
    final doc = pw.Document();
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: '', decimalDigits: 0);
    final dateStr = DateFormat('dd MMMM yyyy', 'id_ID').format(widget.selectedDate);

    // [FIX] Load Google Fonts
    final fontRegular = await PdfGoogleFonts.poppinsRegular();
    final fontBold = await PdfGoogleFonts.poppinsBold();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(
          base: fontRegular,
          bold: fontBold,
        ),
        build: (pw.Context context) {
          return [
            pw.Header(
                level: 0,
                child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text("Laporan Harian Booking", style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
                      pw.Text(dateStr, style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey)),
                    ]
                )
            ),
            pw.SizedBox(height: 20),

            // Tabel PDF
            pw.Table.fromTextArray(
                headers: ["Waktu", "Pelanggan", "Unit", "Durasi", "Status", "Total"],
                data: _filteredBookings.map((b) {
                  final p = _pelangganMap[b.id];
                  final a = _asetMap[b.asetID];
                  return [
                    DateFormat('HH:mm').format(b.waktuMulai.toLocal()),
                    p?.namaPelanggan ?? "-",
                    a?.namaAset ?? "-",
                    "${b.durasiMenit}m",
                    b.status.toUpperCase(),
                    currency.format(b.totalBiaya ?? 0)
                  ];
                }).toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, font: fontBold),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
                cellStyle: pw.TextStyle(font: fontRegular, fontSize: 10),
                cellAlignments: {
                  0: pw.Alignment.centerLeft,
                  5: pw.Alignment.centerRight,
                }
            ),

            pw.SizedBox(height: 20),
            pw.Divider(),
            pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text("Total Pendapatan:   ", style: pw.TextStyle(fontSize: 12, font: fontRegular)),
                  pw.Text(
                      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(
                          _filteredBookings.fold(0.0, (sum, item) => sum + (item.totalBiaya ?? 0))
                      ),
                      style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, font: fontBold)
                  )
                ]
            )
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: 'Laporan_Harian_$dateStr',
    );
  }

  // Helper Row PDF (Updated with Font Support)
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
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Container(
      margin: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE0E5F2).withOpacity(0.5),
              blurRadius: 20,
              offset: const Offset(0, 10),
            )
          ]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // HEADER & SEARCH & EXPORT BUTTONS
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Riwayat Sesi", style: GoogleFonts.dmSans(color: _primaryText, fontSize: 18, fontWeight: FontWeight.bold)),
                      Text("${_filteredBookings.length} Transaksi ditemukan", style: GoogleFonts.dmSans(color: _secondaryText, fontSize: 12)),
                    ],
                  ),
                ),

                // Search Field
                Container(
                  width: MediaQuery.of(context).size.width > 600 ? 250 : 120,
                  height: 40,
                  decoration: BoxDecoration(color: const Color(0xFFF4F7FE), borderRadius: BorderRadius.circular(50)),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: _filterData,
                    style: GoogleFonts.dmSans(fontSize: 13),
                    decoration: InputDecoration(
                        hintText: "Cari...",
                        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                        prefixIcon: Icon(Icons.search_rounded, size: 18, color: Colors.grey[400]),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10)
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // EXPORT MENU (Pop Up)
                PopupMenuButton<String>(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: _accentColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.file_download_outlined, color: _accentColor, size: 20),
                  ),
                  tooltip: "Export Data",
                  onSelected: (value) {
                    if (value == 'csv') _exportCSV();
                    if (value == 'pdf') _printDailyReport();
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'csv',
                      child: Row(children: [Icon(Icons.table_chart_outlined, size: 18, color: Colors.green), SizedBox(width: 10), Text("Export Excel (CSV)")]),
                    ),
                    const PopupMenuItem(
                      value: 'pdf',
                      child: Row(children: [Icon(Icons.picture_as_pdf_outlined, size: 18, color: Colors.red), SizedBox(width: 10), Text("Cetak Laporan PDF")]),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: Color(0xFFF1F3F5)),

          // TABLE CONTENT
          Expanded(
            child: _filteredBookings.isEmpty
                ? _buildEmptyState()
                : LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 800) {
                  return _buildMobileList();
                } else {
                  return _buildDesktopTable();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- DESKTOP TABLE ---
  Widget _buildDesktopTable() {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return DataTable2(
      columnSpacing: 12,
      horizontalMargin: 20,
      minWidth: 900,
      headingRowColor: MaterialStateProperty.all(const Color(0xFFF8FAFC)),
      headingTextStyle: GoogleFonts.dmSans(color: _secondaryText, fontSize: 12, fontWeight: FontWeight.bold),
      dataRowColor: MaterialStateProperty.all(Colors.white),
      dividerThickness: 0.5,

      columns: const [
        DataColumn2(label: Text('WAKTU'), size: ColumnSize.S),
        DataColumn2(label: Text('PELANGGAN'), size: ColumnSize.L),
        DataColumn2(label: Text('ASET / UNIT'), size: ColumnSize.M),
        DataColumn2(label: Text('DURASI'), size: ColumnSize.S),
        DataColumn2(label: Text('TOTAL'), size: ColumnSize.M, numeric: true),
        DataColumn2(label: Text('STATUS'), size: ColumnSize.S),
        DataColumn2(label: Text('AKSI'), size: ColumnSize.S),
      ],

      rows: _filteredBookings.map((b) {
        final pelanggan = _pelangganMap[b.id];
        final namaPelanggan = pelanggan?.namaPelanggan ?? "Memuat...";
        final asetObj = _asetMap[b.asetID];
        final namaAset = asetObj?.namaAset ?? "-";
        final localStart = b.waktuMulai.toLocal();

        return DataRow(
          cells: [
            DataCell(Text(DateFormat('HH:mm').format(localStart), style: GoogleFonts.dmSans(color: _primaryText, fontWeight: FontWeight.w600))),

            DataCell(Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: _accentColor.withOpacity(0.1),
                  child: Text(namaPelanggan.isNotEmpty ? namaPelanggan[0] : 'U',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _accentColor)),
                ),
                const SizedBox(width: 10),
                Text(namaPelanggan, style: GoogleFonts.dmSans(color: _primaryText, fontWeight: FontWeight.w500)),
              ],
            )),

            DataCell(Text(namaAset, style: GoogleFonts.dmSans(color: _secondaryText))),

            DataCell(Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(6)),
              child: Text("${b.durasiMenit ?? '-'}m", style: GoogleFonts.dmSans(fontSize: 11, color: Colors.grey[700])),
            )),

            DataCell(Text(currency.format(b.totalBiaya ?? 0), style: GoogleFonts.dmSans(color: const Color(0xFF10B981), fontWeight: FontWeight.bold))),

            DataCell(_buildStatusBadge(b.status)),

            // ACTION: Print Struk Individual
            DataCell(IconButton(
              icon: const Icon(Icons.print_rounded, size: 18, color: Colors.grey),
              onPressed: () => _printInvoice(b),
              tooltip: "Cetak Struk",
            )),
          ],
        );
      }).toList(),
    );
  }

  // --- MOBILE LIST ---
  Widget _buildMobileList() {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredBookings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final b = _filteredBookings[index];
        final pelanggan = _pelangganMap[b.id];
        final namaPelanggan = pelanggan?.namaPelanggan ?? "Memuat...";
        final asetObj = _asetMap[b.asetID];
        final namaAset = asetObj?.namaAset ?? "-";
        final localStart = b.waktuMulai.toLocal();

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: const Color(0xFFF4F7FE), borderRadius: BorderRadius.circular(12)),
                        child: Icon(Icons.person_rounded, size: 20, color: _accentColor),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(namaPelanggan, style: GoogleFonts.dmSans(color: _primaryText, fontWeight: FontWeight.bold, fontSize: 14)),
                          Text(namaAset, style: GoogleFonts.dmSans(color: _secondaryText, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                  // Print Button Mobile
                  IconButton(
                    icon: const Icon(Icons.print, size: 20, color: Colors.grey),
                    onPressed: () => _printInvoice(b),
                  )
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: Color(0xFFF1F3F5)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.access_time_filled_rounded, size: 14, color: _secondaryText),
                      const SizedBox(width: 6),
                      Text("${DateFormat('HH:mm').format(localStart)} • ${b.durasiMenit}m",
                          style: GoogleFonts.dmSans(color: _secondaryText, fontSize: 12, fontWeight: FontWeight.w500)),
                    ],
                  ),
                  Text(currency.format(b.totalBiaya ?? 0),
                      style: GoogleFonts.dmSans(color: const Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              )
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
    Color text;
    String label = status.toUpperCase();

    switch (status.toLowerCase()) {
      case 'aktif':
        bg = const Color(0xFFE0F2FE); text = const Color(0xFF0284C7); break;
      case 'selesai':
        bg = const Color(0xFFDCFCE7); text = const Color(0xFF16A34A); break;
      case 'batal':
        bg = const Color(0xFFFEE2E2); text = const Color(0xFFDC2626); break;
      default:
        bg = const Color(0xFFF1F5F9); text = const Color(0xFF64748B);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: GoogleFonts.dmSans(color: text, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}