import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/providers.dart';
import '../../auth/viewmodel/auth_viewmodel.dart';
import '../../inventory/viewmodel/inventory_viewmodel.dart';

/// Dashboard has no mutable state of its own; it re-exports derived
/// providers from other ViewModels so the DashboardScreen imports only
/// from its own feature folder.

export '../../auth/viewmodel/auth_viewmodel.dart'
    show
        currentUserProfileProvider,
        currentBusinessProvider,
        isOwnerProvider;

export '../../inventory/viewmodel/inventory_viewmodel.dart'
    show alertCountProvider;

export '../../sales/viewmodel/sales_history_viewmodel.dart'
    show dailySummaryProvider;

export '../../products/viewmodel/products_viewmodel.dart'
    show productsViewModelProvider;
