import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

// Models & Services
import 'package:produk_coba_coba/src/inventori/models/produk.dart';
import 'package:produk_coba_coba/src/inventori/screens/produk_form_screen.dart';
import 'package:produk_coba_coba/src/inventori/screens/kelola_pajak_produk_dialog.dart';
import 'package:produk_coba_coba/services/inventory_service.dart';
import 'package:produk_coba_coba/src/core/constants/permission_constants.dart';
import 'package:produk_coba_coba/src/core/widgets/permission_guard.dart';
import '../../shared/widgets/app_overlay_dialog.dart';

class ProdukListScreen extends StatefulWidget {
  final String tenantID;
  const ProdukListScreen({super.key, required this.tenantID});

  @override
  State<ProdukListScreen> createState() => _ProdukListScreenState();
}

class _ProdukListScreenState extends State<ProdukListScreen> {
  final InventoryService _apiService = InventoryService();
  final NumberFormat _currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  List<Produk> _allProduk = [];
  List<Produk> _filteredProduk = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProduk();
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
      _filteredProduk = _allProduk.where((p) {
        return p.namaProduk.toLowerCase().contains(query);
      }).toList();
    });
  }

  Future<void> _loadProduk() async {
    setState(() => _isLoading = true);
    try {
      if (kDebugMode) print('[Debug] ProdukList: Memuat data...');
      final produk = await _apiService.getProduk(widget.tenantID);
      setState(() {
        _allProduk = produk;
        _filteredProduk = produk;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        AppOverlayDialog.showError(
          context,
          title: 'Gagal Memuat Produk',
          message: e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', ''),
        );
      }
    }
  }

  void _navigateToAddProduk() async {
    HapticFeedback.mediumImpact();
    final result = await Navigator.of(context).push<Produk>(
      MaterialPageRoute(builder: (context) => ProdukFormScreen(tenantID: widget.tenantID)),
    );
    if (result != null) {
      _saveProdukToApi(result, isEdit: false);
    }
  }

  Future<void> _saveProdukToApi(Produk produk, {required bool isEdit}) async {
    try {
      if (isEdit) {
        await _apiService.updateProduk(produk);
      } else {
        await _apiService.createProduk(produk);
      }
      _loadProduk();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEdit ? 'Produk diperbarui' : 'Produk ditambahkan'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        AppOverlayDialog.showError(
          context,
          title: isEdit ? 'Gagal Update Produk' : 'Gagal Tambah Produk',
          message: e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', ''),
        );
      }
    }
  }

  // --- MODERN ACTION SHEET ---
  void _showActionSheet(Produk produk) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 24),
              Row(
                children: [
                  Container(
                    width: 50, height: 50,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(10),
                      image: (produk.gambar != null && produk.gambar!.isNotEmpty)
                          ? DecorationImage(image: NetworkImage(produk.gambar!), fit: BoxFit.cover)
                          : null,
                    ),
                    child: (produk.gambar == null || produk.gambar!.isEmpty) ? const Icon(Icons.image, color: Colors.grey) : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(produk.namaProduk, style: AppTextStyles.heading1.copyWith(fontSize: 18.0)),
                        Text("Stok: ${produk.stok}", style: AppTextStyles.bodyLarge.copyWith(color: Colors.grey[600])),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // ── EDIT PRODUK ──
              PermissionGuard(
                permission: PermissionConstants.kelolaProduk,
                child: ListTile(
                  leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.edit_outlined, color: Colors.blue)),
                  title: Text("Edit Produk", style: AppTextStyles.w600_13),
                  subtitle: Text("Ubah nama, harga, atau resep", style: AppTextStyles.bodyLarge.copyWith(fontSize: 12.0, color: Colors.grey)),
                  onTap: () {
                    Navigator.pop(context);
                    _navigateToEditProduk(produk);
                  },
                ),
              ),
              const SizedBox(height: 8),

              // ── KELOLA PAJAK PRODUK ──
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFF0F4FF), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.receipt_long_rounded, color: Color(0xFF4361EE)),
                ),
                title: Text("Kelola Pajak Produk", style: AppTextStyles.w600_13),
                subtitle: Text("Assign atau hapus pajak untuk produk ini", style: AppTextStyles.bodyLarge.copyWith(fontSize: 12.0, color: Colors.grey)),
                onTap: () {
                  Navigator.pop(context);
                  _openKelolaPajak(produk);
                },
              ),
              const SizedBox(height: 8),

              // ── HAPUS PRODUK ──
              PermissionGuard(
                permission: PermissionConstants.kelolaProduk,
                child: ListTile(
                  leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.delete_outline, color: Colors.red)),
                  title: Text("Hapus Produk", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.red)),
                  subtitle: Text("Data akan dihapus permanen", style: AppTextStyles.bodyLarge.copyWith(fontSize: 12.0, color: Colors.grey)),
                  onTap: () {
                    Navigator.pop(context);
                    _confirmDelete(produk);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _navigateToEditProduk(Produk produk) async {
    final result = await Navigator.of(context).push<Produk>(
      MaterialPageRoute(builder: (context) => ProdukFormScreen(produk: produk, tenantID: widget.tenantID)),
    );
    if (result != null) {
      _saveProdukToApi(result, isEdit: true);
    }
  }

  void _openKelolaPajak(Produk produk) {
    showDialog(
      context: context,
      builder: (ctx) => KelolaPajakProdukDialog(
        produk: produk,
        tenantID: widget.tenantID,
      ),
    );
  }

  void _confirmDelete(Produk produk) async {
    final confirm = await AppOverlayDialog.showConfirm(
      context,
      title: 'Hapus Produk',
      message: 'Yakin hapus "${produk.namaProduk}"?\nData akan dihapus permanen.',
      confirmText: 'Hapus',
      cancelText: 'Batal',
    );
    if (confirm && produk.id != null) {
      try {
        await _apiService.deleteProduk(produk.id!);
        _loadProduk();
      } catch (e) {
        if (mounted) {
          AppOverlayDialog.showError(
            context,
            title: 'Gagal Hapus Produk',
            message: e.toString().replaceAll('Exception: ', '').replaceAll('ServerException: ', ''),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text('Daftar Produk', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // SEARCH BAR
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Cari nama produk...",
                hintStyle: AppTextStyles.bodyLarge.copyWith(color: Colors.grey[400]),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: const Color(0xFFF3F4F6),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),

          // LIST CONTENT
          Expanded(
            child: _isLoading
                ? _buildProdukSkeleton()
                : _filteredProduk.isEmpty
                ? Center(child: Text("Belum ada produk", style: AppTextStyles.poppinsGrey11))
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _filteredProduk.length,
              itemBuilder: (context, index) {
                final produk = _filteredProduk[index];
                final bool isStokAman = (produk.stok ?? 0) > 5;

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
                      onTap: () => _showActionSheet(produk),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            // Gambar
                            Container(
                              width: 60, height: 60,
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(12),
                                image: (produk.gambar != null && produk.gambar!.isNotEmpty)
                                    ? DecorationImage(image: NetworkImage(produk.gambar!), fit: BoxFit.cover)
                                    : null,
                              ),
                              child: (produk.gambar == null || produk.gambar!.isEmpty)
                                  ? const Icon(Icons.image_not_supported_outlined, color: Colors.grey)
                                  : null,
                            ),
                            const SizedBox(width: 16),
                            // Info
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    produk.namaProduk,
                                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
                                    maxLines: 1, overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    _currencyFormatter.format(produk.hargaJual ?? 0),
                                    style: AppTextStyles.w600_16.copyWith(fontSize: 13.0, color: Colors.blue[700]),
                                  ),
                                ],
                              ),
                            ),
                            // Stok Chip
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                  color: isStokAman ? Colors.green[50] : Colors.red[50],
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: isStokAman ? Colors.green[200]! : Colors.red[200]!)
                              ),
                              child: Text(
                                "Stok: ${produk.stok ?? 0}",
                                style: TextStyle(fontSize: 10, color: isStokAman ? Colors.green[700] : Colors.red[700], fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: PermissionGuard(
        permission: PermissionConstants.kelolaProduk,
        child: FloatingActionButton.extended(
          onPressed: _navigateToAddProduk,
          backgroundColor: Colors.blue[800],
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text("Produk Baru", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.white)),
        ),
      ),
    );
  }

  Widget _buildProdukSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey[200]!,
              highlightColor: Colors.grey[100]!,
              child: Row(
                children: [
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(width: double.infinity, height: 16, color: Colors.white),
                        const SizedBox(height: 8),
                        Container(width: 100, height: 14, color: Colors.white),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(width: 40, height: 14, color: Colors.white),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}