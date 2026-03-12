import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/user_model.dart';
import '../../providers/permission_provider.dart';

class CashierPermissionsScreen extends ConsumerWidget {
  final UserProfile cashier;

  const CashierPermissionsScreen({super.key, required this.cashier});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissionsAsync =
        ref.watch(cashierPermissionsNotifierProvider(cashier));

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Permissions'),
            Text(
              cashier.fullName,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.normal),
            ),
          ],
        ),
      ),
      body: permissionsAsync.when(
        data: (permissions) {
          if (permissions == null) {
            return const Center(child: Text('Could not load permissions'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Info banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppTheme.primaryColor.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: AppTheme.primaryColor, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Changes are saved automatically when you toggle a permission.',
                        style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Products permissions
              _PermissionSection(
                title: 'Products',
                icon: Icons.inventory_2_outlined,
                children: [
                  _PermissionTile(
                    label: 'Add Products',
                    description: 'Can scan barcode and add new products',
                    value: permissions.canAddProducts,
                    onChanged: (_) => ref
                        .read(cashierPermissionsNotifierProvider(cashier)
                            .notifier)
                        .toggle('can_add_products'),
                  ),
                  _PermissionTile(
                    label: 'Edit Products',
                    description: 'Can modify product details and prices',
                    value: permissions.canEditProducts,
                    onChanged: (_) => ref
                        .read(cashierPermissionsNotifierProvider(cashier)
                            .notifier)
                        .toggle('can_edit_products'),
                  ),
                  _PermissionTile(
                    label: 'Delete Products',
                    description: 'Can remove products from catalog',
                    value: permissions.canDeleteProducts,
                    onChanged: (_) => ref
                        .read(cashierPermissionsNotifierProvider(cashier)
                            .notifier)
                        .toggle('can_delete_products'),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Sales permissions
              _PermissionSection(
                title: 'Sales',
                icon: Icons.point_of_sale_outlined,
                children: [
                  _PermissionTile(
                    label: 'Apply Discounts',
                    description: 'Can apply discounts during checkout',
                    value: permissions.canApplyDiscounts,
                    onChanged: (_) => ref
                        .read(cashierPermissionsNotifierProvider(cashier)
                            .notifier)
                        .toggle('can_apply_discounts'),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Inventory permissions
              _PermissionSection(
                title: 'Inventory',
                icon: Icons.warehouse_outlined,
                children: [
                  _PermissionTile(
                    label: 'Manage Inventory',
                    description: 'Can update stock quantities',
                    value: permissions.canManageInventory,
                    onChanged: (_) => ref
                        .read(cashierPermissionsNotifierProvider(cashier)
                            .notifier)
                        .toggle('can_manage_inventory'),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Reports permissions
              _PermissionSection(
                title: 'Reports',
                icon: Icons.bar_chart_outlined,
                children: [
                  _PermissionTile(
                    label: 'View Reports',
                    description: 'Can view sales analytics and history',
                    value: permissions.canViewReports,
                    onChanged: (_) => ref
                        .read(cashierPermissionsNotifierProvider(cashier)
                            .notifier)
                        .toggle('can_view_reports'),
                  ),
                ],
              ),

              const SizedBox(height: 80),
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
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _PermissionSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppTheme.primaryColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final String label;
  final String description;
  final bool value;
  final void Function(bool) onChanged;

  const _PermissionTile({
    required this.label,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w500)),
                Text(
                  description,
                  style: TextStyle(
                      color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: AppTheme.primaryColor,
          ),
        ],
      ),
    );
  }
}
