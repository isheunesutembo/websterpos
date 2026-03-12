import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/auth/setup_business_screen.dart';
import '../../features/auth/viewmodel/auth_viewmodel.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/products/products_screen.dart';
import '../../features/products/add_edit_product_screen.dart';
import '../../features/sales/pos_screen.dart';
import '../../features/sales/sales_history_screen.dart';
import '../../features/inventory/inventory_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/settings/manage_cashiers_screen.dart';
import '../../features/settings/cashier_permissions_screen.dart';
import '../../data/models/product_model.dart';
import '../../data/models/user_model.dart';

/// Notifier that triggers GoRouter to re-evaluate its redirect whenever
/// Supabase auth state changes (sign-in, sign-out, token refresh, etc.).
class _AuthChangeNotifier extends ChangeNotifier {
  _AuthChangeNotifier() {
    Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      notifyListeners();
    });
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final authNotifier = _AuthChangeNotifier();
  ref.onDispose(authNotifier.dispose);

  return GoRouter(
    initialLocation: AppConstants.routeLogin,
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final session = Supabase.instance.client.auth.currentSession;
      final isLoggedIn = session != null;
      final location = state.matchedLocation;
      final isAuthRoute = location == AppConstants.routeLogin ||
          location == AppConstants.routeRegister;
      final isSetupRoute = location == AppConstants.routeSetupBusiness;

      if (!isLoggedIn && !isAuthRoute) return AppConstants.routeLogin;
      if (isLoggedIn && isAuthRoute) return AppConstants.routeDashboard;

      // Redirect logged-in users with no business to setup screen
      if (isLoggedIn && !isSetupRoute) {
        final profile = ProviderScope.containerOf(context)
            .read(authViewModelProvider)
            .profile;
        if (profile != null && profile.businessId == null) {
          return AppConstants.routeSetupBusiness;
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppConstants.routeLogin,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: AppConstants.routeRegister,
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppConstants.routeSetupBusiness,
        builder: (_, __) => const SetupBusinessScreen(),
      ),
      GoRoute(
        path: AppConstants.routeDashboard,
        builder: (_, __) => const DashboardScreen(),
      ),
      GoRoute(
        path: AppConstants.routeProducts,
        builder: (_, __) => const ProductsScreen(),
        routes: [
          GoRoute(
            path: 'add',
            builder: (_, __) => const AddEditProductScreen(),
          ),
          GoRoute(
            path: 'edit',
            builder: (context, state) {
              final product = state.extra as ProductModel;
              return AddEditProductScreen(product: product);
            },
          ),
        ],
      ),
      GoRoute(
        path: AppConstants.routePOS,
        builder: (_, __) => const POSScreen(),
      ),
      GoRoute(
        path: AppConstants.routeSalesHistory,
        builder: (_, __) => const SalesHistoryScreen(),
      ),
      GoRoute(
        path: AppConstants.routeInventory,
        builder: (_, __) => const InventoryScreen(),
      ),
      GoRoute(
        path: AppConstants.routeSettings,
        builder: (_, __) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'cashiers',
            builder: (_, __) => const ManageCashiersScreen(),
            routes: [
              GoRoute(
                path: 'permissions',
                builder: (context, state) {
                  final cashier = state.extra as UserProfile;
                  return CashierPermissionsScreen(cashier: cashier);
                },
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.error}'),
      ),
    ),
  );
});
