// [HARAP TIMPA SELURUH FILE pin_lock_screen.dart ANDA DENGAN INI]

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // <-- IMPOR BARU UNTUK HAPTIC FEEDBACK
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/services/core_service.dart';
import 'package:produk_coba_coba/src/core/screens/user_dashboard_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart'; // <-- PERBAIKAN 1: Tambahkan impor
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:produk_coba_coba/src/core/providers/auth_provider.dart';
import 'package:produk_coba_coba/src/core/utils/user_extensions.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';


// (Kelas PinLockArguments Anda tetap sama)
class PinLockArguments {
  final Akun profile;
  final Tenant tenant;
  final List<Pengguna> penggunaList;
  PinLockArguments({
    required this.profile,
    required this.tenant,
    required this.penggunaList,
  });
}

class PinLockScreen extends ConsumerStatefulWidget {
  const PinLockScreen({super.key});
  @override
  ConsumerState<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends ConsumerState<PinLockScreen> {
  late PinLockArguments _args;
  Pengguna? _selectedPengguna;
  String _pin = '';
  bool _isLoading = false;
  String _errorMessage = '';

  final CoreService _dataService = CoreService();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _args = ModalRoute.of(context)!.settings.arguments as PinLockArguments;
  }

  void _onPenggunaTap(Pengguna pengguna) {
    setState(() {
      _selectedPengguna = pengguna;
      _pin = '';
      _errorMessage = '';
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) => _buildPinPad(),
    ).whenComplete(() {
      setState(() {
        _selectedPengguna = null;
        _errorMessage = '';
      });
    });
  }

  void _onPinInput(String val, StateSetter setModalState) async {
    if (_isLoading) return;

    HapticFeedback.lightImpact();
    if (_errorMessage.isNotEmpty) {
      setModalState(() => _errorMessage = '');
    }

    if (val == 'clear') {
      setModalState(() => _pin = '');
      return;
    }
    if (val == 'back') {
      if (_pin.isNotEmpty) {
        setModalState(() => _pin = _pin.substring(0, _pin.length - 1));
      }
      return;
    }
    if (_pin.length < 6) {
      setModalState(() => _pin += val);
      if (_pin.length == 6) {
        _verifyPin(setModalState);
      }
    }
  }

