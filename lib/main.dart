import 'package:flutter/material.dart';
import 'package:produk_coba_coba/models/profile.dart';
import 'package:produk_coba_coba/screens/admin_dashboard_screen.dart';
import 'package:produk_coba_coba/screens/create_user_screen.dart';
import 'package:produk_coba_coba/screens/login_screen.dart';
import 'package:produk_coba_coba/screens/user_dashboard_screen.dart';
import 'package:produk_coba_coba/screens/user_detail_screen.dart';
// import 'package:produk_coba_coba/services/mock_data_service.dart'; // Dihapus
// import 'package:produk_coba_coba/services/api_service.dart'; // Tidak diperlukan di file ini

// main tidak perlu async lagi
void main() {
  // Baris-baris ini tidak diperlukan lagi karena ApiService tidak butuh init
  // WidgetsFlutterBinding.ensureInitialized();
  // await MockDataService().init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'User Management App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        useMaterial3: true,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.blueGrey[800],
          foregroundColor: Colors.white,
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: Colors.blueGrey[700],
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const LoginScreen(),
        '/admin_dashboard': (context) => const AdminDashboardScreen(),
        '/create_user': (context) => const CreateUserScreen(),
        '/user_detail': (context) => const UserDetailScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/user_dashboard') {
          final userProfile = settings.arguments as Profile;
          return MaterialPageRoute(
            builder: (context) {
              return UserDashboardScreen(userProfile: userProfile);
            },
          );
        }
        return null;
      },
    );
  }
}