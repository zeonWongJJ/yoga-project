class AppConfig {
  // Chrome 本地调试默认访问 127.0.0.1；真机或局域网调试可通过 --dart-define 覆盖。
  static const String serverIp = String.fromEnvironment('SERVER_IP', defaultValue: '127.0.0.1');
  
  static const String apiBaseUrl = 'http://$serverIp:3000/api';
  static const String assetBaseUrl = 'http://$serverIp:3000';
  
  static const bool isDebug = true;
  static const String testPhone = '13800138000';
  
  static String get baseUrl => apiBaseUrl;
}
