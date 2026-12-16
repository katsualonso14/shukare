import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/domain/service/reminder_planner.dart';

void main() {
  const planner = ReminderPlanner();

  test('今日が未記録で時刻前なら今日から14日分', () {
    final now = DateTime(2026, 12, 17, 9, 0);
    final dates = planner.plan(now: now, hour: 20, minute: 0, todayRecorded: false);
    expect(dates.length, 14);
    expect(dates.first, DateTime(2026, 12, 17, 20, 0));
    expect(dates.last, DateTime(2026, 12, 30, 20, 0));
  });

  test('今日が記録済みなら今日は鳴らさず明日から', () {
    final now = DateTime(2026, 12, 17, 9, 0);
    final dates = planner.plan(now: now, hour: 20, minute: 0, todayRecorded: true);
    expect(dates.length, 13);
    expect(dates.first, DateTime(2026, 12, 18, 20, 0));
  });

  test('通知時刻を過ぎていたら今日は含めない', () {
    final now = DateTime(2026, 12, 17, 20, 0);
    final dates = planner.plan(now: now, hour: 20, minute: 0, todayRecorded: false);
    expect(dates.first, DateTime(2026, 12, 18, 20, 0));
  });

  test('月末をまたいでも日付が正しく進む', () {
    final now = DateTime(2026, 12, 31, 9, 0);
    final dates = planner.plan(now: now, hour: 7, minute: 30, todayRecorded: true, days: 3);
    expect(dates, [DateTime(2027, 1, 1, 7, 30), DateTime(2027, 1, 2, 7, 30)]);
  });
}
