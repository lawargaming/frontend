import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:produk_coba_coba/src/akuntansi/models/penjualan.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'penjualan_form_screen.dart'; // Impor form baru

class PenjualanListScreen extends StatefulWidget {
  // --- PERBAIKAN: Tambahkan ini ---
  final String tenantID;
  final String penggunaID;
  const PenjualanListScreen({
    super.key,
    required this.tenantID,
    required this.penggunaID,
  });
  // --- AKHIR PERBAIKAN ---

  @override
  State<PenjualanListScreen> createState() => _PenjualanListScreenState();
}

class _PenjualanListScreenState extends State<PenjualanListScreen> {
  final AccountingService _apiService = AccountingService();
  late Future<List<Penjualan>> _penjualanFuture;

  @override
  void initState() {
    super.initState();
    _loadPenjualan();
  }

  void _loadPenjualan() {
    setState(() {
      _penjualanFuture = _apiService.getPenjualan(widget.tenantID);
    });
  }

  void _navigateToAdd() async {
    final result = await Navigator.of(context).push<Penjualan>(
      MaterialPageRoute(
        builder: (context) => PenjualanFormScreen(
          // --- PERBAIKAN: Kirim ID ---
          tenantID: widget.tenantID,
          penggunaID: widget.penggunaID,
        ),
      ),
    );
    if (result != null) {
      if (kDebugMode) print('[Debug] PenjualanList: Membuat Penjualan baru...');
      try {
        await _apiService.createPenjualan(result);
        _loadPenjualan();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menambahkan Penjualan: $e')),
          );
        }
      }
    }
  }

  void _navigateToEdit(Penjualan penjualan) async {
    final result = await Navigator.of(context).push<Penjualan>(
      MaterialPageRoute(
        builder: (context) => PenjualanFormScreen(
          penjualan: penjualan,
          // --- PERBAIKAN: Kirim ID ---
          tenantID: widget.tenantID,
          penggunaID: widget.penggunaID,
        ),
      ),
    );

    if (result != null) {
      if (kDebugMode) print('[Debug] PenjualanList: Update Penjualan...');
      try {
        await _apiService.updatePenjualan(result);
        _loadPenjualan();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal memperbarui Penjualan: $e')),
          );
        }
      }
    }
  }

  void _delete(String id) async {
    try {
      await _apiService.deletePenjualan(id);
      _loadPenjualan();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus Penjualan: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Penjualan'),
      ),
      body: FutureBuilder<List<Penjualan>>(
        future: _penjualanFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Tidak ada Penjualan.'));
          }

          final penjualanList = snapshot.data!;
          return ListView.builder(
            itemCount: penjualanList.length,
            itemBuilder: (context, index) {
              final jual = penjualanList[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text(jual.nomorFaktur, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      'ID Pelanggan: ${jual.pelangganID ?? "Umum"}\nTotal: Rp ${jual.totalBiaya.toStringAsFixed(0)}'
                  ),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueAccent),
                        onPressed: () => _navigateToEdit(jual),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () => _delete(jual.id!), // Pakai MongoDB _id
                      ),
                    ],
                  ),
                  onTap: () => _navigateToEdit(jual),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAdd,
        child: const Icon(Icons.add),
      ),
    );
  }
}