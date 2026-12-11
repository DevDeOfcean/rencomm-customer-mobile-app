class ApiConstants {
  // Base URL - Update this with your backend URL
  // Use 10.0.2.2 for Android Emulator to access localhost
  // Primary: Direct USB reverse tunnel (127.0.0.1:5001)
  static const String usbServerUrl = 'http://127.0.0.1:5001';
  // The launch script supplies the current development machine Wi-Fi address.
  static const String wifiServerUrl = String.fromEnvironment(
    'API_WIFI_SERVER_URL',
    defaultValue: 'http://192.168.1.7:5001',
  );

  static String serverUrl = usbServerUrl;

  static String get baseUrl => '$serverUrl/api';

  static void toggleFallback() {
    if (serverUrl == usbServerUrl) {
      serverUrl = wifiServerUrl;
    } else {
      serverUrl = usbServerUrl;
    }
  }

  // Auth endpoints
  static const String login = '/auth/login';
  static const String customerRegister = '/auth/customer/register';
  static const String customerLogin = '/auth/customer/login';
  static const String customerDocuments = '/auth/customer/documents';
  static const String changePassword = '/auth/change-password';
  static const String tenantLogin = '/tenant-auth/login';
  static const String tenantVerifyOtp = '/tenant-auth/verify-otp';
  static const String linkedTenant = '/tenant-auth/linked-tenant';
  static const String logout = '/auth/logout';
  static const String getMe = '/tenant-auth/me';
  static const String refreshToken = '/auth/refresh';
  
  static const String tenantDashboard = '/tenant-dashboard';

  // Property endpoints
  static const String properties = '/properties';

  // Enquiry endpoints
  static const String enquiries = '/enquiries';

  // Repair & Maintenance endpoints
  static const String repairs = '/maintenance';

  // Notification endpoints
  static const String notifications = '/notifications';
  static const String notificationsUnreadCount = '/notifications/unread-count';
  static const String notificationsReadAll = '/notifications/read-all';
  static String notificationRead(String id) => '/notifications/$id/read';
  static String notificationDelete(String id) => '/notifications/$id';

  // Tenant endpoints
  static const String tenants = '/tenants';
  static String tenantDocuments(String tenantId) =>
      '/tenants/$tenantId/documents';
  static String tenantFamilyMembers(String tenantId) =>
      '/tenants/$tenantId/family-members';
  static String tenantFamilyMember(String tenantId, String memberId) =>
      '/tenants/$tenantId/family-members/$memberId';

  // Staff endpoints
  static const String staff = '/staff';
  static const String roles = '/roles';

  // Payment endpoints
  static const String payments = '/tenant-payments';
  static const String paymentReceipt = '/tenant-payments/receipt';

  // Analytics endpoints
  static const String analyticsStaffCollections =
      '/analytics/staff-collections';
  static const String analyticsTenantSummary = '/analytics/tenant-summary';
  static const String analyticsPaymentHistory = '/analytics/payment-history';
  static const String analyticsPropertyAnalytics =
      '/analytics/property-analytics';

  // Settings endpoints
  static const String settings = '/settings';
  static const String settingsLogo = '/settings/logo';

  // Advertisement endpoints
  static const String ads = '/ads';

  // Headers
  static Map<String, String> getHeaders(String? token) {
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }
}
