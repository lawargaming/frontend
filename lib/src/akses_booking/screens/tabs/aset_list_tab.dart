import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gap/gap.dart';
import 'package:shimmer/shimmer.dart';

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
  // Services
  final AsetBookingService _service = AsetBookingService();

  // Data State
  bool _isLoading = true;
  List<Aset> _asets = [];
  List<TipeAset> _tipeAsetList = [];

  // --- PALET WARNA MODERN ---
  final Color _bgScaffold = const Color(0xFFF8FAFC); // Abu sangat muda
  final Color _textPrimary = const Color(0xFF1E293B); // Slate-800
  final Color _textSecondary = const Color(0xFF64748B); // Slate-500
  final Color _accentColor = const Color(0xFF0F172A); // Hitam Kebiruan

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // --- LOGIC DATA ---

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      // Simulasi delay agar Shimmer terlihat sejenak (estetik)
      await Future.delayed(const Duration(milliseconds: 500));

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

  // --- CRUD ACTIONS ---

  void _showFormDialog({Aset? aset}) {
    // Responsive: Gunakan BottomSheet di Mobile, Dialog di Desktop
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 600;

    if (isMobile) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: _buildFormContent(ctx, aset: aset, isMobile: true),
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: SizedBox(
            width: 500,
            child: _buildFormContent(ctx, aset: aset, isMobile: false),
          ),
        ),
      );
    }
  }

  Widget _buildFormContent(BuildContext ctx, {Aset? aset, required bool isMobile}) {
    final isEdit = aset != null;
    final nameCtrl = TextEditingController(text: aset?.namaAset);
    String status = aset?.status ?? 'tersedia';
    String? selectedTipeAsetId = aset?.tipeAsetID ?? (_tipeAsetList.isNotEmpty ? _tipeAsetList.first.id : null);

    return StatefulBuilder(
        builder: (context, setModalState) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(isEdit ? "Edit Aset" : "Aset Baru", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
                    IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded, color: Colors.grey))
                  ],
                ),
                const Gap(24),

                // Form Fields
                Text("Nama Aset", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: _textSecondary)),
                const Gap(8),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    hintText: "Contoh: Meja VIP 01",
                    filled: true, fillColor: const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const Gap(16),

                Text("Tipe Aset", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: _textSecondary)),
                const Gap(8),
                DropdownButtonFormField<String>(
                  value: selectedTipeAsetId,
                  decoration: InputDecoration(
                    filled: true, fillColor: const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  items: _tipeAsetList.map((t) => DropdownMenuItem(value: t.id, child: Text(t.namaTipeAset))).toList(),
                  onChanged: (val) => setModalState(() => selectedTipeAsetId = val),
                ),
                const Gap(16),

                Text("Status Saat Ini", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: _textSecondary)),
                const Gap(8),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: InputDecoration(
                    filled: true, fillColor: const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  items: ['tersedia', 'digunakan', 'perbaikan'].map((s) => DropdownMenuItem(value: s, child: Text(s.toUpperCase()))).toList(),
                  onChanged: (val) => setModalState(() => status = val!),
                ),

                const Gap(32),

                // Action Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (nameCtrl.text.isEmpty) return;
                      Navigator.pop(ctx);
                      try {
                        final payload = Aset(
                            id: aset?.id,
                            namaAset: nameCtrl.text,
                            tipeAsetID: selectedTipeAsetId,
                            status: status,
                            tenantID: widget.tenantID
                        );
                        if (isEdit) await _service.updateAset(payload);
                        else await _service.createAset(payload);
                        _loadData(); // Refresh list
                      } catch (_) {}
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accentColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(isEdit ? "Simpan Perubahan" : "Tambah Aset"),
                  ),
                ),
                const Gap(12),
              ],
            ),
          );
        }
    );
  }

  void _confirmDelete(Aset aset) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Aset?"),
        content: Text("Anda yakin ingin menghapus '${aset.namaAset}'?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
          TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _service.deleteAset(aset.id!, widget.tenantID);
                _loadData();
              },
              child: const Text("Hapus", style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );
  }

  // --- MAIN BUILDER ---

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 600;

    return Scaffold(
      backgroundColor: _bgScaffold,
      // FAB hanya muncul di Mobile
      floatingActionButton: isMobile ? FloatingActionButton(
        onPressed: () => _showFormDialog(),
        backgroundColor: _accentColor,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ) : null,

      body: Column(
        children: [
          // --- 1. HEADER SECTION (Tanpa Search & Filter) ---
          Container(
            padding: const EdgeInsets.all(24),
            color: Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Daftar Aset", style: GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.bold, color: _textPrimary)),
                    Text("Kelola inventaris meja dan unit", style: GoogleFonts.dmSans(fontSize: 12, color: _textSecondary)),
                  ],
                ),
                if (!isMobile)
                  ElevatedButton.icon(
                    onPressed: () => _showFormDialog(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text("Aset Baru"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accentColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
              ],
            ),
          ),

          // --- 2. GRID CONTENT ---
          Expanded(
            child: _isLoading
                ? _buildShimmerLoading(isMobile)
                : _asets.isEmpty
                ? _buildEmptyState()
                : _buildGridList(isMobile),
          ),
        ],
      ),
    );
  }

  // --- UI HELPERS ---

  Widget _buildGridList(bool isMobile) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = isMobile ? 1 : (constraints.maxWidth > 900 ? 3 : 2);

        return GridView.builder(
          padding: const EdgeInsets.all(24),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: isMobile ? 2.8 : 2.5, // Rasio kartu
          ),
          itemCount: _asets.length,
          itemBuilder: (context, index) => _buildAssetCard(_asets[index]),
        );
      },
    );
  }

  Widget _buildAssetCard(Aset aset) {
    // --- STATUS COLOR LOGIC ---
    Color bgIcon;
    Color iconColor;
    Color borderIndicator;
    String status = aset.status.toLowerCase();

    if (status == 'digunakan') {
      bgIcon = const Color(0xFFF1F5F9); // Grey
      iconColor = const Color(0xFF64748B);
      borderIndicator = Colors.grey;
    } else if (status == 'perbaikan') {
      bgIcon = const Color(0xFFFEF2F2); // Red
      iconColor = const Color(0xFFEF4444);
      borderIndicator = Colors.redAccent;
    } else {
      // Tersedia
      bgIcon = const Color(0xFFECFDF5); // Green
      iconColor = const Color(0xFF10B981);
      borderIndicator = Colors.greenAccent;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Stack(
        children: [
          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Icon Box
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    color: bgIcon,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.table_restaurant_rounded, color: iconColor, size: 28),
                ),

                const Gap(16),

                // Text Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        aset.namaAset,
                        style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.bold, color: _textPrimary),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        _getNamaTipe(aset.tipeAsetID),
                        style: GoogleFonts.dmSans(fontSize: 12, color: _textSecondary),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                      ),
                      const Gap(4),
                      // Status Text Kecil
                      Row(
                        children: [
                          Container(width: 6, height: 6, decoration: BoxDecoration(color: borderIndicator, shape: BoxShape.circle)),
                          const Gap(6),
                          Text(status.toUpperCase(), style: GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w600, color: iconColor)),
                        ],
                      )
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Context Menu (Titik Tiga)
          Positioned(
            top: 4,
            right: 4,
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: Colors.grey),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onSelected: (val) {
                if (val == 'edit') _showFormDialog(aset: aset);
                if (val == 'delete') _confirmDelete(aset);
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), Gap(10), Text("Edit")])),
                const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18, color: Colors.red), Gap(10), Text("Hapus", style: TextStyle(color: Colors.red))])),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_rounded, size: 64, color: Colors.grey[300]),
          const Gap(16),
          Text(
              "Belum ada aset",
              style: GoogleFonts.dmSans(color: Colors.grey[500], fontWeight: FontWeight.w600)
          ),
        ],
      ),
    );
  }

  // --- SHIMMER LOADING (SKELETON) ---
  Widget _buildShimmerLoading(bool isMobile) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: GridView.builder(
        padding: const EdgeInsets.all(24),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: isMobile ? 1 : 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 2.8,
        ),
        itemCount: 6, // Fake items
        itemBuilder: (_, __) => Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        ),
      ),
    );
  }
}