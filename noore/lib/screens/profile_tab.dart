import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/motion.dart';
import 'family_screen.dart';
import 'journal_screen.dart';
import 'notifications_screen.dart';
import 'privacy_screen.dart';
import 'profile_photo_screen.dart';
import 'profile_setup_screen.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key, this.onChanged});
  final VoidCallback? onChanged;

  Future<void> _open(BuildContext context, Widget page) async {
    final r = await Navigator.of(context).push<bool>(rishtaRoute(page));
    if (r == true) onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final name = AuthService().firstName;
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 130),
      children: [
        Reveal(child: Text(name, style: AppText.display(42))),
        const SizedBox(height: 4),
        Text('Your details, your photo and the people you trust.',
            style: AppText.body(14, color: AppColors.charcoal.withAlpha(175))),
        const SizedBox(height: 20),
        Reveal(
          delay: const Duration(milliseconds: 120),
          child: _Tile(
            icon: Icons.person_outline_rounded,
            title: 'Your details',
            caption: 'Name, age, city, education, work and bio',
            onTap: () => _open(context, const ProfileSetupScreen()),
          ),
        ),
        const SizedBox(height: 12),
        Reveal(
          delay: const Duration(milliseconds: 220),
          child: _Tile(
            icon: Icons.photo_camera_outlined,
            title: 'Your photo',
            caption: 'Blurred until you both say interested',
            onTap: () => _open(context, const ProfilePhotoScreen()),
          ),
        ),
        const SizedBox(height: 12),
        Reveal(
          delay: const Duration(milliseconds: 320),
          child: _Tile(
            icon: Icons.family_restroom_rounded,
            title: 'Family',
            caption: 'Invite family, or support someone as a guardian',
            onTap: () => _open(context, const FamilyScreen()),
          ),
        ),
        const SizedBox(height: 12),
        Reveal(
          delay: const Duration(milliseconds: 420),
          child: _Tile(
            icon: Icons.shield_outlined,
            title: 'Privacy',
            caption: 'What people see, pause, and blocked people',
            onTap: () => _open(context, const PrivacyScreen()),
          ),
        ),
        const SizedBox(height: 12),
        Reveal(
          delay: const Duration(milliseconds: 520),
          child: _Tile(
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            caption: 'Matches, messages and path updates',
            onTap: () => _open(context, const NotificationsScreen()),
          ),
        ),
        const SizedBox(height: 12),
        Reveal(
          delay: const Duration(milliseconds: 620),
          child: _Tile(
            icon: Icons.menu_book_outlined,
            title: 'Decision journal',
            caption: 'Private thoughts. Only you can read them',
            onTap: () => _open(context, const JournalScreen()),
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.caption,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(200),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.blush, width: 1.3),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: AppColors.burgundy),
              child: Icon(icon, size: 21, color: AppColors.goldLight),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.body(15, weight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(caption,
                      style: AppText.body(12.5,
                          color: AppColors.charcoal.withAlpha(165))),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 16, color: AppColors.dustyRose),
          ],
        ),
      ),
    );
  }
}