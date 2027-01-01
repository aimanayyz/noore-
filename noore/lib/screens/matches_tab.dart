import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/quiz_topics.dart';
import '../services/match_service.dart';
import '../services/preferences_service.dart';
import '../services/profile_service.dart';
import '../services/quiz_service.dart';
import '../theme/app_theme.dart';
import '../widgets/motion.dart';
import '../widgets/rings_emblem.dart';
import '../widgets/rishta_button.dart';
import '../widgets/shimmer.dart';
import '../widgets/snack.dart';
import 'preferences_screen.dart';
import 'profile_setup_screen.dart';
import 'values_quiz_screen.dart';
import 'match_space_screen.dart';
import '../widgets/safety_sheet.dart';
const _maxOpen = 3;

class _Pick {
  const _Pick(this.topic);
  final int? topic;
}

class _PassPick {
  const _PassPick(this.reason);
  final String? reason;
}

class MatchesTab extends StatefulWidget {
  const MatchesTab({super.key, this.onChanged});
  final VoidCallback? onChanged;

  @override
  State<MatchesTab> createState() => _MatchesTabState();
}

class _MatchesTabState extends State<MatchesTab> {
  final _profiles = ProfileService();
  final _quiz = QuizService();
  final _prefs = PreferencesService();
  final _svc = MatchService();

  bool _loading = true;
  bool _busy = false;
  String? _error;
  bool _profileOk = false;
  bool _quizOk = false;
  bool _prefsOk = false;
  int _seg = 0;

  List<DailyMatch> _daily = const [];
  List<DailyMatch> _received = const [];
  List<MatchedPerson> _matched = const [];
  Map<String, String> _states = const {};

  bool get _ready => _profileOk && _quizOk && _prefsOk;
  int get _openCount => _states.values.where((s) => s == 'pending').length;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final p = await _profiles.fetch();
      final q = await _quiz.isComplete();
      final pr = await _prefs.exists();
      final profileOk = ProfileService.completion(p) >= 0.79;

