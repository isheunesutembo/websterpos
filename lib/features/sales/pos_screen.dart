import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/sale_model.dart';
import '../../shared/widgets/barcode_scanner_widget.dart';
import '../auth/viewmodel/auth_viewmodel.dart';
import '../settings/viewmodel/permissions_viewmodel.dart';
import 'printer_dialog.dart';
import 'viewmodel/cart_viewmodel.dart';

class POSScreen extends ConsumerStatefulWidget {
  const POSScreen({super.key});

  @override
  ConsumerState<POSScreen> createState() => _POSScreenState();
}

class _POSScreenState extends ConsumerState<POSScreen> {
  final _manualBarcodeCtrl = TextEditingController();

  @override
  void dispose() {
    _manualBarcodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _onBarcodeInput(String barcode) async {
    if (barcode.isEmpty) return;
    // ViewModel handles product lookup, stock check, and cart mutation.
    final result =
        await ref.read(cartViewModelProvider.notifier).scanBarcode(barcode);
    if (!mounted) return;

    switch (result.status) {
      case ScanStatus.notFound:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Product not found: $barcode'),
            backgroundColor: AppTheme.warningColor,
          ),
        );
      case ScanStatus.outOfStock:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${result.product?.name ?? 'Product'} is out of stock'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      case ScanStatus.added:
        break; // cart updated silently
    }
  }

  Future<void> _openScanner() async {
    final barcode =
        await ScannerDialog.show(context, title: 'Scan Product');
    if (barcode != null) await _onBarcodeInput(barcode);
  }

  @override
  Widget build(BuildContext context) {
    // React to completed sale → show receipt
    ref.listen<CartState>(cartViewModelProvider, (_, next) {
      if (next.completedSale != null) {
        _showReceiptDialog(next.completedSale!);
        ref.read(cartViewModelProvider.notifier).clearCompletedSale();
      }
      if (next.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error!),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        ref.read(cartViewModelProvider.notifier).clearError();
      }
    });

    final cart = ref.watch(cartViewModelProvider);
    final canDiscount = ref.watch(canApplyDiscountsProvider);
    final business = ref.watch(currentBusinessProvider).valueOrNull;
    final fmt = NumberFormat.currency(
        symbol: '${business?.currency ?? 'USD'} ');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Point of Sale'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppConstants.routeDashboard),
        ),
        actions: [
          if (cart.items.isNotEmpty)
            TextButton.icon(
              onPressed: () => _confirmClearCart(context),
              icon: const Icon(Icons.delete_outline, color: Colors.white70),
              label: const Text('Clear',
                  style: TextStyle(color: Colors.white70)),
            ),
        ],
      ),
      body: Column(
        children: [
          // Barcode input row
          Container(
            color: Colors.grey.shade100,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _manualBarcodeCtrl,
                    decoration: InputDecoration(
                      hintText: 'Enter barcode manually...',
                      prefixIcon: const Icon(Icons.qr_code),
                      isDense: true,
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.send),
                        onPressed: () {
                          _onBarcodeInput(_manualBarcodeCtrl.text.trim());
                          _manualBarcodeCtrl.clear();
                        },
                      ),
                    ),
                    onSubmitted: (v) {
                      _onBarcodeInput(v.trim());
                      _manualBarcodeCtrl.clear();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _openScanner,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scan'),
                  style: ElevatedButton.styleFrom(
                      minimumSize: const Size(90, 48)),
                ),
              ],
            ),
          ),
          // Cart
          Expanded(
            child: cart.items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shopping_cart_outlined,
                            size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        Text('Cart is empty',
                            style:
                                Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text('Scan a barcode to add items',
                            style:
                                TextStyle(color: Colors.grey.shade600)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: cart.items.length,
                    itemBuilder: (_, i) => _CartItemCard(
                      item: cart.items[i],
                      canDiscount: canDiscount,
                      currency: business?.currency ?? 'USD',
                    ),
                  ),
          ),
          // Checkout panel
          if (cart.items.isNotEmpty)
            _CheckoutPanel(cart: cart, canDiscount: canDiscount, fmt: fmt),
        ],
      ),
    );
  }

  void _confirmClearCart(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Cart'),
        content: const Text('Remove all items from the cart?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(cartViewModelProvider.notifier).clearCart();
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _showReceiptDialog(SaleModel sale) {
    final business = ref.read(currentBusinessProvider).valueOrNull;
    final fmt = NumberFormat.currency(
        symbol: '${business?.currency ?? 'USD'} ');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                  color: AppTheme.successColor, shape: BoxShape.circle),
              child: const Icon(Icons.check, color: Colors.white),
            ),
            const SizedBox(width: 12),
            const Text('Sale Complete!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ReceiptRow('Payment', sale.paymentMethod.toUpperCase()),
            _ReceiptRow('Subtotal', fmt.format(sale.subtotal)),
            if (sale.discount > 0)
              _ReceiptRow('Discount', '- ${fmt.format(sale.discount)}'),
            const Divider(),
            _ReceiptRow('Total', fmt.format(sale.total), bold: true),
          ],
        ),
        actions: [
          PrintReceiptButton(sale: sale),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('New Sale'),
          ),
        ],
      ),
    );
  }
}

