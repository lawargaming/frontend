import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gap/gap.dart';

// SERVICES & MODELS
import 'package:produk_coba_coba/services/booking_service.dart';
import 'package:produk_coba_coba/src/akses_booking/models/tarif.dart';
import 'package:produk_coba_coba/src/akses_booking/models/tipe_aset.dart';

class TarifFormDialog extends StatefulWidget {
  final String tenantID;
  final Tarif? existingData;
  final bool isDuplicate;
  final List<TipeAset> tipeAsetList;

  const TarifFormDialog({
    super.key,
    required this.tenantID,
    required this.tipeAsetList,
    this.existingData,
    this.isDuplicate = false,
  });

  @override
  State<TarifFormDialog> createState() => _TarifFormDialogState();
}

class _TarifFormDialogState extends State<TarifFormDialog> {
  final AsetBookingService _service = AsetBookingService();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _namaCtrl;
  late TextEditingController _hargaCtrl;

  late int _durasiMin;
  late int _prioritas;
  late String _basis;
  late String _jamMulai;
  late String _jamSelesai;
  late List<int> _selectedDays;
  late List<String> _selectedTipeIds;

  bool _isSubmitting = false;

  // Colors
  final Color _textPrimary = const Color(0xFF0F172A);
  final Color _textSecondary = const Color(0xFF64748B);
  final Color _accentColor = const Color(0xFF0F172A); // Dark Navy like reference

  @override
  void initState() {
    super.initState();
    final data = widget.existingData;
    final isDup = widget.isDuplicate;

    _namaCtrl = TextEditingController(text: data != null ? (isDup ? "${data.namaTarif} (Copy)" : data.namaTarif) : "");
    _hargaCtrl = TextEditingController(text: data?.harga.toInt().toString() ?? "0");

    _durasiMin = data?.durasiMinimum ?? 60;
    _prioritas = data?.prioritas ?? 1;
    _basis = data?.basisPerhitungan ?? "per jam";
    _jamMulai = data?.jamMulai ?? "08:00";
    _jamSelesai = data?.jamSelesai ?? "22:00";
    _selectedDays = List.from(data?.hariAktif ?? [0, 1, 2, 3, 4, 5, 6]);
    _selectedTipeIds = List.from(data?.tipeAsetID ?? []);
  }

