import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/qa_data.dart';
import '../services/journey_service.dart';
import '../services/match_service.dart';
import '../services/space_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_background.dart';
import '../widgets/match_avatar.dart';
import '../widgets/motion.dart';
import '../widgets/rishta_button.dart';
import '../widgets/rishta_field.dart';
import '../widgets/safety_sheet.dart';
import '../widgets/segments.dart';
import '../widgets/snack.dart';
import 'call_schedule_screen.dart';
import 'family_screen.dart';
import 'journey_view.dart';

class MatchSpaceScreen extends StatefulWidget {
  const MatchSpaceScreen({
    super.key,
    required this.person,
    this.startOnChat = false,
  });
  final MatchedPerson person;
  final bool startOnChat;

  @override
  State<MatchSpaceScreen> createState() => _MatchSpaceScreenState();
}

class _MatchSpaceScreenState extends State<MatchSpaceScreen> {
  final _svc = SpaceService();
  final _composer = TextEditingController();
  final _focus = FocusNode();

  final _journeySvc = JourneyService();
  JourneyInfo? _journey;
  String? _journeyError;

  late int _seg = widget.startOnChat ? 2 : 0;
  List<QaRow> _qa = const [];
  bool _qaLoading = true;
  String? _qaError;
  Timer? _poll;
  late Stream<List<ChatMessage>> _stream =
  _svc.messages(widget.person.matchId);
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadJourney();
    _loadQa();
    _poll = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      if (_seg == 0) _loadJourney(quiet: true);
      if (_seg == 1) _loadQa(quiet: true);
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _composer.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _loadJourney({bool quiet = false}) async {
    try {
      final j = await _journeySvc.get(widget.person.matchId);
      if (!mounted) return;
      setState(() {
        _journey = j;
        _journeyError = null;
      });
    } catch (e) {
      if (mounted && !quiet) {
        setState(() => _journeyError = SpaceService.friendly(e));
      }
    }
  }

