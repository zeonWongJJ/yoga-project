import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:convert';
import 'dart:ui';
import '../../../config/app_config.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/api_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/page_background.dart';
import '../../screens/contract_sign_screen.dart';
import '../../screens/member_agreements_screen.dart';

/**
 * 智策 V6 约课详情页 (Booking Detail - 旗舰稳健版)
 * 彻底修复：括号匹配错误、通用卡识别逻辑、协议同步
 */
class BookingDetailPage extends StatefulWidget {
  final Map<String, dynamic> schedule;

  const BookingDetailPage({super.key, required this.schedule});

  @override
  State<BookingDetailPage> createState() => _BookingDetailPageState();
}

class _BookingDetailPageState extends State<BookingDetailPage> {
  bool _loadingCards = true;
  List<dynamic> _myCards = [];
  int? _selectedCardId;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _refreshFullData();
  }

  Future<void> _refreshFullData() async {
    if (!mounted) return;
    setState(() => _loadingCards = true);
    
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.getMemberInfo();
    
    if (auth.memberPhone == null) {
      setState(() => _loadingCards = false);
      return;
    }

    try {
      final res = await ApiService.get('/members/${auth.memberPhone}/cards');
      if (res['success'] && mounted) {
        var rawList = res['data'];
        if (rawList is Map && rawList['list'] != null) rawList = rawList['list'];
        
        setState(() {
          _myCards = (rawList is List) ? rawList : [];
          for (var card in _myCards) {
            if (_isCardSelectable(card)) {
              _selectedCardId = card['id'];
              break;
            }
          }
          _loadingCards = false;
        });
      } else if (mounted) {
        setState(() => _loadingCards = false);
      }
    } catch (e) {
      if (mounted) setState(() => _loadingCards = false);
    }
  }

  bool _isCardSelectable(Map<String, dynamic> card) {
    final courseId = widget.schedule['course_id'];
    if (courseId == null) return true;

    final boundCoursesRaw = card['bound_courses'];
    if (boundCoursesRaw == null) return true;
    
    List<dynamic> boundIds = [];
    if (boundCoursesRaw is String) {
      if (boundCoursesRaw.isEmpty || boundCoursesRaw == '[]') return true;
      try { boundIds = jsonDecode(boundCoursesRaw); } catch(e) { return true; }
    } else if (boundCoursesRaw is List) {
      if (boundCoursesRaw.isEmpty) return true;
      boundIds = boundCoursesRaw;
    }

    if (boundIds.isEmpty) return true;
    return boundIds.any((id) => id.toString() == courseId.toString());
  }

  Future<void> _handleBooking() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);

    // 🌟 升级：检查是否有待签署的动态协议（尤其是入会协议）
    final agreeRes = await ApiService.get('/agreements/member/${auth.memberPhone}');
    if (agreeRes['success']) {
      final pending = (agreeRes['data'] as List).where((a) => a['status'] == 'pending' && a['template_type'] == 'membership').toList();
      if (pending.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('您尚有待签署的入会协议，请先完成签署'), backgroundColor: Colors.orange));
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const MemberAgreementsScreen()));
        await _refreshFullData();
        return;
      }
    }

    if (_selectedCardId == null) {

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先选择一张可用的会员卡'), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isSubmitting = true);
    
    try {
      final res = await ApiService.post('/bookings', {
        'schedule_id': widget.schedule['id'],
        'member_card_id': _selectedCardId,
        'member_phone': auth.memberPhone,
        'join_waitlist': (widget.schedule['current_count'] ?? 0) >= (widget.schedule['max_capacity'] ?? 20)
      });

      if (res['success']) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('预约成功！'), backgroundColor: Colors.green));
        Navigator.pop(context, true); 
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '预约失败'), backgroundColor: Colors.redAccent));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('网络连接异常'), backgroundColor: Colors.redAccent));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _patchUrl(String? url) {
    if (url == null || url.isEmpty) return 'https://picsum.photos/800/600?random=yoga';
    if (url.startsWith('http')) return url;
    return '${AppConfig.assetBaseUrl}${url.startsWith('/') ? '' : '/'}$url';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.schedule;
    final isFull = (s['current_count'] ?? 0) >= (s['max_capacity'] ?? 20);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Stack(
                  children: [
                    Hero(
                      tag: 'course_img_${s['id']}',
                      child: Container(
                        height: 440,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          image: DecorationImage(image: NetworkImage(_patchUrl(s['cover_image'] ?? s['course_cover'])), fit: BoxFit.cover),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter, end: Alignment.bottomCenter,
                            colors: [Colors.black.withOpacity(0.2), Colors.transparent, Colors.white],
                            stops: const [0, 0.5, 0.95],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: Transform.translate(
                  offset: const Offset(0, -60),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 150),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: AppTheme.primaryColor, borderRadius: BorderRadius.circular(8)),
                              child: Text(s['category_name'] ?? '常规课', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                            ),
                            const SizedBox(width: 10),
                            Text('${s['duration'] ?? 60} 分钟修习', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(s['course_name'] ?? '静心瑜伽', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: AppTheme.textPrimary, height: 1.1)),
                        const SizedBox(height: 24),
                        _buildInfoTile(Icons.access_time_filled_rounded, '${s['date']}  ${(s['start_time'] ?? '').substring(0, 5)} - ${(s['end_time'] ?? '').substring(0, 5)}'),
                        const SizedBox(height: 12),
                        _buildInfoTile(Icons.location_on_rounded, s['store_name'] ?? '太太之光旗舰店'),

                        const SizedBox(height: 48),
                        const Text('主讲导师', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
                        const SizedBox(height: 16),
                        _buildTeacherPanel(s),

                        const SizedBox(height: 40),
                        const Text('课程详情', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
                        const SizedBox(height: 16),
                        Text(s['course_desc'] ?? s['description'] ?? '这门课程旨在帮助你找回内心的平静与身体的活力。', style: const TextStyle(fontSize: 15, color: Color(0xFF5C5552), height: 1.8, letterSpacing: 0.3)),

                        const SizedBox(height: 48),
                        const Text('选择支付方式', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
                        const SizedBox(height: 16),
                        _buildCardSelector(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            top: 54, left: 24,
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(padding: const EdgeInsets.all(12), color: Colors.black12, child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Colors.white)),
                ),
              ),
            ),
          ),
          Positioned(bottom: 0, left: 0, right: 0, child: _buildBottomActionBar(isFull)),
        ],
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String text) {
    return Row(children: [Icon(icon, size: 16, color: AppTheme.primaryColor), const SizedBox(width: 10), Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF7A7471)))]);
  }

  Widget _buildTeacherPanel(Map<String, dynamic> s) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: const Color(0xFFFDFBF9), borderRadius: BorderRadius.circular(28), border: Border.all(color: const Color(0xFFF0EEEB))),
      child: Row(
        children: [
          CircleAvatar(radius: 30, backgroundImage: NetworkImage(_patchUrl(s['teacher_avatar']))),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s['teacher_name'] ?? '资深导师', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)), const SizedBox(height: 4), const Text('已累计授课 1200+ 小时', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.bold))])),
          const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFFF0EBE8)),
        ],
      ),
    );
  }

  Widget _buildCardSelector() {
    if (_loadingCards) return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: AppTheme.primaryColor)));
    if (_myCards.isEmpty) {
      return Container(
        width: double.infinity, padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(color: const Color(0xFFF9F8F6), borderRadius: BorderRadius.circular(28)),
        child: Column(children: [const Icon(Icons.credit_card_off_rounded, color: AppTheme.textMuted, size: 40), const SizedBox(height: 12), const Text('未找到符合条件的会员卡', style: TextStyle(color: AppTheme.textMuted, fontSize: 13, fontWeight: FontWeight.bold)), TextButton(onPressed: _refreshFullData, child: const Text('重试刷新'))]),
      );
    }
    return SizedBox(
      height: 160,
      child: ListView.builder(
        scrollDirection: Axis.horizontal, clipBehavior: Clip.none,
        itemCount: _myCards.length,
        itemBuilder: (context, index) {
          final card = _myCards[index];
          final isSelectable = _isCardSelectable(card);
          final isSelected = _selectedCardId == card['id'];
          return GestureDetector(
            onTap: isSelectable ? () => setState(() => _selectedCardId = card['id']) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400), curve: Curves.easeOutQuint,
              width: 260, margin: const EdgeInsets.only(right: 16), padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: isSelected ? AppTheme.primaryGradient : null,
                color: isSelected ? null : (isSelectable ? Colors.white : const Color(0xFFF5F2F0)),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: isSelected ? Colors.transparent : (isSelectable ? const Color(0xFFF0EEEB) : Colors.transparent), width: 1.5),
                boxShadow: isSelected ? [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))] : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(card['template_name'] ?? '会员卡', style: TextStyle(color: isSelected ? Colors.white : (isSelectable ? AppTheme.textPrimary : AppTheme.textMuted), fontSize: 16, fontWeight: FontWeight.w900)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(card['card_type'] == 'count' ? '${card['remaining_count']} 次' : '¥${card['remaining_value']}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: isSelected ? Colors.white : (isSelectable ? AppTheme.primaryColor : AppTheme.textMuted), letterSpacing: -1)), Text(card['expire_date'] != null ? '有效期至 ${card['expire_date'].split(' ')[0]}' : '永久有效', style: TextStyle(fontSize: 10, color: isSelected ? Colors.white70 : AppTheme.textMuted, fontWeight: FontWeight.bold))]),
                      if (isSelected) const Icon(Icons.check_circle_rounded, color: Colors.white, size: 28),
                    ],
                  ),
                ],
              ),
            ),
          ).animate().fadeIn(delay: (index * 100).ms).slideX(begin: 0.1);
        },
      ),
    );
  }

  Widget _buildBottomActionBar(bool isFull) {
    return Container(
      padding: EdgeInsets.fromLTRB(28, 20, 28, MediaQuery.of(context).padding.bottom + 20),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 30, offset: const Offset(0, -10))], borderRadius: const BorderRadius.vertical(top: Radius.circular(40))),
      child: Row(children: [Expanded(child: GestureDetector(onTap: _isSubmitting ? null : _handleBooking, child: Container(height: 64, decoration: BoxDecoration(gradient: AppTheme.primaryGradient, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))]), alignment: Alignment.center, child: _isSubmitting ? const CircularProgressIndicator(color: Colors.white) : Text(isFull ? '立即申请等位' : '确认预约课程', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1)))))],),
    );
  }
}
