import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/journey_data.dart';
import '../services/journey_service.dart';
import '../services/space_service.dart';
import '../theme/app_theme.dart';
import '../widgets/motion.dart';
import '../widgets/rings_emblem.dart';
import '../widgets/rishta_button.dart';
import '../widgets/snack.dart';
import 'call_schedule_screen.dart';
import 'family_screen.dart';

class _CloseResult {
  const _CloseResult(this.note);
  final String? note;
}

class JourneyView extends StatefulWidget {
  const JourneyView({
    super.key,
    required this.matchId,
    required this.name,
    required this.info,
    required this.error,
    required this.onRefresh,
    required this.onGo,
  });
  final String matchId;
  final String name;
  final JourneyInfo? info;
  final String? error;
  final Future<void> Function() onRefresh;

  /// 1 = Q&A segment, 2 = Chat segment
  final ValueChanged<int> onGo;

  @override
  State<JourneyView> createState() => _JourneyViewState();
}

class _JourneyViewState extends State<JourneyView> {
  final _svc = JourneyService();
  String? _choice;
  String? _hint;
  bool _editing = false;
  bool _busy = false;

  void _startEdit(JourneyInfo info) {
    setState(() {
      _editing = true;
      _choice = info.myChoice;
      _hint = info.myHint;
    });
  }

  void _cancelEdit() {
    setState(() {
      _editing = false;
      _choice = null;
      _hint = null;
    });
  }