  void _verifyPin(StateSetter setModalState) async {
    setModalState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      bool isValid = false;

      // Pastikan pengguna sudah dipilih dan namanya valid
      if (_selectedPengguna?.nama != null) {

        // [PERBAIKAN] Panggil service dengan parameter NAMA (bukan ID)
        isValid = await _dataService.verifyPenggunaPin(
            _selectedPengguna!.nama, // <-- Kirim Nama
            _pin,
            _args.tenant.id
        );

        // [RIVERPOD INTEGRATION]
        // Simpan session staff ke Provider → map permission IDs ke names
        if (isValid) {
           await ref.read(authProvider.notifier).loginStaff(_selectedPengguna!);
           Log.s('PinLock', 'Staff "${_selectedPengguna!.nama}" logged in via Riverpod');
        }
      }

      if (!mounted) return;

      if (isValid) {
        // PIN Benar -> Masuk Dashboard
        Navigator.pop(context); // Tutup Modal PIN
        Navigator.of(context).pushReplacementNamed(
          '/user_dashboard',
          arguments: UserDashboardArguments(
            profile: _args.profile,
            tenant: _args.tenant,
            pengguna: _selectedPengguna!,
          ),
        );
      } else {
        // PIN Salah -> Tampilkan Error
        HapticFeedback.heavyImpact();
        setModalState(() {
          _isLoading = false;
          _errorMessage = 'PIN Salah atau Akun tidak ditemukan.';
          _pin = ''; // Reset input PIN
        });
      }
    } catch (e) {
      // Handle Error Jaringan/Lainnya
      if (mounted) {
        setModalState(() {
          _isLoading = false;
          _errorMessage = 'Terjadi kesalahan koneksi.';
          _pin = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(_args.tenant.namaToko, style: AppTextStyles.w600_13.copyWith(color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Logika Kolom Grid
          int crossAxisCount = 2;
          if (constraints.maxWidth > 600) crossAxisCount = 3; // Tablet
          if (constraints.maxWidth > 1000) crossAxisCount = 4; // Web

          return Center(
            child: Container(
              // [PENTING] Batasi lebar maksimal konten.
              // Di Tablet/Web, konten akan tetap di tengah max 800px, tidak melebar penuh.
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                children: [
                  const SizedBox(height: 50),

                  // Logo / Avatar Toko
                  Hero(
                    tag: 'store_avatar',
                    child: CircleAvatar(
                      radius: 45,
                      backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                      child: Text(
                        _args.tenant.namaToko.isNotEmpty ? _args.tenant.namaToko[0].toUpperCase() : 'T',
                        style: AppTextStyles.heading1.copyWith(fontSize: 32.0, color: theme.colorScheme.primary),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Text(
                    "Selamat Datang",
                    style: AppTextStyles.bodyLarge.copyWith(fontSize: 16.0, color: Colors.grey[500]),
                  ),

                  Text(
                    _args.tenant.namaToko,
                    style: AppTextStyles.heading1.copyWith(fontSize: 28.0, color: Colors.black87),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 40),

                  // Grid User
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 20,
                        mainAxisSpacing: 20,
                        childAspectRatio: 0.85, // Sedikit lebih tinggi agar muat teks
                      ),
                      itemCount: _args.penggunaList.length,
                      itemBuilder: (context, index) {
                        return _buildUserCard(_args.penggunaList[index], index);
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
  Widget _buildUserCard(Pengguna pengguna, int index) {
    final theme = Theme.of(context);
    final isSelected = _selectedPengguna?.id == pengguna.id;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      transform: isSelected ? Matrix4.translationValues(0, -5, 0) : Matrix4.identity(), // Efek naik saat dipilih
      child: Card(
        elevation: isSelected ? 8 : 2,
        shadowColor: isSelected ? theme.colorScheme.primary.withOpacity(0.3) : Colors.black12,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: isSelected ? BorderSide(color: theme.colorScheme.primary, width: 2) : BorderSide.none
        ),
        child: InkWell(
          onTap: () => _onPenggunaTap(pengguna),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Avatar
                CircleAvatar(
                  radius: 28,
                  backgroundColor: isSelected ? theme.colorScheme.primary : Colors.grey[100],
                  child: Text(
                    pengguna.nama.isNotEmpty ? pengguna.nama[0].toUpperCase() : '?',
                    style: AppTextStyles.heading1.copyWith(fontSize: 20.0, color: isSelected ? Colors.white : theme.colorScheme.primary),
                  ),
                ),
                const SizedBox(height: 16),

                // Nama (Flexible agar tidak overflow)
                Flexible(
                  child: Text(
                    pengguna.nama,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: isSelected ? theme.colorScheme.primary : Colors.black87
                    ),
                  ),
                ),

                const SizedBox(height: 4),

                // Role (Flexible)
                Flexible(
                  child: Text(
                    pengguna.roleName.toUpperCase(),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyLarge.copyWith(fontSize: 10.0, color: Colors.grey[500], letterSpacing: 1.0),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // [REVISI] Widget Pin Pad yang Responsif & Aman dari Error Overflow
  Widget _buildPinPad() {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    // Logika Lebar:
    // Di HP: Lebar penuh (size.width)
    // Di Tablet: Batasi lebar (misal 450) agar tombol tidak terlalu gepeng
    double pinPadWidth = size.width > 600 ? 450 : size.width;

    // Logika Rasio Tombol:
    // HP (Layar Tinggi): Tombol agak tinggi (1.6)
    // Tablet/Landscape (Layar Pendek): Tombol lebih pipih (2.2)
    double buttonRatio = size.height < 700 ? 2.2 : 1.6;

    return StatefulBuilder(
      builder: (context, setModalState) {
        // Gunakan Align bottomCenter agar menempel di bawah
        return Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: pinPadWidth,
            // Batasi tinggi maksimal agar tidak menutupi seluruh layar
            constraints: BoxConstraints(
              maxHeight: size.height * 0.85,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              // Radius hanya di sudut atas
              borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            ),
            child: SingleChildScrollView(
              child: Padding(
                // Padding bawah disesuaikan dengan safe area (gesture bar HP)
                padding: EdgeInsets.fromLTRB(
                    24,
                    16,
                    24,
                    MediaQuery.of(context).padding.bottom + 24 // Tambahan padding bawah
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Handle Bar
                    Container(
                      width: 50, height: 5,
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),

                    Text(
                      'Masukkan PIN',
                      style: AppTextStyles.bodyLarge.copyWith(fontSize: 14.0, color: Colors.grey[500]),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _selectedPengguna?.nama ?? '',
                      style: AppTextStyles.heading1.copyWith(fontSize: 20.0, color: Colors.black87),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 30),

                    // Indikator PIN (Dots)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(6, (index) {
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          width: 16, height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _errorMessage.isNotEmpty
                                ? Colors.redAccent
                                : (index < _pin.length ? theme.colorScheme.primary : Colors.grey[200]),
                            border: index < _pin.length ? null : Border.all(color: Colors.grey[300]!),
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 20),

                    // Pesan Error
                    SizedBox(
                      height: 24,
                      child: _isLoading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(
                        _errorMessage,
                        style: AppTextStyles.w600_16.copyWith(fontSize: 12.0, color: Colors.redAccent),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Keypad Grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        childAspectRatio: buttonRatio,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 24,
                      ),
                      itemCount: 12,
                      itemBuilder: (context, index) {
                        String label;
                        if (index == 9) label = 'clear';
                        else if (index == 10) label = '0';
                        else if (index == 11) label = 'back';
                        else label = (index + 1).toString();

                        return _buildPinButton(label, setModalState);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // [REVISI] Tombol Keypad yang Lebih Cantik & Modern
  Widget _buildPinButton(String label, StateSetter setModalState) {
    final theme = Theme.of(context);
    Widget content;
    bool isAction = (label == 'clear' || label == 'back');

    if (label == 'clear') {
      // Tombol Clear jadi teks kecil "Lupa?" atau Icon Close
      content = Text("BATAL", style: AppTextStyles.w600_16.copyWith(fontSize: 12.0, color: Colors.grey));
    } else if (label == 'back') {
      content = const Icon(Icons.backspace_rounded, size: 24, color: Colors.black54);
    } else {
      content = Text(
        label,
        style: AppTextStyles.bodyLarge.copyWith(fontSize: 26.0, color: Colors.black87),
      );
    }

    // Jika tombol aksi (bukan angka), hilangkan efek lingkaran
    if (isAction && label == 'clear') {
      return Center(
          child: InkWell(
              onTap: () => Navigator.pop(context), // Tutup modal
              child: Padding(padding: const EdgeInsets.all(8), child: content)
          )
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onPinInput(label, setModalState),
        borderRadius: BorderRadius.circular(100),
        // Efek tekan (Splash)
        splashColor: theme.colorScheme.primary.withOpacity(0.1),
        highlightColor: Colors.grey[100],
        child: Container(
          decoration: isAction
              ? null
              : BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey[200]!), // Border tipis elegan
          ),
          alignment: Alignment.center,
          child: content,
        ),
      ),
    );
  }
}