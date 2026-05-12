import 'package:flutter/material.dart';

/**
 * 智策 V6 移动端统一设计规范 (Pencil Design - 旗舰完整版)
 */
class AppTheme {
  // 核心色彩
  static const Color primaryColor = Color(0xFFEF8D65);
  static const Color primaryGlow = Color(0xFFFFBA92); // 🌟 补齐
  static const Color secondaryColor = Color(0xFF332D2B);
  static const Color surfaceColor = Color(0xFFFDF8F5);
  
  // 文字颜色
  static const Color textPrimary = Color(0xFF332D2B);
  static const Color textSecondary = Color(0xFF8E837F);
  static const Color textMuted = Color(0xFFC7BDB9);

  // 🌟 补齐缺失的渐变体系
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryColor, Color(0xFFFF9A7B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient flashSaleGradient = LinearGradient(
    colors: [Color(0xFFF56C6C), Color(0xFFFF9A7B)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // 🌟 补齐缺失的阴影体系
  static List<BoxShadow> v6Shadow = [
    BoxShadow(color: const Color(0xFFE2DED9).withOpacity(0.5), blurRadius: 40, offset: const Offset(0, 20))
  ];

  static List<BoxShadow> softShadow = [
    BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 10))
  ];

  static const Color cardShadow = Color(0x0A000000);
  static const Color secondaryGlow = Color(0x1A74B9FF);

  static List<BoxShadow> v6Glow = [
    BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))
  ];

  // 装饰气泡
  static Widget buildDecoBlobs(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -100, right: -50,
          child: Container(width: 300, height: 300, decoration: BoxDecoration(color: primaryColor.withOpacity(0.05), shape: BoxShape.circle)),
        ),
        Positioned(
          bottom: 100, left: -100,
          child: Container(width: 400, height: 400, decoration: BoxDecoration(color: primaryColor.withOpacity(0.03), shape: BoxShape.circle)),
        ),
      ],
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: primaryColor,
      scaffoldBackgroundColor: surfaceColor,
      fontFamily: 'PingFang SC',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: textPrimary),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      colorScheme: ColorScheme.fromSeed(seedColor: primaryColor),
    );
  }
}