      var daily = <DailyMatch>[];
      var received = <DailyMatch>[];
      var matched = <MatchedPerson>[];
      var states = <String, String>{};
      if (profileOk && q && pr) {
        daily = await _svc.today();
        received = await _svc.received();
        matched = await _svc.myMatches();
        states = await _svc.states();
      }
      if (!mounted) return;
      setState(() {
        _profileOk = profileOk;
        _quizOk = q;
        _prefsOk = pr;
        _daily = daily;
        _received = received;
        _matched = matched;
        _states = states;
        _error = null;
      });
    } on PostgrestException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
        'Could not load your matches. Check your connection and try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Widget page) async {
    final saved = await Navigator.of(context).push<bool>(rishtaRoute(page));
    if (saved == true && mounted) {
      widget.onChanged?.call();
      _load();
    }
  }

  // ───────────── faislay ─────────────

  Future<void> _onInterested(DailyMatch m, {required bool received}) async {
    int? topic;
    if (!received) {
      final pick = await showModalBottomSheet<_Pick>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.ivory,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        builder: (_) => _InterestSheet(match: m, used: _openCount),
      );
      if (pick == null) return;
      topic = pick.topic;
    }
    await _send(m, 'interested', topic: topic);
  }

  Future<void> _onPass(DailyMatch m) async {
    final pick = await showModalBottomSheet<_PassPick>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => _PassSheet(name: m.firstName),
    );
    if (pick == null) return;
    await _send(m, 'passed', reason: pick.reason);
  }

  Future<void> _send(DailyMatch m, String choice,
      {int? topic, String? reason}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final r = await _svc.decide(m.id, choice, topic: topic, reason: reason);
      if (!mounted) return;
      widget.onChanged?.call();
      await _load(quiet: true);
      if (!mounted) return;
      if (r == 'matched') {
        await _celebrate(m);
      } else if (choice == 'interested') {
        showRishtaSnack(context,
            'Interest sent. ${m.firstName} will see what drew you in.');
      } else {
        showRishtaSnack(context,
            'Closed quietly. No rejection is shown to them.');
      }
    } on PostgrestException catch (e) {
      if (!mounted) return;
      if (e.message.contains('open_limit')) {
        showRishtaSnack(
            context,
            'You have $_maxOpen open interests. Wait for a reply, or withdraw one, before sending another.',
            error: true);
      } else {
        showRishtaSnack(context, e.message, error: true);
      }
    } catch (_) {
      if (mounted) {
        showRishtaSnack(
            context, 'Could not save. Check your connection and try again.',
            error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _celebrate(DailyMatch m) async {
    HapticFeedback.heavyImpact();
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'match',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 550),
      pageBuilder: (ctx, _, _) => _MatchDialog(name: m.firstName),
      transitionBuilder: (ctx, anim, _, child) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
          child: child,
        ),
      ),
    );
    if (mounted) setState(() => _seg = 2);
  }

  // ───────────── build ─────────────

  static const _days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December'
  ];

  String get _today {
    final n = DateTime.now();
    return '${_days[n.weekday - 1]}, ${n.day} ${_months[n.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_loading) {
      body = const Center(
        key: ValueKey('loading'),
        child: CircularProgressIndicator(color: AppColors.gold),
      );
    } else if (_error != null) {
      body = _message(
        key: 'error',
        icon: Icons.cloud_off_rounded,
        title: 'Could not load',
        text: _error!,
        button: 'Try again',
        onTap: _load,
      );
    } else if (!_ready) {
      body = _checklist();
    } else {
      body = _main();
    }
    return AnimatedSwitcher(
        duration: const Duration(milliseconds: 350), child: body);
  }

  Widget _main() {
    return Column(
      key: const ValueKey('main'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 4),
          child: _Segments(
            index: _seg,
            labels: const ['Today', 'Interest', 'Matches'],
            badges: [0, _received.length, _matched.length],
            onTap: (i) => setState(() => _seg = i),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.burgundy,
            onRefresh: () => _load(quiet: true),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _segBody(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _segBody() {
    switch (_seg) {
      case 1:
        return _interestBody();
      case 2:
        return _matchesBody();
      default:
        return _todayBody();
    }
  }

  Widget _head(String title, String sub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Reveal(
          delay: const Duration(milliseconds: 40),
          child: Text(title, style: AppText.display(40)),
        ),
        const SizedBox(height: 6),
        Reveal(
          delay: const Duration(milliseconds: 140),
          child: Text(sub,
              style:
              AppText.body(13.5, color: AppColors.charcoal.withAlpha(175))),
        ),
      ],
    );
  }

  Widget _todayBody() {
    return ListView(
      key: const ValueKey('seg0'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 130),
      children: [
        _head("Today's five",
            '$_today. Chosen for how you live. New people arrive each morning.'),
        const SizedBox(height: 16),
        _meter(),
        const SizedBox(height: 18),
        if (_daily.isEmpty)
          _inlineEmpty(
            Icons.hourglass_empty_rounded,
            'No one yet',
            'People appear when their profile, values and deal-breakers line up with yours. Try a wider age range, or "Anywhere" for location, then pull down to refresh.',
          ),
        for (var i = 0; i < _daily.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Reveal(
              delay: Duration(milliseconds: 200 + i * 110),
              child: _PersonCard(
                match: _daily[i],
                state: _states[_daily[i].id] ?? 'none',
                received: false,
                initiallyOpen: i == 0,
                busy: _busy,
                onInterested: () => _onInterested(_daily[i], received: false),
                onPass: () => _onPass(_daily[i]),
                onWithdraw: () =>
                    _send(_daily[i], 'passed', reason: 'withdrawn'),
                onSeeMatch: () => setState(() => _seg = 2),
                onSafety: () async {
                  final c = await showSafetySheet(context,
                      targetId: _daily[i].id, name: _daily[i].firstName);
                  if (c) _load(quiet: true);
                },
              ),
            ),
          ),
        if (_daily.isNotEmpty && _daily.length < 5)
          Text(
            'Only ${_daily.length} fit today. More people join every day.',
            textAlign: TextAlign.center,
            style:
            AppText.body(12.5, color: AppColors.charcoal.withAlpha(150)),
          ),
      ],
    );
  }

  Widget _interestBody() {
    return ListView(
      key: const ValueKey('seg1'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 130),
      children: [
        _head('Interest in you',
            'People drawn to your values, with the reason. Always free to see.'),
        const SizedBox(height: 18),
        if (_received.isEmpty)
          _inlineEmpty(
            Icons.favorite_border_rounded,
            'No interest yet',
            'When someone is drawn to your values, they appear here with what caught their attention. Interest stays open for five days.',
          ),
        for (var i = 0; i < _received.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Reveal(
              delay: Duration(milliseconds: 150 + i * 110),
              child: _PersonCard(
                match: _received[i],
                state: 'none',
                received: true,
                initiallyOpen: i == 0,
                busy: _busy,
                onInterested: () => _onInterested(_received[i], received: true),
                onPass: () => _onPass(_received[i]),
                onWithdraw: () {},
                onSeeMatch: () => setState(() => _seg = 2),
                onSafety: () async {
                  final c = await showSafetySheet(context,
                      targetId: _received[i].id, name: _received[i].firstName);
                  if (c) _load(quiet: true);
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _matchesBody() {
    return ListView(
      key: const ValueKey('seg2'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 130),
      children: [
        _head('Your matches',
            'Both of you said yes. Photos are unlocked here, and only here.'),
        const SizedBox(height: 18),
        if (_matched.isEmpty)
          _inlineEmpty(
            Icons.lock_outline_rounded,
            'No matches yet',
            'When two people both say interested, the photo unlocks here.',
          ),
        for (var i = 0; i < _matched.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Reveal(
              delay: Duration(milliseconds: 150 + i * 110),
              child: _MatchedTile(person: _matched[i], svc: _svc),
            ),
          ),
      ],
    );
  }

  Widget _meter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.blush.withAlpha(150),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withAlpha(90)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Open interests',
                  style: AppText.body(13.5,
                      color: AppColors.burgundy, weight: FontWeight.w800)),
              const Spacer(),
              ...List.generate(_maxOpen, (i) {
                final used = i < _openCount;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  width: used ? 22 : 12,
                  height: 12,
                  margin: const EdgeInsets.only(left: 5),
                  decoration: BoxDecoration(
                    color: used ? AppColors.gold : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AppColors.gold.withAlpha(used ? 0 : 120)),
                  ),
                );
              }),
              const SizedBox(width: 10),
              Text('$_openCount of $_maxOpen',
                  style: AppText.body(12.5,
                      color: AppColors.burgundy, weight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Three at a time keeps interest sincere. A reply, or five days, frees a place.',
            style:
            AppText.body(12, color: AppColors.charcoal.withAlpha(165)),
          ),
        ],
      ),
    );
  }

  Widget _inlineEmpty(IconData icon, String title, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient:
              LinearGradient(colors: [Color(0xFFE6CE96), AppColors.gold]),
            ),
            child: Icon(icon, size: 30, color: AppColors.burgundyDeep),
          ),
          const SizedBox(height: 16),
          Text(title, style: AppText.display(30)),
          const SizedBox(height: 6),
          Text(text,
              textAlign: TextAlign.center,
              style: AppText.body(14,
                  color: AppColors.charcoal.withAlpha(175))),
        ],
      ),
    );
  }

  Widget _message({
    required String key,
    required IconData icon,
    required String title,
    required String text,
    required String button,
    required VoidCallback onTap,
  }) {
    return Center(
      key: ValueKey(key),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 90),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    colors: [Color(0xFFE6CE96), AppColors.gold]),
              ),
              child: Icon(icon, size: 34, color: AppColors.burgundyDeep),
            ),
            const SizedBox(height: 20),
            Text(title, style: AppText.display(36)),
            const SizedBox(height: 8),
            Text(text,
                textAlign: TextAlign.center,
                style: AppText.body(14.5,
                    color: AppColors.charcoal.withAlpha(175))),
            const SizedBox(height: 24),
            RishtaButton(
                label: button, width: 200, height: 52, onPressed: onTap),
          ],
        ),
      ),
    );
  }

  Widget _checklist() {
    return ListView(
      key: const ValueKey('checklist'),
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 130),
      children: [
        Reveal(
          delay: const Duration(milliseconds: 60),
          child: Text('Almost there', style: AppText.display(42)),
        ),
        const SizedBox(height: 8),
        Reveal(
          delay: const Duration(milliseconds: 160),
          child: Text(
            'Three quick things first, so your five are chosen well.',
            style: AppText.body(15, color: AppColors.charcoal.withAlpha(185)),
          ),
        ),
        const SizedBox(height: 24),
        Reveal(
          delay: const Duration(milliseconds: 260),
          child: _StepRow(
            icon: Icons.person_outline_rounded,
            title: 'Your details',
            caption: 'Name, age, city, education, profession and bio',
            done: _profileOk,
            onTap: () => _open(const ProfileSetupScreen()),
          ),
        ),
        const SizedBox(height: 12),
        Reveal(
          delay: const Duration(milliseconds: 360),
          child: _StepRow(
            icon: Icons.psychology_alt_outlined,
            title: 'Values quiz',
            caption: '10 real-life scenarios',
            done: _quizOk,
            onTap: () => _open(const ValuesQuizScreen()),
          ),
        ),
        const SizedBox(height: 12),
        Reveal(
          delay: const Duration(milliseconds: 460),
          child: _StepRow(
            icon: Icons.tune_rounded,
            title: 'Preferences',
            caption: 'Age, place, education and 3 deal-breakers',
            done: _prefsOk,
            onTap: () => _open(const PreferencesScreen()),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── segments ─────────────────────────

class _Segments extends StatelessWidget {
  const _Segments({
    required this.index,
    required this.labels,
    required this.badges,
    required this.onTap,
  });
  final int index;
  final List<String> labels;
  final List<int> badges;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.blush.withAlpha(170),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withAlpha(80)),
      ),
      child: LayoutBuilder(
        builder: (context, cons) {
          final w = cons.maxWidth / labels.length;
          return SizedBox(
            height: 44,
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  left: index * w,
                  top: 0,
                  bottom: 0,
                  width: w,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [
                        AppColors.burgundy,
                        AppColors.burgundyDeep
                      ]),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(labels.length, (i) {
                    final sel = i == index;
                    return SizedBox(
                      width: w,
                      height: 44,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onTap(i);
                        },
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 250),
                                style: AppText.body(
                                  13.5,
                                  weight: FontWeight.w800,
                                  color: sel
                                      ? AppColors.ivory
                                      : AppColors.charcoal,
                                ),
                                child: Text(labels[i]),
                              ),
                              if (badges[i] > 0) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.gold,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text('${badges[i]}',
                                      style: AppText.body(11,
                                          weight: FontWeight.w800,
                                          color: AppColors.burgundyDeep)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ───────────────────────── cards ─────────────────────────

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.icon,
    required this.title,
    required this.caption,
    required this.done,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String caption;
  final bool done;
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
          border: Border.all(
              color: done ? AppColors.gold : AppColors.blush, width: 1.3),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? AppColors.gold : AppColors.burgundy,
              ),
              child: Icon(done ? Icons.check_rounded : icon,
                  size: 21,
                  color:
                  done ? AppColors.burgundyDeep : AppColors.goldLight),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: AppText.body(15, weight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(caption,
                      style: AppText.body(12.5,
                          color: AppColors.charcoal.withAlpha(165))),
                ],
              ),
            ),
            Icon(
              done ? Icons.edit_outlined : Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppColors.dustyRose,
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonCard extends StatefulWidget {
  const _PersonCard({
    required this.match,
    required this.state,
    required this.received,
    required this.initiallyOpen,
    required this.busy,
    required this.onInterested,
    required this.onPass,
    required this.onWithdraw,
    required this.onSeeMatch,
    required this.onSafety,
  });
  final DailyMatch match;
  final String state; // none / pending / matched / closed / passed
  final bool received;
  final bool initiallyOpen;
  final bool busy;
  final VoidCallback onInterested;
  final VoidCallback onPass;
  final VoidCallback onWithdraw;
  final VoidCallback onSeeMatch;
  final VoidCallback onSafety;

  @override
  State<_PersonCard> createState() => _PersonCardState();
}

class _PersonCardState extends State<_PersonCard> {
  late bool _open = widget.initiallyOpen;

  String get _fitLabel {
    final s = widget.match.score;
    if (s >= 80) return 'Strong fit';
    if (s >= 65) return 'Good fit';
    return 'Some common ground';
  }

  String _drawn(DailyMatch m) {
    final t = m.reasonTopic;
    if (t != null && t >= 1 && t <= quizTopics.length) {
      return 'Drawn to your view on ${quizTopics[t - 1].name.toLowerCase()}';
    }
    return 'Drawn to what you wrote about yourself';
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(195),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.blush, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.burgundy.withAlpha(22),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _LockedAvatar(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.age > 0 ? '${m.firstName}, ${m.age}' : m.firstName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.display(30)),
                    const SizedBox(height: 2),
                    Text(m.profession,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(13.5, weight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 14, color: AppColors.dustyRose),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(m.city,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(12.5,
                                  color: AppColors.charcoal.withAlpha(165))),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                children: [
                  _ScoreRing(score: m.score),
                  const SizedBox(height: 4),
                  Text(_fitLabel,
                      style: AppText.body(10.5,
                          color: AppColors.burgundy,
                          weight: FontWeight.w800)),
                ],
              ),
            ],
          ),
          if (widget.received) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.burgundy, AppColors.burgundyDeep]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.favorite_rounded,
                      size: 18, color: AppColors.gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${m.firstName} is interested. ${_drawn(m)}.',
                      style: AppText.body(13,
                          color: AppColors.ivory, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _open = !_open),
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.blush.withAlpha(150),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome,
                      size: 18, color: AppColors.gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Why this match?',
                        style: AppText.body(14,
                            color: AppColors.burgundy,
                            weight: FontWeight.w800)),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: const Icon(Icons.keyboard_arrow_down_rounded,
                        color: AppColors.burgundy),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _open ? _why(m) : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 16),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: KeyedSubtree(
                key: ValueKey(widget.state),
                child: _actions(),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: widget.onSafety,
              icon: const Icon(Icons.flag_outlined,
                  size: 15, color: AppColors.dustyRose),
              label: Text('Report or block',
                  style: AppText.body(12.5,
                      color: AppColors.dustyRose, weight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _banner({
    required IconData icon,
    required Color color,
    required String text,
    String? action,
    VoidCallback? onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.blush.withAlpha(140),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(110)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(text,
                  style: AppText.body(12.5,
                      weight: FontWeight.w700, height: 1.35)),
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Text(action,
                  style: AppText.body(13,
                      color: AppColors.burgundy, weight: FontWeight.w800)),
            ),
        ],
      ),
    );
  }

  Widget _actions() {
    final m = widget.match;
    switch (widget.state) {
      case 'pending':
        return _banner(
          icon: Icons.schedule_rounded,
          color: AppColors.gold,
          text: 'Interest sent. Waiting for ${m.firstName}.',
          action: 'Withdraw',
          onAction: widget.busy ? null : widget.onWithdraw,
        );
      case 'matched':
        return _banner(
          icon: Icons.favorite_rounded,
          color: AppColors.burgundy,
          text: 'You matched. Photo unlocked.',
          action: 'See match',
          onAction: widget.onSeeMatch,
        );
      case 'closed':
        return _banner(
          icon: Icons.spa_outlined,
          color: AppColors.dustyRose,
          text: 'This one has closed. It happens, and it is not about you.',
        );
      case 'passed':
        return _banner(
          icon: Icons.check_rounded,
          color: AppColors.dustyRose,
          text: 'You closed this one quietly.',
          action: 'Reconsider',
          onAction: widget.busy ? null : widget.onInterested,
        );
      default:
        return Row(
          children: [
            Expanded(
              child: RishtaButton(
                label: 'Not a fit',
                style: RishtaButtonStyle.outlineDark,
                height: 48,
                onPressed: widget.busy ? null : widget.onPass,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: RishtaButton(
                label: widget.received ? 'Interested too' : 'Interested',
                height: 48,
                onPressed: widget.busy ? null : widget.onInterested,
              ),
            ),
          ],
        );
    }
  }

  Widget _why(DailyMatch m) {
    final inTune =
    m.inTune.where((q) => q >= 1 && q <= quizTopics.length).toList();
    final differ =
    m.differ.where((q) => q >= 1 && q <= quizTopics.length).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (m.bio.trim().isNotEmpty) ...[
            Text(m.bio.trim(),
                style: AppText.display(20,
                    weight: FontWeight.w500,
                    style: FontStyle.italic,
                    color: AppColors.charcoal,
                    height: 1.2)),
            const SizedBox(height: 18),
          ],
          if (inTune.isNotEmpty) ...[
            _groupTitle('You are in tune on', Icons.check_circle_rounded,
                AppColors.gold),
            const SizedBox(height: 10),
            for (final q in inTune)
              _TopicLine(topic: quizTopics[q - 1], differs: false),
          ],
          if (differ.isNotEmpty) ...[
            if (inTune.isNotEmpty) const SizedBox(height: 14),
            _groupTitle('Worth a conversation', Icons.forum_outlined,
                AppColors.dustyRose),
            const SizedBox(height: 10),
            for (final q in differ)
              _TopicLine(topic: quizTopics[q - 1], differs: true),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.lock_outline_rounded,
                  size: 14, color: AppColors.gold.withAlpha(220)),
              const SizedBox(width: 6),
              Expanded(
                child: Text('Photo unlocks when you both say interested.',
                    style: AppText.body(11.5,
                        color: AppColors.charcoal.withAlpha(150))),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _groupTitle(String text, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Text(text,
            style: AppText.body(13.5,
                color: AppColors.burgundy, weight: FontWeight.w800)),
      ],
    );
  }
}

class _TopicLine extends StatelessWidget {
  const _TopicLine({required this.topic, required this.differs});
  final QuizTopic topic;
  final bool differs;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color:
              differs ? AppColors.blush : AppColors.gold.withAlpha(60),
            ),
            child: Icon(topic.icon,
                size: 17,
                color: differs ? AppColors.dustyRose : AppColors.burgundy),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(topic.name,
                    style: AppText.body(13.5, weight: FontWeight.w800)),
                const SizedBox(height: 1),
                Text(differs ? topic.differ : topic.inTune,
                    style: AppText.body(12.5,
                        height: 1.35,
                        color: AppColors.charcoal.withAlpha(180))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LockedAvatar extends StatelessWidget {
  const _LockedAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 66,
      height: 66,
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFFE6CE96), AppColors.gold],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Shimmer(
              base: AppColors.blush,
              highlight: Colors.white,
              period: const Duration(milliseconds: 2600),
              child: Container(color: Colors.white),
            ),
            Center(
              child: Icon(Icons.lock_outline_rounded,
                  size: 22, color: AppColors.dustyRose.withAlpha(200)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreRing extends StatelessWidget {
  const _ScoreRing({required this.score});
  final int score;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: score / 100),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        width: 66,
        height: 66,
        child: CustomPaint(
          painter: _RingPainter(v),
          child: Center(
            child: Text('${(v * 100).round()}%',
                style: AppText.body(14.5,
                    color: AppColors.burgundy, weight: FontWeight.w800)),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v);
  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(5, 5, size.width - 10, size.height - 10);
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = AppColors.blush,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * v,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: 2 * math.pi,
          colors: const [
            AppColors.goldLight,
            AppColors.gold,
            Color(0xFF9C7E48),
          ],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.v != v;
}

// ───────────────────────── match tile (photo unlock) ─────────────────────────

class _MatchedTile extends StatefulWidget {
  const _MatchedTile({required this.person, required this.svc});
  final MatchedPerson person;
  final MatchService svc;

  @override
  State<_MatchedTile> createState() => _MatchedTileState();
}

class _MatchedTileState extends State<_MatchedTile> {
  String? _url;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final u = await widget.svc.signedPhoto(widget.person.photoPath);
      if (mounted) setState(() => _url = u);
    } catch (_) {}
  }

  static const _mon = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct',
    'Nov', 'Dec'
  ];

  Widget _placeholder() => Container(
    color: AppColors.blush,
    child: Center(
      child: Icon(Icons.person_outline_rounded,
          size: 40, color: AppColors.dustyRose.withAlpha(190)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.person;
    final d = p.matchedAt;

    final Widget photo = _url == null
        ? _placeholder()
        : TweenAnimationBuilder<double>(
      key: ValueKey(_url),
      tween: Tween(begin: 18, end: 0),
      duration: const Duration(milliseconds: 1800),
      curve: Curves.easeOutCubic,
      builder: (context, s, child) => ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: s + 0.001, sigmaY: s + 0.001),
        child: child,
      ),
      child: Image.network(
        _url!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _placeholder(),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(195),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.gold.withAlpha(160), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withAlpha(50),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 96,
                height: 96,
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFFE6CE96),
                      AppColors.gold,
                      Color(0xFF9C7E48)
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: ClipOval(child: photo),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${p.firstName}, ${p.age}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.display(32)),
                    const SizedBox(height: 2),
                    Text(p.profession,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(13.5, weight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('${p.city}  ·  ${p.score}% fit',
                        style: AppText.body(12.5,
                            color: AppColors.charcoal.withAlpha(165))),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withAlpha(50),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('Matched ${d.day} ${_mon[d.month - 1]}',
                          style: AppText.body(11.5,
                              color: AppColors.burgundy,
                              weight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (p.photoPath == null || p.photoPath!.isEmpty) ...[
            const SizedBox(height: 10),
            Text('${p.firstName} has not added a photo yet.',
                style: AppText.body(12,
                    color: AppColors.charcoal.withAlpha(150))),
          ],
          const SizedBox(height: 16),
          RishtaButton(
            label: 'Open your space',
            icon: Icons.forum_outlined,
            height: 50,
            width: double.infinity,
            onPressed: () => Navigator.of(context)
                .push(rishtaRoute(MatchSpaceScreen(person: p))),
          ),
        ],
      ),
    );
  }
}


// ───────────────────────── sheets and dialog ─────────────────────────

class _SheetFrame extends StatelessWidget {
  const _SheetFrame(
      {required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.display(32)),
              const SizedBox(height: 6),
              Text(subtitle,
                  style: AppText.body(13.5,
                      color: AppColors.charcoal.withAlpha(175))),
              const SizedBox(height: 18),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
              colors: [AppColors.burgundy, AppColors.burgundyDeep])
              : null,
          color: selected ? null : Colors.white.withAlpha(200),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: selected ? AppColors.gold : AppColors.blush, width: 1.3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon,
                  size: 16,
                  color: selected ? AppColors.goldLight : AppColors.burgundy),
              const SizedBox(width: 7),
            ],
            Text(label,
                style: AppText.body(13.5,
                    weight: FontWeight.w700,
                    color: selected ? AppColors.ivory : AppColors.charcoal)),
          ],
        ),
      ),
    );
  }
}

