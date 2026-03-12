import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/sale_model.dart';
import '../auth/viewmodel/auth_viewmodel.dart';
import 'viewmodel/sales_history_viewmodel.dart';
import '../../shared/widgets/app_drawer.dart';

class SalesHistoryScreen extends ConsumerWidget {
  const SalesHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final salesAsync = ref.watch(salesHistoryViewModelProvider);
    final business = ref.watch(currentBusinessProvider).valueOrNull;
    final fmt = NumberFormat.currency(
        symbol: '${business?.currency ?? 'USD'} ');
    final dateFmt = DateFormat('MMM d, yyyy  h:mm a');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(salesHistoryViewModelProvider.notifier).loadSales(),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: salesAsync.when(
        data: (sales) {
          if (sales.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text('No sales yet',
                      style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
            );
          }

          // Group by date
          final grouped = <String, List<SaleModel>>{};
          for (final sale in sales) {
            final dateKey = DateFormat('MMM d, yyyy').format(sale.createdAt);
            grouped.putIfAbsent(dateKey, () => []).add(sale);
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final entry in grouped.entries) ...[
                // Date header
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Text(
                        entry.key,
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Divider(color: Colors.grey.shade300)),
                      const SizedBox(width: 8),
                      Text(
                        fmt.format(entry.value
                            .fold<double>(0, (s, e) => s + e.total)),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.successColor),
                      ),
                    ],
                  ),
                ),
                // Sales for that date
                ...entry.value.map(
                  (sale) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _paymentColor(sale.paymentMethod)
                              .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _paymentIcon(sale.paymentMethod),
                          color: _paymentColor(sale.paymentMethod),
                          size: 22,
                        ),
                      ),
                      title: Text(
                        fmt.format(sale.total),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 2),
                          Text(dateFmt.format(sale.createdAt),
                              style: const TextStyle(fontSize: 12)),
                          Text(
                            'By ${sale.cashierName ?? 'Unknown'} • ${sale.items.length} item${sale.items.length != 1 ? 's' : ''}',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _paymentColor(sale.paymentMethod)
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              sale.paymentMethod.toUpperCase(),
                              style: TextStyle(
                                color: _paymentColor(sale.paymentMethod),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (sale.discount > 0) ...[
                            const SizedBox(height: 4),
                            Text(
                              '- ${fmt.format(sale.discount)}',
                              style: const TextStyle(
                                  color: AppTheme.warningColor, fontSize: 11),
                            ),
                          ],
                        ],
                      ),
                      onTap: () => _showSaleDetail(context, sale, fmt),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  size: 48, color: AppTheme.errorColor),
              const SizedBox(height: 16),
              Text(e.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () =>
                    ref.read(salesHistoryViewModelProvider.notifier).loadSales(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _paymentColor(String method) {
    switch (method) {
      case 'card':
        return AppTheme.primaryColor;
      case 'mobile':
        return AppTheme.secondaryColor;
      default:
        return AppTheme.successColor;
    }
  }

  IconData _paymentIcon(String method) {
    switch (method) {
      case 'card':
        return Icons.credit_card;
      case 'mobile':
        return Icons.phone_android;
      default:
        return Icons.payments_outlined;
    }
  }

  void _showSaleDetail(
      BuildContext context, SaleModel sale, NumberFormat fmt) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (_, ctrl) => Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Sale Details',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          )),
                  Text(fmt.format(sale.total),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: AppTheme.successColor)),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                controller: ctrl,
                padding: const EdgeInsets.all(16),
                children: [
                  ...sale.items.map(
                    (item) => ListTile(
                      dense: true,
                      title: Text(item.productName),
                      subtitle:
                          Text('${item.quantity} x ${fmt.format(item.unitPrice)}'),
                      trailing: Text(fmt.format(item.subtotal),
                          style:
                              const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    dense: true,
                    title: const Text('Subtotal'),
                    trailing: Text(fmt.format(sale.subtotal)),
                  ),
                  if (sale.discount > 0)
                    ListTile(
                      dense: true,
                      title: const Text('Discount'),
                      trailing: Text('- ${fmt.format(sale.discount)}',
                          style: const TextStyle(
                              color: AppTheme.warningColor)),
                    ),
                  ListTile(
                    dense: true,
                    title: const Text('Total',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    trailing: Text(fmt.format(sale.total),
                        style:
                            const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  ListTile(
                    dense: true,
                    title: const Text('Payment'),
                    trailing:
                        Text(sale.paymentMethod.toUpperCase()),
                  ),
                  ListTile(
                    dense: true,
                    title: const Text('Cashier'),
                    trailing: Text(sale.cashierName ?? '—'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
