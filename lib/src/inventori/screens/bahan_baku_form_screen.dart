import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:produk_coba_coba/src/inventori/models/bahan_baku.dart';

class BahanBakuFormScreen extends StatefulWidget {
  final BahanBaku? bahanBaku;
  final String tenantID;

  const BahanBakuFormScreen({super.key, this.bahanBaku, required this.tenantID});

  @override
  State<BahanBakuFormScreen> createState() => _BahanBakuFormScreenState();
}

class _BahanBakuFormScreenState extends State<BahanBakuFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controller
  late TextEditingController _namaBahanController;
  late TextEditingController _stokController;

  // State untuk Dropdown Satuan
  String? _selectedSatuan;

  // Opsi Satuan (Sesuai Backend Anda)
  final List<String> _satuanOptions = ["kg", "gram", "liter", "ml", "pcs", "pak", "unit"];

  @override
  void initState() {
    super.initState();
    _namaBahanController = TextEditingController(text: widget.bahanBaku?.namaBahan ?? '');
    _stokController = TextEditingController(text: widget.bahanBaku?.stok.toString() ?? '');

    // Set nilai awal dropdown jika mode edit
    if (widget.bahanBaku != null) {
      // Pastikan nilai dari backend ada di dalam list opsi, jika tidak, null atau default
      if (_satuanOptions.contains(widget.bahanBaku!.satuan)) {
        _selectedSatuan = widget.bahanBaku!.satuan;
      } else {
        _selectedSatuan = null; // Atau default value lainnya
      }
    }

    if (kDebugMode) {
      print('[Debug] FormBahan Init. Mode: ${widget.bahanBaku == null ? "Create" : "Edit"}');
    }
  }

  @override
  void dispose() {
    _namaBahanController.dispose();
    _stokController.dispose();
    super.dispose();
  }

  void _saveBahanBaku() {
    if (_formKey.currentState!.validate()) {
      final newBahanBaku = BahanBaku(
        id: widget.bahanBaku?.id,
        namaBahan: _namaBahanController.text,
        stok: int.tryParse(_stokController.text) ?? 0,
        satuan: _selectedSatuan!, // Pasti ada karena validator
        tenantID: widget.tenantID,
      );

      if (kDebugMode) {
        print('[Debug] FormBahan: Data valid. Mengirim: ${newBahanBaku.toJson()}');
      }
      Navigator.of(context).pop(newBahanBaku);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.bahanBaku != null;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
            isEdit ? 'Edit Bahan Baku' : 'Tambah Bahan Baku',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.black87)
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER VISUAL (Ikon Hijau Besar)
              Center(
                child: Container(
                  width: 80, height: 80,
                  margin: const EdgeInsets.only(bottom: 32, top: 10),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.grass_rounded, size: 40, color: Colors.green),
                ),
              ),

              _buildLabel("Informasi Bahan"),
              const SizedBox(height: 16),

              // Input Nama
              _buildTextField(
                controller: _namaBahanController,
                label: "Nama Bahan",
                hint: "Contoh: Tepung Terigu, Gula Pasir",
                icon: Icons.eco_outlined,
                validator: (v) => (v == null || v.isEmpty) ? "Nama bahan wajib diisi" : null,
              ),

              const SizedBox(height: 20),

              // Row untuk Stok dan Satuan
              Row(
                crossAxisAlignment: CrossAxisAlignment.start, // Align top agar error msg sejajar
                children: [
                  // Input Stok
                  Expanded(
                    flex: 3,
                    child: _buildTextField(
                      controller: _stokController,
                      label: "Stok Awal",
                      hint: "0",
                      icon: Icons.layers_outlined,
                      isNumber: true,
                      validator: (v) => (v == null || v.isEmpty) ? "Wajib" : null,
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Dropdown Satuan (REVISI)
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      value: _selectedSatuan,
                      icon: const Icon(Icons.arrow_drop_down_circle, color: Colors.green),
                      decoration: InputDecoration(
                        labelText: "Satuan",
                        labelStyle: AppTextStyles.poppinsGrey11.copyWith(color: Colors.grey[600]),
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.green, width: 1.5)),
                        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                      ),
                      style: AppTextStyles.bodyLarge.copyWith(color: Colors.black87, fontWeight: FontWeight.w500),
                      items: _satuanOptions.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          _selectedSatuan = newValue;
                        });
                      },
                      validator: (v) => v == null ? "Pilih" : null,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 40),

              // Tombol Simpan
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _saveBahanBaku,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[700], // Warna tema hijau
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                    shadowColor: Colors.green.withOpacity(0.3),
                  ),
                  child: Text(
                    'Simpan Data',
                    style: AppTextStyles.poppinsWhite16w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGET HELPER ---

  Widget _buildLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: AppTextStyles.heading1.copyWith(fontSize: 12.0, color: Colors.grey[500],
          letterSpacing: 1.2),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool isNumber = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      validator: validator,
      style: AppTextStyles.bodyLarge.copyWith(color: Colors.black87, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: AppTextStyles.bodyLarge.copyWith(color: Colors.grey[400], fontSize: 14, fontWeight: FontWeight.normal),
        labelStyle: AppTextStyles.poppinsGrey11.copyWith(color: Colors.grey[600]),
        prefixIcon: Icon(icon, color: Colors.green[300]), // Ikon hijau muda
        filled: true,
        fillColor: const Color(0xFFF9FAFB),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.green[300]!, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
      ),
    );
  }
}