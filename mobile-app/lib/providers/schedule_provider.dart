import 'package:flutter/material.dart';
import '../services/api_service.dart';

/**
 * 移动端排课状态管理 (V6 智策版)
 */
class ScheduleProvider extends ChangeNotifier {
  List<dynamic> _schedules = [];
  bool _loading = false;
  String? _error;

  List<dynamic> get schedules => _schedules;
  bool get loading => _loading;
  String? get error => _error;

  // 根据日期加载排课
  Future<void> fetchSchedules(String date) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await ApiService.get('/schedules?date=$date');
      if (res['success']) {
        _schedules = res['data'] ?? [];
      } else {
        _error = res['message'];
      }
    } catch (e) {
      _error = '排课同步异常';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
