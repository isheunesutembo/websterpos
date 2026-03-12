import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/inventory_model.dart';
import '../auth/viewmodel/auth_viewmodel.dart';
import '../settings/viewmodel/permissions_viewmodel.dart';
import 'viewmodel/inventory_viewmodel.dart';
import '../../shared/widgets/app_drawer.dart';
import '../../shared/widgets/barcode_scanner_widget.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanAndUpdateStock() async {
    final barcode = await ScannerDialog.show(
      context,
      title: 'Scan Product to Update Stock',
    );
    if (barcode == null || !mounted) return;

    final state = ref.read(inventoryViewModelProvider);
    final item = state.items.firstWhere(
      (i) => i.productBarcode == barcode,
      orElse: () => InventoryModel(
        id: '',
        productId: '',
        businessId: '',
        quantity: -1,
        updatedAt: DateTime.now(),
      ),
    );

    if (item.productId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No product found with barcode: $barcode'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    _showAddStockDialog(item);
  }

  void _showAddStockDialog(InventoryModel item) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add Stock: ${item.productName ?? 'Product'}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Current stock: ${item.quantity}'),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Add quantity',
                prefixIcon: Icon(Icons.add),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final qty = int.tryParse(ctrl.text) ?? 0;
              if (qty > 0) {
                ref.read(inventoryViewModelProvider.notifier).addStock(
                      productId: item.productId,
                      addedQuantity: qty,
                    );
              }
              Navigator.pop(ctx);
            },
            child: const Text('Add Stock'),
          ),
        ],
      ),
    );
  }

  void _showSetQuantityDialog(InventoryModel item) {
    final ctrl = TextEditingController(text: item.quantity.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Set Stock: ${item.productName ?? 'Product'}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'New quantity',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final qty = int.tryParse(ctrl.text);
              if (qty != null && qty >= 0) {
                ref.read(inventoryViewModelProvider.notifier).updateQuantity(
                      productId: item.productId,
                      quantity: qty,
                    );
              }
              Navigator.pop(ctx);
            },
            child: const Text('Set'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(inventoryViewModelProvider);
    final businessAsync = ref.watch(currentBusinessProvider);
    final threshold = businessAsync.valueOrNull?.lowStockThreshold ?? 10;
    final canManage = ref.watch(canManageInventoryProvider);

    final lowStock = state.filteredLowStockItems(threshold);
    final allItems = state.filteredItems(threshold);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Flexible(child: Text('Inventory', overflow: TextOverflow.ellipsis)),
            if (state.unresolvedAlerts.isNotEmpty) ...[
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.errorColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${state.unresolvedAlerts.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: [
            const Tab(text: 'All Products'),
            Tab(text: 'Low Stock (${lowStock.length})'),
          ],
        ),
        actions: [
          if (canManage)
            IconButton(
              icon: const Icon(Icons.qr_code_scanner),
              tooltip: 'Scan to update stock',
              onPressed: _scanAndUpdateStock,
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(inventoryViewModelProvider.notifier).load(),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) =>
                  ref.read(inventoryViewModelProvider.notifier).setSearchQuery(v),
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                suffixIcon: state.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          ref
                              .read(inventoryViewModelProvider.notifier)
                              .setSearchQuery('');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Alerts banner
          if (state.unresolvedAlerts.isNotEmpty)
            GestureDetector(
              onTap: () => _showAlertsSheet(state.unresolvedAlerts),
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.lowStockColor,
                  border: Border.all(color: AppTheme.lowStockBorderColor),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: AppTheme.warningColor, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${state.unresolvedAlerts.length} low-stock alert${state.unresolvedAlerts.length > 1 ? 's' : ''} - tap to view',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),

          // Tabs
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _InventoryList(
                        items: allItems,
                        threshold: threshold,
                        canManage: canManage,
                        onAddStock: _showAddStockDialog,
                        onSetQty: _showSetQuantityDialog,
                      ),
                      _InventoryList(
                        items: lowStock,
                        threshold: threshold,
                        canManage: canManage,
                        onAddStock: _showAddStockDialog,
                        onSetQty: _showSetQuantityDialog,
                        emptyMessage: 'No low-stock items',
                        emptyIcon: Icons.check_circle_outline,
                        emptyColor: AppTheme.successColor,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  void _showAlertsSheet(List<InventoryAlert> alerts) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Column(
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
              children: [
                const Text('Low Stock Alerts',
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    for (final a in alerts) {
                      ref.read(inventoryViewModelProvider.notifier).resolveAlert(a.id);
                    }
                    Navigator.pop(ctx);
                  },
                  child: const Text('Dismiss All'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: alerts.length,
              itemBuilder: (_, i) {
                final alert = alerts[i];
                return ListTile(
                  leading: const Icon(Icons.warning_amber_rounded,
                      color: AppTheme.warningColor),
                  title: Text(alert.productName ?? 'Product'),
                  subtitle: Text(
                      '${alert.currentQuantity} left (threshold: ${alert.threshold})'),
                  trailing: TextButton(
                    onPressed: () {
                      ref
                          .read(inventoryViewModelProvider.notifier)
                          .resolveAlert(alert.id);
                    },
                    child: const Text('Dismiss'),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InventoryList extends StatelessWidget {
  final List<InventoryModel> items;
  final int threshold;
  final bool canManage;
  final void Function(InventoryModel) onAddStock;
  final void Function(InventoryModel) onSetQty;
  final String emptyMessage;
  final IconData emptyIcon;
  final Color emptyColor;

  const _InventoryList({
    required this.items,
    required this.threshold,
    required this.canManage,
    required this.onAddStock,
    required this.onSetQty,
    this.emptyMessage = 'No products found',
    this.emptyIcon = Icons.inventory_2_outlined,
    this.emptyColor = Colors.grey,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(emptyIcon, size: 64, color: emptyColor.withOpacity(0.5)),
            const SizedBox(height: 16),
            Text(emptyMessage,
                style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        final isLow = item.isLowStock(threshold);

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              backgroundColor: isLow
                  ? AppTheme.warningColor.withOpacity(0.15)
                  : AppTheme.successColor.withOpacity(0.15),
              child: Text(
                '${item.quantity}',
                style: TextStyle(
                  color: isLow
                      ? AppTheme.warningColor
                      : AppTheme.successColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(item.productName ?? 'Unknown',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.productCategory != null)
                  Text(item.productCategory!,
                      style: TextStyle(
                          color: Colors.grey.shade600, fontSize: 12)),
                if (item.productBarcode != null)
                  Text('Barcode: ${item.productBarcode}',
                      style: TextStyle(
                          color: Colors.grey.shade500, fontSize: 11)),
                if (isLow)
                  const Text('LOW STOCK',
                      style: TextStyle(
                          color: AppTheme.warningColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
              ],
            ),
            trailing: canManage
                ? PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'add') onAddStock(item);
                      if (action == 'set') onSetQty(item);
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'add',
                        child: ListTile(
                          leading: Icon(Icons.add),
                          title: Text('Add Stock'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'set',
                        child: ListTile(
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Set Quantity'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  )
                : null,
          ),
        );
      },
    );
  }
}
