import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/models/user_model.dart';
import '../../../di/providers.dart';

// ---------------------------------------------------------------------------
// Navigation result — ViewModel tells View where to go; View just routes.
// ---------------------------------------------------------------------------

enum AuthNavTarget { dashboard, setupBusiness, none }

// ---------------------------------------------------------------------------
// Auth State
// ---------------------------------------------------------------------------

class AuthState {
  final UserProfile? profile;
  final bool isLoading;
  final String? error;
  final AuthNavTarget navTarget;

  const AuthState({
    this.profile,
    this.isLoading = false,
    this.error,
    this.navTarget = AuthNavTarget.none,
  });

  AuthState copyWith({
    UserProfile? profile,
    bool? isLoading,
    String? error,
    AuthNavTarget? navTarget,
    bool clearError = false,
    bool clearProfile = false,
  }) =>
      AuthState(
        profile: clearProfile ? null : (profile ?? this.profile),
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
        navTarget: navTarget ?? this.navTarget,
      );
}

// ---------------------------------------------------------------------------
// Auth ViewModel
// ---------------------------------------------------------------------------

class AuthViewModel extends StateNotifier<AuthState> {
  final Ref _ref;

  AuthViewModel(this._ref) : super(const AuthState()) {
    _init();
  }

  Future<void> _init() async {
    final profile = await _ref.read(authRepositoryProvider).getCurrentProfile();
    state = state.copyWith(
      profile: profile,
      navTarget: profile != null && profile.businessId == null
          ? AuthNavTarget.setupBusiness
          : AuthNavTarget.none,
    );
  }

  /// Returns the current session user, or null if signed out.
  User? get currentUser => _ref.read(authRepositoryProvider).currentUser;

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, navTarget: AuthNavTarget.none);
    try {
      await _ref.read(authRepositoryProvider).signIn(
            email: email,
            password: password,
          );
      final profile = await _ref.read(authRepositoryProvider).getCurrentProfile();
      state = state.copyWith(
        isLoading: false,
        profile: profile,
        navTarget: profile?.businessId != null
            ? AuthNavTarget.dashboard
            : AuthNavTarget.setupBusiness,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _message(e));
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? inviteCode,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, navTarget: AuthNavTarget.none);
    try {
      await _ref.read(authRepositoryProvider).signUp(
            email: email,
            password: password,
            fullName: fullName,
            role: role,
          );
      var profile = await _ref.read(authRepositoryProvider).getCurrentProfile();
      if (profile == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'Please confirm your email then sign in to continue.',
        );
        return;
      }
      // Link the new cashier account to the business via invite code.
      if (inviteCode != null && inviteCode.isNotEmpty) {
        await _ref.read(authRepositoryProvider).acceptInvitation(inviteCode);
        profile = await _ref.read(authRepositoryProvider).getCurrentProfile();
      }
      state = state.copyWith(
        isLoading: false,
        profile: profile,
        navTarget: profile?.businessId != null
            ? AuthNavTarget.dashboard
            : role == 'owner'
                ? AuthNavTarget.setupBusiness
                : AuthNavTarget.dashboard,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _message(e));
    }
  }

  Future<void> createBusiness({
    required String name,
    required int lowStockThreshold,
    required String currency,
  }) async {
    if (state.profile == null) {
      state = state.copyWith(error: 'Session expired. Please sign in again.');
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true, navTarget: AuthNavTarget.none);
    try {
      await _ref.read(authRepositoryProvider).createBusiness(
            name: name,
            lowStockThreshold: lowStockThreshold,
            currency: currency,
          );
      final updated = await _ref.read(authRepositoryProvider).getCurrentProfile();
      state = state.copyWith(
        isLoading: false,
        profile: updated,
        navTarget: AuthNavTarget.dashboard,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _message(e));
    }
  }

  Future<void> signOut() async {
    await _ref.read(authRepositoryProvider).signOut();
    state = const AuthState();
  }

  void clearNavTarget() {
    state = state.copyWith(navTarget: AuthNavTarget.none);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  String _message(Object e) =>
      e is AuthException ? e.message : e.toString();
}

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final authViewModelProvider =
    StateNotifierProvider<AuthViewModel, AuthState>(
  (ref) => AuthViewModel(ref),
);

/// Convenience derived providers consumed by multiple screens/widgets.
final currentUserProfileProvider = Provider.autoDispose<UserProfile?>((ref) {
  return ref.watch(authViewModelProvider).profile;
});

final currentBusinessProvider =
    FutureProvider.autoDispose<Business?>((ref) async {
  final profile = ref.watch(currentUserProfileProvider);
  if (profile?.businessId == null) return null;
  return ref.watch(authRepositoryProvider).getBusinessForUser(profile!.id);
});

final isOwnerProvider = Provider.autoDispose<bool>((ref) {
  return ref.watch(currentUserProfileProvider)?.isOwner ?? false;
});

final authStateStreamProvider = StreamProvider<AuthState>((ref) async* {
  yield ref.watch(authViewModelProvider);
});
