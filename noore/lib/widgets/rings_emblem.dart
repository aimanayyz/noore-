import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'sparkle.dart';

/// Do interlocking rings jo khud draw hoti hain, phir chamakti rehti hain.
class RingsEmblem extends StatefulWidget {
  const RingsEmblem({super.key, this.size = 100, this.onDark = false});
  final double size;
  final bool onDark;

  @override
  State<RingsEmblem> createState() => _RingsEmblemState();
}

class _RingsEmblemState extends State<RingsEmblem> with TickerProviderStateMixin {
  late final AnimationController _draw =
  AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
    ..forward();
  late final AnimationController _spin =
  AnimationController(vsync: this, duration: const Duration(seconds: 9))
    ..repeat();

  @override
  void dispose() {
    _draw.dispose();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: widget.size * 1.3,
        height: widget.size,
        child: CustomPaint(painter: _RingsPainter(_draw, _spin, widget.onDark)),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.draw, this.spin, this.onDark)
      : super(repaint: Listenable.merge([draw, spin]));
  final Animation<double> draw;
  final Animation<double> spin;
  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final r = h * 0.34;
    final off = r * 0.58;
    final cx = size.width / 2, cy = h / 2;
    final ca = Offset(cx - off, cy), cb = Offset(cx + off, cy);
    final stroke = h * 0.036;
    final spinRad = spin.value * 2 * math.pi;

    if (onDark) {
      final glow = Rect.fromCircle(center: Offset(cx, cy), radius: h * 0.62);
      canvas.drawCircle(
        Offset(cx, cy),
        h * 0.62,
        Paint()
          ..shader = RadialGradient(colors: [
            AppColors.gold.withAlpha(60),
            AppColors.gold.withAlpha(0),
          ]).createShader(glow),
      );
    }

    final colorsA = onDark
        ? const [
      AppColors.goldLight,
      AppColors.gold,
      AppColors.goldLight,
      AppColors.dustyRose,
      AppColors.goldLight
    ]
        : const [
      AppColors.burgundy,
      AppColors.dustyRose,
      AppColors.burgundy,
      AppColors.burgundyDeep,
      AppColors.burgundy
    ];
    const colorsB = [
      AppColors.gold,
      AppColors.goldLight,
      AppColors.gold,
      Color(0xFF9C7E48),
      AppColors.gold
    ];

    Paint ringPaint(Offset c, List<Color> colors, double rot) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(colors: colors, transform: GradientRotation(rot))
          .createShader(Rect.fromCircle(center: c, radius: r));

    final pa = ringPaint(ca, colorsA, spinRad);
    final pb = ringPaint(cb, colorsB, -spinRad);

    double prog(double start) => Curves.easeInOutCubic
        .transform(((draw.value - start) / 0.7).clamp(0.0, 1.0));

    void ring(Offset c, Paint p, double progress) {
      if (progress <= 0) return;
      final m = (Path()..addOval(Rect.fromCircle(center: c, radius: r)))
          .computeMetrics()
          .first;
      canvas.drawPath(m.extractPath(0, m.length * progress), p);
    }

    ring(ca, pa, prog(0));
    ring(cb, pb, prog(0.3));

    if (draw.value >= 0.999) {
      final dy = math.sqrt(r * r - off * off);
      canvas.save();
      canvas.clipRect(Rect.fromCenter(
          center: Offset(cx, cy + dy), width: r * 0.5, height: r * 0.5));
      ring(ca, pa, 1);
      canvas.restore();
    }

    final fade = ((draw.value - 0.8) / 0.2).clamp(0.0, 1.0);
    if (fade > 0) {
      final dy = math.sqrt(r * r - off * off);
      final tw = 0.7 + 0.3 * math.sin(spinRad * 3);
      paintSparkle(canvas, Offset(cx, cy - dy), stroke * 3.6 * tw * fade,
          Colors.white.withAlpha((230 * fade).toInt()));
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.onDark != onDark;
}