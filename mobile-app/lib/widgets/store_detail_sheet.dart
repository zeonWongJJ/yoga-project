import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StoreDetailSheet extends StatelessWidget {
  final Map<String, dynamic> storeInfo;

  const StoreDetailSheet({super.key, required this.storeInfo});

  // 💡 绝杀修复：补上编译报错缺失的静态 show 方法
  static void show(BuildContext context, Map<String, dynamic> storeInfo) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StoreDetailSheet(storeInfo: storeInfo),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 24),
          Text(storeInfo['name'] ?? '门店详情', style: AppTheme.lightTheme.textTheme.titleLarge),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                _buildInfoRow(Icons.location_on, storeInfo['address'] ?? '上海市浦东新区'),
                const SizedBox(height: 16),
                _buildInfoRow(Icons.phone, storeInfo['phone'] ?? '13800138000'),
                const SizedBox(height: 16),
                _buildInfoRow(Icons.access_time, '09:00 - 21:00'),
              ],
            ),
          ),
          const Spacer(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('了解更多', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: AppTheme.lightTheme.textTheme.bodyLarge)),
      ],
    );
  }
}
