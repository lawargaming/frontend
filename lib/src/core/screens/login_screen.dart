// [TIMPA FILE: lib/src/core/screens/login_screen.dart]

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:google_fonts/google_fonts.dart';

// Services
import 'package:produk_coba_coba/services/auth_service.dart';
import 'package:produk_coba_coba/services/core_service.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';

// Models
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';

// Arguments
import 'create_owner_screen.dart';
import 'create_tenant_screen.dart';
import 'pin_lock_screen.dart';

class _DeviceDetails {
  final String id;
  final String model;
  _DeviceDetails(this.id, this.model);
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  bool _isPasswordVisible = false;
  String _loadingMessage = 'Processing...';

  final AuthService _authService = AuthService();
  final CoreService _coreService = CoreService();

  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      _emailController.text = 'nordu@gmail.com';
      _passwordController.text = '123123';
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // --- LOGIC SECTION ---

  Future<_DeviceDetails> _getDeviceDetails() async {
    final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    try {
      if (kIsWeb) {
        final info = await deviceInfo.webBrowserInfo;
        return _DeviceDetails(info.userAgent ?? 'web_unknown', info.browserName.name);
      } else if (Platform.isAndroid) {
        final info = await deviceInfo.androidInfo;
        return _DeviceDetails(info.id, '${info.brand} ${info.model}');
      } else if (Platform.isIOS) {
        final info = await deviceInfo.iosInfo;
        return _DeviceDetails(info.identifierForVendor ?? 'ios_unknown', info.model);
      }
      return _DeviceDetails('unknown_id', 'Generic Device');
    } catch (e) {
      Log.e('Login', 'Error getting device info', error: e);
      // Fallback ID agar login tidak macet hanya karena device info gagal
      return _DeviceDetails('fallback_device_id', 'Unknown Device');
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    // Bersihkan snackbar lama jika ada
    ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _loadingMessage = 'Mengamankan koneksi...';
    });

    try {
      // 1. Get Device Info
      final device = await _getDeviceDetails();
      Log.i('Login', 'Attempting login. Device: ${device.model}, ID: ${device.id}');

      // 2. Auth API Call
      // Logika: Jika ini gagal, berarti masalah ada di AuthService parsing JSON
      setState(() => _loadingMessage = 'Verifikasi kredensial...');

      final Akun profile;
      try {
        profile = await _authService.login(
            _emailController.text.trim(),
            _passwordController.text,
            device.id
        );
        Log.s('Login', 'Auth Success. User: ${profile.email}, Role: ${profile.role}, TenantID: ${profile.tenantID}');
      } catch (e) {
        // Tangkap error spesifik dari service (misal parsing error atau 401)
        Log.e('Login', 'AuthService.login Failed', error: e);
        throw Exception(e.toString().replaceAll("Exception:", "").trim());
      }

      if (!mounted) return;

      // 3. Admin Check
      if (profile.role == 'admin') {
        Log.s('Login', 'Admin login detected');
        Navigator.of(context).pushReplacementNamed('/admin_dashboard');
        return;
      }

      // 4. Tenant Check
      if (profile.tenantID == null || profile.tenantID!.isEmpty) {
        Log.i('Login', 'No tenant found, redirecting to CreateTenant');
        Navigator.of(context).pushReplacementNamed(
          '/create_tenant',
          arguments: CreateTenantArguments(profile: profile),
        );
        return;
      }

      // 5. Fetch Tenant Data
      setState(() => _loadingMessage = 'Menyiapkan toko...');
      Tenant? tenant;

      try {
        tenant = await _coreService.getTenantById(profile.tenantID!);
      } catch (e) {
        Log.e('Login', 'Fetch Tenant Failed', error: e);
        throw Exception('Gagal mengambil data toko: $e');
      }

      if (tenant == null) {
        Log.e('Login', 'Tenant ID exists in Profile but Tenant Data is NULL');
        throw Exception('Data Toko tidak ditemukan di database.');
      }

      if (tenant.status != 'aktif') {
        throw Exception('Toko ini sedang dinonaktifkan.');
      }

      // 6. Fetch Users for PIN Entry
      final allUsers = await _coreService.getPenggunaForTenant(tenant.id);

      if (!mounted) return;

      if (allUsers.isEmpty) {
        Log.i('Login', 'No users found for tenant, redirecting to CreateOwner');
        Navigator.of(context).pushReplacementNamed(
          '/create_owner',
          arguments: CreateOwnerArguments(profile: profile, tenant: tenant),
        );
      } else {
        Log.s('Login', 'Navigating to PIN Lock Screen');
        Navigator.of(context).pushReplacementNamed(
          '/pin_lock',
          arguments: PinLockArguments(
            profile: profile,
            tenant: tenant,
            penggunaList: allUsers,
          ),
        );
      }

    } catch (e) {
      Log.e('Login', 'CRITICAL LOGIN FAILURE', error: e);
      String cleanError = e.toString().replaceAll("Exception:", "").trim();

      // Pesan error lebih ramah jika terjadi masalah mapping data
      if (cleanError.contains("type 'Null' is not a subtype of type")) {
        cleanError = "Terjadi kesalahan format data dari server (Mapping Error).";
      }

      _showError(cleanError);

      // Jangan logout paksa jika hanya error koneksi, tapi logout jika error data
      if (!cleanError.contains("SocketException")) {
        await _authService.logout();
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- UI SECTION ---

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- Header ---
                    Icon(Icons.business_center_rounded, size: 64, color: theme.colorScheme.primary),
                    const SizedBox(height: 24),
                    Text(
                      'Selamat Datang',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      'Masuk untuk mengelola bisnis Anda',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 40),

                    // --- Inputs ---
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: const Icon(Icons.email_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: !_isPasswordVisible,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _handleLogin(),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outlined),
                        suffixIcon: IconButton(
                          icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? 'Password diperlukan' : null,
                    ),

                    const SizedBox(height: 32),

                    // --- Action Button ---
                    if (_isLoading)
                      Column(
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          Text(
                            _loadingMessage,
                            style: theme.textTheme.bodySmall,
                          )
                        ],
                      )
                    else
                      ElevatedButton(
                        onPressed: _handleLogin,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          'MASUK SEKARANG',
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16),
                        ),
                      ),

                    const SizedBox(height: 24),

                    // Footer
                    Center(
                      child: Text(
                        'Versi 1.0.0 (Enterprise Build)',
                        style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}