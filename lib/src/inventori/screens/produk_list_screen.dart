import 'package:flutter/material.dart';
import 'package:produk_coba_coba/src/inventori/models/produk.dart';
import 'package:produk_coba_coba/src/inventori/screens/produk_form_screen.dart';
import 'package:produk_coba_coba/services/api_service.dart';
import 'package:flutter/foundation.dart';

class ProdukListScreen extends StatefulWidget {
  final String tenantID; // <-- TAMBAHKAN INI
  const ProdukListScreen({super.key, required this.tenantID}); // <-- TAMBAHKAN INI

  @override
  State<ProdukListScreen> createState() => _ProdukListScreenState();
}

class _ProdukListScreenState extends State<ProdukListScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<Produk>> _produkFuture;

  @override
  void initState() {
    super.initState();
    _loadProduk();
  }

  void _loadProduk() {
    setState(() {
      _produkFuture = _apiService.getProduk(widget.tenantID); // <-- Pass tenantID
    });
  }

  void _navigateToAddProduk() async {
    final result = await Navigator.of(context).push<Produk>(
      MaterialPageRoute(
        builder: (context) => ProdukFormScreen(tenantID: widget.tenantID), // <-- Kirim tenantID
      ),
    );

    if (result != null) {
      try {
        await _apiService.createProduk(result);
        _loadProduk();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menambahkan produk: $e')),
          );
        }
      }
    }
  }

  void _navigateToEditProduk(Produk produk) async {
    final result = await Navigator.of(context).push<Produk>(
      MaterialPageRoute(
        builder: (context) => ProdukFormScreen(produk: produk, tenantID: widget.tenantID), // <-- Kirim tenantID
      ),
    );

    if (result != null) {
      try {
        await _apiService.updateProduk(result);
        _loadProduk();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal memperbarui produk: $e')),
          );
        }
      }
    }
  }

  void _deleteProduk(String id) async { // <-- Parameter diubah
    print('--- DEBUG [ProdukList] Mencoba menghapus _id: $id ---');
    try {
      await _apiService.deleteProduk(id); // <-- Pass _id
      _loadProduk();
    } catch (e) {
      if (mounted) {
        print('--- DEBUG [ProdukList] GAGAL Delete: $e ---');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus produk: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Produk'),
      ),
      body: FutureBuilder<List<Produk>>(
        future: _produkFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Tidak ada produk.'));
          }

          final produkList = snapshot.data!;
          return ListView.builder(
            itemCount: produkList.length,
            itemBuilder: (context, index) {
              final produk = produkList[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                elevation: 3,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  contentPadding:
                  const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                  leading: SizedBox(
                    width: 60,
                    height: 60,
                    child: (produk.gambar != null && produk.gambar!.isNotEmpty)
                        ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        produk.gambar!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.broken_image,
                            color: Colors.grey),
                      ),
                    )
                        : Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.image_not_supported,
                          color: Colors.grey),
                    ),
                  ),
                  title: Text(produk.namaProduk,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  subtitle: Text('Stok: ${produk.stok ?? '-'}'), // 'kodeProduk' dihapus
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon:
                        const Icon(Icons.edit, color: Colors.blueAccent),
                        onPressed: () => _navigateToEditProduk(produk),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete,
                            color: Colors.redAccent),
                        onPressed: () {
                          if (produk.id != null) {
                            _deleteProduk(produk.id!); // Gunakan _id
                          } else {
                            print('ERROR: Produk _id adalah null, tidak bisa dihapus.');
                          }
                        },
                      ),
                    ],
                  ),
                  onTap: () => _navigateToEditProduk(produk),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAddProduk,
        child: const Icon(Icons.add),
      ),
    );
  }
}