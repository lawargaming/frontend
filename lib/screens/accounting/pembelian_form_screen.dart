import 'package:flutter/material.dart';
import 'package:produk_coba_coba/models/pembelian.dart';
import 'package:produk_coba_coba/models/akun_kas.dart';
import 'package:produk_coba_coba/services/api_service.dart';

class PembelianFormScreen extends StatefulWidget {
  final Pembelian? pembelian;
  const PembelianFormScreen({super.key, this.pembelian});

  @override
  State<PembelianFormScreen> createState() => _PembelianFormScreenState();
}

class _PembelianFormScreenState extends State<PembelianFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();

  late TextEditingController _tanggalController;
  late TextEditingController _supplierController;
  late TextEditingController _keteranganController;

  String? _selectedAkunKasId;
  List<AkunKas> _akunKasList = [];
  bool _isLoadingKas = true;

  List<ItemPembelian> _items = []; // Disederhanakan

  @override
  void initState() {
    super.initState();
    _tanggalController = TextEditingController(text: widget.pembelian?.tanggal ?? DateTime.now().toIso8601String());
    _supplierController = TextEditingController(text: widget.pembelian?.supplier ?? '');
    _keteranganController = TextEditingController(text: widget.pembelian?.keterangan ?? '');
    _selectedAkunKasId = widget.pembelian?.akunKasID;

    if (widget.pembelian != null) {
      _items = widget.pembelian!.items;
    }

    _loadDependencies();
  }

  Future<void> _loadDependencies() async {
    try {
      final kasList = await _apiService.getAkunKas();
      setState(() {
        _akunKasList = kasList;
        _isLoadingKas = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat Akun Kas: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _tanggalController.dispose();
    _supplierController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  void _saveForm() {
    if (_formKey.currentState!.validate()) {
      // Dalam aplikasi nyata, totalBiaya dihitung dari _items
      final double totalBiaya = widget.pembelian?.totalBiaya ?? 0.0;

      final newPembelian = Pembelian(
        id: widget.pembelian?.id,
        tanggal: _tanggalController.text,
        supplier: _supplierController.text,
        akunKasID: _selectedAkunKasId,
        keterangan: _keteranganController.text.isEmpty ? null : _keteranganController.text,
        items: _items, // Kirim item yang ada (atau kosong)
        totalBiaya: totalBiaya, // TODO: Hitung dari items
      );
      Navigator.of(context).pop(newPembelian);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.pembelian == null ? 'Tambah Pembelian' : 'Edit Pembelian'),
      ),
      body: _isLoadingKas
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PERHATIAN: Form ini disederhanakan. Manajemen item pembelian harus dibuat di UI terpisah.',
                    style: TextStyle(color: Colors.red[700], fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _supplierController,
                    decoration: InputDecoration(
                      labelText: 'Nama Supplier',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.local_shipping),
                    ),
                    validator: (v) => v!.isEmpty ? 'Supplier tidak boleh kosong' : null,
                  ),
                  const SizedBox(height: 16),
                  // TODO: Ganti ini dengan DateTimePicker
                  TextFormField(
                    controller: _tanggalController,
                    decoration: InputDecoration(
                      labelText: 'Tanggal Pembelian (ISO Format)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.calendar_today),
                    ),
                    enabled: false,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String?>(
                    value: _selectedAkunKasId,
                    decoration: InputDecoration(
                      labelText: 'Bayar dari Akun Kas',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('-- Pilih Akun --'),
                      ),
                      ..._akunKasList.map((kas) => DropdownMenuItem<String?>(
                        value: kas.akunKasID, // Kirim ID Kustom
                        child: Text(kas.namaAkun),
                      )).toList(),
                    ],
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedAkunKasId = newValue;
                      });
                    },
                    validator: (v) => v == null ? 'Pilih akun pembayaran' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _keteranganController,
                    decoration: InputDecoration(
                      labelText: 'Keterangan (Opsional)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.notes),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: ElevatedButton(
                      onPressed: _saveForm,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Simpan Pembelian', style: TextStyle(fontSize: 16)),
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