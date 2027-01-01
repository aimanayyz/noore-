import 'package:flutter/material.dart';

import '../services/match_service.dart';
import '../services/notif_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_background.dart';
import '../widgets/motion.dart';
import '../widgets/snack.dart';
import 'match_space_screen.dart';

const _mon = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct',
  'Nov', 'Dec'
];

String _ago(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 7) return '${diff.inDays} d ago';
  return '${d.day} ${_mon[d.month - 1]}';
}

IconData _icon(String kind) => switch (kind) {
  'match' => Icons.favorite_rounded,
  'message' => Icons.chat_bubble_rounded,
  'interest' => Icons.favorite_border_rounded,
  'journey' => Icons.timeline_rounded,
  'call' => Icons.videocam_rounded,
  _ => Icons.family_restroom_rounded,
};

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _svc = NotifService();
  late final Stream<List<AppNotification>> _stream = _svc.stream();

  Future<void> _open(AppNotification n) async {
    if (!n.read) {
      try {
        await _svc.markRead(n.id);
      } catch (_) {}
    }
    if (!mounted) return;
    if (n.matchId == null) {
      showRishtaSnack(context, 'Find this in Matches, under Interest.');
      return;
    }
    try {
      final list = await MatchService().myMatches();
      final found = list.where((x) => x.matchId == n.matchId).toList();
      if (!mounted) return;
      if (found.isEmpty) {
        showRishtaSnack(context, 'This match is no longer available.');
        return;
      }
      Navigator.of(context).push(rishtaRoute(MatchSpaceScreen(
          person: found.first, startOnChat: n.kind == 'message')));
    } catch (_) {
      if (mounted) {
        showRishtaSnack(context, 'Could not open this. Try again.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(200),
                          shape: BoxShape.circle,
                          border:
                          Border.all(color: AppColors.gold.withAlpha(150)),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            size: 16, color: AppColors.burgundy),
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () async {
                        try {
                          await _svc.markAllRead();
                        } catch (_) {}
                      },
                      child: Text('Mark all as read',
                          style: AppText.body(13,
                              color: AppColors.burgundy,
                              weight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<List<AppNotification>>(
                  stream: _stream,
                  builder: (context, snap) {
                    if (snap.hasError && !snap.hasData) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Text(
                              'Could not load notifications. Check your connection and reopen this screen.',
                              textAlign: TextAlign.center,
                              style: AppText.body(14.5)),
                        ),
                      );
                    }
                    if (!snap.hasData) {
                      return const Center(
                          child:
                          CircularProgressIndicator(color: AppColors.gold));
                    }
                    final list = snap.data!;
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(22, 10, 22, 40),
                      children: [
                        Reveal(
                            child: Text('Notifications',
                                style: AppText.display(40))),
                        const SizedBox(height: 4),
                        Text('Quiet by design. One note per conversation.',
                            style: AppText.body(13.5,
                                color: AppColors.charcoal.withAlpha(175))),
                        const SizedBox(height: 18),
                        if (list.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Column(
                              children: [
                                Container(
                                  width: 68,
                                  height: 68,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(colors: [
                                      Color(0xFFE6CE96),
                                      AppColors.gold
                                    ]),
                                  ),
                                  child: const Icon(
                                      Icons.notifications_none_rounded,
                                      size: 30,
                                      color: AppColors.burgundyDeep),
                                ),
                                const SizedBox(height: 14),
                                Text('Nothing new', style: AppText.display(30)),
                                const SizedBox(height: 4),
                                Text('Matches, messages and steps show up here.',
                                    textAlign: TextAlign.center,
                                    style: AppText.body(14,
                                        color: AppColors.charcoal
                                            .withAlpha(175))),
                              ],
                            ),
                          ),
                        for (final n in list)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GestureDetector(
                              onTap: () => _open(n),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white
                                      .withAlpha(n.read ? 170 : 230),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: n.read
                                        ? AppColors.blush
                                        : AppColors.gold,
                                    width: 1.3,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: n.read
                                            ? AppColors.blush
                                            : AppColors.burgundy,
                                      ),
                                      child: Icon(_icon(n.kind),
                                          size: 19,
                                          color: n.read
                                              ? AppColors.dustyRose
                                              : AppColors.goldLight),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(n.title,
                                              style: AppText.body(14.5,
                                                  weight: n.read
                                                      ? FontWeight.w700
                                                      : FontWeight.w800)),
                                          const SizedBox(height: 2),
                                          Text(n.body,
                                              style: AppText.body(12.5,
                                                  height: 1.35,
                                                  color: AppColors.charcoal
                                                      .withAlpha(175))),
                                          const SizedBox(height: 4),
                                          Text(_ago(n.at),
                                              style: AppText.body(11,
                                                  color: AppColors.dustyRose,
                                                  weight: FontWeight.w700)),
                                        ],
                                      ),
                                    ),
                                    if (!n.read)
                                      Container(
                                        width: 10,
                                        height: 10,
                                        margin: const EdgeInsets.only(top: 4),
                                        decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: AppColors.gold),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}