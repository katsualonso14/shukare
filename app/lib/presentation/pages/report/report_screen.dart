import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mobile/l10n/app_localizations.dart';

import '../../../core/theme/app_colors.dart';
import '../../providers/report_provider.dart';
import '../../providers/target_wake_up_time_provider.dart';
import '../../providers/weekly_report_provider.dart';
import 'widgets/current_week_section.dart';
import 'widgets/report_charts.dart';

/// レポート画面：今月（メイン）→ 傾向のグラフ → 今週 の順に縦に並べる
class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final monthAsync = ref.watch(monthReportProvider);
    final weekAsync = ref.watch(currentWeekReportProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          l10n.reportTitle,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: monthAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('$e', style: const TextStyle(color: AppColors.textSecondary)),
        ),
        data: (month) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader(
                label: l10n.reportMonthSection,
                trailing: DateFormat.yMMMM(
                  Localizations.localeOf(context).toString(),
                ).format(month.today),
              ),
              const SizedBox(height: 12),
              _MonthCard(data: month),
              const SizedBox(height: 20),
              _WakeTimeCard(data: month),
              const SizedBox(height: 16),
              _WeekdayCard(data: month),
              const SizedBox(height: 36),
              _SectionHeader(label: l10n.reportWeekSection),
              const SizedBox(height: 12),
              weekAsync.when(
                data: (week) => CurrentWeekSection(report: week),
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text('$e'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
      ],
    );
  }
}

/// 今月の達成度カード＋先月の同じ時期との差＋ひとこと
class _MonthCard extends ConsumerWidget {
  const _MonthCard({required this.data});

  final MonthReportData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final current = data.current;
    final last = data.lastMonthSamePeriod;
    final level = ref.watch(monthLevelProvider(current));
    final title = ref.watch(monthTitleProvider(current));
    final message = ref.watch(monthMessageProvider(current));

    final lastHasRecords = last.successDays + last.failedDays > 0;
    final points = ((current.successRate - last.successRate) * 100).round();

    final String compareText;
    final IconData compareIcon;
    final Color compareColor;
    if (!lastHasRecords) {
      compareText = l10n.reportVsLastMonthNoData;
      compareIcon = Icons.remove_rounded;
      compareColor = AppColors.textMuted;
    } else if (points > 0) {
      compareText = l10n.reportVsLastMonthUp(points);
      compareIcon = Icons.trending_up_rounded;
      compareColor = AppColors.primary;
    } else if (points < 0) {
      compareText = l10n.reportVsLastMonthDown(-points);
      compareIcon = Icons.trending_down_rounded;
      compareColor = const Color(0xFFA87E6F);
    } else {
      compareText = l10n.reportVsLastMonthSame;
      compareIcon = Icons.trending_flat_rounded;
      compareColor = AppColors.textSecondary;
    }

    final subtitle =
        '${l10n.dayCount(current.successDays)} / ${l10n.dayCount(current.totalDays)}';

    return Column(
      children: [
        AchievementCard(
          level: level,
          title: title,
          subtitle: subtitle,
          ratePercent: (current.successRate * 100).round(),
          successRate: current.successRate,
          footer: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(compareIcon, size: 18, color: compareColor),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    compareText,
                    style: TextStyle(
                      color: compareColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        MessageCard(message: message),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.child,
    this.caption,
  });

  final String title;
  final Widget child;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.textMuted.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 4),
            Text(
              caption!,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

String _hhmm(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

/// 起床時刻の推移（今月）
class _WakeTimeCard extends ConsumerWidget {
  const _WakeTimeCard({required this.data});

  final MonthReportData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final target = ref.watch(targetWakeUpTimeProvider).valueOrNull;
    final targetMinutes = target == null ? null : target.hour * 60 + target.minute;

    final avg = data.trend.averageWakeMinutes;
    final lastAvg = data.trend.lastMonthAverageWakeMinutes;

    String? caption;
    if (avg != null) {
      caption = l10n.reportAverageWake(_hhmm(avg));
      if (lastAvg != null) {
        final diff = avg - lastAvg;
        final String compare;
        if (diff.abs() < 5) {
          compare = l10n.reportSameAsLastMonth;
        } else if (diff < 0) {
          compare = l10n.reportEarlierThanLastMonth(-diff);
        } else {
          compare = l10n.reportLaterThanLastMonth(diff);
        }
        caption = '$caption ・ $compare';
      }
    }

    return _ChartCard(
      title: l10n.reportWakeTimeTitle,
      caption: caption,
      child: avg == null
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                l10n.reportNoWakeTime,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            )
          : WakeTimeChart(
              wakeMinutes: data.wakeMinutes,
              successFlags: data.successFlags,
              targetMinutes: targetMinutes,
              targetLabel: l10n.reportTargetLabel,
              formatMinutes: _hhmm,
            ),
    );
  }
}

/// 曜日ごとの達成率（直近8週）
class _WeekdayCard extends StatelessWidget {
  const _WeekdayCard({required this.data});

  final MonthReportData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final labels = [
      l10n.weekdayMon,
      l10n.weekdayTue,
      l10n.weekdayWed,
      l10n.weekdayThu,
      l10n.weekdayFri,
      l10n.weekdaySat,
      l10n.weekdaySun,
    ];
    final trend = data.trend;
    final knownCount = trend.weekdayRates.where((r) => r != null).length;

    final String caption;
    if (trend.bestWeekday != null && trend.weakWeekday != null) {
      caption = l10n.reportWeekdayInsight(
        labels[trend.bestWeekday! - 1],
        labels[trend.weakWeekday! - 1],
      );
    } else if (knownCount >= 3) {
      caption = l10n.reportWeekdayEven;
    } else {
      caption = l10n.reportWeekdayNotEnough;
    }

    return _ChartCard(
      title: l10n.reportWeekdayTitle,
      caption: caption,
      child: WeekdayRateChart(
        rates: trend.weekdayRates,
        labels: labels,
        highlight: trend.bestWeekday == null ? null : trend.bestWeekday! - 1,
      ),
    );
  }
}
