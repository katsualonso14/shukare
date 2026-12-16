import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/infrastructure/datasource/notification_schedule_datasource.dart';
import 'package:mobile/infrastructure/datasource/preference_datasource.dart';
import 'package:mobile/infrastructure/repository/notification_settings_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 実際の通知プラグインを呼ばず、予約内容だけを覚える
class _FakeSchedule extends NotificationScheduleDatasource {
  List<DateTime>? scheduled;
  int cancelCount = 0;

  @override
  Future<void> scheduleReminders({
    required List<DateTime> dates,
    required String title,
    required String body,
  }) async {
    scheduled = dates;
  }

  @override
  Future<void> cancelReminders() async {
    cancelCount++;
    scheduled = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 12, 17, 9, 0);

  Future<(NotificationSettingsRepositoryImpl, _FakeSchedule)> build(
      Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues(prefs);
    final sp = await SharedPreferences.getInstance();
    final fake = _FakeSchedule();
    final repo = NotificationSettingsRepositoryImpl(
      PreferenceDatasource(sp),
      fake,
      clock: () => now,
    );
    return (repo, fake);
  }

  String recordsJson(String status) => jsonEncode({
        '2026-12-17': {'date': '2026-12-17', 'status': status},
      });

  test('今日が未記録なら今日の通知時刻から予約する', () async {
    final (repo, fake) = await build({});
    await repo.reschedule();
    expect(fake.scheduled!.first, DateTime(2026, 12, 17, 20, 0));
    expect(fake.scheduled!.length, 14);
  });

  test('今日が記録済みなら今日は予約しない', () async {
    final (repo, fake) = await build({'wake_up_records': recordsJson('success')});
    await repo.reschedule();
    expect(fake.scheduled!.first, DateTime(2026, 12, 18, 20, 0));
  });

  test('通知 OFF なら予約せず全部取り消す', () async {
    final (repo, fake) = await build({});
    await repo.setEnabled(false);
    expect(fake.scheduled, isNull);
    expect(fake.cancelCount, 1);
  });

  test('時刻を変えると新しい時刻で今日の記録を見て予約し直す', () async {
    final (repo, fake) = await build({'wake_up_records': recordsJson('adjusted')});
    await repo.setTime(7, 30);
    expect(fake.scheduled!.first, DateTime(2026, 12, 18, 7, 30));
  });

  test('重なって呼ばれても最後の状態で予約が終わる', () async {
    final (repo, fake) = await build({});
    final first = repo.reschedule();
    final sp = await SharedPreferences.getInstance();
    await sp.setString('wake_up_records', recordsJson('success'));
    await Future.wait([first, repo.reschedule()]);
    expect(fake.scheduled!.first, DateTime(2026, 12, 18, 20, 0));
  });
}
