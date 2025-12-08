import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:produk_coba_coba/services/booking_service.dart';
import 'package:produk_coba_coba/services/pelanggan_service.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/src/akses_booking/models/aset.dart';
import 'package:produk_coba_coba/src/akses_booking/models/tarif.dart';
import 'package:produk_coba_coba/src/akses_booking/models/sesi_booking.dart';
import 'package:produk_coba_coba/src/modul_pelanggan/models/pelanggan.dart';
import 'package:produk_coba_coba/src/akuntansi/models/penjualan.dart';
import 'dart:math';

class CreateBookingDialog extends StatefulWidget {
  final String tenantID;
  final String penggunaID;
  final DateTime initialDate;

  const CreateBookingDialog({
    super.key,
    required this.tenantID,
    required this.penggunaID,
    required this.initialDate,
  });

  @override
  State<CreateBookingDialog> createState() => _CreateBookingDialogState();
}

class _CreateBookingDialogState extends State<CreateBookingDialog> {
  final PelangganService _pelangganService = PelangganService();
  final AsetBookingService _bookingService = AsetBookingService();
  final AccountingService _accountingService = AccountingService();
  final _formKey = GlobalKey<FormState>();

  List<Pelanggan> _pelangganList = [];
  List<Aset> _asetList = [];
  List<Tarif> _tarifList = [];

  String? _selectedPelangganId;
  String? _selectedAsetId;
  late DateTime _selectedDate;
  TimeOfDay _selectedTime = TimeOfDay.now();
  int _durationMinutes = 60;
  final TextEditingController _notesController = TextEditingController();

