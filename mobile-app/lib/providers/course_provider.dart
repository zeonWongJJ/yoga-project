import 'package:flutter/material.dart';
import '../services/course_service.dart';

/**
 * 移动端课程状态管理 (V6 智策版)
 * 职责：维护分类与课程列表状态，响应 UI 更新
 */
class CourseProvider extends ChangeNotifier {
  List<dynamic> _categories = [];
  List<dynamic> _courses = [];
  bool _loading = false;
  String? _error;

  List<dynamic> get categories => _categories;
  List<dynamic> get courses => _courses;
  bool get loading => _loading;
  String? get error => _error;

  // 1. 获取分类
  Future<void> fetchCategories() async {
    try {
      final list = await CourseService.getCategories();
      _categories = list;
      // 统一注入"全部"选项
      if (!_categories.any((c) => c['id'] == null)) {
        _categories.insert(0, {'id': null, 'name': '全部'});
      }
    } catch (e) {
      _error = '分类同步失败';
    }
    notifyListeners();
  }

  // 2. 获取课程
  Future<void> fetchCourses([int? categoryId]) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _courses = await CourseService.getAllCourses(categoryId: categoryId);
    } catch (e) {
      _error = '课程列表同步失败';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
