import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/permission_model.dart';
import '../../../data/models/user_model.dart';
import '../../../di/providers.dart';
import '../../auth/viewmodel/auth_viewmodel.dart';

// ---------------------------------------------------------------------------
// Permission check providers (consumed by all features)
// ---------------------------------------------------------------------------

final currentPermissionsProvider =
    FutureProvider.autoDispose<CashierPermissions?>((ref) async {
  final profile = ref.watch(currentUserProfileProvider);
  if (profile == null || profile.isOwner || profile.businessId == null) {
    return null;
  }
  return ref.watch(permissionRepositoryProvider).getPermissionsForCashier(
        businessId: profile.businessId!,
        cashierId: profile.id,
      );
});

final canAddProductsProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(isOwnerProvider)) return true;
  return ref.watch(currentPermissionsProvider).valueOrNull?.canAddProducts ??
      false;
});

final canEditProductsProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(isOwnerProvider)) return true;
  return ref.watch(currentPermissionsProvider).valueOrNull?.canEditProducts ??
      false;
});

final canDeleteProductsProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(isOwnerProvider)) return true;
  return ref
          .watch(currentPermissionsProvider)
          .valueOrNull
          ?.canDeleteProducts ??
      false;
});

final canViewReportsProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(isOwnerProvider)) return true;
  return ref.watch(currentPermissionsProvider).valueOrNull?.canViewReports ??
      false;
});

final canApplyDiscountsProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(isOwnerProvider)) return true;
  return ref
          .watch(currentPermissionsProvider)
          .valueOrNull
          ?.canApplyDiscounts ??
      false;
});

final canManageInventoryProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(isOwnerProvider)) return true;
  return ref
          .watch(currentPermissionsProvider)
          .valueOrNull
          ?.canManageInventory ??
      false;
});

// ---------------------------------------------------------------------------
// Manage cashiers state
// ---------------------------------------------------------------------------

class ManageCashiersState {
  final List<UserProfile> cashiers;
  final bool isLoading;
  final String? error;
  final bool addSuccess;

  const ManageCashiersState({
    this.cashiers = const [],
    this.isLoading = false,
    this.error,
    this.addSuccess = false,
  });

  ManageCashiersState copyWith({
    List<UserProfile>? cashiers,
    bool? isLoading,
    String? error,
    bool? addSuccess,
    bool clearError = false,
  }) =>
      ManageCashiersState(
        cashiers: cashiers ?? this.cashiers,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
        addSuccess: addSuccess ?? this.addSuccess,
      );
}

class ManageCashiersViewModel extends StateNotifier<ManageCashiersState> {
  final Ref _ref;

  ManageCashiersViewModel(this._ref) : super(const ManageCashiersState()) {
    _load();
  }

  Future<void> _load() async {
    final business = await _ref.read(currentBusinessProvider.future);
    if (business == null) return;

    state = state.copyWith(isLoading: true);
    try {
      final cashiers = await _ref
          .read(authRepositoryProvider)
          .getCashiersForBusiness(business.id);
      state = state.copyWith(cashiers: cashiers, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Looks up a cashier by email and links them to the business.
  Future<void> addCashierByEmail(String email) async {
    final business = await _ref.read(currentBusinessProvider.future);
    if (business == null) return;

    state = state.copyWith(isLoading: true, clearError: true, addSuccess: false);
    try {
      final client = _ref.read(supabaseClientProvider);
      final result = await client
          .from('profiles')
          .select()
          .eq('email', email.trim())
          .eq('role', 'cashier')
          .maybeSingle();

      if (result == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'No cashier account found with that email',
        );
        return;
      }

      await _ref.read(authRepositoryProvider).addCashierToBusiness(
            cashierId: result['id'] as String,
            businessId: business.id,
          );

      await _load();
      state = state.copyWith(addSuccess: true);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearAddSuccess() => state = state.copyWith(addSuccess: false);
  void clearError() => state = state.copyWith(clearError: true);
}

final manageCashiersViewModelProvider =
    StateNotifierProvider<ManageCashiersViewModel, ManageCashiersState>(
  (ref) => ManageCashiersViewModel(ref),
);

// ---------------------------------------------------------------------------
// Per-cashier permissions editing ViewModel
// ---------------------------------------------------------------------------

class CashierPermissionsViewModel
    extends StateNotifier<AsyncValue<CashierPermissions?>> {
  final Ref _ref;
  final UserProfile cashier;

  CashierPermissionsViewModel(this._ref, this.cashier)
      : super(const AsyncValue.loading()) {
    _load();
  }

  Future<void> _load() async {
    final profile = _ref.read(currentUserProfileProvider);
    if (profile?.businessId == null) return;

    try {
      final perms = await _ref
          .read(permissionRepositoryProvider)
          .getPermissionsForCashier(
            businessId: profile!.businessId!,
            cashierId: cashier.id,
          );
      state = AsyncValue.data(
        perms ??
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
      case 'can_edit_products':
        updated = current.copyWith(canEditProducts: !current.canEditProducts);
      case 'can_delete_products':
        updated =
            current.copyWith(canDeleteProducts: !current.canDeleteProducts);
      case 'can_view_reports':
        updated = current.copyWith(canViewReports: !current.canViewReports);
      case 'can_apply_discounts':
        updated =
            current.copyWith(canApplyDiscounts: !current.canApplyDiscounts);
      case 'can_manage_inventory':
        updated =
            current.copyWith(canManageInventory: !current.canManageInventory);
      default:
        return;
    }
    state = AsyncValue.data(updated);
    try {
      final saved = await _ref
          .read(permissionRepositoryProvider)
          .upsertPermissions(updated);
      state = AsyncValue.data(saved);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final cashierPermissionsViewModelProvider = StateNotifierProvider.family<
    CashierPermissionsViewModel,
    AsyncValue<CashierPermissions?>,
    UserProfile>(
  (ref, cashier) => CashierPermissionsViewModel(ref, cashier),
);
