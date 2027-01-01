import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_background.dart';
import '../widgets/motion.dart';
import '../widgets/rings_emblem.dart';
import '../widgets/rishta_button.dart';
import '../widgets/shimmer.dart';
import '../widgets/snack.dart';
import 'welcome_screen.dart';
import '../services/profile_service.dart';
import 'profile_setup_screen.dart';
import 'profile_photo_screen.dart';
import '../services/quiz_service.dart';
import 'values_quiz_screen.dart';
import '../services/preferences_service.dart';
import 'preferences_screen.dart';
import 'matches_tab.dart';
import 'chat_tab.dart';
import 'match_space_screen.dart';
import 'profile_tab.dart';
import '../widgets/notif_bell.dart';
import '../services/journey_service.dart';
import '../services/match_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _auth = AuthService();
  int _tab = 0;
  final _profiles = ProfileService();
  double _progress = 0.1;
  final _quiz = QuizService();
  bool _quizDone = false;
  final _prefs = PreferencesService();
  bool _prefsDone = false;
  int _activeStage = 1;
  MatchedPerson? _activeMatch;

  Future<void> _loadActiveStage() async {
    try {
      final matches = await MatchService().myMatches();
      if (matches.isNotEmpty) {
        final firstMatch = matches.first;
        final info = await JourneyService().get(firstMatch.matchId);
        if (!mounted) return;
        setState(() {
          _activeStage = info.stage.clamp(1, 5);
          _activeMatch = firstMatch;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadPrefs() async {
    try {
      final ok = await _prefs.exists();
      if (!mounted) return;
      setState(() => _prefsDone = ok);
    } catch (_) {}
  }

  Future<void> _openPrefs() async {
    final saved = await Navigator.of(context)
        .push<bool>(rishtaRoute(const PreferencesScreen()));
    if (saved == true && mounted) {
      _loadPrefs();
      showRishtaSnack(context, 'Preferences saved.');
    }
  }
  Future<void> _loadQuiz() async {
    try {
      final ok = await _quiz.isComplete();
      if (!mounted) return;
      setState(() => _quizDone = ok);
    } catch (_) {}
  }

  Future<void> _openQuiz() async {
    final done = await Navigator.of(context)
        .push<bool>(rishtaRoute(const ValuesQuizScreen()));
    if (done == true && mounted) {
      _loadQuiz();
      showRishtaSnack(context, 'Values saved.');
    }
  }
  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadQuiz();
    _loadPrefs();
    _loadActiveStage();
  }

  Future<void> _loadProfile() async {
    try {
      final p = await _profiles.fetch();
      if (!mounted) return;
      setState(() => _progress = ProfileService.completion(p));
    } catch (_) {}
  }

  Future<void> _onHeroTap() async {
    // 80% tak: details baaki, 80-99%: photo baaki, 100%: edit
    final Widget page = (_progress >= 0.79 && _progress < 0.99)
        ? const ProfilePhotoScreen()
        : const ProfileSetupScreen();
    final saved =
    await Navigator.of(context).push<bool>(rishtaRoute(page));
    if (saved == true && mounted) {
      _loadProfile();
      showRishtaSnack(context, 'Profile saved.');
    }
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.ivory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Text('Log out?', style: AppText.display(28)),
        content:
        Text('You can log back in any time.', style: AppText.body(14.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Stay',
                style: AppText.body(14,
                    color: AppColors.dustyRose, weight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Log out',
                style: AppText.body(14,
                    color: AppColors.burgundy, weight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _auth.logout();
    if (!mounted) return;
    Navigator.of(context)
        .pushAndRemoveUntil(rishtaRoute(const WelcomeScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Home', 'Matches', 'Chat', 'Profile'];
    const icons = [
      Icons.home_rounded,
      Icons.favorite_rounded,
      Icons.chat_bubble_rounded,
      Icons.person_rounded,
    ];

    final Widget content;
    if (_tab == 0) {
      content = _homeTab();
    } else if (_tab == 1) {
      content = MatchesTab(
        key: const ValueKey('matches'),
        onChanged: () {
          _loadProfile();
          _loadQuiz();
          _loadPrefs();
        },
      );
    } else if (_tab == 2) {
      content = const ChatTab(key: ValueKey('chat'));
    } else {
      content = ProfileTab(
        key: const ValueKey('profile'),
        onChanged: _loadProfile,
      );
    }

    return Scaffold(
      extendBody: true,
      body: AmbientBackground(
        child: SafeArea(
          bottom: false,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.97, end: 1).animate(anim),
                child: child,
              ),
            ),
            child: content,
          ),
        ),
      ),
      bottomNavigationBar: _NavBar(
        index: _tab,
        icons: icons,
        labels: titles,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }

  Widget _homeTab() {
    return ListView(
      key: const ValueKey('home'),
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 130),
      children: [
        Reveal(
          delay: const Duration(milliseconds: 80),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Assalamu alaikum,',
                        style: AppText.body(14,
                            color: AppColors.dustyRose,
                            weight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Shimmer(
                      base: AppColors.burgundy,
                      highlight: AppColors.gold,
                      child: Text(_auth.firstName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.display(40, color: Colors.white)),
                    ),
                  ],
                ),
              ),
              const NotifBell(),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _confirmLogout,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(210),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.gold.withAlpha(160)),
                  ),
                  child: const Icon(Icons.logout_rounded,
                      size: 20, color: AppColors.burgundy),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Reveal(
          delay: const Duration(milliseconds: 220),
          child: _HeroCard(progress: _progress, onTap: _onHeroTap),
        ),
        const SizedBox(height: 26),
        Reveal(
          delay: const Duration(milliseconds: 360),
          child: GestureDetector(
            onTap: () => setState(() => _tab = 1),
            child: const _TodaysFive(),
          ),
        ),
        const SizedBox(height: 18),
        Reveal(
          delay: const Duration(milliseconds: 500),
          child: _PathCard(
            stage: _activeStage,
            onTap: _activeMatch == null
                ? null
                : () => Navigator.of(context).push(
                      rishtaRoute(MatchSpaceScreen(person: _activeMatch!)),
                    ),
          ),
        ),
        const SizedBox(height: 18),
        Reveal(
          delay: const Duration(milliseconds: 640),
          child: Row(
            children: [
              Expanded(
                child: _ActionCard(
                  icon: _quizDone
                      ? Icons.check_circle_outline_rounded
                      : Icons.psychology_alt_outlined,
                  title: 'Values quiz',
                  caption: _quizDone
                      ? 'Done. Tap to review'
                      : '10 real-life scenarios',
                  onTap: _openQuiz,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _ActionCard(
                  icon: _prefsDone
                      ? Icons.check_circle_outline_rounded
                      : Icons.tune_rounded,
                  title: 'Preferences',
                  caption: _prefsDone
                      ? 'Saved. Tap to edit'
                      : 'Including 3 deal-breakers',
                  onTap: _openPrefs,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── pieces ─────────────────────────

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(190),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.blush, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.burgundy.withAlpha(20),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.progress, required this.onTap});
  final double progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final percent = (progress * 100).round();
    final needsDetails = progress < 0.79;
    final needsPhoto = !needsDetails && progress < 0.99;

    final title = (needsDetails || needsPhoto)
        ? 'Your profile is $percent% ready'
        : 'Your profile is complete';
    final message = needsDetails
        ? 'Add your details so we can start curating your five daily matches.'
        : needsPhoto
        ? 'Details saved. Add a photo. It stays blurred until you both like each other.'
        : 'Everything is in place. Your matches will be curated from here.';
    final label = needsDetails
        ? 'Complete profile'
        : needsPhoto
        ? 'Add photo'
        : 'Edit profile';

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.burgundy, AppColors.burgundyDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: AppColors.burgundy.withAlpha(100),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(
            right: -6,
            top: -4,
            child: Opacity(
                opacity: 0.9, child: RingsEmblem(size: 62, onDark: true)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 64),
              Text(title, style: AppText.display(30, color: AppColors.ivory)),
              const SizedBox(height: 8),
              Text(message,
                  style: AppText.body(13.5,
                      color: AppColors.ivory.withAlpha(205))),
              const SizedBox(height: 18),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: const Duration(milliseconds: 1500),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(40),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: v < 0.03 ? 0.03 : v,
                      child: Shimmer(
                        base: AppColors.gold,
                        highlight: Colors.white,
                        period: const Duration(milliseconds: 2200),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              RishtaButton(
                label: label,
                style: RishtaButtonStyle.gold,
                height: 50,
                width: double.infinity,
                onPressed: onTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodaysFive extends StatelessWidget {
  const _TodaysFive();

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Today's five", style: AppText.display(28)),
          const SizedBox(height: 4),
          Text('Five people chosen for how they live, not how they look.',
              style:
              AppText.body(13, color: AppColors.charcoal.withAlpha(170))),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              5,
                  (i) => Stack(
                alignment: Alignment.center,
                children: [
                  Shimmer(
                    base: AppColors.blush,
                    highlight: Colors.white,
                    period: Duration(milliseconds: 2400 + i * 180),
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Icon(Icons.lock_outline_rounded,
                      size: 16, color: AppColors.dustyRose.withAlpha(190)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.visibility_off_outlined,
                  size: 16, color: AppColors.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Unlocks after your values quiz. Photos stay blurred until you both like each other.',
                  style: AppText.body(12,
                      color: AppColors.charcoal.withAlpha(160)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PathCard extends StatelessWidget {
  const _PathCard({this.stage = 1, this.onTap});

  final int stage;
  final VoidCallback? onTap;

  static const _labels = ['Intro', 'Q&A', 'Video', 'Family', 'Decision'];
  static const _icons = [
    Icons.waving_hand_outlined,
    Icons.forum_outlined,
    Icons.videocam_outlined,
    Icons.family_restroom_outlined,
    Icons.favorite_border_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final activeIndex = (stage - 1).clamp(0, 4);

    return GestureDetector(
      onTap: onTap,
      child: _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Your path', style: AppText.display(28)),
                if (onTap != null)
                  const Icon(Icons.arrow_forward_ios_rounded,
                      size: 16, color: AppColors.burgundy),
              ],
            ),
            const SizedBox(height: 4),
            Text(
                'Five steps, taken together. Each of you says when you are ready.',
                style:
                AppText.body(13, color: AppColors.charcoal.withAlpha(170))),
            const SizedBox(height: 22),
            LayoutBuilder(
              builder: (context, cons) {
                final pad = cons.maxWidth / 10;
                final factor = activeIndex / 4.0;
                return Stack(
                  children: [
                    Positioned(
                      left: pad,
                      right: pad,
                      top: 16,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: factor),
                        duration: const Duration(milliseconds: 1800),
                        curve: Curves.easeInOutCubic,
                        builder: (context, v, _) => Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: v,
                            child: Container(
                              height: 2,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                gradient: const LinearGradient(
                                  colors: [AppColors.gold, AppColors.blush],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(
                        5,
                        (i) {
                          final isDone = i < activeIndex;
                          final isActive = i == activeIndex;
                          return Expanded(
                            child: Column(
                              children: [
                                _Node(
                                  active: isActive,
                                  done: isDone,
                                  icon: _icons[i],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _labels[i],
                                  style: AppText.body(
                                    11,
                                    weight: isActive || isDone
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: isActive
                                        ? AppColors.burgundy
                                        : isDone
                                            ? AppColors.gold
                                            : AppColors.charcoal.withAlpha(140),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Node extends StatefulWidget {
  const _Node(
      {required this.active, required this.done, required this.icon});
  final bool active;
  final bool done;
  final IconData icon;

  @override
  State<_Node> createState() => _NodeState();
}

class _NodeState extends State<_Node> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void initState() {
    super.initState();
    if (widget.active) _pulse.repeat();
  }

  @override
  void didUpdateWidget(covariant _Node old) {
    super.didUpdateWidget(old);
    if (widget.active && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!widget.active && _pulse.isAnimating) {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (widget.active)
            Positioned.fill(
              child: OverflowBox(
                maxWidth: 70,
                maxHeight: 70,
                child: Center(
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, _) {
                      final t = _pulse.value;
                      return Container(
                        width: 34 + 26 * t,
                        height: 34 + 26 * t,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.gold
                              .withAlpha((110 * (1 - t)).toInt()),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: widget.done
                  ? const LinearGradient(
                      colors: [Color(0xFFE6CE96), AppColors.gold])
                  : widget.active
                      ? const LinearGradient(
                          colors: [AppColors.burgundy, AppColors.burgundyDeep])
                      : null,
              color: widget.active || widget.done ? null : Colors.white,
              border: widget.active
                  ? Border.all(color: AppColors.gold, width: 1.6)
                  : widget.done
                      ? null
                      : Border.all(color: AppColors.blush, width: 1.4),
            ),
            child: Icon(
              widget.done ? Icons.check_rounded : widget.icon,
              size: 17,
              color: widget.done
                  ? AppColors.burgundyDeep
                  : widget.active
                      ? AppColors.goldLight
                      : AppColors.dustyRose.withAlpha(150),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatefulWidget {
  const _ActionCard({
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
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.blush.withAlpha(150),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.gold.withAlpha(90)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.burgundy,
                ),
                child:
                Icon(widget.icon, size: 20, color: AppColors.goldLight),
              ),
              const SizedBox(height: 14),
              Text(widget.title, style: AppText.display(24)),
              const SizedBox(height: 2),
              Text(widget.caption,
                  style: AppText.body(12,
                      color: AppColors.charcoal.withAlpha(170))),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({
    required this.index,
    required this.icons,
    required this.labels,
    required this.onTap,
  });

  final int index;
  final List<IconData> icons;
  final List<String> labels;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Container(
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.burgundy, AppColors.burgundyDeep],
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: AppColors.burgundy.withAlpha(110),
                blurRadius: 26,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: List.generate(icons.length, (i) {
              final sel = i == index;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onTap(i);
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutBack,
                        width: sel ? 52 : 34,
                        height: 32,
                        decoration: BoxDecoration(
                          color: sel ? AppColors.gold : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          icons[i],
                          size: 21,
                          color: sel
                              ? AppColors.burgundyDeep
                              : AppColors.ivory.withAlpha(170),
                        ),
                      ),
                      const SizedBox(height: 3),
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 250),
                        style: AppText.body(
                          10.5,
                          weight: sel ? FontWeight.w800 : FontWeight.w600,
                          color: sel
                              ? AppColors.goldLight
                              : AppColors.ivory.withAlpha(150),
                        ),
                        child: Text(labels[i]),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}