  Future<void> _seal() async {
    final choice = _choice;
    if (choice == null || _busy) return;
    setState(() => _busy = true);
    try {
      final r = await _svc.setReadiness(widget.matchId, choice,
          hint: choice == 'more_time' ? _hint : null);
      HapticFeedback.lightImpact();
      await widget.onRefresh();
      if (!mounted) return;
      setState(() {
        _editing = false;
        _choice = null;
        _hint = null;
      });
      if (r == 'advanced') {
        showRishtaSnack(context, 'You are both ready. The next step is open.');
      } else if (r == 'completed') {
        showRishtaSnack(context, 'You decided together.');
      } else if (r == 'sealed') {
        showRishtaSnack(context,
            'Sealed. ${widget.name} will see the result once they answer too.');
      }
    } catch (e) {
      if (mounted) {
        showRishtaSnack(context, SpaceService.friendly(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmClose() async {
    final res = await showModalBottomSheet<_CloseResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => _CloseSheet(name: widget.name),
    );
    if (res == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await _svc.close(widget.matchId, note: res.note);
      await widget.onRefresh();
    } catch (e) {
      if (mounted) {
        showRishtaSnack(context, SpaceService.friendly(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    if (info == null) {
      if (widget.error != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Could not load', style: AppText.display(32)),
                const SizedBox(height: 8),
                Text(widget.error!,
                    textAlign: TextAlign.center, style: AppText.body(14.5)),
                const SizedBox(height: 20),
                RishtaButton(
                  label: 'Try again',
                  width: 180,
                  height: 50,
                  onPressed: () => widget.onRefresh(),
                ),
              ],
            ),
          ),
        );
      }
      return const Center(
          child: CircularProgressIndicator(color: AppColors.gold));
    }

    return RefreshIndicator(
      color: AppColors.burgundy,
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 40),
        children: [
          Reveal(
            delay: const Duration(milliseconds: 40),
            child: Text('Your path together', style: AppText.display(36)),
          ),
          const SizedBox(height: 6),
          Reveal(
            delay: const Duration(milliseconds: 140),
            child: Text(
              'Each step opens only when you are both ready. Answers stay sealed until you have both given one.',
              style: AppText.body(13.5,
                  color: AppColors.charcoal.withAlpha(175)),
            ),
          ),
          const SizedBox(height: 18),
          if (info.status == 'closed')
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: _closedCard(info),
            ),
          if (info.status == 'completed')
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: _completedCard(),
            ),
          for (var i = 0; i < journeyStages.length; i++)
            Reveal(
              delay: Duration(milliseconds: 200 + i * 90),
              child: _stageRow(info, journeyStages[i]),
            ),
          if (info.status == 'active') ...[
            const SizedBox(height: 14),
            Center(
              child: TextButton.icon(
                onPressed: _busy ? null : _confirmClose,
                icon: const Icon(Icons.spa_outlined,
                    size: 17, color: AppColors.dustyRose),
                label: Text('Close this path respectfully',
                    style: AppText.body(13.5,
                        color: AppColors.dustyRose,
                        weight: FontWeight.w800)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ───────────── timeline ─────────────

  Widget _stageRow(JourneyInfo info, JourneyStage s) {
    final done = info.status == 'completed' || s.no < info.stage;
    final current = info.status == 'active' && s.no == info.stage;
    final stopped = info.status == 'closed' && s.no == info.stage;
    final last = s.no == journeyStages.length;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (!last)
          Positioned(
            left: 18.5,
            top: 40,
            bottom: 0,
            width: 3,
            child: _Thread(filled: done),
          ),
        Padding(
          padding: EdgeInsets.only(left: 56, bottom: last ? 0 : 22),
          child: current
              ? _currentCard(info, s)
              : _quietBody(s, done: done, stopped: stopped),
        ),
        Positioned(
          left: 0,
          top: 0,
          child: _Node(done: done, current: current, icon: s.icon),
        ),
      ],
    );
  }

  Widget _quietBody(JourneyStage s,
      {required bool done, required bool stopped}) {
    final String line;
    if (done) {
      line = 'Opened together';
    } else if (stopped) {
      line = 'The path closed here.';
    } else {
      line = s.blurb;
    }
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.title,
              style: AppText.display(26,
                  color: done
                      ? AppColors.burgundy
                      : AppColors.charcoal.withAlpha(140))),
          const SizedBox(height: 2),
          Text(line,
              style: AppText.body(12.5,
                  weight: done ? FontWeight.w800 : FontWeight.w400,
                  color: done
                      ? AppColors.gold
                      : AppColors.charcoal.withAlpha(120))),
        ],
      ),
    );
  }

  Widget _currentCard(JourneyInfo info, JourneyStage s) {
    final answered = info.myChoice != null;
    final showChooser = !answered || _editing;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(205),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.gold.withAlpha(170), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withAlpha(45),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.title, style: AppText.display(28)),
          const SizedBox(height: 4),
          Text(s.blurb,
              style: AppText.body(13,
                  color: AppColors.charcoal.withAlpha(175))),
          const SizedBox(height: 14),
          _seals(info),
          if (s.no == 3) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.burgundy.withAlpha(15),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.burgundy.withAlpha(60)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.videocam_rounded,
                          color: AppColors.burgundy, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('Video Call Scheduling',
                            style: AppText.body(14,
                                weight: FontWeight.w800,
                                color: AppColors.burgundy)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pick time slots for a 20-minute call. Once confirmed, you can join when the time comes.',
                    style: AppText.body(12.5,
                        color: AppColors.charcoal.withAlpha(175)),
                  ),
                  const SizedBox(height: 12),
                  RishtaButton(
                    label: 'Schedule or Join Call',
                    icon: Icons.videocam_rounded,
                    height: 48,
                    width: double.infinity,
                    onPressed: () => Navigator.of(context).push(
                      rishtaRoute(CallScheduleScreen(
                          matchId: widget.matchId, name: widget.name)),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(s.ask, style: AppText.display(24, height: 1.12)),
          const SizedBox(height: 4),
          Text(s.askSub,
              style: AppText.body(12.5,
                  color: AppColors.charcoal.withAlpha(165))),
          const SizedBox(height: 14),
          if (showChooser)
            ..._chooser(info, s)
          else
            ..._result(info),
          const SizedBox(height: 4),
          _stageLink(s),
        ],
      ),
    );
  }

