import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/dynamics_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/page_background.dart';
import '../pages/dynamics/dynamics_detail_page.dart';
import '../theme/app_theme.dart';
import 'dart:convert';
import 'dart:ui';

class DynamicsScreen extends StatefulWidget {
  const DynamicsScreen({super.key});

  @override
  State<DynamicsScreen> createState() => _DynamicsScreenState();
}

class _DynamicsScreenState extends State<DynamicsScreen> {
  @override
  void initState() {
    super.initState();
    _loadDynamics();
  }

  void _loadDynamics() {
    Provider.of<DynamicsProvider>(context, listen: false).fetchDynamics();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '精彩发现', 
          style: TextStyle(
            fontSize: 26, 
            fontWeight: FontWeight.w900, 
            color: Color(0xFF332D2B), 
            fontFamily: 'Playfair Display'
          )
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: _loadDynamics, 
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.refresh_rounded, color: AppTheme.primaryColor, size: 20),
            )
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: PageBackground(
        child: Consumer<DynamicsProvider>(
          builder: (context, provider, child) {
            if (provider.loading) return const Center(child: CircularProgressIndicator());
            if (provider.dynamics.isEmpty) {
              return const Center(child: Text('精彩内容即将呈现', style: TextStyle(color: Color(0xFFB5B0AE), fontSize: 16)));
            }
            return RefreshIndicator(
              onRefresh: () async => _loadDynamics(),
              color: AppTheme.primaryColor,
              displacement: 120, // Adjust for extended header
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 110, 20, 120),
                physics: const BouncingScrollPhysics(),
                itemCount: provider.dynamics.length,
                itemBuilder: (context, index) {
                  final item = provider.dynamics[index];
                  return _buildV5GalleryCard(item, index)
                      .animate()
                      .fadeIn(duration: 400.ms, delay: (index * 80).ms)
                      .slideY(begin: 0.05);
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildV5GalleryCard(Map<String, dynamic> item, int index) {
    List<String> images = [];
    try {
      if (item['images'] != null && item['images'] is String) {
        images = List<String>.from(jsonDecode(item['images']));
      } else if (item['images'] is List) {
        images = List<String>.from(item['images']);
      }
    } catch (e) {
      debugPrint('解析动态图片失败: \$e');
    }
    final isVideo = (item['type'] ?? 1).toString() != '1';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.04), blurRadius: 30, offset: const Offset(0, 12))],
      ),
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DynamicsDetailPage(dynamicId: item['id']))),
        borderRadius: BorderRadius.circular(32),
        child: Column(
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  child: Image.network(
                    images.isNotEmpty ? images[0] : (item['video_cover'] ?? 'https://picsum.photos/600/400?random=$index'),
                    height: 240, width: double.infinity, fit: BoxFit.cover,
                  ),
                ),
                if (isVideo)
                  Positioned.fill(
                    child: Center(
                      child: ClipOval(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            color: Colors.black26,
                            child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 40),
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: 16, left: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(12)),
                    child: Text(item['type'] == 3 ? '跟练课程' : (isVideo ? '视频动态' : '生活瞬间'), style: const TextStyle(color: AppTheme.primaryColor, fontSize: 10, fontWeight: FontWeight.w900)),
                  ),
                ),
                // 🌟 新增：多图标识
                if (!isVideo && images.length > 1)
                  Positioned(
                    top: 16, right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        children: [
                          const Icon(Icons.image_rounded, color: Colors.white, size: 12),
                          const SizedBox(width: 4),
                          Text('${images.length}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF332D2B))),
                  const SizedBox(height: 10),
                  Text(item['content'] ?? '', style: const TextStyle(fontSize: 14, color: Color(0xFF7A7471), height: 1.6), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const CircleAvatar(radius: 12, backgroundColor: AppTheme.primaryColor, child: Icon(Icons.spa_rounded, size: 14, color: Colors.white)),
                      const SizedBox(width: 10),
                      const Text('太太之光 官方', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      _buildPill(Icons.favorite_rounded, '${item['like_count_actual'] ?? 0}'),
                      const SizedBox(width: 8),
                      _buildPill(Icons.chat_bubble_rounded, '${item['comment_count_actual'] ?? 0}'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPill(IconData icon, String count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xFFFDF6F2), borderRadius: BorderRadius.circular(12)),
      child: Row(children: [Icon(icon, size: 14, color: AppTheme.primaryColor), const SizedBox(width: 4), Text(count, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800))]),
    );
  }
}
