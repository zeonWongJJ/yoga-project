import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../utils/page_background.dart';
import 'my_cards_screen.dart';
import 'my_bookings_screen.dart';
import 'edit_profile_screen.dart';
import 'member_agreements_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? userStats;
  bool isStatsLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshProfile();
    });
  }

  Future<void> _loadUserStats() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final phone = authProvider.memberPhone;
    if (phone == null) return;

    try {
      final res = await ApiService.get('/stats/user-footprint/$phone');
      if (res['success'] && mounted) {
        setState(() {
          userStats = res['data'];
          isStatsLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isStatsLoading = false);
    }
  }

  Future<void> _refreshProfile() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.getMemberInfo(); // 🌟 使用 provider 内置方法同步
    _loadUserStats();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final member = authProvider.member;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PageBackground(
        child: RefreshIndicator(
          onRefresh: _refreshProfile,
          color: AppTheme.primaryColor,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                backgroundColor: Colors.transparent,
                expandedHeight: 180,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: _buildHeader(member),
                ),
                actions: [
                  IconButton(
                    onPressed: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()));
                      _refreshProfile();
                    },
                    icon: const Icon(Icons.edit_note_rounded, color: Color(0xFF332D2B), size: 28),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      _buildPracticeDashboard(), // 🌟 V6 智策足迹看板
                      const SizedBox(height: 32),
                      _buildPremiumMenu(context),
                      const SizedBox(height: 32),
                      _buildLogoutButton(authProvider),
                      const SizedBox(height: 100), // 留白防止被底部导航遮挡
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 🌟 V6 智策足迹看板组件
  Widget _buildPracticeDashboard() {
    final totalBookings = userStats?['total_bookings'] ?? 0;
    final totalConsume = userStats?['total_consume'] ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, Color(0xFFFF9A7B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(color: AppTheme.primaryColor.withOpacity(0.2), blurRadius: 30, offset: const Offset(0, 15))
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('我的习练足迹', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                  Text('PRACTICE PATH', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                child: const Text('数据已同步', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _pathItem(totalBookings.toString(), '累计上课'),
              _pathItem('¥${totalConsume.toString()}', '累计消费'),
              _pathItem('RYT', '资质体系'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pathItem(String val, String label) {
    return Column(
      children: [
        Text(val, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -1)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildHeader(Map<String, dynamic>? member) {
    final avatar = member?['avatar'];
    final hasAvatar = avatar != null && avatar.toString().isNotEmpty;
    
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
      child: Row(
        children: [
          Hero(
            tag: 'avatar',
            child: CircleAvatar(
              radius: 40,
              backgroundColor: const Color(0xFFFEEDE5),
              backgroundImage: hasAvatar ? NetworkImage(avatar) : null,
              child: !hasAvatar ? Text(
                (member?['name'] != null && member!['name'].isNotEmpty) ? member['name'][0] : '?',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppTheme.primaryColor),
              ) : null,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  member?['name'] ?? '习练者',
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF332D2B)),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    member?['phone'] ?? 'ID: 未认证',
                    style: const TextStyle(color: AppTheme.primaryColor, fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumMenu(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isSigned = authProvider.member?['has_signed_contract'] == 1;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 40, offset: const Offset(0, 15))],
      ),
      child: Column(
        children: [
          _menuItem(context, Icons.credit_card_rounded, '我的卡包', '查看余额与使用记录', const MyCardsScreen()),
          _divider(),
          _menuItem(context, Icons.shopping_bag_outlined, '办理会员卡', '热门方案限时抢购', null, route: '/membership-center'),
          _divider(),
          _menuItem(context, Icons.calendar_today_rounded, '预约记录', '待修习与往期回顾', const MyBookingsScreen()),
          _divider(),
          _menuItem(context, Icons.accessibility_new_rounded, 'AI 体态测评', '正侧面照片生成体态参考报告', null, route: '/posture-assessment'),
          _divider(),
          _menuItem(context, Icons.assignment_turned_in_rounded, '我的协议', '查看并签署门店协议', const MemberAgreementsScreen()),
          _divider(),
          _menuItem(context, Icons.help_outline_rounded, '帮助中心', '常见问题与客服反馈', null),
        ],
      ),
    );
  }

  Widget _menuItem(BuildContext context, IconData icon, String title, String subtitle, Widget? target, {String? route}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFFFDFBF9), borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, color: AppTheme.primaryColor, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF332D2B))),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFFB5B0AE))),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Color(0xFFF0EBE8)),
      onTap: () {
        if (route != null) {
          Navigator.pushNamed(context, route);
        } else if (target != null) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => target));
        }
      },
    );
  }

  Widget _divider() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Divider(height: 1, color: const Color(0xFFF0EBE8).withOpacity(0.5)),
  );

  Widget _buildLogoutButton(AuthProvider auth) {
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: () => auth.logout(),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: const Text('退出登录', style: TextStyle(color: Color(0xFFB5B0AE), fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1)),
      ),
    );
  }
}
