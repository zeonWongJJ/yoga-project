import 'package:flutter/material.dart';
import 'dart:ui';
import 'home_content.dart';
import 'schedule_screen.dart';
import 'profile_screen.dart';
import 'dynamics_screen.dart';
import 'my_cards_screen.dart';
import '../theme/app_theme.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  
  final _screens = const [
    HomeContent(),
    ScheduleScreen(),
    MyCardsScreen(),
    DynamicsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: SafeArea(
        child: _buildLiquidGlassNav(),
      ),
    );
  }

  Widget _buildLiquidGlassNav() {
    return Container(
      height: 76,
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 12), 
      child: ClipRRect(
        borderRadius: BorderRadius.circular(38),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.92),
              borderRadius: BorderRadius.circular(38),
              border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20)],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(0, Icons.home_rounded, '首页'),
                _navItem(1, Icons.calendar_today_rounded, '约课'),
                _navItem(2, Icons.credit_card_rounded, '卡包'),
                _navItem(3, Icons.explore_rounded, '发现'),
                _navItem(4, Icons.person_rounded, '我的'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    final isSelected = _currentIndex == index;
    
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _currentIndex = index),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutQuint,
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryColor : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
            boxShadow: isSelected ? [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))] : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : AppTheme.textSecondary.withOpacity(0.6),
                size: 20,
              ),
              const SizedBox(height: 2),
              // 🌟 修正：始终显示文字，通过颜色区分选中态
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppTheme.textSecondary.withOpacity(0.6), 
                  fontSize: 10, 
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
