import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';
import '../providers/auth_provider.dart';
import 'package:provider/provider.dart';

class ContractSignScreen extends StatefulWidget {
  const ContractSignScreen({super.key});

  @override
  State<ContractSignScreen> createState() => _ContractSignScreenState();
}

class _ContractSignScreenState extends State<ContractSignScreen> {
  bool _isAgreed = false;
  bool _isSubmitting = false;

  Future<void> _handleSign() async {
    if (!_isAgreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先阅读并勾选同意协议内容')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    try {
      final res = await ApiService.put('/members/${authProvider.memberPhone}/sign-contract', {});
      if (res['success'] == true) {
        // 更新本地 AuthProvider 状态
        if (authProvider.member != null) {
          final updatedMember = Map<String, dynamic>.from(authProvider.member!);
          updatedMember['has_signed_contract'] = 1;
          await authProvider.updateProfile(updatedMember);
        }
        if (mounted) Navigator.pop(context, true);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('签署失败: ${res['message']}')),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('签署失败: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isSigned = authProvider.member?['has_signed_contract'] == 1;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('健康声明与免责协议', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isSigned)
                    Container(
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.withOpacity(0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle_rounded, color: Colors.green, size: 20),
                          SizedBox(width: 12),
                          Text('您已于历史记录中签署此协议', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 13)),
                        ],
                      ),
                    ),
                  _buildSection('一、健康声明', '本人郑重声明，本人身体健康状况良好，无心脏病、高血压、严重哮喘或其他不适宜进行瑜伽练习的疾病。若有特殊情况（如怀孕、术后恢复等），已提前告知老师。'),
                  const SizedBox(height: 24),
                  _buildSection('二、安全须知', '练习过程中，本人将严格遵守老师的指导。如感到任何剧烈疼痛或不适，将立即停止练习并告知老师，不强行进行超出身体承受范围的动作。'),
                  const SizedBox(height: 24),
                  _buildSection('三、免责声明', '瑜伽练习存在一定的身体挑战风险。场馆已提供专业的指导和环境，由于本人隐瞒病情或违规操作导致的伤害，由本人自行承担相关责任。'),
                  const SizedBox(height: 24),
                  _buildSection('四、个人财物', '请妥善保管个人贵重物品，场馆对练习期间遗失的个人物品不承担赔偿责任。'),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
          if (!isSigned)
            Container(
              padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -5))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Checkbox(
                        value: _isAgreed,
                        activeColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        onChanged: (val) => setState(() => _isAgreed = val ?? false),
                      ),
                      const Expanded(
                        child: Text('我已认真阅读并同意以上所有条款', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _handleSign,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: _isSubmitting 
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('立即签署并确认', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 20),
              child: const Text('太太之光瑜伽馆 数字化存证', style: TextStyle(color: AppTheme.textMuted, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
        const SizedBox(height: 12),
        Text(content, style: const TextStyle(fontSize: 14, color: AppTheme.textMuted, height: 1.6)),
      ],
    );
  }
}
