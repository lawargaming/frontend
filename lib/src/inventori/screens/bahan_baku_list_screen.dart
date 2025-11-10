import 'package:flutter/material.dart';
import 'package:produk_coba_coba/src/inventori/models/bahan_baku.dart';
import 'package:produk_coba_coba/src/inventori/screens/bahan_baku_form_screen.dart';
import 'package:produk_coba_coba/services/api_service.dart';

class BahanBakuListScreen extends StatefulWidget {
  final String tenantID;
  const BahanBakuListScreen({super.key, required this.tenantID});

  @override
  State<BahanBakuListScreen> createState() => _BahanBakuListScreenState();
}

class _BahanBakuListScreenState extends State<BahanBakuListScreen> {
  // ... (initState, _loadBahanBaku, _navigateToAddBahanBaku, _navigateToEditBahanBaku tetap sama) ...
  final ApiService _apiService = ApiService();
  late Future<List<BahanBaku>> _bahanBakuFuture;

  @override
  void initState() {
    super.initState();
    _loadBahanBaku();
  }

  void _loadBahanBaku() {
    print('--- DEBUG [ListScreen] Memuat Bahan Baku untuk Tenant ID: ${widget.tenantID} ---');
    setState(() {
      _bahanBakuFuture = _apiService.getBahanBaku(widget.tenantID);
    });
  }

  void _navigateToAddBahanBaku() async {
    print('--- DEBUG [ListScreen] Membuka Form (Mode Create) ---');
    final result = await Navigator.of(context).push<BahanBaku>(
      MaterialPageRoute(
        builder: (context) => BahanBakuFormScreen(tenantID: widget.tenantID),
      ),
    );
    if (result != null) {
      print('--- DEBUG [ListScreen] Menerima data dari Form (Create): ${result.toJson()} ---');
      try {
        await _apiService.createBahanBaku(result);
        _loadBahanBaku();
      } catch (e) { /* ... error handling ... */ }
    } else {
      print('--- DEBUG [ListScreen] Form (Create) ditutup tanpa data (Batal) ---');
    }
  }

  void _navigateToEditBahanBaku(BahanBaku bahanBaku) async {
    print('--- DEBUG [ListScreen] Membuka Form (Mode Edit) untuk: ${bahanBaku.namaBahan} ---');
    final result = await Navigator.of(context).push<BahanBaku>(
      MaterialPageRoute(
        builder: (context) =>
            BahanBakuFormScreen(bahanBaku: bahanBaku, tenantID: widget.tenantID),
      ),
    );
    if (result != null) {
      print('--- DEBUG [ListScreen] Menerima data dari Form (Edit): ${result.toJson()} ---');
      try {
        await _apiService.updateBahanBaku(result);
        _loadBahanBaku();
      } catch (e) { /* ... error handling ... */ }
    } else {
      print('--- DEBUG [ListScreen] Form (Edit) ditutup tanpa data (Batal) ---');
    }
  }


  void _deleteBahanBaku(String id) async { // <-- Parameter diubah
    // --- DEBUG ---
    print('--- DEBUG [ListScreen] Mencoba menghapus BahanBaku _id: $id ---');
    // --- AKHIR DEBUG ---

    try {
      await _apiService.deleteBahanBaku(id); // <-- Pass _id
      _loadBahanBaku();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus bahan baku: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Bahan Baku'),
      ),
      body: FutureBuilder<List<BahanBaku>>(
        future: _bahanBakuFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            print('--- DEBUG [ListScreen] FutureBuilder Error: ${snapshot.error} ---');
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          // Cek null secara eksplisit (ini adalah perbaikan utama)
          if (!snapshot.hasData || snapshot.data == null) {
            print('--- DEBUG [ListScreen] Snapshot tidak punya data atau data null ---');
            return const Center(child: Text('Tidak ada data bahan baku.'));
          }

          // Dari sini, kita aman menggunakan snapshot.data!
          final bahanBakuList = snapshot.data!;

          if (bahanBakuList.isEmpty) {
            return const Center(child: Text('Tidak ada bahan baku.'));
          }

          return ListView.builder(
            itemCount: bahanBakuList.length,
            itemBuilder: (context, index) {
              final bahanBaku = bahanBakuList[index];
              return Card(
                // ... (ListTile UI tetap sama) ...
                child: ListTile(
                  title: Text(bahanBaku.namaBahan, /* ... */),
                  subtitle: Text('Stok: ${bahanBaku.stok} ${bahanBaku.satuan}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueAccent),
                        onPressed: () => _navigateToEditBahanBaku(bahanBaku),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () {
                          // --- PERUBAHAN DI SINI ---
                          // Pastikan 'id' tidak null sebelum menghapus
                          if (bahanBaku.id != null && bahanBaku.id!.isNotEmpty) {
                            _deleteBahanBaku(bahanBaku.id!); // Kirim _id
                          } else {
                            print('ERROR: _id bahan baku null atau kosong!');
                          }
                          // --- AKHIR PERUBAHAN ---
                        },
                      ),
                    ],
                  ),
                  onTap: () => _navigateToEditBahanBaku(bahanBaku),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAddBahanBaku,
        child: const Icon(Icons.add),
      ),
    );
  }
}