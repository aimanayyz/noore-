import 'package:flutter/material.dart';

import '../screens/notifications_screen.dart';
import '../services/notif_service.dart';
import '../theme/app_theme.dart';
import 'motion.dart';

class NotifBell extends StatefulWidget {
  const NotifBell({super.key});

  @override
  State<NotifBell> createState() => _NotifBellState();
}

class _NotifBellState extends State<NotifBell> {
  late final Stream<List<AppNotification>> _stream = NotifService().stream();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppNotification>>(
      stream: _stream,
      builder: (context, snap) {
        final unread = (snap.data ?? const []).where((n) => !n.read).length;
        return GestureDetector(
          onTap: () => Navigator.of(context)
              .push(rishtaRoute(const NotificationsScreen())),
          child: SizedBox(
            width: 46,
            height: 46,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(210),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.gold.withAlpha(160)),
                  ),
                  child: const Icon(Icons.notifications_none_rounded,
                      size: 21, color: AppColors.burgundy),
                ),
                if (unread > 0)
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.ivory, width: 1.5),
                      ),
                      child: Text(unread > 9 ? '9+' : '$unread',
                          style: AppText.body(10.5,
                              weight: FontWeight.w800,
                              color: AppColors.burgundyDeep)),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}