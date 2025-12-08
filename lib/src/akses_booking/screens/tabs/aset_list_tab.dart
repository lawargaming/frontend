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

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final data = await _service.getAset(widget.tenantID);
      if (mounted) setState(() { _asets = data; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      if (kDebugMode) print("Error load aset: $e");
    }
  }

  // --- DIALOG TAMBAH TIPE ASET (Helper) ---
  Future<void> _showAddTipeDialog(Function(TipeAset) onCreated) async {
    final namaCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text("Buat Tipe Aset"),
        content: TextField(
          controller: namaCtrl,
          decoration: const InputDecoration(labelText: "Nama Tipe", filled: true, fillColor: Color(0xFFF5F5F5)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
          ElevatedButton(
            onPressed: () async {
              if (namaCtrl.text.isEmpty) return;
              Navigator.pop(ctx);
              try {
                final newTipe = await _service.createTipeAset(TipeAset(
                    namaTipeAset: namaCtrl.text,
                    tenantID: widget.tenantID
                ));
                onCreated(newTipe);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tipe berhasil dibuat"), backgroundColor: Colors.green));
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal: $e"), backgroundColor: Colors.red));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.white),
            child: const Text("Simpan"),
          )
        ],
      ),
    );
  }

  // --- POP UP FORM ASET (RESPONSIVE) ---
  void _showAsetDialog({Aset? aset}) {
    final isEdit = aset != null;
    final nameCtrl = TextEditingController(text: aset?.namaAset);
    String status = aset?.status ?? 'tersedia';
    String? selectedTipeAsetId = aset?.tipeAsetID;

    List<TipeAset> tipeAsetList = [];
    bool isLoadingTipe = true;
    bool isSubmitting = false;

    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          // RESPONSIVE WIDTH LOGIC
          final screenWidth = MediaQuery.of(context).size.width;
          // HP: 90% lebar layar, Tablet/Web: max 500px
          final dialogWidth = screenWidth > 550 ? 500.0 : screenWidth * 0.9;

          // Style Input
          final inputDecor = InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF5F5F5), // Abu-abu muda
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          );

          return StatefulBuilder(
              builder: (context, setStateDialog) {

                // Load Tipe Aset sekali jalan
                if (isLoadingTipe) {
                  _service.getTipeAset(widget.tenantID).then((data) {
                    if (context.mounted) {
                      setStateDialog(() {
                        tipeAsetList = data;
                        isLoadingTipe = false;
                        // Auto select
                        if (!isEdit && data.isNotEmpty) selectedTipeAsetId = data.first.id;
                        if (isEdit && selectedTipeAsetId != null) {
                          if (!data.any((t) => t.id == selectedTipeAsetId)) selectedTipeAsetId = null;
                        }
                      });
                    }
                  }).catchError((_) {
                    if (context.mounted) setStateDialog(() => isLoadingTipe = false);
                  });
                  isLoadingTipe = false;
                  return const Center(child: CircularProgressIndicator());
                }

                return Dialog(
                  backgroundColor: Colors.white,
                  insetPadding: const EdgeInsets.all(16), // Padding luar agar tidak mepet layar HP
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Container(
                    width: dialogWidth,
                    padding: const EdgeInsets.all(24),
                    child: SingleChildScrollView( // Agar bisa discroll saat keyboard muncul
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(isEdit ? "Edit Aset" : "Aset Baru", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
                              IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => Navigator.pop(context),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              )
                            ],
                          ),
                          const Divider(),
                          const SizedBox(height: 16),

                          // Nama Aset
                          Text("Nama Aset", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                          const SizedBox(height: 6),
                          TextField(
                            controller: nameCtrl,
                            decoration: inputDecor.copyWith(hintText: "Contoh: Meja Billiar 01"),
                          ),
                          const SizedBox(height: 16),

                          // Tipe Aset (Row: Dropdown + Tombol Plus)
                          Text("Kategori / Tipe", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded( // Agar dropdown memenuhi ruang sisa
                                child: DropdownButtonFormField<String>(
                                  isExpanded: true, // Mencegah overflow teks panjang
                                  value: selectedTipeAsetId,
                                  decoration: inputDecor.copyWith(contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
                                  hint: const Text("Pilih Tipe"),
                                  items: tipeAsetList.map((t) => DropdownMenuItem(value: t.id, child: Text(t.namaTipeAset, overflow: TextOverflow.ellipsis))).toList(),
                                  onChanged: (val) => setStateDialog(() => selectedTipeAsetId = val),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Tombol Tambah Tipe
                              InkWell(
                                onTap: () {
                                  _showAddTipeDialog((newTipe) {
                                    if (context.mounted) {
                                      setStateDialog(() {
                                        tipeAsetList.add(newTipe);
                                        selectedTipeAsetId = newTipe.id;
                                      });
                                    }
                                  });
                                },
                                child: Container(
                                  width: 50, height: 50, // Fixed size
                                  decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(8)),
                                  child: const Icon(Icons.add, color: Colors.white),
                                ),
                              )
                            ],
                          ),

                          const SizedBox(height: 16),

                          // Status
                          Text("Status", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            value: status,
                            decoration: inputDecor,
                            items: ['tersedia', 'digunakan', 'perbaikan'].map((s) => DropdownMenuItem(value: s, child: Text(s.toUpperCase()))).toList(),
                            onChanged: (val) => setStateDialog(() => status = val!),
                          ),

                          const SizedBox(height: 24),

                          // Tombol Simpan
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: isSubmitting ? null : () async {
                                if (nameCtrl.text.isEmpty) return;
                                if (selectedTipeAsetId == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tipe Aset wajib dipilih")));
                                  return;
                                }

                                setStateDialog(() => isSubmitting = true);

                                try {
                                  final newAset = Aset(
                                      id: aset?.id,
                                      namaAset: nameCtrl.text,
                                      tipeAsetID: selectedTipeAsetId,
                                      status: status,
                                      tenantID: widget.tenantID
                                  );

                                  if (isEdit) {
                                    await _service.updateAset(newAset);
                                  } else {
                                    await _service.createAset(newAset);
                                  }

                                  if (context.mounted) Navigator.pop(context);
                                  if (mounted) _loadData();
                                } catch (e) {
                                  setStateDialog(() => isSubmitting = false);
                                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal: $e")));
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.black,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                              ),
                              child: isSubmitting
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : Text(isEdit ? "Simpan Perubahan" : "Buat Aset"),
                            ),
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

  void _confirmDelete(Aset aset) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Aset?"),
        content: Text("Yakin hapus ${aset.namaAset}?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
          TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _service.deleteAset(aset.id!);
                if (mounted) _loadData();
              },
              child: const Text("Hapus", style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAsetDialog(),
        backgroundColor: Colors.white,
        child: const Icon(Icons.add, color: Colors.black),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _asets.isEmpty
          ? const Center(child: Text("Belum ada aset.", style: TextStyle(color: Colors.white)))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _asets.length,
        itemBuilder: (context, index) {
          final aset = _asets[index];
          return Card(
            color: const Color(0xFF2C2C2C),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.table_bar, color: Colors.white),
              ),
              title: Text(aset.namaAset, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
              subtitle: Text(aset.status.toUpperCase(), style: GoogleFonts.poppins(color: aset.status == 'tersedia' ? Colors.green : Colors.orange, fontSize: 12)),
              trailing: PopupMenuButton(
                icon: const Icon(Icons.more_vert, color: Colors.grey),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: Text("Edit")),
                  const PopupMenuItem(value: 'delete', child: Text("Hapus", style: TextStyle(color: Colors.red))),
                ],
                onSelected: (val) {
                  if (val == 'edit') _showAsetDialog(aset: aset);
                  if (val == 'delete') _confirmDelete(aset);
                },
              ),
            ),
          );
        },
      ),
    );
  }
}