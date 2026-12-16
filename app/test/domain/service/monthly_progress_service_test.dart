import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/domain/entity/wake_up_record.dart';
import 'package:mobile/domain/entity/wake_up_status.dart';
import 'package:mobile/domain/service/monthly_progress_service.dart';

void main() {
  const service = MonthlyProgressService();

  Map<String, WakeUpRecord> recs(Map<DateTime, (WakeUpStatus, int?)> m) {
    final out = <String, WakeUpRecord>{};
    m.forEach((d, v) {
      final r = WakeUpRecord(
        date: d,
        status: v.$1,
        actualWakeUpTime: v.$2 == null
            ? null
            : DateTime(d.year, d.month, d.day, v.$2! ~/ 60, v.$2! % 60),
      );
      out[r.dateKey] = r;
    });
    return out;
  }

  group('今月（進行中）', () {
    test('経過日数を分母にする', () {
      final records = recs({
        DateTime(2026, 12, 1): (WakeUpStatus.success, 360),
        DateTime(2026, 12, 2): (WakeUpStatus.adjusted, 420),
        DateTime(2026, 12, 4): (WakeUpStatus.success, 365),
      });
      final r = service.generateCurrentMonth(
          date: DateTime(2026, 12, 4, 21), allRecords: records);
      expect(r.totalDays, 4);
      expect(r.successDays, 2);
      expect(r.failedDays, 1);
      expect(r.noneDays, 1);
      expect(r.successRate, 0.5);
      expect(r.monthEnd, DateTime(2026, 12, 31));
    });

    test('先月の同じ時期と比べる（先月が短ければ月末まで）', () {
      final records = recs({
        DateTime(2027, 2, 27): (WakeUpStatus.success, 360),
        DateTime(2027, 2, 28): (WakeUpStatus.success, 360),
      });
      final r = service.generateSamePeriodLastMonth(
          date: DateTime(2027, 3, 31), allRecords: records);
      expect(r.monthStart, DateTime(2027, 2, 1));
      expect(r.totalDays, 28);
      expect(r.successDays, 2);
    });

    test('1月の先月は前年12月', () {
      final r = service.generateSamePeriodLastMonth(
          date: DateTime(2027, 1, 10), allRecords: const {});
      expect(r.monthStart, DateTime(2026, 12, 1));
      expect(r.totalDays, 10);
    });
  });

  group('傾向', () {
    test('平均起床時刻は休んだ日・時刻なしを除く', () {
      final records = recs({
        DateTime(2026, 12, 1): (WakeUpStatus.success, 360),
        DateTime(2026, 12, 2): (WakeUpStatus.adjusted, 420),
        DateTime(2026, 12, 3): (WakeUpStatus.rested, null),
        DateTime(2026, 11, 1): (WakeUpStatus.success, 300),
        DateTime(2026, 11, 20): (WakeUpStatus.success, 600), // 同じ時期の外
      });
      final t = service.buildTrend(date: DateTime(2026, 12, 3), allRecords: records);
      expect(t.averageWakeMinutes, 390);
      expect(t.lastMonthAverageWakeMinutes, 300);
    });

    test('曜日の差がはっきりしたら得意・苦手を返す', () {
      // 2026-12-17 は木曜。直近4週、月曜は全部できて金曜は全部できない
      final m = <DateTime, (WakeUpStatus, int?)>{};
      for (var i = 0; i < 28; i++) {
        final d = DateTime(2026, 12, 17 - i);
        final s = d.weekday == DateTime.friday
            ? WakeUpStatus.adjusted
            : (d.weekday == DateTime.monday || i.isEven)
                ? WakeUpStatus.success
                : WakeUpStatus.adjusted;
        m[d] = (s, 360);
      }
      final t = service.buildTrend(date: DateTime(2026, 12, 17), allRecords: recs(m));
      expect(t.bestWeekday, DateTime.monday);
      expect(t.weakWeekday, DateTime.friday);
      expect(t.weekdayRates[DateTime.friday - 1], 0);
    });

    test('使い始めの前の日は曜日別に数えない', () {
      final records = recs({
        DateTime(2026, 12, 16): (WakeUpStatus.success, 360),
        DateTime(2026, 12, 17): (WakeUpStatus.success, 360),
      });
      final t = service.buildTrend(date: DateTime(2026, 12, 17), allRecords: records);
      expect(t.weekdayRates.every((r) => r == null), isTrue);
      expect(t.bestWeekday, isNull);
    });
  });

  test('今月の起床時刻は未来の日を null にする', () {
    final records = recs({DateTime(2026, 12, 2): (WakeUpStatus.success, 365)});
    final list = service.wakeMinutesOfMonth(
        date: DateTime(2026, 12, 2), allRecords: records);
    expect(list.length, 31);
    expect(list[1], 365);
    expect(list[0], isNull);
    expect(list[5], isNull);
  });
}
