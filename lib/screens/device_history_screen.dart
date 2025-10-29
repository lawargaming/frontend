import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/profile.dart';

class DeviceHistoryScreen extends StatelessWidget {
  final List<DeviceHistoryItem> history;

  const DeviceHistoryScreen({super.key, required this.history});

  @override
  Widget build(BuildContext context) {
    // Sort history by timestamp descending (newest first)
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
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.history_edu),
                    title: Text(
                      '${item.action.toUpperCase()} - ${item.deviceId}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Date: ${DateFormat.yMMMd().add_jms().format(item.timestamp)}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
    );
  }
}
