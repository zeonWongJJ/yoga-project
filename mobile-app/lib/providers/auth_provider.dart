import 'package:flutter/material.dart';
import '../services/api_service.dart';

/**
 * 智策系统会员认证 Provider (V6 Member Track)
 */
class AuthProvider with ChangeNotifier {
  Map<String, dynamic>? _member;
  bool _loading = false;
  String? _error;
  String? _devCode;

  Map<String, dynamic>? get member => _member;
  bool get loading => _loading;
  String? get error => _error;
  String? get devCode => _devCode;
  
  // 🌟 补齐 UI 期待的属性
  String? get memberPhone => _member?['phone'];
  String? get token => ApiService.currentToken; // 🌟 穿透获取
  
  bool get isLoggedIn => _member != null;
  bool get isAuthenticated => _member != null;
  
  // 🌟 补齐：判断是否为正式会员（非访客）
  bool get isMember => _member != null && _member!['member_type'] != 'guest';

  Future<void> init() async {
    final token = await ApiService.getToken();
    if (token != null) {
      await getMemberInfo();
    }
    notifyListeners();
  }

  // 1. 发送验证码
  Future<bool> sendCode(String phone) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await ApiService.post('/auth/member/send-code', {'phone': phone});
      if (res['success']) {
        _devCode = res['data']?['devCode']?.toString();
        return true;
      } else {
        _error = res['message'];
        return false;
      }
    } catch (e) {
      _error = '网络波动，请稍后再试';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // 2. 会员登录
  Future<bool> login(String phone, String code) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await ApiService.post('/auth/member/login', {'phone': phone, 'code': code});
      if (res['success']) {
        final token = res['data']['token'];
        _member = res['data']['member'];
        await ApiService.setToken(token);
        return true;
      } else {
        _error = res['message'];
        return false;
      }
    } catch (e) {
      _error = '登录服务暂不可用';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // 🌟 补齐：捷径登录 (演示专用)
  Future<bool> bypassLogin() async {
    return await login('13800138000', '000000');
  }

  // 🌟 补齐：UI 同步画像的方法
  Future<bool> updateProfile(Map<String, dynamic> data) async {
    _member = data;
    notifyListeners();
    return true;
  }

  // 3. 获取最新会员信息
  Future<void> getMemberInfo() async {
    try {
      final res = await ApiService.get('/auth/member/me');
      if (res['success']) {
        _member = res['data'];
      } else {
        _member = null;
        await ApiService.clearToken();
      }
    } catch (e) {
      _member = null;
    }
    notifyListeners();
  }

  Future<void> logout() async {
    await ApiService.clearToken();
    _member = null;
    notifyListeners();
  }
}
