import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product_model.dart';

class ProductRepository {
  final SupabaseClient _client;

  ProductRepository(this._client);

  Future<List<ProductModel>> getProducts(String businessId) async {
    final response = await _client
        .from('products')
        .select('*, inventory(quantity)')
        .eq('business_id', businessId)
        .eq('is_active', true)
        .order('name');

    return (response as List)
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ProductModel?> getProductByBarcode({
    required String businessId,
    required String barcode,
  }) async {
    final response = await _client
        .from('products')
        .select('*, inventory(quantity)')
        .eq('business_id', businessId)
        .eq('barcode', barcode)
        .eq('is_active', true)
        .limit(1);

    final list = response as List;
    if (list.isEmpty) return null;
    return ProductModel.fromJson(list.first as Map<String, dynamic>);
  }

  Future<ProductModel> addProduct(ProductModel product) async {
    final result = await _client
        .from('products')
        .insert(product.toInsertJson())
        .select('*, inventory(quantity)')
        .single();

    final productId = result['id'] as String;

    // Update initial stock quantity (trigger creates row at 0; upsert ensures
    // the quantity is written even if the UPDATE would be blocked by RLS)
    if ((product.quantity ?? 0) > 0) {
      await _client.from('inventory').upsert(
        {
          'product_id': productId,
          'business_id': product.businessId,
          'quantity': product.quantity,
        },
        onConflict: 'product_id',
      );
    }

    // Re-fetch so the returned model reflects the updated quantity
    final updated = await _client
        .from('products')
        .select('*, inventory(quantity)')
        .eq('id', productId)
        .single();

    return ProductModel.fromJson(updated);
  }

  Future<ProductModel> updateProduct(ProductModel product) async {
    final result = await _client
        .from('products')
        .update({
          'name': product.name,
          'barcode': product.barcode,
          'description': product.description,
          'price': product.price,
          'cost_price': product.costPrice,
          'category': product.category,
          'image_url': product.imageUrl,
          'is_active': product.isActive,
        })
        .eq('id', product.id)
        .select('*, inventory(quantity)')
        .single();

    return ProductModel.fromJson(result);
  }

  Future<void> deleteProduct(String productId) async {
    await _client
        .from('products')
        .update({'is_active': false})
        .eq('id', productId);
  }

  Future<List<String>> getCategories(String businessId) async {
    final response = await _client
        .from('products')
        .select('category')
        .eq('business_id', businessId)
        .eq('is_active', true)
        .not('category', 'is', null);

    final categories = (response as List)
        .map((e) => e['category'] as String)
        .toSet()
        .toList()
      ..sort();

    return categories;
  }
}
