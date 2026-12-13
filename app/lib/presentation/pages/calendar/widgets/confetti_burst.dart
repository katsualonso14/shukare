import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// できた日のモーダルの上で一度だけ弾ける紙吹雪。
///
/// なぜ足すか: 週ストリップのドットと見出しだけでは「静かに褒められた」止まりで、
/// Duolingo の正解演出のような「パッと来る」手応えが無い。毎朝の1回だけなので、
/// 他の画面より少し大げさでよい。
///
/// ただし色はアプリの配色（セージ／ローズダスト）から取る。原色の紙吹雪は
/// このアプリの落ち着いたトーンの中ではパーティの広告に見え、「やりすぎ」側に倒れる。
///
/// パッケージを足さず CustomPainter で描く: 欲しいのは1回の打ち上げだけで、
/// 物理演算やループ再生は要らない。依存を増やして得るものが無い。
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({
    super.key,
    required this.particleCount,
    this.seed = 7,
    this.duration = const Duration(milliseconds: 1800),
  });

  final int particleCount;

  /// 乱数の種。毎回同じ散り方になる（テストで再現でき、見た目の調整も比べやすい）
  final int seed;

  final Duration duration;

  /// 節目の日は粒を倍以上にして「いつもより大きい日」を目で分かるようにする
  static int confettiCountFor({required bool isMilestone}) =>
      isMilestone ? 60 : 28;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  static const _palette = [
    AppColors.sage,
    AppColors.roseDust,
    AppColors.dustyBlush,
    AppColors.checkGreenLight,
    AppColors.secondary,
  ];

  @override
  void initState() {
    super.initState();
    final random = math.Random(widget.seed);
    _particles = List.generate(widget.particleCount, (_) {
      // 上向きの扇（-150°〜-30°）に打ち上げる
      final angle = (-150 + random.nextDouble() * 120) * math.pi / 180;
      final speed = 260 + random.nextDouble() * 260;
      return _Particle(
        velocity: Offset(math.cos(angle), math.sin(angle)) * speed,
        spin: (random.nextDouble() - 0.5) * 12,
        color: _palette[random.nextInt(_palette.length)],
        size: 5 + random.nextDouble() * 4,
        isCircle: random.nextBool(),
      );
    });
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 紙吹雪はただの飾り。閉じるボタンへのタップを横取りさせない
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ConfettiPainter(
          particles: _particles,
          progress: _controller,
          seconds: widget.duration.inMilliseconds / 1000,
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.velocity,
    required this.spin,
    required this.color,
    required this.size,
    required this.isCircle,
  });

  final Offset velocity;
  final double spin;
  final Color color;
  final double size;
  final bool isCircle;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({
    required this.particles,
    required this.progress,
    required this.seconds,
  }) : super(repaint: progress);

  final List<_Particle> particles;
  final Animation<double> progress;
  final double seconds;

  static const _gravity = 900.0;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.value;
    if (p == 0 || p == 1) return;

    final t = p * seconds;
    // 後半 40% で消えていく（落ち切る前に消すと「舞って去った」に見える）
    final opacity = p < 0.6 ? 1.0 : (1 - (p - 0.6) / 0.4);
    // 見出しの絵文字のあたりから吹き上がる
    final origin = Offset(size.width / 2, 60);
    final paint = Paint();

    for (final particle in particles) {
      final position =
          origin + particle.velocity * t + Offset(0, 0.5 * _gravity * t * t);
      paint.color = particle.color.withValues(alpha: opacity);

      canvas.save();
      canvas.translate(position.dx, position.dy);
      canvas.rotate(particle.spin * t);
      if (particle.isCircle) {
        canvas.drawCircle(Offset.zero, particle.size / 2, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: particle.size,
            height: particle.size * 0.6,
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) =>
      oldDelegate.particles != particles;
}
