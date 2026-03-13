import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// PERMISSION CONSTANTS — Single Source of Truth
///
/// Nama-nama ini HARUS SAMA PERSIS dengan field 'nama' di collection
/// Permission backend (seeds/permissionSeed.js).
///
/// Ketika kamu menambah permission baru di backend seed, tambahkan juga
/// konstanta baru di sini agar bisa digunakan di PermissionGuard / can().
/// ═══════════════════════════════════════════════════════════════════════════
class PermissionConstants {
  PermissionConstants._();

  // ── Manajemen Staff ────────────────────────────────────────────────────────
  /// Dapat menambah, edit, hapus karyawan
  static const String kelolaStaff = 'kelola-staff';

  // ── Manajemen Pelanggan ────────────────────────────────────────────────────
  /// Dapat menambah, edit, hapus pelanggan
  static const String kelolaPelanggan = 'kelola-pelanggan';

  // ── Manajemen Produk ───────────────────────────────────────────────────────
  /// Dapat mengatur menu dan harga
  static const String kelolaProduk = 'kelola-produk';
  /// Dapat mengatur kategori menu
  static const String kelolaKategori = 'kelola-kategori';
  /// Dapat mengatur stok bahan baku
  static const String kelolaBahan = 'kelola-bahan';

  // ── Pengaturan Toko ────────────────────────────────────────────────────────
  /// Dapat mengubah profil toko
  static const String kelolaTenant = 'kelola-tenant';
  /// Dapat menambah, edit, hapus akun kas (kas/bank)
  static const String kelolaAkunKas = 'kelola-akunkas';
  /// Dapat menambah, edit, hapus metode pembayaran
  static const String kelolaMetodePembayaran = 'kelola-metode-pembayaran';
  /// Dapat mencatat penerimaan pembayaran invoice
  static const String kelolaPembayaran = 'kelola-pembayaran';

  // ── Transaksi & Penjualan ─────────────────────────────────────────────────
  /// Dapat melakukan transaksi kasir POS
  static const String aksesPos = 'akses-pos';
  /// Dapat melihat dan mengelola data penjualan / invoice
  static const String kelolaPenjualan = 'kelola-penjualan';

  // ── Akuntansi & Keuangan ──────────────────────────────────────────────────
  /// Dapat melihat omzet dan laporan penjualan
  static const String laporanPenjualan = 'laporan-penjualan';
  /// Dapat mengelola beban operasional
  static const String kelolaBebanOperasional = 'kelola-beban-operasional';

  // ── Booking & Aset ────────────────────────────────────────────────────────
  /// Dapat mengelola sesi booking
  static const String kelolaBooking = 'kelola-booking';
  /// Dapat mengelola aset
  static const String kelolaAset = 'kelola-aset';
}

/// ═══════════════════════════════════════════════════════════════════════════
/// PERMISSION SERVICE — Fetch & Cache ID-to-Name Map dari Backend
/// ═══════════════════════════════════════════════════════════════════════════
class PermissionService extends BaseApiService {
  static const String _storageKey = 'permission_map';

  /// Fetch mapping { permissionID : permissionName } dari /api/permission
  /// dan simpan ke SharedPreferences.
  Future<void> fetchAndSavePermissionMap() async {
    try {
      Log.i('PermissionService', '📡 Fetching permission map from server...');

      final response = await dio.get('/api/permission');
      final List<dynamic> rawList = unwrapData(response.data);

      final Map<String, String> permissionMap = {};
      for (var item in rawList) {
        if (item is Map && item.containsKey('_id') && item.containsKey('nama')) {
          permissionMap[item['_id'].toString()] = item['nama'].toString();
        }
      }

      await _saveMapToStorage(permissionMap);
      Log.s('PermissionService', '✅ Permission map saved. Count: ${permissionMap.length}');
    } catch (e) {
      Log.e('PermissionService', 'Gagal fetch permission map', error: e);
      // Jangan throw — aplikasi tetap jalan, mungkin pakai cache lama
    }
  }

  Future<void> _saveMapToStorage(Map<String, String> map) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(map));
  }

  Future<Map<String, String>> getSavedMap() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(_storageKey);
    if (jsonString == null) return {};
    try {
      final Map<String, dynamic> decoded = jsonDecode(jsonString);
      return decoded.map((key, value) => MapEntry(key, value.toString()));
    } catch (e) {
      Log.e('PermissionService', 'Gagal decode saved map', error: e);
      return {};
    }
  }
}
