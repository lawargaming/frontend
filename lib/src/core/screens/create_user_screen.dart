import 'package:flutter/material.dart';
import 'package:produk_coba_coba/services/auth_service.dart';
import 'package:flutter/services.dart';

class CreateUserScreen extends StatefulWidget {
  const CreateUserScreen({super.key});

  @override
  State<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends State<CreateUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _maxTotalDevicesController = TextEditingController();

  double _maxPrimaryDevices = 1.0;
  bool _isLoading = false;

  final AuthService _dataService = AuthService();

  @override
  void initState() {
    super.initState();
    // Atur nilai default untuk form
    _maxTotalDevicesController.text = '1';
  }

  Future<void> _saveUser() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      final maxTotal = int.tryParse(_maxTotalDevicesController.text) ?? 1;

      try {
        await _dataService.register(
          _usernameController.text,
          _emailController.text,
          _passwordController.text,
          _maxPrimaryDevices.toInt(),
          maxTotal,
        );

        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User berhasil dibuat!'), backgroundColor: Colors.green),
          );
          Navigator.of(context).pop();
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);

          // [PERBAIKAN] Ambil pesan error yang bersih
          String message = e.toString();

          // Hapus prefix "AuthException:" atau "Exception:" jika ada
          if (message.startsWith("AuthException:")) {
            message = message.replaceAll("AuthException:", "").trim();
          } else if (message.startsWith("Exception:")) {
            message = message.replaceAll("Exception:", "").trim();
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message), // Pesan sekarang harusnya "Email sudah digunakan"
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _maxTotalDevicesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Create New User'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) =>
                value!.isEmpty ? 'Please enter a username' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) =>
                value!.isEmpty || !value.contains('@') ? 'Enter a valid email' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(
                  labelText: 'Initial Password',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                obscureText: true,
                validator: (value) =>
                value!.isEmpty ? 'Please enter a password' : null,
              ),
              const SizedBox(height: 24),

              // --- SLIDER MAX PRIMARY ---
              Text('Max Primary Devices: ${_maxPrimaryDevices.toInt()}'),
              Slider(
                value: _maxPrimaryDevices,
                min: 1,
                max: 3,
                divisions: 2,
                label: _maxPrimaryDevices.toInt().toString(),
                onChanged: (value) {
                  setState(() {
                    _maxPrimaryDevices = value;
                  });
                  _formKey.currentState?.validate();
                },
              ),
              const SizedBox(height: 16),

              // --- TEXTFORMFIELD MAX TOTAL ---
              TextFormField(
                controller: _maxTotalDevicesController,
                decoration: const InputDecoration(
                  labelText: 'Max Total Devices',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.devices_other_outlined),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Cannot be empty';
                  }
                  final n = int.tryParse(value);
                  if (n == null) {
                    return 'Invalid number';
                  }
                  if (n < 1) {
                    return 'Must be at least 1';
                  }
                  if (n < _maxPrimaryDevices.toInt()) {
                    return 'Total must be >= Primary (${_maxPrimaryDevices.toInt()})';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 32),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveUser,
                  child: const Text('Save User'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}