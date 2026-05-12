import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';

/**
 * 智策 V6 协议签署详情页
 * 支持动态加载协议内容，处理电子确认/签署
 */
class AgreementDetailPage extends StatefulWidget {
  final Map<String, dynamic> agreement;
  const AgreementDetailPage({super.key, required this.agreement});

  @override
  State<AgreementDetailPage> createState() => _AgreementDetailPageState();
}

class _AgreementDetailPageState extends State<AgreementDetailPage> {
  bool _isAgreed = false;
  bool _isSubmitting = false;

  Future<void> _handleSign() async {
    if (!_isAgreed) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先勾选同意协议内容')));
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final res = await ApiService.post('/agreements/${widget.agreement['id']}/sign', {
        'signature': 'ConfirmedByMember_${DateTime.now().millisecondsSinceEpoch}' // 模拟签名数据
      });
      if (res['success']) {
        if (mounted) Navigator.pop(context, true);
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('签署失败: ${res['message']}')));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.agreement;
    final isSigned = item['status'] == 'signed';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(item['title'] ?? '协议详情', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isSigned)
                    Container(
                      margin: const EdgeInsets.only(bottom: 32),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.green.withOpacity(0.1)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.verified_rounded, color: Colors.green, size: 24),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('该协议已生效', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w900, fontSize: 15)),
                                Text('签署时间：${item['signed_at']}', style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    item['template_content'] ?? '协议内容加载中...',
                    style: const TextStyle(fontSize: 15, color: Color(0xFF5C5552), height: 1.8, letterSpacing: 0.3),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
          
          if (!isSigned)
            Container(
              padding: EdgeInsets.fromLTRB(28, 20, 28, MediaQuery.of(context).padding.bottom + 20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 30, offset: const Offset(0, -10))],
                borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _isAgreed = !_isAgreed),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _isAgreed,
                          activeColor: AppTheme.primaryColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          onChanged: (val) => setState(() => _isAgreed = val ?? false),
                        ),
                        const Expanded(
                          child: Text('我已阅读并知晓上述协议所有条款', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 64,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _handleSign,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        elevation: 0,
                      ),
                      child: _isSubmitting 
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('确认签署协议', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
