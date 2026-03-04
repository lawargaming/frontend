import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';

class AccessDeniedScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const AccessDeniedScreen({super.key, this.onBack});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Icon / Illustration
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_person_outlined,
                    size: 64,
                    color: Colors.red[400],
                  ),
                ),

                const SizedBox(height: 32),

                // Title
                Text(
                  "Akses Ditolak",
                  style: AppTextStyles.heading1.copyWith(fontSize: 24.0, color: Colors.black87),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 12),

                // Subtitle
                Text(
                  "Anda tidak memiliki izin untuk mengakses halaman ini. Hubungi manajer atau admin jika ini adalah kesalahan.",
                  style: AppTextStyles.bodyLarge.copyWith(fontSize: 14.0, color: Colors.grey[600],
                    height: 1.5),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 48),

                // Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: onBack ?? () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black87,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    label: Text(
                      "Kembali",
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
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
