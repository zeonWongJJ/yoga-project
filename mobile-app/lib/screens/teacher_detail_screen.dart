import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../config/app_config.dart';

class TeacherDetailScreen extends StatefulWidget {
  final int teacherId;
  final String teacherName;

  const TeacherDetailScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<TeacherDetailScreen> createState() => _TeacherDetailScreenState();
}

class _TeacherDetailScreenState extends State<TeacherDetailScreen> {
  Map<String, dynamic>? _teacherInfo;
  List<dynamic> _availableSlots = [];
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  String? _selectedStartTime;
  String? _selectedEndTime;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _loadTeacherDetail();
  }

  Future<void> _loadTeacherDetail() async {
    setState(() => _loading = true);
    
    final res = await ApiService.get('/staff/${widget.teacherId}');
    final info = res['success'] ? res['data'] : null;
    
    setState(() {
      _teacherInfo = info;
      _loading = false;
    });
    
    _loadAvailableSlots();
  }

  Future<void> _loadAvailableSlots() async {
    if (_selectedDay == null) return;
    
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDay!);
    final result = await ApiService.get('/teacher-schedule/available-slots?teacher_id=${widget.teacherId}&date=$dateStr');
    
    if (result['success']) {
      setState(() {
        _availableSlots = result['data']['slots'] ?? [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.teacherName),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 老师信息卡片
                  _buildTeacherInfoCard(colorScheme),
                  
                  // 日历选择
                  _buildCalendar(colorScheme),
                  
                  // 可预约时间段
                  _buildTimeSlots(colorScheme),
                  
                  // 预约按钮
                  _buildBookingButton(colorScheme),
                  
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildTeacherInfoCard(ColorScheme colorScheme) {
    final name = _teacherInfo?['name'] ?? widget.teacherName;
    final avatar = _teacherInfo?['avatar'] ?? '';
    final gender = _teacherInfo?['gender'] ?? 'female';
    final teachingYears = _teacherInfo?['teaching_years'] ?? 0;
    final expertise = _teacherInfo?['expertise'] ?? '';
    final bio = _teacherInfo?['bio'] ?? '';
    
    final defaultAvatar = gender == 'male'
        ? '${AppConfig.assetBaseUrl}/uploads/avatars/default-male.svg'
        : '${AppConfig.assetBaseUrl}/uploads/avatars/default-female.svg';
    
    final avatarUrl = avatar.isNotEmpty 
        ? '${AppConfig.assetBaseUrl}$avatar' 
        : defaultAvatar;
    
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // 头像
            CircleAvatar(
              radius: 50,
              backgroundImage: NetworkImage(avatarUrl),
              onBackgroundImageError: (_, __) {},
              child: avatar.isEmpty ? Text(name[0], style: const TextStyle(fontSize: 32)) : null,
            ).animate().scale(duration: 300.ms),
            
            const SizedBox(height: 16),
            
            // 姓名
            Text(
              name,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ).animate().fadeIn(duration: 300.ms),
            
            const SizedBox(height: 12),
            
            // 教学年限
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.timelapse, size: 18, color: colorScheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    '$teachingYears年教学经验',
                    style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms),
            
            if (expertise.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  children: [
                    Text('擅长领域', style: TextStyle(color: colorScheme.outline, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(expertise, style: const TextStyle(fontSize: 15)),
                  ],
                ),
              ).animate().fadeIn(duration: 500.ms),
            
            if (bio.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  children: [
                    Text('个人简介', style: TextStyle(color: colorScheme.outline, fontSize: 12)),
                    const SizedBox(height: 8),
                    Text(
                      bio,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 600.ms),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.1);
  }

  Widget _buildCalendar(ColorScheme colorScheme) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TableCalendar(
        firstDay: DateTime.now(),
        lastDay: DateTime.now().add(const Duration(days: 30)),
        focusedDay: _focusedDay,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
            _selectedStartTime = null;
            _selectedEndTime = null;
          });
          _loadAvailableSlots();
        },
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
        ),
        calendarStyle: CalendarStyle(
          todayDecoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          selectedDecoration: BoxDecoration(
            color: colorScheme.primary,
            shape: BoxShape.circle,
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildTimeSlots(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '选择时间段',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          
          const SizedBox(height: 12),
          
          if (_availableSlots.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  '当天无可预约时间段',
                  style: TextStyle(color: colorScheme.outline),
                ),
              ),
            )
          else if (_availableSlots.where((s) => s['available'] == true).isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  '当天无可预约时间段',
                  style: TextStyle(color: colorScheme.outline),
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _availableSlots.where((s) => s['available'] == true).map<Widget>((slot) {
                final startTime = slot['start_time']?.substring(0, 5) ?? '';
                final isSelected = _selectedStartTime == slot['start_time'];
                
                return ActionChip(
                  label: Text(startTime),
                  backgroundColor: isSelected ? colorScheme.primaryContainer : null,
                  labelStyle: TextStyle(
                    color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                  ),
                  onPressed: () {
                    setState(() {
                      _selectedStartTime = slot['start_time'];
                      _selectedEndTime = slot['end_time'];
                    });
                  },
                ).animate().fadeIn(duration: 200.ms);
              }).toList(),
            ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms);
  }

  Widget _buildBookingButton(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _selectedStartTime != null ? _showBookingDialog : null,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: Text(
            _selectedStartTime != null 
                ? '预约 ${_selectedStartTime?.substring(0, 5)}' 
                : '请选择时间段',
          ),
        ),
      ),
    ).animate().fadeIn(duration: 600.ms);
  }

  void _showBookingDialog() {
    if (_selectedDay == null || _selectedStartTime == null) return;
    
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDay!);
    final timeStr = _selectedStartTime!.substring(0, 5);
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        maxChildSize: 0.8,
        minChildSize: 0.4,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                // 拖拽指示器
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                
                // 标题
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    '确认预约',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                
                // 预约信息
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _buildInfoRow(Icons.person, '老师', widget.teacherName),
                          const Divider(),
                          _buildInfoRow(Icons.calendar_today, '日期', dateStr),
                          const Divider(),
                          _buildInfoRow(Icons.access_time, '时间', timeStr),
                        ],
                      ),
                    ),
                  ),
                ),
                
                const Spacer(),
                
                // 确认按钮
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _submitBooking(dateStr, _selectedStartTime!, _selectedEndTime!),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('确认预约'),
                    ),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 200.ms);
        },
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Future<void> _submitBooking(String date, String startTime, String endTime) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final phone = authProvider.memberPhone;
    
    if (phone == null || authProvider.token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先登录'), backgroundColor: Colors.red),
      );
      return;
    }
    
    // 获取会员的会员卡列表
    try {
      final cardsData = await ApiService.get('/members/$phone/cards');
      if (!cardsData['success'] || cardsData['data'].isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('您没有可用的会员卡，请先购买'), backgroundColor: Colors.red),
        );
        return;
      }
      
      // 使用第一张可用的会员卡
      final cardId = cardsData['data'][0]['id'];
      
      final courseId = _teacherInfo?['course_id'] ?? 1; // 默认课程ID
      
      // 提交预约
      final bookingData = await ApiService.post(
        '/bookings',
        {
          'teacher_id': widget.teacherId,
          'course_id': courseId,
          'date': date,
          'start_time': startTime,
          'end_time': endTime,
          'member_card_id': cardId,
          'member_phone': phone,
        },
      );
      
      Navigator.pop(context);
      
      if (bookingData['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('预约成功！$date ${startTime.substring(0,5)}'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(bookingData['error'] ?? '预约失败'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('网络错误: $e'), backgroundColor: Colors.red),
      );
    }
  }
}
