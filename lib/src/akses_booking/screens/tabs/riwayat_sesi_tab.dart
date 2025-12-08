import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:produk_coba_coba/services/booking_service.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/services/pelanggan_service.dart';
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
  final AsetBookingService _service = AsetBookingService();
  final AccountingService _accountingService = AccountingService();
  final PelangganService _pelangganService = PelangganService();

  bool _isLoading = true;
  List<SesiBooking> _bookings = [];
  final Map<String, Pelanggan> _pelangganMap = {};
  final Map<String, Aset> _asetMap = {};

  @override
  void initState() {
    super.initState();
    _loadData();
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
        final start = b.waktuMulai.toLocal();
        return start.year == widget.selectedDate.year &&
            start.month == widget.selectedDate.month &&
            start.day == widget.selectedDate.day;
      }).toList();

      if (mounted) {
        setState(() {
          _bookings = filtered;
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
      final pMap = {for (var p in allPelanggan) p.id: p};

      for (var booking in bookings) {
        if (booking.penjualanID == null) continue;
        try {
          final penjualanData = await _accountingService.getPenjualanByIdSimple(booking.penjualanID!);
          if (penjualanData != null && penjualanData is Map<String, dynamic>) {
            final rawPelanggan = penjualanData['namaPelanggan'];
            Pelanggan? p;
            if (rawPelanggan is Map<String, dynamic>) {
              p = Pelanggan(
                  id: rawPelanggan['_id'] ?? rawPelanggan['id'],
                  namaPelanggan: rawPelanggan['namaPelanggan'] ?? 'Unknown',
                  tipePelanggan: rawPelanggan['tipePelanggan'] ?? 'umum',
                  tenantID: widget.tenantID
              );
            } else if (rawPelanggan is String) {
              p = pMap[rawPelanggan];
            }
            if (p != null && booking.id != null && mounted) {
              setState(() => _pelangganMap[booking.id!] = p!);
            }
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: Colors.white));

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: const Color(0xFF2C2C2C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.withOpacity(0.2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Riwayat Sesi", style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                if (_bookings.isNotEmpty)
                  TextButton.icon(
                      onPressed: (){},
                      icon: const Icon(Icons.download, size: 16, color: Colors.white70),
                      label: const Text("CSV", style: TextStyle(color: Colors.white70))
                  )
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.grey),

          // Content Responsive
          Expanded(
            child: _bookings.isEmpty
                ? Center(child: Text("Tidak ada riwayat sesi.", style: GoogleFonts.poppins(color: Colors.grey)))
                : LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 800) {
                  return _buildMobileList();
                } else {
                  return _buildDesktopTable(constraints.maxWidth);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- VIEW 1: DESKTOP/TABLET TABLE ---
  Widget _buildDesktopTable(double width) {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final headerStyle = GoogleFonts.poppins(color: Colors.grey[400], fontSize: 12, fontWeight: FontWeight.w600);
    final cellStyle = GoogleFonts.poppins(color: Colors.white, fontSize: 13);

    return SingleChildScrollView(
      child: SizedBox(
        width: width,
        child: DataTable(
          headingRowColor: MaterialStateProperty.all(Colors.white.withOpacity(0.05)),
          dataRowColor: MaterialStateProperty.resolveWith<Color?>((states) => Colors.transparent),
          columnSpacing: 20,
          horizontalMargin: 24,
          columns: [
            DataColumn(label: Text('JAM', style: headerStyle)),
            DataColumn(label: Text('PELANGGAN', style: headerStyle)),
            DataColumn(label: Text('ASET', style: headerStyle)),
            DataColumn(label: Text('DURASI', style: headerStyle)),
            DataColumn(label: Text('TOTAL', style: headerStyle)),
            DataColumn(label: Text('STATUS', style: headerStyle)),
          ],
          rows: _bookings.map((b) {
            final pelanggan = _pelangganMap[b.id];
            final namaPelanggan = pelanggan?.namaPelanggan ?? "Memuat...";
            final asetObj = _asetMap[b.asetID];
            final namaAset = asetObj?.namaAset ?? "-";

            return DataRow(
              cells: [
                DataCell(Text(DateFormat('HH:mm').format(b.waktuMulai), style: cellStyle)),
                DataCell(Row(
                  children: [
                    CircleAvatar(backgroundColor: Colors.grey[700], radius: 12, child: Text(namaPelanggan.isNotEmpty ? namaPelanggan[0] : 'U', style: const TextStyle(fontSize: 10, color: Colors.white))),
                    const SizedBox(width: 10),
                    Text(namaPelanggan, style: cellStyle.copyWith(fontWeight: FontWeight.w600)),
                  ],
                )),
                DataCell(Text(namaAset, style: cellStyle)),
                DataCell(Text("${b.durasiMenit}m", style: cellStyle)),
                DataCell(Text(currency.format(b.totalBiaya ?? 0), style: cellStyle.copyWith(color: Colors.greenAccent))),
                DataCell(_buildStatusBadge(b.status)),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  // --- VIEW 2: MOBILE CARD LIST ---
  Widget _buildMobileList() {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _bookings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final b = _bookings[index];
        final pelanggan = _pelangganMap[b.id];
        final namaPelanggan = pelanggan?.namaPelanggan ?? "Memuat...";
        final asetObj = _asetMap[b.asetID];
        final namaAset = asetObj?.namaAset ?? "-";

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      CircleAvatar(backgroundColor: Colors.white24, radius: 16, child: const Icon(Icons.person, size: 16, color: Colors.white)),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(namaPelanggan, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)),
                          Text(namaAset, style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                  _buildStatusBadge(b.status),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(color: Colors.white10),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("${DateFormat('HH:mm').format(b.waktuMulai)} • ${b.durasiMenit} Menit", style: const TextStyle(color: Colors.white70)),
                  Text(currency.format(b.totalBiaya ?? 0), style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color text;
    switch (status.toLowerCase()) {
      case 'aktif': bg = Colors.blue.withOpacity(0.2); text = Colors.blue; break;
      case 'selesai': bg = Colors.green.withOpacity(0.2); text = Colors.green; break;
      case 'batal': bg = Colors.red.withOpacity(0.2); text = Colors.red; break;
      default: bg = Colors.grey.withOpacity(0.2); text = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(status.toUpperCase(), style: TextStyle(color: text, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}