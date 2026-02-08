import 'package:flutter/material.dart';

/// 服务分类按钮
class ServiceCategoryButton extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const ServiceCategoryButton({
    super.key,
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.orange.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? Colors.orange.withOpacity(0.3) : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.orange.withOpacity(0.1)
                    : Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 20,
                color: isSelected ? Colors.orange : Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.orange : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 服务类型配置
class ServiceTypeConfig {
  final String key;
  final String title;
  final IconData icon;

  const ServiceTypeConfig({
    required this.key,
    required this.title,
    required this.icon,
  });

  static const List<ServiceTypeConfig> all = [
    ServiceTypeConfig(key: 'feeding', title: '上门喂养', icon: Icons.home),
    ServiceTypeConfig(key: 'walking', title: '遛狗服务', icon: Icons.directions_walk),
    ServiceTypeConfig(key: 'boarding', title: '家庭寄养', icon: Icons.location_on),
    ServiceTypeConfig(key: 'grooming', title: '洗护预约', icon: Icons.shower),
  ];
}
