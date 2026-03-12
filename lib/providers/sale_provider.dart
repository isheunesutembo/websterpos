import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/sale_model.dart';
import '../data/models/product_model.dart';
import 'supabase_provider.dart';
import 'auth_provider.dart';

// Cart state
class CartState {
  final List<CartItem> items;
  final String paymentMethod;
  final double extraDiscount;
  final bool isProcessing;
  final String? error;

  const CartState({
    this.items = const [],
    this.paymentMethod = 'cash',
    this.extraDiscount = 0.0,
    this.isProcessing = false,
    this.error,
  });

  double get subtotal =>
      items.fold(0.0, (sum, item) => sum + item.product.price * item.quantity);

  double get totalItemDiscounts =>
      items.fold(0.0, (sum, item) => sum + item.discount);

  double get totalDiscount => totalItemDiscounts + extraDiscount;

  double get total => subtotal - totalDiscount;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  CartState copyWith({
    List<CartItem>? items,
    String? paymentMethod,
    double? extraDiscount,
    bool? isProcessing,
    String? error,
    bool clearError = false,
  }) =>
      CartState(
        items: items ?? this.items,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        extraDiscount: extraDiscount ?? this.extraDiscount,
        isProcessing: isProcessing ?? this.isProcessing,
        error: clearError ? null : (error ?? this.error),
      );
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(const CartState());

  void addProduct(ProductModel product) {
    final existingIndex =
        state.items.indexWhere((i) => i.product.id == product.id);
    if (existingIndex >= 0) {
      final updated = List<CartItem>.from(state.items);
      updated[existingIndex] = updated[existingIndex].copyWith(
        quantity: updated[existingIndex].quantity + 1,
      );
      state = state.copyWith(items: updated);
    } else {
      state = state.copyWith(
        items: [...state.items, CartItem(product: product, quantity: 1)],
      );
    }
  }

  void removeProduct(String productId) {
    state = state.copyWith(
      items: state.items.where((i) => i.product.id != productId).toList(),
    );
  }

  void updateQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeProduct(productId);
      return;
    }
    final updated = state.items.map((item) {
      if (item.product.id == productId) {
        return item.copyWith(quantity: quantity);
      }
      return item;
    }).toList();
    state = state.copyWith(items: updated);
  }

  void setItemDiscount(String productId, double discount) {
    final updated = state.items.map((item) {
      if (item.product.id == productId) {
        return item.copyWith(discount: discount);
      }
      return item;
    }).toList();
    state = state.copyWith(items: updated);
  }

  void setPaymentMethod(String method) {
    state = state.copyWith(paymentMethod: method);
  }

  void setExtraDiscount(double discount) {
    state = state.copyWith(extraDiscount: discount);
  }

  void clearCart() {
    state = const CartState();
  }

  void setError(String? error) {
    if (error == null) {
      state = state.copyWith(clearError: true);
    } else {
      state = state.copyWith(error: error);
    }
  }

  void setProcessing(bool value) {
    state = state.copyWith(isProcessing: value);
  }
}

final cartProvider =
    StateNotifierProvider<CartNotifier, CartState>((ref) => CartNotifier());

// Sales history state
class SalesHistoryNotifier extends StateNotifier<AsyncValue<List<SaleModel>>> {
  final Ref _ref;

  SalesHistoryNotifier(this._ref) : super(const AsyncValue.loading()) {
    loadSales();
  }

  Future<void> loadSales({DateTime? from, DateTime? to}) async {
    final profile = await _ref.read(currentUserProfileProvider.future);
    if (profile?.businessId == null) return;

    state = const AsyncValue.loading();
    try {
      final sales = await _ref.read(saleRepositoryProvider).getSales(
            businessId: profile!.businessId!,
            from: from,
            to: to,
          );
      state = AsyncValue.data(sales);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<SaleModel?> completeSale({
    required String businessId,
    required String cashierId,
    required List<CartItem> cartItems,
    required String paymentMethod,
    double extraDiscount = 0.0,
    String? notes,
  }) async {
    try {
      final sale = await _ref.read(saleRepositoryProvider).createSale(
            businessId: businessId,
            cashierId: cashierId,
            cartItems: cartItems,
            paymentMethod: paymentMethod,
            extraDiscount: extraDiscount,
            notes: notes,
          );

      // Prepend to history
      final current = state.valueOrNull ?? [];
      state = AsyncValue.data([sale, ...current]);
      return sale;
    } catch (e) {
      return null;
    }
  }
}

final salesHistoryProvider =
    StateNotifierProvider<SalesHistoryNotifier, AsyncValue<List<SaleModel>>>(
  (ref) => SalesHistoryNotifier(ref),
);

// Daily summary
final dailySummaryProvider =
    FutureProvider.autoDispose<Map<String, double>>((ref) async {
  final profile = await ref.watch(currentUserProfileProvider.future);
  if (profile?.businessId == null) return {};
  return ref
      .watch(saleRepositoryProvider)
      .getDailySummary(profile!.businessId!);
});
