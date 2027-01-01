import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Thori der baad fade + upar ki taraf slide hoke aata hai.
/// Alag alag delay dene se cheezein ek ek karke aati hain.
class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.dy = 0.12,
  });

  final Widget child;
  final Duration delay;
  final double dy;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );
  late final Animation<double> _curved =
  CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curved,
      child: SlideTransition(
        position: Tween<Offset>(begin: Offset(0, widget.dy), end: Offset.zero)
            .animate(_curved),
        child: widget.child,
      ),
    );
  }
}

/// Naram page transition: fade + halki slide + halka scale.
Route<T> rishtaRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 650),
  reverseTransitionDuration: const Duration(milliseconds: 450),
  pageBuilder: (_, __, ___) => page,
  transitionsBuilder: (context, anim, secondary, child) {
    final curved =
    CurvedAnimation(parent: anim, curve: Curves.easeInOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
            begin: const Offset(0.08, 0), end: Offset.zero)
            .animate(curved),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
          child: child,
        ),
      ),
    );
  },
);

/// Neeche se gol daira phailta hai (login/signup ke baad Home ke liye).
Route<T> revealRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 950),
  reverseTransitionDuration: const Duration(milliseconds: 500),
  pageBuilder: (_, __, ___) => page,
  transitionsBuilder: (context, anim, secondary, child) {
    final size = MediaQuery.of(context).size;
    return AnimatedBuilder(
      animation: anim,
      child: child,
      builder: (context, child) => ClipPath(
        clipper: _CircleClipper(
          Curves.easeInOutCubic.transform(anim.value),
          Offset(size.width / 2, size.height * 0.88),
        ),
        child: child,
      ),
    );
  },
);

class _CircleClipper extends CustomClipper<Path> {
  _CircleClipper(this.t, this.center);
  final double t;
  final Offset center;

  @override
  Path getClip(Size size) {
    final maxR = math.sqrt(size.width * size.width + size.height * size.height);
    return Path()..addOval(Rect.fromCircle(center: center, radius: maxR * t));
  }

  @override
  bool shouldReclip(_CircleClipper old) => old.t != t;
}