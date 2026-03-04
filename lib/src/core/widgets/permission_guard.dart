import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:produk_coba_coba/src/core/providers/auth_provider.dart';

class PermissionGuard extends ConsumerWidget {
  final String permission;
  final Widget child;
  final Widget? fallback;

  const PermissionGuard({
    super.key,
    required this.permission,
    required this.child,
    this.fallback,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch Auth Provider to react to login/logout/permission changes
    // Using .select to rebuild only when necessary? 
    // Usually auth state changes are rare, so watch(authProvider) is fine.
    
    // We access the notifier function directly for logic, but we need to watch state to rebuild.
    final authState = ref.watch(authProvider);
    final canAccess = ref.read(authProvider.notifier).can(permission);

    if (canAccess) {
      return child;
    } else {
      return fallback ?? const SizedBox.shrink();
    }
  }
}
