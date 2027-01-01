import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

enum RishtaButtonStyle { burgundy, gold, outlineLight, outlineDark }

class RishtaButton extends StatefulWidget {
  const RishtaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.style = RishtaButtonStyle.burgundy,
    this.icon,
    this.height = 58,
    this.width,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final RishtaButtonStyle style;
  final IconData? icon;
  final double height;
  final double? width;

  @override
  State<RishtaButton> createState() => _RishtaButtonState();
}

class _RishtaButtonState extends State<RishtaButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep =
  AnimationController(vsync: this, duration: const Duration(milliseconds: 3800))
    ..repeat();
  bool _down = false;

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.loading;
    final s = widget.style;
    final filled = s == RishtaButtonStyle.burgundy || s == RishtaButtonStyle.gold;

    final Gradient? gradient;
    final Color fg;
    final Border? border;
    final Color shadow;
    switch (s) {
      case RishtaButtonStyle.burgundy:
        gradient = const LinearGradient(
            colors: [AppColors.burgundy, AppColors.burgundyDeep],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight);
        fg = AppColors.ivory;
        border = null;
        shadow = AppColors.burgundy.withAlpha(95);
        break;
      case RishtaButtonStyle.gold:
        gradient = const LinearGradient(
            colors: [Color(0xFFE6CE96), AppColors.gold],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight);
        fg = AppColors.burgundyDeep;
        border = null;
        shadow = AppColors.gold.withAlpha(90);
        break;
      case RishtaButtonStyle.outlineLight:
        gradient = null;
        fg = AppColors.ivory;
        border = Border.all(color: AppColors.ivory.withAlpha(130), width: 1.4);
        shadow = Colors.transparent;
        break;
      case RishtaButtonStyle.outlineDark:
        gradient = null;
        fg = AppColors.burgundy;
        border = Border.all(color: AppColors.burgundy.withAlpha(110), width: 1.4);
        shadow = Colors.transparent;
        break;
    }

    final radius = BorderRadius.circular(widget.height * 0.36);

    final content = widget.loading
        ? SizedBox(
            key: const ValueKey('loading'),
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              key: const ValueKey('label'),
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: fg, size: 19),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(14,
                        color: fg, weight: FontWeight.w800, letterSpacing: 0.2),
                  ),
                ),
              ],
            ),
          );

    final button = GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: enabled
          ? () {
        HapticFeedback.lightImpact();
        widget.onPressed!();
      }
          : null,
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        child: Opacity(
          opacity: widget.onPressed == null ? 0.5 : 1,
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: radius,
              border: border,
              boxShadow: [
                if (filled)
                  BoxShadow(
                      color: shadow, blurRadius: 24, offset: const Offset(0, 10)),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (filled)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(painter: _SweepPainter(_sweep)),
                      ),
                    ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: content,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return button;
  }
}

class _SweepPainter extends CustomPainter {
  _SweepPainter(this.a) : super(repaint: a);
  final Animation<double> a;

  @override
  void paint(Canvas canvas, Size size) {
    if (a.value > 0.45) return; // do sweeps ke beech chhota waqfa
    final t = a.value / 0.45;
    final w = size.width, h = size.height;
    final x = -w * 0.4 + t * w * 1.4;
    final band = w * 0.26;
    final slant = h * 0.5;
    final path = Path()
      ..moveTo(x, 0)
      ..lineTo(x + band, 0)
      ..lineTo(x + band - slant, h)
      ..lineTo(x - slant, h)
      ..close();
    final rect = Rect.fromLTWH(x - slant, 0, band + slant, h);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(colors: [
          Colors.white.withAlpha(0),
          Colors.white.withAlpha(105),
          Colors.white.withAlpha(0),
        ]).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_SweepPainter old) => false;
}