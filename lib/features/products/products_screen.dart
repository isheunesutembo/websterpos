import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/product_model.dart';
import '../../shared/widgets/app_drawer.dart';
import '../../shared/widgets/barcode_scanner_widget.dart';
import '../auth/viewmodel/auth_viewmodel.dart';
import '../settings/viewmodel/permissions_viewmodel.dart';
import 'viewmodel/products_viewmodel.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanAndFind() async {
    final barcode = await ScannerDialog.show(context, title: 'Find Product');
    if (barcode == null || !mounted) return;

    final product = await ref
        .read(productsViewModelProvider.notifier)
        .findByBarcode(barcode);

    if (!mounted) return;
    if (product != null) {
      context.push(AppConstants.routeEditProduct, extra: product);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No product found with barcode: $barcode'),
          backgroundColor: AppTheme.warningColor,
          action: SnackBarAction(
            label: 'Add New',
            textColor: Colors.white,
            onPressed: () => context.push(AppConstants.routeAddProduct),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(productsViewModelProvider);
    final categories = ref.watch(productCategoriesProvider);
    final canAdd = ref.watch(canAddProductsProvider);
    final canEdit = ref.watch(canEditProductsProvider);
    final canDelete = ref.watch(canDeleteProductsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Scan to find',
            onPressed: _scanAndFind,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) =>
                  ref.read(productsViewModelProvider.notifier).setSearchQuery(v),
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          ref
                              .read(productsViewModelProvider.notifier)
                              .setSearchQuery('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          if (categories.isNotEmpty)
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: state.selectedCategory == null,
                    onSelected: (_) => ref
                        .read(productsViewModelProvider.notifier)
                        .setCategory(null),
                  ),
                  ...categories.map(
                    (cat) => Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: FilterChip(
                        label: Text(cat),
                        selected: state.selectedCategory == cat,
                        onSelected: (_) => ref
                            .read(productsViewModelProvider.notifier)
                            .setCategory(cat),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.error != null
                    ? _ErrorView(
                        error: state.error!,
                        onRetry: () => ref
                            .read(productsViewModelProvider.notifier)
                            .loadProducts(),
                      )
                    : state.filteredProducts.isEmpty
                        ? _EmptyView(canAdd: canAdd)
                        : RefreshIndicator(
                            onRefresh: () => ref
                                .read(productsViewModelProvider.notifier)
                                .loadProducts(),
                            child: ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: state.filteredProducts.length,
                              itemBuilder: (_, i) => _ProductCard(
                                product: state.filteredProducts[i],
                                canEdit: canEdit,
                                canDelete: canDelete,
                              ),
                            ),
                          ),
          ),
        ],
      ),
      floatingActionButton: canAdd
          ? FloatingActionButton.extended(
              onPressed: () => context.push(AppConstants.routeAddProduct),
              icon: const Icon(Icons.add),
              label: const Text('Add Product'),
            )
          : null,
    );
  }
}

class _ProductCard extends ConsumerWidget {
  final ProductModel product;
  final bool canEdit;
  final bool canDelete;

  const _ProductCard({
    required this.product,
    required this.canEdit,
    required this.canDelete,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final business = ref.watch(currentBusinessProvider).valueOrNull;
    final threshold =
        business?.lowStockThreshold ?? AppConstants.defaultLowStockThreshold;
    final qty = product.quantity ?? 0;
    final isLow = qty <= threshold;
    final fmt = NumberFormat.currency(
        symbol: '${business?.currency ?? 'USD'} ');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: product.imageUrl != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(product.imageUrl!, fit: BoxFit.cover),
                )
              : const Icon(Icons.inventory_2_outlined,
                  color: AppTheme.primaryColor),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(product.name,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            if (isLow)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.lowStockColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.lowStockBorderColor),
                ),
                child: const Text('Low Stock',
                    style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.warningColor,
                        fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Flexible(
                  child: Text(fmt.format(product.price),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 16),
                Icon(Icons.inventory,
                    size: 14, color: Colors.grey.shade500),
                const SizedBox(width: 4),
                Flexible(
                  child: Text('$qty in stock',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: isLow
                              ? AppTheme.warningColor
                              : Colors.grey.shade600,
                          fontSize: 12)),
                ),
              ],
            ),
            if (product.barcode != null) ...[
              const SizedBox(height: 2),
              Text('Barcode: ${product.barcode}',
                  style:
                      TextStyle(color: Colors.grey.shade500, fontSize: 11)),
            ],
          ],
        ),
        trailing: (canEdit || canDelete)
            ? PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'edit') {
                    context.push(AppConstants.routeEditProduct,
                        extra: product);
                  } else if (action == 'delete') {
                    _confirmDelete(context, ref);
                  }
                },
                itemBuilder: (_) => [
                  if (canEdit)
                    const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Edit'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  if (canDelete)
                    const PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete_outlined,
                            color: AppTheme.errorColor),
                        title: Text('Delete',
                            style:
                                TextStyle(color: AppTheme.errorColor)),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                ],
              )
            : null,
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Remove "${product.name}" from your catalog?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref
                  .read(productsViewModelProvider.notifier)
                  .deleteProduct(product.id);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final bool canAdd;
  const _EmptyView({required this.canAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inventory_2_outlined,
              size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text('No products yet',
              style: Theme.of(context).textTheme.titleMedium),
          if (canAdd) ...[
            const SizedBox(height: 8),
            Text('Tap the + button to add your first product',
                style: TextStyle(color: Colors.grey.shade600)),
          ],
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline,
              size: 48, color: AppTheme.errorColor),
          const SizedBox(height: 16),
          Text('Something went wrong',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(error,
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
