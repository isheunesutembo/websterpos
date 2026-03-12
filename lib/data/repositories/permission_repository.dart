import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/permission_model.dart';

class PermissionRepository {
  final SupabaseClient _client;

  PermissionRepository(this._client);

  Future<CashierPermissions?> getPermissionsForCashier({
    required String businessId,
    required String cashierId,
  }) async {
    final response = await _client
        .from('cashier_permissions')
        .select()
        .eq('business_id', businessId)
        .eq('cashier_id', cashierId)
        .maybeSingle();

    if (response == null) return null;
    return CashierPermissions.fromJson(response);
  }

  Future<CashierPermissions> upsertPermissions(
      CashierPermissions permissions) async {
    final result = await _client
        .from('cashier_permissions')
        .upsert(permissions.toUpsertJson(),
            onConflict: 'business_id,cashier_id')
        .select()
        .single();

    return CashierPermissions.fromJson(result);
  }
}
