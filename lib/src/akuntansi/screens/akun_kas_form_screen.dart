import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:produk_coba_coba/src/akuntansi/models/akun_kas.dart';

class AkunKasFormScreen extends StatefulWidget {
  final AkunKas? kas;
  // --- PERBAIKAN: Tambahkan ini ---
  final String tenantID;
  final String penggunaID;
  const AkunKasFormScreen({
    super.key,
    this.kas,
    required this.tenantID,
    required this.penggunaID,
  });
  // --- AKHIR PERBAIKAN ---

  @override
  State<AkunKasFormScreen> createState() => _AkunKasFormScreenState();
}

class _AkunKasFormScreenState extends State<AkunKasFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _namaAkunController;
  late TextEditingController _saldoController;
  late TextEditingController _nomorAkunController;
  late TextEditingController _keteranganController;

  // --- PERBAIKAN: Sesuaikan dengan validasi backend ---
  String _selectedTipeAkun = 'Kas Fisik'; // Default
  // --- AKHIR PERBAIKAN ---
  String _selectedStatus = 'aktif'; // Default

  @override
  void initState() {
    super.initState();
    _namaAkunController = TextEditingController(text: widget.kas?.namaAkun ?? '');
    _saldoController = TextEditingController(text: widget.kas?.saldo.toString() ?? '0');
    _nomorAkunController = TextEditingController(text: widget.kas?.nomorAkun ?? '');
    _keteranganController = TextEditingController(text: widget.kas?.keterangan ?? '');

    if (widget.kas != null) {
      _selectedTipeAkun = widget.kas!.tipeAkun;
      _selectedStatus = widget.kas!.status;
    }
    if (kDebugMode) {
      print('[Debug] AkunKasForm: tenantID=${widget.tenantID}, penggunaID=${widget.penggunaID}');
    }
  }

  @override
  void dispose() {
    _namaAkunController.dispose();
    _saldoController.dispose();
    _nomorAkunController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  void _saveForm() {
    if (_formKey.currentState!.validate()) {
      final newAkunKas = AkunKas(
        id: widget.kas?.id,
        akunKasID: widget.kas?.akunKasID ?? generateAkunKasID(),
        namaAkun: _namaAkunController.text,
        saldo: double.tryParse(_saldoController.text) ?? 0.0,
        tipeAkun: _selectedTipeAkun,
        status: _selectedStatus,
        // --- PERBAIKAN: Kirim nomorAkun (bukan null) ---
        nomorAkun: _nomorAkunController.text,
        // --- AKHIR PERBAIKAN ---
        keterangan: _keteranganController.text.isEmpty ? null : _keteranganController.text,
        // --- PERBAIKAN: Tambahkan tenantID ---
        tenantID: widget.tenantID,
        // --- AKHIR PERBAIKAN ---
      );
      Navigator.of(context).pop(newAkunKas);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(widget.kas == null ? 'Tambah Akun Kas' : 'Edit Akun Kas'),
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
                  TextFormField(
                    controller: _namaAkunController,
                    decoration: InputDecoration(
                      labelText: 'Nama Akun',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.account_balance),
                    ),
                    validator: (v) => v!.isEmpty ? 'Nama Akun tidak boleh kosong' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _saldoController,
                    decoration: InputDecoration(
                      labelText: 'Saldo Awal',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.attach_money),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) => v!.isEmpty ? 'Saldo tidak boleh kosong' : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedTipeAkun,
                    decoration: InputDecoration(
                      labelText: 'Tipe Akun',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.credit_card),
                    ),
                    items: ['Kas Fisik', 'Rekening Bank'] // Sesuai backend validator
                        .map((tipe) => DropdownMenuItem(
                      value: tipe,
                      child: Text(tipe),
                    ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _selectedTipeAkun = value);
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedStatus,
                    decoration: InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.power_settings_new),
                    ),
                    items: ['aktif', 'non-aktif']
                        .map((status) => DropdownMenuItem(
                      value: status,
                      child: Text(status.toUpperCase()),
                    ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _selectedStatus = value);
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nomorAkunController,
                    decoration: InputDecoration(
                      labelText: 'Nomor Akun',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.confirmation_number_outlined),
                    ),
                    keyboardType: TextInputType.number,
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
                      child: const Text('Simpan Akun Kas', style: TextStyle(fontSize: 16)),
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