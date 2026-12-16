import 'package:intl/intl.dart';

import '../entity/persona_type.dart';
import '../entity/wake_up_record.dart';
import '../entity/wake_up_status.dart';
import 'weekly_report_service.dart';

/// レポート画面の「傾向」
class ReportTrend {
  const ReportTrend({
    required this.averageWakeMinutes,
    required this.lastMonthAverageWakeMinutes,
    required this.weekdayRates,
    required this.bestWeekday,
    required this.weakWeekday,
  });

  /// 今月（今日まで）の平均起床時刻（0時からの分）。起床時刻のある記録が無ければ null
  final int? averageWakeMinutes;

  /// 先月の同じ時期の平均起床時刻（0時からの分）
  final int? lastMonthAverageWakeMinutes;

  /// 直近8週の曜日ごとの達成率。添字 0=月曜 … 6=日曜。対象日が2日未満の曜日は null
  final List<double?> weekdayRates;

  /// 得意な曜日（DateTime.monday〜sunday）。差がはっきりしないときは null
  final int? bestWeekday;

  /// 崩れやすい曜日（DateTime.monday〜sunday）。差がはっきりしないときは null
  final int? weakWeekday;
}

/// レポート画面の「今月（進行中）」と傾向を集計する
///
/// 月初ダイアログ（先月の確定値）は [WeeklyReportService.generateMonthlyReport] のまま。
/// こちらは毎日開くレポート画面用で、今日までの経過日数を分母にする。
class MonthlyProgressService {
  const MonthlyProgressService();

  static final _fmt = DateFormat('yyyy-MM-dd');

  /// 直近何週を曜日別の傾向に使うか
  static const int trendWeeks = 8;

  /// 得意／苦手と言い切る差（達成率の差）
  static const double _weekdayGapThreshold = 0.2;

  /// [date] を含む月の、月初から [date] までの集計
  MonthlyReport generateCurrentMonth({
    required DateTime date,
    required Map<String, WakeUpRecord> allRecords,
  }) {
    final monthStart = DateTime(date.year, date.month, 1);
    final monthEnd = DateTime(date.year, date.month + 1, 0);
    return _aggregate(monthStart, monthEnd, date.day, allRecords);
  }

  /// 先月の、1日から「今月の経過日数」までの集計（先月が短ければ月末まで）
  MonthlyReport generateSamePeriodLastMonth({
    required DateTime date,
    required Map<String, WakeUpRecord> allRecords,
  }) {
    final monthStart = DateTime(date.year, date.month - 1, 1);
    final monthEnd = DateTime(date.year, date.month, 0);
    final days = date.day > monthEnd.day ? monthEnd.day : date.day;
    return _aggregate(monthStart, monthEnd, days, allRecords);
  }

  MonthlyReport _aggregate(
    DateTime monthStart,
    DateTime monthEnd,
    int days,
    Map<String, WakeUpRecord> allRecords,
  ) {
    var success = 0;
    var failed = 0;
    var none = 0;
    for (var d = 1; d <= days; d++) {
      final record =
          allRecords[_fmt.format(DateTime(monthStart.year, monthStart.month, d))];
      final status = record?.status ?? WakeUpStatus.none;
      if (status == WakeUpStatus.none) {
        none++;
      } else if (status == WakeUpStatus.success) {
        success++;
      } else {
        failed++;
      }
    }
    return MonthlyReport(
      monthStart: monthStart,
      monthEnd: monthEnd,
      totalDays: days,
      successDays: success,
      failedDays: failed,
      noneDays: none,
      successRate: days == 0 ? 0 : success / days,
    );
  }

  /// 今月の各日の起床時刻（0時からの分）。添字 0 = 1日。起床時刻が無い日・未来の日は null
  List<int?> wakeMinutesOfMonth({
    required DateTime date,
    required Map<String, WakeUpRecord> allRecords,
  }) {
    final daysInMonth = DateTime(date.year, date.month + 1, 0).day;
    return List.generate(daysInMonth, (i) {
      if (i + 1 > date.day) return null;
      final record =
          allRecords[_fmt.format(DateTime(date.year, date.month, i + 1))];
      return _wakeMinutes(record);
    });
  }

  ReportTrend buildTrend({
    required DateTime date,
    required Map<String, WakeUpRecord> allRecords,
  }) {
    final today = DateTime(date.year, date.month, date.day);

    // 平均起床時刻: 今月と、先月の同じ日数まで
    int? average(DateTime monthStart, int days) {
      final values = <int>[];
      for (var d = 1; d <= days; d++) {
        final m = _wakeMinutes(
            allRecords[_fmt.format(DateTime(monthStart.year, monthStart.month, d))]);
        if (m != null) values.add(m);
      }
      if (values.isEmpty) return null;
      return (values.reduce((a, b) => a + b) / values.length).round();
    }

    final lastMonthEnd = DateTime(today.year, today.month, 0);
    final lastDays = today.day > lastMonthEnd.day ? lastMonthEnd.day : today.day;

    // 曜日別: 直近8週。ただし初めて記録した日より前は数えない（使い始めの空白で下がらないように）
    DateTime? firstRecord;
    for (final r in allRecords.values) {
      if (r.status == WakeUpStatus.none) continue;
      final d = DateTime(r.date.year, r.date.month, r.date.day);
      if (firstRecord == null || d.isBefore(firstRecord)) firstRecord = d;
    }
    final success = List.filled(7, 0);
    final total = List.filled(7, 0);
    if (firstRecord != null) {
      for (var i = 0; i < trendWeeks * 7; i++) {
        final d = DateTime(today.year, today.month, today.day - i);
        if (d.isBefore(firstRecord)) break;
        final idx = d.weekday - 1;
        total[idx]++;
        if (allRecords[_fmt.format(d)]?.status == WakeUpStatus.success) {
          success[idx]++;
        }
      }
    }
    final rates = List<double?>.generate(
        7, (i) => total[i] >= 2 ? success[i] / total[i] : null);

    int? best;
    int? weak;
    final known = [
      for (var i = 0; i < 7; i++)
        if (rates[i] != null) i
    ];
    if (known.length >= 3) {
      var hi = known.first;
      var lo = known.first;
      for (final i in known) {
        if (rates[i]! > rates[hi]!) hi = i;
        if (rates[i]! < rates[lo]!) lo = i;
      }
      if (rates[hi]! - rates[lo]! >= _weekdayGapThreshold) {
        best = hi + 1;
        weak = lo + 1;
      }
    }

    return ReportTrend(
      averageWakeMinutes: average(DateTime(today.year, today.month, 1), today.day),
      lastMonthAverageWakeMinutes:
          average(DateTime(today.year, today.month - 1, 1), lastDays),
      weekdayRates: rates,
      bestWeekday: best,
      weakWeekday: weak,
    );
  }