class _InterestSheet extends StatefulWidget {
  const _InterestSheet({required this.match, required this.used});
  final DailyMatch match;
  final int used;

  @override
  State<_InterestSheet> createState() => _InterestSheetState();
}

class _InterestSheetState extends State<_InterestSheet> {
  late final List<int> _options = widget.match.inTune
      .where((q) => q >= 1 && q <= quizTopics.length)
      .toList();
  late int _sel = _options.isNotEmpty ? _options.first : -1;

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    return _SheetFrame(
      title: 'What drew you to ${m.firstName}?',
      subtitle:
      'They will see this with your interest. It starts a conversation about values, not looks.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final q in _options)
                _ChoiceChip(
                  label: quizTopics[q - 1].name,
                  icon: quizTopics[q - 1].icon,
                  selected: _sel == q,
                  onTap: () => setState(() => _sel = q),
                ),
              _ChoiceChip(
                label: 'Their words',
                icon: Icons.edit_note_rounded,
                selected: _sel == -1,
                onTap: () => setState(() => _sel = -1),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'You would use ${widget.used + 1} of $_maxOpen open interests.',
            style: AppText.body(12.5,
                color: AppColors.dustyRose, weight: FontWeight.w700),
          ),
          const SizedBox(height: 18),
          RishtaButton(
            label: 'Send interest',
            width: double.infinity,
            onPressed: () =>
                Navigator.of(context).pop(_Pick(_sel == -1 ? null : _sel)),
          ),
        ],
      ),
    );
  }
}

