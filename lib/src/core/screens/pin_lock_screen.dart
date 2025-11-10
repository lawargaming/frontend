// [HARAP TIMPA SELURUH FILE pin_lock_screen.dart ANDA DENGAN INI]

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // <-- IMPOR BARU UNTUK HAPTIC FEEDBACK
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/tenant.dart';
import 'package:produk_coba_coba/services/api_service.dart';
import 'package:produk_coba_coba/src/core/screens/user_dashboard_screen.dart';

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

class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});
  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  late PinLockArguments _args;
  Pengguna? _selectedPengguna;
  String _pin = '';
  bool _isLoading = false;
  String _errorMessage = '';

  final ApiService _dataService = ApiService();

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

    if (kDebugMode) {
      print('[Debug] PinLockScreen: === BYPASS "DOBRAK PAKSA" AKTIF ===');
    }

    // --- LOGIKA "DOBRAK PAKSA" (SESUAI PERMINTAAN) ---
    await Future.delayed(const Duration(milliseconds: 500));
    const bool success = true; // Langsung anggap benar
    // --- AKHIR LOGIKA "DOBRAK PAKSA" ---

    if (!mounted) return;

    if (success) {
      if (kDebugMode) print('[Debug] PinLockScreen: PIN Benar (Bypass). Navigasi ke /user_dashboard');
      Navigator.pop(context); // Tutup modal
      Navigator.of(context).pushReplacementNamed(
        '/user_dashboard',
        arguments: UserDashboardArguments(
          profile: _args.profile,
          tenant: _args.tenant,
          pengguna: _selectedPengguna!,
        ),
      );
    } else {
      if (kDebugMode) print('[Debug] PinLockScreen: PIN Salah.');
      HapticFeedback.vibrate(); // Getar kuat untuk error
      setModalState(() {
        _isLoading = false;
        _errorMessage = 'PIN Salah';
        _pin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Tentukan jumlah kolom grid berdasarkan lebar layar
    final double screenWidth = MediaQuery.of(context).size.width;
    final int crossAxisCount = (screenWidth > 600) ? 4 : 3; // 4 kolom di tablet, 3 di HP

    return Scaffold(
      appBar: AppBar(
        title: Text(_args.tenant.namaToko),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0), // Padding disesuaikan
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                  child: Text(
                    _args.profile.username.isNotEmpty
                        ? _args.profile.username[0].toUpperCase()
                        : 'A',
                    style: theme.textTheme.headlineLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Pilih Pengguna',
                  style: theme.textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  'Sentuh nama Anda untuk memasukkan PIN',
                  textAlign: TextAlign.center, // Pastikan center
                  style: theme.textTheme.titleMedium
                      ?.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                // --- PERBAIKAN: Aspek Rasio Disesuaikan ---
                // Dibuat sedikit lebih tinggi (0.85) agar konten muat
                childAspectRatio: 0.85,
              ),
              itemCount: _args.penggunaList.length,
              itemBuilder: (context, index) {
                final pengguna = _args.penggunaList[index];
                return InkWell(
                  onTap: () => _onPenggunaTap(pengguna),
                  borderRadius: BorderRadius.circular(16),
                  child: Card(
                    elevation: 2,
                    shadowColor: theme.colorScheme.primary.withOpacity(0.2),
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      // --- PERBAIKAN: MENGHILANGKAN RenderFlex OVERFLOW ---
                      // Hapus Spacer dan SizedBox(height: 16)
                      // Gunakan mainAxisAlignment untuk menata
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor:
                          theme.colorScheme.primary.withOpacity(0.1),
                          child: Text(
                            pengguna.nama.isNotEmpty
                                ? pengguna.nama[0].toUpperCase()
                                : '?',
                            style: theme.textTheme.headlineSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        // Beri jarak terkontrol
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0), // Padding kecil
                          child: Text(
                            pengguna.nama,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1, // Pastikan tidak 'wrap'
                            style: theme.textTheme.bodyLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          pengguna.role.toUpperCase(),
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: Colors.grey[600]),
                        ),
                      ],
                      // --- AKHIR PERBAIKAN ---
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- UI PIN PAD (Tidak ada perubahan, sudah bagus) ---
  Widget _buildPinPad() {
    final theme = Theme.of(context);
    return StatefulBuilder(
      builder: (context, setModalState) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface, // Warna putih
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom + 16,
                top: 16,
                left: 16,
                right: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Masukkan PIN untuk',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(color: Colors.grey[600]),
                ),
                Text(
                  _selectedPengguna?.nama ?? '',
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(6, (index) {
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _errorMessage.isNotEmpty
                            ? theme.colorScheme.error // Merah saat error
                            : (index < _pin.length
                            ? theme.colorScheme.primary // Terisi
                            : Colors.grey[300]), // Kosong
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 24,
                  child: _isLoading
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : Text(
                    _errorMessage,
                    style: TextStyle(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 16),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.5,
                  ),
                  itemCount: 12,
                  itemBuilder: (context, index) {
                    String label;
                    if (index == 9) {
                      label = 'clear';
                    } else if (index == 10) {
                      label = '0';
                    } else if (index == 11) {
                      label = 'back';
                    } else {
                      label = (index + 1).toString();
                    }
                    return _buildPinButton(label, setModalState);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPinButton(String label, StateSetter setModalState) {
    Widget content;
    final theme = Theme.of(context);
    bool isNumber = (label != 'clear' && label != 'back');

    if (label == 'clear') {
      content =
          Icon(Icons.cancel_outlined, size: 28, color: theme.colorScheme.error);
    } else if (label == 'back') {
      content = Icon(Icons.backspace_outlined,
          size: 26, color: theme.colorScheme.onSurface.withOpacity(0.7));
    } else {
      content = Text(
        label,
        style: theme.textTheme.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w600),
      );
    }

    return Material(
      color: isNumber
          ? Colors.grey.shade100
          : Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          _onPinInput(label, setModalState);
        },
        child: AspectRatio(
          aspectRatio: 1.0,
          child: Center(child: content),
        ),
      ),
    );
  }
}