import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/infrastructure/analytics/analytics_service.dart';

/// logEvent に渡された名前とパラメータだけを記録する。
/// Firebase のイベント名は後から変えると過去の集計と繋がらなくなるので、
/// 名前とパラメータをテストで固定しておく。
class _FakeAnalytics implements FirebaseAnalytics {
  final events = <(String, Map<String, Object>?)>[];

  /// record の == は Map を参照で比べるので、中身で比べられる形にして返す。
  List<List<Object?>> get logged =>
      [for (final (name, params) in events) [name, params]];

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
    AnalyticsCallOptions? callOptions,
  }) async {
    events.add((name, parameters));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeAnalytics fake;
  late AnalyticsService service;

  setUp(() {
    fake = _FakeAnalytics();
    service = AnalyticsService(fake);
  });

  test('目標起床時刻の変更を時と分つきで送る', () async {
    await service.logTargetWakeUpTimeSet(hour: 6, minute: 30);
    expect(fake.logged.single,
        ['target_wake_up_time_set', {'hour': 6, 'minute': 30}]);
  });

  test('通知のオンオフを 0/1 で送る', () async {
    await service.logNotificationToggled(enabled: true);
    await service.logNotificationToggled(enabled: false);
    expect(fake.logged, [
      ['notification_toggled', {'enabled': 1}],
      ['notification_toggled', {'enabled': 0}],
    ]);
  });

  test('通知時刻の変更を時と分つきで送る', () async {
    await service.logNotificationTimeSet(hour: 21, minute: 15);
    expect(fake.logged.single,
        ['notification_time_set', {'hour': 21, 'minute': 15}]);
  });

  test('ペルソナの選択を送る', () async {
    await service.logPersonaSelected('strict');
    expect(fake.logged.single, ['persona_selected', {'persona': 'strict'}]);
  });

  test('MBTI の選択を送り、未設定は none で送る', () async {
    await service.logMbtiSelected('intj');
    await service.logMbtiSelected(null);
    expect(fake.logged, [
      ['mbti_selected', {'mbti': 'intj'}],
      ['mbti_selected', {'mbti': 'none'}],
    ]);
  });

  test('週の始まりの選択を曜日名で送る', () async {
    await service.logWeekStartSelected(sunday: true);
    await service.logWeekStartSelected(sunday: false);
    expect(fake.logged, [
      ['week_start_selected', {'day': 'sunday'}],
      ['week_start_selected', {'day': 'monday'}],
    ]);
  });

  test('記録のリセットをパラメータなしで送る', () async {
    await service.logRecordsReset();
    expect(fake.logged.single, ['records_reset', null]);
  });
}
