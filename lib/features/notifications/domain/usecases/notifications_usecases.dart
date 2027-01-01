import '../entities/app_notification.dart';
import '../repositories/notifications_repository.dart';

class WatchNotifications {
  const WatchNotifications(this._repository);
  final NotificationsRepository _repository;

  Stream<List<AppNotification>> call(String uid) => _repository.watch(uid);
}

class MarkNotificationsRead {
  const MarkNotificationsRead(this._repository);
  final NotificationsRepository _repository;

  Future<void> call(String uid, Iterable<String> notificationIds) =>
      _repository.markRead(uid, notificationIds);
}
