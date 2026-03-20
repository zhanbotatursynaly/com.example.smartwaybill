import '../../models/app_notification.dart';

class NotificationsState {
  final bool isLoading;
  final List<AppNotification> notifications;
  final String? error;

  const NotificationsState({required this.isLoading, required this.notifications, required this.error});

  factory NotificationsState.initial() => const NotificationsState(isLoading: false, notifications: [], error: null);

  NotificationsState copyWith({
    bool? isLoading,
    List<AppNotification>? notifications,
    String? error,
    bool clearError = false,
  }) {
    return NotificationsState(
      isLoading: isLoading ?? this.isLoading,
      notifications: notifications ?? this.notifications,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
