import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'ambient_background.dart';
import 'motion.dart';
import 'rings_emblem.dart';

/// Login aur Signup ka shared layout.
class AuthShell extends StatelessWidget {
  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.footer,
  });

  final String title;
  final String subtitle;
  final Widget body;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (Navigator.of(context).canPop())
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(200),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: AppColors.gold.withAlpha(150)),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 16, color: AppColors.burgundy),
                        ),
                      )
                    else
                      const SizedBox(height: 44),
                    const Spacer(),
                    const RingsEmblem(size: 56),
                  ],
                ),
                const SizedBox(height: 26),
                Reveal(
                  delay: const Duration(milliseconds: 150),
                  child: Text(title, style: AppText.display(44)),
                ),
                const SizedBox(height: 10),
                Reveal(
                  delay: const Duration(milliseconds: 280),
                  child: Text(subtitle,
                      style: AppText.body(15,
                          color: AppColors.charcoal.withAlpha(185))),
                ),
                const SizedBox(height: 30),
                body,
                const SizedBox(height: 26),
                Center(child: footer),
              ],
            ),
          ),
        ),
      ),
    );
  }
}