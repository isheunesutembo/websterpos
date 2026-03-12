class InventoryModel {
  final String id;
  final String productId;
  final String businessId;
  final int quantity;
  final int? lowStockThreshold;
  final DateTime updatedAt;

  // Joined product data (optional)
  final String? productName;
  final String? productBarcode;
  final String? productCategory;
  final double? productPrice;

  const InventoryModel({
    required this.id,
    required this.productId,
    required this.businessId,
    required this.quantity,
    this.lowStockThreshold,
    required this.updatedAt,
    this.productName,
    this.productBarcode,
    this.productCategory,
    this.productPrice,
  });

  bool isLowStock(int businessThreshold) {
    final threshold = lowStockThreshold ?? businessThreshold;
    return quantity <= threshold;
  }

  factory InventoryModel.fromJson(Map<String, dynamic> json) {
    final product = json['products'] as Map<String, dynamic>?;
    return InventoryModel(
      id: json['id'] as String,
      productId: json['product_id'] as String,
      businessId: json['business_id'] as String,
      quantity: json['quantity'] as int,
      lowStockThreshold: json['low_stock_threshold'] as int?,
      updatedAt: DateTime.parse(json['updated_at'] as String),
      productName: product?['name'] as String?,
      productBarcode: product?['barcode'] as String?,
      productCategory: product?['category'] as String?,
      productPrice: product != null ? (product['price'] as num?)?.toDouble() : null,
    );
  }
}

class InventoryAlert {
  final String id;
  final String businessId;
  final String productId;
  final int currentQuantity;
  final int threshold;
  final bool isResolved;
  final DateTime createdAt;
  final DateTime? resolvedAt;

  // Joined product data
  final String? productName;

  const InventoryAlert({
    required this.id,
    required this.businessId,
    required this.productId,
    required this.currentQuantity,
    required this.threshold,
    required this.isResolved,
    required this.createdAt,
    this.resolvedAt,
    this.productName,
  });

  factory InventoryAlert.fromJson(Map<String, dynamic> json) {
    final product = json['products'] as Map<String, dynamic>?;
    return InventoryAlert(
      id: json['id'] as String,
      businessId: json['business_id'] as String,
      productId: json['product_id'] as String,
      currentQuantity: json['current_quantity'] as int,
      threshold: json['threshold'] as int,
      isResolved: json['is_resolved'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      resolvedAt: json['resolved_at'] != null
          ? DateTime.parse(json['resolved_at'] as String)
          : null,
      productName: product?['name'] as String?,
    );
  }
}