  Widget _qaLocked() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 60),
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
              child: const Icon(Icons.lock_outline_rounded,
                  size: 34, color: AppColors.burgundyDeep),
            ),
            const SizedBox(height: 20),
            Text('Q&A opens after the Intro',
                textAlign: TextAlign.center, style: AppText.display(32)),
            const SizedBox(height: 8),
            Text(
              'Get to know each other in chat first. When you are both ready to go deeper, the guided questions open.',
              textAlign: TextAlign.center,
              style: AppText.body(14.5,
                  color: AppColors.charcoal.withAlpha(175)),
            ),
            const SizedBox(height: 22),
            RishtaButton(
              label: 'See your path',
              width: 200,
              height: 50,
              onPressed: () => setState(() => _seg = 0),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadQa({bool quiet = false}) async {
    if (!quiet && mounted) {
      setState(() {
        _qaLoading = true;
        _qaError = null;
      });
    }
    try {
      final rows = await _svc.qa(widget.person.matchId);
      if (!mounted) return;
      setState(() {
        _qa = rows;
        _qaError = null;
      });
    } catch (e) {
      if (mounted && !quiet) setState(() => _qaError = SpaceService.friendly(e));
    } finally {
      if (mounted && _qaLoading) setState(() => _qaLoading = false);
    }
  }

  Future<void> _openWriter(QaRound round) async {
    final mine = <int, String>{
      for (final r in _qa)
        if (r.mine != null) r.questionId: r.mine!,
    };
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.ivory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => _AnswerSheet(
        round: round,
        matchId: widget.person.matchId,
        name: widget.person.firstName,
        existing: mine,
        svc: _svc,
      ),
    );
    if (saved == true && mounted) {
      await _loadQa(quiet: true);
      if (!mounted) return;
      final revealed = _qa.any((r) => r.roundNo == round.no && r.revealed);
      showRishtaSnack(
        context,
        revealed
            ? 'Both of you sealed round ${round.no}. Opened together.'
            : 'Sealed. ${widget.person.firstName} will see yours when they finish theirs.',
      );
    }
  }

  void _talk(String text) {
    setState(() => _seg = 2);
    _composer.text = text;
    _composer.selection = TextSelection.collapsed(offset: text.length);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  Future<bool> _send(String body, {String kind = 'text'}) async {
    final t = body.trim();
    if (t.isEmpty || _sending) return false;
    setState(() => _sending = true);
    try {
      await _svc.send(widget.person.matchId, t, kind: kind);
      HapticFeedback.lightImpact();
      if (mounted) {
        setState(() => _stream = _svc.messages(widget.person.matchId));
      }
      return true;
    } catch (e) {
      if (mounted) {
        showRishtaSnack(context, SpaceService.friendly(e), error: true);
      }
      return false;
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.person;
    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 6),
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
                    const SizedBox(width: 12),
                    MatchAvatar(photoPath: p.photoPath, size: 48),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${p.firstName}, ${p.age}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.display(28)),
                          Text('Matched  ·  ${p.score}% fit',
                              style: AppText.body(12.5,
                                  color: AppColors.charcoal.withAlpha(165))),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).push(
                        rishtaRoute(FamilyScreen(
                            matchId: p.matchId, name: p.firstName)),
                      ),
                      icon: const Icon(Icons.family_restroom_rounded,
                          color: AppColors.burgundy),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).push(
                        rishtaRoute(CallScheduleScreen(
                            matchId: p.matchId, name: p.firstName)),
                      ),
                      icon: const Icon(Icons.videocam_rounded,
                          color: AppColors.burgundy),
                    ),
                    IconButton(
                      onPressed: () async {
                        final changed = await showSafetySheet(
                          context,
                          targetId: p.otherId,
                          name: p.firstName,
                        );
                        if (changed == true && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                      icon: const Icon(Icons.more_horiz_rounded,
                          color: AppColors.burgundy),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                child: RishtaSegments(
                  index: _seg,
                  labels: const ['Journey', 'Q&A', 'Chat'],
                  onTap: (i) {
                    setState(() => _seg = i);
                    if (i == 0) _loadJourney(quiet: true);
                  },
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _seg,
                  children: [
                    JourneyView(
                      matchId: p.matchId,
                      name: p.firstName,
                      info: _journey,
                      error: _journeyError,
                      onRefresh: () => _loadJourney(),
                      onGo: (i) => setState(() => _seg = i),
                    ),
                    _qaView(),
                    _ChatView(
                      closed: _journey?.status == 'closed',
                      stream: _stream,
                      myId: _svc.myId,
                      name: p.firstName,
                      matchId: p.matchId,
                      composer: _composer,
                      focus: _focus,
                      sending: _sending,
                      onSend: () async {
                        final ok = await _send(_composer.text);
                        if (ok) _composer.clear();
                      },
                      onPause: (t) async {
                        await _send(t, kind: 'pause');
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _qaView() {
    final j = _journey;
    if (j != null && j.status == 'active' && j.stage < 2) {
      return _qaLocked();
    }
    if (_qaLoading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.gold));
    }
    if (_qaError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Could not load', style: AppText.display(32)),
              const SizedBox(height: 8),
              Text(_qaError!,
                  textAlign: TextAlign.center, style: AppText.body(14.5)),
              const SizedBox(height: 20),
              RishtaButton(
                  label: 'Try again',
                  width: 180,
                  height: 50,
                  onPressed: _loadQa),
            ],
          ),
        ),
      );
    }
    final name = widget.person.firstName;
    return RefreshIndicator(
      color: AppColors.burgundy,
      onRefresh: () => _loadQa(quiet: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 40),
        children: [
          Reveal(
            delay: const Duration(milliseconds: 40),
            child: Text('Answer first, then read', style: AppText.display(36)),
          ),
          const SizedBox(height: 6),
          Reveal(
            delay: const Duration(milliseconds: 140),
            child: Text(
              'Each round has three questions. Your answers stay sealed until you both finish, so neither of you copies or holds back.',
              style: AppText.body(13.5,
                  color: AppColors.charcoal.withAlpha(175)),
            ),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < qaRounds.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Reveal(
                delay: Duration(milliseconds: 220 + i * 110),
                child: _RoundCard(
                  round: qaRounds[i],
                  rows: _qa
                      .where((x) => x.roundNo == qaRounds[i].no)
                      .toList(),
                  name: name,
                  onWrite: () => _openWriter(qaRounds[i]),
                  onTalk: _talk,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────── Q&A ─────────────────────────

class _RoundCard extends StatefulWidget {
  const _RoundCard({
    required this.round,
    required this.rows,
    required this.name,
    required this.onWrite,
    required this.onTalk,
  });
  final QaRound round;
  final List<QaRow> rows;
  final String name;
  final VoidCallback onWrite;
  final ValueChanged<String> onTalk;

  @override
  State<_RoundCard> createState() => _RoundCardState();
}

class _RoundCardState extends State<_RoundCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final r = widget.round;
    final rows = widget.rows;
    final has = rows.isNotEmpty;
    final open = has && rows.first.roundOpen;
    final myDone = has && rows.first.myDone;
    final partnerDone = has && rows.first.partnerDone;
    final revealed = has && rows.first.revealed;
    final started = rows.any((x) => x.mine != null);

    String status;
    IconData icon;
    Color color;
    if (!open) {
      status = 'Locked';
      icon = Icons.lock_outline_rounded;
      color = AppColors.dustyRose;
    } else if (revealed) {
      status = 'Opened together';
      icon = Icons.auto_awesome;
      color = AppColors.gold;
    } else if (myDone) {
      status = 'Sealed. Waiting for ${widget.name}';
      icon = Icons.hourglass_top_rounded;
      color = AppColors.gold;
    } else if (partnerDone) {
      status = '${widget.name} has sealed theirs';
      icon = Icons.mark_email_unread_outlined;
      color = AppColors.burgundy;
    } else {
      status = 'Your turn';
      icon = Icons.edit_outlined;
      color = AppColors.burgundy;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(195),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
            color: revealed ? AppColors.gold : AppColors.blush, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: AppColors.burgundy.withAlpha(20),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: revealed
                ? () => setState(() => _expanded = !_expanded)
                : null,
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: open ? AppColors.burgundy : AppColors.blush,
                  ),
                  child: Center(
                    child: Text('${r.no}',
                        style: AppText.body(15,
                            weight: FontWeight.w800,
                            color: open
                                ? AppColors.goldLight
                                : AppColors.dustyRose)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(r.title, style: AppText.display(26))),
                if (revealed)
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: const Icon(Icons.keyboard_arrow_down_rounded,
                        color: AppColors.burgundy),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(status,
                      style: AppText.body(12.5,
                          weight: FontWeight.w800, color: color)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!open)
            Text(
              r.no == 1
                  ? 'Loading.'
                  : 'Opens once both of you have opened round ${r.no - 1}.',
              style: AppText.body(13,
                  color: AppColors.charcoal.withAlpha(165)),
            )
          else if (revealed)
            AnimatedSize(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? _pairs()
                  : const SizedBox(width: double.infinity),
            )
          else ...[
              Text(r.blurb,
                  style: AppText.body(13,
                      color: AppColors.charcoal.withAlpha(175))),
              const SizedBox(height: 14),
              RishtaButton(
                label: myDone
                    ? 'Edit my answers'
                    : (started ? 'Continue' : 'Answer 3 questions'),
                style: myDone
                    ? RishtaButtonStyle.outlineDark
                    : RishtaButtonStyle.burgundy,
                height: 50,
                width: double.infinity,
                onPressed: widget.onWrite,
              ),
            ],
        ],
      ),
    );
  }

  Widget _pairs() {
    final rows = widget.rows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final q in widget.round.questions) ...[
          Builder(builder: (context) {
            final row = rows.firstWhere((x) => x.questionId == q.id);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 6),
                Text(q.text, style: AppText.display(21, height: 1.15)),
                const SizedBox(height: 10),
                _AnswerBox(label: 'You', text: row.mine ?? '', mine: true),
                const SizedBox(height: 8),
                _AnswerBox(
                    label: widget.name, text: row.theirs ?? '', mine: false),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => widget.onTalk('About ${q.short}: '),
                    icon: const Icon(Icons.chat_bubble_outline_rounded,
                        size: 16, color: AppColors.burgundy),
                    label: Text('Talk about this',
                        style: AppText.body(13,
                            color: AppColors.burgundy,
                            weight: FontWeight.w800)),
                  ),
                ),
              ],
            );
          }),
        ],
      ],
    );
  }
}