  Widget _seals(JourneyInfo info) {
    Widget pill(String label, bool sealed) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: sealed
              ? AppColors.gold.withAlpha(45)
              : AppColors.blush.withAlpha(150),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              sealed ? Icons.lock_rounded : Icons.hourglass_empty_rounded,
              size: 14,
              color: sealed ? AppColors.burgundy : AppColors.dustyRose,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '$label: ${sealed ? 'sealed' : 'not yet'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(12,
                    weight: FontWeight.w800,
                    color: sealed
                        ? AppColors.burgundy
                        : AppColors.dustyRose),
              ),
            ),
          ],
        ),
      ),
    );

    return Row(
      children: [
        pill('You', info.myChoice != null),
        const SizedBox(width: 8),
        pill(widget.name, info.partnerAnswered),
      ],
    );
  }

  List<Widget> _chooser(JourneyInfo info, JourneyStage s) {
    final sel = _choice;
    return [
      for (final o in readyOptions)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _OptionTile(
            option: o,
            sub: (o.key == 'ready' && s.no == 5)
                ? 'Yes, I want to move forward together.'
                : o.sub,
            selected: sel == o.key,
            onTap: () => setState(() => _choice = o.key),
          ),
        ),
      if (sel == 'more_time') ...[
        const SizedBox(height: 2),
        Text('About how long? (optional)',
            style: AppText.body(12.5,
                color: AppColors.dustyRose, weight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in timeHints.entries)
              _Chip(
                label: e.value,
                selected: _hint == e.key,
                onTap: () =>
                    setState(() => _hint = _hint == e.key ? null : e.key),
              ),
          ],
        ),
        const SizedBox(height: 6),
      ],
      const SizedBox(height: 8),
      RishtaButton(
        label: _editing ? 'Update my answer' : 'Seal my answer',
        loading: _busy,
        width: double.infinity,
        height: 52,
        onPressed: sel == null ? null : _seal,
      ),
      if (_editing)
        Center(
          child: TextButton(
            onPressed: _cancelEdit,
            child: Text('Keep my current answer',
                style: AppText.body(13,
                    color: AppColors.dustyRose, weight: FontWeight.w800)),
          ),
        ),
    ];
  }

  List<Widget> _result(JourneyInfo info) {
    final out = info.outcome;
    final String title;
    final String text;
    final IconData icon;
    final Color color;

    if (out == 'more_time') {
      title = 'Taking time, together';
      final hint = info.timeHint != null ? timeHints[info.timeHint] : null;
      text =
      'One of you would like a little longer. Nothing has closed, and there is no rush.${hint != null ? ' Time mentioned: ${hint.toLowerCase()}.' : ''}';
      icon = Icons.hourglass_empty_rounded;
      color = AppColors.gold;
    } else if (out == 'not_comfortable') {
      title = 'This step does not feel right yet';
      text =
      'One of you is not comfortable with this step. You can keep talking, change your answer, or part kindly.';
      icon = Icons.spa_outlined;
      color = AppColors.dustyRose;
    } else {
      title = 'Sealed';
      text =
      'Your answer is sealed. ${widget.name} will see the result once they answer too.';
      icon = Icons.lock_rounded;
      color = AppColors.gold;
    }

    return [
      _Notice(icon: icon, color: color, title: title, text: text),
      const SizedBox(height: 12),
      RishtaButton(
        label: 'Change my answer',
        style: RishtaButtonStyle.outlineDark,
        height: 48,
        width: double.infinity,
        onPressed: () => _startEdit(info),
      ),
      if (out == 'not_comfortable') ...[
        const SizedBox(height: 10),
        RishtaButton(
          label: 'Close respectfully',
          loading: _busy,
          height: 48,
          width: double.infinity,
          onPressed: _confirmClose,
        ),
      ],
    ];
  }

  Widget _stageLink(JourneyStage s) {
    TextStyle linkStyle() => AppText.body(13.5,
        color: AppColors.burgundy, weight: FontWeight.w800);

    if (s.no == 1) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => widget.onGo(2),
          icon: const Icon(Icons.chat_bubble_outline_rounded,
              size: 16, color: AppColors.burgundy),
          label: Text('Keep talking in chat', style: linkStyle()),
        ),
      );
    }
    if (s.no == 2) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => widget.onGo(1),
          icon: const Icon(Icons.forum_outlined,
              size: 16, color: AppColors.burgundy),
          label: Text('Go to the Q&A round', style: linkStyle()),
        ),
      );
    }
    if (s.no == 3) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => Navigator.of(context).push(
            rishtaRoute(CallScheduleScreen(
                matchId: widget.matchId, name: widget.name)),
          ),
          icon: const Icon(Icons.videocam_outlined,
              size: 16, color: AppColors.burgundy),
          label: Text('Plan your video call', style: linkStyle()),
        ),
      );
    }
    if (s.no == 4) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => Navigator.of(context).push(
            rishtaRoute(FamilyScreen(
                matchId: widget.matchId, name: widget.name)),
          ),
          icon: const Icon(Icons.family_restroom_rounded,
              size: 16, color: AppColors.burgundy),
          label: Text('Share with your family', style: linkStyle()),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  // ───────────── closed / completed ─────────────

  Widget _closedCard(JourneyInfo info) {
    final mine = info.closedByMe;
    final note = (info.closureNote ?? '').trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.blush.withAlpha(170),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.dustyRose.withAlpha(120)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.spa_outlined,
                  size: 22, color: AppColors.burgundy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  mine
                      ? 'You closed this path'
                      : '${widget.name} has closed this path',
                  style: AppText.display(28),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            mine
                ? 'This conversation is now closed for both of you. Your note was shared kindly.'
                : 'People close paths for many personal reasons, and it says little about your worth. Take a moment for yourself.',
            style: AppText.body(13.5, height: 1.45),
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(210),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mine ? 'Your note' : '${widget.name}\'s note',
                      style: AppText.body(11.5,
                          weight: FontWeight.w800,
                          color: AppColors.dustyRose)),
                  const SizedBox(height: 4),
                  Text(note,
                      style: AppText.display(21,
                          weight: FontWeight.w500,
                          style: FontStyle.italic,
                          color: AppColors.charcoal,
                          height: 1.2)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          RishtaButton(
            label: 'Back to matches',
            style: RishtaButtonStyle.outlineDark,
            height: 48,
            width: double.infinity,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _completedCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.burgundy, AppColors.burgundyDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          const RingsEmblem(size: 90, onDark: true),
          const SizedBox(height: 14),
          Text('You decided together',
              textAlign: TextAlign.center,
              style: AppText.display(32, color: AppColors.ivory)),
          const SizedBox(height: 8),
          Text(
            'You both said ready at every step. What comes next is yours to plan, with your families.',
            textAlign: TextAlign.center,
            style: AppText.body(13.5,
                color: AppColors.ivory.withAlpha(215)),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── pieces ─────────────────────────

class _Node extends StatefulWidget {
  const _Node({required this.done, required this.current, required this.icon});
  final bool done;
  final bool current;
  final IconData icon;

  @override
  State<_Node> createState() => _NodeState();
}

class _NodeState extends State<_Node> with SingleTickerProviderStateMixin {
  late final AnimationController _p = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void initState() {
    super.initState();
    if (widget.current) _p.repeat();
  }

  @override
  void didUpdateWidget(covariant _Node old) {
    super.didUpdateWidget(old);
    if (widget.current && !_p.isAnimating) {
      _p.repeat();
    } else if (!widget.current && _p.isAnimating) {
      _p.stop();
    }
  }

  @override
  void dispose() {
    _p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BoxDecoration deco;
    final Color iconColor;
    if (widget.done) {
      deco = const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [Color(0xFFE6CE96), AppColors.gold]),
      );
      iconColor = AppColors.burgundyDeep;
    } else if (widget.current) {
      deco = BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
            colors: [AppColors.burgundy, AppColors.burgundyDeep]),
        border: Border.all(color: AppColors.gold, width: 2),
      );
      iconColor = AppColors.goldLight;
    } else {
      deco = BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: AppColors.blush, width: 1.6),
      );
      iconColor = AppColors.dustyRose.withAlpha(150);
    }

    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (widget.current)
            AnimatedBuilder(
              animation: _p,
              builder: (context, _) {
                final t = _p.value;
                return Container(
                  width: 40 + 34 * t,
                  height: 40 + 34 * t,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.gold.withAlpha((110 * (1 - t)).toInt()),
                  ),
                );
              },
            ),
          Container(
            width: 40,
            height: 40,
            decoration: deco,
            child: Icon(widget.done ? Icons.check_rounded : widget.icon,
                size: 19, color: iconColor),
          ),
        ],
      ),
    );
  }
}

