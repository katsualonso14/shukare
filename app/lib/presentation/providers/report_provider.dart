import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/entity/wake_up_status.dart';

import '../../domain/service/monthly_progress_service.dart';
import '../../domain/service/weekly_report_service.dart';
import 'locale_provider.dart';
import 'user_profile_provider.dart';
import 'wake_up_records_provider.dart';

final monthlyProgressServiceProvider =
    Provider<MonthlyProgressService>((ref) => const MonthlyProgressService());

/// レポート画面に出す今月の材料一式
class MonthReportData {
  const MonthReportData({
    required this.current,
    required this.lastMonthSamePeriod,
    required this.trend,
    required this.wakeMinutes,
    required this.successFlags,
    required this.today,
  });

  final MonthlyReport current;
  final MonthlyReport lastMonthSamePeriod;
  final ReportTrend trend;

  /// 今月の各日の起床時刻（0時からの分）。添字 0 = 1日
  final List<int?> wakeMinutes;

  /// 今月の各日が ✨できた か。添字 0 = 1日（グラフの点の色分け用）
  final List<bool> successFlags;
  final DateTime today;
}

final monthReportProvider = FutureProvider<MonthReportData>((ref) async {
  final service = ref.watch(monthlyProgressServiceProvider);
  final records = await ref.watch(wakeUpRecordsProvider.future);
  final now = DateTime.now();
  return MonthReportData(
    current: service.generateCurrentMonth(date: now, allRecords: records),
    lastMonthSamePeriod:
        service.generateSamePeriodLastMonth(date: now, allRecords: records),
    trend: service.buildTrend(date: now, allRecords: records),
    wakeMinutes: service.wakeMinutesOfMonth(date: now, allRecords: records),
    successFlags: List.generate(
      DateTime(now.year, now.month + 1, 0).day,
      (i) {
        final key = DateFormat('yyyy-MM-dd')
            .format(DateTime(now.year, now.month, i + 1));
        return records[key]?.status == WakeUpStatus.success;
      },
    ),
    today: DateTime(now.year, now.month, now.day),
  );
});

final monthLevelProvider = Provider.family<int, MonthlyReport>((ref, report) {
  return ref.watch(monthlyProgressServiceProvider).getMonthProgressLevel(report);
});

final monthTitleProvider = Provider.family<String, MonthlyReport>((ref, report) {
  final profile = ref.watch(userProfileProvider);
  return ref.watch(monthlyProgressServiceProvider).getTitle(
        personaType: profile.personaType,
        report: report,
        locale: ref.watch(currentLocaleProvider),
      );
});

final monthMessageProvider =
    Provider.family<String, MonthlyReport>((ref, report) {
  final profile = ref.watch(userProfileProvider);
  return ref.watch(monthlyProgressServiceProvider).getMessage(
        personaType: profile.personaType,
        report: report,
        locale: ref.watch(currentLocaleProvider),
      );
});
