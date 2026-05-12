import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/page_background.dart';
import '../providers/auth_provider.dart';
import 'card_detail_screen.dart';

class MyCardsScreen extends StatefulWidget {
  const MyCardsScreen({super.key});

  @override
  State<MyCardsScreen> createState() => _MyCardsScreenState();
}

class _MyCardsScreenState extends State<MyCardsScreen> {
  List<dynamic> _cards = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCards());
  }

  Future<void> _loadCards() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final phone = authProvider.memberPhone;
    
    if (phone == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    if (mounted) setState(() => _loading = true);
    final result = await ApiService.get('/cards?phone=$phone', context: context);
    
    if (mounted) {
      setState(() {
        _cards = result['data'] ?? [];
        _loading = false;
      });
      
      if (result['success'] == false) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['error'] ?? '加载失败'))
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '我的卡包',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: Color(0xFF332D2B),
            fontFamily: 'Playfair Display',
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: _loadCards,
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.refresh_rounded, color: AppTheme.primaryColor, size: 20),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: PageBackground(
        child: _loading 
          ? const Center(child: CircularProgressIndicator())
          : _cards.isEmpty
            ? _buildEmptyState()
            : _buildCardsList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.credit_card_off_outlined, size: 80, color: Colors.grey[200]),
          const SizedBox(height: 16),
          const Text('暂无可用会员卡', style: TextStyle(color: AppTheme.textMuted, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildCardsList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 120, 20, 100),
      itemCount: _cards.length,
      itemBuilder: (context, index) {
        final card = _cards[index];
        return _buildCardItem(card);
      },
    );
  }

  Widget _buildCardItem(dynamic card) {
    final String cardName = card['template_name'] ?? '会员卡';
    final int? balance = card['remaining_count'];
    final dynamic balanceValue = card['remaining_value'];
    final bool isValue = card['card_type'] == 'value';

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => CardDetailScreen(cardId: card['id'])),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 24),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          gradient: isValue 
            ? AppTheme.primaryGradient
            : AppTheme.flashSaleGradient,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: (isValue ? AppTheme.primaryColor : Colors.black).withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, 10),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  cardName, 
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 0.5)
                ),
                const Icon(Icons.auto_awesome, color: Colors.white70),
              ],
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('当前余额', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(
                      balance != null ? '$balance 次' : (balanceValue != null ? '¥$balanceValue' : '无限次'),
                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 1, fontFamily: 'JetBrains Mono'),
                    ),
                  ],
                ),
                Text(
                  '有效期: ${card['expire_date'] ?? '永久有效'}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