class _Thread extends StatelessWidget {
  const _Thread({required this.filled});
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.blush,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
        Positioned.fill(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: filled ? 1 : 0),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeInOutCubic,
            builder: (context, v, _) => Align(
              alignment: Alignment.topCenter,
              child: FractionallySizedBox(
                heightFactor: v,
                widthFactor: 1,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFE6CE96), AppColors.gold],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.option,
    required this.sub,
    required this.selected,
    required this.onTap,
  });
  final ReadyOption option;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
              colors: [AppColors.burgundy, AppColors.burgundyDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight)
              : null,
          color: selected ? null : Colors.white.withAlpha(205),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? AppColors.gold : AppColors.blush, width: 1.3),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? AppColors.gold.withAlpha(60)
                    : AppColors.blush.withAlpha(170),
              ),
              child: Icon(option.icon,
                  size: 19,
                  color: selected ? AppColors.goldLight : AppColors.burgundy),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(option.label,
                      style: AppText.body(15,
                          weight: FontWeight.w800,
                          color: selected
                              ? AppColors.ivory
                              : AppColors.charcoal)),
                  const SizedBox(height: 2),
                  Text(sub,
                      style: AppText.body(12.5,
                          height: 1.35,
                          color: selected
                              ? AppColors.ivory.withAlpha(205)
                              : AppColors.charcoal.withAlpha(165))),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.gold : Colors.transparent,
                border: Border.all(
                  color: selected
                      ? AppColors.gold
                      : AppColors.dustyRose.withAlpha(150),
                  width: 2,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check_rounded,
                  size: 14, color: AppColors.burgundyDeep)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
              colors: [AppColors.burgundy, AppColors.burgundyDeep])
              : null,
          color: selected ? null : Colors.white.withAlpha(200),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: selected ? AppColors.gold : AppColors.blush, width: 1.3),
        ),
        child: Text(label,
            style: AppText.body(13,
                weight: FontWeight.w700,
                color: selected ? AppColors.ivory : AppColors.charcoal)),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withAlpha(110)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppText.body(14,
                        weight: FontWeight.w800, color: AppColors.burgundy)),
                const SizedBox(height: 3),
                Text(text, style: AppText.body(12.5, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CloseSheet extends StatefulWidget {
  const _CloseSheet({required this.name});
  final String name;

  @override
  State<_CloseSheet> createState() => _CloseSheetState();
}

class _CloseSheetState extends State<_CloseSheet> {
  String? _sel;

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
              Text('Close this path kindly', style: AppText.display(32)),
              const SizedBox(height: 6),
              Text(
                'This ends your conversation with ${widget.name}, and neither of you can write here afterwards. You can leave a short, kind note. They will see it.',
                style: AppText.body(13.5,
                    color: AppColors.charcoal.withAlpha(175)),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final n in closureNotes)
                    _Chip(
                      label: n,
                      selected: _sel == n,
                      onTap: () => setState(() => _sel = _sel == n ? null : n),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              RishtaButton(
                label: 'Close respectfully',
                width: double.infinity,
                onPressed: () =>
                    Navigator.of(context).pop(_CloseResult(_sel)),
              ),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('Keep going',
                      style: AppText.body(14,
                          color: AppColors.dustyRose,
                          weight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}