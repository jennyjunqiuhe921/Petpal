/// 服务者数据模型
class ServiceProvider {
  final String id;
  final String name;
  final String? avatarUrl;
  final double latitude;
  final double longitude;
  final String serviceType;
  final double price;
  final double rating;
  final List<String> tags;
  final String? description;
  final String? experience;
  final bool isActive;

  // 运行时计算的距离（不存储在数据库）
  String? distanceText;

  ServiceProvider({
    required this.id,
    required this.name,
    this.avatarUrl,
    required this.latitude,
    required this.longitude,
    required this.serviceType,
    required this.price,
    required this.rating,
    this.tags = const [],
    this.description,
    this.experience,
    this.isActive = true,
    this.distanceText,
  });

  /// 从 Supabase JSON 创建
  factory ServiceProvider.fromJson(Map<String, dynamic> json) {
    return ServiceProvider(
      id: json['id'] as String,
      name: json['name'] as String,
      avatarUrl: json['avatar_url'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      serviceType: json['service_type'] as String,
      price: (json['price'] as num).toDouble(),
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? [],
      description: json['description'] as String?,
      experience: json['experience'] as String?,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'avatar_url': avatarUrl,
      'latitude': latitude,
      'longitude': longitude,
      'service_type': serviceType,
      'price': price,
      'rating': rating,
      'tags': tags,
      'description': description,
      'experience': experience,
      'is_active': isActive,
    };
  }

  /// 服务类型的中文名
  String get serviceTypeName {
    switch (serviceType) {
      case 'walking':
        return '遛狗服务';
      case 'feeding':
        return '上门喂养';
      case 'grooming':
        return '洗护美容';
      case 'boarding':
        return '家庭寄养';
      default:
        return '其他服务';
    }
  }

  /// 服务类型的图标
  String get serviceTypeIcon {
    switch (serviceType) {
      case 'walking':
        return '🚶';
      case 'feeding':
        return '🏠';
      case 'grooming':
        return '🛁';
      case 'boarding':
        return '🏡';
      default:
        return '⭐';
    }
  }
}
