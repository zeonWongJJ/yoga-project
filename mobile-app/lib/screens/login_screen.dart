import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import 'main_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // 🌟 默认填入测试账号，方便开发
  final _phoneController = TextEditingController(text: '13800138000');
  final _codeController = TextEditingController(text: '000000');
  bool _codeSent = false;
  int _countdown = 0;
  
  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty || !RegExp(r'^1[3-9]\d{9}$').hasMatch(phone)) {
      _showMsg('请输入有效的手机号码', isError: true);
      return;
    }
    
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.sendCode(phone);
    
    if (success) {
      setState(() { _codeSent = true; _countdown = 60; });
      _startCountdown();
      if (auth.devCode != null) {
        _showMsg('验证码已发送: ${auth.devCode}');
        _codeController.text = auth.devCode!;
      }
    } else {
      _showMsg(auth.error ?? '发送失败', isError: true);
    }
  }

  void _startCountdown() {
    Future.delayed(const Duration(seconds: 1), () {
      if (_countdown > 0 && mounted) {
        setState(() => _countdown--);
        _startCountdown();
      }
    });
  }

  void _showMsg(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isError ? Colors.redAccent : AppTheme.primaryColor,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      )
    );
  }

  Future<void> _login() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.login(_phoneController.text, _codeController.text);
    if (success && mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainScreen()));
    } else if (mounted) {
      _showMsg(auth.error ?? '登录失败', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceColor,
      body: Stack(
        children: [
          AppTheme.buildDecoBlobs(context),
          
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32), boxShadow: AppTheme.softShadow),
                      child: const Icon(Icons.self_improvement_rounded, size: 64, color: AppTheme.primaryColor),
                    ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
                    
                    const SizedBox(height: 32),
                    const Text('太太之光', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.textPrimary, letterSpacing: 2)),
                    const Text('YOGA MANAGEMENT V6', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppTheme.textMuted, letterSpacing: 3)),
                    
                    const SizedBox(height: 60),
                    
                    _buildInput(controller: _phoneController, label: '手机号码', icon: Icons.phone_iphone_rounded, kbType: TextInputType.phone),
                    const SizedBox(height: 20),
                    
                    Row(
                      children: [
                        Expanded(child: _buildInput(controller: _codeController, label: '验证码', icon: Icons.lock_outline_rounded, kbType: TextInputType.number)),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: _countdown > 0 ? null : _sendCode,
                          child: Container(
                            height: 58, padding: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(
                              color: _countdown > 0 ? const Color(0xFFF0EBE8) : AppTheme.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _countdown > 0 ? '${_countdown}s' : '获取',
                              style: TextStyle(color: _countdown > 0 ? AppTheme.textMuted : AppTheme.primaryColor, fontWeight: FontWeight.w900, fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 40),
                    
                    // 🌟 登录按钮区域
                    Consumer<AuthProvider>(
                      builder: (context, auth, _) {
                        return Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 64,
                              child: ElevatedButton(
                                onPressed: auth.loading ? null : _login,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryColor,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                ),
                                child: auth.loading 
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : const Text('立即进入', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1)),
                              ),
                            ),
                            const SizedBox(height: 20),
                            // 🌟 针对测试阶段的“极速通道”
                            TextButton(
                              onPressed: auth.loading ? null : () => _login(),
                              child: Text(
                                '使用测试账号一键登录', 
                                style: TextStyle(color: AppTheme.primaryColor.withOpacity(0.6), fontSize: 13, fontWeight: FontWeight.bold, decoration: TextDecoration.underline)
                              ),
                            ),
                          ],
                        );
                      }
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInput({required TextEditingController controller, required String label, required IconData icon, TextInputType? kbType}) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 20, offset: const Offset(0, 10))]),
      child: TextField(
        controller: controller,
        keyboardType: kbType,
        style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13, fontWeight: FontWeight.bold),
          prefixIcon: Icon(icon, color: AppTheme.primaryColor, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }
}
