import 'package:flutter/material.dart';
import 'package:produk_coba_coba/services/api_service.dart'; // Tambah ini
import 'package:flutter/services.dart'; // Import ini untuk input formatter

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

  final ApiService _dataService = ApiService(); // Dengan ini

  @override
  void initState() {
    super.initState();
    // Atur nilai default untuk form
    _maxTotalDevicesController.text = '1';
  }

  Future<void> _saveUser() async {
    // Validasi form dulu
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      // Ambil nilai dari controller
      final maxTotal = int.tryParse(_maxTotalDevicesController.text) ?? 1;

      final success = await _dataService.createNewUser(
        _usernameController.text,
        _emailController.text,
        _passwordController.text,
        _maxPrimaryDevices.toInt(),
        maxTotal, // Gunakan nilai dari textfield
      );

      setState(() => _isLoading = false);

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('User created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to create user. Email might already exist.'),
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
    _maxTotalDevicesController.dispose(); // Jangan lupa dispose
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                  // Memicu validasi ulang pada form field total devices
                  // agar user tahu jika nilai total < primary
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
                // Hanya izinkan input angka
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
                  // Validasi bahwa total >= primary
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