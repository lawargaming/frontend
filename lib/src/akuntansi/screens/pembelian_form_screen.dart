import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';

import 'package:produk_coba_coba/src/akuntansi/models/pembelian.dart';
import 'package:produk_coba_coba/src/akuntansi/models/akun_kas.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/services/inventory_service.dart';
import 'package:produk_coba_coba/src/inventori/models/bahan_baku.dart';

class PembelianFormScreen extends StatefulWidget {
  final Pembelian? pembelian;
  // --- PERBAIKAN: Tambahkan ini ---
  final String tenantID;
  final String penggunaID;
  const PembelianFormScreen({
    super.key,
    this.pembelian,
    required this.tenantID,
    required this.penggunaID,
  });

  @override
  State<PembelianFormScreen> createState() => _PembelianFormScreenState();
}

class _PembelianFormScreenState extends State<PembelianFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final AccountingService _accountingService = AccountingService();
  final InventoryService _inventoryService = InventoryService();

  late TextEditingController _tanggalController;
  late TextEditingController _supplierController;
  late TextEditingController _keteranganController;
  late TextEditingController _nomorFakturController;

  late DateTime _selectedDate;
  String? _selectedAkunKasId;

  // State untuk data & item
  List<AkunKas> _akunKasList = [];
  List<BahanBaku> _bahanBakuList = []; // <-- STATE BARU
  bool _isLoading = true; // Satu state loading untuk semua dependensi
  List<ItemPembelian> _items = [];
  double _totalBiaya = 0.0;

  @override
  void initState() {
    super.initState();

    _selectedDate = widget.pembelian != null
        ? DateTime.parse(widget.pembelian!.tanggal)
        : DateTime.now();
    _tanggalController = TextEditingController(
        text: DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate));

    _supplierController = TextEditingController(text: widget.pembelian?.supplier ?? '');
    _keteranganController = TextEditingController(text: widget.pembelian?.keterangan ?? '');
    _selectedAkunKasId = widget.pembelian?.akunKasID;
    _nomorFakturController = TextEditingController(text: widget.pembelian?.nomorFaktur ?? '');

    if (widget.pembelian != null) {
      _items = List<ItemPembelian>.from(widget.pembelian!.items); // Salin list
    }

    _loadDependencies();
    _hitungTotal(); // Hitung total awal
    if (kDebugMode) {
      print('[Debug] PembelianForm: tenantID=${widget.tenantID}, penggunaID=${widget.penggunaID}');
    }
  }

  Future<void> _loadDependencies() async {
    setState(() => _isLoading = true);
    try {
      // --- PERBAIKAN: Panggil service yang benar ---
      final kasListFuture = _accountingService.getAkunKas(widget.tenantID);
      final bahanBakuFuture = _inventoryService.getBahanBaku(widget.tenantID);
      // --- AKHIR PERBAIKAN ---
      final results = await Future.wait([kasListFuture, bahanBakuFuture]);

      if (mounted) {
        setState(() {
          _akunKasList = results[0] as List<AkunKas>;
          _bahanBakuList = results[1] as List<BahanBaku>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (kDebugMode) print('[Debug] PembelianForm: Gagal memuat dependensi: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data: $e'), backgroundColor: Colors.red),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _tanggalController.dispose();
    _supplierController.dispose();
    _keteranganController.dispose();
    _nomorFakturController.dispose(); // Tambahkan ini
    super.dispose();
  }

  // --- FUNGSI BARU UNTUK MENGHITUNG TOTAL ---
  void _hitungTotal() {
    double total = 0.0;
    for (var item in _items) {
      total += (item.hargaBeli * item.jumlahStok);
    }
    setState(() {
      _totalBiaya = total;
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('id', 'ID'),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _tanggalController.text = DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate);
      });
    }
  }

  void _saveForm() {
    if (_formKey.currentState!.validate()) {
      // Validasi tambahan: pastikan ada item
      if (_items.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Daftar item tidak boleh kosong'), backgroundColor: Colors.red),
        );
        return;
      }

      final newPembelian = Pembelian(
        id: widget.pembelian?.id,
        tanggal: _selectedDate.toIso8601String(),
        supplier: _supplierController.text,
        akunKasID: _selectedAkunKasId,
        keterangan: _keteranganController.text.isEmpty ? null : _keteranganController.text,
        items: _items,
        totalBiaya: _totalBiaya, // Gunakan total yang sudah dihitung
        tenantID: widget.tenantID,
        penggunaID: widget.penggunaID,
        nomorFaktur: _nomorFakturController.text.isEmpty ? null : _nomorFakturController.text,
      );

      if (kDebugMode) {
        print('[Debug] PembelianForm: Menyimpan data: ${newPembelian.toJson()}');
      }
      Navigator.of(context).pop(newPembelian);
    } else {
      if (kDebugMode) {
        print('[Debug] PembelianForm: Validasi form gagal.');
      }
    }
  }

  // --- FUNGSI BARU UNTUK MENAMPILKAN DIALOG ITEM ---
  void _showItemDialog({ItemPembelian? itemToEdit, int? index}) {
    final bool isEditing = itemToEdit != null;

    // Controller untuk dialog
    final formKey = GlobalKey<FormState>();
    BahanBaku? selectedBahanBaku;
    final jumlahController = TextEditingController();
    final hargaController = TextEditingController();

    // Jika mode edit, isi data awal
    if (isEditing) {
      try {
        selectedBahanBaku = _bahanBakuList.firstWhere((b) => b.id == itemToEdit.bahanBakuID);
      } catch (e) { selectedBahanBaku = null; }
      jumlahController.text = itemToEdit.jumlahStok.toString();
      hargaController.text = itemToEdit.hargaBeli.toString();
    }

    showDialog(
      context: context,
      builder: (ctx) {
        // Gunakan StatefulBuilder agar Dropdown di dalam dialog bisa di-update
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit Item' : 'Tambah Item'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Dropdown pilih Bahan Baku
                      DropdownButtonFormField<BahanBaku>(
                        value: selectedBahanBaku,
                        hint: const Text('Pilih Bahan Baku'),
                        isExpanded: true,
                        items: _bahanBakuList.map((bahan) {
                          return DropdownMenuItem(
                            value: bahan,
                            child: Text(bahan.namaBahan, overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (bahan) {
                          setDialogState(() {
                            selectedBahanBaku = bahan;
                          });
                        },
                        validator: (v) => v == null ? 'Pilih bahan baku' : null,
                      ),
                      const SizedBox(height: 16),
                      // Textfield Jumlah
                      TextFormField(
                        controller: jumlahController,
                        decoration: InputDecoration(
                          labelText: 'Jumlah',
                          // Ambil satuan dari bahan baku yang dipilih
                          suffixText: selectedBahanBaku?.satuan ?? '',
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        validator: (v) => (v == null || v.isEmpty || int.tryParse(v) == 0) ? 'Tidak boleh kosong' : null,
                      ),
                      const SizedBox(height: 16),
                      // Textfield Harga Beli
                      TextFormField(
                        controller: hargaController,
                        decoration: const InputDecoration(
                          labelText: 'Harga Beli (Satuan)',
                          prefixText: 'Rp ',
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        validator: (v) => (v == null || v.isEmpty) ? 'Tidak boleh kosong' : null,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  child: const Text('Batal'),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
                ElevatedButton(
                  child: const Text('Simpan'),
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      final newItem = ItemPembelian(
                        bahanBakuID: selectedBahanBaku!.id,
                        jumlahStok: int.parse(jumlahController.text),
                        satuan: selectedBahanBaku!.satuan, // Ambil dari bahan baku
                        hargaBeli: double.parse(hargaController.text),
                      );

                      setState(() {
                        if (isEditing) {
                          _items[index!] = newItem; // Update item lama
                        } else {
                          _items.add(newItem); // Tambah item baru
                        }
                        _hitungTotal(); // Hitung ulang total
                      });
                      Navigator.of(ctx).pop(); // Tutup dialog
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.pembelian == null ? 'Tambah Pembelian' : 'Edit Pembelian'),
        actions: [
          // Tombol simpan di AppBar untuk UX yang lebih baik
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: 'Simpan',
            onPressed: _saveForm,
          )
        ],
      ),
      // --- BODY BARU DENGAN DAFTAR ITEM ---
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(key: Key('loading-kas')))
          : Column(
        children: [
          // Bagian Form Header
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _supplierController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Supplier',
                      prefixIcon: Icon(Icons.local_shipping),
                    ),
                    validator: (v) => v!.isEmpty ? 'Supplier tidak boleh kosong' : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _nomorFakturController,
                          decoration: const InputDecoration(
                            labelText: 'Nomor Faktur (Opsional)',
                            prefixIcon: Icon(Icons.receipt_long),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _tanggalController,
                          readOnly: true,
                          decoration: const InputDecoration(
                              labelText: 'Tanggal',
                              prefixIcon: Icon(Icons.calendar_today),
                              suffixIcon: Icon(Icons.arrow_drop_down)
                          ),
                          onTap: () => _selectDate(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String?>(
                    value: _selectedAkunKasId,
                    decoration: const InputDecoration(
                      labelText: 'Bayar dari Akun Kas',
                      prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('-- Pilih Akun --'),
                      ),
                      ..._akunKasList.map((kas) => DropdownMenuItem<String?>(
                        value: kas.akunKasID,
                        child: Text(kas.namaAkun),
                      )).toList(),
                    ],
                    onChanged: (String? newValue) {
                      setState(() { _selectedAkunKasId = newValue; });
                    },
                    validator: (v) => v == null ? 'Pilih akun pembayaran' : null,
                  ),
                ],
              ),
            ),
          ),

          const Divider(thickness: 2),

          // Bagian Daftar Item
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Item Pembelian', style: Theme.of(context).textTheme.titleLarge),
                TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah Item'),
                  onPressed: () {
                    if (_bahanBakuList.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Data bahan baku kosong. Tidak bisa menambah item.'), backgroundColor: Colors.red),
                      );
                      return;
                    }
                    _showItemDialog();
                  },
                )
              ],
            ),
          ),

          Expanded(
            child: _items.isEmpty
                ? const Center(
              child: Text(
                'Belum ada item ditambahkan.\nKlik "Tambah Item" untuk memulai.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                // Cari nama bahan baku
                final bahanBaku = _bahanBakuList.firstWhere(
                      (b) => b.id == item.bahanBakuID,
                  orElse: () => BahanBaku(id: '?', namaBahan: 'Bahan Error', satuan: '?', stok: 0, tenantID: ''),
                );

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(bahanBaku.namaBahan, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${item.jumlahStok} ${item.satuan} @ Rp ${item.hargaBeli.toStringAsFixed(0)}'),
                    trailing: Text(
                      'Rp ${(item.jumlahStok * item.hargaBeli).toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () => _showItemDialog(itemToEdit: item, index: index), // Edit
                    onLongPress: () { // Hapus
                      setState(() {
                        _items.removeAt(index);
                        _hitungTotal();
                      });
                    },
                  ),
                );
              },
            ),
          ),

          // Bagian Total & Simpan
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  )
                ]
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total Biaya:', style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      'Rp ${_totalBiaya.toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _saveForm,
                  child: const Text('Simpan Pembelian'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}