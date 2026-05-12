import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../utils/page_background.dart';
import '../theme/app_theme.dart';
import '../widgets/teacher_rating_dialog.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  List<dynamic> _bookings = [];
  List<dynamic> _filteredBookings = [];
  bool _loading = true;
  String? _error;
  String _filterStatus = 'all'; 

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final phone = authProvider.memberPhone;
    if (phone == null) { setState(() { _error = '请先登录'; _loading = false; }); return; }
    setState(() => _loading = true);
    try {
      final data = await ApiService.get('/bookings/my?phone=$phone');
      if (data['success']) {
        List<dynamic> list = data['data'] ?? [];
        
        // 🌟 智能排序：待上课(booked) > 已签到(checked_in) > 已取消(cancelled)
        list.sort((a, b) {
          int getWeight(String status) {
            if (status == 'booked') return 0;
            if (status == 'checked_in') return 1;
            return 2;
          }
          int weightA = getWeight(a['status'] ?? '');
          int weightB = getWeight(b['status'] ?? '');
          if (weightA != weightB) return weightA.compareTo(weightB);
          
          // 同状态按日期倒序
          String dateA = a['date'] ?? '';
          String dateB = b['date'] ?? '';
          return dateB.compareTo(dateA);
        });

        setState(() { _bookings = list; _applyFilter(); _loading = false; });
      } else { setState(() { _error = data['message'] ?? '拉取失败'; _loading = false; }); }
    } catch (e) { setState(() { _error = '网络错误'; _loading = false; }); }
  }

  void _applyFilter() {
    if (_filterStatus == 'all') _filteredBookings = _bookings;
    else _filteredBookings = _bookings.where((b) => b['status'] == _filterStatus).toList();
  }

  Future<void> _cancelBooking(int bookingId) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final phone = authProvider.memberPhone;
    try {
      final data = await ApiService.put('/bookings/$bookingId/cancel', {'member_phone': phone});
      if (data['success']) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已成功取消预约'), backgroundColor: Colors.green));
        _loadBookings();
      } else { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'] ?? '取消失败'), backgroundColor: Colors.red)); }
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PageBackground(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              backgroundColor: Colors.transparent,
              expandedHeight: 100,
              floating: false, pinned: true,
              leading: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF332D2B))),
              flexibleSpace: FlexibleSpaceBar(
                title: Text('我的预约中心', style: TextStyle(color: const Color(0xFF332D2B), fontWeight: FontWeight.w900, fontSize: 18, fontFamily: 'Playfair Display')),
                centerTitle: false,
                titlePadding: const EdgeInsets.only(left: 56, bottom: 16),
              ),
            ),
            SliverToBoxAdapter(
              child: Column(children: [_buildFilterChips(), const SizedBox(height: 16)]),
            ),
            if (_loading)
              const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              SliverFillRemaining(child: Center(child: Text(_error!)))
            else
              _filteredBookings.isEmpty
                  ? SliverFillRemaining(child: _buildEmptyState())
                  : SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _buildModernBookingCard(_filteredBookings[index], index),
                          childCount: _filteredBookings.length,
                        ),
                      ),
                    ),
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        children: [
          _filterChip('全部', 'all'),
          _filterChip('待上课', 'booked'),
          _filterChip('已签到', 'checked_in'),
          _filterChip('已取消', 'cancelled'),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String value) {
    final isSelected = _filterStatus == value;
    return GestureDetector(
      onTap: () { setState(() { _filterStatus = value; _applyFilter(); }); },
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: isSelected ? [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))] : null,
        ),
        child: Text(label, style: TextStyle(color: isSelected ? Colors.white : const Color(0xFF7A7471), fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, fontSize: 13)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_note_rounded, size: 80, color: AppTheme.primaryColor.withOpacity(0.1)),
          const SizedBox(height: 16),
          const Text('暂无相关记录', style: TextStyle(color: Color(0xFFB5B0AE), fontSize: 16, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildModernBookingCard(dynamic booking, int index) {
    final status = booking['status'] ?? 'booked';
    String startTime = booking['start_time']?.toString() ?? '-';
    if (startTime.length >= 5) {
      startTime = startTime.substring(0, 5);
    }
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(booking['course_name'] ?? '课程', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF332D2B))),
              _statusBadge(status),
            ],
          ),
          const SizedBox(height: 20),
          _infoRow(Icons.calendar_today_rounded, booking['date']?.toString() ?? '-'),
          const SizedBox(height: 10),
          _infoRow(Icons.access_time_rounded, startTime),
          const SizedBox(height: 10),
          _infoRow(Icons.person_outline_rounded, '${booking['teacher_name'] ?? '老师'} 老师'),

          if (status == 'booked')
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => _showCancelDialog(booking),
                  style: TextButton.styleFrom(backgroundColor: const Color(0xFFFDF6F2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: const Text('取消此次约课', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ),
            ),

          if (status == 'checked_in')
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _showRatingDialog(booking),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('评价老师 · 积累灵气', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ),
            ),
        ],
      ),
    ).animate().fadeIn(delay: (index * 50).ms).slideY(begin: 0.05);
  }

  void _showRatingDialog(dynamic booking) async {
    final success = await TeacherRatingDialog.show(
      context,
      bookingId: booking['id'],
      teacherId: booking['teacher_id'] ?? 0,
      teacherName: booking['teacher_name'] ?? '老师',
    );
    
    if (success == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('评价成功！老师的灵气值增加了'), backgroundColor: Colors.green),
      );
      _loadBookings(); // 重新加载以隐藏评价按钮或更新状态
    }
  }

  Widget _statusBadge(String status) {
    final isDone = status == 'checked_in';
    final isCancelled = status == 'cancelled';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: isDone ? Colors.green.withOpacity(0.1) : (isCancelled ? Colors.grey.withOpacity(0.1) : AppTheme.primaryColor.withOpacity(0.1)), borderRadius: BorderRadius.circular(10)),
      child: Text(isDone ? '已上课' : (isCancelled ? '已取消' : '待上课'), style: TextStyle(color: isDone ? Colors.green : (isCancelled ? Colors.grey : AppTheme.primaryColor), fontSize: 11, fontWeight: FontWeight.w800)),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(children: [Icon(icon, size: 16, color: AppTheme.primaryColor.withOpacity(0.4)), const SizedBox(width: 10), Text(text, style: const TextStyle(color: Color(0xFF7A7471), fontSize: 14, fontWeight: FontWeight.w500))]);
  }

  void _showCancelDialog(dynamic booking) {
    // 🌟 V6 智策：增加退费时限判定 🌟
    bool isRefundable = true;
    try {
      final String classDate = booking['date'] ?? '';
      final String startTimeStr = booking['start_time'] ?? '';
      if (classDate.isNotEmpty && startTimeStr.isNotEmpty) {
        final DateTime classStartTime = DateTime.parse('${classDate.replaceAll('-', '')}T${startTimeStr.replaceAll(':', '')}');
        final DateTime now = DateTime.now();
        // 如果当前时间距离开课小于2小时
        if (classStartTime.difference(now).inHours < 2) {
          isRefundable = false;
        }
      }
    } catch (e) {
      // 解析失败则保守起见设为可退
    }

    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 40),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(36))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Text(isRefundable ? '确定取消预约吗？' : '确定取消预约吗？(不退费)', 
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF332D2B))),
            const SizedBox(height: 12),
            Text(
              isRefundable 
                ? '规则：开课2小时前取消，额度将原路退回' 
                : '警告：当前已进入开课前2小时，取消将不予退还次数/金额。',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isRefundable ? const Color(0xFFB5B0AE) : Colors.redAccent, 
                fontSize: 14,
                fontWeight: isRefundable ? FontWeight.normal : FontWeight.bold
              ),
            ),
            const SizedBox(height: 32),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), side: BorderSide(color: Colors.grey[200]!), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))), child: const Text('再想想', style: TextStyle(color: Color(0xFF7A7471))))),
              const SizedBox(width: 16),
              Expanded(child: ElevatedButton(onPressed: () { Navigator.pop(context); _cancelBooking(booking['id']); }, style: ElevatedButton.styleFrom(backgroundColor: isRefundable ? Colors.redAccent : const Color(0xFF332D2B), padding: const EdgeInsets.symmetric(vertical: 16), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))), child: const Text('确定取消', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
            ]),
          ],
        ),
      ),
    );
  }
}
