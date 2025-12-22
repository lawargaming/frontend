import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/services/booking_service.dart';
import 'package:produk_coba_coba/src/akses_booking/models/aset.dart';
import 'package:produk_coba_coba/src/akses_booking/models/tipe_aset.dart';

class AsetListTab extends StatefulWidget {
  final String tenantID;
  const AsetListTab({super.key, required this.tenantID});

  @override
  State<AsetListTab> createState() => _AsetListTabState();
}

class _AsetListTabState extends State<AsetListTab> {
  final AsetBookingService _service = AsetBookingService();
  bool _isLoading = true;
  List<Aset> _asets = [];
  List<TipeAset> _tipeAsetList = [];

  // --- PALET WARNA (Sesuai Referensi) ---
  final Color scaffoldBg = const Color(0xFF1E1E1E); // Background Gelap
  final Color cardBgColor = Colors.white; // Putih Bersih
  final Color textPrimary = const Color(0xFF212529); // Hitam
  final Color textSecondary = const Color(0xFF6C757D); // Abu
  final Color iconBg = const Color(0xFF212529); // Hitam Pekat

  // Status Colors
  final Color statusTersedia = const Color(0xFF28A745);
  final Color statusDigunakan = const Color(0xFF6C757D);
  final Color statusPerbaikan = const Color(0xFFDC3545);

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
        _service.getAset(widget.tenantID),
        _service.getTipeAset(widget.tenantID),
      ]);

      if (mounted) {
        setState(() {
          _asets = results[0] as List<Aset>;
          _tipeAsetList = results[1] as List<TipeAset>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      if (kDebugMode) print("Error load aset: $e");
    }
  }

  String _getNamaTipe(String? tipeId) {
    if (tipeId == null) return "-";
    final tipe = _tipeAsetList.firstWhere(
            (t) => t.id == tipeId,
        orElse: () => TipeAset(namaTipeAset: "Unknown", tenantID: "")
    );
    return tipe.namaTipeAset;
  }

  // --- DIALOG FORM (Update: Tombol Hapus) ---
  void _showAsetDialog({Aset? aset}) {
    final isEdit = aset != null;
    final nameCtrl = TextEditingController(text: aset?.namaAset);
    String status = aset?.status ?? 'tersedia';
    String? selectedTipeAsetId = aset?.tipeAsetID;

    if (!isEdit && selectedTipeAsetId == null && _tipeAsetList.isNotEmpty) {
      selectedTipeAsetId = _tipeAsetList.first.id;
    }

    final inputDecor = InputDecoration(
      filled: true,
      fillColor: const Color(0xFFF1F3F5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: GoogleFonts.poppins(color: Colors.grey[600]),
    );

    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          final width = MediaQuery.of(context).size.width;
          final dialogWidth = width > 500 ? 450.0 : width * 0.9;

          return StatefulBuilder(
              builder: (context, setStateDialog) {
                return Dialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: Container(
                    width: dialogWidth,
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(isEdit ? "Edit Aset" : "Tambah Aset", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: textPrimary)),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(context),
                              color: Colors.grey,
                            )
                          ],
                        ),
                        const SizedBox(height: 24),

                        TextField(
                          controller: nameCtrl,
                          decoration: inputDecor.copyWith(labelText: "Nama Aset (cth: Meja 01)"),
                          style: GoogleFonts.poppins(color: textPrimary),
                        ),
                        const SizedBox(height: 16),

                        DropdownButtonFormField<String>(
                          value: selectedTipeAsetId,
                          decoration: inputDecor.copyWith(labelText: "Tipe Aset"),
                          items: _tipeAsetList.map((t) => DropdownMenuItem(value: t.id, child: Text(t.namaTipeAset))).toList(),
                          onChanged: (val) => setStateDialog(() => selectedTipeAsetId = val),
                        ),
                        const SizedBox(height: 16),

                        DropdownButtonFormField<String>(
                          value: status,
                          decoration: inputDecor.copyWith(labelText: "Status"),
                          items: ['tersedia', 'digunakan', 'perbaikan'].map((s) => DropdownMenuItem(value: s, child: Text(s.toUpperCase()))).toList(),
                          onChanged: (val) => setStateDialog(() => status = val!),
                        ),
                        const SizedBox(height: 32),

                        // BUTTON ROW (Delete & Save)
                        Row(
                          children: [
                            if (isEdit) ...[
                              Expanded(
                                child: SizedBox(
                                  height: 50,
                                  child: OutlinedButton(
                                    onPressed: () {
                                      Navigator.pop(context); // Tutup dialog edit dulu
                                      _confirmDelete(aset!);  // Buka konfirmasi hapus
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
                                      final newAset = Aset(
                                          id: aset?.id,
                                          namaAset: nameCtrl.text,
                                          tipeAsetID: selectedTipeAsetId,
                                          status: status,
                                          tenantID: widget.tenantID
                                      );
                                      if (isEdit) await _service.updateAset(newAset);
                                      else await _service.createAset(newAset);
                                      _loadData();
                                    } catch (_) {}
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: textPrimary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    elevation: 0,
                                  ),
                                  child: Text(isEdit ? "Simpan" : "Tambah", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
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
          );
        }
    );
  }

  // --- CONFIRM DELETE (Peringatan) ---
  void _confirmDelete(Aset aset) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.red),
            const SizedBox(width: 8),
            Text("Hapus Aset?", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text("Anda yakin ingin menghapus '${aset.namaAset}'?\nData yang dihapus tidak dapat dikembalikan.", style: GoogleFonts.poppins()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () async {
                Navigator.pop(ctx);
                await _service.deleteAset(aset.id!, widget.tenantID);                if (mounted) _loadData();
              },
              child: const Text("Ya, Hapus")
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: Colors.white));

    return Container(
      color:  cardBgColor, // Background Gelap Utama (Di luar container rounded)
      padding: const EdgeInsets.all(16), // Memberikan jarak agar terlihat mengambang
      child:
      Container(
        // Container Putih Rounded
        decoration: BoxDecoration(
          color: scaffoldBg, // Putih/Abu Terang
          borderRadius: BorderRadius.circular(24), // Radius Besar agar Rounded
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
              // --- HEADER SECTION (Di dalam container rounded) ---
              Container(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        "Daftar Aset",
                        style: GoogleFonts.poppins(color: cardBgColor, fontSize: 20, fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis, // Potong teks jika kepanjangan
                      ),
                    ),
                    const SizedBox(width: 16), // Jarak aman

                    ElevatedButton.icon(
                      onPressed: () => _showAsetDialog(),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text("Tambah"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:  Colors.white,
                        foregroundColor: textPrimary,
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

              // --- GRID CONTENT (OPTIMIZED) ---
              Expanded(
                child: _asets.isEmpty
                    ? Center(child: Text("Belum ada aset terdaftar.", style: GoogleFonts.poppins(color: Colors.grey)))
                    : LayoutBuilder(
                  builder: (context, constraints) {
                    final double width = constraints.maxWidth;

                    // 1. Tentukan Jumlah Kolom
                    // < 600px (HP) -> 1 Kolom
                    // > 600px (Tablet/PC) -> 2 Kolom (FIXED)
                    int crossAxisCount = width < 600 ? 1 : 2;

                    // 2. Hitung Tinggi Card Agar Ramping
                    // Kita ingin tinggi card sekitar 95px - 100px.
                    // Rumus Aspect Ratio = Lebar Item / Tinggi Item
                    // Lebar Item = (Lebar Layar - Padding) / Jumlah Kolom

                    double padding = 48.0; // 24 kiri + 24 kanan
                    double spacing = 16.0 * (crossAxisCount - 1);
                    double itemWidth = (width - padding - spacing) / crossAxisCount;

                    double targetHeight = 95.0; // Tinggi idaman agar ramping
                    double childAspectRatio = itemWidth / targetHeight;

                    return GridView.builder(
                      padding: const EdgeInsets.all(24),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: childAspectRatio, // Rasio Dinamis
                      ),
                      itemCount: _asets.length,
                      itemBuilder: (context, index) {
                        final aset = _asets[index];
                        return _buildAsetCard(aset);
                      },
                    );
                  },
                ),
              ),
            ]),
      ),
    );
  }

  // --- KARTU ASET (REVISI: ANTI OVERFLOW) ---
  Widget _buildAsetCard(Aset aset) {
    final String statusKey = aset.status.toLowerCase();

    // Modern Soft Palette
    Color badgeBg = const Color(0xFFE6F4EA);
    Color badgeText = const Color(0xFF1E7E34);

    if (statusKey == 'digunakan') {
      badgeBg = const Color(0xFFF2F2F2);
      badgeText = const Color(0xFF495057);
    }
    if (statusKey == 'perbaikan') {
      badgeBg = const Color(0xFFF8D7DA);
      badgeText = const Color(0xFF721C24);
    }

    return InkWell(
      onTap: () => _showAsetDialog(aset: aset),
      onLongPress: () => _confirmDelete(aset),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
            ],
            border: Border.all(color: const Color(0xFFE9ECEF), width: 1.5)
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 1. ICON BOX (Fixed Size)
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF212529),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.table_restaurant_rounded, color: Colors.white, size: 24),
            ),

            const SizedBox(width: 12), // Jarak antar elemen

            // 2. INFO TEXT (Flexible agar tidak overflow)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    aset.namaAset,
                    style: GoogleFonts.poppins(
                        color: textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis, // Potong teks jika kepanjangan
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _getNamaTipe(aset.tipeAsetID),
                    style: GoogleFonts.poppins(
                        color: textSecondary,
                        fontSize: 11
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis, // Potong teks jika kepanjangan
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8), // Jarak aman sebelum badge

            // 3. STATUS BADGE (Ukuran menyesuaikan isi, tapi tidak boleh menekan teks sampai hilang)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                aset.status.toLowerCase(),
                style: GoogleFonts.poppins(
                    color: badgeText,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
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