import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:gap/gap.dart'; // Pastikan package gap terinstall, atau ganti dengan SizedBox
import 'package:produk_coba_coba/services/booking_service.dart';
import 'package:produk_coba_coba/src/akses_booking/models/tarif.dart';
import 'package:produk_coba_coba/src/akses_booking/models/tipe_aset.dart';

class TarifListTab extends StatefulWidget {
  final String tenantID;
  const TarifListTab({super.key, required this.tenantID});

  @override
  State<TarifListTab> createState() => _TarifListTabState();
}

class _TarifListTabState extends State<TarifListTab> {
  final AsetBookingService _service = AsetBookingService();
  bool _isLoading = true;
  List<Tarif> _tarifs = [];
  List<TipeAset> _tipeAsetList = [];

  // --- PALET WARNA MODERN ---
  final Color scaffoldBg = Colors.white;
  final Color contentBg = const Color(0xFF1E1E1E);
  final Color cardBgColor = Colors.white;

  final Color textPrimary = Colors.white;
  final Color textCardPrimary = const Color(0xFF212529);
  final Color textCardSecondary = const Color(0xFF6C757D);
  final Color iconBg = const Color(0xFF212529);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        _service.getTarif(widget.tenantID),
        _service.getTipeAset(widget.tenantID),
      ]);

      if (mounted) {
        setState(() {
          _tarifs = results[0] as List<Tarif>;
          _tipeAsetList = results[1] as List<TipeAset>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      if (kDebugMode) print("Error load tarif: $e");
    }
  }

  // --- DIALOG FORM TARIF (ENHANCED UX) ---
  void _showFormDialog({Tarif? existingData}) {
    final isEdit = existingData != null;

    // --- CONTROLLERS ---
    final namaCtrl = TextEditingController(text: existingData?.namaTarif);
    final hargaCtrl = TextEditingController(
        text: existingData?.harga.toInt().toString() ?? "0");
    final durasiCtrl = TextEditingController(
        text: existingData?.durasiMinimum.toString() ?? "60");

    // --- STATE VARIABLES ---
    String basis = existingData?.basisPerhitungan ?? "per jam";
    String jamMulai = existingData?.jamMulai ?? "00:00";
    String jamSelesai = existingData?.jamSelesai ?? "23:59";

    // Default Backend: 0=Minggu, 1=Senin...
    List<int> selectedDays = List.from(
        existingData?.hariAktif ?? [0, 1, 2, 3, 4, 5, 6]);
    List<String> selectedTipeAsetIds = List.from(
        existingData?.tipeAsetID ?? []);
    int prioritas = existingData?.prioritas ?? 1;

    // UI Helper: Label Hari 3 Huruf (Anti Ambigu)
    final List<String> dayLabels = [
      "Min",
      "Sen",
      "Sel",
      "Rab",
      "Kam",
      "Jum",
      "Sab"
    ];
    final List<String> dayFullNames = [
      "Minggu",
      "Senin",
      "Selasa",
      "Rabu",
      "Kamis",
      "Jumat",
      "Sabtu"
    ];

    // Helper: Time Picker Logic
    Future<void> pickTime(BuildContext context, bool isStart) async {
      final initialStr = isStart ? jamMulai : jamSelesai;
      final parts = initialStr.split(":");
      final initialTime = TimeOfDay(
          hour: int.parse(parts[0]), minute: int.parse(parts[1]));

      final picked = await showTimePicker(
          context: context,
          initialTime: initialTime,
          builder: (context, child) =>
              MediaQuery(data: MediaQuery.of(context).copyWith(
                  alwaysUse24HourFormat: true), child: child!)
      );

      if (picked != null) {
        final formatted = "${picked.hour.toString().padLeft(2, '0')}:${picked
            .minute.toString().padLeft(2, '0')}";
        // Update variabel lokal (StatefulBuilder akan me-refresh UI)
        if (isStart)
          jamMulai = formatted;
        else
          jamSelesai = formatted;
      }
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        // StatefulBuilder: Agar UI dalam dialog bisa berubah (misal saat klik hari/jam)
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final width = MediaQuery
                .of(context)
                .size
                .width;
            final isMobile = width < 600;
            // Lebar dialog adaptif: Full width di HP, Ramping di Tablet
            final dialogWidth = isMobile ? width * 0.95 : 600.0;

            // --- WIDGET TOMBOL SIMPAN (Reusable) ---
            Widget buildSaveButton() {
              return SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (namaCtrl.text.isEmpty) return;

                    Navigator.pop(context); // Tutup dialog form

                    try {
                      final payload = Tarif(
                        id: existingData?.id,
                        tenantID: widget.tenantID,
                        namaTarif: namaCtrl.text,
                        harga: double.tryParse(
                            hargaCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
                            0,
                        basisPerhitungan: basis,
                        durasiMinimum: int.tryParse(durasiCtrl.text) ?? 60,
                        jamMulai: jamMulai,
                        jamSelesai: jamSelesai,
                        hariAktif: selectedDays,
                        prioritas: prioritas,
                        tipeAsetID: selectedTipeAsetIds,
                      );

                      if (isEdit) {
                        await _service.updateTarif(payload);
                      } else {
                        await _service.createTarif(payload);
                      }
                      _loadData(); // Refresh list di background
                    } catch (e) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Error: $e")));
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF212529),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(isEdit ? "Simpan Perubahan" : "Buat Tarif",
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                ),
              );
            }

            // --- WIDGET TOMBOL HAPUS (Reusable) ---
            Widget buildDeleteButton() {
              return SizedBox(
                height: 50,
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context); // Tutup dialog form dulu
                    _confirmDelete(
                        existingData!); // Panggil dialog konfirmasi hapus
                  },
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  label: const Text("Hapus Tarif"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red[700],
                    side: BorderSide(color: Colors.red.shade200),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    backgroundColor: Colors.red.withOpacity(0.05),
                  ),
                ),
              );
            }

            return Dialog(
              backgroundColor: Colors.white,
              insetPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 24),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              child: Container(
                width: dialogWidth,
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // --- HEADER ---
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(isEdit ? "Edit Tarif" : "Tarif Baru",
                                style: GoogleFonts.poppins(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            Text("Atur harga dan otomatisasi",
                                style: GoogleFonts.poppins(
                                    fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                        IconButton(onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close))
                      ],
                    ),
                    const Divider(height: 24),

                    // --- FORM CONTENT (SCROLLABLE) ---
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. INFO DASAR
                            _sectionHeader(
                                "INFORMASI DASAR", Icons.info_outline),
                            const SizedBox(height: 12),

                            _modernInputLabel(
                                "Nama Tarif", "Contoh: Reguler Siang"),
                            TextField(
                              controller: namaCtrl,
                              decoration: _modernDecoration("Nama Tarif"),
                            ),
                            const SizedBox(height: 16),

                            _buildResponsiveLayout(
                              isMobile: isMobile,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _modernInputLabel(
                                        "Harga (Rp)", "Nominal biaya"),
                                    TextField(
                                      controller: hargaCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: _modernDecoration(
                                          "0", prefix: "Rp "),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _modernInputLabel(
                                        "Basis Hitungan", "Metode hitung"),
                                    DropdownButtonFormField<String>(
                                      value: basis,
                                      decoration: _modernDecoration(""),
                                      items: [
                                        DropdownMenuItem(value: "per jam",
                                            child: Text("Per Jam (Hourly)")),
                                        DropdownMenuItem(value: "per sesi",
                                            child: Text("Per Sesi (Flat)")),
                                      ],
                                      onChanged: (v) =>
                                          setDialogState(() => basis = v!),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            _modernInputLabel("Tipe Aset",
                                "Tarif ini berlaku untuk aset apa?"),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey[300]!),
                                  borderRadius: BorderRadius.circular(12)),
                              child: _tipeAsetList.isEmpty
                                  ? Text("Belum ada tipe aset.",
                                  style: GoogleFonts.poppins(
                                      fontSize: 12, color: Colors.red))
                                  : Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _tipeAsetList.map((tipe) {
                                  final isSelected = selectedTipeAsetIds
                                      .contains(tipe.id);
                                  return FilterChip(
                                    label: Text(tipe.namaTipeAset),
                                    selected: isSelected,
                                    selectedColor: Colors.black,
                                    labelStyle: TextStyle(color: isSelected
                                        ? Colors.white
                                        : Colors.black87),
                                    backgroundColor: Colors.grey[100],
                                    checkmarkColor: Colors.white,
                                    onSelected: (val) {
                                      setDialogState(() {
                                        if (val)
                                          selectedTipeAsetIds.add(tipe.id!);
                                        else
                                          selectedTipeAsetIds.remove(tipe.id!);
                                      });
                                    },
                                  );
                                }).toList(),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // 2. RULES ENGINE
                            _sectionHeader("JADWAL AKTIF (OTOMATIS)",
                                Icons.calendar_month_rounded,
                                color: Colors.blue),

                            // Info Box UX
                            Container(
                              margin: const EdgeInsets.symmetric(vertical: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: Colors.blue[50],
                                  borderRadius: BorderRadius.circular(8)),
                              child: Row(
                                children: [
                                  const Icon(Icons.lightbulb, size: 16,
                                      color: Colors.blue),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      "Tarif ini akan otomatis terpilih jika booking dibuat pada Hari & Jam di bawah ini.",
                                      style: GoogleFonts.poppins(fontSize: 11,
                                          color: Colors.blue[800]),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            _modernInputLabel("Hari Berlaku",
                                "Pilih hari aktif (Min = Minggu, dst)"),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: List.generate(7, (index) {
                                final isSelected = selectedDays.contains(index);
                                return ChoiceChip(
                                  label: Text(
                                    dayLabels[index],
                                    // Label Singkat (Min, Sen...)
                                    style: GoogleFonts.poppins(
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                        fontSize: 12,
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.black87
                                    ),
                                  ),
                                  selected: isSelected,
                                  selectedColor: Colors.black,
                                  backgroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      side: BorderSide(color: isSelected
                                          ? Colors.transparent
                                          : Colors.grey[300]!)
                                  ),
                                  onSelected: (val) {
                                    setDialogState(() {
                                      if (val)
                                        selectedDays.add(index);
                                      else
                                      if (selectedDays.length > 1) selectedDays
                                          .remove(index);
                                    });
                                  },
                                  tooltip: dayFullNames[index], // Tooltip Nama Lengkap
                                );
                              }),
                            ),
                            const SizedBox(height: 16),

                            _modernInputLabel(
                                "Jam Operasional", "Rentang waktu aktif"),
                            _buildResponsiveLayout(
                              isMobile: isMobile,
                              children: [
                                InkWell(
                                  onTap: () async {
                                    await pickTime(context, true);
                                    setDialogState(() {});
                                  },
                                  child: _timeBox(jamMulai, "Mulai"),
                                ),
                                const Icon(
                                    Icons.arrow_forward, color: Colors.grey),
                                InkWell(
                                  onTap: () async {
                                    await pickTime(context, false);
                                    setDialogState(() {});
                                  },
                                  child: _timeBox(jamSelesai, "Selesai"),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            _buildResponsiveLayout(
                              isMobile: isMobile,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _modernInputLabel("Prioritas (1-10)",
                                        "Semakin tinggi = Diutamakan"),
                                    TextField(
                                      keyboardType: TextInputType.number,
                                      controller: TextEditingController(
                                          text: prioritas.toString()),
                                      onChanged: (v) =>
                                      prioritas = int.tryParse(v) ?? 1,
                                      decoration: _modernDecoration(
                                          "Default: 1"),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _modernInputLabel("Min. Durasi (Menit)",
                                        "Syarat durasi main"),
                                    TextField(
                                      controller: durasiCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: _modernDecoration(
                                          "Default: 60"),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const Divider(height: 24),

                    // --- FOOTER BUTTONS (RESPONSIVE) ---
                    if (isMobile)
                    // MOBILE: 1 Kolom (Save diatas, Delete dibawah)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          buildSaveButton(),
                          if (isEdit) ...[
                            const SizedBox(height: 12),
                            buildDeleteButton(),
                            const SizedBox(height: 8),
                            Center(
                              child: Text(
                                "Hati-hati, data tidak bisa dikembalikan.",
                                style: GoogleFonts.poppins(
                                    fontSize: 10, color: Colors.grey),
                              ),
                            )
                          ]
                        ],
                      )
                    else
                    // DESKTOP/TABLET: 2 Kolom Sejajar
                      Row(
                        children: [
                          if (isEdit) ...[
                            Expanded(child: buildDeleteButton()),
                            const SizedBox(width: 16),
                          ],
                          Expanded(
                            flex: 2, // Tombol Simpan lebih dominan
                            child: buildSaveButton(),
                          ),
                        ],
                      )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDelete(Tarif tarif) {
    showDialog(
      context: context,
      builder: (ctx) =>
          AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.red),
                const SizedBox(width: 8),
                Text("Hapus Tarif?",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
              ],
            ),
            content: Text("Anda yakin ingin menghapus '${tarif.namaTarif}'?",
                style: GoogleFonts.poppins()),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                      "Batal", style: TextStyle(color: Colors.grey))),
              ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red,
                      foregroundColor: Colors.white),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      await _service.deleteTarif(tarif.id!, widget.tenantID);
                      _loadData();
                    } catch (_) {}
                  },
                  child: const Text("Ya, Hapus")
              ),
            ],
          ),
    );
  }

  // --- UI HELPERS ---

  Widget _sectionHeader(String title, IconData icon,
      {Color color = Colors.black87}) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(title, style: GoogleFonts.poppins(fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
            letterSpacing: 1)),
      ],
    );
  }

  Widget _modernInputLabel(String label, String helper) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.poppins(fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.grey[800])),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(helper, style: GoogleFonts.poppins(
              fontSize: 10, color: Colors.grey[500])),
        ),
      ],
    );
  }

  InputDecoration _modernDecoration(String hint, {String? prefix}) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!)),
      filled: true,
      fillColor: const Color(0xFFF8F9FA),
    );
  }

  Widget _buildResponsiveLayout(
      {required List<Widget> children, required bool isMobile}) {
    if (isMobile) {
      return Column(
        children: children
            .map((c) =>
            Padding(padding: const EdgeInsets.only(bottom: 12), child: c))
            .toList(),
      );
    } else {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children
            .asMap()
            .entries
            .map((entry) {
          return Expanded(
            child: Padding(
                padding: EdgeInsets.only(left: entry.key == 0 ? 0 : 12),
                child: entry.value),
          );
        }).toList(),
      );
    }
  }

  Widget _timeBox(String time, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey)),
              Text(time, style: GoogleFonts.poppins(
                  fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          const Icon(Icons.access_time, size: 20, color: Colors.grey),
        ],
      ),
    );
  }

  // --- KARTU TARIF ---
  Widget _buildTarifCard(Tarif tarif) {
    final currency = NumberFormat.currency(
        locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    Color badgeBg = const Color(0xFFE3F2FD);
    Color badgeText = const Color(0xFF0D47A1);

    if (tarif.basisPerhitungan.toLowerCase().contains('sesi')) {
      badgeBg = const Color(0xFFF3E5F5);
      badgeText = const Color(0xFF4A148C);
    }

    return InkWell(
      onTap: () => _showFormDialog(existingData: tarif),
      onLongPress: () => _confirmDelete(tarif),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 4))
            ],
            border: Border.all(color: const Color(0xFFE9ECEF), width: 1.5)
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                  Icons.monetization_on_outlined, color: Colors.white,
                  size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tarif.namaTarif,
                    style: GoogleFonts.poppins(color: textCardPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    currency.format(tarif.harga),
                    style: GoogleFonts.poppins(color: textCardSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: badgeBg, borderRadius: BorderRadius.circular(20)),
              child: Text(
                tarif.basisPerhitungan,
                style: GoogleFonts.poppins(color: badgeText,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3),
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Container(
      color: scaffoldBg,
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: contentBg,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4))
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Daftar Tarif", style: GoogleFonts.poppins(
                      color: textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
                  ElevatedButton.icon(
                    onPressed: () => _showFormDialog(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text("Tambah"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: textCardPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      textStyle: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(
                height: 1, indent: 24, endIndent: 24, color: Colors.white10),
            Expanded(
              child: _tarifs.isEmpty
                  ? Center(child: Text("Belum ada tarif.",
                  style: GoogleFonts.poppins(color: Colors.grey)))
                  : LayoutBuilder(
                builder: (context, constraints) {
                  final double width = constraints.maxWidth;
                  int crossAxisCount = width < 600 ? 1 : 2;
                  double padding = 48.0;
                  double spacing = 16.0 * (crossAxisCount - 1);
                  double itemWidth = (width - padding - spacing) /
                      crossAxisCount;
                  double targetHeight = 95.0;
                  double childAspectRatio = itemWidth / targetHeight;

                  return GridView.builder(
                    padding: const EdgeInsets.all(24),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: childAspectRatio,
                    ),
                    itemCount: _tarifs.length,
                    itemBuilder: (context, index) =>
                        _buildTarifCard(_tarifs[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}