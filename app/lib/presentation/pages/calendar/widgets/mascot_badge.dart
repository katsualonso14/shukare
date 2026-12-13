import 'dart:math' as math;

import 'package:flutter/material.dart';

/// できた日のモーダルの主役。配布中のアプリアイコンの絵を、そのまま丸く切り抜いて出す。
///
/// なぜアイコンの絵そのものか:
/// - 絵文字（🎉 🌱）は LINE でいつも見る顔で、このアプリに祝われた感じにならず安っぽい
/// - 似せて描き起こしたキャラは「よく似た別物」に見え、かえって偽物っぽい
///   （どちらも本人の目視、2026-12-13）
/// ホーム画面と起動画面で毎日見ている子が、そのまま祝いに来る。Duolingo が Duo を出すのと同じ。
///
/// 絵には手を加えない（色・形・表情を変えない）。透明背景の単体素材が無いので、
/// 背景ごと丸く切り抜き、キャラが中央に来るよう位置だけ合わせる。
/// 動きは絵の外側で付ける: ポンと出る → ぴょんと跳ねる → 後ろが温かく光り、✦ が瞬く。
class MascotBadge extends StatelessWidget {
  const MascotBadge({
    super.key,
    required this.progress,
    required this.isMilestone,
    this.diameter = 88,
  });

  static const asset = 'assets/images/app_icon.png';

  /// 0→1 で「現れる → 跳ねる → 光る」。ダイアログ本体の controller をそのまま渡す
  final Animation<double> progress;

  /// 節目の日は光を強くし、✦ を増やす
  final bool isMilestone;

  final double diameter;

  /// アイコン画像の中のキャラの中心（画像の幅・高さに対する割合）。
  /// 1024px の原画で、体の中心がおよそ (475, 440)
  static const _characterCenter = Offset(0.464, 0.43);

  /// 拡大率。体の直径は画像の約 0.68 なので、1.1 で丸の 3/4 ほど＝輪郭が欠けず、
  /// まわりにアイコンの朝焼けが少し見える（1.3 だと体が丸いっぱいで輪郭が切れた）
  static const _zoom = 1.1;

  static double _seg(double v, double a, double b, [Curve c = Curves.linear]) =>
      c.transform(((v - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final anim = still ? const AlwaysStoppedAnimation<double>(1) : progress;
    // 高さは丸ぶん＋跳ねるぶんだけ。余白を取りすぎると小さい画面でモーダルがはみ出す
    final canvas = Size(diameter * 1.8, diameter * 1.14);

    return SizedBox.fromSize(
      size: canvas,
      child: AnimatedBuilder(
        animation: anim,
        builder: (context, child) {
          final v = anim.value;
          final appear = _seg(v, 0, 0.3, Curves.easeOutBack);
          final hop = math.sin(_seg(v, 0.3, 0.55) * math.pi) * diameter * 0.12;
          final glow = _seg(v, 0.3, 0.7, Curves.easeOutCubic);
          final twinkle = _seg(v, 0.5, 1);

          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              CustomPaint(
                size: canvas,
                painter: _AuraPainter(
                  glow: glow,
                  twinkle: twinkle,
                  radius: diameter / 2,
                  isMilestone: isMilestone,
                ),
              ),
              Transform.translate(
                offset: Offset(0, -hop),
                child: Transform.scale(scale: appear, child: child),
              ),
            ],
          );
        },
        child: _badge(),
      ),
    );
  }

  Widget _badge() {
    final imageSize = diameter * _zoom;
    // 画像の中心をずらして、キャラの中心を丸の中心に合わせる
    final shift = Offset(
      (0.5 - _characterCenter.dx) * imageSize,
      (0.5 - _characterCenter.dy) * imageSize,
    );

    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9CAF88).withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipOval(
        child: OverflowBox(
          maxWidth: imageSize,
          maxHeight: imageSize,
          child: Transform.translate(
            offset: shift,
            child: Image.asset(
              asset,
              width: imageSize,
              height: imageSize,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
    );
  }
}

/// バッジの後ろの温かい光と、周りで瞬く ✦（アイコンの絵柄と同じ形・色）
class _AuraPainter extends CustomPainter {
  _AuraPainter({
    required this.glow,
    required this.twinkle,
    required this.radius,
    required this.isMilestone,
  });

  final double glow;
  final double twinkle;
  final double radius;
  final bool isMilestone;

  // アイコンの朝日と ✦ の色
  static const _sun = Color(0xFFF6D982);
  static const _sparkle = Color(0xFFF7EBB0);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);

    if (glow > 0) {
      final r = radius * (isMilestone ? 1.75 : 1.5) * (0.7 + 0.3 * glow);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            _sun.withValues(alpha: (isMilestone ? 0.7 : 0.5) * glow),
            _sun.withValues(alpha: 0),
          ]).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    if (twinkle <= 0) return;
    final spots = <(Offset, double, double)>[
      (Offset(-radius * 1.35, -radius * 0.55), radius * 0.26, 0.0),
      (Offset(radius * 1.4, radius * 0.3), radius * 0.2, 0.35),
      if (isMilestone)
        (Offset(radius * 1.15, -radius * 0.85), radius * 0.16, 0.2),
      if (isMilestone)
        (Offset(-radius * 1.2, radius * 0.6), radius * 0.15, 0.55),
    ];
    for (final (offset, s, phase) in spots) {
      final local = ((twinkle - phase * 0.3) / 0.7).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final scale =
          local < 0.5 ? local * 2.4 : 1.2 - 0.2 * ((local - 0.5) / 0.5);
      _star(canvas, c + offset, s * scale, Paint()..color = _sparkle);
    }
  }

  /// アイコンの ✦（先の尖った4本の星）
  void _star(Canvas canvas, Offset c, double s, Paint paint) {
    final w = s * 0.08;
    final path = Path()
      ..moveTo(c.dx, c.dy - s)
      ..quadraticBezierTo(c.dx + w, c.dy - w, c.dx + s, c.dy)
      ..quadraticBezierTo(c.dx + w, c.dy + w, c.dx, c.dy + s)
      ..quadraticBezierTo(c.dx - w, c.dy + w, c.dx - s, c.dy)
      ..quadraticBezierTo(c.dx - w, c.dy - w, c.dx, c.dy - s)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_AuraPainter old) =>
      old.glow != glow ||
      old.twinkle != twinkle ||
      old.isMilestone != isMilestone ||
      old.radius != radius;
}
