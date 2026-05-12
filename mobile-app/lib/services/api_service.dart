import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';

/**
 * 智策系统统一 API 服务 (V6 旗舰稳定版)
 */
class ApiService {
  static const _storage = FlutterSecureStorage();
  static const Duration _timeout = Duration(seconds: 15);
  static String? _cachedToken;

  static Future<String?> getToken() async {
    if (_cachedToken != null) return _cachedToken;
    _cachedToken = await _storage.read(key: 'token');
    return _cachedToken;
  }

  static String? get currentToken => _cachedToken;

  static Future<void> setToken(String token) async {
    _cachedToken = token;
    await _storage.write(key: 'token', value: token);
  }

  static Future<void> clearToken() async {
    _cachedToken = null;
    await _storage.delete(key: 'token');
  }

  static Map<String, String> _headers(String? token) {
    final headers = {'Content-Type': 'application/json'};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // 1. GET 请求
  static Future<Map<String, dynamic>> get(String endpoint, {BuildContext? context}) async {
    final token = await getToken();
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}$endpoint'),
        headers: _headers(token),
      ).timeout(_timeout);
      return _processResponse(response, context: context);
    } catch (e) {
      return {'success': false, 'message': '网络连接失败'};
    }
  }

  // 2. POST 请求
  static Future<Map<String, dynamic>> post(String endpoint, dynamic body, {BuildContext? context}) async {
    final token = await getToken();
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}$endpoint'),
        headers: _headers(token),
        body: jsonEncode(body),
      ).timeout(_timeout);
      return _processResponse(response, context: context);
    } catch (e) {
      return {'success': false, 'message': '请求发送失败'};
    }
  }

  // 3. PUT 请求
  static Future<Map<String, dynamic>> put(String endpoint, dynamic body, {BuildContext? context}) async {
    final token = await getToken();
    try {
      final response = await http.put(
        Uri.parse('${AppConfig.apiBaseUrl}$endpoint'),
        headers: _headers(token),
        body: jsonEncode(body),
      ).timeout(_timeout);
      return _processResponse(response, context: context);
    } catch (e) {
      return {'success': false, 'message': '修改请求失败'};
    }
  }

  static Future<Map<String, dynamic>> delete(String endpoint, {BuildContext? context}) async {
    final token = await getToken();
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.apiBaseUrl}$endpoint'),
        headers: _headers(token),
      ).timeout(_timeout);
      return _processResponse(response, context: context);
    } catch (e) {
      return {'success': false, 'message': '删除请求失败'};
    }
  }

  static Future<Map<String, dynamic>> multipartPost(
    String endpoint, {
    required Map<String, List<int>> files,
    required Map<String, String> filenames,
    Map<String, String>? fields,
    BuildContext? context,
  }) async {
    final token = await getToken();
    try {
      final request = http.MultipartRequest('POST', Uri.parse('${AppConfig.apiBaseUrl}$endpoint'));
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      if (fields != null) {
        request.fields.addAll(fields);
      }
      for (final entry in files.entries) {
        request.files.add(http.MultipartFile.fromBytes(
          entry.key,
          entry.value,
          filename: filenames[entry.key] ?? '${entry.key}.jpg',
        ));
      }
      final streamed = await request.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamed);
      return _processResponse(response, context: context);
    } catch (e) {
      return {'success': false, 'message': '文件上传失败'};
    }
  }

  // 核心：统一响应处理逻辑
  static Map<String, dynamic> _processResponse(http.Response response, {BuildContext? context}) {
    if (response.statusCode == 401) {
      clearToken();
      // 这里可以扩展跳转登录页逻辑
      return {'success': false, 'code': 'UNAUTHORIZED', 'message': '身份过期，请重新登录'};
    }

    try {
      final decodedBody = utf8.decode(response.bodyBytes);
      final data = jsonDecode(decodedBody);
      if (data is Map<String, dynamic>) {
        return {
          'success': data['success'] ?? (response.statusCode < 300),
          'data': data['data'],
          'message': data['message'] ?? (data['error']?.toString() ?? ''),
          'errorCode': data['errorCode'],
          'status': data['status'] 
        };
      }
      return {'success': true, 'data': data};
    } catch (e) {
      return {'success': false, 'message': '服务器响应解析异常'};
    }
  }
}
