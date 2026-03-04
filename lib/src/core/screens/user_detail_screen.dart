/*
// [HARAP SALIN DAN TIMPA SELURUH FILE user_detail_screen.dart ANDA DENGAN INI]

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart'; // <-- PERBAIKAN: Impor Akun
import 'package:produk_coba_coba/src/core/models/tenant.dart'; // Impor Tenant
import 'package:produk_coba_coba/services/auth_service.dart';
import 'package:produk_coba_coba/services/core_service.dart';

class UserDetailScreen extends StatefulWidget {
  const UserDetailScreen({super.key});

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AuthService _authService = AuthService();
  final CoreService _coreService = CoreService();
  // PERBAIKAN: Ganti 'Profile' menjadi 'Akun'
  Akun? _profile;
  Tenant? _tenant; // <-- TAMBAHKAN STATE UNTUK TENANT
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
      _loadData(userId); // <-- Ganti nama fungsi
    }
  }

  Future<void> _loadData(String userId, {bool showLoading = true}) async {
    if (mounted) {
      if (showLoading) setState(() => _isLoading = true);
    }

    try {
      // 1. Load Profile
      // PERBAIKAN: Method ini sekarang ada di ApiService
      final profile = await _authService.getProfileById(userId);

      Tenant? tenant;
      // 2. Jika profile ada & punya tenantID, load Tenant
      if (profile != null && profile.tenantID != null) {
        tenant = await _coreService.getTenantById(profile.tenantID!);
      }

      if (mounted) {
        setState(() {
          _profile = profile;
          _tenant = tenant; // <-- Simpan tenant
          if (showLoading) _isLoading = false;
        });
      }
    } catch (e) {
      print('Error _loadData: $e');
      if (mounted) {
        setState(() {
          if (showLoading) _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ... (build method Anda tetap sama) ...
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

  // ... (TAB 1: Device Management tetap sama) ...
  Widget _buildDeviceManagementTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Device Limit Configuration',
              style: Theme.of(context).textTheme.titleLarge),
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
              // PERBAIKAN: Method ini sekarang ada di ApiService
              await _authService.updateUserProfile(_profile!);
            },
          ),
          const Divider(height: 32),
          Text('Registered Devices',
              style: Theme.of(context).textTheme.titleLarge),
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
                    device.type == 'primary'
                        ? Icons.star
                        : Icons.phone_android,
                    color: device.type == 'primary'
                        ? Colors.amber
                        : Colors.grey,
                  ),
                  title: Text(device.deviceId),
                  subtitle: Text('Type: ${device.type}'),
                  isThreeLine: false,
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

  void _promoteDevice(DeviceItem device) async {
    final currentPrimaryCount =
        _profile!.devices.where((d) => d.type == 'primary').length;
    if (currentPrimaryCount >= _profile!.maxPrimaryDevices) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Failed. Primary device limit (${_profile!.maxPrimaryDevices}) reached.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    setState(() {
      device.type = 'primary';
      _profile!.deviceHistory.add(DeviceHistoryItem(
        deviceId: device.deviceId,
        type: 'secondary', // type before action
        action: 'promoted',
        timestamp: DateTime.now().toUtc().toIso8601String(),
      ));
    });
    // PERBAIKAN: Method ini sekarang ada di ApiService
    try {
      await _authService.updateUserProfile(_profile!);

      // PERBAIKAN: Menggunakan _profile.id, bukan _profile.uniqueID
      _loadData(_profile!.id, showLoading: false); // Refresh silently

    } catch (e) {
      print('Error promote device: $e');
      // Kembalikan state jika gagal
      setState(() {
        device.type = 'secondary';
        _profile!.deviceHistory.removeLast();
      });
    }
  }

  void _demoteDevice(DeviceItem device) async {
    setState(() {
      device.type = 'secondary';
      _profile!.deviceHistory.add(DeviceHistoryItem(
        deviceId: device.deviceId,
        type: 'primary', // type before action
        action: 'demoted',
        timestamp: DateTime.now().toUtc().toIso8601String(),
      ));
    });
    // PERBAIKAN: Method ini sekarang ada di ApiService
    try {
      await _authService.updateUserProfile(_profile!);

      // PERBAIKAN: Menggunakan _profile.id, bukan _profile.uniqueID
      _loadData(_profile!.id, showLoading: false); // Refresh silently

    } catch (e) {
      print('Error demote device: $e');
      // Kembalikan state jika gagal
      setState(() {
        device.type = 'primary';
        _profile!.deviceHistory.removeLast();
      });
    }
  }

  // ... (TAB 2: Device History tetap sama) ...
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
        final localTimestamp = DateTime.parse(history.timestamp).toLocal();
        final formattedDate =
        DateFormat('E, d MMM yyyy HH:mm:ss ZZZZ', 'id_ID')
            .format(localTimestamp);
        return Card(
          child: ListTile(
            leading: Icon(_getHistoryIcon(history.action)),
            title: Text(
              '${history.action.toUpperCase()} - ${history.deviceId}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Action on $formattedDate\n'
                  'Previous type: ${history.type}',
            ),
          ),
        );
      },
    );
  }

  IconData _getHistoryIcon(String action) {
    switch (action) {
      case 'promoted':
        return Icons.arrow_circle_up;
      case 'demoted':
        return Icons.arrow_circle_down;
      case 'added':
        return Icons.add_box;
      case 'removed':
        return Icons.delete;
      default:
        return Icons.history;
    }
  }

  // --- PERUBAHAN DI TAB 3: ACCOUNT INFO ---
  Widget _buildAccountInfoTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Account Information',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Username'),
            subtitle: Text(_profile!.username,
                style: Theme.of(context).textTheme.bodyLarge),
          ),
          ListTile(
            leading: const Icon(Icons.email_outlined),
            title: const Text('Email'),
            subtitle: Text(_profile!.email,
                style: Theme.of(context).textTheme.bodyLarge),
          ),
          ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: const Text('Role'),
            subtitle: Text(_profile!.role,
                style: Theme.of(context).textTheme.bodyLarge),
          ),
          const Divider(height: 32),
          Text('Store Information',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),

          // --- TAMPILKAN INFO TENANT JIKA ADA ---
          _tenant == null
              ? const ListTile(
            leading: Icon(Icons.store_mall_directory_outlined),
            title: Text('No store assigned to this user.'),
          )
              : Column(
            children: [
              ListTile(
                leading: const Icon(Icons.store_outlined),
                title: const Text('Nama Toko'),
                subtitle: Text(_tenant!.namaToko,
                    style: Theme.of(context).textTheme.bodyLarge),
              ),
              ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: const Text('Alamat'),
                subtitle: Text(_tenant!.alamat ?? 'N/A',
                    style: Theme.of(context).textTheme.bodyLarge),
              ),
              // --- SWITCH UNTUK MENGUBAH STATUS ---
              SwitchListTile(
                title: const Text('Store Status'),
                subtitle: Text(
                  _tenant!.status.toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _tenant!.status == 'aktif'
                        ? Colors.green
                        : Colors.red,
                  ),
                ),
                value: _tenant!.status == 'aktif',
                onChanged: (bool newValue) {
                  _updateTenantStatus(newValue);
                },
                secondary: const Icon(Icons.power_settings_new),
              ),
            ],
          )
        ],
      ),
    );
  }

  // --- FUNGSI BARU UNTUK UPDATE STATUS ---
  Future<void> _updateTenantStatus(bool newStatus) async {
    if (_tenant == null) return;

    final String statusString = newStatus ? 'aktif' : 'non-aktif';

    // Optimistic UI: update state dulu
    setState(() {
      _tenant!.status = statusString;
    });

    // Panggil API
    final bool success = await _coreService.updateTenant(_tenant!);

    if (!success) {
      // Jika gagal, kembalikan ke state semula
      if (mounted) {
        setState(() {
          _tenant!.status = newStatus ? 'non-aktif' : 'aktif'; // Kebalikannya
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Failed to update status.'),
              backgroundColor: Colors.red),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Status updated successfully.'),
              backgroundColor: Colors.green),
        );
      }
    }
  }
}*/
