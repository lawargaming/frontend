// [HARAP TIMPA SELURUH FILE main.dart ANDA DENGAN INI]

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import 'package:produk_coba_coba/src/core/utils/global_navigator.dart';

// --- Impor Layar ---
import 'package:produk_coba_coba/src/akuntansi/screens/akun_kas_list_screen.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/pembelian_list_screen.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/penjualan_list_screen.dart';
import 'package:produk_coba_coba/src/core/screens/admin_dashboard_screen.dart';
import 'package:produk_coba_coba/src/core/screens/create_user_screen.dart';
import 'package:produk_coba_coba/src/core/screens/login_screen.dart';
import 'package:produk_coba_coba/src/core/screens/user_dashboard_screen.dart';
import 'package:produk_coba_coba/src/core/screens/create_tenant_screen.dart';
import 'package:produk_coba_coba/src/core/screens/create_owner_screen.dart';
import 'package:produk_coba_coba/src/core/screens/pin_lock_screen.dart';
import 'package:produk_coba_coba/src/inventori/screens/produk_list_screen.dart';
import 'package:produk_coba_coba/src/inventori/screens/kategori_list_screen.dart';
import 'package:produk_coba_coba/src/inventori/screens/bahan_baku_list_screen.dart';
import 'package:produk_coba_coba/src/akuntansi/screens/pos_screen.dart';
import 'package:produk_coba_coba/src/akses_booking/screens/booking_dashboard_screen.dart';
import 'package:produk_coba_coba/src/pengeluaran/screens/pengeluaran_screen.dart';
import 'package:produk_coba_coba/src/keuangan/screens/keuangan_dashboard_screen.dart';
import 'package:produk_coba_coba/src/shared/widgets/navigation/master_sidebar.dart'; // KeuanganDashboardArguments
import 'package:produk_coba_coba/src/inventori/screens/inventory_hub_screen.dart';
import 'package:produk_coba_coba/src/invoice/screens/invoice_screen.dart';
import 'package:produk_coba_coba/src/invoice/screens/invoice_dashboard_screen.dart';
import 'package:produk_coba_coba/src/invoice/screens/riwayat_pembayaran_screen.dart';
import 'package:produk_coba_coba/src/pajak/screens/pajak_screen.dart';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  runApp(const ProviderScope(child: MyApp()));
}

// --- TEMA PROFESIONAL BARU (SESUAI MOCKUP) ---
const Color kPrimaryColor = Color(0xFF212529);
const Color kAccentColor = Color(0xFF495057);
const Color kBackgroundColor = Color(0xFFF9F9F9);
const Color kSurfaceColor = Color(0xFFFFFFFF);
const Color kLightGreyColor = Color(0xFFF1F3F5);
const Color kTextColor = Color(0xFF1B1B1B);

final ThemeData professionalTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  colorScheme: ColorScheme.fromSeed(
    seedColor: kPrimaryColor,
    primary: kPrimaryColor,
    secondary: kAccentColor,
    background: kBackgroundColor,
    surface: kSurfaceColor,
    onPrimary: Colors.white,
    onSecondary: Colors.white,
    onBackground: kTextColor,
    onSurface: kTextColor,
    error: const Color(0xFFD32F2F),
    brightness: Brightness.light,
  ),
  textTheme: GoogleFonts.poppinsTextTheme(ThemeData.light().textTheme),
  scaffoldBackgroundColor: kBackgroundColor,
  appBarTheme: AppBarTheme(
    backgroundColor: kSurfaceColor,
    foregroundColor: kPrimaryColor,
    elevation: 0.8,
    surfaceTintColor: Colors.transparent,
    centerTitle: false,
    titleTextStyle: GoogleFonts.poppins(
      fontWeight: FontWeight.w600,
      fontSize: 18,
      color: kPrimaryColor,
    ),
  ),

  // --- PERBAIKAN: Definisikan CardThemeData secara manual ---
  cardTheme: CardThemeData(
    elevation: 1,
    shadowColor: Colors.black.withOpacity(0.05),
    color: kSurfaceColor,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12.0),
    ),
  ),
  // --- AKHIR PERBAIKAN ---

  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: kPrimaryColor,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0), // Radius lebih modern
      ),
      textStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w600,
      ),
      elevation: 0,
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: kAccentColor,
      side: BorderSide(color: Colors.grey[300]!),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0), // Radius lebih modern
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16), // Padding lebih besar
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: kAccentColor,
      textStyle: AppTextStyles.w600_13,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: kLightGreyColor,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.0), // Radius lebih modern
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.0),
      borderSide: const BorderSide(color: kPrimaryColor, width: 1.5),
    ),
    prefixIconColor: kAccentColor.withOpacity(0.7),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: kLightGreyColor,
    selectedColor: kPrimaryColor,
    labelStyle: AppTextStyles.bodyLarge.copyWith(color: kTextColor, fontWeight: FontWeight.w500),
    secondaryLabelStyle: AppTextStyles.bodyLarge.copyWith(color: Colors.white, fontWeight: FontWeight.w500),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
    side: BorderSide.none,
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
  ),
  drawerTheme: const DrawerThemeData(
    backgroundColor: kSurfaceColor,
  ),
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    },
  ),
);
// --- AKHIR TEMA ---


