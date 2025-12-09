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
  final String penggunaID;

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
    setState(() => _selectedDate = newDate);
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
      setState(() => _refreshKey = UniqueKey());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Reservasi berhasil dibuat"), backgroundColor: Colors.green),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // TEMA TERANG (PUTIH)
    const bgColor = Colors.white;
    const textColor = Colors.black87;
    const iconColor = Colors.black54;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: textColor), // Back button hitam
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.book_online, color: Colors.black),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
            ),
            Text(
              "Manajemen Booking",
              style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
            ),
          ],
        ),
        actions: [
          IconButton(
              onPressed: () {},
              icon: const Icon(Icons.notifications_outlined, color: iconColor)
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          // Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - 32),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Date Navigator
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(onTap: () => _onDateChanged(_selectedDate.subtract(const Duration(days: 1))), child: const Icon(Icons.chevron_left, color: Colors.black)),
                          const SizedBox(width: 8),
                          Text(DateFormat('d MMM yyyy', 'id_ID').format(_selectedDate), style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.w600)),
                          const SizedBox(width: 8),
                          InkWell(onTap: () => _onDateChanged(_selectedDate.add(const Duration(days: 1))), child: const Icon(Icons.chevron_right, color: Colors.black)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Action Buttons
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.filter_list, size: 16),
                          label: const Text("Filter"),
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.black, side: BorderSide(color: Colors.grey[300]!)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _showCreateReservation,
                          icon: const Icon(Icons.add_circle_outline, size: 16, color: Colors.white),
                          label: const Text("Reservasi"),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.white),
                        ),
                      ],
                    )
                  ],
                ),
              ),
            ),
          ),

          // Tab Bar
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey[300]!))),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: Colors.black, // Active Text Hitam
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.black, // Indicator Hitam
              labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              tabs: const [
                Tab(text: "Dasbor Timeline"),
                Tab(text: "Riwayat Sesi"),
                Tab(text: "Aset (Meja/Unit)"),
                Tab(text: "Tarif Harga"),
              ],
            ),
          ),

          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              key: _refreshKey,
              children: [
                TimelineTab(tenantID: widget.tenantID, selectedDate: _selectedDate),
                RiwayatSesiTab(tenantID: widget.tenantID, selectedDate: _selectedDate),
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