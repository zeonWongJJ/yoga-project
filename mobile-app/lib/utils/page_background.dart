import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PageBackground extends StatelessWidget {
  final Widget child;
  const PageBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(color: AppTheme.surfaceColor),
        // 1:1 还原 Pencil 中的 Soft Light 1
        Positioned(
          left: -100,
          top: -100,
          child: Container(
            width: 500,
            height: 500,
            decoration: const BoxDecoration(
              color: AppTheme.primaryGlow,
              shape: BoxShape.circle,
            ),
          ),
        ),
        // 1:1 还原 Pencil 中的 Soft Light 2
        Positioned(
          right: -150,
          bottom: 100,
          child: Container(
            width: 450,
            height: 450,
            decoration: const BoxDecoration(
              color: AppTheme.secondaryGlow,
              shape: BoxShape.circle,
            ),
          ),
        ),
        // 安全区域包裹的内容
        child,
      ],
    );
  }
}
