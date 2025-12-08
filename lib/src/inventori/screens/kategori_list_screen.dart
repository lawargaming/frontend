import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart'; // Pastikan package ini ada
import 'package:flutter/foundation.dart'; // Untuk kDebugMode

// Import Model & Service
import 'package:produk_coba_coba/src/inventori/models/kategori.dart';
import 'package:produk_coba_coba/src/inventori/screens/kategori_form_screen.dart';
import 'package:produk_coba_coba/services/inventory_service.dart';

class KategoriListScreen extends StatefulWidget {
  final String tenantID;
  const KategoriListScreen({super.key, required this.tenantID});

  @override
  State<KategoriListScreen> createState() => _KategoriListScreenState();
}

class _KategoriListScreenState extends State<KategoriListScreen> {
  final InventoryService _apiService = InventoryService();

  // State Data
  List<Kategori> _allKategori = [];
  List<Kategori> _filteredKategori = [];
  bool _isLoading = true;

  // Controller Search
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (kDebugMode) print('[Debug] KategoriList: Init State - TenantID: ${widget.tenantID}');
    _loadKategori();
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
      _filteredKategori = _allKategori.where((k) {
        return k.namaKategori.toLowerCase().contains(query) ||
            k.kodeKategori.toLowerCase().contains(query);
      }).toList();
    });
  }

  // --- LOAD DATA ---
  Future<void> _loadKategori() async {
    setState(() => _isLoading = true);
    try {
      if (kDebugMode) print('[Debug] KategoriList: Memanggil API getKategori...');

      final data = await _apiService.getKategori(widget.tenantID);

      if (kDebugMode) print('[Debug] KategoriList: Berhasil memuat ${data.length} kategori.');

      setState(() {
        _allKategori = data;
        _filteredKategori = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (kDebugMode) print('[Debug] KategoriList Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memuat: $e')));
      }
    }
  }

  // --- NAVIGASI CREATE ---
  void _navigateToAddKategori() async {
    HapticFeedback.mediumImpact();
    if (kDebugMode) print('[Debug] Navigasi: Buka Form Tambah Kategori');

    final result = await Navigator.of(context).push<Kategori>(
      MaterialPageRoute(
        builder: (context) => KategoriFormScreen(tenantID: widget.tenantID),
      ),
    );

    if (result != null) {
      try {
        if (kDebugMode) print('[Debug] KategoriList: Menerima data baru: ${result.namaKategori}. Menyimpan...');
        await _apiService.createKategori(result);
        _loadKategori(); // Refresh
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Kategori berhasil dibuat'), backgroundColor: Colors.green)
          );
        }
      } catch (e) {
        if (kDebugMode) print('[Debug] Error Create: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red)
          );
        }
      }
    }
  }

  // --- NAVIGASI EDIT ---
  void _navigateToEditKategori(Kategori kategori) async {
    if (kDebugMode) print('[Debug] Navigasi: Buka Form Edit ID: ${kategori.id}');

    final result = await Navigator.of(context).push<Kategori>(
      MaterialPageRoute(
        builder: (context) => KategoriFormScreen(kategori: kategori, tenantID: widget.tenantID),
      ),
    );

    if (result != null) {
      try {
        if (kDebugMode) print('[Debug] KategoriList: Update data ID: ${result.id}...');
        await _apiService.updateKategori(result);
        _loadKategori(); // Refresh
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Data diperbarui'), backgroundColor: Colors.blue)
          );
        }
      } catch (e) {
        if (kDebugMode) print('[Debug] Error Update: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal update: $e')));
        }
      }
    }
  }

  // --- DELETE LOGIC ---
  void _confirmDelete(Kategori kategori) {
    if (kDebugMode) print('[Debug] Dialog: Konfirmasi hapus ${kategori.namaKategori}');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Hapus Kategori?"),
        content: Text("Anda yakin ingin menghapus '${kategori.namaKategori}'? Data tidak bisa dikembalikan.", style: GoogleFonts.poppins()),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Batal", style: TextStyle(color: Colors.grey))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, elevation: 0),
            onPressed: () async {
              Navigator.pop(ctx);
              if (kategori.id != null) {
                try {
                  if (kDebugMode) print('[Debug] Menghapus ID: ${kategori.id}');
                  await _apiService.deleteKategori(kategori.id!);
                  _loadKategori();
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kategori dihapus')));
                } catch (e) {
                  if (kDebugMode) print('[Debug] Error Delete: $e');
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal hapus: $e')));
                }
              } else {
                if (kDebugMode) print('[Error] ID Kategori null, tidak bisa hapus.');
              }
            },
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  // --- MODERN ACTION SHEET (Menu Bawah) ---
  void _showActionSheet(Kategori kategori) {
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
              // Handle Bar
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 24),

              // Judul Item
              Text(kategori.namaKategori, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
              Text("Kode: ${kategori.kodeKategori}", style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 24),

              // Tombol Edit
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.edit_outlined, color: Colors.blue),
                ),
                title: Text("Edit Kategori", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                subtitle: Text("Ubah nama atau kode", style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
                onTap: () {
                  Navigator.pop(context);
                  _navigateToEditKategori(kategori);
                },
              ),

              const SizedBox(height: 8),

              // Tombol Hapus
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.delete_outline, color: Colors.red),
                ),
                title: Text("Hapus Kategori", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.red)),
                subtitle: Text("Data tidak bisa dikembalikan", style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDelete(kategori);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFF8F9FA); // Abu sangat muda

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text('Kategori Produk', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.black87)),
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
          // 1. Search Bar Sticky
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 5))],
            ),
            child: TextField(
              controller: _searchController,
              style: GoogleFonts.poppins(),
              decoration: InputDecoration(
                hintText: "Cari kategori...",
                hintStyle: GoogleFonts.poppins(color: Colors.grey[400]),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: const Color(0xFFF3F4F6),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),

          // 2. List Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredKategori.isEmpty
                ? Center(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.category_outlined, size: 64, color: Colors.grey[300]),
                const SizedBox(height: 16),
                Text("Belum ada kategori", style: GoogleFonts.poppins(color: Colors.grey)),
              ],
            ))
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _filteredKategori.length,
              itemBuilder: (context, index) {
                final kategori = _filteredKategori[index];
                return _buildKategoriCard(kategori);
              },
            ),
          ),
        ],
      ),
      // Floating Action Button Extended
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddKategori,
        backgroundColor: Colors.purple[700], // Warna tema Kategori
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text("Kategori Baru", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.white)),
        elevation: 4,
      ),
    );
  }

  // Widget Kartu Kategori
  Widget _buildKategoriCard(Kategori kategori) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showActionSheet(kategori), // Buka menu bawah saat diklik
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // Icon Container
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.category, color: Colors.purple),
                ),
                const SizedBox(width: 16),

                // Text Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kategori.namaKategori,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15, color: Colors.black87),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "Kode: ${kategori.kodeKategori}",
                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ),

                // More Icon
                const Icon(Icons.more_vert, color: Colors.grey),
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn().slideY(begin: 0.1);
  }
}