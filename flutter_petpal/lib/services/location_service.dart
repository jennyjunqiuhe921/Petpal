import 'package:geolocator/geolocator.dart';

/// 位置服务 - 处理距离计算和定位
class LocationService {
  /// 计算两点之间的距离，返回格式化字符串
  ///
  /// 使用 Haversine 公式计算地球表面两点间的距离
  /// 输入: 用户经纬度 (userLat, userLng) 和服务者经纬度 (providerLat, providerLng)
  /// 输出: 格式化的距离字符串，如 "800m", "1.2km"
  static String calculateDistance(
    double userLat,
    double userLng,
    double providerLat,
    double providerLng,
  ) {
    // 使用 geolocator 包的 distanceBetween 方法计算距离（单位：米）
    final distanceInMeters = Geolocator.distanceBetween(
      userLat,
      userLng,
      providerLat,
      providerLng,
    );

    return formatDistance(distanceInMeters);
  }

  /// 格式化距离显示
  ///
  /// - 小于 1000m: 显示 "xxxm"
  /// - 大于等于 1000m: 显示 "x.xkm"
  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()}m';
    } else {
      final km = meters / 1000;
      // 保留一位小数
      return '${km.toStringAsFixed(1)}km';
    }
  }

  /// 获取当前位置
  static Future<Position?> getCurrentPosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    // 检查定位服务是否开启
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    // 检查定位权限
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return null;
    }

    // 获取当前位置
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  /// 计算并更新服务者列表中每个服务者的距离
  static void updateDistances(
    List<dynamic> providers,
    double userLat,
    double userLng,
  ) {
    for (var provider in providers) {
      provider.distanceText = calculateDistance(
        userLat,
        userLng,
        provider.latitude,
        provider.longitude,
      );
    }
  }

  /// 按距离排序服务者列表
  static void sortByDistance(
    List<dynamic> providers,
    double userLat,
    double userLng,
  ) {
    providers.sort((a, b) {
      final distA = Geolocator.distanceBetween(
        userLat,
        userLng,
        a.latitude,
        a.longitude,
      );
      final distB = Geolocator.distanceBetween(
        userLat,
        userLng,
        b.latitude,
        b.longitude,
      );
      return distA.compareTo(distB);
    });
  }
}
