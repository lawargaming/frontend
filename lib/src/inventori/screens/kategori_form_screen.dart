import 'package:flutter/material.dart';
import 'package:produk_coba_coba/src/inventori/models/kategori.dart';

class KategoriFormScreen extends StatefulWidget {
  final Kategori? kategori;
  final String tenantID; // <-- TAMBAHKAN INI

  const KategoriFormScreen({super.key, this.kategori, required this.tenantID}); // <-- TAMBAHKAN INI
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
    _namaKategoriController =
        TextEditingController(text: widget.kategori?.namaKategori ?? '');
    _kodeKategoriController =
        TextEditingController(text: widget.kategori?.kodeKategori ?? '');
    _keteranganController =
        TextEditingController(text: widget.kategori?.keterangan ?? '');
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
        tenantID: widget.tenantID, // <-- TAMBAHKAN tenantID SAAT MENYIMPAN
      );
      Navigator.of(context).pop(newKategori);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
        Text(widget.kategori == null ? 'Tambah Kategori' : 'Edit Kategori'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          elevation: 4,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _namaKategoriController,
                    decoration: InputDecoration(
                      labelText: 'Nama Kategori',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.label_outline),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Nama Kategori tidak boleh kosong';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _kodeKategoriController,
                    decoration: InputDecoration(
                      labelText: 'Kode Kategori',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.qr_code),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Kode Kategori tidak boleh kosong';
                      }
                      return null;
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
                  const SizedBox(height: 24),
                  Center(
                    child: ElevatedButton(
                      onPressed: _saveKategori,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 40, vertical: 15),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Simpan Kategori',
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