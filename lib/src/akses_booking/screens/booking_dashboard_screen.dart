import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:produk_coba_coba/services/booking_service.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/timeline_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/riwayat_sesi_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/aset_list_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/tabs/tarif_list_tab.dart';
import 'package:produk_coba_coba/src/akses_booking/widgets/create_booking_dialog.dart';

class BookingDashboardScreen extends StatefulWidget {
  final String tenantID;
  final String penggunaID; // Dibutuhkan untuk mencatat siapa yang membuat booking

  const BookingDashboardScreen({
    super.key,
    required this.tenantID,
    required this.penggunaID,
  });

  @override
  State<BookingDashboardScreen> createState() => _BookingDashboardScreenState();
}

class _BookingDashboardScreenState extends State<BookingDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AsetBookingService _bookingService = AsetBookingService();
  Key _refreshKey = UniqueKey();

  // State Global untuk Dashboard
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('id_ID', null);
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onDateChanged(DateTime newDate) {
    setState(() {
      _selectedDate = newDate;
    });
  }

  void _showCreateReservation() async {
    final result = await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CreateBookingDialog(
        tenantID: widget.tenantID,
        penggunaID: widget.penggunaID,
        initialDate: _selectedDate,
      ),
    );

    if (result == true) {
      // [PERBAIKAN] Ganti Key untuk memaksa TabBarView rebuild ulang (Refresh Data)
      setState(() {
        _refreshKey = UniqueKey();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Reservasi berhasil dibuat"), backgroundColor: Colors.green),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Tema Warna Dark Mode sesuai Mockup
    const bgColor = Color(0xFF1E1E1E); // Background Gelap
    const cardColor = Color(0xFF2C2C2C); // Card agak terang
    const accentColor = Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.book_online, color: Colors.white),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
            ),
            Text(
              "Manajemen Booking",
              style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ],
        ),
        actions: [
          IconButton(
              onPressed: () {},
              icon: const Icon(Icons.notifications_outlined, color: Colors.white)
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          // 1. Toolbar & Filter Date (Hanya muncul di Timeline & Riwayat)
          // --- REVISI TOOLBAR (Filter & Button) ---
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SingleChildScrollView( // <--- PERBAIKAN: Tambahkan Scroll Horizontal
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                // Pastikan minimal lebar selebar layar agar justify spaceBetween jalan di layar besar
                constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - 32),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Date Picker Navigator
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min, // Agar tidak makan tempat
                        children: [
                          InkWell(
                            onTap: () => _onDateChanged(_selectedDate.subtract(const Duration(days: 1))),
                            child: const Icon(Icons.chevron_left, color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            DateFormat('d MMM yyyy', 'id_ID').format(_selectedDate),
                            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => _onDateChanged(_selectedDate.add(const Duration(days: 1))),
                            child: const Icon(Icons.chevron_right, color: Colors.white, size: 20),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 16), // Jarak aman antar grup

                    // Action Buttons
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.filter_list, size: 16),
                          label: const Text("Filter"), // Teks dipersingkat agar muat
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(color: Colors.grey.withOpacity(0.5)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _showCreateReservation,
                          icon: const Icon(Icons.add_circle_outline, size: 16, color: Colors.white),
                          label: const Text("Reservasi"), // Teks dipersingkat
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF424242),
                            foregroundColor: Colors.white,
                            textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                      ],
                    )
                  ],
                ),
              ),
            ),
          ),

          // 2. Tab Bar Custom
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey, width: 0.5)),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.white,
              labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              tabs: const [
                Tab(text: "Dasbor Timeline"),
                Tab(text: "Riwayat Sesi"),
                Tab(text: "Aset (Meja/Unit)"),
                Tab(text: "Tarif Harga"),
              ],
            ),
          ),

          // 3. Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              key: _refreshKey, // [PENTING] Pasang Key di sini agar semua tab refresh saat key berubah
              children: [
                TimelineTab(
                  tenantID: widget.tenantID,
                  selectedDate: _selectedDate,
                ),
                RiwayatSesiTab(
                  tenantID: widget.tenantID,
                  selectedDate: _selectedDate,
                ),
                AsetListTab(tenantID: widget.tenantID),
                TarifListTab(tenantID: widget.tenantID),
              ],
            ),
          ),
        ],
      ),
    );
  }
}