import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:produk_coba_coba/src/inventori/models/kategori.dart';

class KategoriFormScreen extends StatefulWidget {
  final Kategori? kategori;
  final String tenantID;

  const KategoriFormScreen({super.key, this.kategori, required this.tenantID});
  @override
  State<KategoriFormScreen> createState() => _KategoriFormScreenState();
}

class _KategoriFormScreenState extends State<KategoriFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _namaKategoriController;
  late TextEditingController _kodeKategoriController;
  late TextEditingController _keteranganController;

  @override
  void initState() {
    super.initState();
    _namaKategoriController = TextEditingController(text: widget.kategori?.namaKategori ?? '');
    _kodeKategoriController = TextEditingController(text: widget.kategori?.kodeKategori ?? '');
    _keteranganController = TextEditingController(text: widget.kategori?.keterangan ?? '');

    if (kDebugMode) {
      print('[Debug] KategoriForm Init. Mode: ${widget.kategori == null ? "Create" : "Edit"}');
    }
  }

  @override
  void dispose() {
    _namaKategoriController.dispose();
    _kodeKategoriController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  void _saveKategori() {
    if (_formKey.currentState!.validate()) {
      final newKategori = Kategori(
        id: widget.kategori?.id,
        namaKategori: _namaKategoriController.text,
        kodeKategori: _kodeKategoriController.text,
        keterangan: _keteranganController.text.isEmpty ? null : _keteranganController.text,
        tenantID: widget.tenantID,
      );

      if (kDebugMode) {
        print('[Debug] KategoriForm: Validasi OK. Mengirim data kembali: ${newKategori.toJson()}');
      }

      // Mengembalikan objek Kategori ke List Screen
      Navigator.of(context).pop(newKategori);
    } else {
      if (kDebugMode) print('[Debug] KategoriForm: Validasi Gagal.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.kategori != null;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
            isEdit ? 'Edit Kategori' : 'Kategori Baru',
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
              // HEADER ICON
              Center(
                child: Container(
                  width: 80, height: 80,
                  margin: const EdgeInsets.only(bottom: 32, top: 10),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.category_outlined, size: 40, color: Colors.purple),
                ),
              ),

              _buildLabel("Informasi Dasar"),
              const SizedBox(height: 16),

              // Input Nama
              _buildTextField(
                controller: _namaKategoriController,
                label: "Nama Kategori",
                hint: "Contoh: Makanan, Minuman",
                icon: Icons.label_outline,
                validator: (v) => (v == null || v.isEmpty) ? "Nama Kategori wajib diisi" : null,
              ),
              const SizedBox(height: 20),

              // Input Kode
              _buildTextField(
                controller: _kodeKategoriController,
                label: "Kode Kategori",
                hint: "Contoh: KAT-001",
                icon: Icons.qr_code,
                validator: (v) => (v == null || v.isEmpty) ? "Kode Kategori wajib diisi" : null,
              ),

              const SizedBox(height: 32),
              _buildLabel("Tambahan"),
              const SizedBox(height: 16),

              // Input Keterangan
              _buildTextField(
                controller: _keteranganController,
                label: "Keterangan (Opsional)",
                hint: "Deskripsi singkat kategori ini",
                icon: Icons.notes,
                maxLines: 3,
              ),

              const SizedBox(height: 40),

              // Tombol Simpan
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _saveKategori,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple[700], // Warna Kategori
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 2,
                    shadowColor: Colors.purple.withOpacity(0.3),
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

  // --- WIDGET HELPER UNTUK FORM YANG BERSIH ---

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
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      style: AppTextStyles.bodyLarge.copyWith(color: Colors.black87, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: AppTextStyles.bodyLarge.copyWith(color: Colors.grey[400], fontSize: 14, fontWeight: FontWeight.normal),
        labelStyle: AppTextStyles.poppinsGrey11.copyWith(color: Colors.grey[600]),
        prefixIcon: Icon(icon, color: Colors.purple[300]),
        filled: true,
        fillColor: const Color(0xFFF9FAFB), // Abu sangat muda, modern look

        // Border saat tidak aktif (polos)
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),

        // Border saat diketik (highlight warna)
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.purple[300]!, width: 1.5),
        ),

        // Border saat error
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