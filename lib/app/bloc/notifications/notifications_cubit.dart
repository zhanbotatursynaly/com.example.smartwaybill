import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/notification_repository.dart';
import 'notifications_state.dart';

class NotificationsCubit extends Cubit<NotificationsState> {
  final NotificationRepository _repo;

  NotificationsCubit(this._repo) : super(NotificationsState.initial());

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final notifications = await _repo.fetchNotifications();
      emit(state.copyWith(isLoading: false, notifications: notifications, clearError: true));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> markAsRead(String id) async {
    try {
      await _repo.markAsRead(id);
      final updated = state.notifications
          .map((notification) => notification.id == id ? notification.copyWith(isRead: true) : notification)
          .toList();
      emit(state.copyWith(notifications: updated, clearError: true));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }
}
