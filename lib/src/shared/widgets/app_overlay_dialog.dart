import 'package:flutter/material.dart';
import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';

/// Widget dialog error/sukses yang reusable untuk seluruh aplikasi.
/// Tampil di TENGAH layar, di atas semua dialog lain.
///
/// Cara pakai:
/// ```dart
/// AppOverlayDialog.showError(context, title: "Gagal", message: "Jam sudah terisi");
/// AppOverlayDialog.showSuccess(context, message: "Booking berhasil!");
/// ```
class AppOverlayDialog {
  // === ERROR ===
  static Future<void> showError(
    BuildContext context, {
    String title = "Terjadi Kesalahan",
    required String message,
    String buttonText = "Mengerti",
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => _DialogContent(
        icon: Icons.error_outline_rounded,
        iconColor: const Color(0xFFEF4444),
        iconBgColor: const Color(0xFFFEE2E2),
        title: title,
        message: message,
        buttonText: buttonText,
        buttonColor: const Color(0xFFEF4444),
        onPressed: () => Navigator.pop(ctx),
      ),
    );
  }

  // === WARNING ===
  static Future<void> showWarning(
    BuildContext context, {
    String title = "Perhatian",
    required String message,
    String buttonText = "OK",
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => _DialogContent(
        icon: Icons.warning_amber_rounded,
        iconColor: const Color(0xFFF59E0B),
        iconBgColor: const Color(0xFFFEF3C7),
        title: title,
        message: message,
        buttonText: buttonText,
        buttonColor: const Color(0xFFF59E0B),
        onPressed: () => Navigator.pop(ctx),
      ),
    );
  }

  // === SUCCESS ===
  static Future<void> showSuccess(
    BuildContext context, {
    String title = "Berhasil",
    required String message,
    String buttonText = "OK",
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => _DialogContent(
        icon: Icons.check_circle_outline_rounded,
        iconColor: const Color(0xFF10B981),
        iconBgColor: const Color(0xFFD1FAE5),
        title: title,
        message: message,
        buttonText: buttonText,
        buttonColor: const Color(0xFF10B981),
        onPressed: () => Navigator.pop(ctx),
      ),
    );
  }

  // === CONFIRM (dengan 2 tombol) ===
  static Future<bool> showConfirm(
    BuildContext context, {
    String title = "Konfirmasi",
    required String message,
    String confirmText = "Ya",
    String cancelText = "Batal",
    Color confirmColor = const Color(0xFFEF4444),
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => _DialogContent(
        icon: Icons.help_outline_rounded,
        iconColor: const Color(0xFF6366F1),
        iconBgColor: const Color(0xFFE0E7FF),
        title: title,
        message: message,
        buttonText: confirmText,
        buttonColor: confirmColor,
        cancelText: cancelText,
        onPressed: () => Navigator.pop(ctx, true),
        onCancel: () => Navigator.pop(ctx, false),
      ),
    );
    return result ?? false;
  }
}

class _DialogContent extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String message;
  final String buttonText;
  final Color buttonColor;
  final String? cancelText;
  final VoidCallback onPressed;
  final VoidCallback? onCancel;

  const _DialogContent({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.message,
    required this.buttonText,
    required this.buttonColor,
    required this.onPressed,
    this.cancelText,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 40),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 32),
            ),
            const SizedBox(height: 16),

            // Title
            Text(
              title,
              style: AppTextStyles.heading2.copyWith(fontSize: 18, color: const Color(0xFF1B254B)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),

            // Message
            Text(
              message,
              style: AppTextStyles.bodyLarge.copyWith(fontSize: 14, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Buttons
            if (cancelText != null)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onCancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey[700],
                        side: BorderSide(color: Colors.grey[300]!),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(cancelText!),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onPressed,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: buttonColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(confirmText),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: buttonColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(buttonText),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String get confirmText => buttonText;
}
