import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/failures.dart';
import '../../core/models/notification_model.dart';
import '../../core/network/api_client.dart';

class NotificationRepository {
  final ApiClient _apiClient;

  NotificationRepository(this._apiClient);

  /// Fetch notifications for the authenticated user/tenant
  Future<List<NotificationModel>> getNotifications({
    bool? unreadOnly,
    int limit = 50,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        ApiConstants.notifications,
        queryParameters: {
          if (unreadOnly == true) 'unreadOnly': 'true',
          'limit': limit,
        },
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final List<dynamic> list = response.data['notifications'] ?? [];
        return list
            .map((item) =>
                NotificationModel.fromJson(item as Map<String, dynamic>))
            .toList();
      } else {
        throw ServerFailure(
            response.data['message'] ?? 'Failed to fetch notifications');
      }
    } on DioException catch (e) {
      final msg = e.response?.data is Map ? e.response?.data['message'] : null;
      throw ServerFailure(msg ?? 'Network error fetching notifications');
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString());
    }
  }

  /// Get total unread notifications count
  Future<int> getUnreadCount() async {
    try {
      final response = await _apiClient.dio.get(
        ApiConstants.notificationsUnreadCount,
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        return response.data['unreadCount'] as int? ?? 0;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }

  /// Mark a single notification as read
  Future<void> markAsRead(String id) async {
    try {
      await _apiClient.dio.put(ApiConstants.notificationRead(id));
    } catch (e) {
      // Allow optimistic UI update even on minor network delay
    }
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead() async {
    try {
      await _apiClient.dio.put(ApiConstants.notificationsReadAll);
    } catch (e) {
      // Allow optimistic UI update
    }
  }

  /// Delete a single notification
  Future<void> deleteNotification(String id) async {
    try {
      await _apiClient.dio.delete(ApiConstants.notificationDelete(id));
    } catch (e) {
      // Allow optimistic UI update
    }
  }

  /// Clear all notifications
  Future<void> clearAllNotifications() async {
    try {
      await _apiClient.dio.delete(ApiConstants.notifications);
    } catch (e) {
      // Allow optimistic UI update
    }
  }
}
