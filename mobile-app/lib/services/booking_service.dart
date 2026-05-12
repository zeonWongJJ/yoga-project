import '../services/api_service.dart';

/**
 * 移动端预约领域服务 (V6 智策版)
 */
class BookingService {
  // 获取当前预约列表
  static Future<List<dynamic>> getMyBookings(String phone) async {
    final res = await ApiService.get('/bookings/my?phone=$phone');
    return res['success'] ? (res['data'] ?? []) : [];
  }

  // 提交预约
  static Future<Map<String, dynamic>> submitBooking(Map<String, dynamic> data) async {
    return await ApiService.post('/bookings', data);
  }

  // 取消预约
  static Future<Map<String, dynamic>> cancelMyBooking(int bookingId) async {
    // 💡 针对后端重构后的路径 /id/cancel
    final res = await ApiService.put('/bookings/$bookingId/cancel', {});
    return res;
  }
}
