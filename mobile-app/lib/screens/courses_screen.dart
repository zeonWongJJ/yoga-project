import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/course_provider.dart';
import '../theme/app_theme.dart';
import '../utils/page_background.dart';
import '../services/api_service.dart';
import '../config/app_config.dart';
import '../pages/booking/booking_detail_page.dart';

/**
 * 智策 V6 课程大厅 (Courses Screen - 精瓷旗舰版)
 * 展示馆内所有课程体系，点击进入详情约课
 */
class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  int? _activeCatId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<CourseProvider>(context, listen: false);
      provider.fetchCategories();
      provider.fetchCourses();
    });
  }

  String _patchUrl(String? url) {
    if (url == null || url.isEmpty) return 'https://picsum.photos/400/300?random=yoga';
    if (url.startsWith('http')) return url;
    return '${AppConfig.assetBaseUrl}${url.startsWith('/') ? '' : '/'}$url';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('发现好课', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF332D2B))),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: PageBackground(
        child: Column(
          children: [
            // 1. 分类筛选药丸
            _buildCategoryFilter(),
            
            // 2. 课程列表
            Expanded(
              child: Consumer<CourseProvider>(
                builder: (context, provider, _) {
                  if (provider.loading) return const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor));
                  
                  final list = _activeCatId == null 
                    ? provider.courses 
                    : provider.courses.where((c) => c['category_id'] == _activeCatId).toList();

                  if (list.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.spa_outlined, size: 60, color: AppTheme.primaryColor.withOpacity(0.1)),
                          const SizedBox(height: 16),
                          const Text('暂无相关课程', style: TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
                    physics: const BouncingScrollPhysics(),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final c = list[index];
                      return _buildCourseCard(c, index);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return Consumer<CourseProvider>(
      builder: (context, provider, _) {
        return Container(
          height: 50,
          margin: const EdgeInsets.symmetric(vertical: 16),
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            children: [
              _filterPill(null, '全部课程'),
              ...provider.categories.map((cat) => _filterPill(cat['id'], cat['name'])),
            ],
          ),
        );
      },
    );
  }

  Widget _filterPill(int? id, String label) {
    final isSelected = _activeCatId == id;
    return GestureDetector(
      onTap: () => setState(() => _activeCatId = id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected ? [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))] : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(color: isSelected ? Colors.white : AppTheme.textSecondary, fontWeight: FontWeight.w800, fontSize: 13),
        ),
      ),
    );
  }

  Widget _buildCourseCard(Map<String, dynamic> c, int index) {
    return GestureDetector(
      onTap: () => _goDetail(c),
      child: Container(
        margin: const EdgeInsets.only(bottom: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 10))],
          border: Border.all(color: Colors.white),
        ),
        child: Column(
          children: [
            // 课程大图
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              child: Stack(
                children: [
                  Image.network(_patchUrl(c['cover_url'] ?? c['image']), height: 180, width: double.infinity, fit: BoxFit.cover),
                  Positioned(
                    top: 16, left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white24)),
                      child: Text(c['type'] == 'group' ? '团课' : '私教', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
            // 内容区
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(c['name'] ?? '', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
                      Text('¥${c['base_price']}/节', style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w900, fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(c['description'] ?? '点击查看详细课程大纲与排课信息', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.5)),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _tag(Icons.timer_rounded, '${c['duration']}min'),
                      const SizedBox(width: 12),
                      _tag(Icons.layers_rounded, 'L${c['difficulty'] ?? 1} 难度'),
                      const Spacer(),
                      const Text('立即详情', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w900, fontSize: 13)),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppTheme.primaryColor),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: (index * 100).ms).slideY(begin: 0.1);
  }

  Widget _tag(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: const Color(0xFFF9F8F6), borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Icon(icon, size: 12, color: AppTheme.textMuted),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _goDetail(Map<String, dynamic> c) async {
    // 🌟 这里我们要寻找该课程对应的下一个排期
    // 逻辑：如果这个课有排期，就进预约页，如果没有，就进介绍页
    // 为了满足您的需求，我们这里优先去查这个课程的“最近一次排期”
    final res = await ApiService.get('/schedules?course_id=${c['id']}');
    if (!mounted) return;
    
    if (res['success'] && (res['data'] as List).isNotEmpty) {
      // 进到我们刚才重写的沉浸式详情页 (里面包含选卡逻辑)
      Navigator.push(context, MaterialPageRoute(builder: (_) => BookingDetailPage(schedule: res['data'][0])));
    } else {
      // 如果没有排期，弹窗提示
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('该课程暂无排期，敬请期待')));
    }
  }
}
