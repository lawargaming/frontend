import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// =============================================================================
// [PERF] CENTRALIZED TEXT STYLES — AppTextStyles
// ---------
// Semua TextStyle GoogleFonts di-cache sebagai `static final` di kelas ini.
// Setiap screen cukup `import` file ini dan pakai `AppTextStyles.xxx`.
//
// MANFAAT:
// - Alokasi objek TextStyle hanya terjadi 1x saat class di-load.
// - Scroll performance naik drastis karena Flutter tidak perlu membuat
//   objek baru setiap frame rebuild (60x/detik).
// - Konsistensi desain terjaga di seluruh aplikasi.
//
// CARA PAKAI:
//   import 'package:produk_coba_coba/src/core/utils/app_text_styles.dart';
//   Text("Hello", style: AppTextStyles.heading1);
//
// JIKA PERLU VARIASI (misal warna berbeda):
//   Text("Hi", style: AppTextStyles.heading1.copyWith(color: Colors.red));
// =============================================================================

class AppTextStyles {
  AppTextStyles._(); // Prevent instantiation

  // ═══════════════════════════════════════════════════════════════════════════
  // POPPINS
  // ═══════════════════════════════════════════════════════════════════════════

  // --- Headings ---
  static final heading1 = GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87, letterSpacing: -0.5);
  static final heading2 = GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87, letterSpacing: -0.5);
  static final heading3 = GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF2D2D2D));
  static final heading4 = GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.black87);
  static final heading5 = GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600);
  static final heading6 = GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600);

  // --- Body ---
  static final bodyLarge = GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500);
  static final bodyMedium = GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w500);
  static final bodySmall = GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w400);
  static final bodyTiny = GoogleFonts.poppins(fontSize: 11, color: Colors.grey);

  // --- Semibold / W600 ---
  static final w600_16 = GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600);
  static final w600_15 = GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600);
  static final w600_14 = GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600);
  static final w600_13 = GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600);
  static final w600_12 = GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600);
  static final w600_11 = GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600);

  // --- Bold ---
  static final bold16 = GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold);
  static final bold14 = GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold);
  static final bold13 = GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87);
  static final bold12 = GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold);
  static final bold11 = GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.bold);
  static final bold10 = GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold);
  static final bold9 = GoogleFonts.poppins(fontSize: 9, fontWeight: FontWeight.bold);

  // --- Caption / Label ---
  static final caption = GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black45, letterSpacing: 1.0);
  static final sectionHeader = GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.black54);

  // --- Poppins with specific colors (frequently used) ---
  static final poppinsWhite16w600 = GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600);
  static final poppinsWhite28Bold = GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: -0.5);
  static final poppinsWhite70_15 = GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white70);
  static final poppinsWhite30_11 = GoogleFonts.poppins(color: Colors.white30, fontSize: 11);
  static final poppinsGrey11 = GoogleFonts.poppins(fontSize: 11, color: Colors.grey);
  static final poppinsGrey54_11 = GoogleFonts.poppins(fontSize: 11, color: Colors.black54);

  // ═══════════════════════════════════════════════════════════════════════════
  // DM SANS
  // ═══════════════════════════════════════════════════════════════════════════

  static final dmSans24Bold = GoogleFonts.dmSans(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF2D2D2D));
  static final dmSans22Bold = GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF2D2D2D));
  static final dmSans18Bold = GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF2D2D2D));
  static final dmSans16w600 = GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w600);
  static final dmSans15w600 = GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black87);
  static final dmSans15w500 = GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.grey[700]);
  static final dmSans14 = GoogleFonts.dmSans(fontSize: 14);
  static final dmSans14w500 = GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w500);
  static final dmSans14Color = GoogleFonts.dmSans(fontSize: 14, color: const Color(0xFF2D2D2D));
  static final dmSans13w600 = GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600);
  static final dmSans13w600Grey = GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey[600]);
  static final dmSans13w600Header = GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF6B7280));
  static final dmSans13 = GoogleFonts.dmSans(fontSize: 13);
  static final dmSans12w600 = GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w600);
  static final dmSans11w600Grey = GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey[600]);
  static final dmSans11Grey = GoogleFonts.dmSans(fontSize: 11, color: Colors.grey[500]);
  static final dmSans10w600 = GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w600);
  static final dmSans9Grey = GoogleFonts.dmSans(fontSize: 9, color: Colors.grey[500]);
  static final dmSansBold = GoogleFonts.dmSans(fontWeight: FontWeight.bold);
  static final dmSansW600 = GoogleFonts.dmSans(fontWeight: FontWeight.w600);
  static final dmSansW600Grey = GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: Colors.grey[700]);

  // ═══════════════════════════════════════════════════════════════════════════
  // INTER
  // ═══════════════════════════════════════════════════════════════════════════

  static final inter42w300White = GoogleFonts.inter(fontSize: 42, fontWeight: FontWeight.w300, color: Colors.white, height: 1.0);
  static final inter22BoldWhite = GoogleFonts.inter(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold);
  static final inter16w800 = GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF2D3436), height: 1.1);
  static final inter13w600 = GoogleFonts.inter(color: const Color(0xFF2D3436), fontWeight: FontWeight.w600, fontSize: 13);
  static final inter12Bold = GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold);
  static final inter12Grey = GoogleFonts.inter(fontSize: 12, color: Colors.grey[500], height: 1.3);
  static final inter11w500Grey = GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.grey[600]);
  static final inter11White54 = GoogleFonts.inter(color: Colors.white54, fontSize: 11);
  static final inter10Bold = GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold);
  static final inter10BoldGrey = GoogleFonts.inter(color: Colors.grey[400], fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1);
  static final inter9BoldWhite38 = GoogleFonts.inter(color: Colors.white38, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.bold);
  static final interBlack87 = GoogleFonts.inter(color: Colors.black87);
  static final inter13Grey400Hint = GoogleFonts.inter(color: Colors.grey[400], fontSize: 13);
}
