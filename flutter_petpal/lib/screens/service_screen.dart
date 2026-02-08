import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

import '../models/service_provider.dart';
import '../services/location_service.dart';
import '../services/supabase_service.dart';
import '../widgets/provider_card.dart';
import '../widgets/service_category_button.dart';
import 'provider_detail_screen.dart';
import 'pet_art_page.dart';

/// 服务页面 - 仿高德地图样式
class ServiceScreen extends StatefulWidget {
  const ServiceScreen({super.key});

  @override
  State<ServiceScreen> createState() => _ServiceScreenState();
}

class _ServiceScreenState extends State<ServiceScreen> {
  // 地图控制器
  final MapController _mapController = MapController();

  // 当前选中的服务类型
  String _selectedServiceType = 'feeding';

  // 用户位置（默认北京天安门）
  LatLng _userLocation = const LatLng(39.9042, 116.4074);

  // 服务者列表
  List<ServiceProvider> _providers = [];

  // 加载状态
  bool _isLoading = true;

  // DraggableSheet 控制器
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  @override
  void initState() {
    super.initState();
    _initLocation();
    _loadProviders();
  }

  /// 初始化定位
  Future<void> _initLocation() async {
    final position = await LocationService.getCurrentPosition();
    if (position != null && mounted) {
      setState(() {
        _userLocation = LatLng(position.latitude, position.longitude);
      });
      _mapController.move(_userLocation, 14);
      _loadProviders(); // 重新加载附近服务者
    }
  }

  /// 加载服务者数据
  Future<void> _loadProviders() async {
    setState(() => _isLoading = true);

    try {
      final providers = await SupabaseService.getServiceProviders(
        serviceType: _selectedServiceType,
      );

      // 计算每个服务者到用户的距离
      for (var provider in providers) {
        provider.distanceText = LocationService.calculateDistance(
          _userLocation.latitude,
          _userLocation.longitude,
          provider.latitude,
          provider.longitude,
        );
      }

      // 按距离排序
      LocationService.sortByDistance(
        providers,
        _userLocation.latitude,
        _userLocation.longitude,
      );

      if (mounted) {
        setState(() {
          _providers = providers;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('加载服务者失败: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 切换服务类型
  void _onServiceTypeChanged(String type) {
    if (_selectedServiceType != type) {
      setState(() => _selectedServiceType = type);
      _loadProviders();
    }
  }

  /// 点击服务者卡片
  void _onProviderTap(ServiceProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProviderDetailScreen(provider: provider),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 地图层
          _buildMap(),

          // 底部可拖拽面板
          _buildDraggableSheet(),

          // 顶部安全区域遮罩
          _buildTopGradient(),

        ],
      ),
    );
  }

  /// 构建地图
  Widget _buildMap() {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _userLocation,
        initialZoom: 14,
        minZoom: 10,
        maxZoom: 18,
      ),
      children: [
        // 地图瓦片层 - 使用 OpenStreetMap
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.petpal.app',
        ),

        // 标记层
        MarkerLayer(
          markers: [
            // 用户位置标记
            Marker(
              point: _userLocation,
              width: 60,
              height: 60,
              child: _buildUserMarker(),
            ),

            // 服务者位置标记
            ..._providers.map((p) => Marker(
                  point: LatLng(p.latitude, p.longitude),
                  width: 40,
                  height: 40,
                  child: _buildProviderMarker(p),
                )),
          ],
        ),
      ],
    );
  }

  /// 用户位置标记
  Widget _buildUserMarker() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.2),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Container(
          width: 16,
          height: 16,
          decoration: const BoxDecoration(
            color: Colors.blue,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  /// 服务者位置标记
  Widget _buildProviderMarker(ServiceProvider provider) {
    final colors = {
      'walking': Colors.green,
      'feeding': Colors.orange,
      'grooming': Colors.blue,
      'boarding': Colors.purple,
    };
    final color = colors[provider.serviceType] ?? Colors.grey;
    final icons = {
      'walking': Icons.directions_walk,
      'feeding': Icons.home,
      'grooming': Icons.shower,
      'boarding': Icons.location_on,
    };
    final icon = icons[provider.serviceType] ?? Icons.person;

    return GestureDetector(
      onTap: () => _onProviderTap(provider),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  /// 底部可拖拽面板
  Widget _buildDraggableSheet() {
    return DraggableScrollableSheet(
      controller: _sheetController,
      initialChildSize: 0.45,
      minChildSize: 0.2,
      maxChildSize: 0.9,
      snap: true,
      snapSizes: const [0.2, 0.45, 0.9],
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 10,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            children: [
              // 拖拽手柄
              _buildHandle(),

              // 服务分类按钮
              _buildServiceCategories(),

              // 魔法照相馆入口
              _buildMagicPhotoBanner(),

              // 列表标题
              _buildListHeader(),

              // 服务者列表
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _buildProviderList(scrollController),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 拖拽手柄
  Widget _buildHandle() {
    return Container(
      margin: const EdgeInsets.only(top: 12, bottom: 16),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  /// 服务分类按钮
  Widget _buildServiceCategories() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: ServiceTypeConfig.all.map((config) {
          return Expanded(
            child: ServiceCategoryButton(
              title: config.title,
              icon: config.icon,
              isSelected: _selectedServiceType == config.key,
              onTap: () => _onServiceTypeChanged(config.key),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// 魔法照相馆横条入口（Sheet 内部，分类按钮下方）
  Widget _buildMagicPhotoBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PetArtPage()),
          );
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF7C4DFF), Color(0xFFE040FB)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.purple.withOpacity(0.35),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Row(
            children: [
              Icon(Icons.auto_fix_high, color: Colors.white, size: 24),
              SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '✨ 魔法照相馆',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '上传宠物照片，一键生成艺术画',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              Spacer(),
              Icon(Icons.chevron_right, color: Colors.white70, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  /// 列表标题
  Widget _buildListHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            '附近服务',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          TextButton(
            onPressed: () {
              // TODO: 查看更多
            },
            child: Text(
              '查看更多',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 服务者列表
  Widget _buildProviderList(ScrollController controller) {
    if (_providers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              '附近暂无此类服务',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: controller,
      padding: const EdgeInsets.only(bottom: 100),
      itemCount: _providers.length,
      itemBuilder: (context, index) {
        final provider = _providers[index];
        return ProviderCard(
          provider: provider,
          onTap: () => _onProviderTap(provider),
        );
      },
    );
  }

  /// 顶部渐变遮罩
  Widget _buildTopGradient() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        height: MediaQuery.of(context).padding.top + 20,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withOpacity(0.8),
              Colors.white.withOpacity(0),
            ],
          ),
        ),
      ),
    );
  }
}