class _AnswerBox extends StatelessWidget {
  const _AnswerBox(
      {required this.label, required this.text, required this.mine});
  final String label;
  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: mine ? AppColors.blush.withAlpha(150) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: mine ? AppColors.blush : AppColors.gold.withAlpha(140),
            width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: AppText.body(11.5,
                  weight: FontWeight.w800,
                  color: mine ? AppColors.dustyRose : AppColors.burgundy)),
          const SizedBox(height: 4),
          Text(text, style: AppText.body(14, height: 1.4)),
        ],
      ),
    );
  }
}

class _AnswerSheet extends StatefulWidget {
  const _AnswerSheet({
    required this.round,
    required this.matchId,
    required this.name,
    required this.existing,
    required this.svc,
  });
  final QaRound round;
  final String matchId;
  final String name;
  final Map<int, String> existing;
  final SpaceService svc;

  @override
  State<_AnswerSheet> createState() => _AnswerSheetState();
}

class _AnswerSheetState extends State<_AnswerSheet> {
  final _formKey = GlobalKey<FormState>();
  late final Map<int, TextEditingController> _c = {
    for (final q in widget.round.questions)
      q.id: TextEditingController(text: widget.existing[q.id] ?? ''),
  };
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.mediumImpact();
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      for (final q in widget.round.questions) {
        await widget.svc
            .saveAnswer(widget.matchId, q.id, _c[q.id]!.text.trim());
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = SpaceService.friendly(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.round;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Round ${r.no}: ${r.title}', style: AppText.display(30)),
              const SizedBox(height: 6),
              Text(
                'Your answers stay sealed until ${widget.name} finishes too. Be honest. There is no right answer.',
                style: AppText.body(13.5,
                    color: AppColors.charcoal.withAlpha(175)),
              ),
              const SizedBox(height: 20),
              for (final q in r.questions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(q.text, style: AppText.display(22, height: 1.15)),
                      const SizedBox(height: 10),
                      RishtaField(
                        controller: _c[q.id]!,
                        label: 'Your answer',
                        icon: Icons.edit_note_rounded,
                        maxLines: 4,
                        maxLength: 500,
                        keyboardType: TextInputType.multiline,
                        validator: (v) => (v == null || v.trim().length < 20)
                            ? 'Write at least 20 characters'
                            : null,
                      ),
                    ],
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_error!,
                      style: AppText.body(13,
                          color: AppColors.burgundy,
                          weight: FontWeight.w700)),
                ),
              RishtaButton(
                label: 'Seal my answers',
                loading: _saving,
                width: double.infinity,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Chat ─────────────────────────

String _clock(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour >= 12 ? 'pm' : 'am'}';
}

String _dayLabel(DateTime day) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  const mon = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct',
    'Nov', 'Dec'
  ];
  return '${day.day} ${mon[day.month - 1]}';
}

