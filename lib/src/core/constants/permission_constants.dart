import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:produk_coba_coba/services/base_api_service.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// PERMISSION CONSTANTS — Satu Sumber Kebenaran (Single Source of Truth)
///
/// Nama-nama ini HARUS SAMA PERSIS dengan String 'nama' di collection
/// Permission backend (seeds/permissionSeed.js).
///
/// Controller backend mengecek permission pakai string ini:
///   await this._checkPermission(req.pengguna.permissions, "kelola-aset")
/// ═══════════════════════════════════════════════════════════════════════════
class PermissionConstants {
  PermissionConstants._(); // Prevent instantiation

  // ── Manajemen Staff & SDM ──────────────────────────────────────────────
  static const String kelolaStaff = 'kelola-staff';
  static const String kelolaAbsensi = 'kelola-absensi';
  static const String kelolaIzinCuti = 'kelola-izin-cuti';
  static const String kelolaKontrakKompensasi = 'kelola-kontrak-kompensasi';

  // ── Manajemen Produk & Inventori ───────────────────────────────────────
  static const String kelolaProduk = 'kelola-produk';
  static const String kelolaKategori = 'kelola-kategori';
  static const String kelolaBahan = 'kelola-bahan';
  static const String kelolaJurnalStok = 'kelola-jurnal-stok';
  static const String kelolaJurnalTransfer = 'kelola-jurnal-transfer';
  static const String kelolaPembelianStok = 'kelola-pembelian-stok';

  // ── Transaksi & Penjualan ──────────────────────────────────────────────
  static const String aksesPos = 'akses-pos';
  static const String kelolaPenjualan = 'kelola-penjualan';
  static const String kelolaPembayaran = 'kelola-pembayaran';
  static const String kelolaDiskon = 'kelola-diskon';

  // ── Keuangan & Akuntansi ───────────────────────────────────────────────
  static const String kelolaAkunKas = 'kelola-akun-kas';
  static const String kelolaBebanOperasional = 'kelola-beban-operasional';
  static const String kelolaKategoriBeban = 'kelola-kategori-beban';
  static const String laporanPenjualan = 'laporan-penjualan';

  // ── Booking & Aset ─────────────────────────────────────────────────────
  static const String kelolaAset = 'kelola-aset';
  static const String kelolaBooking = 'kelola-booking';

  // ── Pelanggan & Membership ─────────────────────────────────────────────
  static const String kelolaPelanggan = 'kelola-pelanggan';
  static const String kelolaMembership = 'kelola-membership';
  static const String kelolaPaketMembership = 'kelola-paket-membership';

  // ── Pengaturan Toko ────────────────────────────────────────────────────
  static const String kelolaTenant = 'kelola-tenant';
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
