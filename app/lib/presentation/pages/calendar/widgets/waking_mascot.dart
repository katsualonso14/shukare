import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// できた日のモーダルの主役。アプリアイコンの緑のまるいキャラクターが「目を覚ます」。
///
/// なぜ絵文字（🎉 🌱）をやめたか: LINE でいつも見る絵文字は、どのアプリで出ても同じ顔をしている。
/// 祝われているのが「このアプリの中の自分」だと感じられず、安っぽく見える（本人の目視、2026-12-13）。
/// Duolingo が祝う瞬間に自分のキャラクター（Duo）を出すのと同じで、
/// ここではアイコンのキャラクターに祝わせる。
///
/// 動きは「早起き」をそのまま見せる: 眠った顔で現れ → ぴょんと跳ねて → 目が開いて笑う。
/// 背後の朝日・✦ はアイコンの絵柄から取った（新しい記号を持ち込まない）。
///
/// 画像を切り抜かずに描く理由: アイコン画像は背景込みの正方形で、切り抜くと縁が汚れ、
/// 拡大すると滲む。描けば色・表情をアニメーションさせられる。
class WakingMascot extends StatelessWidget {
  const WakingMascot({
    super.key,
    required this.progress,
    required this.isMilestone,
    this.size = 76,
  });

  /// 0→1 で「現れる → 跳ねる → 目が開く」。ダイアログ本体の controller をそのまま渡す
  final Animation<double> progress;

  /// 節目の日は朝日と ✦ を増やす
  final bool isMilestone;

  final double size;

  @override
  Widget build(BuildContext context) {
    // 視差効果を減らす設定では、最初から起きた顔で止めておく
    final still = MediaQuery.of(context).disableAnimations;
    return SizedBox(
      width: size * 1.6,
      height: size * 1.25,
      child: CustomPaint(
        painter: _MascotPainter(
          progress: still ? const AlwaysStoppedAnimation(1) : progress,
          isMilestone: isMilestone,
          size: size,
        ),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  _MascotPainter({
    required this.progress,
    required this.isMilestone,
    required this.size,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final bool isMilestone;
  final double size;

  // アイコンの体の色（黄緑のハイライト → セージ）
  static const _bodyLight = Color(0xFFE3EDB6);
  static const _bodyDark = Color(0xFF9CC48A);
  static const _face = Color(0xFF3F4F32);
  static const _sun = Color(0xFFF6D982);
  static const _sparkle = Color(0xFFF3E7A6);

  static double _seg(double v, double a, double b, [Curve c = Curves.linear]) =>
      c.transform(((v - a) / (b - a)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final v = progress.value;
    final center = Offset(canvasSize.width / 2, canvasSize.height * 0.56);
    final r = size / 2;

    // 1) 現れる（0〜0.3）: 下から弾んで出る
    final appear = _seg(v, 0, 0.3, Curves.easeOutBack);
    if (appear <= 0) return;

    // 2) 跳ねる（0.3〜0.55）: 縮んでから伸びて上がり、着地
    final hopT = _seg(v, 0.3, 0.55);
    final lift = math.sin(hopT * math.pi) * r * 0.32;
    final squash = hopT < 0.15
        ? 1 - 0.12 * (hopT / 0.15)
        : (hopT < 0.5
            ? 0.88 + 0.22 * ((hopT - 0.15) / 0.35)
            : 1.1 - 0.1 * ((hopT - 0.5) / 0.5));

    // 3) 目が開く（0.5〜0.65）
    final wake = _seg(v, 0.5, 0.65, Curves.easeOut);

    // 背景: 朝日がキャラクターの後ろから昇る
    final sunRise = _seg(v, 0.15, 0.7, Curves.easeOutCubic);
    _paintSun(canvas, center, r, sunRise);

    // ✦: 目が開いた後に瞬く
    _paintSparkles(canvas, center, r, _seg(v, 0.55, 1));

    canvas.save();
    // 足元を支点に伸び縮みさせる（中心で縮めると浮いて見える）
    final foot = center + Offset(0, r);
    canvas.translate(foot.dx, foot.dy - lift);
    canvas.scale(appear * (2 - squash), appear * squash);
    canvas.translate(0, -r);

    _paintBody(canvas, r);
    _paintFace(canvas, r, wake);
    canvas.restore();
  }

  void _paintSun(Canvas canvas, Offset center, double r, double t) {
    if (t <= 0) return;
    final sunCenter =
        center + Offset(r * 0.95, lerpDouble(r * 0.2, -r * 0.75, t)!);
    final sunR = r * (isMilestone ? 0.62 : 0.48);
    canvas.drawCircle(
      sunCenter,
      sunR * 1.9,
      Paint()
        ..shader = RadialGradient(colors: [
          _sun.withValues(alpha: 0.45 * t),
          _sun.withValues(alpha: 0),
        ]).createShader(Rect.fromCircle(center: sunCenter, radius: sunR * 1.9)),
    );
    canvas.drawCircle(
        sunCenter, sunR, Paint()..color = _sun.withValues(alpha: 0.9 * t));
  }

  void _paintSparkles(Canvas canvas, Offset center, double r, double t) {
    if (t <= 0) return;
    // (位置, 大きさ, 瞬きの位相)。節目は2つ足す
    final spots = <(Offset, double, double)>[
      (Offset(-r * 1.25, -r * 0.55), r * 0.26, 0.0),
      (Offset(r * 1.3, r * 0.35), r * 0.18, 0.4),
      if (isMilestone) (Offset(-r * 0.95, r * 0.55), r * 0.16, 0.7),
      if (isMilestone) (Offset(r * 0.25, -r * 1.25), r * 0.2, 0.2),
    ];
    for (final (offset, s, phase) in spots) {
      // 出てくる → 一度ふくらんで → 落ち着く
      final local = ((t - phase * 0.3) / 0.7).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final scale =
          local < 0.5 ? local * 2.4 : 1.2 - 0.2 * ((local - 0.5) / 0.5);
      _star(canvas, center + offset, s * scale,
          Paint()..color = _sparkle.withValues(alpha: 0.95));
    }
  }

  /// アイコンの ✦（4本の先が尖った星）
  void _star(Canvas canvas, Offset c, double s, Paint paint) {
    final w = s * 0.28;
    final path = Path()
      ..moveTo(c.dx, c.dy - s)
      ..quadraticBezierTo(c.dx + w * 0.3, c.dy - w * 0.3, c.dx + s, c.dy)
      ..quadraticBezierTo(c.dx + w * 0.3, c.dy + w * 0.3, c.dx, c.dy + s)
      ..quadraticBezierTo(c.dx - w * 0.3, c.dy + w * 0.3, c.dx - s, c.dy)
      ..quadraticBezierTo(c.dx - w * 0.3, c.dy - w * 0.3, c.dx, c.dy - s)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _paintBody(Canvas canvas, double r) {
    final rect = Rect.fromCircle(center: Offset.zero, radius: r);
    // 足元の影
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(0, r * 0.98), width: r * 1.5, height: r * 0.22),
      Paint()..color = AppColors.sage.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.45),
          radius: 1.05,
          colors: [_bodyLight, _bodyDark],
        ).createShader(rect),
    );
    // ほっぺ
    final blush = Paint()..color = AppColors.roseDust.withValues(alpha: 0.35);
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(-r * 0.5, r * 0.2), width: r * 0.32, height: r * 0.2),
      blush,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(r * 0.5, r * 0.2), width: r * 0.32, height: r * 0.2),
      blush,
    );
  }

