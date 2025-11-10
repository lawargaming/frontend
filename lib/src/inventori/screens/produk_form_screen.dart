import 'dart:convert'; // For Base64 encoding
import 'dart:io'; // For File object
import 'package:flutter/foundation.dart'; // Untuk kDebugMode
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:produk_coba_coba/src/inventori/models/produk.dart';
import 'package:produk_coba_coba/src/inventori/models/kategori.dart';
import 'package:produk_coba_coba/services/api_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:produk_coba_coba/src/inventori/models/bahan_baku.dart';
import 'package:produk_coba_coba/src/inventori/models/resep_item.dart';

import 'package:flutter_image_compress/flutter_image_compress.dart';

class ProdukFormScreen extends StatefulWidget {
  final Produk? produk;
  final String tenantID; // <-- WAJIB ADA
  const ProdukFormScreen({super.key, this.produk, required this.tenantID});


  @override
  State<ProdukFormScreen> createState() => _ProdukFormScreenState();
}

class _ProdukFormScreenState extends State<ProdukFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();

  // Controllers
  late TextEditingController _namaProdukController;
  late TextEditingController _stokController;
  late TextEditingController _hargaDasarController;
  late TextEditingController _hargaJualController;
  late TextEditingController _keteranganController;

  // State untuk Kategori
  List<Kategori> _kategoriList = [];
  String? _selectedKategoriId;
  bool _isLoadingKategori = true;

  // State untuk Gambar
  File? _imageFile;
  String? _imageBase64;

  // --- STATE BARU UNTUK RESEP ---
  List<BahanBaku> _bahanBakuList = []; // Daftar semua bahan baku yg ada
  List<ResepItem> _resepItems = []; // Daftar resep untuk produk ini
  bool _isLoadingBahanBaku = true;
  // --- AKHIR STATE RESEP ---
  bool _isProcessingImage = false;


  @override
  void initState() {
    super.initState();
    _loadDependencies(); // Panggil fungsi async baru

    _namaProdukController = TextEditingController(text: widget.produk?.namaProduk ?? '');
    _stokController = TextEditingController(text: widget.produk?.stok?.toString() ?? '');
    _hargaDasarController = TextEditingController(text: widget.produk?.hargaDasar?.toString() ?? '');
    _hargaJualController = TextEditingController(text: widget.produk?.hargaJual?.toString() ?? '');
    _keteranganController = TextEditingController(text: widget.produk?.keterangan ?? '');

    if (widget.produk != null) {
      _selectedKategoriId = widget.produk!.kategoriID;
      _imageBase64 = widget.produk!.gambar;
      _resepItems = List<ResepItem>.from(widget.produk!.resep); // Salin resep yg ada
    }
  }

  Future<void> _loadDependencies() async {
    try {
      final kategoriFuture = _apiService.getKategori(widget.tenantID);
      final bahanBakuFuture = _apiService.getBahanBaku(widget.tenantID);

      final results = await Future.wait([kategoriFuture, bahanBakuFuture]);

      if (mounted) {
        setState(() {
          _kategoriList = results[0] as List<Kategori>;
          _bahanBakuList = results[1] as List<BahanBaku>;
          _isLoadingKategori = false;
          _isLoadingBahanBaku = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data: $e')),
        );
        setState(() {
          _isLoadingKategori = false;
          _isLoadingBahanBaku = false;
        });
      }
    }
  }

  // --- FUNGSI _pickImage() SEKARANG MELAKUKAN KOMPRESI ---
  Future<void> _pickImage() async {
    final pickedFile =
    await ImagePicker().pickImage(source: ImageSource.gallery);

    if (pickedFile == null) return; // Batal memilih

    setState(() {
      _isProcessingImage = true; // Tampilkan loading
      _imageFile = File(pickedFile.path); // Tampilkan preview gambar asli
    });

    try {
      // Dapatkan path file
      final filePath = pickedFile.path;

      // Hitung ukuran file asli
      final fileAsli = File(filePath);
      final ukuranAsli = await fileAsli.length();
      if (kDebugMode) {
        print('[Debug] Ukuran Gambar Asli: ${(ukuranAsli / 1024 / 1024).toStringAsFixed(2)} MB');
      }

      // Kompres gambar
      // Kualitas 50% adalah kompromi yang baik antara ukuran dan kejernihan
      final Uint8List? compressedBytes = await FlutterImageCompress.compressWithFile(
        filePath,
        quality: 50, // Kompres ke 50% kualitas
        // Anda juga bisa mengatur resolusi, misal:
        // minWidth: 1024,
        // minHeight: 1024,
      );

      if (compressedBytes == null) {
        throw Exception("Kompresi gagal, mengembalikan null.");
      }

      if (kDebugMode) {
        print('[Debug] Ukuran Gambar Terkompresi: ${(compressedBytes.length / 1024).toStringAsFixed(2)} KB');
      }

      // Konversi HANYA byte yang sudah dikompresi ke Base64
      setState(() {
        _imageBase64 = base64Encode(compressedBytes);
        _isProcessingImage = false; // Sembunyikan loading
      });

    } catch (e) {
      if (kDebugMode) {
        print('[Debug] Error kompresi gambar: $e');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memproses gambar: $e'), backgroundColor: Colors.red),
        );
      }
      setState(() {
        _isProcessingImage = false;
        _imageFile = null; // Batalkan pemilihan jika gagal
      });
    }
  }
  // --- AKHIR PERUBAHAN _pickImage() ---


  @override
  void dispose() {
    _namaProdukController.dispose();
    _stokController.dispose();
    _hargaDasarController.dispose();
    _hargaJualController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  void _saveProduk() {
    if (_formKey.currentState!.validate()) {

      // --- PERBAIKAN DI SINI ---
      final newProduk = Produk(
        id: widget.produk?.id,
        // 'kodeProduk' dihapus
        namaProduk: _namaProdukController.text,
        stok: int.tryParse(_stokController.text),
        hargaDasar: double.tryParse(_hargaDasarController.text),
        hargaJual: double.tryParse(_hargaJualController.text),
        kategoriID: _selectedKategoriId,
        keterangan: _keteranganController.text.isEmpty ? null : _keteranganController.text,
        gambar: _imageBase64,
        tenantID: widget.tenantID,
        resep: _resepItems,
      );
      // --- AKHIR PERBAIKAN ---

      print('--- DEBUG [ProdukForm] Menyimpan data ---');
      print('Data: ${newProduk.toJson()}');

      Navigator.of(context).pop(newProduk);
    }
  }

  // --- FUNGSI RESEP YANG DIPERBARUI ---
  void _showResepItemDialog({ResepItem? item, int? index}) {
    // --- PERUBAHAN: ID sekarang merujuk ke 'id' (MongoDB _id) ---
    String? selectedBahanID = item?.bahanBakuID;
    final jumlahController = TextEditingController(text: item?.jumlah.toString() ?? '');
    final satuanController = TextEditingController(text: item?.satuan ?? '');

    if (item != null) {
      try {
        // --- PERUBAHAN: Cari berdasarkan 'id' ---
        final bahan = _bahanBakuList.firstWhere((b) => b.id == item.bahanBakuID);
        satuanController.text = bahan.satuan;
      } catch (e) {
        print('Error menemukan bahan baku untuk resep: $e');
      }
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(item == null ? 'Tambah Bahan Resep' : 'Edit Bahan Resep'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setDialogState) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedBahanID,
                      hint: const Text('Pilih Bahan Baku'),
                      isExpanded: true,
                      items: _bahanBakuList.map((bahan) {
                        return DropdownMenuItem(
                          value: bahan.id,
                          child: Text(bahan.namaBahan),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedBahanID = value;
                          // Otomatis isi satuan
                          final bahan = _bahanBakuList.firstWhere((b) => b.id == value);
                          satuanController.text = bahan.satuan;
                        });
                      },
                      validator: (v) => v == null ? 'Pilih bahan' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: jumlahController,
                      decoration: const InputDecoration(labelText: 'Jumlah'),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: satuanController,
                      decoration: const InputDecoration(labelText: 'Satuan'),
                      // (Bisa dibuat 'enabled: false' jika satuan harus ikut bahan baku)
                    ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (selectedBahanID != null && jumlahController.text.isNotEmpty) {
                  final newItem = ResepItem(
                    // --- PERUBAHAN: ID yang disimpan adalah 'id' (MongoDB _id) ---
                    bahanBakuID: selectedBahanID!,
                    jumlah: int.tryParse(jumlahController.text) ?? 0,
                    satuan: satuanController.text,
                  );
                  setState(() {
                    if (index == null) {
                      _resepItems.add(newItem);
                    } else {
                      _resepItems[index] = newItem;
                    }
                  });
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }
  // --- AKHIR FUNGSI RESEP ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.produk == null ? 'Tambah Produk' : 'Edit Produk'),
      ),
      body: (_isLoadingKategori || _isLoadingBahanBaku)
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Column(
                      children: [
                        // --- TAMPILAN GAMBAR DIPERBARUI ---
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: _imageFile != null
                                  ? ClipRRect(
                                borderRadius:
                                BorderRadius.circular(8),
                                child: Image.file(_imageFile!,
                                    fit: BoxFit.cover),
                              )
                                  : (widget.produk?.gambar != null &&
                                  widget.produk!.gambar!.isNotEmpty
                                  ? ClipRRect(
                                borderRadius:
                                BorderRadius.circular(8),
                                child: Image.network(
                                    widget.produk!.gambar!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error,
                                        stackTrace) =>
                                    const Icon(Icons.image,
                                        size: 50,
                                        color: Colors.grey)),
                              )
                                  : const Icon(Icons.image,
                                  size: 50, color: Colors.grey)),
                            ),
                            // Tampilkan indikator loading saat kompresi
                            if (_isProcessingImage)
                              const CircularProgressIndicator(),
                          ],
                        ),
                        // --- AKHIR TAMPILAN GAMBAR ---
                        const SizedBox(height: 8),
                        TextButton.icon(
                          icon: const Icon(Icons.image_search),
                          label: const Text('Pilih Gambar'),
                          // Nonaktifkan tombol saat sedang memproses
                          onPressed: _isProcessingImage ? null : _pickImage,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _namaProdukController,
                    decoration: InputDecoration(
                      labelText: 'Nama Produk',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon:
                      const Icon(Icons.shopping_bag_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Nama Produk tidak boleh kosong';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _stokController,
                    decoration: InputDecoration(
                      labelText: 'Stok',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.layers_outlined),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _hargaDasarController,
                    decoration: InputDecoration(
                      labelText: 'Harga Dasar',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.attach_money),
                    ),
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _hargaJualController,
                    decoration: InputDecoration(
                      labelText: 'Harga Jual',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.money),
                    ),
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 16),
                  // --- PERBAIKAN DI DROPDOWN KATEGORI ---
                  DropdownButtonFormField<String?>(
                    value: _selectedKategoriId,
                    decoration: InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon:
                      const Icon(Icons.category_outlined),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('-- Tidak ada Kategori --'),
                      ),
                      ..._kategoriList
                          .map((kategori) => DropdownMenuItem<String?>(
                        // Value-nya sekarang adalah _id (MongoDB)
                        value: kategori.id,
                        child: Text(kategori.namaKategori),
                      ))
                          .toList(),
                    ],
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedKategoriId = newValue;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _keteranganController,
                    decoration: InputDecoration(
                      labelText: 'Keterangan',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.notes),
                    ),
                    maxLines: 3,
                  ),
                  // --- BAGIAN RESEP BARU (DIPERBARUI) ---
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Resep / Komposisi', style: Theme.of(context).textTheme.titleLarge),
                      IconButton(
                        icon: Icon(Icons.add_circle, color: Theme.of(context).colorScheme.primary),
                        onPressed: () {
                          if(_bahanBakuList.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Tidak ada Bahan Baku untuk ditambahkan. Buat Bahan Baku terlebih dahulu.'), backgroundColor: Colors.red,)
                            );
                            return;
                          }
                          _showResepItemDialog();
                        },
                      ),
                    ],
                  ),
                  const Divider(),
                  _resepItems.isEmpty
                      ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text('Belum ada resep ditambahkan.'),
                    ),
                  )
                      : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _resepItems.length,
                    itemBuilder: (context, index) {
                      final item = _resepItems[index];
                      // Cari nama bahan baku
                      // --- PERBAIKAN DI SINI ---
                      final bahan = _bahanBakuList.firstWhere(
                              (b) => b.id == item.bahanBakuID,
                          // Ganti 'bahanBakuID: '' dengan 'namaBahan: ...'
                          orElse: () => BahanBaku(
                              id: 'error',
                              namaBahan: 'Bahan Dihapus/Error',
                              stok: 0,
                              satuan: ''
                          )
                      );
                      // --- AKHIR PERBAIKAN ---

                      return ListTile(
                        title: Text(bahan.namaBahan),
                        subtitle: Text('${item.jumlah} ${item.satuan}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, size: 20),
                              onPressed: () => _showResepItemDialog(item: item, index: index),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                              onPressed: () {
                                setState(() {
                                  _resepItems.removeAt(index);
                                });
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  // --- AKHIR BAGIAN RESEP ---
                  const SizedBox(height: 24),
                  Center(
                    child: ElevatedButton(
                      onPressed: _saveProduk,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 40, vertical: 15),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Simpan Produk',
                          style: TextStyle(fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}