import 'package:flutter/material.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../services/api_service.dart';
import '../models/profile.dart';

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
  String _loadingMessage = 'Logging in...';

  final ApiService _dataService = ApiService(); // Dengan ini

  @override
  void initState() {
    super.initState();
    _emailController.text = 'admin.doe@example.com';
    _passwordController.text = 'password';
  }

  Future<Map<String, String>> _getDeviceInfo() async {
    // ... (kode _getDeviceInfo tetap sama)
    final deviceInfo = DeviceInfoPlugin();
    String deviceId = 'unknown';
    String deviceModel = 'unknown';
    try {
      if (kIsWeb) {
        final webInfo = await deviceInfo.webBrowserInfo;
        deviceId = 'web-${webInfo.vendor ?? ''}-${webInfo.userAgent ?? ''}';
        deviceModel = webInfo.browserName.name;
      } else if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id;
        deviceModel = '${androidInfo.manufacturer} ${androidInfo.model}';
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor ?? 'unknown-ios';
        deviceModel = iosInfo.name;
      }
    } catch (e) {
      print('Failed to get device info: $e');
    }
    return {'deviceId': deviceId, 'deviceModel': deviceModel};
  }

  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _loadingMessage = 'Authenticating...';
      });

      final email = _emailController.text;
      final password = _passwordController.text;
      final Profile? userProfile = await _dataService.login(email, password);

      if (userProfile != null) {
        setState(() => _loadingMessage = 'Getting device info...');
        final deviceInfo = await _getDeviceInfo();

        // PERUBAHAN: deviceModel tidak lagi dikirim
        await _dataService.registerDeviceOnLogin(
          userProfile.uniqueID,
          deviceInfo['deviceId']!,
          // deviceInfo['deviceModel']!, // Hapus argumen ini
        );

        final updatedProfile = await _dataService.getProfileById(userProfile.uniqueID);

        if (mounted) {
          if (updatedProfile!.role == 'admin') {
            Navigator.of(context).pushReplacementNamed('/admin_dashboard');
          } else {
            Navigator.of(context).pushReplacementNamed(
              '/user_dashboard',
              arguments: updatedProfile,
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Login Failed. User not found.'), backgroundColor: Colors.red),
          );
        }
      }
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Unified Authentication'), centerTitle: true),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('User Management Login', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email)),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => v == null || v.isEmpty || !v.contains('@') ? 'Please enter a valid email' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock)),
                  obscureText: true,
                  validator: (v) => v == null || v.isEmpty ? 'Please enter your password' : null,
                ),
                const SizedBox(height: 24),
                _isLoading
                    ? Column(children: [const CircularProgressIndicator(), const SizedBox(height: 8), Text(_loadingMessage)])
                    : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _login,
                          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                          child: const Text('Login'),
                        ),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