  /// [wake] 0 = 眠った目（アイコンと同じ ‿）、1 = ぱちっと開いた丸い目
  void _paintFace(Canvas canvas, double r, double wake) {
    final stroke = Paint()
      ..color = _face
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.085
      ..strokeCap = StrokeCap.round;

    for (final x in [-r * 0.33, r * 0.33]) {
      final eye = Offset(x, -r * 0.08);
      final half = r * 0.16;

      // 閉じた目は、開くにつれて薄くなる
      if (wake < 1) {
        final closed = Path()
          ..moveTo(eye.dx - half, eye.dy)
          ..quadraticBezierTo(
              eye.dx, eye.dy + half * 1.6, eye.dx + half, eye.dy);
        canvas.drawPath(
          closed,
          Paint()
            ..color = _face.withValues(alpha: 1 - wake)
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke.strokeWidth
            ..strokeCap = StrokeCap.round,
        );
      }

      // 開いた目は縦にひらく（まぶたが上がる動き）。白い点で光を入れる
      if (wake > 0) {
        canvas.drawOval(
          Rect.fromCenter(
            center: eye + Offset(0, half * 0.2),
            width: r * 0.2,
            height: r * 0.26 * wake,
          ),
          Paint()..color = _face,
        );
        if (wake > 0.6) {
          canvas.drawCircle(
            eye + Offset(r * 0.035, -r * 0.01),
            r * 0.04,
            Paint()..color = Colors.white.withValues(alpha: (wake - 0.6) / 0.4),
          );
        }
      }
    }

    // 口: 起きると少し大きく笑う
    final mouthW = r * lerpDouble(0.36, 0.48, wake)!;
    final mouthDepth = r * lerpDouble(0.16, 0.26, wake)!;
    final mouthY = r * 0.24;
    final mouth = Path()
      ..moveTo(-mouthW / 2, mouthY)
      ..quadraticBezierTo(0, mouthY + mouthDepth * 2, mouthW / 2, mouthY);
    canvas.drawPath(mouth, stroke);
  }

  @override
  bool shouldRepaint(_MascotPainter oldDelegate) =>
      oldDelegate.isMilestone != isMilestone || oldDelegate.size != size;
}
