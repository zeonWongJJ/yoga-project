import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/image_pick_adapter.dart';

class PostureAssessmentScreen extends StatefulWidget {
  const PostureAssessmentScreen({super.key});

  @override
  State<PostureAssessmentScreen> createState() => _PostureAssessmentScreenState();
}

class _PostureAssessmentScreenState extends State<PostureAssessmentScreen> {
  PickedImageFile? _frontImage;
  PickedImageFile? _sideImage;
  Map<String, dynamic>? _latestResult;
  List<dynamic> _history = [];
  bool _loading = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _loading = true);
    final res = await ApiService.get('/posture-assessments');
    if (mounted) {
      setState(() {
        _history = res['success'] && res['data'] is List ? res['data'] : [];
        _loading = false;
      });
    }
  }

  Future<void> _pickImage(String type) async {
    final image = await pickImageFile();
    if (image == null) {
      _toast('当前环境暂不支持选择图片，请先在 Chrome/Web 端使用');
      return;
    }
    setState(() {
      _latestResult = null;
      if (type == 'front') {
        _frontImage = image;
      } else {
        _sideImage = image;
      }
    });
  }

  Future<void> _chooseImage(String type) async {
    await _pickImage(type);
  }

  Future<void> _submitAssessment() async {
    if (_frontImage == null || _sideImage == null) {
      _toast('请先上传正面照和侧面照');
      return;
    }
    setState(() => _submitting = true);
    final res = await ApiService.multipartPost(
      '/posture-assessments',
      files: {
        'front_image': _frontImage!.bytes,
        'side_image': _sideImage!.bytes,
      },
      filenames: {
        'front_image': _frontImage!.name,
        'side_image': _sideImage!.name,
      },
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (res['success']) {
      setState(() => _latestResult = Map<String, dynamic>.from(res['data']));
      _toast('测评完成');
      _loadHistory();
    } else if (res['code'] == 'UNAUTHORIZED') {
      _toast('身份已过期，请返回重新登录后再测评');
    } else if (res['errorCode'] == 422) {
      _toast(res['message'] ?? '未检测到完整人体，请重新上传标准站姿照片');
    } else {
      _toast(res['message'] ?? '测评失败');
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final report = _latestResult?['result_json'] is Map ? Map<String, dynamic>.from(_latestResult!['result_json']) : null;

    return Scaffold(
      backgroundColor: const Color(0xFFFCFAF7),
      appBar: AppBar(
        title: const Text('AI 体态测评'),
        actions: [
          IconButton(onPressed: _loadHistory, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadHistory,
        color: AppTheme.primaryColor,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
          children: [
            _heroCard(),
            const SizedBox(height: 16),
            _uploadCard(),
            const SizedBox(height: 16),
            if (_submitting) _analyzingCard(),
            if (!_submitting && report != null) _reportCard(report),
            const SizedBox(height: 16),
            _historyCard(),
          ],
        ),
      ),
    );
  }

  Widget _heroCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppTheme.v6Glow,
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.accessibility_new_rounded, color: Colors.white, size: 34),
          SizedBox(height: 14),
          Text('上传正面与侧面照片，生成体态参考报告', style: TextStyle(color: Colors.white, fontSize: 22, height: 1.25, fontWeight: FontWeight.w900)),
          SizedBox(height: 10),
          Text('用于运动健康参考，不替代医学诊断。', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _uploadCard() {
    return _whiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('拍摄资料', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _imagePickerBox('front', '正面照', _frontImage)),
              const SizedBox(width: 12),
              Expanded(child: _imagePickerBox('side', '侧面照', _sideImage)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submitAssessment,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.secondaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              child: Text(_submitting ? '分析中...' : '开始体态测评', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePickerBox(String type, String title, PickedImageFile? image) {
    return GestureDetector(
      onTap: () => _chooseImage(type),
      child: Container(
        height: 148,
        decoration: BoxDecoration(
          color: const Color(0xFFFDF8F5),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: image == null ? const Color(0xFFF0EBE8) : AppTheme.primaryColor, width: 1.5),
        ),
        child: image == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_a_photo_rounded, color: AppTheme.primaryColor, size: 30),
                  const SizedBox(height: 10),
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
                  const SizedBox(height: 4),
                  const Text('点击上传', style: TextStyle(fontSize: 11, color: AppTheme.textMuted, fontWeight: FontWeight.bold)),
                ],
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.memory(image.bytes, fit: BoxFit.cover),
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: Colors.black.withOpacity(0.48), borderRadius: BorderRadius.circular(99)),
                        child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _analyzingCard() {
    return _whiteCard(
      child: const Row(
        children: [
          CircularProgressIndicator(color: AppTheme.primaryColor),
          SizedBox(width: 16),
          Expanded(child: Text('正在生成体态参考报告...', style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.textPrimary))),
        ],
      ),
    );
  }

  Widget _reportCard(Map<String, dynamic> report) {
    final items = report['items'] is List ? report['items'] as List : [];
    final recommendations = report['recommendations'] is List ? report['recommendations'] as List : [];
    return _whiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${report['score'] ?? _latestResult?['score'] ?? 0}', style: const TextStyle(fontSize: 48, height: 1, fontWeight: FontWeight.w900, color: AppTheme.primaryColor)),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(report['level']?.toString() ?? '参考', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(report['summary']?.toString() ?? '', style: const TextStyle(color: AppTheme.textSecondary, height: 1.55, fontWeight: FontWeight.w700)),
          const SizedBox(height: 18),
          ...items.map((item) => _analysisItem(Map<String, dynamic>.from(item as Map))),
          const SizedBox(height: 12),
          const Text('改善建议', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          ...recommendations.map((text) => _bullet(text.toString())),
          const SizedBox(height: 12),
          Text(report['disclaimer']?.toString() ?? '', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11, height: 1.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _analysisItem(Map<String, dynamic> item) {
    final isGood = item['status'] == 'good';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isGood ? const Color(0xFFF1FBF6) : const Color(0xFFFFF7F2),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(isGood ? Icons.check_circle_rounded : Icons.info_rounded, color: isGood ? const Color(0xFF35B779) : AppTheme.primaryColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(item['label']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.textPrimary))),
                    Text(item['value']?.toString() ?? '', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppTheme.textSecondary)),
                  ],
                ),
                const SizedBox(height: 5),
                Text(item['detail']?.toString() ?? '', style: const TextStyle(fontSize: 12, height: 1.45, color: AppTheme.textSecondary, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: CircleAvatar(radius: 3, backgroundColor: AppTheme.primaryColor),
          ),
          const SizedBox(width: 9),
          Expanded(child: Text(text, style: const TextStyle(color: AppTheme.textSecondary, height: 1.45, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }

  Widget _historyCard() {
    return _whiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('历史测评', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
          const SizedBox(height: 12),
          if (_loading) const Center(child: Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator(color: AppTheme.primaryColor))),
          if (!_loading && _history.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: Text('暂无测评记录', style: TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.w700))),
            ),
          ..._history.map((item) {
            final row = Map<String, dynamic>.from(item as Map);
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFFFF1EA),
                child: Text('${row['score'] ?? 0}', style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w900)),
              ),
              title: Text(row['level']?.toString() ?? '体态参考', style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
              subtitle: Text(row['created_at']?.toString().substring(0, 10) ?? '', style: const TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.w700)),
              trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
              onTap: () => setState(() => _latestResult = row),
            );
          }),
        ],
      ),
    );
  }

  Widget _whiteCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppTheme.softShadow,
      ),
      child: child,
    );
  }
}