  Future<void> _handleTimePick(bool isStart) async {
    final initialParts = (isStart ? _jamMulai : _jamSelesai).split(":");
    final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: int.parse(initialParts[0]), minute: int.parse(initialParts[1])),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!)
    );
    if (t != null) {
      final formatted = "${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}";
      setState(() {
        if (isStart) _jamMulai = formatted; else _jamSelesai = formatted;
      });
    }
  }

  Future<void> _submit() async {
    if (_namaCtrl.text.isEmpty) return;
    setState(() => _isSubmitting = true);

    try {
      final payload = Tarif(
        id: (widget.existingData != null && !widget.isDuplicate) ? widget.existingData!.id : null,
        tenantID: widget.tenantID,
        namaTarif: _namaCtrl.text,
        harga: double.tryParse(_hargaCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
        basisPerhitungan: _basis,
        durasiMinimum: _durasiMin,
        jamMulai: _jamMulai,
        jamSelesai: _jamSelesai,
        hariAktif: _selectedDays,
        prioritas: _prioritas,
        tipeAsetID: _selectedTipeIds,
      );

      if (widget.existingData != null && !widget.isDuplicate) {
        await _service.updateTarif(payload);
      } else {
        await _service.createTarif(payload);
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal: $e")));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Tarif?"),
        content: Text("Yakin menghapus '${widget.existingData?.namaTarif}'?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.pop(ctx);
                await _service.deleteTarif(widget.existingData!.id!, widget.tenantID);
                if (mounted) Navigator.pop(context, true);
              },
              child: const Text("Hapus")
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 600;

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        width: isMobile ? width : 500, // Fixed width desktop
        padding: const EdgeInsets.all(24),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.existingData != null ? "Edit Aturan" : "Buat Aturan Baru", style: GoogleFonts.dmSans(fontSize: 20, fontWeight: FontWeight.bold, color: _textPrimary)),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.grey))
              ],
            ),
            const Divider(height: 24),

            // CONTENT
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // NAMA TARIF
                    TextField(
                      controller: _namaCtrl,
                      decoration: _inputDecor("Nama Tarif (Cth: Reguler Pagi)"),
                      style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
                    ),
                    const Gap(16),

                    // HARGA & SATUAN
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _hargaCtrl,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecor("Harga", prefix: "Rp "),
                            style: GoogleFonts.dmSans(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                        const Gap(12),
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            value: _basis,
                            decoration: _inputDecor(""),
                            items: const [
                              DropdownMenuItem(value: "per jam", child: Text("/ Jam")),
                              DropdownMenuItem(value: "per sesi", child: Text("/ Sesi")),
                            ],
                            onChanged: (v) => setState(() => _basis = v!),
                          ),
                        ),
                      ],
                    ),
                    const Gap(24),

                    // WAKTU (Custom Row seperti gambar)
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _handleTimePick(true),
                            child: _buildTimeBox(_jamMulai, "Mulai", Icons.wb_sunny_outlined),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Icon(Icons.arrow_forward_rounded, color: Colors.grey),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => _handleTimePick(false),
                            child: _buildTimeBox(_jamSelesai, "Selesai", Icons.nights_stay_outlined),
                          ),
                        ),
                      ],
                    ),
                    const Gap(24),

                    // TIPE ASET
                    Text("Berlaku untuk Tipe Aset", style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.bold, color: _textSecondary)),
                    const Gap(8),
                    Wrap(
                      spacing: 8, runSpacing: 8,
                      children: widget.tipeAsetList.map((t) {
                        final isSel = _selectedTipeIds.contains(t.id);
                        return FilterChip(
                          label: Text(t.namaTipeAset),
                          selected: isSel,
                          onSelected: (v) => setState(() => v ? _selectedTipeIds.add(t.id!) : _selectedTipeIds.remove(t.id!)),
                          backgroundColor: Colors.white,
                          selectedColor: _textPrimary,
                          labelStyle: TextStyle(color: isSel ? Colors.white : _textPrimary, fontWeight: isSel ? FontWeight.bold : FontWeight.normal),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: Colors.grey[300]!)),
                          checkmarkColor: Colors.white,
                        );
                      }).toList(),
                    ),
                    const Gap(24),

                    // QUANTITY INPUTS (Prioritas & Durasi)
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Prioritas (1-10)", style: GoogleFonts.dmSans(fontSize: 11, color: _textSecondary, fontWeight: FontWeight.bold)),
                              const Gap(8),
                              _buildQuantityInput(_prioritas, (v) => setState(() => _prioritas = v), 1, 10),
                            ],
                          ),
                        ),
                        const Gap(16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Min Durasi (Min)", style: GoogleFonts.dmSans(fontSize: 11, color: _textSecondary, fontWeight: FontWeight.bold)),
                              const Gap(8),
                              _buildQuantityInput(_durasiMin, (v) => setState(() => _durasiMin = v), 15, 600, step: 15),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const Gap(24),
                    Text("Hari Aktif", style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.bold, color: _textSecondary)),
                    const Gap(8),
                    // Day Dots Selector
                    Wrap(
                      spacing: 12,
                      children: List.generate(7, (idx) {
                        final labels = ["M", "S", "S", "R", "K", "J", "S"];
                        final isSel = _selectedDays.contains(idx);
                        return InkWell(
                          onTap: () => setState(() => isSel ? _selectedDays.remove(idx) : _selectedDays.add(idx)),
                          child: Container(
                            width: 32, height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSel ? _textPrimary : Colors.grey[100],
                              shape: BoxShape.circle,
                            ),
                            child: Text(labels[idx], style: TextStyle(color: isSel ? Colors.white : Colors.grey, fontWeight: FontWeight.bold)),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),

            const Gap(20),

            // BUTTONS
            Row(
              children: [
                if (widget.existingData != null && !widget.isDuplicate) ...[
                  IconButton(
                    onPressed: _confirmDelete,
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    style: IconButton.styleFrom(
                        backgroundColor: Colors.red[50],
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.all(12)
                    ),
                  ),
                  const Gap(12),
                ],
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _textPrimary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white))
                          : const Text("Simpan Tarif Baru", style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  // --- WIDGET HELPER ---

  InputDecoration _inputDecor(String hint, {String? prefix}) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefix,
      filled: true, fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    );
  }

  Widget _buildTimeBox(String time, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.orange, size: 20),
          const Gap(12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
              Text(time, style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildQuantityInput(int value, Function(int) onChange, int min, int max, {int step = 1}) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(onPressed: value > min ? () => onChange(value - step) : null, icon: const Icon(Icons.remove, size: 16)),
          Text("$value", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          IconButton(onPressed: value < max ? () => onChange(value + step) : null, icon: const Icon(Icons.add, size: 16)),
        ],
      ),
    );
  }
}