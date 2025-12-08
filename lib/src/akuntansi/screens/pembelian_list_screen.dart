// [HARAP TIMPA SELURUH FILE pembelian_list_screen.dart ANDA DENGAN INI]

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // <-- PERBAIKAN: Tambahkan impor ini
import 'package:produk_coba_coba/src/akuntansi/models/pembelian.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'pembelian_form_screen.dart'; // Impor form baru

class PembelianListScreen extends StatefulWidget {
  // --- PERBAIKAN: Tambahkan ini ---
  final String tenantID;
  final String penggunaID;
  const PembelianListScreen({
    super.key,
    required this.tenantID,
    required this.penggunaID,
  });
  // --- AKHIR PERBAIKAN ---

  @override
  State<PembelianListScreen> createState() => _PembelianListScreenState();
}

class _PembelianListScreenState extends State<PembelianListScreen> {
  final AccountingService _apiService = AccountingService();
  late Future<List<Pembelian>> _pembelianFuture;

  @override
  void initState() {
    super.initState();
    _loadPembelian();
  }

  void _loadPembelian() {
    if (kDebugMode) {
      print('[Debug] PembelianList: Memuat pembelian untuk tenant ${widget.tenantID}');
    }
    setState(() {
      // --- PERBAIKAN: Kirim tenantID ---
      _pembelianFuture = _apiService.getPembelian(widget.tenantID);
    });
  }

  void _navigateToAdd() async {
    final result = await Navigator.of(context).push<Pembelian>(
      MaterialPageRoute(
        builder: (context) => PembelianFormScreen(
          // --- PERBAIKAN: Kirim ID ---
          tenantID: widget.tenantID,
          penggunaID: widget.penggunaID,
        ),
      ),
    );

    if (result != null) {
      if (kDebugMode) print('[Debug] PembelianList: Membuat Pembelian baru...');
      try {
        await _apiService.createPembelian(result);
        _loadPembelian(); // Muat ulang list
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menambahkan Pembelian: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  void _navigateToEdit(Pembelian pembelian) async {
    final result = await Navigator.of(context).push<Pembelian>(
      MaterialPageRoute(
        builder: (context) => PembelianFormScreen(
          pembelian: pembelian,
          // --- PERBAIKAN: Kirim ID ---
          tenantID: widget.tenantID,
          penggunaID: widget.penggunaID,
        ),
      ),
    );

    if (result != null) {
      if (kDebugMode) print('[Debug] PembelianList: Update Pembelian ID: ${result.id}');
      try {
        await _apiService.updatePembelian(result);
        _loadPembelian(); // Muat ulang list
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal memperbarui Pembelian: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  void _delete(String id) async {
    if (kDebugMode) print('[Debug] PembelianList: Menghapus Pembelian ID: $id');
    // --- TAMBAHAN: Dialog Konfirmasi ---
    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: const Text('Apakah Anda yakin ingin menghapus data pembelian ini?'),
        actions: [
          TextButton(
            child: const Text('Batal'),
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    // Jika user menekan "Hapus" (true)
    if (shouldDelete == true) {
      try {
        await _apiService.deletePembelian(id);
        _loadPembelian(); // Muat ulang list
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menghapus Pembelian: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
    // --- AKHIR DIALOG KONFIRMASI ---
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Pembelian'),
      ),
      body: FutureBuilder<List<Pembelian>>(
        future: _pembelianFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            if (kDebugMode) print('[Debug] PembelianList: Error Future: ${snapshot.error}');
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Tidak ada data Pembelian.'));
          }

          final pembelianList = snapshot.data!;
          return ListView.builder(
            itemCount: pembelianList.length,
            itemBuilder: (context, index) {
              final beli = pembelianList[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text(beli.supplier, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    'Faktur: ${beli.nomorFaktur ?? '-'}\nTotal: Rp ${beli.totalBiaya.toStringAsFixed(0)}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Tampilkan tanggal yang diformat
                      Text(
                        DateFormat('dd MMM yyyy', 'id_ID').format(DateTime.parse(beli.tanggal)),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[700]),
                      ),
                      // Ikon hapus (opsional, bisa juga ditaruh di onTap)
                      InkWell(
                        child: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                        onTap: () => _delete(beli.id!),
                      )
                    ],
                  ),
                  onTap: () => _navigateToEdit(beli),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAdd,
        tooltip: 'Tambah Pembelian',
        child: const Icon(Icons.add),
      ),
    );
  }
}