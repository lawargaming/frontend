import 'package:flutter/material.dart';
import 'package:produk_coba_coba/models/penjualan.dart';

class PenjualanFormScreen extends StatefulWidget {
  final Penjualan? penjualan;
  const PenjualanFormScreen({super.key, this.penjualan});

  @override
  State<PenjualanFormScreen> createState() => _PenjualanFormScreenState();
}

class _PenjualanFormScreenState extends State<PenjualanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _tanggalController;
  late TextEditingController _nomorFakturController;
  late TextEditingController _namaPelangganController;

  String _selectedStatus = 'PAID'; // Default
  List<ItemPenjualan> _items = []; // Disederhanakan

  @override
  void initState() {
    super.initState();
    _tanggalController = TextEditingController(text: widget.penjualan?.tanggalPenjualan ?? DateTime.now().toIso8601String());
    _nomorFakturController = TextEditingController(text: widget.penjualan?.nomorFaktur ?? '');
    _namaPelangganController = TextEditingController(text: widget.penjualan?.namaPelanggan ?? '');

    if (widget.penjualan != null) {
      _selectedStatus = widget.penjualan!.statusPembayaran;
      _items = widget.penjualan!.itemPenjualan; // Ambil item yang ada
    }
  }

  @override
  void dispose() {
    _tanggalController.dispose();
    _nomorFakturController.dispose();
    _namaPelangganController.dispose();
    super.dispose();
  }

  void _saveForm() {
    if (_formKey.currentState!.validate()) {
      // Dalam aplikasi nyata, totalBiaya dan sisaTagihan dihitung dari _items
      final double totalBiaya = widget.penjualan?.totalBiaya ?? 0.0;
      final double sisaTagihan = widget.penjualan?.sisaTagihan ?? 0.0;

      final newPenjualan = Penjualan(
        id: widget.penjualan?.id,
        tanggalPenjualan: _tanggalController.text,
        nomorFaktur: _nomorFakturController.text,
        namaPelanggan: _namaPelangganController.text,
        statusPembayaran: _selectedStatus,
        itemPenjualan: _items, // Kirim item yang ada (atau kosong)
        totalBiaya: totalBiaya, // TODO: Hitung dari items
        sisaTagihan: sisaTagihan, // TODO: Hitung dari status
      );
      Navigator.of(context).pop(newPenjualan);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.penjualan == null ? 'Tambah Penjualan' : 'Edit Penjualan'),
      ),
      body: SingleChildScrollView(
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
                    'PERHATIAN: Form ini disederhanakan. Manajemen item penjualan (POS) harus dibuat di UI terpisah.',
                    style: TextStyle(color: Colors.red[700], fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _nomorFakturController,
                    decoration: InputDecoration(
                      labelText: 'Nomor Faktur',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.receipt_long),
                    ),
                    validator: (v) => v!.isEmpty ? 'Nomor Faktur tidak boleh kosong' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _namaPelangganController,
                    decoration: InputDecoration(
                      labelText: 'Nama Pelanggan',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.person_search),
                    ),
                    validator: (v) => v!.isEmpty ? 'Nama Pelanggan tidak boleh kosong' : null,
                  ),
                  const SizedBox(height: 16),
                  // TODO: Ganti ini dengan DateTimePicker
                  TextFormField(
                    controller: _tanggalController,
                    decoration: InputDecoration(
                      labelText: 'Tanggal Penjualan (ISO Format)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.calendar_today),
                    ),
                    enabled: false,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedStatus,
                    decoration: InputDecoration(
                      labelText: 'Status Pembayaran',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.payment),
                    ),
                    items: ['PAID', 'UNPAID', 'CANCELLED']
                        .map((status) => DropdownMenuItem(
                              value: status,
                              child: Text(status),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _selectedStatus = value);
                    },
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: ElevatedButton(
                      onPressed: _saveForm,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Simpan Penjualan', style: TextStyle(fontSize: 16)),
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