class _CartItemCard extends ConsumerWidget {
  final CartItem item;
  final bool canDiscount;
  final String currency;

  const _CartItemCard({
    required this.item,
    required this.canDiscount,
    required this.currency,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fmt = NumberFormat.currency(symbol: '$currency ');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.product.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(fmt.format(item.product.price),
                      style: const TextStyle(
                          color: AppTheme.primaryColor, fontSize: 13)),
                  if (item.discount > 0)
                    Text('Discount: - ${fmt.format(item.discount)}',
                        style: const TextStyle(
                            color: AppTheme.warningColor, fontSize: 12)),
                ],
              ),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => ref
                      .read(cartViewModelProvider.notifier)
                      .updateQuantity(item.product.id, item.quantity - 1),
                  color: AppTheme.errorColor,
                  iconSize: 22,
                ),
                SizedBox(
                  width: 36,
                  child: Text('${item.quantity}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => ref
                      .read(cartViewModelProvider.notifier)
                      .updateQuantity(item.product.id, item.quantity + 1),
                  color: AppTheme.successColor,
                  iconSize: 22,
                ),
              ],
            ),
            SizedBox(
              width: 80,
              child: Text(fmt.format(item.subtotal),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckoutPanel extends ConsumerWidget {
  final CartState cart;
  final bool canDiscount;
  final NumberFormat fmt;

  const _CheckoutPanel({
    required this.cart,
    required this.canDiscount,
    required this.fmt,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text('Payment:',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(width: 12),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['cash', 'card', 'mobile'].map((m) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(m.toUpperCase()),
                          selected: cart.paymentMethod == m,
                          onSelected: (_) => ref
                              .read(cartViewModelProvider.notifier)
                              .setPaymentMethod(m),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
          if (canDiscount) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Extra Discount:',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(width: 12),
                SizedBox(
                  width: 100,
                  child: TextField(
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    decoration: const InputDecoration(
                        isDense: true, hintText: '0.00', prefixText: '- '),
                    onChanged: (v) => ref
                        .read(cartViewModelProvider.notifier)
                        .setExtraDiscount(double.tryParse(v) ?? 0.0),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${cart.itemCount} items',
                  style: TextStyle(color: Colors.grey.shade600)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (cart.totalDiscount > 0)
                    Text('Discount: - ${fmt.format(cart.totalDiscount)}',
                        style: const TextStyle(
                            color: AppTheme.warningColor, fontSize: 12)),
                  Text('Total: ${fmt.format(cart.total)}',
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: cart.isProcessing
                  ? null
                  : () => ref
                      .read(cartViewModelProvider.notifier)
                      .completeSale(),
              icon: cart.isProcessing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: Text(
                  cart.isProcessing ? 'Processing...' : 'Complete Sale'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.successColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _ReceiptRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style), Text(value, style: style)],
      ),
    );
  }
}
