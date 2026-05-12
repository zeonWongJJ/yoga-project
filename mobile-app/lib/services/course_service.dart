import '../services/api_service.dart';

/**
 * 移动端课程领域服务 (V6 智策版)
 */
class CourseService {
  // 获取全馆课程
  static Future<List<dynamic>> getAllCourses({int? categoryId}) async {
    String url = '/courses';
    if (categoryId != null) url += '?category_id=$categoryId';
    
    final res = await ApiService.get(url);
    return res['success'] ? (res['data'] ?? []) : [];
  }

  // 获取分类列表
  static Future<List<dynamic>> getCategories() async {
    final res = await ApiService.get('/categories');
    return res['success'] ? (res['data'] ?? []) : [];
  }
}
