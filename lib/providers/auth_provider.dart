import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/models/user_model.dart';
import 'supabase_provider.dart';

// Auth state stream from Supabase
final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

// Current user profile
final currentUserProfileProvider =
    FutureProvider.autoDispose<UserProfile?>((ref) async {
  // Re-fetch when auth state changes
  ref.watch(authStateProvider);
  return ref.watch(authRepositoryProvider).getCurrentProfile();
});

// Current business
final currentBusinessProvider =
    FutureProvider.autoDispose<Business?>((ref) async {
  final profile = await ref.watch(currentUserProfileProvider.future);
  if (profile == null || profile.businessId == null) return null;
  return ref
      .watch(authRepositoryProvider)
      .getBusinessForUser(profile.id);
});

// Whether the current user is an owner
final isOwnerProvider = Provider.autoDispose<bool>((ref) {
  final profile = ref.watch(currentUserProfileProvider).valueOrNull;
  return profile?.isOwner ?? false;
});

// Auth notifier for login/logout actions
class AuthNotifier extends StateNotifier<AsyncValue<UserProfile?>> {
  final Ref _ref;

  AuthNotifier(this._ref) : super(const AsyncValue.loading()) {
    _init();
  }

  Future<void> _init() async {
    final profile =
        await _ref.read(authRepositoryProvider).getCurrentProfile();
    state = AsyncValue.data(profile);
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(authRepositoryProvider).signIn(
            email: email,
            password: password,
          );
      final profile =
          await _ref.read(authRepositoryProvider).getCurrentProfile();
      state = AsyncValue.data(profile);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(authRepositoryProvider).signUp(
            email: email,
            password: password,
            fullName: fullName,
            role: role,
          );
      final profile =
          await _ref.read(authRepositoryProvider).getCurrentProfile();
      state = AsyncValue.data(profile);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> signOut() async {
    await _ref.read(authRepositoryProvider).signOut();
    state = const AsyncValue.data(null);
  }
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<UserProfile?>>(
  (ref) => AuthNotifier(ref),
);