  bool _isLoadingInit = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    final now = TimeOfDay.now();
    _selectedTime = TimeOfDay(hour: (now.hour + 1) % 24, minute: 0);
    _loadDependencies();
  }

  Future<void> _loadDependencies() async {
    try {
      final results = await Future.wait([
        _pelangganService.getAllPelanggan(widget.tenantID),
        _bookingService.getAset(widget.tenantID),
        _bookingService.getTarif(widget.tenantID),
      ]);

      if (mounted) {
        setState(() {
          _pelangganList = results[0] as List<Pelanggan>;
          _asetList = results[1] as List<Aset>;
          _tarifList = results[2] as List<Tarif>;
          _isLoadingInit = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingInit = false);
    }
  }

  double _calculateTotalCost() {
    if (_selectedAsetId == null) return 0;
    final selectedAset = _asetList.firstWhere((a) => a.id == _selectedAsetId);
    final tipeAsetID = selectedAset.tipeAsetID;
    if (tipeAsetID == null) return 0;

    Tarif? matchedTarif;
    try {
      matchedTarif = _tarifList.firstWhere((t) =>
      t.tipeAsetID != null && t.tipeAsetID!.contains(tipeAsetID)
      );
    } catch (_) {}

    if (matchedTarif == null) return 0;
    final double pricePerHour = matchedTarif.harga;
    final double hours = _durationMinutes / 60.0;
    return pricePerHour * hours;
  }

  void _showAddPelanggan() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text("Tambah Pelanggan"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: _styleInput("Nama")),
            const SizedBox(height: 12),
            TextField(controller: phoneCtrl, decoration: _styleInput("No HP")),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty) return;
              Navigator.pop(ctx);
              try {
                final newPelanggan = await _pelangganService.createPelanggan(Pelanggan(
                    namaPelanggan: nameCtrl.text,
                    nomorHp: phoneCtrl.text,
                    tipePelanggan: 'umum',
                    tenantID: widget.tenantID
                ));
                setState(() {
                  _pelangganList.add(newPelanggan);
                  _selectedPelangganId = newPelanggan.id;
                });
              } catch (e) {/* Handle Error */}
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.white),
            child: const Text("Simpan"),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedAsetId == null || _selectedPelangganId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lengkapi data!")));
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final double calculatedCost = _calculateTotalCost();
      final startTime = DateTime(
          _selectedDate.year, _selectedDate.month, _selectedDate.day,
          _selectedTime.hour, _selectedTime.minute
      );
      final endTime = startTime.add(Duration(minutes: _durationMinutes));
      final String noFaktur = "INV-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(999)}";

      final itemJual = ItemPenjualan(
        produkID: _selectedAsetId,
        namaProduk: "Sesi Booking",
        jumlah: 1,
        hargaJual: calculatedCost,
        subTotal: calculatedCost,
        hargaKotor: calculatedCost,
        jumlahDiskon: 0,
      );

      final newPenjualan = Penjualan(
        tenantID: widget.tenantID,
        tanggalPenjualan: DateTime.now().toIso8601String(),
        nomorFaktur: noFaktur,
        jenisPenjualan: 'booking',
        statusPembayaran: 'UNPAID',
        totalBiaya: calculatedCost,
        sisaTagihan: calculatedCost,
        namaPelanggan: _selectedPelangganId!,
        penggunaID: widget.penggunaID,
        itemPenjualan: [itemJual],
      );

      final createdPenjualan = await _accountingService.createPenjualan(newPenjualan);
      if (createdPenjualan.id == null) throw Exception("ID Penjualan Null");

      final newBooking = SesiBooking(
        tenantID: widget.tenantID,
        penggunaID: widget.penggunaID,
        penjualanID: createdPenjualan.id,
        asetID: _selectedAsetId,
        waktuMulai: startTime,
        waktuSelesai: endTime,
        durasiMenit: _durationMinutes,
        status: 'Aktif',
        totalBiaya: calculatedCost,
      );

      await _bookingService.createBooking(newBooking);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  InputDecoration _styleInput(String hint) {
    return InputDecoration(
      labelText: hint, // Label di atas
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      filled: true,
      fillColor: const Color(0xFFF5F5F5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingInit) return const Center(child: CircularProgressIndicator());

    // Responsive Logic
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 600;
    final dialogWidth = isMobile ? size.width * 0.95 : 550.0;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: dialogWidth,
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Buat Reservasi", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close))
                  ],
                ),
                const SizedBox(height: 24),

                // 1. Pelanggan Section
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _selectedPelangganId,
                        decoration: _styleInput("Pilih Pelanggan"),
                        items: _pelangganList.map((e) => DropdownMenuItem(
                            value: e.id,
                            child: Text(e.namaPelanggan, overflow: TextOverflow.ellipsis)
                        )).toList(),
                        onChanged: (val) => setState(() => _selectedPelangganId = val),
                        validator: (v) => v == null ? "Wajib diisi" : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: _showAddPelanggan,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 56, width: 56,
                        decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.person_add, color: Colors.white),
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 16),

                // 2. Grid Layout untuk Tanggal/Aset/Jam
                // Menggunakan Wrap atau LayoutBuilder agar responsif
                isMobile
                    ? Column(
                  children: [
                    _buildDateAssetInputs(),
                    const SizedBox(height: 16),
                    _buildTimeDurationInputs(),
                  ],
                )
                    : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildDateAssetInputs()),
                    const SizedBox(width: 16),
                    Expanded(child: _buildTimeDurationInputs()),
                  ],
                ),

                const SizedBox(height: 16),

                // 3. Catatan
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: _styleInput("Catatan (Opsional)"),
                ),

                const SizedBox(height: 32),

                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: Colors.grey[300]!),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            foregroundColor: Colors.black,
                          ),
                          child: const Text("Batal"),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text("Simpan Reservasi"),
                        ),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDateAssetInputs() {
    return Column(
      children: [
        InkWell(
          onTap: () async {
            final d = await showDatePicker(
                context: context, initialDate: _selectedDate,
                firstDate: DateTime(2020), lastDate: DateTime(2030)
            );
            if (d != null) setState(() => _selectedDate = d);
          },
          child: IgnorePointer(
            child: TextField(
              controller: TextEditingController(text: DateFormat('dd MMM yyyy').format(_selectedDate)),
              decoration: _styleInput("Tanggal").copyWith(suffixIcon: const Icon(Icons.calendar_today, size: 18)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          isExpanded: true,
          value: _selectedAsetId,
          decoration: _styleInput("Pilih Aset"),
          items: _asetList.map((e) => DropdownMenuItem(value: e.id, child: Text(e.namaAset, overflow: TextOverflow.ellipsis))).toList(),
          onChanged: (val) => setState(() => _selectedAsetId = val),
          validator: (v) => v == null ? "Wajib" : null,
        ),
      ],
    );
  }

  Widget _buildTimeDurationInputs() {
    return Column(
      children: [
        InkWell(
          onTap: () async {
            final t = await showTimePicker(context: context, initialTime: _selectedTime);
            if (t != null) setState(() => _selectedTime = t);
          },
          child: IgnorePointer(
            child: TextField(
              controller: TextEditingController(text: _selectedTime.format(context)),
              decoration: _styleInput("Jam Mulai").copyWith(suffixIcon: const Icon(Icons.access_time, size: 18)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          value: _durationMinutes,
          decoration: _styleInput("Durasi"),
          items: [60, 90, 120, 180, 240, 300].map((e) => DropdownMenuItem(value: e, child: Text("$e Menit"))).toList(),
          onChanged: (val) => setState(() => _durationMinutes = val!),
        ),
      ],
    );
  }
}