import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:produk_coba_coba/models/profile.dart';
import 'package:produk_coba_coba/services/api_service.dart'; // Tambah ini

class UserDetailScreen extends StatefulWidget {
  const UserDetailScreen({super.key});

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _dataService = ApiService(); // Dengan ini
  Profile? _profile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = ModalRoute.of(context)!.settings.arguments as String?;
    if (userId != null && _profile == null) {
      _loadProfile(userId);
    }
  }

  Future<void> _loadProfile(String userId, {bool showLoading = true}) async {
    if (showLoading) setState(() => _isLoading = true);
    final profile = await _dataService.getProfileById(userId);
    setState(() {
      _profile = profile;
      if (showLoading) _isLoading = false;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_profile?.username ?? 'User Detail'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.devices), text: 'Devices'),
            Tab(icon: Icon(Icons.history), text: 'History'),
            Tab(icon: Icon(Icons.account_box), text: 'Account'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _profile == null
              ? const Center(child: Text('User not found.'))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDeviceManagementTab(),
                    _buildDeviceHistoryTab(),
                    _buildAccountInfoTab(),
                  ],
                ),
    );
  }

  // TAB 1: Device Management
  Widget _buildDeviceManagementTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Device Limit Configuration', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Text('Max Primary Devices: ${_profile!.maxPrimaryDevices.toInt()}'),
          Slider(
            value: _profile!.maxPrimaryDevices.toDouble(),
            min: 1,
            max: 3,
            divisions: 2,
            label: _profile!.maxPrimaryDevices.toInt().toString(),
            onChanged: (value) async {
              setState(() => _profile!.maxPrimaryDevices = value.toInt());
              await _dataService.updateUserProfile(_profile!);
            },
          ),
          const Divider(height: 32),
          Text('Registered Devices', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          _profile!.devices.isEmpty
              ? const Text('No devices registered.')
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _profile!.devices.length,
                  itemBuilder: (context, index) {
                    final device = _profile!.devices[index];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          device.type == 'primary' ? Icons.star : Icons.phone_android,
                          color: device.type == 'primary' ? Colors.amber : Colors.grey,
                        ),
                        title: Text(device.deviceId), // Sebelumnya device.deviceModel
                        subtitle: Text('Type: ${device.type}'), // Disederhanakan
                        isThreeLine: false, // Diubah
                        trailing: _buildDeviceActionButton(device),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget? _buildDeviceActionButton(DeviceItem device) {
    if (device.type == 'secondary') {
      return ElevatedButton(
        onPressed: () => _promoteDevice(device),
        child: const Text('Promote'),
      );
    } else {
      return ElevatedButton(
        onPressed: () => _demoteDevice(device),
        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
        child: const Text('Demote'),
      );
    }
  }

  void _promoteDevice(DeviceItem device) {
    final currentPrimaryCount = _profile!.devices.where((d) => d.type == 'primary').length;
    if (currentPrimaryCount >= _profile!.maxPrimaryDevices) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed. Primary device limit (${_profile!.maxPrimaryDevices}) reached.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Update logic
    setState(() {
      device.type = 'primary';
      _profile!.deviceHistory.add(DeviceHistoryItem(
        deviceId: device.deviceId,
        type: 'secondary', // type before action
        action: 'promoted',
        timestamp: DateTime.now().toUtc(),
      ));
    });
    _dataService.updateUserProfile(_profile!);
    _loadProfile(_profile!.uniqueID, showLoading: false); // Refresh silently
  }

  void _demoteDevice(DeviceItem device) {
    // Update logic
     setState(() {
      device.type = 'secondary';
      _profile!.deviceHistory.add(DeviceHistoryItem(
        deviceId: device.deviceId,
        type: 'primary', // type before action
        action: 'demoted',
        timestamp: DateTime.now().toUtc(),
      ));
    });
    _dataService.updateUserProfile(_profile!);
    _loadProfile(_profile!.uniqueID, showLoading: false); // Refresh silently
  }

  // TAB 2: Device History
  Widget _buildDeviceHistoryTab() {
    _profile!.deviceHistory.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    if (_profile!.deviceHistory.isEmpty) {
        return const Center(child: Text('No device history available.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _profile!.deviceHistory.length,
      itemBuilder: (context, index) {
        final history = _profile!.deviceHistory[index];
        return Card(
          child: ListTile(
            leading: Icon(_getHistoryIcon(history.action)),
            title: Text(
              '${history.action.toUpperCase()} - ${history.deviceId}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Action on ${DateFormat.yMMMd().add_jms().format(history.timestamp)}\n'
              'Previous type: ${history.type}',
            ),
          ),
        );
      },
    );
  }

   IconData _getHistoryIcon(String action) {
    switch (action) {
      case 'promoted': return Icons.arrow_circle_up;
      case 'demoted': return Icons.arrow_circle_down;
      case 'added': return Icons.add_box;
      case 'removed': return Icons.delete;
      default: return Icons.history;
    }
  }

  // TAB 3: Account Info
  Widget _buildAccountInfoTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Account Information', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Username'),
            subtitle: Text(_profile!.username, style: Theme.of(context).textTheme.bodyLarge),
          ),
          ListTile(
            leading: const Icon(Icons.email_outlined),
            title: const Text('Email'),
            subtitle: Text(_profile!.email, style: Theme.of(context).textTheme.bodyLarge),
          ),
          ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: const Text('Role'),
            subtitle: Text(_profile!.role, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}
