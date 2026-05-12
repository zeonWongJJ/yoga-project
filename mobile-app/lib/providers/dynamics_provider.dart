import 'package:flutter/material.dart';
import '../services/api_service.dart';

/// 门店动态 Provider (V6 智策版)
class DynamicsProvider extends ChangeNotifier {
  List<dynamic> _dynamics = [];
  bool _loading = false;
  String? _error;
  
  List<dynamic> get dynamics => _dynamics;
  bool get loading => _loading;
  String? get error => _error;
  
  /// 获取门店动态列表
  Future<void> fetchDynamics({int? storeId}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    
    try {
      final res = await ApiService.get('/dynamics?store_id=${storeId ?? 1}&status=1');
      
      if (res['success']) {
        final data = res['data'];
        if (data is Map && data['list'] != null) {
          _dynamics = List<dynamic>.from(data['list']);
        } else if (data is List) {
          _dynamics = List<dynamic>.from(data);
        } else {
          _dynamics = [];
        }
      } else {
        _error = res['message'];
      }
    } catch (e) {
      _error = '网络同步异常';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
  
  /// 点赞/取消点赞动态
  Future<bool> toggleLike(int dynamicId, String userId) async {
    try {
      final res = await ApiService.post('/likes/toggle', {
        'dynamic_id': dynamicId,
        'user_id': userId,
      });
      
      if (res['success']) {
        final liked = res['data']?['liked'] ?? false;
        final index = _dynamics.indexWhere((d) => d['id'] == dynamicId);
        if (index != -1) {
          final currentLiked = _dynamics[index]['is_liked'] ?? false;
          if (liked && !currentLiked) {
            _dynamics[index]['like_count'] = (_dynamics[index]['like_count'] ?? 0) + 1;
          } else if (!liked && currentLiked) {
            _dynamics[index]['like_count'] = (_dynamics[index]['like_count'] ?? 1) - 1;
          }
          _dynamics[index]['is_liked'] = liked;
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  
  /// 添加评论
  Future<Map<String, dynamic>?> addComment({
    required int dynamicId,
    required String userId,
    required String content,
    int? parentId,
    int? replyTo,
  }) async {
    try {
      final res = await ApiService.post('/comments', {
        'dynamic_id': dynamicId,
        'user_id': userId,
        'content': content,
        'parent_id': parentId ?? 0,
        'reply_to': replyTo,
      });
      
      if (res['success']) {
        final index = _dynamics.indexWhere((d) => d['id'] == dynamicId);
        if (index != -1) {
          _dynamics[index]['comment_count'] = (_dynamics[index]['comment_count'] ?? 0) + 1;
          notifyListeners();
        }
        return res['data'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
