import 'package:flutter/material.dart';
import 'package:produk_coba_coba/src/inventori/models/kategori.dart';
import 'package:produk_coba_coba/src/inventori/screens/kategori_form_screen.dart';
import 'package:produk_coba_coba/services/api_service.dart';
import 'package:flutter/foundation.dart';

class KategoriListScreen extends StatefulWidget {
  final String tenantID; // <-- TAMBAHKAN INI
  const KategoriListScreen({super.key, required this.tenantID});

  @override
  State<KategoriListScreen> createState() => _KategoriListScreenState();
}

class _KategoriListScreenState extends State<KategoriListScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<Kategori>> _kategoriFuture;

  @override
  void initState() {
    super.initState();
    _loadKategori();
  }

  void _loadKategori() {
    setState(() {
      // Pass tenantID ke service
      _kategoriFuture = _apiService.getKategori(widget.tenantID);
    });
  }

  void _navigateToAddKategori() async {
    final result = await Navigator.of(context).push<Kategori>(
      MaterialPageRoute(
        builder: (context) => KategoriFormScreen(tenantID: widget.tenantID), // <-- Kirim tenantID ke Form
      ),
    );

    if (result != null) {
      try {
        await _apiService.createKategori(result);
        _loadKategori();
      } catch (e) { /* ... error handling ... */ }
    }
  }

  void _navigateToEditKategori(Kategori kategori) async {
    final result = await Navigator.of(context).push<Kategori>(
      MaterialPageRoute(
        // Kirim tenantID ke Form (untuk konsistensi)
        builder: (context) => KategoriFormScreen(kategori: kategori, tenantID: widget.tenantID),
      ),
    );

    if (result != null) {
      try {
        await _apiService.updateKategori(result);
        _loadKategori();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal memperbarui kategori: $e')),
          );
        }
      }
    }
  }

  void _deleteKategori(String id) async { // <-- Parameter diubah
    print('--- DEBUG [KategoriList] Mencoba menghapus _id: $id ---');
    try {
      await _apiService.deleteKategori(id); // <-- Pass _id
      _loadKategori();
    } catch (e) {
      if (mounted) {
        print('--- DEBUG [KategoriList] GAGAL Delete: $e ---');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus kategori: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Kategori'),
      ),
      body: FutureBuilder<List<Kategori>>(
        future: _kategoriFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Tidak ada kategori.'));
          }

          final kategoriList = snapshot.data!;
          return ListView.builder(
            itemCount: kategoriList.length,
            itemBuilder: (context, index) {
              final kategori = kategoriList[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                elevation: 3,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  contentPadding:
                  const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                  title: Text(kategori.namaKategori,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  subtitle: Text('Kode: ${kategori.kodeKategori}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon:
                        const Icon(Icons.edit, color: Colors.blueAccent),
                        onPressed: () => _navigateToEditKategori(kategori),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete,
                            color: Colors.redAccent),
                        onPressed: () {
                          if (kategori.id != null) {
                            _deleteKategori(kategori.id!); // Gunakan _id
                          } else {
                            print('ERROR: Kategori _id adalah null, tidak bisa dihapus.');
                          }
                        },
                      ),
                    ],
                  ),
                  onTap: () => _navigateToEditKategori(kategori),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAddKategori,
        child: const Icon(Icons.add),
      ),
    );
  }
}