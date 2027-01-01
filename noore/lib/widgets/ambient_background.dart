import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'sparkle.dart';

class _Spark {
  _Spark(this.x, this.y, this.phase, this.size);
  final double x, y, phase, size;
}

/// Halke tairte rang aur chamakte gold sitare.
class AmbientBackground extends StatefulWidget {
  const AmbientBackground({super.key, required this.child, this.dark = false});
  final Widget child;
  final bool dark;

  @override
  State<AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<AmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
  AnimationController(vsync: this, duration: const Duration(seconds: 18))
    ..repeat();

  late final List<_Spark> _sparks = List.generate(widget.dark ? 26 : 14, (i) {
    final r = math.Random(i * 7 + 3);
    return _Spark(r.nextDouble(), r.nextDouble(), r.nextDouble() * math.pi * 2,
        1 + r.nextDouble() * 1.6);
  });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: _AmbientPainter(_c, _sparks, widget.dark)),
        ),
        widget.child,
      ],
    );
  }
}

class _AmbientPainter extends CustomPainter {
  _AmbientPainter(this.a, this.sparks, this.dark) : super(repaint: a);
  final Animation<double> a;
  final List<_Spark> sparks;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [AppColors.burgundyDeep, AppColors.burgundy]
              : const [AppColors.ivory, Color(0xFFF8ECEC)],
        ).createShader(rect),
    );

    final t = a.value * 2 * math.pi;

    void blob(Offset c, double r, Color col) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [col, col.withAlpha(0)])
              .createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    final w = size.width, h = size.height;
    blob(
        Offset(w * (0.12 + 0.10 * math.sin(t)), h * (0.10 + 0.05 * math.cos(t))),
        w * 0.75,
        dark ? AppColors.dustyRose.withAlpha(80) : AppColors.blush.withAlpha(210));
    blob(
        Offset(w * (0.95 - 0.10 * math.cos(t)), h * (0.55 + 0.06 * math.sin(t))),
        w * 0.7,
        dark ? AppColors.gold.withAlpha(46) : AppColors.gold.withAlpha(40));
    blob(
        Offset(w * (0.30 + 0.12 * math.cos(t)), h * (1.0 - 0.05 * math.sin(t))),
        w * 0.8,
        dark ? AppColors.dustyRose.withAlpha(60) : AppColors.blush.withAlpha(170));

    for (final s in sparks) {
      final tw = (math.sin(t * 2 + s.phase) + 1) / 2;
      final pos = Offset(s.x * w, s.y * h + 6 * math.sin(t + s.phase));
      final alpha = (dark ? 40 + tw * 170 : 25 + tw * 110).toInt();
      paintSparkle(canvas, pos, s.size * (0.6 + tw * 0.9) * 2.4,
          (dark ? AppColors.goldLight : AppColors.gold).withAlpha(alpha));
    }
  }

  @override
  bool shouldRepaint(_AmbientPainter old) => old.dark != dark;
}