  /// 起床時刻の分（0時から）。休んだ日・未記録・時刻なしは null
  static int? _wakeMinutes(WakeUpRecord? record) {
    if (record == null) return null;
    if (record.status != WakeUpStatus.success &&
        record.status != WakeUpStatus.adjusted) {
      return null;
    }
    final t = record.actualWakeUpTime;
    if (t == null) return null;
    return t.hour * 60 + t.minute;
  }

  // ─── 文面 ─────────────────────────────────────────────────────────────

  /// 進行中の月の状態を 1〜5 で返す（今週の [WeeklyReportService.getWeekProgressLevel] と同じ尺度）
  int getMonthProgressLevel(MonthlyReport report) {
    final elapsed = report.totalDays;
    final success = report.successDays;
    if (elapsed <= 0) return 1;
    if (success >= elapsed) return 5;
    if (success / elapsed >= 0.6) return 4;
    if (success > 0) return 3;
    return elapsed >= 3 ? 2 : 1;
  }

  String getTitle({
    required PersonaType personaType,
    required MonthlyReport report,
    String locale = 'ja',
  }) {
    final level = getMonthProgressLevel(report);
    final strict = personaType == PersonaType.strict;
    if (locale != 'ja') {
      const s = ['This Month Has Started', 'Turn It Around', 'Room to Improve', 'On Pace', 'Perfect So Far'];
      const g = ['This Month Starts Now', 'Still Time Left', 'Not a Bad Pace', 'Good Going!', 'Perfect So Far✨'];
      return (strict ? s : g)[level - 1];
    }
    const s = ['今月が始まった', '立て直せ', 'まだ余地がある', '良好なペース', 'ここまで完璧'];
    const g = ['今月はこれから', 'まだ取り返せるよ', '悪くないペース', 'いい調子！', 'ここまで完璧✨'];
    return (strict ? s : g)[level - 1];
  }

  String getMessage({
    required PersonaType personaType,
    required MonthlyReport report,
    String locale = 'ja',
  }) {
    final level = getMonthProgressLevel(report);
    final elapsed = report.totalDays;
    final success = report.successDays;
    final rate = elapsed == 0 ? 0 : (success / elapsed * 100).round();
    final strict = personaType == PersonaType.strict;

    if (locale != 'ja') {
      if (strict) {
        switch (level) {
          case 5: return 'Every day this month so far: $success for $success. Do not let the standard slip.';
          case 4: return '$success of $elapsed days ($rate%). Acceptable. Cut down the days that broke.';
          case 3: return '$success of $elapsed days ($rate%). Not enough yet.';
          case 2: return '$elapsed days in and nothing achieved. Change it tomorrow morning.';
          default: return 'The month has started. How you stack it from here is everything.';
        }
      }
      switch (level) {
        case 5: return 'You\'ve hit every day this month so far — $success for $success. Amazing🎉';
        case 4: return '$success of $elapsed days this month. Nice flow✨';
        case 3: return '$success of $elapsed days this month. The days you managed are adding up😊';
        case 2: return 'No days landed yet this month. Let\'s start again tomorrow morning🌱';
        default: return 'The month has only just begun. Starting from here is fine🤗';
      }
    }

    if (strict) {
      switch (level) {
        case 5: return '今月はここまで$success日、全て達成。この水準を落とすな。';
        case 4: return '今月は$elapsed日中$success日（$rate%）。悪くない。崩れた日を減らせ。';
        case 3: return '今月は$elapsed日中$success日（$rate%）。まだ足りない。';
        case 2: return '今月は$elapsed日経って達成0だ。明日の朝で変えろ。';
        default: return '今月が始まった。ここからどう積むかが全てだ。';
      }
    }
    switch (level) {
      case 5: return '今月はここまで$success日、ぜんぶできてるよ。すごい🎉';
      case 4: return '今月は$elapsed日中$success日できてるよ。いい流れ✨';
      case 3: return '今月は$elapsed日中$success日。できた日をちゃんと積めてるよ😊';
      case 2: return '今月はまだ達成0日。明日の朝から一緒に積み直そう🌱';
      default: return '今月は始まったばかり。ここからで大丈夫だよ🤗';
    }
  }
}
