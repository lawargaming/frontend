// [HARAP TIMPA SELURUH FILE main.dart ANDA DENGAN INI]

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Impor Google Fonts
import 'package:produk_coba_coba/src/akuntansi/screens/akun_kas_list_screen.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/pembelian_list_screen.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/penjualan_list_screen.dart';
import 'package:produk_coba_coba/src/core/screens/admin_dashboard_screen.dart';
import 'package:produk_coba_coba/src/core/screens/create_user_screen.dart';
import 'package:produk_coba_coba/src/core/screens/login_screen.dart';
import 'package:produk_coba_coba/src/core/screens/user_dashboard_screen.dart';
import 'package:produk_coba_coba/src/core/screens/user_detail_screen.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:produk_coba_coba/src/core/screens/create_tenant_screen.dart';
import 'package:produk_coba_coba/src/core/screens/create_owner_screen.dart';
import 'package:produk_coba_coba/src/core/screens/pin_lock_screen.dart';
import 'package:produk_coba_coba/src/inventori/screens/produk_list_screen.dart';
import 'package:produk_coba_coba/src/inventori/screens/kategori_list_screen.dart';
import 'package:produk_coba_coba/src/inventori/screens/bahan_baku_list_screen.dart';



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
        // --- Rute yang TIDAK butuh argumen ---
        '/': (context) => const LoginScreen(),
        '/admin_dashboard': (context) => const AdminDashboardScreen(),
        '/create_user': (context) => const CreateUserScreen(),
        '/user_detail': (context) => const UserDetailScreen(),
        '/create_tenant': (context) => const CreateTenantScreen(),
        '/create_owner': (context) => const CreateOwnerScreen(),
        '/pin_lock': (context) => const PinLockScreen(),

        // JANGAN DAFTARKAN rute yang butuh argumen di sini
        // '/bahan_baku_list': (context) => ..., // INI SALAH
      },
      onGenerateRoute: (settings) {

        // --- Rute yang BUTUH argumen ---

        // Rute untuk User Dashboard
        if (settings.name == '/user_dashboard') {
          final args = settings.arguments as UserDashboardArguments;
          return MaterialPageRoute(
            builder: (context) {
              return UserDashboardScreen(args: args);
            },
          );
        }

        // --- PERBAIKAN: Tambahkan rute Inventori & Akuntansi di sini ---
        // Anda harus mengambil tenantID dari argumen
        // (Pastikan Anda mengirimnya dari user_dashboard_screen)

        // Rute Bahan Baku
        if (settings.name == '/bahan_baku_list') {
          // Asumsi Anda mengirim tenantID sebagai String
          final tenantID = settings.arguments as String;
          return MaterialPageRoute(
            builder: (context) {
              return BahanBakuListScreen(tenantID: tenantID);
            },
          );
        }

        // Rute Kategori
        if (settings.name == '/kategori_list') {
          final tenantID = settings.arguments as String;
          return MaterialPageRoute(
            builder: (context) {
              return KategoriListScreen(tenantID: tenantID);
            },
          );
        }

        // Rute Produk
        if (settings.name == '/produk_list') {
          final tenantID = settings.arguments as String;
          return MaterialPageRoute(
            builder: (context) {
              return ProdukListScreen(tenantID: tenantID);
            },
          );
        }

        // Rute Akun Kas
        if (settings.name == '/akun_kas_list') {
          final args = settings.arguments as Map<String, String>;
          return MaterialPageRoute(
            builder: (context) {
              return AkunKasListScreen(
                tenantID: args['tenantID']!,
                penggunaID: args['penggunaID']!,
              );
            },
          );
        }

        // Rute Penjualan
        if (settings.name == '/penjualan_list') {
          final args = settings.arguments as Map<String, String>;
          return MaterialPageRoute(
            builder: (context) {
              return PenjualanListScreen(
                tenantID: args['tenantID']!,
                penggunaID: args['penggunaID']!,
              );
            },
          );
        }

        // Rute Pembelian
        if (settings.name == '/pembelian_list') {
          final args = settings.arguments as Map<String, String>;
          return MaterialPageRoute(
            builder: (context) {
              return PembelianListScreen(
                tenantID: args['tenantID']!,
                penggunaID: args['penggunaID']!,
              );
            },
          );
        }

        assert(false, 'Need to implement ${settings.name}');
        return null;
      },
    );
  }
}