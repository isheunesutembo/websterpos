import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../data/models/inventory_model.dart';
import '../../../data/models/user_model.dart';
import '../../../di/providers.dart';
import '../../../main.dart';
import '../../auth/viewmodel/auth_viewmodel.dart';

// ---------------------------------------------------------------------------
// State  (search is managed here, not in the View)
// ---------------------------------------------------------------------------

class InventoryState {
  final List<InventoryModel> items;
  final List<InventoryAlert> unresolvedAlerts;
  final bool isLoading;
  final String? error;
  final String searchQuery;

  const InventoryState({
    this.items = const [],
    this.unresolvedAlerts = const [],
    this.isLoading = false,
    this.error,
    this.searchQuery = '',
  });

  List<InventoryModel> filteredItems(int businessThreshold) {
    var result = items;
    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      result = result.where((i) {
        return (i.productName?.toLowerCase().contains(q) ?? false) ||
            (i.productBarcode?.contains(q) ?? false) ||
            (i.productCategory?.toLowerCase().contains(q) ?? false);
      }).toList();
    }
    return result;
  }

  List<InventoryModel> lowStockItems(int businessThreshold) =>
      items.where((i) => i.isLowStock(businessThreshold)).toList();

  List<InventoryModel> filteredLowStockItems(int businessThreshold) =>
      filteredItems(businessThreshold)
          .where((i) => i.isLowStock(businessThreshold))
          .toList();

  InventoryState copyWith({
    List<InventoryModel>? items,
    List<InventoryAlert>? unresolvedAlerts,
    bool? isLoading,
    String? error,
    String? searchQuery,
    bool clearError = false,
  }) =>
      InventoryState(
        items: items ?? this.items,
        unresolvedAlerts: unresolvedAlerts ?? this.unresolvedAlerts,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
        searchQuery: searchQuery ?? this.searchQuery,
      );
}

// ---------------------------------------------------------------------------
// ViewModel
// ---------------------------------------------------------------------------

class InventoryViewModel extends StateNotifier<InventoryState> {
  final Ref _ref;

  InventoryViewModel(this._ref) : super(const InventoryState()) {
    _ref.listen<UserProfile?>(
      currentUserProfileProvider,
      (previous, next) {
        if (next?.businessId != null &&
            previous?.businessId != next?.businessId) {
          load();
        }
      },
      fireImmediately: true,
    );
  }

  Future<void> load() async {
    final profile = _ref.read(currentUserProfileProvider);
    if (profile?.businessId == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = _ref.read(inventoryRepositoryProvider);
      final items = await repo.getInventory(profile!.businessId!);
      final alerts = await repo.getUnresolvedAlerts(profile.businessId!);

      state = state.copyWith(
          items: items, unresolvedAlerts: alerts, isLoading: false);

      for (final alert in alerts) {
        _sendLowStockNotification(alert);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearchQuery(String query) =>
      state = state.copyWith(searchQuery: query);

  Future<void> updateQuantity({
    required String productId,
    required int quantity,
    int? threshold,
  }) async {
    try {
      await _ref.read(inventoryRepositoryProvider).updateQuantity(
            productId: productId,
            quantity: quantity,
            lowStockThreshold: threshold,
          );
      await load();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> addStock({
    required String productId,
    required int addedQuantity,
  }) async {
    try {
      await _ref.read(inventoryRepositoryProvider).addStock(
            productId: productId,
            addedQuantity: addedQuantity,
          );
      await load();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> resolveAlert(String alertId) async {
    try {
      await _ref.read(inventoryRepositoryProvider).resolveAlert(alertId);
      state = state.copyWith(
        unresolvedAlerts:
            state.unresolvedAlerts.where((a) => a.id != alertId).toList(),
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  void _sendLowStockNotification(InventoryAlert alert) {
    const androidDetails = AndroidNotificationDetails(
      'low_stock_channel',
      'Low Stock Alerts',
      channelDescription: 'Notifications for low inventory levels',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails();
    const details =
        NotificationDetails(android: androidDetails, iOS: iosDetails);

    notificationsPlugin.show(
      alert.hashCode,
      'Low Stock Alert',
      '${alert.productName ?? 'A product'} is running low (${alert.currentQuantity} left)',
      details,
    );
  }
}

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final inventoryViewModelProvider =
    StateNotifierProvider<InventoryViewModel, InventoryState>(
  (ref) => InventoryViewModel(ref),
);

final alertCountProvider = Provider<int>((ref) {
  return ref.watch(inventoryViewModelProvider).unresolvedAlerts.length;
});
