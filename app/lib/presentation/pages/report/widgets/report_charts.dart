import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// 今月の起床時刻を日ごとに打つ点のグラフ。目標時刻は点線で引く。
///
/// 縦軸は上が早い時刻（早起きほど上に来るほうが直感に合う）。
class WakeTimeChart extends StatelessWidget {
  const WakeTimeChart({
    super.key,
    required this.wakeMinutes,
    required this.successFlags,
    required this.targetMinutes,
    required this.targetLabel,
    required this.formatMinutes,
  });

  /// 添字 0 = 1日。null は点を打たない
  final List<int?> wakeMinutes;
  final List<bool> successFlags;
  final int? targetMinutes;
  final String targetLabel;
  final String Function(int minutes) formatMinutes;

  @override
  Widget build(BuildContext context) {
    final values = wakeMinutes.whereType<int>().toList();
    if (targetMinutes != null) values.add(targetMinutes!);
    var lo = values.reduce((a, b) => a < b ? a : b) - 30;
    var hi = values.reduce((a, b) => a > b ? a : b) + 30;
    // 目盛りを30分単位に丸める
    lo = (lo / 30).floor() * 30;
    hi = (hi / 30).ceil() * 30;
    if (lo < 0) lo = 0;
    if (hi > 24 * 60) hi = 24 * 60;

    return SizedBox(
      height: 170,
      child: CustomPaint(
        size: Size.infinite,
        painter: _WakeTimePainter(
          wakeMinutes: wakeMinutes,
          successFlags: successFlags,
          targetMinutes: targetMinutes,
          minMinutes: lo,
          maxMinutes: hi,
          topLabel: formatMinutes(lo),
          bottomLabel: formatMinutes(hi),
          targetLabel: targetMinutes == null
              ? null
              : '$targetLabel ${formatMinutes(targetMinutes!)}',
        ),
      ),
    );
  }
}

class _WakeTimePainter extends CustomPainter {
  _WakeTimePainter({
    required this.wakeMinutes,
    required this.successFlags,
    required this.targetMinutes,
    required this.minMinutes,
    required this.maxMinutes,
    required this.topLabel,
    required this.bottomLabel,
    required this.targetLabel,
  });

  final List<int?> wakeMinutes;
  final List<bool> successFlags;
  final int? targetMinutes;
  final int minMinutes;
  final int maxMinutes;
  final String topLabel;
  final String bottomLabel;
  final String? targetLabel;

  static const double _leftAxis = 40;
  static const double _bottomAxis = 18;

  void _text(Canvas canvas, String text, Offset at,
      {double size = 10, Color color = AppColors.textMuted, bool alignRight = false}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontSize: size, color: color)),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = alignRight ? at.dx - tp.width : at.dx;
    tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final chart = Rect.fromLTRB(_leftAxis, 6, size.width - 6, size.height - _bottomAxis);
    final days = wakeMinutes.length;
    final span = (maxMinutes - minMinutes).toDouble();

    double x(int dayIndex) =>
        chart.left + chart.width * (days <= 1 ? 0.5 : dayIndex / (days - 1));
    double y(int minutes) => chart.top + chart.height * ((minutes - minMinutes) / span);

    // 枠の上下の線と時刻
    final grid = Paint()
      ..color = AppColors.textMuted.withValues(alpha: 0.2)
      ..strokeWidth = 1;
    canvas.drawLine(chart.topLeft, chart.topRight, grid);
    canvas.drawLine(chart.bottomLeft, chart.bottomRight, grid);
    _text(canvas, topLabel, Offset(chart.left - 6, chart.top), alignRight: true);
    _text(canvas, bottomLabel, Offset(chart.left - 6, chart.bottom), alignRight: true);

    // 目標時刻の点線
    if (targetMinutes != null) {
      final ty = y(targetMinutes!);
      final dash = Paint()
        ..color = AppColors.primary.withValues(alpha: 0.7)
        ..strokeWidth = 1.5;
      for (var dx = chart.left; dx < chart.right; dx += 8) {
        canvas.drawLine(Offset(dx, ty), Offset((dx + 4).clamp(0, chart.right), ty), dash);
      }
      if (targetLabel != null) {
        _text(canvas, targetLabel!, Offset(chart.right, ty - 9),
            color: AppColors.primary, alignRight: true);
      }
    }

    // 点どうしを結ぶ細い線（記録が続いている区間だけ）
    final line = Paint()
      ..color = AppColors.textMuted.withValues(alpha: 0.35)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    for (var i = 1; i < days; i++) {
      final a = wakeMinutes[i - 1];
      final b = wakeMinutes[i];
      if (a == null || b == null) continue;
      canvas.drawLine(Offset(x(i - 1), y(a)), Offset(x(i), y(b)), line);
    }

    // 点: ✨できた日は緑、それ以外（☁️調整日）は灰
    for (var i = 0; i < days; i++) {
      final m = wakeMinutes[i];
      if (m == null) continue;
      final ok = i < successFlags.length && successFlags[i];
      final center = Offset(x(i), y(m));
      canvas.drawCircle(
        center,
        4.5,
        Paint()..color = ok ? AppColors.dayCheckedCircle : AppColors.warmGray,
      );
      canvas.drawCircle(center, 2, Paint()..color = AppColors.surface);
    }

    // 横軸: 1日・15日・月末
    for (final d in {1, 15, days}) {
      if (d < 1 || d > days) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: '$d',
          style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x(d - 1) - tp.width / 2, chart.bottom + 4));
    }
  }

  @override
  bool shouldRepaint(_WakeTimePainter old) =>
      old.wakeMinutes != wakeMinutes ||
      old.successFlags != successFlags ||
      old.targetMinutes != targetMinutes ||
      old.minMinutes != minMinutes ||
      old.maxMinutes != maxMinutes;
}

/// 曜日ごとの達成率の棒グラフ。データが足りない曜日は「−」
class WeekdayRateChart extends StatelessWidget {
  const WeekdayRateChart({
    super.key,
    required this.rates,
    required this.labels,
    this.highlight,
  });

  /// 添字 0=月曜 … 6=日曜
  final List<double?> rates;
  final List<String> labels;

  /// 強調する曜日の添字（得意な曜日）
  final int? highlight;

  static const double _barMaxHeight = 96;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(7, (i) {
        final rate = rates[i];
        final isHighlight = highlight == i;
        final color = isHighlight
            ? AppColors.primary
            : AppColors.primary.withValues(alpha: 0.45);
        return Expanded(
          child: Column(
            children: [
              Text(
                rate == null ? '−' : '${(rate * 100).round()}%',
                style: TextStyle(
                  color: isHighlight ? AppColors.textPrimary : AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                height: _barMaxHeight,
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  widthFactor: 0.55,
                  heightFactor: rate == null ? 0.04 : (rate < 0.04 ? 0.04 : rate),
                  child: Container(
                    decoration: BoxDecoration(
                      color: rate == null
                          ? AppColors.textMuted.withValues(alpha: 0.2)
                          : color,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                labels[i],
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
