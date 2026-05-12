import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/course_provider.dart';

class MembershipCardScreen extends StatefulWidget {
  const MembershipCardScreen({super.key});

  @override
  State<MembershipCardScreen> createState() => _MembershipCardScreenState();
}

class _MembershipCardScreenState extends State<MembershipCardScreen> {
  List<dynamic> _cards = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchCards();
    // 🌟 在父页面预拉取课程数据，确保详情页打开时数据已准备就绪
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CourseProvider>(context, listen: false).fetchCourses(null);
    });
  }

  Future<void> _fetchCards() async {
    try {
      final res = await ApiService.get('/cards?store_id=1&published_only=true');
      if (mounted) {
        setState(() {
          _cards = res['success'] ? (res['data'] ?? []) : [];
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('加载会员卡失败: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceColor,
      body: Stack(
        children: [
          // 🌟 视觉背景：Pencil 风格装饰球
          Positioned(
            top: -100, right: -50,
            child: Container(width: 300, height: 300, decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.05), shape: BoxShape.circle)),
          ),
          Positioned(
            bottom: 100, left: -100,
            child: Container(width: 400, height: 400, decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.03), shape: BoxShape.circle)),
          ),
          
          CustomScrollView(
            slivers: [
              const SliverAppBar(
                floating: true,
                pinned: true,
                backgroundColor: Colors.transparent,
                elevation: 0,
                centerTitle: false,
                title: Text('购卡中心', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
              ),
              _loading
                  ? const SliverFillRemaining(child: Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)))
                  : SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _buildV6CardItem(_cards[index]),
                          childCount: _cards.length,
                        ),
                      ),
                    ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildV6CardItem(Map<String, dynamic> card) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.7), // 🌟 玻璃拟态
        borderRadius: BorderRadius.circular(32), // 🌟 V6 标准圆角
        border: Border.all(color: Colors.white.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE2DED9).withOpacity(0.3),
            blurRadius: 30,
            offset: const Offset(0, 15),
          )
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showCardDetails(card),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      card['type'] == 'duration' ? '时效卡' : (card['type'] == 'count' ? '计次卡' : '储值卡'),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                card['name'] ?? '',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.textPrimary, letterSpacing: -0.5),
              ),
              const SizedBox(height: 8),
              Text(
                _getCardSubtext(card),
                style: TextStyle(fontSize: 14, color: AppTheme.textSecondary.withOpacity(0.8)),
              ),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RichText(
                    text: TextSpan(
                      children: [
                        const TextSpan(text: '¥ ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.primaryColor)),
                        TextSpan(
                          text: '${card['price']}',
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.primaryColor, letterSpacing: -1),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 48, height: 48,
                    decoration: const BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle),
                    child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getCardSubtext(Map<String, dynamic> card) {
    if (card['type'] == 'duration') return '有效期 ${card['validity_days']} 天，全场通用';
    if (card['type'] == 'count') return '共 ${card['total_count']} 次，不限时使用';
    return '储值余额 ¥${card['total_value']}';
  }

  void _showCardDetails(Map<String, dynamic> card) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CardDetailsSheet(card: card),
    );
  }
}

class _CardDetailsSheet extends StatefulWidget {
  final Map<String, dynamic> card;
  const _CardDetailsSheet({required this.card});

  @override
  State<_CardDetailsSheet> createState() => _CardDetailsSheetState();
}

class _CardDetailsSheetState extends State<_CardDetailsSheet> {
  bool _isPurchasing = false;

