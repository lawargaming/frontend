import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Impor Google Fonts
import 'package:produk_coba_coba/screens/admin_dashboard_screen.dart';
import 'package:produk_coba_coba/screens/create_user_screen.dart';
import 'package:produk_coba_coba/screens/login_screen.dart';
import 'package:produk_coba_coba/screens/user_dashboard_screen.dart';
import 'package:produk_coba_coba/screens/user_detail_screen.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:produk_coba_coba/screens/create_tenant_screen.dart';
import 'package:produk_coba_coba/screens/create_owner_screen.dart';
import 'package:produk_coba_coba/screens/pin_lock_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  runApp(const MyApp());
}

// ... (Tema Modern Anda tetap sama) ...
const Color kPrimaryColor = Color(0xFF0D47A1);
const Color kAccentColor = Color(0xFF1976D2);
const Color kBackgroundColor = Color(0xFFF4F7FA);
const Color kCardColor = Color(0xFFFFFFFF);

final ThemeData lightTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  colorScheme: ColorScheme.fromSeed(
    seedColor: kPrimaryColor,
    primary: kPrimaryColor,
    secondary: kAccentColor,
    background: kBackgroundColor,
    surface: kCardColor,
    onPrimary: Colors.white,
    onSecondary: Colors.white,
    onBackground: Color(0xFF1B1B1B),
    onSurface: Color(0xFF1B1B1B),
    error: Color(0xFFD32F2F),
  ),
  textTheme: GoogleFonts.poppinsTextTheme(ThemeData.light().textTheme),
  appBarTheme: AppBarTheme(
    backgroundColor: kCardColor,
    foregroundColor: kPrimaryColor,
    elevation: 0.5,
    centerTitle: true,
    titleTextStyle: GoogleFonts.poppins(
      fontWeight: FontWeight.w600,
      fontSize: 18,
      color: kPrimaryColor,
    ),
  ),
  cardTheme: CardThemeData(
    elevation: 2,
    shadowColor: Colors.black.withOpacity(0.1),
    color: kCardColor,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12.0),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: kPrimaryColor,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10.0),
      ),
      textStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: kBackgroundColor,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10.0),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10.0),
      borderSide: BorderSide(color: kPrimaryColor, width: 2.0),
    ),
    prefixIconColor: kAccentColor.withOpacity(0.7),
  ),
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: kPrimaryColor,
    foregroundColor: Colors.white,
    elevation: 4,
  ),
  drawerTheme: const DrawerThemeData(
    backgroundColor: kCardColor,
  ),
);


class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aplikasi Manajemen',
      theme: lightTheme,
      debugShowCheckedModeBanner: false,

      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('id', 'ID'),
        Locale('en', 'US'),
      ],
      locale: const Locale('id', 'ID'),

      initialRoute: '/',
      routes: {
        // --- Rute Inti (Yang tidak butuh argumen) ---
        '/': (context) => const LoginScreen(),
        '/admin_dashboard': (context) => const AdminDashboardScreen(),
        '/create_user': (context) => const CreateUserScreen(),
        '/user_detail': (context) => const UserDetailScreen(),
        '/create_tenant': (context) => const CreateTenantScreen(),
        '/create_owner': (context) => const CreateOwnerScreen(),
        '/pin_lock': (context) => const PinLockScreen(),


      },
      onGenerateRoute: (settings) {
        if (settings.name == '/user_dashboard') {
          final args = settings.arguments as UserDashboardArguments;
          return MaterialPageRoute(
            builder: (context) {
              return UserDashboardScreen(args: args);
            },
          );
        }
        // Jika Anda perlu menangani rute inventori/akuntansi di sini
        // (misalnya untuk notifikasi), Anda perlu logika yang lebih kompleks
        // untuk mengambil tenantID terlebih dahulu.
        // Untuk saat ini, kita biarkan null.
        return null;
      },
    );
  }
}