class UserProfile {
  final String id;
  final String email;
  final String fullName;
  final String role;
  final String? businessId;
  final String? avatarUrl;
  final DateTime createdAt;

  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.businessId,
    this.avatarUrl,
    required this.createdAt,
  });

  bool get isOwner => role == 'owner';
  bool get isCashier => role == 'cashier';

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as String,
        email: json['email'] as String,
        fullName: json['full_name'] as String,
        role: json['role'] as String,
        businessId: json['business_id'] as String?,
        avatarUrl: json['avatar_url'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'full_name': fullName,
        'role': role,
        'business_id': businessId,
        'avatar_url': avatarUrl,
        'created_at': createdAt.toIso8601String(),
      };

  UserProfile copyWith({
    String? fullName,
    String? avatarUrl,
    String? businessId,
  }) =>
      UserProfile(
        id: id,
        email: email,
        fullName: fullName ?? this.fullName,
        role: role,
        businessId: businessId ?? this.businessId,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        createdAt: createdAt,
      );
}

class Business {
  final String id;
  final String name;
  final String? ownerId;
  final int lowStockThreshold;
  final String currency;
  final DateTime createdAt;

  const Business({
    required this.id,
    required this.name,
    this.ownerId,
    required this.lowStockThreshold,
    required this.currency,
    required this.createdAt,
  });

  factory Business.fromJson(Map<String, dynamic> json) => Business(
        id: json['id'] as String,
        name: json['name'] as String,
        ownerId: json['owner_id'] as String?,
        lowStockThreshold: json['low_stock_threshold'] as int? ?? 10,
        currency: json['currency'] as String? ?? 'USD',
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'owner_id': ownerId,
        'low_stock_threshold': lowStockThreshold,
        'currency': currency,
        'created_at': createdAt.toIso8601String(),
      };
}
