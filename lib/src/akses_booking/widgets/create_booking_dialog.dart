import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:intl/intl.dart';
import 'package:gap/gap.dart';

// SERVICES
import 'package:produk_coba_coba/services/booking_service.dart';
import 'package:produk_coba_coba/services/pelanggan_service.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';

// UTILS
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:produk_coba_coba/src/shared/widgets/app_overlay_dialog.dart';

// MODELS
import 'package:produk_coba_coba/src/akses_booking/models/aset.dart';
import 'package:produk_coba_coba/src/akses_booking/models/tarif.dart';
import 'package:produk_coba_coba/src/akses_booking/models/sesi_booking.dart';
import 'package:produk_coba_coba/src/modul_pelanggan/models/pelanggan.dart';

class CreateBookingDialog extends StatefulWidget {
  final String tenantID;
  final String penggunaID;
  final DateTime initialDate;
  final SesiBooking? existingBooking;

  const CreateBookingDialog({
    super.key,
    required this.tenantID,
    required this.penggunaID,
    required this.initialDate,
    this.existingBooking,
  });

  @override
  State<CreateBookingDialog> createState() => _CreateBookingDialogState();
}

class _CreateBookingDialogState extends State<CreateBookingDialog> {
  // --- CONFIG ---
  final Color primaryColor = const Color(0xFF1B254B); // Navy Modern
  final Color accentColor = const Color(0xFF4318FF); // Brand Blue
  final Color bgField = const Color(0xFFF4F7FE); // Soft Grey input

  // --- SERVICES ---
  final PelangganService _pelangganService = PelangganService();
  final AsetBookingService _bookingService = AsetBookingService();
  final AccountingService _accountingService = AccountingService();

  final _formKey = GlobalKey<FormState>();

  // --- DATA ---
  List<Pelanggan> _pelangganList = [];
  List<Aset> _asetList = [];
  List<Tarif> _tarifList = [];

  // --- STATE FORM ---
  Pelanggan? _selectedPelanggan;
  String? _selectedAsetId;
  late DateTime _selectedDate;

