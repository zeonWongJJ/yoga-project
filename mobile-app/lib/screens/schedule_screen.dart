import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/api_service.dart';
import '../providers/schedule_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/page_background.dart';
import '../theme/app_theme.dart';
import 'package:intl/intl.dart';
import '../pages/booking/booking_detail_page.dart';
import 'contract_sign_screen.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  bool _isSubmitting = false;
  int? _selectedTeacherId;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSchedules();
    });
  }

  void _loadSchedules() {
    if (_selectedDay != null) {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDay!);
      if (!mounted) return;
      Provider.of<ScheduleProvider>(context, listen: false).fetchSchedules(dateStr);
    }
  }

  Future<void> _submitBooking(dynamic schedule, [bool isWaitlist = false]) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final phone = authProvider.memberPhone;

    if (phone == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先登录后预约')));
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // 1. 获取会员卡 (使用 ApiService)
      final resCards = await ApiService.get('/members/$phone/cards');
      if (!resCards['success'] || (resCards['data'] as List).isEmpty) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('您没有可用的会员卡')));
        setState(() => _isSubmitting = false);
        return;
      }

      final cardId = resCards['data'][0]['id'];
      
      // 2. 创建预约 (使用 ApiService)
      final resBooking = await ApiService.post('/bookings', {
        'schedule_id': schedule['id'], 
        'member_card_id': cardId, 
        'member_phone': phone,
        'join_waitlist': isWaitlist
      });

      if (!mounted) return;
      Navigator.pop(context); // 关闭确认弹窗

      if (resBooking['success']) {
        final msg = resBooking['status'] == 'waiting' ? '已加入等位队列！' : '预约成功！';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.green));
        _loadSchedules();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(resBooking['message'] ?? '预约失败'), backgroundColor: Colors.red));
      }
    } catch (e) {
      if (mounted) { 
        Navigator.pop(context); 
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('网络同步异常: $e'), backgroundColor: Colors.red)); 
      }
    } finally { if (mounted) setState(() => _isSubmitting = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('约课排期', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF332D2B))),
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: false,
        actions: [
          IconButton(onPressed: _loadSchedules, icon: const Icon(Icons.refresh_rounded, color: AppTheme.primaryColor))
        ],
      ),
      body: PageBackground(
        child: Column(
          children: [
            _buildHorizontalDateSelector(),
            _buildTeacherFilter(),
            const SizedBox(height: 12),
            Expanded(
              child: Consumer<ScheduleProvider>(
                builder: (context, provider, child) {
                  if (provider.loading) return const Center(child: CircularProgressIndicator());
                  
                  final filteredSchedules = _selectedTeacherId == null 
                    ? provider.schedules 
                    : provider.schedules.where((s) => s['teacher_id'] == _selectedTeacherId).toList();
                  
                  if (filteredSchedules.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.event_note_rounded, size: 80, color: AppTheme.primaryColor.withOpacity(0.1)),
                          const SizedBox(height: 16),
                          const Text('今日暂无排课', style: TextStyle(color: Color(0xFFB5B0AE), fontSize: 15, fontWeight: FontWeight.w600)),
                        ],
                      ).animate().fadeIn(),
                    );
                  }
                  
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
                    physics: const BouncingScrollPhysics(),
                    itemCount: filteredSchedules.length,
                    itemBuilder: (context, index) {
                      return _buildModernScheduleCard(filteredSchedules[index], index);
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

  Widget _buildHorizontalDateSelector() {
    final now = DateTime.now();
    final dates = List.generate(14, (index) => now.add(Duration(days: index)));
    
    return Container(
      height: 90,
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: dates.length,
        itemBuilder: (context, index) {
          final date = dates[index];
          final isSelected = DateUtils.isSameDay(_selectedDay, date);
          
          return GestureDetector(
            onTap: () {
              setState(() { _selectedDay = date; _focusedDay = date; });
              _loadSchedules();
            },
            child: Container(
              width: 56,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primaryColor : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: isSelected ? [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.2), blurRadius: 12, offset: const Offset(0, 6))] : null,
                border: isSelected ? null : Border.all(color: AppTheme.primaryColor.withOpacity(0.05)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_getChineseWeekday(date), style: TextStyle(color: isSelected ? Colors.white70 : const Color(0xFFB5B0AE), fontSize: 10, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(date.day.toString(), style: TextStyle(color: isSelected ? Colors.white : const Color(0xFF332D2B), fontSize: 18, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTeacherFilter() {
    return Consumer<ScheduleProvider>(
      builder: (context, provider, child) {
        final teachers = <int, String>{};
        for (var s in provider.schedules) {
          if (s['teacher_id'] != null) teachers[s['teacher_id']] = s['teacher_name'] ?? '老师';
        }
        if (teachers.isEmpty) return const SizedBox.shrink();

        return Container(
          height: 72,
          margin: const EdgeInsets.only(bottom: 12),
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
            children: [
              _buildTeacherAvatar(null, '全部'),
              ...teachers.entries.map((e) => _buildTeacherAvatar(e.key, e.value)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTeacherAvatar(int? id, String name) {
    final isSelected = _selectedTeacherId == id;
    return GestureDetector(
      onTap: () => setState(() => _selectedTeacherId = id),
      child: Container(
        margin: const EdgeInsets.only(right: 16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: isSelected ? AppTheme.primaryColor : Colors.transparent, width: 2)),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: isSelected ? AppTheme.primaryColor : const Color(0xFFFDF6F2),
                backgroundImage: id == null ? null : NetworkImage('https://api.dicebear.com/7.x/avataaars/svg?seed=$id'),
                child: id == null ? Icon(Icons.apps_rounded, size: 16, color: isSelected ? Colors.white : AppTheme.primaryColor) : null,
              ),
            ),
            const SizedBox(height: 4),
            Text(name, style: TextStyle(fontSize: 10, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? AppTheme.primaryColor : const Color(0xFF7A7471))),
          ],
        ),
      ),
    );
  }

  String _getChineseWeekday(DateTime date) {
    const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return weekdays[date.weekday - 1];
  }

  Widget _buildModernScheduleCard(dynamic schedule, int index) {
    final startTime = schedule['start_time'] ?? '';
    final endTime = schedule['end_time'] ?? '';
    final currentCount = schedule['current_count'] ?? 0;
    final maxCapacity = schedule['max_capacity'] ?? 20;
    final alreadyBooked = schedule['already_booked'] ?? false;
    final isFull = currentCount >= maxCapacity;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8))],
        border: Border.all(color: alreadyBooked ? Colors.green.withOpacity(0.1) : Colors.transparent),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(startTime.substring(0, 5), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF332D2B))),
              const SizedBox(height: 2),
              Text(endTime.substring(0, 5), style: const TextStyle(fontSize: 12, color: Color(0xFFB5B0AE))),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(schedule['course_name'] ?? '课程', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF332D2B))),
                const SizedBox(height: 6),
                Row(
                  children: [
                    CircleAvatar(radius: 8, backgroundImage: NetworkImage('https://api.dicebear.com/7.x/avataaars/svg?seed=${schedule['teacher_id']}')),
                    const SizedBox(width: 6),
                    Text('${schedule['teacher_name'] ?? '老师'} 老师', style: const TextStyle(fontSize: 12, color: Color(0xFF7A7471))),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: currentCount / maxCapacity,
                  backgroundColor: const Color(0xFFFDF6F2),
                  valueColor: AlwaysStoppedAnimation<Color>(isFull ? Colors.redAccent : AppTheme.primaryColor),
                  borderRadius: BorderRadius.circular(2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _buildActionButton(schedule, alreadyBooked, isFull),
        ],
      ),
    ).animate().fadeIn(delay: (index * 50).ms).slideX(begin: 0.05);
  }

  Widget _buildActionButton(dynamic schedule, bool alreadyBooked, bool isFull) {
    if (alreadyBooked) {
      return Container(
        width: 70, height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
        child: const Text('已预约', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w800, fontSize: 12)),
      );
    }

    return GestureDetector(
      onTap: () => _handleBooking(schedule, isFull),
      child: Container(
        width: 70, height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isFull ? Colors.orange.withOpacity(0.1) : AppTheme.primaryColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          isFull ? '等位' : '预约',
          style: TextStyle(color: isFull ? Colors.orange : Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
        ),
      ),
    );
  }

  void _handleBooking(dynamic schedule, bool isFull) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // 1. 协议拦截
    if (authProvider.member?['has_signed_contract'] != 1) {
      final signed = await Navigator.push(context, MaterialPageRoute(builder: (_) => const ContractSignScreen()));
      if (signed != true) return;
    }

    // 🌟 修正：移除 Step 2 的身份拦截，直接进入详情页由详情页进行选卡校验
    
    // 3. 进入详情
    final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => BookingDetailPage(schedule: schedule)));
    if (result == true) _loadSchedules();
  }
}
