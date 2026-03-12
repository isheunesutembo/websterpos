class CashierPermissions {
  final String id;
  final String businessId;
  final String cashierId;
  final bool canAddProducts;
  final bool canEditProducts;
  final bool canDeleteProducts;
  final bool canViewReports;
  final bool canApplyDiscounts;
  final bool canManageInventory;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CashierPermissions({
    required this.id,
    required this.businessId,
    required this.cashierId,
    required this.canAddProducts,
    required this.canEditProducts,
    required this.canDeleteProducts,
    required this.canViewReports,
    required this.canApplyDiscounts,
    required this.canManageInventory,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CashierPermissions.defaults({
    required String businessId,
    required String cashierId,
  }) =>
      CashierPermissions(
        id: '',
        businessId: businessId,
        cashierId: cashierId,
        canAddProducts: false,
        canEditProducts: false,
        canDeleteProducts: false,
        canViewReports: false,
        canApplyDiscounts: false,
        canManageInventory: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

  factory CashierPermissions.fromJson(Map<String, dynamic> json) =>
      CashierPermissions(
        id: json['id'] as String,
        businessId: json['business_id'] as String,
        cashierId: json['cashier_id'] as String,
        canAddProducts: json['can_add_products'] as bool? ?? false,
        canEditProducts: json['can_edit_products'] as bool? ?? false,
        canDeleteProducts: json['can_delete_products'] as bool? ?? false,
        canViewReports: json['can_view_reports'] as bool? ?? false,
        canApplyDiscounts: json['can_apply_discounts'] as bool? ?? false,
        canManageInventory: json['can_manage_inventory'] as bool? ?? false,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );

  Map<String, dynamic> toUpsertJson() => {
        'business_id': businessId,
        'cashier_id': cashierId,
        'can_add_products': canAddProducts,
        'can_edit_products': canEditProducts,
        'can_delete_products': canDeleteProducts,
        'can_view_reports': canViewReports,
        'can_apply_discounts': canApplyDiscounts,
        'can_manage_inventory': canManageInventory,
      };

  CashierPermissions copyWith({
    bool? canAddProducts,
    bool? canEditProducts,
    bool? canDeleteProducts,
    bool? canViewReports,
    bool? canApplyDiscounts,
    bool? canManageInventory,
  }) =>
      CashierPermissions(
        id: id,
        businessId: businessId,
        cashierId: cashierId,
        canAddProducts: canAddProducts ?? this.canAddProducts,
        canEditProducts: canEditProducts ?? this.canEditProducts,
        canDeleteProducts: canDeleteProducts ?? this.canDeleteProducts,
        canViewReports: canViewReports ?? this.canViewReports,
        canApplyDiscounts: canApplyDiscounts ?? this.canApplyDiscounts,
        canManageInventory: canManageInventory ?? this.canManageInventory,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );
}
