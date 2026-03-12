import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/app_drawer.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProfileProvider);
    final businessAsync = ref.watch(currentBusinessProvider);
    final isOwner = ref.watch(isOwnerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile card
          profileAsync.when(
            data: (profile) => Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryColor,
                  child: Text(
                    profile?.fullName.isNotEmpty == true
                        ? profile!.fullName[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                title: Text(profile?.fullName ?? 'User',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(profile?.email ?? ''),
                trailing: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isOwner
                        ? AppTheme.primaryColor.withOpacity(0.1)
                        : AppTheme.secondaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    (profile?.role ?? '').toUpperCase(),
                    style: TextStyle(
                      color: isOwner
                          ? AppTheme.primaryColor
                          : AppTheme.secondaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
            loading: () => const Card(
              child: ListTile(title: LinearProgressIndicator()),
            ),
            error: (_, __) => const SizedBox.shrink(),
          ),

          const SizedBox(height: 16),

          // Business info
          businessAsync.when(
            data: (biz) => biz != null
                ? Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Business',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryColor)),
                          const SizedBox(height: 8),
                          _InfoRow('Name', biz.name),
                          _InfoRow('Currency', biz.currency),
                          _InfoRow(
                            'Low Stock Threshold',
                            '${biz.lowStockThreshold} units',
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),

          if (isOwner) ...[
            const SizedBox(height: 16),
            const Text(
              'Owner Settings',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.people_outline,
                        color: AppTheme.primaryColor),
                    title: const Text('Manage Cashiers'),
                    subtitle: const Text('Add cashiers and set permissions'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        context.push(AppConstants.routeManageCashiers),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Sign out
          Card(
            child: ListTile(
              leading:
                  const Icon(Icons.logout, color: AppTheme.errorColor),
              title: const Text('Sign Out',
                  style: TextStyle(color: AppTheme.errorColor)),
              onTap: () async {
                await ref.read(authNotifierProvider.notifier).signOut();
                if (context.mounted) context.go(AppConstants.routeLogin);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Flexible(
            child: Text(value,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}
