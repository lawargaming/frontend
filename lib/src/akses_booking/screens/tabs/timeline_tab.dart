import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:produk_coba_coba/services/booking_service.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/services/pelanggan_service.dart';
import 'package:produk_coba_coba/src/akses_booking/models/aset.dart';
import 'package:produk_coba_coba/src/akses_booking/models/sesi_booking.dart';
import 'package:produk_coba_coba/src/modul_pelanggan/models/pelanggan.dart';

class TimelineTab extends StatefulWidget {
  final String tenantID;
  final DateTime selectedDate;
  const TimelineTab({super.key, required this.tenantID, required this.selectedDate});

  @override
  State<TimelineTab> createState() => _TimelineTabState();
}

class _TimelineTabState extends State<TimelineTab> {
  final AsetBookingService _bookingService = AsetBookingService();
  final AccountingService _accountingService = AccountingService();
  final PelangganService _pelangganService = PelangganService();

  bool _isLoading = true;
  List<Aset> _asets = [];
  List<SesiBooking> _bookings = [];
  final Map<String, Pelanggan> _bookingCustomerMap = {};

  final ScrollController _headerScrollCtrl = ScrollController();
  final ScrollController _bodyScrollCtrl = ScrollController();

  final double hourColumnWidth = 110.0; // Sedikit lebih lebar
  final double rowHeight = 80.0;
  final double assetColumnWidth = 150.0;
  late int _startHour;
  final int _totalDisplayHours = 14;

  @override
  void initState() {
    super.initState();

    // 1. Ambil Waktu UTC (Waktu Universal)
    final DateTime nowUtc = DateTime.now().toUtc();

    // 2. Tambah 7 Jam untuk menjadi WIB (Hardcode Force WIB)
    final DateTime nowWIB = nowUtc.add(const Duration(hours: 7));

    if (kDebugMode) {
      print("🌍 [TimelineTab] Device Time: ${DateTime.now()}");
      print("🇮🇩 [TimelineTab] Force WIB: $nowWIB (Jam: ${nowWIB.hour})");
    }

    // 3. Bandingkan tanggal yang dipilih dengan tanggal WIB saat ini
    final bool isToday = widget.selectedDate.year == nowWIB.year &&
        widget.selectedDate.month == nowWIB.month &&
        widget.selectedDate.day == nowWIB.day;

    if (isToday) {
      // JIKA HARI INI: Mulai dari jam WIB sekarang
      _startHour = nowWIB.hour;
    } else {
      // JIKA HARI LAIN: Mulai jam buka toko (09:00)
      _startHour = 9;
    }

    // --- SETUP SCROLL LISTENER (JANGAN DIHAPUS) ---
    _headerScrollCtrl.addListener(() {
      if (_headerScrollCtrl.hasClients && _bodyScrollCtrl.hasClients) {
        if (_headerScrollCtrl.offset != _bodyScrollCtrl.offset) {
          _bodyScrollCtrl.jumpTo(_headerScrollCtrl.offset);
        }
      }
    });
    _bodyScrollCtrl.addListener(() {
      if (_bodyScrollCtrl.hasClients && _headerScrollCtrl.hasClients) {
        if (_bodyScrollCtrl.offset != _headerScrollCtrl.offset) {
          _headerScrollCtrl.jumpTo(_bodyScrollCtrl.offset);
        }
      }
    });

    _loadData();
  }

