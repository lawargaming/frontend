import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:produk_coba_coba/services/auth_service.dart';
import 'package:produk_coba_coba/src/core/constants/permission_constants.dart';
import 'package:produk_coba_coba/src/core/models/akun.dart';
import 'package:produk_coba_coba/src/core/models/pengguna.dart';
import 'package:produk_coba_coba/src/core/utils/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

// --- STATE CLASS ---
class AuthState {
  final Akun? user;          // Device/Owner Account
  final Pengguna? activeStaff; // Currently pin-locked user
  final bool isLoading;
  final String? error;
  final bool isAuthenticated; // Device authenticated

  const AuthState({
    this.user,
    this.activeStaff,
    this.isLoading = false,
    this.error,
    this.isAuthenticated = false,
  });

  AuthState copyWith({
    Akun? user,
    Pengguna? activeStaff,
    bool? isLoading,
    String? error,
    bool? isAuthenticated,
  }) {
    return AuthState(
      user: user ?? this.user,
      activeStaff: activeStaff ?? this.activeStaff,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    );
  }
}

// --- PROVIDER DEFINITION ---
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(AuthService(), PermissionService());
});

// --- NOTIFIER CLASS ---
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _authService;
  final PermissionService _permissionService;

  AuthNotifier(this._authService, this._permissionService) : super(const AuthState());

  /// Cek Permission (Helper Utama)
  bool can(String permissionCode) {
    // 1. Prioritas 1: Active Staff (PIN Login)
    if (state.activeStaff != null) {
      // Owner/Superadmin Staff
      final role = state.activeStaff!.roleName.toLowerCase();
      if (role == 'owner' || role == 'superadmin') return true;
      
      return state.activeStaff!.grantedPermissions.contains(permissionCode);
    }
    
    // 2. Prioritas 2: Device Owner (Master Account)
    if (state.user != null) {
      final role = state.user!.role.toLowerCase();
      if (role == 'owner' || role == 'admin') return true;
      // Jika akun biasa, cek permissionnya
      return state.user!.permissions.contains(permissionCode);
    }
    
    return false;
  }

  /// Init: Cek sesi login yang tersimpan
  Future<void> initialize() async {
    state = state.copyWith(isLoading: true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      
      if (token != null) {
        final user = await _authService.getProfile();
        
        // [TODO] Jika ada mekanisme sesi staff yang persist, load di sini
        // Saat ini asumsi: Jika reload app, staff harus PIN ulang (keamanan).
        // Jadi activeStaff dibiarkan null, user harus lewat PinLockScreen lagi.
        
        state = state.copyWith(
          user: user,
          isAuthenticated: true,
          isLoading: false
        );
      } else {
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      Log.e('AuthProvider', 'Session restore failed', error: e);
      state = state.copyWith(isLoading: false, error: e.toString());
      await logout();
    }
  }

  /// Login Device (Owner/Admin)
  Future<void> login(String email, String password, String deviceId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = await _authService.login(email, password, deviceId);
      // Owner biasanya full access, tapi kita map juga jika ada
      // Note: Akun model permissions populated manually if needed
      
      state = state.copyWith(
        user: user,
        isAuthenticated: true,
        isLoading: false
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  /// Login Staff (PIN) - Dipanggil dari PinLockScreen
  Future<void> loginStaff(Pengguna staff) async {
    // 1. Map Permissions ID -> Names
    final permissionMap = await _permissionService.getSavedMap();
    final List<String> mappedNames = [];
    
    // Staff.permissions berisi ID (dari backend)
    for (var id in staff.permissions) {
      if (permissionMap.containsKey(id)) {
        mappedNames.add(permissionMap[id]!);
      } else {
        // Fallback: Jika ID tidak ada di map, kita bisa log
        Log.w('AuthProvider', 'Unknown permission ID: $id');
      }
    }
    
    // Update staff object dengan permission names
    staff.grantedPermissions.clear();
    staff.grantedPermissions.addAll(mappedNames);
    
    Log.i('AuthProvider', 'Staff ${staff.nama} logged in. Permissions: ${mappedNames.length}');

    // 2. Update State
    state = state.copyWith(activeStaff: staff);
  }

  /// Logout Full
  Future<void> logout() async {
    await _authService.logout();
    state = const AuthState(); 
  }

  /// Logout Staff (Lock Screen)
  void lockSession() {
    state = state.copyWith(activeStaff: null); // Reset staff, tapi keep device session
  }
}
