import 'package:flutter/material.dart';
import 'package:produk_coba_coba/models/profile.dart';
import 'package:produk_coba_coba/screens/device_history_screen.dart';

class UserDashboardScreen extends StatelessWidget {
  final Profile userProfile;

  const UserDashboardScreen({super.key, required this.userProfile});

  void _logout(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil('/', (Route<dynamic> route) => false);
  }

  void _navigateToHistory(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DeviceHistoryScreen(history: userProfile.deviceHistory),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${userProfile.username}\'s Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: userProfile.devices.isEmpty
          ? const Center(child: Text('You have no registered devices.'))
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: userProfile.devices.length,
              itemBuilder: (context, index) {
                final device = userProfile.devices[index];
                return Card(
                  child: ListTile(
                     leading: Icon(
                        device.type == 'primary' ? Icons.star : Icons.phone_android,
                        color: device.type == 'primary' ? Colors.amber : Colors.grey,
                      ),
                    title: Text(device.deviceId, style: const TextStyle(fontWeight: FontWeight.bold)), // Sebelumnya device.deviceModel
                    subtitle: Text('Type: ${device.type}'), // Dibuat lebih simpel
                    isThreeLine: false, // Diubah ke false
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToHistory(context),
        label: const Text('View History'),
        icon: const Icon(Icons.history),
      ),
    );
  }
}
