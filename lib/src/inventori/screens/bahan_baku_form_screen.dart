import 'package:flutter/material.dart';
import 'package:produk_coba_coba/src/inventori/models/bahan_baku.dart';

class BahanBakuFormScreen extends StatefulWidget {
  final BahanBaku? bahanBaku;
  final String tenantID;

  const BahanBakuFormScreen({super.key, this.bahanBaku, required this.tenantID});

  @override
  State<BahanBakuFormScreen> createState() => _BahanBakuFormScreenState();
}

class _BahanBakuFormScreenState extends State<BahanBakuFormScreen> {
  // ... (initState, dispose, dan controller tetap sama) ...
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _namaBahanController;
  late TextEditingController _stokController;
  late TextEditingController _satuanController;

  @override
  void initState() {
    super.initState();
    _namaBahanController = TextEditingController(text: widget.bahanBaku?.namaBahan ?? '');
    _stokController = TextEditingController(text: widget.bahanBaku?.stok.toString() ?? '');
    _satuanController = TextEditingController(text: widget.bahanBaku?.satuan ?? '');

    if (widget.bahanBaku != null) {
      print('--- DEBUG [FormScreen] Mode: Edit ---');
    } else {
      print('--- DEBUG [FormScreen] Mode: Create ---');
    }
  }

  @override
  void dispose() {
    _namaBahanController.dispose();
    _stokController.dispose();
    _satuanController.dispose();
    super.dispose();
  }


  void _saveBahanBaku() {
    if (_formKey.currentState!.validate()) {

      // --- PERUBAHAN DI SINI ---
      final newBahanBaku = BahanBaku(
        id: widget.bahanBaku?.id,
        // 'bahanBakuID' dihapus
        namaBahan: _namaBahanController.text,
        stok: int.tryParse(_stokController.text) ?? 0,
        satuan: _satuanController.text,
        tenantID: widget.tenantID,
      );
      // --- AKHIR PERUBAHAN ---

      print('--- DEBUG [FormScreen] Menyimpan data ---');
      print('Data: ${newBahanBaku.toJson()}');

      Navigator.of(context).pop(newBahanBaku);
    }
  }

  @override
  Widget build(BuildContext context) {
    // ... (Build method Anda tetap sama, tidak perlu diubah) ...
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.bahanBaku == null
            ? 'Tambah Bahan Baku'
            : 'Edit Bahan Baku'),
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
                    controller: _namaBahanController,
                    decoration: InputDecoration(
                      labelText: 'Nama Bahan',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.grass_outlined),
                    ),
                    validator: (value) { /* ... */ },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _stokController,
                    decoration: InputDecoration(
                      labelText: 'Stok',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.numbers),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) { /* ... */ },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _satuanController,
                    decoration: InputDecoration(
                      labelText: 'Satuan',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.straighten),
                    ),
                    validator: (value) { /* ... */ },
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: ElevatedButton(
                      onPressed: _saveBahanBaku,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 40, vertical: 15),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Simpan Bahan Baku',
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