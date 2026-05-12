import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';
import '../providers/auth_provider.dart';

class TeacherRatingDialog extends StatefulWidget {
  final int bookingId;
  final int teacherId;
  final String teacherName;
  final String? teacherAvatar;

  const TeacherRatingDialog({
    super.key,
    required this.bookingId,
    required this.teacherId,
    required this.teacherName,
    this.teacherAvatar,
  });

  static Future<bool?> show(BuildContext context, {
    required int bookingId,
    required int teacherId,
    required String teacherName,
    String? teacherAvatar,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => TeacherRatingDialog(
        bookingId: bookingId,
        teacherId: teacherId,
        teacherName: teacherName,
        teacherAvatar: teacherAvatar,
      ),
    );
  }

  @override
  State<TeacherRatingDialog> createState() => _TeacherRatingDialogState();
}

class _TeacherRatingDialogState extends State<TeacherRatingDialog> {
  int _score = 5;
  final List<String> _allTags = ['专业严谨', '极具亲和力', '强度适中', '环境优雅', '治愈系', '纠正到位', '音乐超赞'];
  final List<String> _selectedTags = [];
  final TextEditingController _contentController = TextEditingController();
  bool _isSubmitting = false;

  Future<void> _submit() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final memberPhone = auth.memberPhone;
    if (memberPhone == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先登录后评价')));
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final res = await ApiService.post('/ratings', {
        'booking_id': widget.bookingId,
        'teacher_id': widget.teacherId,
        'score': _score,
        'tags': _selectedTags,
        'content': _contentController.text,
      });

      if (res['success']) {
        if (mounted) Navigator.pop(context, true);
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '提交失败')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('网络错误: $e')));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
      ),
      padding: EdgeInsets.fromLTRB(32, 20, 32, MediaQuery.of(context).viewInsets.bottom + 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 40, height: 5, decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(3))),
          const SizedBox(height: 32),
          CircleAvatar(
            radius: 45,
            backgroundColor: const Color(0xFFFEF4F0),
            backgroundImage: widget.teacherAvatar != null ? NetworkImage(widget.teacherAvatar!) : null,
            child: widget.teacherAvatar == null ? Icon(Icons.person, size: 40, color: AppTheme.primaryColor.withOpacity(0.5)) : null,
          ),
          const SizedBox(height: 16),
          Text('评价 ${widget.teacherName} 老师', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
          const Text('您的反馈将转化为老师的“灵气值”', style: TextStyle(fontSize: 13, color: AppTheme.textMuted, fontWeight: FontWeight.bold)),
          
          const SizedBox(height: 32),
          // 五星打分
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) => GestureDetector(
              onTap: () => setState(() => _score = index + 1),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Icon(
                  index < _score ? Icons.auto_awesome_rounded : Icons.auto_awesome_outlined,
                  color: index < _score ? Colors.orangeAccent : const Color(0xFFF0EEEB),
                  size: 40,
                ),
              ),
            )),
          ),

          const SizedBox(height: 32),
          // 标签云
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: _allTags.map((tag) {
              final isSelected = _selectedTags.contains(tag);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) _selectedTags.remove(tag);
                    else _selectedTags.add(tag);
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppTheme.primaryColor : const Color(0xFFFDFBF9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isSelected ? AppTheme.primaryColor : const Color(0xFFF0EEEB)),
                  ),
                  child: Text(
                    tag, 
                    style: TextStyle(
                      fontSize: 12, 
                      fontWeight: FontWeight.bold, 
                      color: isSelected ? Colors.white : AppTheme.textSecondary
                    )
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 32),
          // 心得输入
          TextField(
            controller: _contentController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: '写下您的课后心得（选填）...',
              hintStyle: const TextStyle(color: Color(0xFFB5B0AE), fontSize: 14),
              filled: true,
              fillColor: const Color(0xFFFDFBF9),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.all(20),
            ),
          ),

          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                elevation: 0,
              ),
              child: _isSubmitting 
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('提交评价 · 积累灵气', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }
}
