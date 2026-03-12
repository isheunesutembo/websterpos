import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/product_model.dart';
import '../../shared/widgets/barcode_scanner_widget.dart';
import '../auth/viewmodel/auth_viewmodel.dart';
import 'viewmodel/products_viewmodel.dart';

class AddEditProductScreen extends ConsumerStatefulWidget {
  final ProductModel? product;

  const AddEditProductScreen({super.key, this.product});

  bool get isEditing => product != null;

  @override
  ConsumerState<AddEditProductScreen> createState() =>
      _AddEditProductScreenState();
}

class _AddEditProductScreenState
    extends ConsumerState<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _barcodeCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _costCtrl;
  late final TextEditingController _categoryCtrl;
  late final TextEditingController _qtyCtrl;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _barcodeCtrl = TextEditingController(text: p?.barcode ?? '');
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _priceCtrl =
        TextEditingController(text: p != null ? p.price.toString() : '');
    _costCtrl =
        TextEditingController(text: p != null ? p.costPrice.toString() : '');
    _categoryCtrl = TextEditingController(text: p?.category ?? '');
    _qtyCtrl =
        TextEditingController(text: p?.quantity?.toString() ?? '0');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _barcodeCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _costCtrl.dispose();
    _categoryCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanBarcode() async {
    final barcode =
        await ScannerDialog.show(context, title: 'Scan Product Barcode');
    if (barcode != null) setState(() => _barcodeCtrl.text = barcode);
  }

  @override
  Widget build(BuildContext context) {
    // Listen for save result from ViewModel
    ref.listen<ProductsState>(productsViewModelProvider, (_, next) {
      if (next.saveSuccess == true) {
        ref.read(productsViewModelProvider.notifier).clearSaveSuccess();
        Navigator.of(context).pop();
      }
      if (next.saveSuccess == false && next.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${next.error}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    });

    final isLoading = ref.watch(
        productsViewModelProvider.select((s) => s.isLoading));
    final categories = ref.watch(productCategoriesProvider);
    final profile = ref.watch(currentUserProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Product' : 'Add Product'),
        actions: [
          TextButton(
            onPressed: isLoading
                ? null
                : () {
                    if (_formKey.currentState!.validate()) {
                      final businessId = profile?.businessId;
                      if (businessId == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('No business linked to your account. Please contact your administrator.'),
                            backgroundColor: AppTheme.errorColor,
                          ),
                        );
                        return;
                      }
                      ref
                          .read(productsViewModelProvider.notifier)
                          .saveProduct(
                            existing: widget.product,
                            businessId: businessId,
                            name: _nameCtrl.text.trim(),
                            price: double.tryParse(_priceCtrl.text) ?? 0.0,
                            costPrice:
                                double.tryParse(_costCtrl.text) ?? 0.0,
                            barcode: _barcodeCtrl.text.trim(),
                            description: _descCtrl.text.trim(),
                            category: _categoryCtrl.text.trim(),
                            initialQuantity:
                                int.tryParse(_qtyCtrl.text) ?? 0,
                          );
                    }
                  },
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Save',
                    style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionLabel('Basic Information'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Product Name *',
                  prefixIcon: Icon(Icons.label_outline),
                ),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _barcodeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Barcode',
                        prefixIcon: Icon(Icons.qr_code),
                        hintText: 'Scan or enter manually',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _scanBarcode,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Scan'),
                    style: ElevatedButton.styleFrom(
                        minimumSize: const Size(100, 52)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  prefixIcon: Icon(Icons.description_outlined),
                ),
              ),
              const SizedBox(height: 12),
              Autocomplete<String>(
                initialValue: TextEditingValue(text: _categoryCtrl.text),
                optionsBuilder: (value) {
                  if (value.text.isEmpty) return categories;
                  return categories.where(
                    (c) =>
                        c.toLowerCase().contains(value.text.toLowerCase()),
                  );
                },
                onSelected: (v) => _categoryCtrl.text = v,
                fieldViewBuilder: (ctx, ctrl, node, _) {
                  ctrl.text = _categoryCtrl.text;
                  ctrl.addListener(() => _categoryCtrl.text = ctrl.text);
                  return TextFormField(
                    controller: ctrl,
                    focusNode: node,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              const _SectionLabel('Pricing'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Selling Price *',
                        prefixIcon: Icon(Icons.sell_outlined),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        if (double.tryParse(v) == null) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _costCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Cost Price',
                        prefixIcon: Icon(Icons.price_check_outlined),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const _SectionLabel('Initial Stock'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Quantity in Stock',
                  prefixIcon: Icon(Icons.inventory_outlined),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return null;
                  if (int.tryParse(v) == null) return 'Enter a whole number';
                  return null;
                },
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  const _SectionLabel(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
    );
  }
}
