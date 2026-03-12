import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class AuthRepository {
  final SupabaseClient _client;

  AuthRepository(this._client);

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<UserProfile?> getCurrentProfile({int retries = 3}) async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    for (int i = 0; i < retries; i++) {
      final response = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (response != null) return UserProfile.fromJson(response);
      if (i < retries - 1) await Future.delayed(const Duration(seconds: 1));
    }
    return null;
  }

  Future<Business?> getBusinessForUser(String userId) async {
    final profile = await _client
        .from('profiles')
        .select('business_id')
        .eq('id', userId)
        .maybeSingle();

    final businessId = profile?['business_id'] as String?;
    if (businessId == null) return null;

    final biz = await _client
        .from('businesses')
        .select()
        .eq('id', businessId)
        .maybeSingle();

    if (biz == null) return null;
    return Business.fromJson(biz);
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
  }) async {
    return await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'role': role,
      },
    );
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<Business> createBusiness({
    required String name,
    int lowStockThreshold = 10,
    String currency = 'USD',
  }) async {
    // Use a server-side RPC so auth.uid() is resolved from the JWT on the
    // server, avoiding any client-side session timing issues with RLS.
    final result = await _client.rpc('create_business_rpc', params: {
      'p_name': name,
      'p_low_stock_threshold': lowStockThreshold,
      'p_currency': currency,
    });

    return Business.fromJson(Map<String, dynamic>.from(result as Map));
  }

  Future<void> updateProfile({
    required String userId,
    String? fullName,
    String? avatarUrl,
  }) async {
    final updates = <String, dynamic>{};
    if (fullName != null) updates['full_name'] = fullName;
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;

    if (updates.isNotEmpty) {
      await _client.from('profiles').update(updates).eq('id', userId);
    }
  }

  Future<List<UserProfile>> getCashiersForBusiness(String businessId) async {
    final response = await _client
        .from('profiles')
        .select()
        .eq('business_id', businessId)
        .eq('role', 'cashier');

    return (response as List)
        .map((e) => UserProfile.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> addCashierToBusiness({
    required String cashierId,
    required String businessId,
  }) async {
    await _client.from('profiles').update({
      'business_id': businessId,
    }).eq('id', cashierId);
  }

  /// Creates an invitation for a cashier and returns the generated invite code.
  Future<String> inviteCashier({
    required String businessId,
    required String email,
  }) async {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random.secure();
    final code =
        List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();

    await _client.from('cashier_invitations').insert({
      'business_id': businessId,
      'email': email,
      'invite_code': code,
      'status': 'pending',
    });

    return code;
  }

  /// Accepts a cashier invitation, linking the signed-in user to the business.
  Future<void> acceptInvitation(String inviteCode) async {
    await _client.rpc('accept_invitation', params: {
      'p_invite_code': inviteCode.toUpperCase().trim(),
    });
  }
}
