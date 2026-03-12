import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/sale_model.dart';
import '../../../di/providers.dart';
import '../../auth/viewmodel/auth_viewmodel.dart';

class SalesHistoryViewModel
    extends StateNotifier<AsyncValue<List<SaleModel>>> {
  final Ref _ref;

  SalesHistoryViewModel(this._ref) : super(const AsyncValue.loading()) {
    loadSales();
  }

  Future<void> loadSales({DateTime? from, DateTime? to}) async {
    final profile = _ref.read(currentUserProfileProvider);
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

  /// Called by CartViewModel after a sale completes so no extra fetch is needed.
  void prependSale(SaleModel sale) {
    final current = state.valueOrNull ?? [];
    state = AsyncValue.data([sale, ...current]);
  }
}

final salesHistoryViewModelProvider =
    StateNotifierProvider<SalesHistoryViewModel, AsyncValue<List<SaleModel>>>(
  (ref) => SalesHistoryViewModel(ref),
);

final dailySummaryProvider =
    FutureProvider.autoDispose<Map<String, double>>((ref) async {
  final profile = ref.watch(currentUserProfileProvider);
  if (profile?.businessId == null) return {};
  return ref
      .watch(saleRepositoryProvider)
      .getDailySummary(profile!.businessId!);
});
