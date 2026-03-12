import 'product_model.dart';

class CartItem {
  final ProductModel product;
  final int quantity;
  final double discount;

  const CartItem({
    required this.product,
    required this.quantity,
    this.discount = 0.0,
  });

  double get subtotal => (product.price * quantity) - discount;

  CartItem copyWith({int? quantity, double? discount}) => CartItem(
        product: product,
        quantity: quantity ?? this.quantity,
        discount: discount ?? this.discount,
      );
}

class SaleItemModel {
  final String id;
  final String saleId;
  final String productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double discount;
  final double subtotal;

  const SaleItemModel({
    required this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.discount,
    required this.subtotal,
  });

  factory SaleItemModel.fromJson(Map<String, dynamic> json) => SaleItemModel(
        id: json['id'] as String,
        saleId: json['sale_id'] as String,
        productId: json['product_id'] as String,
        productName: json['product_name'] as String,
        quantity: json['quantity'] as int,
        unitPrice: (json['unit_price'] as num).toDouble(),
        discount: (json['discount'] as num).toDouble(),
        subtotal: (json['subtotal'] as num).toDouble(),
      );

  Map<String, dynamic> toInsertJson(String saleId) => {
        'sale_id': saleId,
        'product_id': productId,
        'product_name': productName,
        'quantity': quantity,
        'unit_price': unitPrice,
        'discount': discount,
        'subtotal': subtotal,
      };
}

class SaleModel {
  final String id;
  final String businessId;
  final String cashierId;
  final double subtotal;
  final double discount;
  final double total;
  final String paymentMethod;
  final String? notes;
  final DateTime createdAt;

  // Joined data
  final String? cashierName;
  final List<SaleItemModel> items;

  const SaleModel({
    required this.id,
    required this.businessId,
    required this.cashierId,
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.paymentMethod,
    this.notes,
    required this.createdAt,
    this.cashierName,
    this.items = const [],
  });

  factory SaleModel.fromJson(Map<String, dynamic> json) {
    final cashier = json['profiles'] as Map<String, dynamic>?;
    final itemsJson = json['sale_items'] as List<dynamic>?;
    return SaleModel(
      id: json['id'] as String,
      businessId: json['business_id'] as String,
      cashierId: json['cashier_id'] as String,
      subtotal: (json['subtotal'] as num).toDouble(),
      discount: (json['discount'] as num).toDouble(),
      total: (json['total'] as num).toDouble(),
      paymentMethod: json['payment_method'] as String,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      cashierName: cashier?['full_name'] as String?,
      items: itemsJson
              ?.map((e) => SaleItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
