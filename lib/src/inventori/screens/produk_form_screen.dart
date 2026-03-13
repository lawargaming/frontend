import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http/http.dart' as http; // Wajib untuk upload
import 'package:http_parser/http_parser.dart'; // Untuk contentType image
import 'package:produk_coba_coba/src/core/utils/currency_input_formatter.dart';
import 'package:intl/intl.dart';
// Models & Services
import 'package:produk_coba_coba/src/inventori/models/produk.dart';
import 'package:produk_coba_coba/src/inventori/models/kategori.dart';
import 'package:produk_coba_coba/src/inventori/models/bahan_baku.dart';
import 'package:produk_coba_coba/src/inventori/models/resep_item.dart';
import 'package:produk_coba_coba/services/inventory_service.dart';
import '../../shared/widgets/app_overlay_dialog.dart';

class ProdukFormScreen extends StatefulWidget {
  final Produk? produk;
  final String tenantID;
  const ProdukFormScreen({super.key, this.produk, required this.tenantID});

  @override
  State<ProdukFormScreen> createState() => _ProdukFormScreenState();
}

class _ProdukFormScreenState extends State<ProdukFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final InventoryService _apiService = InventoryService();

  // Controllers
  late TextEditingController _namaProdukController;
  late TextEditingController _stokController;
  late TextEditingController _hargaDasarController;
  late TextEditingController _hargaJualController;
  late TextEditingController _keteranganController;

  // Data Dependencies
  List<Kategori> _kategoriList = [];
  List<BahanBaku> _bahanBakuList = [];

  // Form State
  String? _selectedKategoriId;
  File? _imageFile;
  String? _uploadedImageUrl; // URL Gambar dari Server UploadThing
  bool _isUploadingImage = false;
  bool _isLoadingDependencies = true;

  // State Resep
  List<ResepItem> _resepItems = [];

  @override
  void initState() {
    super.initState();

    final formatter = NumberFormat('#,###', 'id_ID');

    _namaProdukController = TextEditingController(text: widget.produk?.namaProduk ?? '');
    _stokController = TextEditingController(text: widget.produk?.stok?.toString() ?? '');

    // Format harga awal jika edit
    String hargaDasarAwal = widget.produk?.hargaDasar != null ? formatter.format(widget.produk!.hargaDasar) : '';
    String hargaJualAwal = widget.produk?.hargaJual != null ? formatter.format(widget.produk!.hargaJual) : '';

    _hargaDasarController = TextEditingController(text: hargaDasarAwal);
    _hargaJualController = TextEditingController(text: hargaJualAwal);
    _keteranganController = TextEditingController(text: widget.produk?.keterangan ?? '');

    if (widget.produk != null) {
      _selectedKategoriId = widget.produk!.kategoriID;
      _uploadedImageUrl = widget.produk!.gambar;
      _resepItems = List<ResepItem>.from(widget.produk!.resep);
    }

    _loadDependencies();
  }

  Future<void> _loadDependencies() async {
    try {
      final results = await Future.wait([
        _apiService.getKategori(widget.tenantID),
        _apiService.getBahanBaku(widget.tenantID),
      ]);

      if (mounted) {
        setState(() {
          _kategoriList = results[0] as List<Kategori>;
          _bahanBakuList = results[1] as List<BahanBaku>;
          _isLoadingDependencies = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingDependencies = false);
    }
  }

  // --- LOGIKA UPLOAD DENGAN SUPER DEBUG ---
  Future<void> _pickAndUploadImage() async {
    print('\n========== MULAI PROSES PILIH GAMBAR ==========');
    final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);

    if (pickedFile == null) {
      print('⚠️ User membatalkan pemilihan gambar.');
      return;
    }

    print('📁 Gambar dipilih: ${pickedFile.path}');

    setState(() {
      _imageFile = File(pickedFile.path);
      _isUploadingImage = true;
    });

    try {
      print('compressing... Memulai kompresi gambar...');
      final Uint8List? compressedBytes = await FlutterImageCompress.compressWithFile(
        pickedFile.path,
        minWidth: 800, minHeight: 800, quality: 70,
      );

      if (compressedBytes == null) {
        throw Exception("Gagal kompresi gambar (hasil null).");
      }
      print('✅ Kompresi berhasil. Ukuran: ${compressedBytes.lengthInBytes} bytes');

      // Simpan sementara
      final tempDir = Directory.systemTemp;
      final tempFile = File('${tempDir.path}/temp_upload.jpg');
      await tempFile.writeAsBytes(compressedBytes);
      print('💾 File sementara dibuat di: ${tempFile.path}');

      // --- KONFIGURASI URL SERVER ---
      // Pastikan URL ini sesuai dengan Tunnel atau IP Lokal Anda
      // JANGAN localhost jika di Emulator. Gunakan 10.0.2.2 atau IP Laptop (192.168.x.x)
      // Atau gunakan DevTunnel URL Anda.
      const String serverUrl = 'https://p47hgtz9-3000.asse.devtunnels.ms/upload';

      print('🚀 MENGHUBUNGKAN KE SERVER: $serverUrl');

      var request = http.MultipartRequest('POST', Uri.parse(serverUrl));

      // Attach file
      print('📎 Melampirkan file dengan key "file"...');
      request.files.add(await http.MultipartFile.fromPath(
          'file',
          tempFile.path,
          contentType: MediaType('image', 'jpeg')
      ));

      print('⏳ Mengirim request...');
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      print('📥 RESPON DITERIMA DARI SERVER');
      print('👉 Status Code: ${response.statusCode}');
      print('👉 Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == true) {
          final url = responseData['url'];
          print('✅ UPLOAD SUKSES! URL Gambar: $url');

          setState(() {
            _uploadedImageUrl = url;
            _isUploadingImage = false;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Gambar berhasil diupload!"), backgroundColor: Colors.green)
            );
          }
        } else {
          throw Exception("Server merespon sukses=false. Error: ${responseData['error']}");
        }
      } else if (response.statusCode == 404) {
        throw Exception("404 NOT FOUND. Pastikan Anda menjalankan 'node index.js' bukan file lain, dan URL endpoint benar '/upload'.");
      } else {
        throw Exception("Gagal Upload. Status: ${response.statusCode}. Cek log server.");
      }

    } catch (e) {
      print('❌ ERROR FATAL SAAT UPLOAD: $e');
      setState(() => _isUploadingImage = false);
      if (mounted) {
        AppOverlayDialog.showError(
          context,
          title: 'Gagal Upload Gambar',
          message: e.toString().replaceAll('Exception: ', ''),
        );
      }
    }
    print('========== SELESAI PROSES GAMBAR ==========\n');
  }


  void _saveProduk() {
    if (_formKey.currentState!.validate()) {

      final newProduk = Produk(
        id: widget.produk?.id,
        namaProduk: _namaProdukController.text,
        stok: int.tryParse(_stokController.text),

        // Gunakan parser helper untuk membersihkan titik
        hargaDasar: CurrencyInputFormatter.parse(_hargaDasarController.text),
        hargaJual: CurrencyInputFormatter.parse(_hargaJualController.text),

        kategoriID: _selectedKategoriId,
        keterangan: _keteranganController.text.isEmpty ? null : _keteranganController.text,
        gambar: _uploadedImageUrl, // Kirim URL Cloud
        tenantID: widget.tenantID,
        resep: _resepItems,
      );

      Navigator.of(context).pop(newProduk);
    }
  }

  // --- DIALOG RESEP ---
  void _showResepDialog({ResepItem? item, int? index}) {
    String? selectedBahanID = item?.bahanBakuID;
    final qtyCtrl = TextEditingController(text: item?.jumlah.toString() ?? '');
    String satuanDisplay = item?.satuan ?? '';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(item == null ? "Tambah Bahan" : "Edit Bahan", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: StatefulBuilder(
          builder: (context, setStateDialog) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedBahanID,
                  isExpanded: true,
                  hint: const Text("Pilih Bahan Baku"),
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  items: _bahanBakuList.map((b) => DropdownMenuItem(
                    value: b.id,
                    child: Text("${b.namaBahan} (Stok: ${b.stok} ${b.satuan})", overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (val) {
                    setStateDialog(() {
                      selectedBahanID = val;
                      final bahan = _bahanBakuList.firstWhere((b) => b.id == val);
                      satuanDisplay = bahan.satuan;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: "Jumlah Pemakaian",
                    suffixText: satuanDisplay,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () {
              if (selectedBahanID != null && qtyCtrl.text.isNotEmpty) {
                final bahan = _bahanBakuList.firstWhere((b) => b.id == selectedBahanID);
                final newItem = ResepItem(
                  bahanBakuID: selectedBahanID!,
                  jumlah: int.tryParse(qtyCtrl.text) ?? 0,
                  satuan: bahan.satuan,
                );

                setState(() {
                  if (index != null) {
                    _resepItems[index] = newItem;
                  } else {
                    _resepItems.add(newItem);
                  }
                });
                Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800]),
            child: const Text("Simpan", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingDependencies) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.produk == null ? 'Tambah Produk' : 'Edit Produk', style: AppTextStyles.w600_13.copyWith(color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. GAMBAR PRODUK (Visual Focal Point)
              Center(
                child: GestureDetector(
                  onTap: _isUploadingImage ? null : _pickAndUploadImage,
                  child: Stack(
                    children: [
                      Container(
                        width: 140, height: 140,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.shade300),
                          image: _imageFile != null
                              ? DecorationImage(image: FileImage(_imageFile!), fit: BoxFit.cover)
                              : (_uploadedImageUrl != null
                              ? DecorationImage(image: NetworkImage(_uploadedImageUrl!), fit: BoxFit.cover)
                              : null),
                        ),
                        child: _isUploadingImage
                            ? const Center(child: CircularProgressIndicator())
                            : (_imageFile == null && _uploadedImageUrl == null)
                            ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo_outlined, color: Colors.grey[400], size: 32),
                            const SizedBox(height: 8),
                            Text("Upload Foto", style: AppTextStyles.bodyLarge.copyWith(fontSize: 12.0, color: Colors.grey[500]))
                          ],
                        )
                            : null,
                      ),
                      if (!_isUploadingImage && (_imageFile != null || _uploadedImageUrl != null))
                        Positioned(
                          bottom: 0, right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                            child: const Icon(Icons.edit, color: Colors.white, size: 16),
                          ),
                        )
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // 2. INPUT FIELD (VERTIKAL - LEBIH JELAS)
              _buildSectionTitle("Informasi Utama"),

              _buildTextField(
                  controller: _namaProdukController,
                  label: "Nama Produk",
                  hint: "Contoh: Kopi Susu Aren",
                  icon: Icons.shopping_bag_outlined,
                  validator: (v) => v!.isEmpty ? "Wajib diisi" : null
              ),

              const SizedBox(height: 20),

              DropdownButtonFormField<String>(
                value: _selectedKategoriId,
                decoration: _inputDecoration("Kategori", Icons.category_outlined),
                hint: const Text("Pilih Kategori"),
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                items: _kategoriList.map((k) => DropdownMenuItem(value: k.id, child: Text(k.namaKategori))).toList(),
                onChanged: (val) => setState(() => _selectedKategoriId = val),
                validator: (v) => v == null ? "Kategori wajib dipilih" : null,
              ),

              const SizedBox(height: 20),

              _buildTextField(
                  controller: _stokController,
                  label: "Stok Awal",
                  hint: "0",
                  icon: Icons.inventory_2_outlined,
                  isNumber: true
              ),

              const SizedBox(height: 32),
              _buildSectionTitle("Harga"),

              // Harga Dasar (Full Width)
              _buildTextField(
                  controller: _hargaDasarController,
                  label: "Harga Modal (HPP)",
                  hint: "0",
                  icon: Icons.monetization_on_outlined,
                  isNumber: true,
                  isCurrency: true, // Aktifkan Formatter
                  prefixText: "Rp "
              ),

              const SizedBox(height: 20),

              // Harga Jual (Full Width)
              _buildTextField(
                  controller: _hargaJualController,
                  label: "Harga Jual",
                  hint: "0",
                  icon: Icons.sell_outlined,
                  isNumber: true,
                  isCurrency: true, // Aktifkan Formatter
                  prefixText: "Rp "
              ),

              const SizedBox(height: 32),

              // 3. RESEP / KOMPOSISI
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSectionTitle("Resep / Komposisi"),
                  TextButton.icon(
                    onPressed: () => _bahanBakuList.isEmpty
                        ? AppOverlayDialog.showWarning(context, title: 'Tidak Ada Bahan Baku', message: 'Tambahkan bahan baku terlebih dahulu sebelum membuat resep.')
                        : _showResepDialog(),
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text("Tambah Bahan"),
                  )
                ],
              ),

              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  border: Border.all(color: Colors.grey.shade200),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: _resepItems.isEmpty
                    ? const Padding(padding: EdgeInsets.all(20), child: Center(child: Text("Produk ini belum memiliki resep.", style: TextStyle(color: Colors.grey))))
                    : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _resepItems.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = _resepItems[index];
                    final bahan = _bahanBakuList.firstWhere(
                            (b) => b.id == item.bahanBakuID,
                        orElse: () => BahanBaku(id: '', namaBahan: 'Unknown', stok: 0, satuan: '', tenantID: '')
                    );

                    return ListTile(
                      leading: const Icon(Icons.grass, size: 20, color: Colors.green),
                      title: Text(bahan.namaBahan, style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
                      subtitle: Text("${item.jumlah} ${item.satuan}"),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                        onPressed: () => setState(() => _resepItems.removeAt(index)),
                      ),
                      onTap: () => _showResepDialog(item: item, index: index),
                    );
                  },
                ),
              ),

              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _saveProduk,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[800],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                    shadowColor: Colors.blue.withOpacity(0.3),
                  ),
                  child: Text(
                      "Simpan Produk",
                      style: AppTextStyles.poppinsWhite16w600
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGET HELPERS ---

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title.toUpperCase(),
        style: AppTextStyles.heading1.copyWith(fontSize: 12.0, color: Colors.grey[500],
            letterSpacing: 1.2),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    required IconData icon,
    bool isNumber = false,
    bool isCurrency = false,
    String? prefixText,
    String? Function(String?)? validator
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      inputFormatters: isCurrency
          ? [FilteringTextInputFormatter.digitsOnly, CurrencyInputFormatter()]
          : (isNumber ? [FilteringTextInputFormatter.digitsOnly] : []),
      validator: validator,
      style: GoogleFonts.poppins(fontWeight: FontWeight.w500, color: Colors.black87),
      decoration: _inputDecoration(label, icon).copyWith(
        hintText: hint,
        prefixText: prefixText,
        prefixStyle: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.black87),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: AppTextStyles.bodyLarge.copyWith(fontSize: 14.0, color: Colors.grey[600]),
      prefixIcon: Icon(icon, color: Colors.blue[300], size: 22),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
    );
  }
}