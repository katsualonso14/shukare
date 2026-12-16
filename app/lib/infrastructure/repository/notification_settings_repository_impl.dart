import 'dart:ui';

import 'package:mobile/l10n/app_localizations.dart';

import '../../domain/entity/notification_settings.dart';
import '../../domain/entity/wake_up_record.dart';
import '../../domain/entity/wake_up_status.dart';
import '../../domain/repository/notification_settings_repository.dart';
import '../../domain/service/reminder_planner.dart';
import '../datasource/notification_schedule_datasource.dart';
import '../datasource/preference_datasource.dart';

class NotificationSettingsRepositoryImpl
    implements NotificationSettingsRepository {
  NotificationSettingsRepositoryImpl(
    this._preference,
    this._schedule, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;
  final PreferenceDatasource _preference;
  final NotificationScheduleDatasource _schedule;
  final DateTime Function() _clock;

  static const _planner = ReminderPlanner();

  /// 予約し直しを1本の列に並べる。起動・復帰・記録の変更が重なっても、
  /// 古い状態を読んだ側があとから予約を上書きしないようにする。
  Future<void> _queue = Future.value();

  @override
  Future<NotificationSettings> get() async {
    return _preference.getNotificationSettings();
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    await _preference.setNotificationEnabled(enabled);
    await _apply();
  }

  @override
  Future<void> setTime(int hour, int minute) async {
    await _preference.setNotificationTime(hour, minute);
    await _apply();
  }

  @override
  Future<void> reschedule() => _apply();

  Future<void> _apply() {
    final next = _queue.catchError((_) {}).then((_) => _applyNow());
    _queue = next;
    return next;
  }

  Future<void> _applyNow() async {
    final settings = _preference.getNotificationSettings();
    if (!settings.enabled) {
      await _schedule.cancelReminders();
      return;
    }
    final now = _clock();
    final todayRecorded = await _isRecorded(now);

    final dates = _planner.plan(
      now: now,
      hour: settings.hour,
      minute: settings.minute,
      todayRecorded: todayRecorded,
    );
    final l10n = _localizations();
    await _schedule.scheduleReminders(
      dates: dates,
      title: l10n.reminderTitle,
      body: l10n.reminderBody,
    );
  }

  /// [now] の日に記録（✨🌙☁️のどれか）があるか
  Future<bool> _isRecorded(DateTime now) async {
    final records = await _preference.getWakeUpRecords();
    final raw = records[_dateKey(now)];
    if (raw == null) return false;
    return WakeUpRecord.fromJson(raw).status != WakeUpStatus.none;
  }

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static AppLocalizations _localizations() {
    final code = PlatformDispatcher.instance.locale.languageCode;
    final supported = AppLocalizations.supportedLocales
        .any((l) => l.languageCode == code);
    return lookupAppLocalizations(Locale(supported ? code : 'en'));
  }
}
