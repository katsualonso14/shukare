import '../entity/notification_settings.dart';

/// 通知設定の永続化・スケジュール（Domain Repository インターフェース）
abstract class NotificationSettingsRepository {
  Future<NotificationSettings> get();
  Future<void> setEnabled(bool enabled);
  Future<void> setTime(int hour, int minute);

  /// 今日の記録の有無を見て「今日の記録はつけましたか？」を予約し直す
  ///
  /// 通知が OFF ならすべて取り消す。
  Future<void> reschedule();
}
