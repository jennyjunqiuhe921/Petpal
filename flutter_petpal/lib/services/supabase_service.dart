import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/service_provider.dart';

/// Supabase 服务
class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;

  /// 获取所有活跃的服务者
  static Future<List<ServiceProvider>> getServiceProviders({
    String? serviceType,
  }) async {
    var query = client
        .from('service_providers')
        .select()
        .eq('is_active', true);

    if (serviceType != null) {
      query = query.eq('service_type', serviceType);
    }

    final response = await query.order('rating', ascending: false);

    return (response as List)
        .map((json) => ServiceProvider.fromJson(json))
        .toList();
  }

  /// 根据 ID 获取单个服务者
  static Future<ServiceProvider?> getServiceProviderById(String id) async {
    final response = await client
        .from('service_providers')
        .select()
        .eq('id', id)
        .single();

    return ServiceProvider.fromJson(response);
  }

  /// 获取附近的服务者（简单实现，实际应使用 PostGIS）
  static Future<List<ServiceProvider>> getNearbyProviders({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
    String? serviceType,
  }) async {
    // 简单的经纬度范围过滤（约 1 度 = 111km）
    final latDelta = radiusKm / 111.0;
    final lngDelta = radiusKm / (111.0 * 0.7); // 纬度修正

    var query = client
        .from('service_providers')
        .select()
        .eq('is_active', true)
        .gte('latitude', latitude - latDelta)
        .lte('latitude', latitude + latDelta)
        .gte('longitude', longitude - lngDelta)
        .lte('longitude', longitude + lngDelta);

    if (serviceType != null) {
      query = query.eq('service_type', serviceType);
    }

    final response = await query;

    return (response as List)
        .map((json) => ServiceProvider.fromJson(json))
        .toList();
  }
}
