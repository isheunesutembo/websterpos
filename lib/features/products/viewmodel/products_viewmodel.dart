import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/user_model.dart';
import '../../../di/providers.dart';
import '../../auth/viewmodel/auth_viewmodel.dart';

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

class ProductsState {
  final List<ProductModel> products;
  final bool isLoading;
  final String? error;
  final String searchQuery;
  final String? selectedCategory;

  /// Result of the last save (add/edit) — null until an operation completes.
  final bool? saveSuccess;

  const ProductsState({
    this.products = const [],
    this.isLoading = false,
    this.error,
    this.searchQuery = '',
    this.selectedCategory,
    this.saveSuccess,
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

  List<String> get categories => products
      .map((p) => p.category)
      .whereType<String>()
      .toSet()
      .toList()
    ..sort();

  ProductsState copyWith({
    List<ProductModel>? products,
    bool? isLoading,
    String? error,
    String? searchQuery,
    String? selectedCategory,
    bool? saveSuccess,
    bool clearError = false,
    bool clearCategory = false,
    bool clearSaveSuccess = false,
  }) =>
      ProductsState(
        products: products ?? this.products,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
        searchQuery: searchQuery ?? this.searchQuery,
        selectedCategory:
            clearCategory ? null : (selectedCategory ?? this.selectedCategory),
        saveSuccess: clearSaveSuccess ? null : (saveSuccess ?? this.saveSuccess),
      );
}

// ---------------------------------------------------------------------------
// ViewModel
// ---------------------------------------------------------------------------

class ProductsViewModel extends StateNotifier<ProductsState> {
  final Ref _ref;

  ProductsViewModel(this._ref) : super(const ProductsState()) {
    // Listen for profile/businessId becoming available (handles async auth init
    // and the race between ProductsViewModel creation and AuthViewModel._init())
    _ref.listen<UserProfile?>(
      currentUserProfileProvider,
      (previous, next) {
        if (next?.businessId != null &&
            previous?.businessId != next?.businessId) {
          loadProducts();
        }
      },
      fireImmediately: true,
    );
  }

  Future<void> loadProducts() async {
    final profile = _ref.read(currentUserProfileProvider);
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

  /// Looks up a product by barcode for the current business.
  Future<ProductModel?> findByBarcode(String barcode) async {
    final profile = _ref.read(currentUserProfileProvider);
    if (profile?.businessId == null) return null;
    return _ref.read(productRepositoryProvider).getProductByBarcode(
          businessId: profile!.businessId!,
          barcode: barcode,
        );
  }

  /// Creates or updates a product from form field values.
  Future<void> saveProduct({
    ProductModel? existing,
    required String businessId,
    required String name,
    required double price,
    required double costPrice,
    String? barcode,
    String? description,
    String? category,
    int initialQuantity = 0,
  }) async {
    state = state.copyWith(
        isLoading: true, clearError: true, clearSaveSuccess: true);
    try {
      if (existing != null) {
        final updated = existing.copyWith(
          name: name,
          barcode: barcode?.isEmpty == true ? null : barcode,
          description: description?.isEmpty == true ? null : description,
          price: price,
          costPrice: costPrice,
          category: category?.isEmpty == true ? null : category,
        );
        final result =
            await _ref.read(productRepositoryProvider).updateProduct(updated);
        state = state.copyWith(
          products:
              state.products.map((p) => p.id == result.id ? result : p).toList(),
          isLoading: false,
          saveSuccess: true,
        );
      } else {
        final newProduct = ProductModel(
          id: const Uuid().v4(),
          businessId: businessId,
          name: name,
          barcode: barcode?.isEmpty == true ? null : barcode,
          description: description?.isEmpty == true ? null : description,
          price: price,
          costPrice: costPrice,
          category: category?.isEmpty == true ? null : category,
          isActive: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          quantity: initialQuantity,
        );
        final created =
            await _ref.read(productRepositoryProvider).addProduct(newProduct);
        state = state.copyWith(
          products: [created, ...state.products],
          isLoading: false,
          saveSuccess: true,
        );
      }
    } catch (e) {
      state =
          state.copyWith(isLoading: false, error: e.toString(), saveSuccess: false);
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

  void setSearchQuery(String query) =>
      state = state.copyWith(searchQuery: query);

  void setCategory(String? category) => state = state.copyWith(
        selectedCategory: category,
        clearCategory: category == null,
      );

  void clearSaveSuccess() =>
      state = state.copyWith(clearSaveSuccess: true);
}

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final productsViewModelProvider =
    StateNotifierProvider<ProductsViewModel, ProductsState>(
  (ref) => ProductsViewModel(ref),
);

final productCategoriesProvider = Provider<List<String>>((ref) {
  return ref.watch(productsViewModelProvider).categories;
});
