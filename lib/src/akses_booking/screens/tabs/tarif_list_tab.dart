// [FILE: lib/src/akses_booking/screens/tabs/tarif_list_tab.dart]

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

  @override
  void initState() {
    super.initState();
    if (kDebugMode) print("🚀 [TarifTab] InitState");
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      if (kDebugMode) print("📡 [TarifTab] Memanggil API getTarif...");
      final data = await _service.getTarif(widget.tenantID);

      if (kDebugMode) print("✅ [TarifTab] Selesai. ${data.length} data");

      if (mounted) {
        setState(() {
          _tarifs = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (kDebugMode) print("🛑 [TarifTab] Error: $e");
      if (mounted) setState(() => _isLoading = false);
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
                final newTipe = await _service.createTipeAset(TipeAset(namaTipeAset: namaCtrl.text, tenantID: widget.tenantID));
                onCreated(newTipe);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tipe berhasil dibuat"), backgroundColor: Colors.green));
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal: $e"), backgroundColor: Colors.red));
              }
            },
            child: const Text("Simpan"),
          )
        ],
      ),
    );
  }

  // --- DIALOG FORM TARIF ---
  void _showTarifDialog({Tarif? tarif}) {
    if (kDebugMode) print("PopUp Tarif dibuka.");

    final isEdit = tarif != null;
    final nameCtrl = TextEditingController(text: tarif?.namaTarif);
    final hargaCtrl = TextEditingController(text: tarif?.harga.toString() ?? '0');
    final durasiCtrl = TextEditingController(text: tarif?.durasiMinimum ?? '1 Jam');
    String basis = tarif?.basisPerhitungan ?? 'per jam';

    String? selectedTipeAsetId;
    if (tarif != null && tarif.tipeAsetID != null && tarif.tipeAsetID!.isNotEmpty) {
      selectedTipeAsetId = tarif.tipeAsetID!.first;
    }

    List<TipeAset> tipeAsetList = [];
    bool isLoadingTipe = true;
    bool isSubmitting = false;

    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          final screenWidth = MediaQuery.of(context).size.width;
          final dialogWidth = screenWidth > 550 ? 500.0 : screenWidth * 0.9;

          final inputDecor = InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF5F5F5),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          );

          return StatefulBuilder(
              builder: (context, setStateDialog) {

                // Load Tipe Aset
                if (isLoadingTipe) {
                  _service.getTipeAset(widget.tenantID).then((data) {
                    if (context.mounted) {
                      setStateDialog(() {
                        tipeAsetList = data;
                        isLoadingTipe = false;
                        if (!isEdit && data.isNotEmpty) selectedTipeAsetId = data.first.id;
                      });
                    }
                  }).catchError((_) { if(context.mounted) setStateDialog(() => isLoadingTipe = false); });
                  isLoadingTipe = false;
                  return const Center(child: CircularProgressIndicator());
                }

                return Dialog(
                  backgroundColor: Colors.white,
                  insetPadding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Container(
                    width: dialogWidth,
                    padding: const EdgeInsets.all(24),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(isEdit ? "Edit Tarif" : "Tarif Baru", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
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

                          // Nama Tarif
                          Text("Nama Tarif", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                          const SizedBox(height: 6),
                          TextField(
                            controller: nameCtrl,
                            decoration: inputDecor.copyWith(hintText: "Contoh: Reguler Malam"),
                          ),
                          const SizedBox(height: 16),

                          // Tipe Aset
                          Text("Berlaku untuk Tipe Aset:", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  value: selectedTipeAsetId,
                                  decoration: inputDecor,
                                  hint: const Text("Pilih Tipe"),
                                  items: tipeAsetList.map((t) => DropdownMenuItem(value: t.id, child: Text(t.namaTipeAset, overflow: TextOverflow.ellipsis))).toList(),
                                  onChanged: (val) => setStateDialog(() => selectedTipeAsetId = val),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () => _showAddTipeDialog((newTipe) {
                                  if(context.mounted) setStateDialog(() {
                                    tipeAsetList.add(newTipe);
                                    selectedTipeAsetId = newTipe.id;
                                  });
                                }),
                                child: Container(
                                  width: 50, height: 50,
                                  decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(8)),
                                  child: const Icon(Icons.add, color: Colors.white),
                                ),
                              )
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Harga & Basis
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("Harga (Rp)", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                                    const SizedBox(height: 6),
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
                                    const SizedBox(height: 6),
                                    DropdownButtonFormField<String>(
                                      value: basis,
                                      isExpanded: true,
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
                          const SizedBox(height: 6),
                          TextField(
                            controller: durasiCtrl,
                            decoration: inputDecor.copyWith(hintText: "Contoh: 1 Jam"),
                          ),
                          const SizedBox(height: 24),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: isSubmitting ? null : () async {
                                if (nameCtrl.text.isEmpty) return;

                                setStateDialog(() => isSubmitting = true);

                                try {
                                  if (kDebugMode) print("📡 [Dialog] Mengirim Tarif...");
                                  final newTarif = Tarif(
                                      id: tarif?.id,
                                      namaTarif: nameCtrl.text,
                                      basisPerhitungan: basis,
                                      harga: double.tryParse(hargaCtrl.text) ?? 0,
                                      durasiMinimum: durasiCtrl.text,
                                      tenantID: widget.tenantID,
                                      tipeAsetID: selectedTipeAsetId != null ? [selectedTipeAsetId!] : []
                                  );

                                  if (isEdit) {
                                    await _service.updateTarif(newTarif);
                                  } else {
                                    await _service.createTarif(newTarif);
                                  }

                                  if (kDebugMode) print("✅ [Dialog] Sukses.");

                                  if (context.mounted) Navigator.pop(context); // Tutup dialog
                                  if (mounted) _loadData(); // Refresh list

                                } catch (e) {
                                  setStateDialog(() => isSubmitting = false);

                                  String errorMessage = "Gagal menyimpan: $e";
                                  if (e.toString().contains("duplicate key")) {
                                    errorMessage = "Nama tarif sudah digunakan!";
                                  }

                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(errorMessage), backgroundColor: Colors.red)
                                    );
                                  }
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
                                  : Text(isEdit ? "Simpan" : "Buat Tarif"),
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

  void _confirmDelete(Tarif tarif) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Tarif?"),
        content: Text("Yakin hapus ${tarif.namaTarif}?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
          TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  if (kDebugMode) print("📡 [TarifTab] Menghapus ID: ${tarif.id}");
                  // [PERBAIKAN] Mengirim 2 argumen: ID Tarif dan ID Tenant
                  await _service.deleteTarif(tarif.id!, widget.tenantID);
                  if (mounted) _loadData();
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal hapus: $e")));
                }
              },
              child: const Text("Hapus", style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showTarifDialog(),
        backgroundColor: Colors.white,
        child: const Icon(Icons.add, color: Colors.black),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _tarifs.isEmpty
          ? const Center(child: Text("Belum ada tarif.", style: TextStyle(color: Colors.white)))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _tarifs.length,
        itemBuilder: (context, index) {
          final tarif = _tarifs[index];
          return Card(
            color: const Color(0xFF2C2C2C),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              title: Text(tarif.namaTarif, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
              subtitle: Text("${tarif.basisPerhitungan} • Min: ${tarif.durasiMinimum}", style: TextStyle(color: Colors.grey[400])),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(currency.format(tarif.harga), style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(width: 8),
                  PopupMenuButton(
                    icon: const Icon(Icons.more_vert, color: Colors.grey),
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'edit', child: Text("Edit")),
                      const PopupMenuItem(value: 'delete', child: Text("Hapus", style: TextStyle(color: Colors.red))),
                    ],
                    onSelected: (val) {
                      if (val == 'edit') _showTarifDialog(tarif: tarif);
                      if (val == 'delete') _confirmDelete(tarif);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}