class _ChatView extends StatelessWidget {
  const _ChatView({
    required this.stream,
    required this.closed,
    required this.myId,
    required this.name,
    required this.matchId,
    required this.composer,
    required this.focus,
    required this.sending,
    required this.onSend,
    required this.onPause,
  });
  final Stream<List<ChatMessage>> stream;
  final bool closed;
  final String? myId;
  final String name;
  final String matchId;
  final TextEditingController composer;
  final FocusNode focus;
  final bool sending;
  final Future<void> Function() onSend;
  final Future<void> Function(String) onPause;

  void _fill(String text) {
    composer.text = text;
    composer.selection = TextSelection.collapsed(offset: text.length);
    focus.requestFocus();
  }

  Future<void> _openCards(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.ivory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Conversation cards', style: AppText.display(30)),
            const SizedBox(height: 6),
            Text('Pick one to start from. You can change the words.',
                style: AppText.body(13.5,
                    color: AppColors.charcoal.withAlpha(175))),
            const SizedBox(height: 14),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final c in conversationCards)
                    _CardTile(text: c, onTap: () => Navigator.pop(ctx, c)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null) _fill(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: StreamBuilder<List<ChatMessage>>(
            stream: stream,
            builder: (context, snap) {
              if (snap.hasError && !snap.hasData) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      'Could not load the conversation. Check your connection and reopen this screen.',
                      textAlign: TextAlign.center,
                      style: AppText.body(14.5),
                    ),
                  ),
                );
              }
              if (!snap.hasData) {
                return const Center(
                    child: CircularProgressIndicator(color: AppColors.gold));
              }
              final msgs = snap.data!;
              if (msgs.isEmpty) return _empty();
              return _list(msgs);
            },
          ),
        ),
        closed ? const _ClosedBar() : _composerBar(context),
      ],
    );
  }

  Widget _list(List<ChatMessage> msgs) {
    final items = <Widget>[];
    DateTime? last;
    for (final m in msgs) {
      final d = m.createdAt;
      final day = DateTime(d.year, d.month, d.day);
      if (last == null || day != last) {
        items.add(_DaySep(label: _dayLabel(day)));
        last = day;
      }
      items.add(_Bubble(message: m, mine: m.senderId == myId, name: name));
    }
    return ListView(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      children: [...items.reversed, const _InfoNote()],
    );
  }

  Widget _empty() {
    final seed = matchId.codeUnits.fold<int>(0, (a, b) => a + b);
    final n = conversationCards.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
      children: [
        const _InfoNote(),
        const SizedBox(height: 22),
        Text('Start with a question, not "hi"', style: AppText.display(32)),
        const SizedBox(height: 6),
        Text('Tap a card to begin, or write your own.',
            style: AppText.body(13.5,
                color: AppColors.charcoal.withAlpha(175))),
        const SizedBox(height: 14),
        for (var i = 0; i < 3; i++)
          _CardTile(
            text: conversationCards[(seed + i * 3) % n],
            onTap: () => _fill(conversationCards[(seed + i * 3) % n]),
          ),
      ],
    );
  }

  Widget _composerBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.ivory.withAlpha(235),
        border: Border(top: BorderSide(color: AppColors.blush, width: 1.2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final q in quietReplies)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: sending ? null : () => onPause(q),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withAlpha(35),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: AppColors.gold.withAlpha(140)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.schedule_rounded,
                                size: 14, color: AppColors.burgundy),
                            const SizedBox(width: 6),
                            Text(q,
                                style: AppText.body(12,
                                    weight: FontWeight.w700,
                                    color: AppColors.burgundy)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => _openCards(context),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.burgundy,
                    border: Border.all(color: AppColors.gold.withAlpha(150)),
                  ),
                  child: const Icon(Icons.style_outlined,
                      size: 21, color: AppColors.goldLight),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.blush, width: 1.2),
                  ),
                  child: TextField(
                    controller: composer,
                    focusNode: focus,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 600,
                    textCapitalization: TextCapitalization.sentences,
                    keyboardType: TextInputType.multiline,
                    cursorColor: AppColors.burgundy,
                    style: AppText.body(15, weight: FontWeight.w600),
                    decoration: InputDecoration(
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      counterText: '',
                      hintText: 'Write something real',
                      hintStyle: AppText.body(14.5,
                          color: AppColors.charcoal.withAlpha(120)),
                      contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: composer,
                builder: (context, v, _) {
                  final can = v.text.trim().isNotEmpty && !sending;
                  return GestureDetector(
                    onTap: can ? () => onSend() : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: can
                            ? const LinearGradient(
                            colors: [Color(0xFFE6CE96), AppColors.gold])
                            : null,
                        color: can ? null : AppColors.blush,
                      ),
                      child: sending
                          ? const Padding(
                        padding: EdgeInsets.all(13),
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppColors.burgundyDeep),
                      )
                          : Icon(Icons.arrow_upward_rounded,
                          size: 22,
                          color: can
                              ? AppColors.burgundyDeep
                              : AppColors.dustyRose),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoNote extends StatelessWidget {
  const _InfoNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.blush.withAlpha(150),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.spa_outlined, size: 18, color: AppColors.burgundy),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'No read receipts, no typing dots, no online status. Reply when you are ready. Phone numbers and links unlock at the family step.',
              style: AppText.body(12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardTile extends StatelessWidget {
  const _CardTile({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(210),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.gold.withAlpha(120), width: 1.2),
        ),
        child: Row(
          children: [
            const Icon(Icons.style_outlined, size: 20, color: AppColors.gold),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text,
                  style: AppText.display(20,
                      weight: FontWeight.w500, height: 1.15)),
            ),
          ],
        ),
      ),
    );
  }
}

