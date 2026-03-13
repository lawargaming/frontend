import 'package:flutter/material.dart';
import 'package:produk_coba_coba/src/akuntansi/models/akun_kas.dart';
import 'package:produk_coba_coba/services/accounting_service.dart';
import 'akun_kas_form_screen.dart'; // Impor form baru

class AkunKasListScreen extends StatefulWidget {
  // --- PERBAIKAN: Tambahkan ini ---
  final String tenantID;
  final String penggunaID;
  const AkunKasListScreen({
    super.key,
    required this.tenantID,
    required this.penggunaID,
  });

  @override
  State<AkunKasListScreen> createState() => _AkunKasListScreenState();
}

class _AkunKasListScreenState extends State<AkunKasListScreen> {
  final AccountingService _apiService = AccountingService();
  late Future<List<AkunKas>> _akunKasFuture;

  @override
  void initState() {
    super.initState();
    _loadAkunKas();
  }

  void _loadAkunKas() {
    setState(() {
      _akunKasFuture = _apiService.getAkunKas(widget.tenantID);
    });
  }

  void _navigateToAdd() async {
    final result = await Navigator.of(context).push<AkunKas>(
      MaterialPageRoute(
        builder: (context) => AkunKasFormScreen(
          // --- PERBAIKAN: Kirim ID ---
          tenantID: widget.tenantID,
          penggunaID: widget.penggunaID,
        ),
      ),
    );

    if (result != null) {
      try {
        await _apiService.createAkunKas(result);
        _loadAkunKas();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menambahkan Akun Kas: $e')),
          );
        }
      }
    }
  }

  void _navigateToEdit(AkunKas kas) async {
    final result = await Navigator.of(context).push<AkunKas>(
      MaterialPageRoute(
        builder: (context) => AkunKasFormScreen(
          kas: kas,
          // --- PERBAIKAN: Kirim ID ---
          tenantID: widget.tenantID,
          penggunaID: widget.penggunaID,
        ),
      ),
    );

    if (result != null) {
      try {
        await _apiService.updateAkunKas(result);
        _loadAkunKas();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal memperbarui Akun Kas: $e')),
          );
        }
      }
    }
  }

  void _delete(String akunKasID) async {
    try {
      await _apiService.deleteAkunKas(akunKasID);
      _loadAkunKas();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus Akun Kas: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Manajemen Akun Kas'),
      ),
      body: FutureBuilder<List<AkunKas>>(
        future: _akunKasFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Tidak ada Akun Kas.'));
          }

          final akunKasList = snapshot.data!;
          return ListView.builder(
            itemCount: akunKasList.length,
            itemBuilder: (context, index) {
              final kas = akunKasList[index];
              final bool isAktif = kas.status == 'aktif';
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: Icon(
                    isAktif ? Icons.check_circle : Icons.cancel,
                    color: isAktif ? Colors.green : Colors.red,
                  ),
                  title: Text(kas.namaAkun, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Saldo: Rp ${kas.saldo.toStringAsFixed(0)} (${kas.tipeAkun})'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueAccent),
                        onPressed: () => _navigateToEdit(kas),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () => _delete(kas.akunKasID),
                      ),
                    ],
                  ),
                  onTap: () => _navigateToEdit(kas),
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