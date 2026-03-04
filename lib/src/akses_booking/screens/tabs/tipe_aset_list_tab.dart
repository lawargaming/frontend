import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:produk_coba_coba/services/booking_service.dart';
import 'package:produk_coba_coba/src/akses_booking/models/tipe_aset.dart';
import 'package:shimmer/shimmer.dart';

class TipeAsetListTab extends StatefulWidget {
  final String tenantID;
  const TipeAsetListTab({super.key, required this.tenantID});

  @override
  State<TipeAsetListTab> createState() => _TipeAsetListTabState();
}

class _TipeAsetListTabState extends State<TipeAsetListTab> {
  final AsetBookingService _service = AsetBookingService();
  bool _isLoading = true;
  List<TipeAset> _dataList = [];

  // --- PALET WARNA (Sesuai Referensi AsetListTab) ---
  final Color scaffoldBg = const Color(0xFF1E1E1E); // Background Gelap (Container Dalam)
  final Color cardBgColor = Colors.white; // Background Putih (Luar & Kartu Item)
  final Color textPrimary = const Color(0xFF212529); // Hitam
  final Color textSecondary = const Color(0xFF6C757D); // Abu
  final Color iconBg = const Color(0xFF212529); // Hitam Pekat

  @override
  void initState() {
    super.initState();
    print('🚀 [DEBUG-TIPE] initState terpanggil. TenantID: ${widget.tenantID}');
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      print('   -> Request ke Service: getTipeAset(${widget.tenantID})');
      final data = await _service.getTipeAset(widget.tenantID);

      if (mounted) {
        setState(() {
          _dataList = data;
          _isLoading = false;
        });
        print('✅ [DEBUG-TIPE] UI siap dirender. Jumlah data: ${data.length}');
      }
    } catch (e) {
      print('❌ [DEBUG-TIPE] Error saat load data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        // ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  // --- DIALOG CREATE / EDIT ---
  void _showFormDialog({TipeAset? existingData}) {
    final isEdit = existingData != null;
    print('\n🛠 [DEBUG-TIPE] Membuka Dialog Form. Mode: ${isEdit ? "EDIT" : "CREATE"}');

    final namaCtrl = TextEditingController(text: existingData?.namaTipeAset);
    final descCtrl = TextEditingController(text: existingData?.deskripsi);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            width: 450, // Lebar ideal untuk desktop/tablet
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEdit ? "Edit Tipe Aset" : "Tambah Tipe Aset",
                      style: AppTextStyles.heading1.copyWith(fontSize: 18.0),
                    ),
                    IconButton(
                      // [FIX 2] Gunakan dialogContext untuk menutup dialog
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close),
                    )
                  ],
                ),
                const SizedBox(height: 24),

                // INPUT NAMA
                TextField(
                  controller: namaCtrl,
                  decoration: InputDecoration(
                    labelText: "Nama Kategori",
                    hintText: "Contoh: PS5, Meja Billiard, Lapangan",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    filled: true,
                    fillColor: const Color(0xFFF1F3F5),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  ),
                ),
                const SizedBox(height: 16),

                // INPUT DESKRIPSI
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: "Deskripsi (Opsional)",
                    hintText: "Keterangan tambahan...",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    filled: true,
                    fillColor: const Color(0xFFF1F3F5),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (namaCtrl.text.isEmpty) {
                        print('⚠️ [DEBUG-TIPE] Validasi Gagal: Nama kosong');
                        return;
                      }

                      Navigator.pop(dialogContext); // Tutup dialog dulu

                      try {
                        final payload = TipeAset(
                          id: existingData?.id,
                          tenantID: widget.tenantID,
                          namaTipeAset: namaCtrl.text,
                          deskripsi: descCtrl.text,
                        );

                        if (isEdit) {
                          print('🔄 [DEBUG-TIPE] Mengirim Request UPDATE...');
                          await _service.updateTipeAset(payload);
                        } else {
                          print('➕ [DEBUG-TIPE] Mengirim Request CREATE...');
                          await _service.createTipeAset(payload);
                        }

                        // Reload data
                        _loadData();
                      } catch (e) {
                        print('🔥 [DEBUG-TIPE] Gagal Simpan: $e');
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("$e"), backgroundColor: Colors.red),
                          );                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: iconBg,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(isEdit ? "Simpan Perubahan" : "Buat Baru"),
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }

  // --- DIALOG DELETE ---
  void _confirmDelete(TipeAset item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.red),
            const SizedBox(width: 8),
            Text("Hapus Kategori?", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text("Menghapus '${item.namaTipeAset}' dapat mempengaruhi aset yang terkait.", style: GoogleFonts.poppins()),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Batal", style: TextStyle(color: Colors.grey))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _service.deleteTipeAset(item.id!, widget.tenantID);
                print('✅ [DEBUG-TIPE] Hapus Berhasil!');
                _loadData();
              } catch (e) {
                print('🔥 [DEBUG-TIPE] Gagal Hapus: $e');
              }
            },
            child: const Text("Hapus"),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerLoad() {
    return Container(
      color: cardBgColor,
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(color: scaffoldBg, borderRadius: BorderRadius.circular(24)),
        padding: const EdgeInsets.all(24),
        child: Shimmer.fromColors(
          baseColor: Colors.grey[800]!,
          highlightColor: Colors.grey[700]!,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 30, width: 200, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)), margin: const EdgeInsets.only(bottom: 24)),
              Expanded(
                child: ListView.separated(
                  itemCount: 6,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (_, __) => Container(height: 70, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12))),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return _buildShimmerLoad();

    // --- MAIN CONTAINER (Identik dengan AsetListTab) ---
    return Container(
      color: cardBgColor, // Background Putih (Luar)
      padding: const EdgeInsets.all(16),
      child: Container(
        // Container Gelap/Rounded (Dalam)
        decoration: BoxDecoration(
          color: scaffoldBg, // 0xFF1E1E1E
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            // --- HEADER SECTION ---
            Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      "Daftar Tipe Aset",
                      style: AppTextStyles.bodyLarge.copyWith(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: () => _showFormDialog(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text("Tambah"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: textPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      textStyle: AppTextStyles.w600_13,
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, indent: 24, endIndent: 24, color: Colors.white10),

            // --- GRID CONTENT (OPTIMIZED) ---
            Expanded(
              child: _dataList.isEmpty
                  ? Center(child: Text("Belum ada tipe aset.\nBuat kategori baru (misal: PS5, Billiard).", textAlign: TextAlign.center, style: AppTextStyles.bodyLarge.copyWith(color: Colors.white54)))
                  : LayoutBuilder(
                builder: (context, constraints) {
                  final double width = constraints.maxWidth;

                  // 1. Tentukan Jumlah Kolom (Responsif)
                  // < 600px (HP) -> 1 Kolom
                  // > 600px (Tablet/PC) -> 2 Kolom
                  int crossAxisCount = width < 600 ? 1 : 2;

                  // 2. Hitung Rasio Card
                  double padding = 48.0; // 24 kiri + 24 kanan
                  double spacing = 16.0 * (crossAxisCount - 1);
                  double itemWidth = (width - padding - spacing) / crossAxisCount;

                  double targetHeight = 95.0; // Tinggi idaman (Ramping)
                  double childAspectRatio = itemWidth / targetHeight;

                  return GridView.builder(
                    padding: const EdgeInsets.all(24),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: childAspectRatio,
                    ),
                    itemCount: _dataList.length,
                    itemBuilder: (context, index) {
                      final item = _dataList[index];
                      return _buildTipeCard(item);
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

  // --- KARTU TIPE ASET (Mirip AsetListTab) ---
  Widget _buildTipeCard(TipeAset item) {
    return InkWell(
      onTap: () => _showFormDialog(existingData: item),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
            color: cardBgColor, // Putih
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE9ECEF), width: 1.5)
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 1. ICON BOX (Sama seperti AsetListTab)
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: iconBg, // Hitam Pekat
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.category_outlined, color: Colors.white, size: 24),
            ),

            const SizedBox(width: 12),

            // 2. INFO TEXT
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item.namaTipeAset,
                    style: AppTextStyles.bodyLarge.copyWith(color: textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.deskripsi != null && item.deskripsi!.isNotEmpty ? item.deskripsi! : "Tidak ada deskripsi",
                    style: AppTextStyles.bodyLarge.copyWith(fontSize: 11.0, color: textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // 3. ACTION BUTTONS (Ganti Badge Status dengan Tombol Edit/Hapus)
            // Karena Tipe Aset tidak punya 'Status'
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => _showFormDialog(existingData: item),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.all(6.0),
                    child: Icon(Icons.edit_outlined, color: Colors.blue[700], size: 20),
                  ),
                ),
                InkWell(
                  onTap: () => _confirmDelete(item),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.all(6.0),
                    child: Icon(Icons.delete_outline, color: Colors.red[700], size: 20),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}