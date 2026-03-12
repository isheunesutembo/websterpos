import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:badges/badges.dart' as badges;

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/inventory_provider.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProfileProvider);
    final businessAsync = ref.watch(currentBusinessProvider);
    final alertCount = ref.watch(alertCountProvider);

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            // Header
            profileAsync.when(
              data: (profile) => UserAccountsDrawerHeader(
                margin: EdgeInsets.zero,
                decoration: const BoxDecoration(color: AppTheme.primaryColor),
                accountName: Text(profile?.fullName ?? 'User'),
                accountEmail: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile?.email ?? ''),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        profile?.role.toUpperCase() ?? '',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Text(
                    profile?.fullName.isNotEmpty == true
                        ? profile!.fullName[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                otherAccountsPictures: [
                  businessAsync.when(
                    data: (biz) => biz != null
                        ? Tooltip(
                            message: biz.name,
                            child: const CircleAvatar(
                              backgroundColor: Colors.white24,
                              child: Icon(Icons.store, color: Colors.white),
                            ),
                          )
                        : const SizedBox.shrink(),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
              loading: () => const DrawerHeader(child: LinearProgressIndicator()),
              error: (_, __) => const DrawerHeader(child: Text('Error')),
            ),
            // Navigation items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _DrawerItem(
                    icon: Icons.dashboard_outlined,
                    label: 'Dashboard',
                    route: AppConstants.routeDashboard,
                  ),
                  _DrawerItem(
                    icon: Icons.point_of_sale,
                    label: 'Point of Sale',
                    route: AppConstants.routePOS,
                    highlight: true,
                  ),
                  _DrawerItem(
                    icon: Icons.inventory_2_outlined,
                    label: 'Products',
                    route: AppConstants.routeProducts,
                  ),
                  _DrawerItem(
                    icon: Icons.warehouse_outlined,
                    label: 'Inventory',
                    route: AppConstants.routeInventory,
                    badge: alertCount > 0 ? alertCount : null,
                  ),
                  _DrawerItem(
                    icon: Icons.receipt_long_outlined,
                    label: 'Sales History',
                    route: AppConstants.routeSalesHistory,
                  ),
                  profileAsync.when(
                    data: (profile) => profile?.isOwner == true
                        ? Column(
                            children: [
                              const Divider(indent: 16, endIndent: 16),
                              if (profile?.businessId == null)
                                const _DrawerItem(
                                  icon: Icons.store_outlined,
                                  label: 'Setup Business',
                                  route: AppConstants.routeSetupBusiness,
                                  highlight: true,
                                ),
                              const _DrawerItem(
                                icon: Icons.settings_outlined,
                                label: 'Settings',
                                route: AppConstants.routeSettings,
                              ),
                            ],
                          )
                        : const SizedBox.shrink(),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            // Sign out
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout, color: AppTheme.errorColor),
              title: const Text(
                'Sign Out',
                style: TextStyle(color: AppTheme.errorColor),
              ),
              onTap: () async {
                Navigator.pop(context);
                await ref.read(authNotifierProvider.notifier).signOut();
                if (context.mounted) context.go(AppConstants.routeLogin);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String route;
  final bool highlight;
  final int? badge;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.route,
    this.highlight = false,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final current = GoRouterState.of(context).matchedLocation;
    final isActive = current.startsWith(route);

    Widget tile = ListTile(
      leading: Icon(
        icon,
        color: isActive
            ? AppTheme.primaryColor
            : highlight
                ? AppTheme.secondaryColor
                : null,
      ),
      title: Text(
        label,
        style: TextStyle(
          color: isActive ? AppTheme.primaryColor : null,
          fontWeight: isActive ? FontWeight.w600 : null,
        ),
      ),
      selected: isActive,
      selectedTileColor: AppTheme.primaryColor.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      onTap: () {
        Navigator.pop(context);
        context.go(route);
      },
    );

    if (badge != null) {
      tile = badges.Badge(
        position: badges.BadgePosition.topEnd(top: 4, end: 16),
        badgeContent: Text(
          badge.toString(),
          style: const TextStyle(color: Colors.white, fontSize: 10),
        ),
        badgeStyle: const badges.BadgeStyle(badgeColor: AppTheme.errorColor),
        child: tile,
      );
    }

    return tile;
  }
}
