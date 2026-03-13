import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:flutter/foundation.dart';
import 'package:shimmer/shimmer.dart';
import 'package:produk_coba_coba/src/shared/widgets/app_overlay_dialog.dart';

// Models & Services
import 'package:produk_coba_coba/src/inventori/models/bahan_baku.dart';
import 'package:produk_coba_coba/src/inventori/screens/bahan_baku_form_screen.dart';
import 'package:produk_coba_coba/services/inventory_service.dart';

class BahanBakuListScreen extends StatefulWidget {
  final String tenantID;
  const BahanBakuListScreen({super.key, required this.tenantID});

  @override
  State<BahanBakuListScreen> createState() => _BahanBakuListScreenState();
}

class _BahanBakuListScreenState extends State<BahanBakuListScreen> {
  final InventoryService _apiService = InventoryService();

  List<BahanBaku> _allBahan = [];
  List<BahanBaku> _filteredBahan = [];
  bool _isLoading = true;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadBahanBaku();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredBahan = _allBahan.where((item) {
        return item.namaBahan.toLowerCase().contains(query);
      }).toList();
    });
  }

  Future<void> _loadBahanBaku() async {
    setState(() => _isLoading = true);
    try {
      if (kDebugMode) print('[Debug] BahanBakuList: Memuat data...');
      final data = await _apiService.getBahanBaku(widget.tenantID);

      if (kDebugMode) print('[Debug] BahanBakuList: Ditemukan ${data.length} item.');

      setState(() {
        _allBahan = data;
        _filteredBahan = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        AppOverlayDialog.showError(
          context,
          title: 'Gagal Memuat Bahan Baku',
          message: e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', ''),
        );
      }
    }
  }

  void _navigateToAddBahan() async {
    HapticFeedback.mediumImpact();
    if (kDebugMode) print('[Debug] Navigasi: Buka Form Tambah Bahan');

    final result = await Navigator.of(context).push<BahanBaku>(
      MaterialPageRoute(
        builder: (context) => BahanBakuFormScreen(tenantID: widget.tenantID),
      ),
    );

    if (result != null) {
      try {
        if (kDebugMode) print('[Debug] BahanBakuList: Simpan data baru...');
        await _apiService.createBahanBaku(result);
        _loadBahanBaku();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Bahan baku berhasil ditambahkan'), backgroundColor: Colors.green)
          );
        }
      } catch (e) {
        if (mounted) {
          AppOverlayDialog.showError(
            context,
            title: 'Gagal Tambah Bahan Baku',
            message: e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', ''),
          );
        }
      }
    }
  }

  // --- MODERN ACTION SHEET ---
  void _showActionSheet(BahanBaku bahan) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 20),

              // Header Item
              Text(bahan.namaBahan, style: AppTextStyles.heading1.copyWith(fontSize: 18.0)),
              Text("Stok: ${bahan.stok} ${bahan.satuan}", style: AppTextStyles.bodyLarge.copyWith(color: Colors.grey[600])),
              const SizedBox(height: 24),

              // Tombol Edit
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.edit_outlined, color: Colors.blue),
                ),
                title: Text("Edit Data", style: AppTextStyles.w600_13),
                onTap: () {
                  Navigator.pop(context);
                  _navigateToEdit(bahan);
                },
              ),

              const SizedBox(height: 8),

              // Tombol Hapus
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.delete_outline, color: Colors.red),
                ),
                title: Text("Hapus Data", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.red)),
                subtitle: Text("Aksi ini tidak dapat dibatalkan", style: AppTextStyles.bodyLarge.copyWith(fontSize: 12.0, color: Colors.grey)),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDelete(bahan);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _navigateToEdit(BahanBaku bahan) async {
    if (kDebugMode) print('[Debug] Navigasi: Buka Form Edit ID: ${bahan.id}');

    final result = await Navigator.of(context).push<BahanBaku>(
      MaterialPageRoute(
        builder: (context) => BahanBakuFormScreen(bahanBaku: bahan, tenantID: widget.tenantID),
      ),
    );

    if (result != null) {
      try {
        await _apiService.updateBahanBaku(result);
        _loadBahanBaku();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Data diperbarui'), backgroundColor: Colors.blue)
          );
        }
      } catch (e) {
        // Handle error
      }
    }
  }

  void _confirmDelete(BahanBaku bahan) async {
    final confirmed = await AppOverlayDialog.showConfirm(
      context,
      title: 'Hapus Bahan Baku?',
      message: "Anda yakin ingin menghapus '${bahan.namaBahan}'?",
      confirmText: 'Hapus',
      cancelText: 'Batal',
    );

    if (confirmed && bahan.id != null) {
      try {
        await _apiService.deleteBahanBaku(bahan.id!);
        _loadBahanBaku();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data dihapus')));
      } catch (e) {
        if (mounted) {
          AppOverlayDialog.showError(
            context,
            title: 'Gagal Hapus Bahan Baku',
            message: e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', ''),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFF8F9FA);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text('Bahan Baku', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        foregroundColor: Colors.black87,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // 1. SEARCH BAR (Sticky)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Cari bahan baku...",
                hintStyle: AppTextStyles.bodyLarge.copyWith(color: Colors.grey[400]),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: const Color(0xFFF3F4F6),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),

          // 2. LIST CONTENT
          Expanded(
            child: _isLoading
                ? _buildBahanSkeleton()
                : _filteredBahan.isEmpty
                ? Center(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.grass_outlined, size: 64, color: Colors.grey[300]),
                const SizedBox(height: 16),
                Text("Belum ada bahan baku", style: AppTextStyles.poppinsGrey11),
              ],
            ))
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _filteredBahan.length,
              itemBuilder: (context, index) {
                final item = _filteredBahan[index];
                return _buildBahanCard(item);
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddBahan,
        backgroundColor: Colors.green[700], // Warna Hijau untuk Bahan Baku
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text("Bahan Baru", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.white)),
      ),
    );
  }

  Widget _buildBahanCard(BahanBaku bahan) {
    final bool isStokAman = bahan.stok > 5; // Logika sederhana visualisasi stok

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showActionSheet(bahan),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // ICON IDENTITAS
                Container(
                  width: 50, height: 50,
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.grass, color: Colors.green),
                ),
                const SizedBox(width: 16),

                // TEXT INFO
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bahan.namaBahan,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      // Chip Stok Modern
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                            color: isStokAman ? Colors.green[50] : Colors.red[50],
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: isStokAman ? Colors.green[100]! : Colors.red[100]!)
                        ),
                        child: Text(
                          "Stok: ${bahan.stok} ${bahan.satuan}",
                          style: AppTextStyles.bodyLarge.copyWith(fontSize: 11.0, color: isStokAman ? Colors.green[700] : Colors.red[700]),
                        ),
                      )
                    ],
                  ),
                ),

                const Icon(Icons.more_vert, color: Colors.grey),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBahanSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 8,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey[200]!,
              highlightColor: Colors.grey[100]!,
              child: Row(
                children: [
                  Container(width: 50, height: 50, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12))),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(width: 180, height: 16, color: Colors.white),
                        const SizedBox(height: 8),
                        Container(width: 90, height: 18, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(width: 24, height: 24, color: Colors.white),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}