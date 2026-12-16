import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// ローカル通知のスケジュール（プラットフォーム実装）
class NotificationScheduleDatasource {
  NotificationScheduleDatasource() : _plugin = FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'daily_reminder',
    '每日のリマインド',
    description: '習慣のリマインド用',
    importance: Importance.low,
    playSound: false,
    enableVibration: false,
  );

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Tokyo'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: false,
    );
    const initSettings = InitializationSettings(android: android, iOS: ios);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onSelect,
    );

    if (Platform.isAndroid) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.createNotificationChannel(_channel);
      await androidImpl?.requestNotificationsPermission();
    }

    _initialized = true;
  }

  void _onSelect(NotificationResponse response) {}

  /// 旧版（〜1.1.6）が使っていた毎日リピートの通知 id
  static const int _legacyDailyId = 0;

  /// 日別に予約するリマインドの id の先頭（100, 101, …）
  static const int _reminderBaseId = 100;

  /// 予約しうるリマインドの最大件数（iOS の保留上限 64 より十分小さく）
  static const int _maxReminders = 31;

  /// 「今日の記録はつけましたか？」を [dates] の日時に1件ずつ予約する
  ///
  /// 既存のリマインド（旧版の毎日リピートを含む）はすべて取り消してから積み直す。
  Future<void> scheduleReminders({
    required List<DateTime> dates,
    required String title,
    required String body,
  }) async {
    await initialize();
    await cancelReminders();

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channel.id,
        _channel.name,
        channelDescription: _channel.description,
        importance: Importance.low,
        priority: Priority.min,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentSound: false,
      ),
    );

    for (var i = 0; i < dates.length && i < _maxReminders; i++) {
      final d = dates[i];
      await _plugin.zonedSchedule(
        _reminderBaseId + i,
        title,
        body,
        tz.TZDateTime(tz.local, d.year, d.month, d.day, d.hour, d.minute),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  /// 予約済みのリマインドをすべて取り消す
  Future<void> cancelReminders() async {
    await initialize();
    await _plugin.cancel(_legacyDailyId);
    for (var i = 0; i < _maxReminders; i++) {
      await _plugin.cancel(_reminderBaseId + i);
    }
  }
}
