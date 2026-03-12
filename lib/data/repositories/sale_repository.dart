import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/sale_model.dart';

class SaleRepository {
  final SupabaseClient _client;

  SaleRepository(this._client);

  Future<SaleModel> createSale({
    required String businessId,
    required String cashierId,
    required List<CartItem> cartItems,
    required String paymentMethod,
    double extraDiscount = 0.0,
    String? notes,
  }) async {
    final subtotal = cartItems.fold<double>(
      0.0,
      (sum, item) => sum + item.product.price * item.quantity,
    );
    final itemDiscounts = cartItems.fold<double>(
      0.0,
      (sum, item) => sum + item.discount,
    );
    final totalDiscount = itemDiscounts + extraDiscount;
    final total = subtotal - totalDiscount;

    // Insert sale
    final saleResult = await _client.from('sales').insert({
      'business_id': businessId,
      'cashier_id': cashierId,
      'subtotal': subtotal,
      'discount': totalDiscount,
      'total': total,
      'payment_method': paymentMethod,
      'notes': notes,
    }).select().single();

    final saleId = saleResult['id'] as String;

    // Insert sale items
    final saleItemsData = cartItems.map((item) {
      final itemSubtotal =
          item.product.price * item.quantity - item.discount;
      return {
        'sale_id': saleId,
        'product_id': item.product.id,
        'product_name': item.product.name,
        'quantity': item.quantity,
        'unit_price': item.product.price,
        'discount': item.discount,
        'subtotal': itemSubtotal,
      };
    }).toList();

    await _client.from('sale_items').insert(saleItemsData);

    return SaleModel.fromJson(saleResult);
  }

  Future<List<SaleModel>> getSales({
    required String businessId,
    DateTime? from,
    DateTime? to,
    String? cashierId,
  }) async {
    var query = _client
        .from('sales')
        .select('*, profiles(full_name), sale_items(*)')
        .eq('business_id', businessId);

    if (from != null) {
      query = query.gte('created_at', from.toIso8601String());
    }
    if (to != null) {
      query = query.lte('created_at', to.toIso8601String());
    }
    if (cashierId != null) {
      query = query.eq('cashier_id', cashierId);
    }

    final response =
        await query.order('created_at', ascending: false);

    return (response as List)
        .map((e) => SaleModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SaleModel> getSaleById(String saleId) async {
    final response = await _client
        .from('sales')
        .select('*, profiles(full_name), sale_items(*)')
        .eq('id', saleId)
        .single();

    return SaleModel.fromJson(response);
  }

  Future<Map<String, double>> getDailySummary(String businessId) async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);

    final response = await _client
        .from('sales')
        .select('total, subtotal, discount')
        .eq('business_id', businessId)
        .gte('created_at', startOfDay.toIso8601String());

    double totalRevenue = 0;
    double totalDiscount = 0;
    int count = 0;

    for (final row in response as List) {
      totalRevenue += (row['total'] as num).toDouble();
      totalDiscount += (row['discount'] as num).toDouble();
      count++;
    }

    return {
      'total_revenue': totalRevenue,
      'total_discount': totalDiscount,
      'transaction_count': count.toDouble(),
    };
  }
}
