import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

// SERVICES
import 'package:produk_coba_coba/services/booking_service.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/services/pelanggan_service.dart';

// MODELS
import 'package:produk_coba_coba/src/akses_booking/models/aset.dart';
import 'package:produk_coba_coba/src/akses_booking/models/sesi_booking.dart';
import 'package:produk_coba_coba/src/modul_pelanggan/models/pelanggan.dart';

// WIDGETS
import 'package:produk_coba_coba/src/akses_booking/widgets/create_booking_dialog.dart';

class TimelineTab extends StatefulWidget {
  final String tenantID;
  final DateTime selectedDate;
  const TimelineTab({super.key, required this.tenantID, required this.selectedDate});

  @override
  State<TimelineTab> createState() => _TimelineTabState();
}

class _TimelineTabState extends State<TimelineTab> {
  // Services
  final AsetBookingService _bookingService = AsetBookingService();
  final AccountingService _accountingService = AccountingService();
  final PelangganService _pelangganService = PelangganService();

  // Data State
  bool _isLoading = true;
  List<Aset> _asets = [];
  List<SesiBooking> _bookings = [];
  final Map<String, Pelanggan> _bookingCustomerMap = {};

  // Scroll Controllers (Synced)
  final ScrollController _headerScrollCtrl = ScrollController();
  final ScrollController _bodyScrollCtrl = ScrollController();

  // Configuration
  final double hourColumnWidth = 120.0; // Lebar per jam
  final double rowHeight = 90.0; // Tinggi baris per aset
  final double assetColumnWidth = 160.0; // Lebar kolom nama aset
  final int _totalDisplayHours = 24;
  late int _startHour;

  // Realtime Indicator
  Timer? _timer;
  DateTime _now = DateTime.now();

  // Colors Palette
  final Color _bgHeader = Colors.white;
  final Color _bgBody = const Color(0xFFF8FAFC); // Slate-50
  final Color _lineColor = const Color(0xFFE2E8F0); // Slate-200
  final Color _textHeader = const Color(0xFF64748B); // Slate-500
  final Color _textPrimary = const Color(0xFF1E293B); // Slate-800
  final Color _indicatorColor = const Color(0xFFEF4444); // Red-500

