import 'package:flutter/material.dart';
import 'package:produk_coba_coba/models/pembelian.dart';
import 'package:produk_coba_coba/services/api_service.dart';
import 'pembelian_form_screen.dart'; // Impor form baru

class PembelianListScreen extends StatefulWidget {
  const PembelianListScreen({super.key});

  @override
  State<PembelianListScreen> createState() => _PembelianListScreenState();
}

class _PembelianListScreenState extends State<PembelianListScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<Pembelian>> _pembelianFuture;

  @override
  void initState() {
    super.initState();
    _loadPembelian();
  }

  void _loadPembelian() {
    setState(() {
      _pembelianFuture = _apiService.getPembelian();
    });
  }

  void _navigateToAdd() async {
    final result = await Navigator.of(context).push<Pembelian>(
      MaterialPageRoute(
        builder: (context) => const PembelianFormScreen(),
      ),
    );

    if (result != null) {
      try {
        await _apiService.createPembelian(result);
        _loadPembelian();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menambahkan Pembelian: $e')),
          );
        }
      }
    }
  }

  void _navigateToEdit(Pembelian pembelian) async {
    final result = await Navigator.of(context).push<Pembelian>(
      MaterialPageRoute(
        builder: (context) => PembelianFormScreen(pembelian: pembelian),
      ),
    );

    if (result != null) {
      try {
        await _apiService.updatePembelian(result);
        _loadPembelian();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal memperbarui Pembelian: $e')),
          );
        }
      }
    }
  }

  void _delete(String id) async {
    try {
      await _apiService.deletePembelian(id);
      _loadPembelian();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus Pembelian: $e')),
        );
      }
    }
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
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Tidak ada Pembelian.'));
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
                  subtitle: Text('Total: Rp ${beli.totalBiaya.toStringAsFixed(0)}\nTanggal: ${beli.tanggal}'),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueAccent),
                        onPressed: () => _navigateToEdit(beli),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () => _delete(beli.id!), // Pakai MongoDB _id
                      ),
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
        child: const Icon(Icons.add),
      ),
    );
  }
}