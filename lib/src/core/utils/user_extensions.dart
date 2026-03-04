import 'package:produk_coba_coba/src/core/models/pengguna.dart';

// Extension ini "menempelkan" kemampuan baru pada object Pengguna Anda
extension UserAccessLogic on Pengguna {

  // 1. Cek apakah user ini Owner (Case Insensitive & Safe)
  bool get isOwner {
    // Safety: Handle jika roleName null
    final rName = roleName?.trim().toLowerCase() ?? '';
    return rName == 'owner' || rName == 'superadmin';
  }

  // 2. Fungsi Utama Pengecekan Akses (The Gatekeeper)
  bool can(String permissionCode) {
    // ATURAN 1: Jika Owner, BEBAS AKSES (Bypass semua permission)
    if (isOwner) return true;

    // ATURAN 2: Jika Staff, cek permission list (Mapped Names)
    // Menggunakan '?? []' agar jika null dianggap list kosong (TIDAK CRASH)
    final userPerms = grantedPermissions;

    // ATURAN 3: Cek keberadaan kode permission
    return userPerms.contains(permissionCode);
  }

  // 3. Helper untuk menampilkan Nama Role dengan aman
  String get roleDisplay {
    return roleName ?? 'Staff';
  }
}