  @override
  void initState() {
    super.initState();
    _calculateStartHour();
    _setupScrollSync();
    _loadData();

    // Timer untuk update garis waktu merah setiap menit
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  void _calculateStartHour() {
    final DateTime nowUtc = DateTime.now().toUtc();
    final DateTime nowWIB = nowUtc.add(const Duration(hours: 7));

    final bool isToday = widget.selectedDate.year == nowWIB.year &&
        widget.selectedDate.month == nowWIB.month &&
        widget.selectedDate.day == nowWIB.day;

    if (isToday) {
      // Jika hari ini, mulai dari jam sekarang (minus 1 jam agar tidak terlalu mepet)
      _startHour = (nowWIB.hour).clamp(0, 23);
    } else {
      _startHour = 0;
    }
  }

  void _setupScrollSync() {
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
  }

  @override
  void dispose() {
    _headerScrollCtrl.dispose();
    _bodyScrollCtrl.dispose();
    _timer?.cancel();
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

      // Filter bookings by date
      final filteredBookings = allBookings.where((b) {
        final start = b.waktuMulai; // DateTime sudah handle local conversion di Model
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
      if (kDebugMode) print("Error loading timeline: $e");
    }
  }

  Future<void> _fetchCustomerDetails(List<SesiBooking> bookings) async {
    if (bookings.isEmpty) return;
    try {
      final allPelanggan = await _pelangganService.getAllPelanggan(widget.tenantID);
      final pelangganMap = {for (var p in allPelanggan) p.id: p};

      for (var booking in bookings) {
        if (booking.penjualanID == null) continue;
        // Logic fetch detail (sama seperti sebelumnya, disederhanakan)
        try {
          // Optimasi: Cek dulu di map pelanggan yang sudah di-load
          if (booking.dataPelanggan!.isNotEmpty && pelangganMap.containsKey(booking.dataPelanggan)) {
            setState(() => _bookingCustomerMap[booking.id!] = pelangganMap[booking.dataPelanggan]!);
            continue;
          }
          // Jika tidak ada di cache local, baru fetch API penjualan (fallback)
          // ... (Kode fetch API Anda sebelumnya bisa ditaruh sini jika perlu deep fetch)
        } catch (_) {}
      }
    } catch (_) {}
  }

  // --- LOGIC: CREATE NEW ON TAP ---
  void _handleEmptySlotTap(Aset aset, double dx) async {
    // 1. Hitung Jam berdasarkan posisi klik (dx)
    // dx adalah posisi pixel relatif terhadap container timeline
    double hourOffset = dx / hourColumnWidth;

    // 2. Tambahkan _startHour untuk dapat jam absolut (misal klik di jam ke-2 dari tampilan, tapi tampilan mulai jam 10)
    double clickedHourDouble = _startHour + hourOffset;

    // 3. Konversi ke TimeOfDay
    int hour = clickedHourDouble.floor() % 24;
    int minute = ((clickedHourDouble - hour) * 60).round();

    // Snap to 30 mins grid (Opsional, agar rapi)
    if (minute < 15) minute = 0;
    else if (minute < 45) minute = 30;
    else { minute = 0; hour = (hour + 1) % 24; }

    // 4. Buat Object Booking Dummy untuk pre-fill
    final initialDate = widget.selectedDate;
    final bookingTime = DateTime(initialDate.year, initialDate.month, initialDate.day, hour, minute);

    // Validasi: Tidak bisa booking masa lalu di hari ini
    if (initialDate.year == _now.year && initialDate.month == _now.month && initialDate.day == _now.day) {
      if (bookingTime.isBefore(_now)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tidak bisa booking waktu yang sudah lewat"), backgroundColor: Colors.orange));
        return;
      }
    }

    // 5. Buka Dialog
    final result = await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CreateBookingDialog(
        tenantID: widget.tenantID,
        penggunaID: "CURRENT_USER", // Ganti dengan ID pengguna login
        initialDate: widget.selectedDate,
        existingBooking: SesiBooking(
            tenantID: widget.tenantID,
            penggunaID: "",
            dataPelanggan: "",
            asetID: aset.id, // Pre-fill Aset
            tarifID: "",
            waktuMulai: bookingTime, // Pre-fill Waktu
            status: 'Aktif'
        ),
      ),
    );

    if (result == true) _loadData();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return _buildShimmerLoading();

    if (_asets.isEmpty) return const Center(child: Text("Belum ada aset terdaftar", style: TextStyle(color: Colors.grey)));

    return Container(
      color: Colors.white, // Background Putih Bersih
      child: Column(
        children: [
          // --- HEADER JAM (Sticky) ---
          SizedBox(
            height: 50,
            child: Row(
              children: [
                // Pojok Kiri Atas (Label Kolom Aset)
                Container(
                  width: assetColumnWidth,
                  decoration: BoxDecoration(
                    color: _bgHeader,
                    border: Border(
                      bottom: BorderSide(color: _lineColor),
                      right: BorderSide(color: _lineColor),
                    ),
                  ),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 20),
                  child: Text("UNIT / MEJA", style: GoogleFonts.dmSans(color: _textHeader, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.0)),
                ),
                // Deretan Jam
                Expanded(
                  child: ListView.builder(
                    controller: _headerScrollCtrl,
                    scrollDirection: Axis.horizontal,
                    itemCount: _totalDisplayHours,
                    itemBuilder: (context, index) {
                      final displayHour = (_startHour + index) % 24;
                      return Container(
                        width: hourColumnWidth,
                        decoration: BoxDecoration(
                          color: _bgHeader,
                          border: Border(bottom: BorderSide(color: _lineColor)),
                        ),
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(
                            "${displayHour.toString().padLeft(2, '0')}:00",
                            style: GoogleFonts.dmSans(color: _textHeader, fontSize: 13, fontWeight: FontWeight.w600)
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // --- BODY TIMELINE (Scrollable) ---
          Expanded(
            child: SingleChildScrollView(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. KOLOM NAMA ASET (KIRI - STICKY LOOK)
                  Container(
                    width: assetColumnWidth,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border(right: BorderSide(color: _lineColor)), // Border pemisah kanan
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(4, 0)) // Shadow halus
                        ]
                    ),
                    child: Column(
                      children: _asets.map((aset) {
                        return Container(
                          height: rowHeight,
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: _lineColor)),
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    aset.namaAset,
                                    style: GoogleFonts.dmSans(color: _textPrimary, fontSize: 13, fontWeight: FontWeight.w700),
                                    overflow: TextOverflow.ellipsis
                                ),
                                const SizedBox(height: 4),
                                // Status Dot
                                Row(
                                  children: [
                                    Container(
                                      width: 6, height: 6,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: aset.status == 'tersedia' ? Colors.green : Colors.orange,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                        aset.status.toUpperCase(),
                                        style: GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.grey[500])
                                    ),
                                  ],
                                )
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  // 2. AREA GRID & BOOKING (KANAN)
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _bodyScrollCtrl,
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: _totalDisplayHours * hourColumnWidth,
                        child: Stack(
                          children: [
                            Column(
                              children: _asets.map((aset) {
                                return Container(
                                  height: rowHeight,
                                  decoration: BoxDecoration(
                                    border: Border(bottom: BorderSide(color: _lineColor)),
                                    color: _bgBody,
                                  ),
                                  child: Stack(
                                    children: [
                                      // A. GRID LINES VERTICAL
                                      Row(
                                        children: List.generate(_totalDisplayHours, (index) => Container(
                                          width: hourColumnWidth,
                                          decoration: BoxDecoration(
                                            border: Border(right: BorderSide(color: _lineColor.withOpacity(0.5))), // Garis tipis
                                          ),
                                        )),
                                      ),

                                      // B. TAP DETECTOR (Untuk Create Booking di Slot Kosong)
                                      Positioned.fill(
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.translucent, // Tangkap tap di area transparan
                                          onTapUp: (details) => _handleEmptySlotTap(aset, details.localPosition.dx),
                                        ),
                                      ),

                                      // C. BOOKING BLOCKS
                                      ..._bookings.where((b) => b.asetID == aset.id).map((b) {
                                        final start = b.waktuMulai.toLocal();

                                        // Hitung posisi X
                                        double startHourFloat = start.hour + (start.minute / 60.0);
                                        if (startHourFloat < _startHour && _startHour > 12) startHourFloat += 24; // Handle lewat tengah malam

                                        final double offsetHours = startHourFloat - _startHour;
                                        if (offsetHours < 0) return const SizedBox();

                                        final double leftPos = offsetHours * hourColumnWidth;
                                        final double width = (b.durasiMenit ?? 60) / 60.0 * hourColumnWidth;

                                        // Data Display
                                        final pelanggan = _bookingCustomerMap[b.id];
                                        final nama = pelanggan?.namaPelanggan ?? "Memuat...";
                                        final tipe = pelanggan?.tipePelanggan ?? "Umum";
                                        final bool isMember = tipe.toLowerCase() == 'member';

                                        // Warna & Status
                                        Color cardColor = isMember ? const Color(0xFFE0F2FE) : Colors.white; // Biru muda vs Putih
                                        Color stripColor = isMember ? Colors.blue : Colors.grey;
                                        Color textColor = _textPrimary;

                                        return Positioned(
                                          left: leftPos,
                                          top: 6,
                                          bottom: 6,
                                          width: width - 2, // Gap sedikit
                                          child: GestureDetector(
                                            onTap: () async {
                                              // Edit Booking
                                              final result = await showDialog(
                                                context: context,
                                                barrierDismissible: false,
                                                builder: (context) => CreateBookingDialog(
                                                  tenantID: widget.tenantID,
                                                  penggunaID: "CURRENT_USER",
                                                  initialDate: widget.selectedDate,
                                                  existingBooking: b,
                                                ),
                                              );
                                              if (result == true) _loadData();
                                            },
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: cardColor,
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(color: Colors.grey[300]!),
                                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))],
                                              ),
                                              child: Row(
                                                children: [
                                                  // Status Strip (Kiri)
                                                  Container(
                                                    width: 4,
                                                    decoration: BoxDecoration(
                                                      color: stripColor,
                                                      borderRadius: const BorderRadius.only(topLeft: Radius.circular(6), bottomLeft: Radius.circular(6)),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child: Padding(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                      child: Column(
                                                        mainAxisAlignment: MainAxisAlignment.center,
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Text(
                                                            nama,
                                                            style: GoogleFonts.dmSans(color: textColor, fontSize: 11, fontWeight: FontWeight.bold),
                                                            overflow: TextOverflow.ellipsis,
                                                          ),
                                                          if (width > 60) // Hanya tampilkan jam jika card cukup lebar
                                                            Text(
                                                              "${DateFormat('HH:mm').format(start)} - ${DateFormat('HH:mm').format(b.waktuSelesai!.toLocal())}",
                                                              style: GoogleFonts.dmSans(color: Colors.grey[600], fontSize: 10),
                                                              overflow: TextOverflow.ellipsis,
                                                            )
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),

                            // D. CURRENT TIME INDICATOR (Garis Merah)
                            // Hanya tampil jika hari ini
                            if (widget.selectedDate.year == _now.year && widget.selectedDate.month == _now.month && widget.selectedDate.day == _now.day)
                              _buildCurrentTimeIndicator(),
                          ],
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
    );
  }

  Widget _buildShimmerLoading() {
    return Container(
      color: Colors.white,
      child: Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Column(
          children: [
            // --- HEADER SHIMMER (Jam) ---
            SizedBox(
              height: 50,
              child: Row(
                children: [
                  // Kotak Pojok Kiri (Label Unit)
                  Container(
                    width: assetColumnWidth,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(bottom: BorderSide(color: Colors.white, width: 1)),
                    ),
                  ),
                  // Deretan Jam Horizontal
                  Expanded(
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 6, // Tampilkan beberapa dummy jam
                      itemBuilder: (_, __) => Container(
                        width: hourColumnWidth,
                        margin: const EdgeInsets.only(left: 1), // Gap vertikal
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(left: BorderSide(color: Colors.grey, width: 0.5)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // --- BODY SHIMMER (Baris Aset) ---
            Expanded(
              child: ListView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 8, // Tampilkan 8 baris dummy
                itemBuilder: (_, __) => Container(
                  height: rowHeight,
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Colors.grey, width: 0.5)),
                  ),
                  child: Row(
                    children: [
                      // Kolom Nama Aset (Kiri)
                      Container(
                        width: assetColumnWidth,
                        padding: const EdgeInsets.all(16),
                        color: Colors.white,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Garis Nama Aset
                            Container(height: 14, width: 80, decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(4))),
                            const SizedBox(height: 8),
                            // Garis Status Kecil
                            Container(height: 10, width: 40, decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(4))),
                          ],
                        ),
                      ),
                      // Area Grid Kosong (Kanan)
                      Expanded(
                        child: Container(
                          color: Colors.white,
                          margin: const EdgeInsets.only(left: 1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentTimeIndicator() {
    double currentHour = _now.hour + (_now.minute / 60.0);

    // Hitung posisi
    double offsetHours = currentHour - _startHour;
    if (offsetHours < 0) return const SizedBox(); // Belum masuk jam start display

    double leftPos = offsetHours * hourColumnWidth;

    return Positioned(
      left: leftPos,
      top: 0,
      bottom: 0,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Garis Vertikal
          Container(
            width: 2,
            color: _indicatorColor,
          ),
          // Kepala Indikator (Bulatan di atas)
          Positioned(
            top: -5,
            left: -4,
            child: Container(
              width: 10, height: 10,
              decoration: BoxDecoration(
                  color: _indicatorColor,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: _indicatorColor.withOpacity(0.4), blurRadius: 4, spreadRadius: 2)]
              ),
            ),
          ),
          // Label Waktu (Optional: Tampil melayang)
          Positioned(
            top: -25,
            left: -18,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _indicatorColor,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                DateFormat('HH:mm').format(_now),
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
          )
        ],
      ),
    );
  }
}