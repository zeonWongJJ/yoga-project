import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/api_service.dart';

class CardUsageScreen extends StatefulWidget {
  final int cardId;
  final String cardName;
  final Color cardColor;
  final String apiBaseUrl;
  
  const CardUsageScreen({
    super.key,
    required this.cardId,
    required this.cardName,
    required this.cardColor,
    required this.apiBaseUrl,
  });
  
  @override
  State<CardUsageScreen> createState() => _CardUsageScreenState();
}

class _CardUsageScreenState extends State<CardUsageScreen> {
  List<dynamic> _usageRecords = [];
  bool _loading = true;
  String? _error;
  
  @override
  void initState() {
    super.initState();
    _loadUsage();
  }
  
  Future<void> _loadUsage() async {
    setState(() => _loading = true);
    
    try {
      final res = await ApiService.get('/member-cards/${widget.cardId}/usage');
      if (res['success']) {
        setState(() {
          _usageRecords = res['data']['usage'];
          _loading = false;
        });
      } else {
        setState(() {
          _error = res['message'] ?? '获取使用记录失败';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = '网络错误: $e';
        _loading = false;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.cardName),
        centerTitle: true,
        backgroundColor: widget.cardColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadUsage,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: colorScheme.error),
                      const SizedBox(height: 16),
                      Text(_error!, style: TextStyle(color: colorScheme.error)),
                      const SizedBox(height: 16),
                      FilledButton(onPressed: _loadUsage, child: const Text('重试')),
                    ],
                  ),
                )
              : _usageRecords.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history, size: 80, color: colorScheme.outline),
                          const SizedBox(height: 16),
                          Text('暂无使用记录', style: TextStyle(color: colorScheme.outline, fontSize: 16)),
                        ],
                      ).animate().fadeIn(),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _usageRecords.length,
                      itemBuilder: (context, index) {
                        final record = _usageRecords[index];
                        return _buildUsageRecord(record, colorScheme, index);
                      },
                    ),
    );
  }
  
  Widget _buildUsageRecord(dynamic record, ColorScheme colorScheme, int index) {
    final courseName = record['course_name'] ?? '未知课程';
    final teacherName = record['teacher_name'] ?? '-';
    final bookingType = record['booking_type'] ?? '团课';
    final date = record['date'] ?? '-';
    final startTime = record['start_time'] ?? '-';
    final status = record['status'] ?? '已预约';
    final fee = record['fee'];
    
    // 状态颜色
    Color statusColor;
    IconData statusIcon;
    switch (status) {
      case '已完成':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'cancelled':
        statusColor = Colors.orange;
        statusIcon = Icons.cancel;
        break;
      default:
        statusColor = colorScheme.primary;
        statusIcon = Icons.schedule;
    }
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 课程名称和状态
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    courseName,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 14, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        status == 'cancelled' ? '已取消' : 
                        status == 'completed' ? '已完成' : '已预约',
                        style: TextStyle(color: statusColor, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // 课程信息
            Row(
              children: [
                Icon(Icons.label_outline, size: 16, color: colorScheme.outline),
                const SizedBox(width: 8),
                Text(bookingType, style: TextStyle(color: colorScheme.onSurfaceVariant)),
                const SizedBox(width: 16),
                Icon(Icons.person_outline, size: 16, color: colorScheme.outline),
                const SizedBox(width: 8),
                Text(teacherName, style: TextStyle(color: colorScheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 8),
            
            // 时间信息
            Row(
              children: [
                Icon(Icons.calendar_today_outlined, size: 16, color: colorScheme.outline),
                const SizedBox(width: 8),
                Text(date, style: TextStyle(color: colorScheme.onSurfaceVariant)),
                const SizedBox(width: 16),
                Icon(Icons.access_time, size: 16, color: colorScheme.outline),
                const SizedBox(width: 8),
                Text(
                  startTime != '-' && startTime.length >= 5 ? startTime.substring(0, 5) : '-',
                  style: TextStyle(color: colorScheme.onSurfaceVariant)
                ),
              ],
            ),
            
            // 消费信息
            if (fee != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.payments_outlined, size: 16, color: widget.cardColor),
                  const SizedBox(width: 8),
                  Text(
                    '¥${fee}',
                    style: TextStyle(color: widget.cardColor, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms, delay: (index * 50).ms).slideY(begin: 0.1);
  }
}
