import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/akun.dart';

class DeviceHistoryScreen extends StatelessWidget {
  final List<DeviceHistoryItem> history;

  const DeviceHistoryScreen({super.key, required this.history});

  @override
  Widget build(BuildContext context) {
    final sortedHistory = List<DeviceHistoryItem>.from(history)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Device History'),
      ),
      body: sortedHistory.isEmpty
          ? const Center(child: Text('No device history available.'))
          : ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: sortedHistory.length,
        itemBuilder: (context, index) {
          final item = sortedHistory[index];

          // Parsing string dari database (UTC) dan ubah ke Waktu Lokal HP
          final localTimestamp = DateTime.parse(item.timestamp).toLocal();

          // Buat format yang Anda inginkan
          final formattedDate = DateFormat('E, d MMM yyyy HH:mm:ss ZZZZ', 'id_ID')
              .format(localTimestamp);

          return Card(
            child: ListTile(
              leading: const Icon(Icons.history_edu),
              title: Text(
                '${item.action.toUpperCase()} - ${item.deviceId}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),

              // --- PERUBAHAN DI SINI ---
              subtitle: Text(
                'Date: $formattedDate', // <-- Menggunakan format baru
              ),
              isThreeLine: true,
            ),
          );
        },
      ),
    );
  }
}