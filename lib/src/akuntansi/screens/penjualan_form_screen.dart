import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:produk_coba_coba/src/akuntansi/models/penjualan.dart';
import 'package:produk_coba_coba/src/inventori/models/produk.dart'; // <-- IMPOR BARU
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'package:produk_coba_coba/services/inventory_service.dart';
import 'package:produk_coba_coba/src/akuntansi/models/item_penjualan.dart'; // [FIX] Import ItemPenjualan

class PenjualanFormScreen extends StatefulWidget {
  final Penjualan? penjualan;
  final String tenantID;
  final String penggunaID;
  const PenjualanFormScreen({
    super.key,
    this.penjualan,
    required this.tenantID,
    required this.penggunaID,
  });

  @override
  State<PenjualanFormScreen> createState() => _PenjualanFormScreenState();
}

class _PenjualanFormScreenState extends State<PenjualanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final AccountingService _accountingService = AccountingService();
  final InventoryService _inventoryService = InventoryService();

  // Controller untuk header
  late TextEditingController _tanggalController;
  late TextEditingController _nomorFakturController;
  late DateTime _selectedDate;
  String _selectedStatus = 'UNPAID'; // Default
  String _selectedJenisPenjualan = 'dine-in';

  // State untuk data & item
  List<Produk> _produkList = []; // <-- STATE BARU
  bool _isLoading = true; // Satu state loading
  List<ItemPenjualan> _items = [];
  double _totalBiaya = 0.0;

  @override
  void initState() {
    super.initState();

    // [FIX] Logic Date Init
    if (widget.penjualan != null && widget.penjualan!.tanggalPenjualan != null) {
      _selectedDate = widget.penjualan!.tanggalPenjualan!;
    } else {
      _selectedDate = DateTime.now();
    }

    _tanggalController = TextEditingController(
        text: DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate));

    _nomorFakturController = TextEditingController(text: widget.penjualan?.nomorFaktur ?? '');

    if (widget.penjualan != null) {
      _selectedStatus = widget.penjualan!.statusPembayaran;
      _selectedJenisPenjualan = widget.penjualan!.jenisPenjualan;
      _items = List<ItemPenjualan>.from(widget.penjualan!.itemPenjualan); // Salin list
    }

    _loadDependencies();
    _hitungTotal(); // Hitung total awal

    if (kDebugMode) {
      print('[Debug] PenjualanForm: tenantID=${widget.tenantID}, penggunaID=${widget.penggunaID}');
    }
  }

  Future<void> _loadDependencies() async {
    setState(() => _isLoading = true);
    try {
      // Muat daftar Produk
      final produkList = await _inventoryService.getProduk(widget.tenantID);

      if (mounted) {
        setState(() {
          _produkList = produkList;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (kDebugMode) print('[Debug] PenjualanForm: Gagal memuat Produk: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat daftar produk: $e'), backgroundColor: Colors.red),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _tanggalController.dispose();
    _nomorFakturController.dispose();
    super.dispose();
  }

  // --- FUNGSI BARU UNTUK MENGHITUNG TOTAL ---
  void _hitungTotal() {
    double total = 0.0;
    for (var item in _items) {
      total += item.subTotal;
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
      if (_items.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Daftar item tidak boleh kosong'), backgroundColor: Colors.red),
        );
        return;
      }

      // Hitung Sisa Tagihan berdasarkan status
      final double sisaTagihan = (_selectedStatus == 'UNPAID' || _selectedStatus == 'PARTIAL')
          ? _totalBiaya // TODO: Perlu logika pembayaran parsial jika ada
          : 0.0;

      final newPenjualan = Penjualan(
        id: widget.penjualan?.id,
        tanggalPenjualan: _selectedDate,
        nomorFaktur: _nomorFakturController.text,
        jenisPenjualan: _selectedJenisPenjualan,

        // [FIX] Backend butuh ID Pelanggan (ObjectId).
        // Jika form input nama manual (string), kirim null.
        // Backend harus diubah jika ingin terima nama string, atau frontend sediakan dropdown pelanggan.
        pelangganID: null,

        statusPembayaran: _selectedStatus,
        itemPenjualan: _items,
        totalBiaya: _totalBiaya,
        sisaTagihan: sisaTagihan,
        tenantID: widget.tenantID,
      );

      if (kDebugMode) {
        print('[Debug] PenjualanForm: Menyimpan data: ${newPenjualan.toJson()}');
      }
      Navigator.of(context).pop(newPenjualan);
    } else {
      if (kDebugMode) {
        print('[Debug] PenjualanForm: Validasi form gagal.');
      }
    }
  }

  // --- FUNGSI BARU UNTUK MENAMPILKAN DIALOG ITEM ---
  void _showItemDialog({ItemPenjualan? itemToEdit, int? index}) {
    final bool isEditing = itemToEdit != null;

    final formKey = GlobalKey<FormState>();
    Produk? selectedProduk;
    final jumlahController = TextEditingController();
    final hargaController = TextEditingController();

    if (isEditing) {
      try {
        selectedProduk = _produkList.firstWhere((p) => p.id == itemToEdit.produkID);
      } catch (e) { selectedProduk = null; }
      jumlahController.text = itemToEdit.jumlah.toString();
      // --- PERBAIKAN: Gunakan hargaJual ---
      hargaController.text = itemToEdit.hargaJual.toStringAsFixed(0);
      // --- AKHIR PERBAIKAN ---
    }

    showDialog(
      context: context,
      builder: (ctx) {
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
                      // Dropdown pilih Produk
                      DropdownButtonFormField<Produk>(
                        value: selectedProduk,
                        hint: const Text('Pilih Produk'),
                        isExpanded: true,
                        items: _produkList.map((produk) {
                          return DropdownMenuItem(
                            value: produk,
                            child: Text(produk.namaProduk, overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (produk) {
                          setDialogState(() {
                            selectedProduk = produk;
                            // Otomatis isi harga jual
                            if (produk != null) {
                              hargaController.text = produk.hargaJual?.toStringAsFixed(0) ?? '0';
                            }
                          });
                        },
                        validator: (v) => v == null ? 'Pilih produk' : null,
                      ),
                      const SizedBox(height: 16),
                      // Textfield Jumlah
                      TextFormField(
                        controller: jumlahController,
                        decoration: const InputDecoration(
                          labelText: 'Jumlah',
                          suffixText: 'pcs',
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        validator: (v) => (v == null || v.isEmpty || int.tryParse(v) == 0) ? 'Tidak boleh kosong' : null,
                      ),
                      const SizedBox(height: 16),
                      // Textfield Harga Jual (bisa di-override)
                      TextFormField(
                        controller: hargaController,
                        decoration: const InputDecoration(
                          labelText: 'Harga Jual (Satuan)',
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
                      final int jumlah = int.parse(jumlahController.text);
                      final double harga = double.parse(hargaController.text);
// Hitung subtotal & harga kotor
                      final double subTotal = jumlah * harga;

                      final newItem = ItemPenjualan(
                        produkID: selectedProduk!.id!,
                        namaProduk: selectedProduk!.namaProduk,
                        jumlah: jumlah,
                        hargaJual: harga,
                        subTotal: subTotal,
                        // Field baru wajib:
                        hargaKotor: subTotal,
                        jumlahDiskon: 0,
                        diskonID: null,
                        sesiBookingID: null,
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
  // --- AKHIR FUNGSI DIALOG ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.penjualan == null ? 'Tambah Penjualan' : 'Edit Penjualan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: 'Simpan',
            onPressed: _saveForm,
          )
        ],
      ),
      // --- BODY BARU DENGAN DAFTAR ITEM ---
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(key: Key('loading-produk')))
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
                    controller: _nomorFakturController,
                    decoration: const InputDecoration(
                      labelText: 'Nomor Faktur',
                      prefixIcon: Icon(Icons.receipt_long),
                    ),
                    validator: (v) => v!.isEmpty ? 'Nomor Faktur tidak boleh kosong' : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _tanggalController,
                          readOnly: true,
                          decoration: const InputDecoration(
                              labelText: 'Tanggal Penjualan',
                              prefixIcon: Icon(Icons.calendar_today),
                              suffixIcon: Icon(Icons.arrow_drop_down)
                          ),
                          onTap: () => _selectDate(context),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedStatus,
                          decoration: const InputDecoration(
                            labelText: 'Status',
                            prefixIcon: Icon(Icons.payment),
                          ),
                          items: ['UNPAID', 'PARTIAL', 'PAID'] // Sesuai diagram
                              .map((status) => DropdownMenuItem(
                            value: status,
                            child: Text(status),
                          ))
                              .toList(),
                          onChanged: (value) {
                            if (value != null) setState(() => _selectedStatus = value);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
// [BARU] Dropdown Jenis Penjualan
                  DropdownButtonFormField<String>(
                    value: _selectedJenisPenjualan,
                    decoration: const InputDecoration(
                      labelText: 'Jenis Pesanan',
                      prefixIcon: Icon(Icons.restaurant_menu),
                      border: OutlineInputBorder(),
                    ),
                    items: ['dine-in', 'takeaway'] // Sesuai Enum Backend
                        .map((type) => DropdownMenuItem(
                      value: type,
                      child: Text(type == 'dine-in' ? 'Makan di Tempat' : 'Bawa Pulang'),
                    ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _selectedJenisPenjualan = value);
                    },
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
                Text('Item Penjualan', style: Theme.of(context).textTheme.titleLarge),
                TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah Item'),
                  onPressed: () {
                    if (_produkList.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Data produk kosong. Tidak bisa menambah item.'), backgroundColor: Colors.red),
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
                // Cari nama produk
                final produk = _produkList.firstWhere(
                      (p) => p.id == item.produkID,
                  orElse: () => Produk(id: '?', namaProduk: 'Produk Error', tenantID: '', resep: []),
                );

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(produk.namaProduk, style: const TextStyle(fontWeight: FontWeight.bold)),
                    // --- PERBAIKAN: Gunakan hargaJual ---
                    subtitle: Text('${item.jumlah} pcs @ Rp ${item.hargaJual.toStringAsFixed(0)}'),
                    // --- AKHIR PERBAIKAN ---
                    trailing: Text(
                      'Rp ${item.subTotal.toStringAsFixed(0)}',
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
                  child: const Text('Simpan Penjualan'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}