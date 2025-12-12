import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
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
  List<TipeAset> _tipeAsetList = []; // Untuk dropdown di dialog

  // --- PALET WARNA MODERN ---
  final Color scaffoldBg = Colors.white; // Background Luar Putih
  final Color contentBg = const Color(0xFF1E1E1E); // Container Dalam Gelap
  final Color cardBgColor = Colors.white; // Kartu Putih

  final Color textPrimary = Colors.white; // Teks Header Putih
  final Color textCardPrimary = const Color(0xFF212529); // Teks Card Hitam
  final Color textCardSecondary = const Color(0xFF6C757D); // Teks Card Abu
  final Color iconBg = const Color(0xFF212529); // Icon Box Gelap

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

  // --- DIALOG TAMBAH TIPE ASET (Helper) ---
  Future<void> _showAddTipeDialog(Function(TipeAset) onCreated) async {
    final namaCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Buat Tipe Aset", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: namaCtrl,
          decoration: InputDecoration(
            labelText: "Nama Tipe",
            filled: true,
            fillColor: const Color(0xFFF5F5F5),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () async {
              if (namaCtrl.text.isEmpty) return;
              Navigator.pop(ctx);
              try {
                final newTipe = await _service.createTipeAset(TipeAset(namaTipeAset: namaCtrl.text, tenantID: widget.tenantID));
                onCreated(newTipe);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tipe berhasil dibuat"), backgroundColor: Colors.green));
              } catch (e) {
                // Handle Error
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.white),
            child: const Text("Simpan"),
          )
        ],
      ),
    );
  }

  // --- DIALOG FORM TARIF (MODERN UI) ---
  void _showTarifDialog({Tarif? tarif}) {
    final isEdit = tarif != null;
    final nameCtrl = TextEditingController(text: tarif?.namaTarif);
    final hargaCtrl = TextEditingController(text: tarif?.harga.toString() ?? '0');
    final durasiCtrl = TextEditingController(text: tarif?.durasiMinimum.toString() ?? '1'); // Fix to string
    String basis = tarif?.basisPerhitungan ?? 'per jam';

    // [UPDATE] Ambil item pertama dari list jika ada (untuk dropdown single sementara)
    // Jika nanti butuh multi-select, UI harus diubah jadi CheckboxList
    String? selectedTipeAsetId;
    if (tarif != null && tarif.tipeAsetID != null && tarif.tipeAsetID!.isNotEmpty) {
      selectedTipeAsetId = tarif.tipeAsetID!.first;
    }

    // Input Style Modern
    final inputDecor = InputDecoration(
      filled: true,
      fillColor: const Color(0xFFF1F3F5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: GoogleFonts.poppins(color: Colors.grey[600]),
    );

    bool isSubmitting = false;

    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          final screenWidth = MediaQuery.of(context).size.width;
          final dialogWidth = screenWidth > 550 ? 500.0 : screenWidth * 0.9;

          return StatefulBuilder(
              builder: (context, setStateDialog) {
                return Dialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: Container(
                    width: dialogWidth,
                    padding: const EdgeInsets.all(24),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header Dialog
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(isEdit ? "Edit Tarif" : "Tarif Baru", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF212529))),
                              IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => Navigator.pop(context),
                                color: Colors.grey,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              )
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Nama Tarif
                          Text("Nama Tarif", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                          const SizedBox(height: 8),
                          TextField(
                            controller: nameCtrl,
                            decoration: inputDecor.copyWith(hintText: "Contoh: Reguler Malam"),
                            style: GoogleFonts.poppins(color: const Color(0xFF212529)),
                          ),
                          const SizedBox(height: 16),

                          // Tipe Aset (Dengan Tombol Plus)
                          Text("Berlaku untuk Tipe Aset:", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: selectedTipeAsetId,
                                  decoration: inputDecor,
                                  hint: const Text("Pilih Tipe"),
                                  items: _tipeAsetList.map((t) => DropdownMenuItem(value: t.id, child: Text(t.namaTipeAset))).toList(),
                                  onChanged: (val) => setStateDialog(() => selectedTipeAsetId = val),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () => _showAddTipeDialog((newTipe) {
                                  if(context.mounted) {
                                    setState(() => _tipeAsetList.add(newTipe)); // Update list global
                                    setStateDialog(() => selectedTipeAsetId = newTipe.id); // Update dialog
                                  }
                                }),
                                child: Container(
                                  width: 50, height: 50,
                                  decoration: BoxDecoration(color: const Color(0xFF212529), borderRadius: BorderRadius.circular(12)),
                                  child: const Icon(Icons.add, color: Colors.white),
                                ),
                              )
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Harga & Basis Row
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("Harga (Rp)", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: hargaCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: inputDecor,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("Satuan", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                                    const SizedBox(height: 8),
                                    DropdownButtonFormField<String>(
                                      value: basis,
                                      decoration: inputDecor,
                                      items: ['per jam', 'per sesi'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                                      onChanged: (val) => setStateDialog(() => basis = val!),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Durasi Min
                          Text("Durasi Minimum", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                          const SizedBox(height: 8),
                          TextField(
                            controller: durasiCtrl,
                            decoration: inputDecor.copyWith(hintText: "Contoh: 1 Jam"),
                          ),
                          const SizedBox(height: 32),

                          Row(
                            children: [
                              if (isEdit) ...[
                                Expanded(
                                  child: SizedBox(
                                    height: 50,
                                    child: OutlinedButton(
                                      onPressed: () {
                                        Navigator.pop(context);
                                        _confirmDelete(tarif!);
                                      },
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(color: Colors.red),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      child: const Text("Hapus", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                              ],

                              Expanded(
                                flex: 2,
                                child: SizedBox(
                                  height: 50,
                                  child: ElevatedButton(
                                    onPressed: () async {
                                      if (nameCtrl.text.isEmpty) return;
                                      Navigator.pop(context);
                                      try {
                                        final newTarif = Tarif(
                                            id: tarif?.id,
                                            namaTarif: nameCtrl.text,
                                            basisPerhitungan: basis,
                                            harga: double.tryParse(hargaCtrl.text) ?? 0,
                                            durasiMinimum: int.tryParse(durasiCtrl.text) ?? 1,
                                            tenantID: widget.tenantID,
                                            tipeAsetID: selectedTipeAsetId != null ? [selectedTipeAsetId!] : []
                                        );
                                        if (isEdit) await _service.updateTarif(newTarif);
                                        else await _service.createTarif(newTarif);
                                        _loadData();
                                      } catch (_) {}
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF212529),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      elevation: 0,
                                    ),
                                    child: Text(isEdit ? "Simpan" : "Tambah", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                                  ),
                                ),
                              )
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                );
              }
          );
        }
    );
  }

  void _confirmDelete(Tarif tarif) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.red),
            const SizedBox(width: 8),
            Text("Hapus Tarif?", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text("Anda yakin ingin menghapus '${tarif.namaTarif}'?", style: GoogleFonts.poppins()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    // --- MAIN LAYOUT (White Scaffold -> Dark Rounded Container) ---
    return Container(
      color: scaffoldBg,
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: contentBg, // Hitam/Gelap
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          children: [
            // --- HEADER SECTION ---
            Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Daftar Tarif",
                    style: GoogleFonts.poppins(color: textPrimary, fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _showTarifDialog(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text("Tambah"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: textCardPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, indent: 24, endIndent: 24, color: Colors.white10),

            // --- GRID CONTENT ---
            // --- GRID CONTENT (OPTIMIZED) ---
            Expanded(
              child: _tarifs.isEmpty
                  ? Center(child: Text("Belum ada tarif.", style: GoogleFonts.poppins(color: Colors.grey)))
                  : LayoutBuilder(
                builder: (context, constraints) {
                  final double width = constraints.maxWidth;

                  // 1. Tentukan Jumlah Kolom (Sama persis dengan AsetListTab)
                  // < 600px (HP) -> 1 Kolom
                  // > 600px (Tablet/PC) -> 2 Kolom (FIXED)
                  int crossAxisCount = width < 600 ? 1 : 2;

                  // 2. Hitung Tinggi Card Agar Ramping
                  double padding = 48.0; // 24 kiri + 24 kanan
                  double spacing = 16.0 * (crossAxisCount - 1);
                  double itemWidth = (width - padding - spacing) / crossAxisCount;

                  double targetHeight = 95.0; // Tinggi idaman agar ramping
                  double childAspectRatio = itemWidth / targetHeight;

                  return GridView.builder(
                    padding: const EdgeInsets.all(24), // Padding dalam container rounded
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: childAspectRatio, // Rasio Dinamis
                    ),
                    itemCount: _tarifs.length,
                    itemBuilder: (context, index) {
                      final tarif = _tarifs[index];
                      return _buildTarifCard(tarif);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- KARTU TARIF (MODERN STYLE) ---
  Widget _buildTarifCard(Tarif tarif) {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    // Badge Color Logic (Beda warna per basis)
    Color badgeBg = const Color(0xFFE3F2FD); // Biru Muda (Per Jam)
    Color badgeText = const Color(0xFF0D47A1); // Biru Tua

    if (tarif.basisPerhitungan.toLowerCase().contains('sesi')) {
      badgeBg = const Color(0xFFF3E5F5); // Ungu Muda (Per Sesi)
      badgeText = const Color(0xFF4A148C); // Ungu Tua
    }

    return InkWell(
      onTap: () => _showTarifDialog(tarif: tarif),
      onLongPress: () => _confirmDelete(tarif),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
            color: cardBgColor, // Putih
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))
            ],
            border: Border.all(color: const Color(0xFFE9ECEF), width: 1.5)
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ICON BOX (Dolar/Money)
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                color: iconBg, // Hitam Pekat
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.monetization_on_outlined, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),

            // INFO TEXT
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tarif.namaTarif,
                    style: GoogleFonts.poppins(
                        color: textCardPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    currency.format(tarif.harga), // Harga
                    style: GoogleFonts.poppins(
                        color: textCardSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // BADGE BASIS (Pill)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                tarif.basisPerhitungan, // "per jam" / "per sesi"
                style: GoogleFonts.poppins(
                    color: badgeText,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}