  @override
  Widget build(BuildContext context) {
    // 🌟 使用 Consumer 监听 CourseProvider，避免在 build 顶层直接触发更新逻辑
    return Consumer<CourseProvider>(
      builder: (context, courseProvider, child) {
// 🌟 匹配逻辑同步更新 (基于已修复的 Provider) 🌟
final List<dynamic> courses = courseProvider.courses;

// 解析绑定 ID
dynamic boundData = widget.card['bound_courses'];
List<String> boundIdStrings = [];

if (boundData is List) {
  boundIdStrings = boundData.map((e) => e.toString()).toList();
} else if (boundData is String && boundData.isNotEmpty) {
  try { 
    final decoded = jsonDecode(boundData);
    if (decoded is List) {
      boundIdStrings = decoded.map((e) => e.toString()).toList();
    }
  } catch(e) {}
}

List<String> applicableCourseNames = [];
if (boundIdStrings.isEmpty) {
  applicableCourseNames = ['全馆课程通用', '所有团课', '所有精品课'];
} else {
  // 精准名称映射
  applicableCourseNames = courses
      .where((c) {
        final cid = c['id']?.toString();
        return cid != null && boundIdStrings.contains(cid);
      })
      .map((c) => c['name']?.toString() ?? '未知课程')
      .toList();

  if (applicableCourseNames.isEmpty) {
    applicableCourseNames = courseProvider.loading 
        ? ['正在同步课程...'] 
        : ['指定课程有效 (请咨询客服)'];
  }
}

        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: const Color(0xFFEAE2DE), borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 24),
              // 虚拟卡视觉
              _buildVirtualCard(),
              const SizedBox(height: 32),
              const Text('会员权益说明', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
              const SizedBox(height: 16),
              _ruleItem('持卡期间享指定范围内课程预约权限'),
              _ruleItem('支持课程提前预约，锁定黄金练习位'),
              _ruleItem('尊享线下门店精修辅助器具使用权'),
              const SizedBox(height: 32),
              
              // 适用课程范围
              _buildApplicableScope(boundIdStrings, applicableCourseNames),
              
              const Divider(height: 40),
              // 支付栏
              _buildPaymentBar(),
            ],
          ),
        );
      }
    );
  }

  Widget _buildVirtualCard() {
    return Container(
      height: 180,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF332D2B), Color(0xFF5D5451)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: const Color(0xFF332D2B).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30, bottom: -30,
            child: Icon(Icons.spa, size: 150, color: Colors.white.withOpacity(0.05)),
          ),
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.card['name'], style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                    const SizedBox(height: 4),
                    Text(
                      widget.card['type'] == 'duration' ? 'TIME PASS' : (widget.card['type'] == 'count' ? 'COUNT PASS' : 'VALUE PASS'),
                      style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.card['type'] == 'duration' ? '${widget.card['validity_days']} DAYS' : (widget.card['type'] == 'count' ? '${widget.card['total_count']} TIMES' : 'BALANCE'),
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    const Text('TAITAI LIGHT', style: TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplicableScope(List<dynamic> boundIds, List<String> names) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(boundIds.isEmpty ? '全馆通用课程' : '指定适用课程', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
            if (boundIds.isNotEmpty)
              Text('${boundIds.length} 门课可用', style: const TextStyle(fontSize: 12, color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 100, // 限制高度防止溢出
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: names.map((name) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF0EBE8)),
                ),
                child: Text(name, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
              )).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('办卡费用', style: TextStyle(fontSize: 12, color: AppTheme.textMuted, fontWeight: FontWeight.bold)),
            Text('¥${widget.card['price']}', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.primaryColor)),
          ],
        ),
        ElevatedButton(
          onPressed: _isPurchasing ? null : _showConfirmDialog,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            minimumSize: const Size(180, 60),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 0,
          ),
          child: _isPurchasing 
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Text('立即办卡', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  void _showConfirmDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: const Text('确认购卡', style: TextStyle(fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('您正在办理：${widget.card['name']}'),
            const SizedBox(height: 8),
            Text('支付金额：¥${widget.card['price']}', style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
            const Text('温馨提示：购卡成功后将立即生效，请在有效期内完成练习。', style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () { Navigator.pop(context); _handlePurchase(); },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('确定支付', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _handlePurchase() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.memberPhone == null) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先登录后购卡')));
       return;
    }

    setState(() => _isPurchasing = true);
    try {
      final res = await ApiService.post('/cards/purchase', {
        'template_id': widget.card['id'],
        'payment_method': 'wechat'
      });

      if (res['success']) {
        if (!mounted) return;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('购卡成功！已放入您的卡包'), backgroundColor: Colors.green)
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? '购买失败'), backgroundColor: Colors.red)
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('网络连接失败')));
    } finally {
      if (mounted) setState(() => _isPurchasing = false);
    }
  }

  Widget _ruleItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, size: 18, color: AppTheme.primaryColor),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}