class _DaySep extends StatelessWidget {
  const _DaySep({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Text(label,
            style: AppText.body(11.5,
                weight: FontWeight.w800, color: AppColors.dustyRose)),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(
      {required this.message, required this.mine, required this.name});
  final ChatMessage message;
  final bool mine;
  final String name;

  @override
  Widget build(BuildContext context) {
    if (message.kind == 'pause') {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.gold.withAlpha(35),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.gold.withAlpha(140)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.schedule_rounded,
                  size: 15, color: AppColors.burgundy),
              const SizedBox(width: 8),
              Flexible(
                child: Text('${mine ? 'You' : name}: ${message.body}',
                    style: AppText.body(12.5,
                        weight: FontWeight.w700, color: AppColors.burgundy)),
              ),
            ],
          ),
        ),
      );
    }

    final maxW = MediaQuery.of(context).size.width * 0.78;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxW),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          gradient: mine
              ? const LinearGradient(
            colors: [AppColors.burgundy, AppColors.burgundyDeep],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : null,
          color: mine ? null : Colors.white.withAlpha(235),
          border: mine ? null : Border.all(color: AppColors.blush, width: 1.2),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(mine ? 20 : 6),
            bottomRight: Radius.circular(mine ? 6 : 20),
          ),
        ),
        child: Column(
          crossAxisAlignment:
          mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(message.body,
                style: AppText.body(14.5,
                    height: 1.4,
                    color: mine ? AppColors.ivory : AppColors.charcoal)),
            const SizedBox(height: 4),
            Text(_clock(message.createdAt),
                style: AppText.body(10.5,
                    color: mine
                        ? AppColors.ivory.withAlpha(160)
                        : AppColors.charcoal.withAlpha(130))),
          ],
        ),
      ),
    );
  }
}

class _ClosedBar extends StatelessWidget {
  const _ClosedBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.blush.withAlpha(170),
        border: Border(top: BorderSide(color: AppColors.blush, width: 1.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.spa_outlined, size: 20, color: AppColors.burgundy),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'This path has been closed. The conversation is kept for reading only.',
              style: AppText.body(13, weight: FontWeight.w700, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}