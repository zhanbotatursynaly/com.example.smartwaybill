class AppConstants {
  static const String baseUrl = 'https://api.smartwaybill.io/api/v1';
  static const String tokenKey = 'auth_token';
  static const String userKey = 'user_data';
  static const String appName = 'SmartWaybill';
  
  // Timeouts
  static const int connectTimeout = 15000;
  static const int receiveTimeout = 15000;
  
  // Mismatch thresholds
  static const double weightTolerancePercent = 2.0;
  static const int similarityThreshold = 80; // Levenshtein %
}

class ApiEndpoints {
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String me = '/auth/me';
  static const String waybills = '/waybills';
  static String waybill(String id) => '/waybills/$id';
  static const String extractOcr = '/ai/extract';
  static const String compare = '/ai/compare';
}

class WaybillStatus {
  static const String draft = 'draft';
  static const String analyzing = 'analyzing';
  static const String mismatch = 'mismatch';
  static const String fixed = 'fixed';
  static const String ready = 'ready';
}
