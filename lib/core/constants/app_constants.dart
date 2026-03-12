class AppConstants {
  AppConstants._();

  // Supabase - replace with your actual values
  static const String supabaseUrl = 'https://caadooodspyikgeqbgup.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_sFsDRkLjKhqtuAFjzouNng_r6lPFdLs';

  // App
  static const String appName = 'MediaPOS';
  static const int defaultLowStockThreshold = 10;

  // Routes
  static const String routeLogin = '/login';
  static const String routeRegister = '/register';
  static const String routeSetupBusiness = '/setup-business';
  static const String routeDashboard = '/dashboard';
  static const String routeProducts = '/products';
  static const String routeAddProduct = '/products/add';
  static const String routeEditProduct = '/products/edit';
  static const String routePOS = '/pos';
  static const String routeSalesHistory = '/sales';
  static const String routeInventory = '/inventory';
  static const String routeSettings = '/settings';
  static const String routeManageCashiers = '/settings/cashiers';
  static const String routeCashierPermissions = '/settings/cashiers/permissions';

  // User Roles
  static const String roleOwner = 'owner';
  static const String roleCashier = 'cashier';

  // Payment Methods
  static const String paymentCash = 'cash';
  static const String paymentCard = 'card';
  static const String paymentMobile = 'mobile';
}
