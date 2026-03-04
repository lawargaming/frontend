import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
import 'package:gap/gap.dart';

/// Global Navigation Key to handle context-less navigation and dialogs
/// Especially useful for HTTP Interceptors (e.g. 401 Session Expired)
class GlobalNavigator {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  /// Showing an Enterprise-grade Session Expired Dialog
  static void showSessionExpiredDialog() {
    final context = navigatorKey.currentContext;
    if (context == null) return;

    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: "Session Expired",
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        return _buildSessionExpiredDialog(context);
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return Transform.scale(
          scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack).value,
          child: FadeTransition(
            opacity: anim1,
            child: child,
          ),
        );
      },
    );
  }

  static Widget _buildSessionExpiredDialog(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Floating 3D-like Icon
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0F0),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFFD6D6), width: 8),
              ),
              child: const Icon(Icons.lock_clock_rounded, size: 40, color: Color(0xFFD32F2F)),
            ),
            const Gap(24),
            // Title
            Text(
              "Sesi Berakhir",
              style: AppTextStyles.heading1.copyWith(fontSize: 22.0, color: const Color(0xFF1B1B1B),
              ),
              textAlign: TextAlign.center,
            ),
            const Gap(8),
            // Body Description
            Text(
              "Demi keamanan data Anda, sesi telah berakhir karena token kedaluwarsa. Silakan login kembali untuk melanjutkan aktivitas.",
              style: AppTextStyles.bodyLarge.copyWith(fontSize: 14.0, color: const Color(0xFF6B7280), // Neutral Gray
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const Gap(32),
            // Action Button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () {
                  // Navigate to Root (Login Screen) and clear all history
                  Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B1B1B),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  "Login Kembali",
                  style: AppTextStyles.w600_16.copyWith(fontSize: 16.0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
