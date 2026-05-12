import '../services/api_service.dart';

/**
 * 移动端会员领域服务 (V6 智策版)
 */
class MemberService {
  // 获取会员完整画像与资产
  static Future<Map<String, dynamic>?> getProfile() async {
    final res = await ApiService.get('/auth/member/me');
    return res['success'] ? res['data'] : null;
  }

  // 获取会员名下可用卡片
  static Future<List<dynamic>> getMyCards(String phone) async {
    final res = await ApiService.get('/members/$phone/cards');
    return res['success'] ? (res['data'] ?? []) : [];
  }

  // 更新个人资料
  static Future<bool> updateAvatar(String avatarUrl) async {
    final res = await ApiService.post('/members/update-profile', {'avatar': avatarUrl});
    return res['success'];
  }
}
