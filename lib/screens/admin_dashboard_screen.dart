import 'package:flutter/material.dart';
import 'package:produk_coba_coba/models/profile.dart';
import 'package:produk_coba_coba/services/api_service.dart'; // Tambah ini

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  // final MockDataService _dataService = MockDataService(); // Ganti ini
  final ApiService _dataService = ApiService(); // Dengan ini
  late Future<List<Profile>> _profilesFuture;

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  void _loadProfiles() {
    setState(() {
      _profilesFuture = _dataService.getAllProfiles();
    });
  }

  void _navigateToCreateUser() {
    Navigator.of(context).pushNamed('/create_user').then((_) {
      _loadProfiles();
    });
  }

  void _navigateToUserDetail(String userId) {
    Navigator.of(context).pushNamed('/user_detail', arguments: userId).then((_) {
      // Refresh the list in case device info changed, though not visible here
      _loadProfiles();
    });
  }

  void _logout() {
    // Navigate back to the login screen and remove all previous routes.
    Navigator.of(context).pushNamedAndRemoveUntil('/', (Route<dynamic> route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: FutureBuilder<List<Profile>>(
        future: _profilesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No users found.'));
          }

          final profiles = snapshot.data!;
          return ListView.builder(
            itemCount: profiles.length,
            itemBuilder: (context, index) {
              final profile = profiles[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(profile.username),
                  subtitle: Text(profile.email),
                  onTap: () => _navigateToUserDetail(profile.uniqueID),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToCreateUser,
        tooltip: 'Add User',
        child: const Icon(Icons.add),
      ),
    );
  }
}
