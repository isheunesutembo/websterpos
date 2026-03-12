import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/inventory_model.dart';

class InventoryRepository {
  final SupabaseClient _client;

  InventoryRepository(this._client);

  Future<List<InventoryModel>> getInventory(String businessId) async {
    final response = await _client
        .from('inventory')
        .select('*, products(name, barcode, category, price)')
        .eq('business_id', businessId)
        .order('updated_at', ascending: false);

    return (response as List)
        .map((e) => InventoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<InventoryModel?> getInventoryForProduct(String productId) async {
    final response = await _client
        .from('inventory')
        .select('*, products(name, barcode, category, price)')
        .eq('product_id', productId)
        .maybeSingle();

    if (response == null) return null;
    return InventoryModel.fromJson(response);
  }

  Future<void> updateQuantity({
    required String productId,
    required int quantity,
    int? lowStockThreshold,
  }) async {
    final updates = <String, dynamic>{
      'quantity': quantity,
    };
    if (lowStockThreshold != null) {
      updates['low_stock_threshold'] = lowStockThreshold;
    }

    await _client
        .from('inventory')
        .update(updates)
        .eq('product_id', productId);
  }

  Future<void> addStock({
    required String productId,
    required int addedQuantity,
  }) async {
    // Use Supabase RPC or manual increment
    final current = await _client
        .from('inventory')
        .select('quantity')
        .eq('product_id', productId)
        .single();

    final currentQty = current['quantity'] as int;

    await _client
        .from('inventory')
        .update({'quantity': currentQty + addedQuantity})
        .eq('product_id', productId);
  }

  Future<List<InventoryAlert>> getUnresolvedAlerts(String businessId) async {
    final response = await _client
        .from('inventory_alerts')
        .select('*, products(name)')
        .eq('business_id', businessId)
        .eq('is_resolved', false)
        .order('created_at', ascending: false);

    return (response as List)
        .map((e) => InventoryAlert.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> resolveAlert(String alertId) async {
    await _client.from('inventory_alerts').update({
      'is_resolved': true,
      'resolved_at': DateTime.now().toIso8601String(),
    }).eq('id', alertId);
  }

  Stream<List<InventoryAlert>> watchAlerts(String businessId) {
    return _client
        .from('inventory_alerts')
        .stream(primaryKey: ['id'])
        .eq('business_id', businessId)
        .map((list) => list
            .where((e) => e['is_resolved'] == false)
            .map((e) => InventoryAlert.fromJson(e))
            .toList());
  }
}