  @override
  void dispose() {
    _headerScrollCtrl.dispose();
    _bodyScrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _bookingService.getAset(widget.tenantID),
        _bookingService.getBooking(widget.tenantID),
      ]);

      final asets = results[0] as List<Aset>;
      final allBookings = results[1] as List<SesiBooking>;

      final filteredBookings = allBookings.where((b) {
        final start = b.waktuMulai.toLocal();
        return start.year == widget.selectedDate.year &&
            start.month == widget.selectedDate.month &&
            start.day == widget.selectedDate.day;
      }).toList();

      if (mounted) {
        setState(() {
          _asets = asets;
          _bookings = filteredBookings;
          _isLoading = false;
        });
        _fetchCustomerDetails(filteredBookings);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchCustomerDetails(List<SesiBooking> bookings) async {
    if (bookings.isEmpty) return;
    try {
      final allPelanggan = await _pelangganService.getAllPelanggan(widget.tenantID);
      final pelangganMap = {for (var p in allPelanggan) p.id: p};

      for (var booking in bookings) {
        if (booking.penjualanID == null) continue;
        try {
          final penjualanData = await _accountingService.getPenjualanByIdSimple(booking.penjualanID!);
          if (penjualanData != null && penjualanData is Map<String, dynamic>) {
            final rawPelanggan = penjualanData['namaPelanggan'];
            if (rawPelanggan is Map<String, dynamic>) {
              final p = Pelanggan(
                  id: rawPelanggan['_id'] ?? rawPelanggan['id'],
                  namaPelanggan: rawPelanggan['namaPelanggan'] ?? 'Unknown',
                  tipePelanggan: rawPelanggan['tipePelanggan'] ?? 'umum',
                  tenantID: widget.tenantID
              );
              if (booking.id != null && mounted) setState(() => _bookingCustomerMap[booking.id!] = p);
            } else if (rawPelanggan is String) {
              final p = pelangganMap[rawPelanggan];
              if (p != null && booking.id != null && mounted) setState(() => _bookingCustomerMap[booking.id!] = p);
            }
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: Colors.white));
    if (_asets.isEmpty) return const Center(child: Text("Belum ada aset", style: TextStyle(color: Colors.white)));

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: const Color(0xFF2C2C2C),
          borderRadius: BorderRadius.circular(16), // More rounded
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 5))]
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            // --- HEADER ---
            SizedBox(
              height: 60,
              child: Row(
                children: [
                  Container(
                    width: assetColumnWidth,
                    color: const Color(0xFF333333),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 20),
                    child: Text("ASET", style: GoogleFonts.poppins(color: Colors.grey[400], fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.2)),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: _headerScrollCtrl,
                      scrollDirection: Axis.horizontal,
                      itemCount: _totalDisplayHours,
                      itemBuilder: (context, index) {
                        final displayHour = (_startHour + index) % 24;
                        return Container(
                          width: hourColumnWidth,
                          color: const Color(0xFF333333),
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.only(left: 12),
                          child: Text(
                              "${displayHour.toString().padLeft(2, '0')}:00",
                              style: GoogleFonts.poppins(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Colors.white10),

            // --- BODY ---
            Expanded(
              child: SingleChildScrollView(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Kolom Aset (Fixed)
                    SizedBox(
                      width: assetColumnWidth,
                      child: Column(
                        children: _asets.map((aset) {
                          return Container(
                            height: rowHeight,
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: const BoxDecoration(
                              border: Border(bottom: BorderSide(color: Colors.white10)),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(aset.namaAset, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                        color: aset.status == 'tersedia' ? Colors.green.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(4)
                                    ),
                                    child: Text(aset.status.toUpperCase(), style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: aset.status == 'tersedia' ? Colors.green : Colors.orange)),
                                  )
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                    // Kolom Timeline (Scrollable)
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _bodyScrollCtrl,
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: _totalDisplayHours * hourColumnWidth,
                          child: Column(
                            children: _asets.map((aset) {
                              return Container(
                                height: rowHeight,
                                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white10))),
                                child: Stack(
                                  children: [
                                    // Grid Lines
                                    Row(
                                      children: List.generate(_totalDisplayHours, (index) => Container(
                                        width: hourColumnWidth,
                                        decoration: const BoxDecoration(border: Border(right: BorderSide(color: Colors.white10))),
                                      )),
                                    ),

                                    // Booking Blocks
                                    ..._bookings.where((b) => b.asetID == aset.id).map((b) {
                                      final start = b.waktuMulai.toLocal();
                                      double startHourFloat = start.hour + (start.minute / 60.0);
                                      if (startHourFloat < _startHour) startHourFloat += 24;
                                      final double offsetHours = startHourFloat - _startHour;
                                      if (offsetHours < 0) return const SizedBox();

                                      final double leftPos = offsetHours * hourColumnWidth;
                                      final double width = (b.durasiMenit ?? 60) / 60.0 * hourColumnWidth;

                                      final pelanggan = _bookingCustomerMap[b.id];
                                      final nama = pelanggan?.namaPelanggan ?? "Memuat...";
                                      final tipe = pelanggan?.tipePelanggan ?? "Umum";
                                      final bool isMember = tipe.toLowerCase() == 'member';

                                      return Positioned(
                                        left: leftPos,
                                        top: 8,
                                        bottom: 8,
                                        width: width - 4,
                                        child: Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                              color: isMember ? const Color(0xFF111111) : const Color(0xFFE0E0E0), // Hitam vs Putih
                                              borderRadius: BorderRadius.circular(8),
                                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4)]
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                nama,
                                                style: GoogleFonts.poppins(color: isMember ? Colors.white : Colors.black, fontSize: 11, fontWeight: FontWeight.bold),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                DateFormat('HH:mm').format(start),
                                                style: GoogleFonts.poppins(color: isMember ? Colors.grey : Colors.black54, fontSize: 10),
                                                overflow: TextOverflow.ellipsis,
                                              )
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}