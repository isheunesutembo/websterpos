import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/sale_model.dart';
import '../../../di/providers.dart';
import '../../auth/viewmodel/auth_viewmodel.dart';
import '../../inventory/viewmodel/inventory_viewmodel.dart';
import 'sales_history_viewmodel.dart';

// ---------------------------------------------------------------------------
// Scan result — ViewModel communicates outcome to View without BuildContext.
// ---------------------------------------------------------------------------

enum ScanStatus { added, notFound, outOfStock }

class ScanResult {
  final ScanStatus status;
  final ProductModel? product;

  const ScanResult({required this.status, this.product});
}

// ---------------------------------------------------------------------------
// Cart State
// ---------------------------------------------------------------------------

class CartState {
  final List<CartItem> items;
  final String paymentMethod;
  final double extraDiscount;
  final bool isProcessing;
  final String? error;
  final SaleModel? completedSale;

  const CartState({
    this.items = const [],
    this.paymentMethod = 'cash',
    this.extraDiscount = 0.0,
    this.isProcessing = false,
    this.error,
    this.completedSale,
  });

  double get subtotal =>
      items.fold(0.0, (s, i) => s + i.product.price * i.quantity);

  double get totalItemDiscounts =>
      items.fold(0.0, (s, i) => s + i.discount);

  double get totalDiscount => totalItemDiscounts + extraDiscount;

  double get total => subtotal - totalDiscount;

  int get itemCount => items.fold(0, (s, i) => s + i.quantity);

  CartState copyWith({
    List<CartItem>? items,
    String? paymentMethod,
    double? extraDiscount,
    bool? isProcessing,
    String? error,
    SaleModel? completedSale,
    bool clearError = false,
    bool clearSale = false,
  }) =>
      CartState(
        items: items ?? this.items,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        extraDiscount: extraDiscount ?? this.extraDiscount,
        isProcessing: isProcessing ?? this.isProcessing,
        error: clearError ? null : (error ?? this.error),
        completedSale:
            clearSale ? null : (completedSale ?? this.completedSale),
      );
}

// ---------------------------------------------------------------------------
// Cart ViewModel
// ---------------------------------------------------------------------------

class CartViewModel extends StateNotifier<CartState> {
  final Ref _ref;

  CartViewModel(this._ref) : super(const CartState());

  // --------------- Barcode scanning ----------------------------------------

  /// Resolves a barcode to a product and adds it to cart if valid.
  /// Returns a ScanResult the View can react to (show snackbar, etc.).
  Future<ScanResult> scanBarcode(String barcode) async {
    final profile = _ref.read(currentUserProfileProvider);
    if (profile?.businessId == null) {
      return const ScanResult(status: ScanStatus.notFound);
    }

    final product = await _ref.read(productRepositoryProvider).getProductByBarcode(
          businessId: profile!.businessId!,
          barcode: barcode,
        );

    if (product == null) return const ScanResult(status: ScanStatus.notFound);

    if ((product.quantity ?? 0) <= 0) {
      return ScanResult(status: ScanStatus.outOfStock, product: product);
    }

    addProduct(product);
    return ScanResult(status: ScanStatus.added, product: product);
  }

  // --------------- Cart operations -----------------------------------------

  void addProduct(ProductModel product) {
    final idx = state.items.indexWhere((i) => i.product.id == product.id);
    if (idx >= 0) {
      final updated = List<CartItem>.from(state.items);
      updated[idx] = updated[idx].copyWith(quantity: updated[idx].quantity + 1);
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
    state = state.copyWith(
      items: state.items.map((i) {
        return i.product.id == productId ? i.copyWith(quantity: quantity) : i;
      }).toList(),
    );
  }

  void setItemDiscount(String productId, double discount) {
    state = state.copyWith(
      items: state.items.map((i) {
        return i.product.id == productId ? i.copyWith(discount: discount) : i;
      }).toList(),
    );
  }

  void setPaymentMethod(String method) =>
      state = state.copyWith(paymentMethod: method);

  void setExtraDiscount(double discount) =>
      state = state.copyWith(extraDiscount: discount);

  void clearCart() => state = const CartState();

  // --------------- Complete sale -------------------------------------------

  /// Creates the sale record, deducts inventory via DB trigger, refreshes
  /// inventory state. Returns the completed SaleModel on success, null on failure.
  Future<SaleModel?> completeSale({String? notes}) async {
    if (state.items.isEmpty) return null;

    final profile = _ref.read(currentUserProfileProvider);
    final business = await _ref.read(currentBusinessProvider.future);

    if (profile == null || business == null) return null;

    state = state.copyWith(isProcessing: true, clearError: true);
    try {
      final sale = await _ref.read(saleRepositoryProvider).createSale(
            businessId: business.id,
            cashierId: profile.id,
            cartItems: state.items,
            paymentMethod: state.paymentMethod,
            extraDiscount: state.extraDiscount,
            notes: notes,
          );

      // Notify sales history to prepend this sale
      _ref.read(salesHistoryViewModelProvider.notifier).prependSale(sale);

      // Refresh inventory after deduction
      _ref.read(inventoryViewModelProvider.notifier).load();

      state = state.copyWith(
        isProcessing: false,
        completedSale: sale,
      );
      clearCart();
      return sale;
    } catch (e) {
      state = state.copyWith(isProcessing: false, error: e.toString());
      return null;
    }
  }

  void clearCompletedSale() => state = state.copyWith(clearSale: true);
  void clearError() => state = state.copyWith(clearError: true);
}

// ---------------------------------------------------------------------------
// Provider
// ---------------------------------------------------------------------------

final cartViewModelProvider =
    StateNotifierProvider<CartViewModel, CartState>(
  (ref) => CartViewModel(ref),
);