class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aplikasi Manajemen',
      navigatorKey: GlobalNavigator.navigatorKey, // [NEW] Bind navigator key here
      scaffoldMessengerKey: rootScaffoldMessengerKey, // Pasang key di sini
      theme: professionalTheme, // <-- GUNAKAN TEMA BARU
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
/*
        '/user_detail': (context) => const UserDetailScreen(),
*/
        '/pin_lock': (context) => const PinLockScreen(),
      },
      onGenerateRoute: (settings) {
        if (kDebugMode) print('[Debug] MainRouter: Navigasi ke ${settings.name}');

        final args = settings.arguments;

        // ============================================================
        // 1. HANDLE ARGUMENTS BERBASIS KELAS (OBJECT)
        // ============================================================

        // Handle User Dashboard
        if (settings.name == '/user_dashboard' && args is UserDashboardArguments) {
          return MaterialPageRoute(
            settings: settings,
            builder: (context) => UserDashboardScreen(args: args),
          );
        }

        // B. [FIX] Handle Pengeluaran Screen
        if (settings.name == '/pengeluaran') {
          // Cek apakah argumen sesuai tipe UserDashboardArguments
          if (args is UserDashboardArguments) {
            return MaterialPageRoute(
              settings: settings,
              builder: (context) => ExpenseManagementScreen(
                tenant: args.tenant,
                pengguna: args.pengguna,
                profile: args.profile,
              ),
            );
          }
          // [OPTIONAL] Tambahkan fallback jika argumen null/salah agar tidak crash total
          print("Error: Argumen untuk /pengeluaran bukan UserDashboardArguments. Tipe: ${args.runtimeType}");
          return _errorRoute();
        }

        // C. Handle Pajak Screen
        if (settings.name == '/pajak' && args is PajakScreenArguments) {
          return MaterialPageRoute(
            settings: settings,
            builder: (context) => PajakScreen(args: args),
          );
        }

        // [TAMBAHAN BARU] Handle Booking Dashboard agar Sidebar berfungsi
        if (settings.name == '/booking_list' && args is BookingDashboardArguments) {
          return MaterialPageRoute(
            settings: settings,
            builder: (context) => BookingDashboardScreen(args: args),
          );
        }

        // [POS & INVENTORY] Handle POS dan Inventory Hub menggunakan argumen lengkap
        if (settings.name == '/pos' && args is UserDashboardArguments) {
          return MaterialPageRoute(
            settings: settings,
            builder: (context) => PosScreen(
              profile: args.profile,
              tenant: args.tenant,
              pengguna: args.pengguna,
            ),
          );
        }
        
        if (settings.name == '/inventory_hub' && args is UserDashboardArguments) {
          return MaterialPageRoute(
            settings: settings,
            builder: (context) => InventoryHubScreen(
              profile: args.profile,
              tenant: args.tenant,
              pengguna: args.pengguna,
            ),
          );
        }

        // [KEUANGAN DASHBOARD] Handle Keuangan Dashboard
        if (settings.name == '/keuangan_dashboard' && args is KeuanganDashboardArguments) {
          return MaterialPageRoute(
            settings: settings,
            builder: (context) => KeuanganDashboardScreen(args: args),
          );
        }

        // [INVOICE DASHBOARD]
        if (settings.name == '/invoice' && args is InvoiceArguments) {
          return MaterialPageRoute(
            settings: settings,
            builder: (context) => InvoiceDashboardScreen(args: args),
          );
        }

        // [INVOICE CREATE FORM]
        if (settings.name == '/invoice_create' && args is InvoiceArguments) {
          return MaterialPageRoute(
            settings: settings,
            builder: (context) => InvoiceScreen(args: args),
          );
        }

        // [RIWAYAT PEMBAYARAN]
        if (settings.name == '/riwayat_pembayaran' && args is InvoiceArguments) {
          return MaterialPageRoute(
            settings: settings,
            builder: (context) => RiwayatPembayaranScreen(args: args),
          );
        }

        if (settings.name == '/create_tenant' && args is CreateTenantArguments) {
          return MaterialPageRoute(
            settings: settings,
            builder: (context) => CreateTenantScreen(args: args),
          );
        }

        if (settings.name == '/create_owner' && args is CreateOwnerArguments) {
          return PageRouteBuilder(
            settings: settings,
            pageBuilder: (_, __, ___) => CreateOwnerScreen(args: args, isNewTenantSetup: true),
            transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
          );
        }



        // ============================================================
        // 2. HANDLE ARGUMENTS BERBASIS MAP (Hanya untuk ID)
        // ============================================================
        Map<String, dynamic>? argMap;
        if (args is Map) {
          try {
            argMap = Map<String, dynamic>.from(args);
          } catch (e) {
            if (kDebugMode) print('[Debug] MainRouter: Gagal casting Map args: $e');
          }
        }

        if (argMap != null) {
          final tenantID = argMap['tenantID']?.toString();
          final penggunaID = argMap['penggunaID']?.toString();

          if (tenantID == null) return _errorRoute();

          switch (settings.name) {
          // --- Inventori ---
            case '/bahan_baku_list':
              return MaterialPageRoute(builder: (_) => BahanBakuListScreen(tenantID: tenantID));
            case '/kategori_list':
              return MaterialPageRoute(builder: (_) => KategoriListScreen(tenantID: tenantID));
            case '/produk_list':
              return MaterialPageRoute(builder: (_) => ProdukListScreen(tenantID: tenantID));

          // [PENTING] CASE '/booking_list' DIHAPUS DARI SINI
          // Karena sekarang sudah ditangani di bagian Class Object di atas.

          // --- Akuntansi & POS ---
            case '/akun_kas_list':
            case '/penjualan_list':
            case '/pembelian_list':
              if (penggunaID == null) return _errorRoute();

              if (settings.name == '/akun_kas_list') {
                return MaterialPageRoute(builder: (_) => AkunKasListScreen(tenantID: tenantID, penggunaID: penggunaID));
              }
              if (settings.name == '/penjualan_list') {
                return MaterialPageRoute(builder: (_) => PenjualanListScreen(tenantID: tenantID, penggunaID: penggunaID));
              }
              if (settings.name == '/pembelian_list') {
                return MaterialPageRoute(builder: (_) => PembelianListScreen(tenantID: tenantID, penggunaID: penggunaID));
              }
              break;
          }

        }

        return _errorRoute();
      },
    );
  }

  static Route<dynamic> _errorRoute() {
    return MaterialPageRoute(builder: (_) {
      return Scaffold(
        appBar: AppBar(title: const Text('Error Navigasi')),
        body: const Center(
          child: Text('Terjadi kesalahan saat membuka halaman.\nArgumen mungkin tidak valid.'),
        ),
      );
    });
  }
}