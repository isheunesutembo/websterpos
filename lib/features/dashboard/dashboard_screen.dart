import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../auth/viewmodel/auth_viewmodel.dart';
import '../sales/viewmodel/sales_history_viewmodel.dart';
import '../inventory/viewmodel/inventory_viewmodel.dart';
import '../products/viewmodel/products_viewmodel.dart';
import '../../shared/widgets/app_drawer.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    final businessAsync = ref.watch(currentBusinessProvider);
    final summaryAsync = ref.watch(dailySummaryProvider);
    final alertCount = ref.watch(alertCountProvider);
    final productsState = ref.watch(productsViewModelProvider);

    final currency = businessAsync.valueOrNull?.currency ?? 'USD';
    final fmt = NumberFormat.currency(symbol: '$currency ');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          if (alertCount > 0)
            IconButton(
              icon: Badge(
                label: Text(alertCount.toString()),
                child: const Icon(Icons.notifications_outlined),
              ),
              onPressed: () => context.go(AppConstants.routeInventory),
            ),
        ],
      ),
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dailySummaryProvider);
          ref.read(productsViewModelProvider.notifier).loadProducts();
          ref.read(inventoryViewModelProvider.notifier).load();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, ${profile?.fullName.split(' ').first ?? 'there'}!',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  businessAsync.when(
                    data: (biz) => Text(
                      biz?.name ?? 'Set up your business',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Today's Summary
              Text(
                "Today's Summary",
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              summaryAsync.when(
                data: (summary) => Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'Revenue',
                        value: fmt.format(summary['total_revenue'] ?? 0),
                        icon: Icons.payments_outlined,
                        color: AppTheme.successColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        title: 'Transactions',
                        value:
                            '${(summary['transaction_count'] ?? 0).toInt()}',
                        icon: Icons.receipt_outlined,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const Text('Could not load summary'),
              ),
              const SizedBox(height: 12),
              summaryAsync.when(
                data: (summary) => _SummaryCard(
                  title: 'Total Discounts Given',
                  value: fmt.format(summary['total_discount'] ?? 0),
                  icon: Icons.discount_outlined,
                  color: AppTheme.warningColor,
                  wide: true,
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),

              const SizedBox(height: 24),

              // Low stock alert banner
              if (alertCount > 0)
                _AlertBanner(
                  count: alertCount,
                  onTap: () => context.go(AppConstants.routeInventory),
                ),

              const SizedBox(height: 24),

              // Quick Actions
              Text(
                'Quick Actions',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.4,
                children: [
                  _QuickAction(
                    icon: Icons.point_of_sale,
                    label: 'New Sale',
                    color: AppTheme.primaryColor,
                    onTap: () => context.go(AppConstants.routePOS),
                  ),
                  _QuickAction(
                    icon: Icons.add_box_outlined,
                    label: 'Add Product',
                    color: AppTheme.secondaryColor,
                    onTap: () => context.push(AppConstants.routeAddProduct),
                  ),
                  _QuickAction(
                    icon: Icons.warehouse_outlined,
                    label: 'Inventory',
                    color: AppTheme.warningColor,
                    badge: alertCount > 0 ? alertCount : null,
                    onTap: () => context.go(AppConstants.routeInventory),
                  ),
                  _QuickAction(
                    icon: Icons.receipt_long_outlined,
                    label: 'Sales History',
                    color: AppTheme.successColor,
                    onTap: () => context.go(AppConstants.routeSalesHistory),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Products overview
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Products',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  TextButton(
                    onPressed: () => context.go(AppConstants.routeProducts),
                    child: const Text('View All'),
                  ),
                ],
              ),
              Text(
                '${productsState.products.length} products in catalog',
                style: TextStyle(color: Colors.grey.shade600),
              ),

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(AppConstants.routePOS),
        icon: const Icon(Icons.point_of_sale),
        label: const Text('New Sale'),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool wide;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.wide = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: Colors.grey.shade600, fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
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

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final int? badge;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  if (badge != null)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          color: AppTheme.errorColor,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            badge.toString(),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 10),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _AlertBanner({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.lowStockColor,
          border: Border.all(color: AppTheme.lowStockBorderColor),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: AppTheme.warningColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$count product${count > 1 ? 's are' : ' is'} running low on stock. Tap to view.',
                style: const TextStyle(
                    fontWeight: FontWeight.w500, color: Colors.black87),
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
