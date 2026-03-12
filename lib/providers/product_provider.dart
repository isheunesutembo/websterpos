import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/product_model.dart';
import 'supabase_provider.dart';
import 'auth_provider.dart';

class ProductsState {
  final List<ProductModel> products;
  final bool isLoading;
  final String? error;
  final String searchQuery;
  final String? selectedCategory;

  const ProductsState({
    this.products = const [],
    this.isLoading = false,
    this.error,
    this.searchQuery = '',
    this.selectedCategory,
  });

  List<ProductModel> get filteredProducts {
    var result = products;
    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      result = result.where((p) {
        return p.name.toLowerCase().contains(q) ||
            (p.barcode?.contains(q) ?? false) ||
            (p.category?.toLowerCase().contains(q) ?? false);
      }).toList();
    }
    if (selectedCategory != null) {
      result =
          result.where((p) => p.category == selectedCategory).toList();
    }
    return result;
  }

  ProductsState copyWith({
    List<ProductModel>? products,
    bool? isLoading,
    String? error,
    String? searchQuery,
    String? selectedCategory,
    bool clearError = false,
    bool clearCategory = false,
  }) =>
      ProductsState(
        products: products ?? this.products,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
        searchQuery: searchQuery ?? this.searchQuery,
        selectedCategory:
            clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      );
}

class ProductsNotifier extends StateNotifier<ProductsState> {
  final Ref _ref;

  ProductsNotifier(this._ref) : super(const ProductsState()) {
    loadProducts();
  }

  Future<void> loadProducts() async {
    final profile =
        await _ref.read(currentUserProfileProvider.future);
    if (profile?.businessId == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final products = await _ref
          .read(productRepositoryProvider)
          .getProducts(profile!.businessId!);
      state = state.copyWith(products: products, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<ProductModel?> findByBarcode(String barcode) async {
    final profile =
        await _ref.read(currentUserProfileProvider.future);
    if (profile?.businessId == null) return null;

    return _ref.read(productRepositoryProvider).getProductByBarcode(
          businessId: profile!.businessId!,
          barcode: barcode,
        );
  }

  Future<void> addProduct(ProductModel product) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final created =
          await _ref.read(productRepositoryProvider).addProduct(product);
      state = state.copyWith(
        products: [created, ...state.products],
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> updateProduct(ProductModel product) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final updated =
          await _ref.read(productRepositoryProvider).updateProduct(product);
      state = state.copyWith(
        products: state.products
            .map((p) => p.id == updated.id ? updated : p)
            .toList(),
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> deleteProduct(String productId) async {
    try {
      await _ref.read(productRepositoryProvider).deleteProduct(productId);
      state = state.copyWith(
        products: state.products.where((p) => p.id != productId).toList(),
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setCategory(String? category) {
    state = state.copyWith(
      selectedCategory: category,
      clearCategory: category == null,
    );
  }
}

final productsProvider =
    StateNotifierProvider<ProductsNotifier, ProductsState>(
  (ref) => ProductsNotifier(ref),
);

// Available categories derived from products
final productCategoriesProvider = Provider<List<String>>((ref) {
  final products = ref.watch(productsProvider).products;
  return products
      .map((p) => p.category)
      .whereType<String>()
      .toSet()
      .toList()
    ..sort();
});
