class ProductModel {
  final String id;
  final String businessId;
  final String name;
  final String? barcode;
  final String? description;
  final double price;
  final double costPrice;
  final String? category;
  final String? imageUrl;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Joined inventory data (optional)
  final int? quantity;

  const ProductModel({
    required this.id,
    required this.businessId,
    required this.name,
    this.barcode,
    this.description,
    required this.price,
    required this.costPrice,
    this.category,
    this.imageUrl,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.quantity,
  });

  bool get isLowStock {
    if (quantity == null) return false;
    return quantity! <= 10; // default threshold; can be overridden
  }

  double get profitMargin => price > 0 ? ((price - costPrice) / price) * 100 : 0;

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
        id: json['id'] as String,
        businessId: json['business_id'] as String,
        name: json['name'] as String,
        barcode: json['barcode'] as String?,
        description: json['description'] as String?,
        price: (json['price'] as num).toDouble(),
        costPrice: (json['cost_price'] as num).toDouble(),
        category: json['category'] as String?,
        imageUrl: json['image_url'] as String?,
        isActive: json['is_active'] as bool? ?? true,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
        quantity: json['inventory'] is List
            ? ((json['inventory'] as List).isNotEmpty
                ? (json['inventory'] as List).first['quantity'] as int?
                : null)
            : json['inventory'] is Map
                ? (json['inventory'] as Map<String, dynamic>)['quantity'] as int?
                : null,
      );

  Map<String, dynamic> toInsertJson() => {
        'business_id': businessId,
        'name': name,
        'barcode': barcode,
        'description': description,
        'price': price,
        'cost_price': costPrice,
        'category': category,
        'image_url': imageUrl,
        'is_active': isActive,
      };

  ProductModel copyWith({
    String? name,
    String? barcode,
    String? description,
    double? price,
    double? costPrice,
    String? category,
    String? imageUrl,
    bool? isActive,
    int? quantity,
  }) =>
      ProductModel(
        id: id,
        businessId: businessId,
        name: name ?? this.name,
        barcode: barcode ?? this.barcode,
        description: description ?? this.description,
        price: price ?? this.price,
        costPrice: costPrice ?? this.costPrice,
        category: category ?? this.category,
        imageUrl: imageUrl ?? this.imageUrl,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
        updatedAt: updatedAt,
        quantity: quantity ?? this.quantity,
      );
}
