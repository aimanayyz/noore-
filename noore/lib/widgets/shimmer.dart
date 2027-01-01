import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Child ki shape par ek roshni ki lakeer guzarti hai.
class Shimmer extends StatefulWidget {
  const Shimmer({
    super.key,
    required this.child,
    this.base = AppColors.gold,
    this.highlight = AppColors.goldLight,
    this.period = const Duration(milliseconds: 3200),
  });

  final Widget child;
  final Color base;
  final Color highlight;
  final Duration period;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
  AnimationController(vsync: this, duration: widget.period)..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = (_c.value * 1.6).clamp(0.0, 1.0);
        final p = t * 2 - 1;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            begin: const Alignment(-1, -0.3),
            end: const Alignment(1, 0.3),
            colors: [
              widget.base,
              widget.base,
              widget.highlight,
              widget.base,
              widget.base,
            ],
            stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
            transform: _SlideTransform(p),
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

class _SlideTransform extends GradientTransform {
  const _SlideTransform(this.p);
  final double p;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * p, 0, 0);
}