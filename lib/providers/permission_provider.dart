import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/permission_model.dart';
import '../data/models/user_model.dart';
import 'supabase_provider.dart';
import 'auth_provider.dart';

// Current cashier's permissions (only relevant if user is cashier)
final currentPermissionsProvider =
    FutureProvider.autoDispose<CashierPermissions?>((ref) async {
  final profile = await ref.watch(currentUserProfileProvider.future);
  if (profile == null || profile.isOwner || profile.businessId == null) {
    return null;
  }

  return ref.watch(permissionRepositoryProvider).getPermissionsForCashier(
        businessId: profile.businessId!,
        cashierId: profile.id,
      );
});

// Check if current user can do specific actions
final canAddProductsProvider = Provider.autoDispose<bool>((ref) {
  final isOwner = ref.watch(isOwnerProvider);
  if (isOwner) return true;
  final permissions = ref.watch(currentPermissionsProvider).valueOrNull;
  return permissions?.canAddProducts ?? false;
});

final canEditProductsProvider = Provider.autoDispose<bool>((ref) {
  final isOwner = ref.watch(isOwnerProvider);
  if (isOwner) return true;
  final permissions = ref.watch(currentPermissionsProvider).valueOrNull;
  return permissions?.canEditProducts ?? false;
});

final canDeleteProductsProvider = Provider.autoDispose<bool>((ref) {
  final isOwner = ref.watch(isOwnerProvider);
  if (isOwner) return true;
  final permissions = ref.watch(currentPermissionsProvider).valueOrNull;
  return permissions?.canDeleteProducts ?? false;
});

final canViewReportsProvider = Provider.autoDispose<bool>((ref) {
  final isOwner = ref.watch(isOwnerProvider);
  if (isOwner) return true;
  final permissions = ref.watch(currentPermissionsProvider).valueOrNull;
  return permissions?.canViewReports ?? false;
});

final canApplyDiscountsProvider = Provider.autoDispose<bool>((ref) {
  final isOwner = ref.watch(isOwnerProvider);
  if (isOwner) return true;
  final permissions = ref.watch(currentPermissionsProvider).valueOrNull;
  return permissions?.canApplyDiscounts ?? false;
});

final canManageInventoryProvider = Provider.autoDispose<bool>((ref) {
  final isOwner = ref.watch(isOwnerProvider);
  if (isOwner) return true;
  final permissions = ref.watch(currentPermissionsProvider).valueOrNull;
  return permissions?.canManageInventory ?? false;
});

// Cashier permissions management (for owner use)
class CashierPermissionsNotifier
    extends StateNotifier<AsyncValue<CashierPermissions?>> {
  final Ref _ref;
  final UserProfile cashier;

  CashierPermissionsNotifier(this._ref, this.cashier)
      : super(const AsyncValue.loading()) {
    _load();
  }

  Future<void> _load() async {
    final profile = await _ref.read(currentUserProfileProvider.future);
    if (profile?.businessId == null) return;

    try {
      final permissions = await _ref
          .read(permissionRepositoryProvider)
          .getPermissionsForCashier(
            businessId: profile!.businessId!,
            cashierId: cashier.id,
          );
      state = AsyncValue.data(
        permissions ??
            CashierPermissions.defaults(
              businessId: profile.businessId!,
              cashierId: cashier.id,
            ),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> toggle(String field) async {
    final current = state.valueOrNull;
    if (current == null) return;

    CashierPermissions updated;
    switch (field) {
      case 'can_add_products':
        updated = current.copyWith(canAddProducts: !current.canAddProducts);
        break;
      case 'can_edit_products':
        updated = current.copyWith(canEditProducts: !current.canEditProducts);
        break;
      case 'can_delete_products':
        updated =
            current.copyWith(canDeleteProducts: !current.canDeleteProducts);
        break;
      case 'can_view_reports':
        updated = current.copyWith(canViewReports: !current.canViewReports);
        break;
      case 'can_apply_discounts':
        updated =
            current.copyWith(canApplyDiscounts: !current.canApplyDiscounts);
        break;
      case 'can_manage_inventory':
        updated =
            current.copyWith(canManageInventory: !current.canManageInventory);
        break;
      default:
        return;
    }

    state = AsyncValue.data(updated);
    await save(updated);
  }

  Future<void> save(CashierPermissions permissions) async {
    try {
      final saved = await _ref
          .read(permissionRepositoryProvider)
          .upsertPermissions(permissions);
      state = AsyncValue.data(saved);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final cashierPermissionsNotifierProvider = StateNotifierProvider.family<
    CashierPermissionsNotifier,
    AsyncValue<CashierPermissions?>,
    UserProfile>(
  (ref, cashier) => CashierPermissionsNotifier(ref, cashier),
);
