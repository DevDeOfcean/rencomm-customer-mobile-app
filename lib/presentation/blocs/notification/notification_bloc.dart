import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../core/models/notification_model.dart';
import '../../../data/repositories/notification_repository.dart';

// ================= EVENTS =================
abstract class NotificationEvent extends Equatable {
  const NotificationEvent();

  @override
  List<Object?> get props => [];
}

class LoadNotifications extends NotificationEvent {
  final bool? unreadOnly;
  final bool isSilent;

  const LoadNotifications({this.unreadOnly, this.isSilent = false});

  @override
  List<Object?> get props => [unreadOnly, isSilent];
}

class RefreshUnreadCount extends NotificationEvent {
  const RefreshUnreadCount();
}

class MarkNotificationRead extends NotificationEvent {
  final String id;

  const MarkNotificationRead(this.id);

  @override
  List<Object?> get props => [id];
}

class MarkAllNotificationsRead extends NotificationEvent {
  const MarkAllNotificationsRead();
}

class DeleteNotification extends NotificationEvent {
  final String id;

  const DeleteNotification(this.id);

  @override
  List<Object?> get props => [id];
}

class ClearAllNotifications extends NotificationEvent {
  const ClearAllNotifications();
}

// ================= STATES =================
abstract class NotificationState extends Equatable {
  const NotificationState();

  @override
  List<Object?> get props => [];
}

class NotificationInitial extends NotificationState {}

class NotificationLoading extends NotificationState {}

class NotificationLoaded extends NotificationState {
  final List<NotificationModel> notifications;
  final int unreadCount;

  const NotificationLoaded({
    required this.notifications,
    required this.unreadCount,
  });

  @override
  List<Object?> get props => [notifications, unreadCount];

  NotificationLoaded copyWith({
    List<NotificationModel>? notifications,
    int? unreadCount,
  }) {
    return NotificationLoaded(
      notifications: notifications ?? this.notifications,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}

class NotificationError extends NotificationState {
  final String message;

  const NotificationError(this.message);

  @override
  List<Object?> get props => [message];
}

// ================= BLOC =================
class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final NotificationRepository _notificationRepository;

  NotificationBloc(this._notificationRepository)
      : super(NotificationInitial()) {
    on<LoadNotifications>(_onLoadNotifications);
    on<RefreshUnreadCount>(_onRefreshUnreadCount);
    on<MarkNotificationRead>(_onMarkNotificationRead);
    on<MarkAllNotificationsRead>(_onMarkAllNotificationsRead);
    on<DeleteNotification>(_onDeleteNotification);
    on<ClearAllNotifications>(_onClearAllNotifications);
  }

  Future<void> _onLoadNotifications(
    LoadNotifications event,
    Emitter<NotificationState> emit,
  ) async {
    if (!event.isSilent && state is! NotificationLoaded) {
      emit(NotificationLoading());
    }

    try {
      final notifications = await _notificationRepository.getNotifications(
        unreadOnly: event.unreadOnly,
      );
      final unreadCount = notifications.where((n) => !n.isRead).length;

      emit(NotificationLoaded(
        notifications: notifications,
        unreadCount: unreadCount,
      ));
    } catch (e) {
      if (state is! NotificationLoaded) {
        emit(NotificationError(e.toString()));
      }
    }
  }

  Future<void> _onRefreshUnreadCount(
    RefreshUnreadCount event,
    Emitter<NotificationState> emit,
  ) async {
    try {
      final unreadCount = await _notificationRepository.getUnreadCount();
      if (state is NotificationLoaded) {
        final current = state as NotificationLoaded;
        emit(current.copyWith(unreadCount: unreadCount));
      }
    } catch (_) {}
  }

  Future<void> _onMarkNotificationRead(
    MarkNotificationRead event,
    Emitter<NotificationState> emit,
  ) async {
    if (state is NotificationLoaded) {
      final current = state as NotificationLoaded;
      final updatedList = current.notifications.map((n) {
        if (n.id == event.id) {
          return n.copyWith(isRead: true);
        }
        return n;
      }).toList();

      final newUnreadCount = updatedList.where((n) => !n.isRead).length;
      emit(NotificationLoaded(
        notifications: updatedList,
        unreadCount: newUnreadCount,
      ));
    }

    try {
      await _notificationRepository.markAsRead(event.id);
    } catch (_) {}
  }

  Future<void> _onMarkAllNotificationsRead(
    MarkAllNotificationsRead event,
    Emitter<NotificationState> emit,
  ) async {
    if (state is NotificationLoaded) {
      final current = state as NotificationLoaded;
      final updatedList =
          current.notifications.map((n) => n.copyWith(isRead: true)).toList();

      emit(NotificationLoaded(
        notifications: updatedList,
        unreadCount: 0,
      ));
    }

    try {
      await _notificationRepository.markAllAsRead();
    } catch (_) {}
  }

  Future<void> _onDeleteNotification(
    DeleteNotification event,
    Emitter<NotificationState> emit,
  ) async {
    if (state is NotificationLoaded) {
      final current = state as NotificationLoaded;
      final updatedList =
          current.notifications.where((n) => n.id != event.id).toList();
      final newUnreadCount = updatedList.where((n) => !n.isRead).length;

      emit(NotificationLoaded(
        notifications: updatedList,
        unreadCount: newUnreadCount,
      ));
    }

    try {
      await _notificationRepository.deleteNotification(event.id);
    } catch (_) {}
  }

  Future<void> _onClearAllNotifications(
    ClearAllNotifications event,
    Emitter<NotificationState> emit,
  ) async {
    emit(const NotificationLoaded(
      notifications: [],
      unreadCount: 0,
    ));

    try {
      await _notificationRepository.clearAllNotifications();
    } catch (_) {}
  }
}
