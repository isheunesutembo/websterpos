import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../data/models/inventory_model.dart';
import '../main.dart';
import 'supabase_provider.dart';
import 'auth_provider.dart';

class InventoryState {
  final List<InventoryModel> items;
  final List<InventoryAlert> unresolvedAlerts;
  final bool isLoading;
  final String? error;

  const InventoryState({
    this.items = const [],
    this.unresolvedAlerts = const [],
    this.isLoading = false,
    this.error,
  });

  List<InventoryModel> lowStockItems(int businessThreshold) =>
      items.where((i) => i.isLowStock(businessThreshold)).toList();

  InventoryState copyWith({
    List<InventoryModel>? items,
    List<InventoryAlert>? unresolvedAlerts,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) =>
      InventoryState(
        items: items ?? this.items,
        unresolvedAlerts: unresolvedAlerts ?? this.unresolvedAlerts,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
      );
}

class InventoryNotifier extends StateNotifier<InventoryState> {
  final Ref _ref;

  InventoryNotifier(this._ref) : super(const InventoryState()) {
    load();
  }

  Future<void> load() async {
    final profile = await _ref.read(currentUserProfileProvider.future);
    if (profile?.businessId == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = _ref.read(inventoryRepositoryProvider);
      final items = await repo.getInventory(profile!.businessId!);
      final alerts = await repo.getUnresolvedAlerts(profile.businessId!);

      state = state.copyWith(
        items: items,
        unresolvedAlerts: alerts,
        isLoading: false,
      );

      // Fire local notification for each unresolved alert
      for (final alert in alerts) {
        _sendLowStockNotification(alert);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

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
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    notificationsPlugin.show(
      alert.hashCode,
      'Low Stock Alert',
      '${alert.productName ?? 'A product'} is running low (${alert.currentQuantity} left)',
      details,
    );
  }
}

final inventoryProvider =
    StateNotifierProvider<InventoryNotifier, InventoryState>(
  (ref) => InventoryNotifier(ref),
);

// Unresolved alert count for badge
final alertCountProvider = Provider<int>((ref) {
  return ref.watch(inventoryProvider).unresolvedAlerts.length;
});
