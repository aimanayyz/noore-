import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../widgets/ambient_background.dart';
import '../widgets/motion.dart';
import '../widgets/rings_emblem.dart';
import '../widgets/rishta_button.dart';
import '../widgets/shimmer.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const _icons = [
    Icons.favorite_outline_rounded,
    Icons.auto_awesome,
    Icons.balance_rounded,
    Icons.family_restroom_rounded,
  ];
  static const _lines = [
    'MEANINGFUL CONNECTION',
    'Five curated matches a day',
    'Values first, looks later',
    'Family joins when you invite them',
  ];

  int _i = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 3200), (_) {
      if (mounted) setState(() => _i = (_i + 1) % _lines.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: AmbientBackground(
          dark: true,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, cons) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: cons.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 14),
                      child: Column(
                        children: [
                          const Spacer(flex: 2),
                          const RingsEmblem(size: 150, onDark: true),
                          const SizedBox(height: 26),
                          Reveal(
                            delay: const Duration(milliseconds: 1000),
                            child: Shimmer(
                              child: Text('Nooré',
                                  style: AppText.display(56,
                                      color: Colors.white)),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Reveal(
                            delay: const Duration(milliseconds: 1200),
                            child: Text(
                              'Find the light that feels like home.',
                              textAlign: TextAlign.center,
                              style: AppText.display(24,
                                  color: AppColors.ivory,
                                  weight: FontWeight.w500,
                                  style: FontStyle.italic),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Reveal(
                            delay: const Duration(milliseconds: 1300),
                            child: Text(
                              'A more meaningful way to meet.',
                              textAlign: TextAlign.center,
                              style: AppText.body(15,
                                  color: AppColors.goldLight,
                                  weight: FontWeight.w500),
                            ),
                          ),
                          const Spacer(flex: 2),
                          Reveal(
                            delay: const Duration(milliseconds: 1400),
                            child: SizedBox(
                              height: 30,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 700),
                                transitionBuilder: (child, anim) =>
                                    FadeTransition(
                                      opacity: anim,
                                      child: SlideTransition(
                                        position: Tween<Offset>(
                                          begin: const Offset(0, 0.5),
                                          end: Offset.zero,
                                        ).animate(anim),
                                        child: child,
                                      ),
                                    ),
                                child: Row(
                                  key: ValueKey(_i),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(_icons[_i],
                                        size: 18, color: AppColors.gold),
                                    const SizedBox(width: 10),
                                    Text(_lines[_i],
                                        style: AppText.body(14.5,
                                            color: AppColors.goldLight,
                                            weight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              _lines.length,
                                  (i) => AnimatedContainer(
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeOut,
                                margin:
                                const EdgeInsets.symmetric(horizontal: 3),
                                width: i == _i ? 22 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: i == _i
                                      ? AppColors.gold
                                      : AppColors.ivory.withAlpha(70),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          Reveal(
                            delay: const Duration(milliseconds: 1600),
                            child: Column(
                              children: [
                                RishtaButton(
                                  label: 'Create account',
                                  style: RishtaButtonStyle.gold,
                                  width: double.infinity,
                                  onPressed: () => Navigator.of(context).push(
                                      rishtaRoute(const SignupScreen())),
                                ),
                                const SizedBox(height: 14),
                                RishtaButton(
                                  label: 'I already have an account',
                                  style: RishtaButtonStyle.outlineLight,
                                  width: double.infinity,
                                  onPressed: () => Navigator.of(context).push(
                                      rishtaRoute(const LoginScreen())),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}