import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:carousel_slider/carousel_slider.dart';
import '../theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/dynamics_provider.dart';
import '../services/api_service.dart';
import '../config/app_config.dart';
import '../pages/dynamics/dynamics_detail_page.dart';

/**
 * 智策 V6 移动端首页 (Home Content - 修复增强版)
 */
class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  List<dynamic> banners = [];
  List<dynamic> teachers = [];
  List<String> homeLayout = ['banners', 'booking_card', 'dynamics', 'teachers'];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  // 🌟 URL 智能补全助手
  String _patchUrl(String? url) {
    if (url == null || url.isEmpty) return 'https://picsum.photos/800/400?random=1';
    if (url.startsWith('http')) return url;
    return '${AppConfig.assetBaseUrl}${url.startsWith('/') ? '' : '/'}$url';
  }

  Future<void> _loadAllData() async {
    if (!mounted) return;
    setState(() => isLoading = true);
    
    try {
      final responses = await Future.wait([
        ApiService.get('/banners?store_id=1'), // 后端默认 1 号店
        ApiService.get('/staff?is_teacher=1'),
        ApiService.get('/stores/1'), // 获取门店装修配置
      ]);

      if (mounted) {
        setState(() {
          banners = responses[0]['data'] ?? [];
          teachers = (responses[1]['data'] as List? ?? []).take(5).toList();
          
          // 解析动态布局
          final storeData = responses[2]['data'];
          if (storeData != null && storeData['home_layout'] != null) {
            final layout = storeData['home_layout'];
            if (layout is List) {
              homeLayout = List<String>.from(layout);
            } else if (layout is String) {
              try {
                final decoded = jsonDecode(layout);
                if (decoded is List) {
                  homeLayout = List<String>.from(decoded);
                }
              } catch (e) {
                debugPrint('解析布局 JSON 失败: $e');
              }
            }
            // 兜底：如果装修里没包含 teachers，我们手动加在最后
            if (!homeLayout.contains('teachers')) {
              homeLayout.add('teachers');
            }
          }
          
          isLoading = false;
        });
      }
      // 异步加载动态
      Provider.of<DynamicsProvider>(context, listen: false).fetchDynamics();
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = Provider.of<AuthProvider>(context).member;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          AppTheme.buildDecoBlobs(context),
          RefreshIndicator(
            onRefresh: _loadAllData,
            color: AppTheme.primaryColor,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // 1. 顶部状态栏 (固定在最上方)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('WELCOME BACK', style: TextStyle(fontSize: 10, color: AppTheme.textMuted, fontWeight: FontWeight.w900, letterSpacing: 2)),
                            const SizedBox(height: 4),
                            Text(member?['name'] ?? '习练者', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: AppTheme.softShadow),
                          child: const Icon(Icons.notifications_none_rounded, size: 22),
                        ),
                      ],
                    ),
                  ),
                ),

                // 2. 动态渲染装修组件
                ...homeLayout.map((type) => _buildSliverByComponentType(type)).toList(),

                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverByComponentType(String type) {
    switch (type) {
      case 'banners':
        return SliverToBoxAdapter(child: _buildBannerSection());
      case 'booking_card':
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
            child: _buildBookingHero(context),
          ),
        );
      case 'dynamics':
        return SliverToBoxAdapter(child: _buildDynamicsSection());
      case 'teachers':
        return SliverToBoxAdapter(child: _buildTeachersSection());
      default:
        return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
  }

  Widget _buildBannerSection() {
    if (banners.isEmpty && !isLoading) {
      // 兜底图防止页面空洞
      return Container(
        height: 160, margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(color: const Color(0xFFF0EBE8), borderRadius: BorderRadius.circular(24)),
        child: const Center(child: Icon(Icons.image_outlined, color: AppTheme.textMuted)),
      );
    }
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: CarouselSlider(
        options: CarouselOptions(
          height: 160, viewportFraction: 0.9, enlargeCenterPage: true, autoPlay: true,
        ),
        items: banners.map((b) {
          final imgUrl = _patchUrl(b['image_url'] ?? b['image']);
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              image: DecorationImage(image: NetworkImage(imgUrl), fit: BoxFit.cover),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBookingHero(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(36),
        boxShadow: AppTheme.v6Glow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('开启今日修习', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text('FIND YOUR INNER PEACE', style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, '/schedule'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white, foregroundColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0, padding: const EdgeInsets.symmetric(horizontal: 24),
                  ),
                  child: const Text('立即预约', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
          Icon(Icons.spa_rounded, size: 80, color: Colors.white.withOpacity(0.2)),
        ],
      ),
    );
  }

  Widget _buildDynamicsSection() {
    return Consumer<DynamicsProvider>(
      builder: (context, provider, _) {
        if (provider.dynamics.isEmpty) return const SizedBox.shrink();
        final item = provider.dynamics.first;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('门店动态', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
                  TextButton(onPressed: () => Navigator.pushNamed(context, '/dynamics'), child: const Text('查看全部', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.bold))),
                ],
              ),
            ),
            GestureDetector(
              // 🌟 修正：添加点击进入详情页
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DynamicsDetailPage(dynamicId: item['id']))),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20)]),
                child: Row(
                  children: [
                    ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(_patchUrl(item['video_cover'] ?? (item['images'] is List ? item['images'][0] : null)), width: 64, height: 64, fit: BoxFit.cover)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item['title'] ?? '无标题', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          const SizedBox(height: 4),
                          Text(item['content'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFFF0EBE8)),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTeachersSection() {
    // 🌟 修正：只有当接口完全没返回数据时才显示占位符
    if (teachers.isEmpty && !isLoading) {
      return const SizedBox.shrink(); // 或者显示加载状态
    }
    
    final displayList = teachers.isNotEmpty ? teachers : [];
    if (displayList.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 32, 24, 16),
          child: Row(children: [Text('名师推荐', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary))]),
        ),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: displayList.length,
            itemBuilder: (context, index) {
              final t = displayList[index];
              final String? avatar = t['avatar'];
              final String name = t['name'] ?? '瑜伽老师';
              
              return Container(
                width: 80, margin: const EdgeInsets.only(right: 20),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 30, 
                      backgroundColor: const Color(0xFFFDF6F2), 
                      backgroundImage: (avatar != null && avatar.isNotEmpty) 
                          ? NetworkImage(_patchUrl(avatar)) 
                          : null,
                      child: (avatar == null || avatar.isEmpty) 
                          ? const Text('🧘', style: TextStyle(fontSize: 24)) 
                          : null,
                    ),
                    const SizedBox(height: 8),
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
