import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';
import '../providers/auth_provider.dart';
import '../utils/page_background.dart';
import 'agreement_detail_page.dart';

/**
 * 智策 V6 会员协议中心 (Agreements Center)
 * 展示门店下发给会员的所有协议（待签署/已签署）
 */
class MemberAgreementsScreen extends StatefulWidget {
  const MemberAgreementsScreen({super.key});

  @override
  State<MemberAgreementsScreen> createState() => _MemberAgreementsScreenState();
}

class _MemberAgreementsScreenState extends State<MemberAgreementsScreen> {
  bool _loading = true;
  List<dynamic> _agreements = [];

  @override
  void initState() {
    super.initState();
    _fetchAgreements();
  }

  Future<void> _fetchAgreements() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.memberPhone == null) return;
    
    setState(() => _loading = true);
    try {
      final res = await ApiService.get('/agreements/member/${auth.memberPhone}');
      if (res['success']) {
        setState(() => _agreements = res['data'] ?? []);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('我的协议', style: TextStyle(fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(onPressed: _fetchAgreements, icon: const Icon(Icons.refresh_rounded, color: AppTheme.primaryColor)),
        ],
      ),
      body: PageBackground(
        child: _loading 
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : _agreements.isEmpty 
            ? _buildEmpty()
            : ListView.builder(
                padding: const EdgeInsets.all(24),
                itemCount: _agreements.length,
                itemBuilder: (context, index) => _buildAgreementCard(_agreements[index], index),
              ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.assignment_turned_in_outlined, size: 80, color: AppTheme.primaryColor.withOpacity(0.1)),
          const SizedBox(height: 16),
          const Text('暂无待签署协议', style: TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildAgreementCard(Map<String, dynamic> item, int index) {
    final isSigned = item['status'] == 'signed';
    
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => AgreementDetailPage(agreement: item)));
        if (result == true) _fetchAgreements();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 10))],
          border: Border.all(color: isSigned ? Colors.transparent : AppTheme.primaryColor.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (isSigned ? Colors.green : AppTheme.primaryColor).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSigned ? Icons.verified_user_rounded : Icons.pending_actions_rounded,
                color: isSigned ? Colors.green : AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['title'] ?? '未知协议', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
                  const SizedBox(height: 4),
                  Text(
                    isSigned ? '已于 ${item['signed_at']?.split(' ')[0]} 签署' : '需要您阅读并签署',
                    style: TextStyle(color: isSigned ? Colors.green : AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFFF0EBE8)),
          ],
        ),
      ),
    ).animate().fadeIn(delay: (index * 100).ms).slideX(begin: 0.1);
  }
}