class _PassSheet extends StatefulWidget {
  const _PassSheet({required this.name});
  final String name;

  @override
  State<_PassSheet> createState() => _PassSheetState();
}

class _PassSheetState extends State<_PassSheet> {
  static const _reasons = [
    'Values feel different',
    'Different stage of life',
    'Distance or location',
    'Not feeling a connection',
    'Prefer not to say',
  ];
  String? _sel;

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: 'Close this one quietly',
      subtitle:
      'Only you see this reason. ${widget.name} is never shown a rejection.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final r in _reasons)
                _ChoiceChip(
                  label: r,
                  selected: _sel == r,
                  onTap: () => setState(() => _sel = _sel == r ? null : r),
                ),
            ],
          ),
          const SizedBox(height: 20),
          RishtaButton(
            label: 'Close this one',
            width: double.infinity,
            onPressed: () => Navigator.of(context).pop(_PassPick(_sel)),
          ),
        ],
      ),
    );
  }
}

class _MatchDialog extends StatelessWidget {
  const _MatchDialog({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.fromLTRB(26, 30, 26, 26),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.burgundy, AppColors.burgundyDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: AppColors.gold.withAlpha(160)),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withAlpha(80),
                blurRadius: 40,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const RingsEmblem(size: 120, onDark: true),
              const SizedBox(height: 20),
              Shimmer(
                child: Text("It's a match",
                    textAlign: TextAlign.center,
                    style: AppText.display(42, color: Colors.white)),
              ),
              const SizedBox(height: 10),
              Text(
                'You and $name both want to know each other. Their photo is now unlocked.',
                textAlign: TextAlign.center,
                style: AppText.body(14.5,
                    color: AppColors.ivory.withAlpha(215)),
              ),
              const SizedBox(height: 24),
              RishtaButton(
                label: 'See your match',
                style: RishtaButtonStyle.gold,
                width: double.infinity,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}