  // Waktu
  TimeOfDay _startTime = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 11, minute: 0);
  int _durationHours = 1;

  // Keuangan
  final TextEditingController _notesCtrl = TextEditingController();
  final TextEditingController _discountCtrl = TextEditingController(text: "0");
  String _paymentStatus = "UNPAID";

  // Kalkulasi
  double _hourlyRate = 0;
  double _subtotal = 0;
  double _discount = 0;
  double _grandTotal = 0;

  bool _isLoadingInit = true;
  bool _isSubmitting = false;

  bool get _isEditMode => widget.existingBooking != null;
  bool get _isFormValid => _selectedPelanggan != null && _selectedAsetId != null;

  @override
  void initState() {
    super.initState();
    _initializeData();
    _loadDependencies();
  }

  void _initializeData() {
    if (_isEditMode) {
      final b = widget.existingBooking!;
      _selectedDate = b.waktuMulai.toLocal();
      _startTime = TimeOfDay.fromDateTime(b.waktuMulai.toLocal());

      if (b.waktuSelesai != null) {
        final diff = b.waktuSelesai!.toLocal().difference(b.waktuMulai.toLocal()).inHours;
        _durationHours = diff > 0 ? diff : 1;
      }

      _recalculateEndTime();
      _selectedAsetId = b.asetID;
      _paymentStatus = "UNPAID"; // Default, nanti diupdate loadFinancial
    } else {
      _selectedDate = widget.initialDate;
      final now = TimeOfDay.now();
      _startTime = TimeOfDay(hour: (now.hour + 1) % 24, minute: 0);
      _durationHours = 1;
      _recalculateEndTime();
    }
  }

  Future<void> _loadDependencies() async {
    Log.i('CreateBookingDialog', 'START _loadDependencies');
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
          Log.d('CreateBookingDialog', 'Dependencies loaded: ${_pelangganList.length} pelanggan, ${_asetList.length} aset, ${_tarifList.length} tarif');

          // Set Selected Pelanggan jika Edit Mode
          if (_isEditMode && widget.existingBooking?.dataPelanggan != null) {
            try {
              _selectedPelanggan = _pelangganList.firstWhere((p) => p.id == widget.existingBooking!.dataPelanggan);
              Log.d('CreateBookingDialog', 'EditMode: Selected Pelanggan = ${_selectedPelanggan?.namaPelanggan}');
            } catch (_) {
              Log.w('CreateBookingDialog', 'EditMode: Pelanggan ID ${widget.existingBooking!.dataPelanggan} not found in list');
            }
          }
        });

        if (_isEditMode && widget.existingBooking?.penjualanID != null) {
          await _loadFinancialData(widget.existingBooking!.penjualanID!);
        } else {
          setState(() => _isLoadingInit = false);
          _calculateBill();
        }
      }
    } catch (e) {
      Log.e('CreateBookingDialog', 'ERROR _loadDependencies', error: e);
      if (mounted) setState(() => _isLoadingInit = false);
    }
  }

  Future<void> _loadFinancialData(String penjualanID) async {
    try {
      final penjualan = await _accountingService.getPenjualanById(penjualanID);
      if (mounted) {
        setState(() {
          _paymentStatus = penjualan.statusPembayaran;
          _calculateBill();
          _isLoadingInit = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingInit = false);
    }
  }

  // --- LOGIC ---

  void _onStartTimeChanged(TimeOfDay newTime) {
    setState(() {
      _startTime = TimeOfDay(hour: newTime.hour, minute: 0); // Force hourly rounded
      _recalculateEndTime();
      _calculateBill();
    });
  }

  void _onDurationChanged(int hours) {
    setState(() {
      _durationHours = hours;
      _recalculateEndTime();
      _calculateBill();
    });
  }

  void _recalculateEndTime() {
    int endHour = (_startTime.hour + _durationHours) % 24;
    _endTime = TimeOfDay(hour: endHour, minute: _startTime.minute);
  }

  Tarif? _findBestTarif(Aset aset, DateTime bookingTime) {
    // 1. Filter tipe aset
    final candidates = _tarifList.where((t) => t.tipeAsetID?.contains(aset.tipeAsetID) ?? false).toList();
    if (candidates.isEmpty) return null;

    // 2. Filter Hari
    int currentDay = bookingTime.weekday == 7 ? 0 : bookingTime.weekday; // Backend 0=Minggu
    final dayValid = candidates.where((t) => t.hariAktif.isEmpty || t.hariAktif.contains(currentDay)).toList();

    // 3. Filter Jam (Simplified Logic)
    final timeValid = dayValid.where((t) {
      int startH = int.parse(t.jamMulai.split(":")[0]);
      int endH = int.parse(t.jamSelesai.split(":")[0]);
      // Handle lintas hari sederhana
      if (endH < startH) endH += 24;

      int bookingH = bookingTime.hour;
      if (bookingH < startH && startH > 12) bookingH += 24; // Adjustment

      return bookingH >= startH && bookingH < endH;
    }).toList();

    if (timeValid.isEmpty) {
      // Fallback ke prioritas hari
      if (dayValid.isNotEmpty) {
        dayValid.sort((a, b) => b.prioritas.compareTo(a.prioritas));
        return dayValid.first;
      }
      candidates.sort((a, b) => b.prioritas.compareTo(a.prioritas));
      return candidates.first;
    }

    timeValid.sort((a, b) => b.prioritas.compareTo(a.prioritas));
    return timeValid.first;
  }

  void _calculateBill() {
    Log.d('CreateBookingDialog', 'START _calculateBill');
    if (_selectedAsetId == null) {
      _hourlyRate = 0;
      _subtotal = 0;
      return;
    }

    final aset = _asetList.firstWhere((a) => a.id == _selectedAsetId, orElse: () => Aset(namaAset: '', status: '', tenantID: ''));
    if (aset.id == null) return;

    final bookingTime = DateTime(
        _selectedDate.year, _selectedDate.month, _selectedDate.day,
        _startTime.hour, _startTime.minute
    );

    // Cari tarif mock logic (menggunakan findBestTarif sebenarnya lebih akurat saat save)
    // Disini kita cari estimasi tarif pertama yg cocok
    Tarif? tarif = _findBestTarif(aset, bookingTime);

    _hourlyRate = tarif?.harga ?? 0;

    // Logic Basis
    if (tarif?.basisPerhitungan == 'per sesi') {
      _subtotal = _hourlyRate; // Flat
    } else {
      _subtotal = _hourlyRate * _durationHours; // Per jam
    }

    double inputDisc = double.tryParse(_discountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    _discount = inputDisc;
    _grandTotal = (_subtotal - _discount).clamp(0, double.infinity);
    
    Log.d('CreateBookingDialog', 'END _calculateBill | Rate: $_hourlyRate | Subtotal: $_subtotal | GrandTotal: $_grandTotal');
  }

  Future<void> _submit() async {
    Log.i('CreateBookingDialog', 'START _submit');
    if (_selectedPelanggan == null) {
      Log.w('CreateBookingDialog', 'Submit aborted: No Pelanggan selected');
      AppOverlayDialog.showWarning(context, message: "Pilih Pelanggan dulu!");
      return;
    }
    if (_selectedAsetId == null) {
      Log.w('CreateBookingDialog', 'Submit aborted: No Aset selected');
      AppOverlayDialog.showWarning(context, message: "Pilih Aset (Meja/Unit) dulu!");
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final startDateTime = DateTime(
          _selectedDate.year, _selectedDate.month, _selectedDate.day,
          _startTime.hour, _startTime.minute
      );

      DateTime endDateTime = DateTime(
          _selectedDate.year, _selectedDate.month, _selectedDate.day,
          _endTime.hour, _endTime.minute
      );
      if (_endTime.hour < _startTime.hour) endDateTime = endDateTime.add(const Duration(days: 1));

      final aset = _asetList.firstWhere((a) => a.id == _selectedAsetId);
      final tarif = _findBestTarif(aset, startDateTime);

      if (tarif == null) {
        Log.e('CreateBookingDialog', 'Tarif is null for combination Aset & StartTime');
        throw Exception("Tidak ada tarif tersedia untuk jam/hari ini.");
      }

      final bookingPayload = SesiBooking(
        id: widget.existingBooking?.id,
        tenantID: widget.tenantID,
        penggunaID: widget.penggunaID,
        dataPelanggan: _selectedPelanggan!.id!,
        asetID: _selectedAsetId,
        tarifID: tarif.id,
        penjualanID: widget.existingBooking?.penjualanID,
        waktuMulai: startDateTime,
        waktuSelesai: endDateTime,
        status: 'Aktif',
      );

      Log.d('CreateBookingDialog', 'Payload to send: ${bookingPayload.toJson()}');

      if (_isEditMode) {
        await _bookingService.updateBooking(bookingPayload);
        Log.i('CreateBookingDialog', 'Booking updated successfully');
      } else {
        await _bookingService.createBooking(bookingPayload);
        Log.i('CreateBookingDialog', 'Booking created successfully');
      }

      if (mounted) Navigator.pop(context, true);

    } catch (e) {
      Log.e('CreateBookingDialog', 'ERROR during submit', error: e);
      if (mounted) {
        // Parse error message — hapus prefix "Exception: " jika ada
        String errMsg = e.toString().replaceFirst('Exception: ', '');
        AppOverlayDialog.showError(context, title: "Booking Gagal", message: errMsg);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // --- WIDGETS ---

  // 1. Customer Selector (Searchable Modal)
  void _showPelangganSelector() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollCtrl) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: "Cari nama pelanggan...",
                            prefixIcon: const Icon(Icons.search),
                            filled: true,
                            fillColor: bgField,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          ),
                          onChanged: (val) {
                            // Implement local search filter if needed
                          },
                        ),
                      ),
                      const Gap(12),
                      InkWell(
                        onTap: () {
                          Navigator.pop(ctx);
                          _showAddPelangganForm();
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: accentColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white),
                        ),
                      )
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    itemCount: _pelangganList.length,
                    itemBuilder: (ctx, idx) {
                      final p = _pelangganList[idx];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: accentColor.withOpacity(0.1),
                          child: Text(p.namaPelanggan[0], style: TextStyle(color: accentColor, fontWeight: FontWeight.bold)),
                        ),
                        title: Text(p.namaPelanggan, style: AppTextStyles.w600_13),
                        // [FIX]: Menggunakan tipePelanggan karena nomorTelepon tidak ada di Model
                        subtitle: Text(p.tipePelanggan.toUpperCase(), style: AppTextStyles.bodySmall),
                        onTap: () {
                          setState(() => _selectedPelanggan = p);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAddPelangganForm() {
    final formKeyNewPelanggan = GlobalKey<FormState>();
    final namaCtrl = TextEditingController();
    final teleponCtrl = TextEditingController();
    String tipePelanggan = 'umum';
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom,
                left: 24,
                right: 24,
                top: 24,
              ),
              child: Form(
                key: formKeyNewPelanggan,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Tambah Pelanggan Baru", style: AppTextStyles.heading1.copyWith(fontSize: 18.0, color: primaryColor)),
                        IconButton(onPressed: () => Navigator.pop(modalCtx), icon: const Icon(Icons.close)),
                      ],
                    ),
                    const Gap(16),
                    TextFormField(
                      controller: namaCtrl,
                      decoration: InputDecoration(
                        labelText: "Nama Pelanggan",
                        filled: true, fillColor: bgField,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                      validator: (val) => val == null || val.trim().isEmpty ? "Nama wajib diisi" : null,
                    ),
                    const Gap(16),
                    TextFormField(
                      controller: teleponCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: "Nomor Telepon (Opsional)",
                        filled: true, fillColor: bgField,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const Gap(16),
                    DropdownButtonFormField<String>(
                      value: tipePelanggan,
                      decoration: InputDecoration(
                        labelText: "Tipe Pelanggan",
                        filled: true, fillColor: bgField,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)
                      ),
                      items: ["umum", "member", "korporat"].map((s) => DropdownMenuItem(value: s, child: Text(s.toUpperCase()))).toList(),
                      onChanged: (val) => setModalState(() => tipePelanggan = val!),
                    ),
                    const Gap(32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                        ),
                        onPressed: isSaving ? null : () async {
                          if (!formKeyNewPelanggan.currentState!.validate()) return;
                          
                          setModalState(() => isSaving = true);
                          try {
                            final newPelangganData = Pelanggan(
                              tenantID: widget.tenantID,
                              namaPelanggan: namaCtrl.text.trim(),
                              tipePelanggan: tipePelanggan,
                              nomorHp: teleponCtrl.text.trim().isNotEmpty ? teleponCtrl.text.trim() : null,
                            );
                            
                            final savedPelanggan = await _pelangganService.createPelanggan(newPelangganData);
                            
                            if (mounted) {
                              setState(() {
                                _pelangganList.add(savedPelanggan);
                                _selectedPelanggan = savedPelanggan;
                              });
                              Navigator.pop(modalCtx);
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Pelanggan berhasil ditambahkan!", style: TextStyle(color: Colors.white)), backgroundColor: Colors.green));
                            }
                          } catch (e) {
                            AppOverlayDialog.showError(context, message: e.toString());
                          } finally {
                            if (mounted) setModalState(() => isSaving = false);
                          }
                        },
                        child: isSaving 
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text("Simpan Pelanggan", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                    const Gap(24),
                  ],
                ),
              ),
            );
          }
        );
      }
    );
  }

  // 2. Main Content
  @override
  Widget build(BuildContext context) {
    if (_isLoadingInit) return const Center(child: CircularProgressIndicator());

    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 800;

    return Dialog(
      backgroundColor: Colors.white,
      elevation: 5,
      insetPadding: EdgeInsets.all(isDesktop ? 40 : 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        width: isDesktop ? 1000 : double.infinity,
        height: isDesktop ? 700 : size.height * 0.9,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
        child: isDesktop
            ? Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- KIRI: FORM SCROLLABLE ---
            Expanded(
              flex: 3,
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: _buildFormSection(), // Aman dari overflow sekarang
              ),
            ),

            // DIVIDER VERTICAL
            Container(width: 1, color: Colors.grey[200]),

            // --- KANAN: INVOICE & FOOTER ---
            Expanded(
              flex: 2,
              child: _buildInvoiceSection(), // Logic scroll ada di dalam method ini
            ),
          ],
        )
            : Column(
          children: [
            // Header Mobile
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey[200]!))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Reservasi Baru", style: AppTextStyles.bold16),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close))
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildFormSection(isMobile: true),
                    const Divider(thickness: 8, color: Color(0xFFF4F7FE)),
                    _buildInvoiceSection(isMobile: true),
                  ],
                ),
              ),
            ),
            // Footer Mobile Sticky
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white,),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("Total Bayar", style: AppTextStyles.bodyLarge.copyWith(fontSize: 10.0, color: Colors.grey)),
                      Text(NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(_grandTotal),
                          style: AppTextStyles.heading1.copyWith(fontSize: 16.0, color: primaryColor)),
                    ],
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: (_isSubmitting || !_isFormValid) ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isFormValid ? accentColor : Colors.grey[300],
                      foregroundColor: _isFormValid ? Colors.white : Colors.grey[500],
                      disabledBackgroundColor: Colors.grey[300],
                      disabledForegroundColor: Colors.grey[500],
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isSubmitting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white)) : const Text("Booking"),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  // --- SECTION: FORM INPUT (LEFT) ---
  Widget _buildFormSection({bool isMobile = false}) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMobile) ...[
            Text(_isEditMode ? "Edit Reservasi" : "Buat Reservasi", style: AppTextStyles.heading1.copyWith(fontSize: 24.0, color: primaryColor)),
            Text("Isi detail pelanggan dan aset di bawah", style: AppTextStyles.poppinsGrey11),
            const Gap(32),
          ],

          // 1. Pelanggan Selection (Custom Mock Input)
          Text("INFORMASI TAMU", style: AppTextStyles.heading1.copyWith(fontSize: 11.0, color: Colors.grey[400], letterSpacing: 1)),
          const Gap(12),
          InkWell(
            onTap: _showPelangganSelector,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: bgField,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.transparent),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: Icon(Icons.person_rounded, color: accentColor, size: 20),
                  ),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedPelanggan?.namaPelanggan ?? "Pilih Pelanggan",
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: _selectedPelanggan != null ? primaryColor : Colors.grey),
                        ),
                        if (_selectedPelanggan != null)
                          Text(_selectedPelanggan?.tipePelanggan ?? "Umum", style: AppTextStyles.poppinsGrey11),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down_circle_outlined, color: Colors.grey),
                ],
              ),
            ),
          ),

          const Gap(24),

          // 2. Asset Grid Selector
          Text("PILIH ASET / UNIT", style: AppTextStyles.heading1.copyWith(fontSize: 11.0, color: Colors.grey[400], letterSpacing: 1)),
          const Gap(12),
          SizedBox(
            height: 140, // Height for Grid
            child: _asetList.isEmpty
                ? const Center(child: Text("Tidak ada aset tersedia"))
                : GridView.builder(
              scrollDirection: Axis.horizontal,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 1, mainAxisExtent: 120, mainAxisSpacing: 12),
              itemCount: _asetList.length,
              itemBuilder: (ctx, idx) {
                final aset = _asetList[idx];
                final isSelected = _selectedAsetId == aset.id;
                return InkWell(
                  onTap: () {
                    setState(() { _selectedAsetId = aset.id; _calculateBill(); });
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected ? accentColor.withOpacity(0.05) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: isSelected ? accentColor : Colors.grey[200]!,
                          width: isSelected ? 2 : 1
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.table_restaurant_rounded, // Ganti sesuai tipe aset nanti
                          color: isSelected ? accentColor : Colors.grey,
                          size: 28,
                        ),
                        const Gap(8),
                        Text(
                          aset.namaAset,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected ? accentColor : Colors.black87
                          ),
                        ),
                        const Gap(4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(4)),
                          child: Text(aset.status.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.green)),
                        )
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const Gap(24),

          // 3. Time & Duration
          Text("WAKTU & DURASI", style: AppTextStyles.heading1.copyWith(fontSize: 11.0, color: Colors.grey[400], letterSpacing: 1)),
          const Gap(12),

          Row(
            children: [
              // Start Time Picker
              Expanded(
                flex: 4,
                child: InkWell(
                  onTap: () async {
                    final t = await showTimePicker(
                        context: context,
                        initialTime: _startTime,
                        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!)
                    );
                    if (t != null) _onStartTimeChanged(t);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(12)
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Mulai Jam", style: AppTextStyles.bodyLarge.copyWith(fontSize: 10.0, color: Colors.grey)),
                        Row(
                          children: [
                            Text(
                              "${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}",
                              style: AppTextStyles.heading1.copyWith(fontSize: 20.0, color: primaryColor),
                            ),
                            const Spacer(),
                            const Icon(Icons.access_time_filled, size: 20, color: Colors.grey),
                          ],
                        )
                      ],
                    ),
                  ),
                ),
              ),
              const Gap(12),
              const Icon(Icons.arrow_forward_rounded, color: Colors.grey),
              const Gap(12),
              // End Time Display (Read Only)
              Expanded(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: bgField,
                      borderRadius: BorderRadius.circular(12)
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Selesai (Otomatis)", style: AppTextStyles.bodyLarge.copyWith(fontSize: 10.0, color: Colors.grey)),
                      Row(
                        children: [
                          Text(
                            "${_endTime.hour.toString().padLeft(2, '0')}:${_endTime.minute.toString().padLeft(2, '0')}",
                            style: AppTextStyles.heading1.copyWith(fontSize: 20.0, color: Colors.grey[700]),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ),
            ],
          ),

          const Gap(16),
          // Duration Chips
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 6,
              separatorBuilder: (_, __) => const Gap(8),
              itemBuilder: (ctx, idx) {
                int hours = idx + 1;
                bool isSel = _durationHours == hours;
                return ChoiceChip(
                  label: Text("$hours Jam", style: AppTextStyles.bodyLarge.copyWith(fontSize: 12.0, color: isSel ? Colors.white : Colors.black87)),
                  selected: isSel,
                  selectedColor: primaryColor,
                  backgroundColor: Colors.white,
                  onSelected: (val) => _onDurationChanged(hours),
                );
              },
            ),
          ),

          const Gap(24),
          TextField(
            controller: _notesCtrl,
            decoration: InputDecoration(
                filled: true, fillColor: bgField,
                hintText: "Catatan khusus (Opsional)...",
                prefixIcon: const Icon(Icons.notes_rounded, color: Colors.grey),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)
            ),
          )
        ],
      ),
    );
  }

  // --- SECTION: INVOICE (RIGHT) ---
  Widget _buildInvoiceSection({bool isMobile = false}) {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    // Kita ekstrak kontennya agar bisa dipakai kondisional
    Widget invoiceContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Invoice Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),),
          child: Column(
            children: [
              _buildBillRow("Tarif per Jam", currency.format(_hourlyRate)),
              const Gap(8),
              _buildBillRow("Durasi", "$_durationHours Jam"),
              const Divider(height: 24, color: Colors.grey),
              _buildBillRow("Subtotal", currency.format(_subtotal), isBold: true),
            ],
          ),
        ),

        const Gap(24),

        // Config Tambahan (Diskon & Status)
        if (_isEditMode) ...[
          Text("PEMBAYARAN", style: AppTextStyles.heading1.copyWith(fontSize: 11.0, color: Colors.grey[400])),
          const Gap(12),
          TextField(
            controller: _discountCtrl,
            keyboardType: TextInputType.number,
            onChanged: (v) => setState(() => _calculateBill()),
            decoration: InputDecoration(
                labelText: "Diskon (Rp)",
                filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))
            ),
          ),
          const Gap(12),
          DropdownButtonFormField<String>(
            value: _paymentStatus,
            decoration: InputDecoration(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
            items: ["UNPAID", "PAID"].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
            onChanged: (val) => setState(() => _paymentStatus = val!),
          ),
          const Gap(24),
        ],
      ],
    );

    return Container(
      color: isMobile ? Colors.white : const Color(0xFFFAFBFF),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER (Desktop Only: Judul + Tombol Close)
          if (!isMobile) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                    "Rincian Biaya",
                    style: AppTextStyles.heading1.copyWith(fontSize: 20.0, color: primaryColor)
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.grey),
                  tooltip: "Tutup Dialog",
                ),
              ],
            ),
            const Gap(24),
          ],

          // [FIX] LOGIC SCROLLING ADAPTIF
          // Mobile: Langsung render konten (Scroll ditangani Parent)
          // Desktop: Bungkus Expanded + ScrollView (Scroll independen kolom kanan)
          if (isMobile)
            invoiceContent
          else
            Expanded(
              child: SingleChildScrollView(
                child: invoiceContent,
              ),
            ),

          // FOOTER BUTTON (Desktop Only - Sticky at Bottom)
          if (!isMobile)
            Container(
              margin: const EdgeInsets.only(top: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: primaryColor, borderRadius: BorderRadius.circular(16)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Total Tagihan", style: AppTextStyles.bodyLarge.copyWith(fontSize: 12.0, color: Colors.white70)),
                      Text(currency.format(_grandTotal), style: AppTextStyles.bodyLarge.copyWith(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  ElevatedButton(
                    onPressed: (_isSubmitting || !_isFormValid) ? null : _submit,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: _isFormValid ? Colors.white : Colors.white38,
                        foregroundColor: _isFormValid ? primaryColor : Colors.grey,
                        disabledBackgroundColor: Colors.white38,
                        disabledForegroundColor: Colors.grey,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16)
                    ),
                    child: _isSubmitting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator()) : const Text("BOOKING", style: TextStyle(fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            )
        ],
      ),
    );
  }

  Widget _buildBillRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.bodyLarge.copyWith(fontSize: 14.0, color: Colors.grey[600])),
        Text(value, style: AppTextStyles.bodyLarge.copyWith(color: primaryColor, fontWeight: isBold ? FontWeight.bold : FontWeight.w500, fontSize: 14)),
      ],
    );
  }
}