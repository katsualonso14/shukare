import '../repository/notification_settings_repository.dart';

/// 「今日の記録はつけましたか？」通知を今の記録状況に合わせて予約し直す
class RescheduleReminderUsecase {
  RescheduleReminderUsecase(this._repository);
  final NotificationSettingsRepository _repository;

  Future<void> call() => _repository.reschedule();
}
