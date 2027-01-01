import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../services/call_service.dart';
import '../services/space_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_background.dart';
import '../widgets/motion.dart';
import '../widgets/rishta_button.dart';
import '../widgets/rishta_field.dart';
import '../widgets/snack.dart';
import 'call_room_screen.dart';

const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _mo = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct',
  'Nov', 'Dec'
];

String _time(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour >= 12 ? 'pm' : 'am'}';
}

String _day(DateTime d) {
  final now = DateTime.now();
  final a = DateTime.utc(now.year, now.month, now.day);
  final b = DateTime.utc(d.year, d.month, d.day);
  final diff = b.difference(a).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  return '${_wd[d.weekday - 1]}, ${d.day} ${_mo[d.month - 1]}';
}

String _full(DateTime d) => '${_day(d)} at ${_time(d)}';

String _until(DateTime t) {
  final diff = t.difference(DateTime.now());
  if (diff.inMinutes <= 0) return 'starting now';
  if (diff.inMinutes < 60) return 'in ${diff.inMinutes} min';
  if (diff.inHours < 24) {
    final m = diff.inMinutes % 60;
    return m == 0 ? 'in ${diff.inHours} h' : 'in ${diff.inHours} h $m min';
  }
  final d = diff.inDays;
  return d == 1 ? 'in 1 day' : 'in $d days';
}

enum _Phase { upcoming, live, done }

_Phase _phase(DateTime start) {
  final now = DateTime.now();
  if (now.isBefore(start.subtract(const Duration(minutes: 10)))) {
    return _Phase.upcoming;
  }
  if (now.isBefore(start.add(const Duration(minutes: 60)))) {
    return _Phase.live;
  }
  return _Phase.done;
}

class CallScheduleScreen extends StatefulWidget {
  const CallScheduleScreen(
      {super.key, required this.matchId, required this.name});
  final String matchId;
  final String name;

  @override
  State<CallScheduleScreen> createState() => _CallScheduleScreenState();
}

class _CallScheduleScreenState extends State<CallScheduleScreen> {
  final _svc = CallService();
  final _note = TextEditingController();
  final List<DateTime> _picked = [];

  List<CallInfo> _calls = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _load();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted) return;
      setState(() {});
      _load(quiet: true);
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final l = await _svc.list(widget.matchId);
      if (!mounted) return;
      setState(() {
        _calls = l;
        _error = null;
      });
    } catch (e) {
      if (mounted && !quiet) setState(() => _error = SpaceService.friendly(e));
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  CallInfo? get _active {
    for (final c in _calls) {
      if (c.status == 'proposed' || c.status == 'confirmed') return c;
    }
    return null;
  }

  CallInfo? get _latest => _calls.isEmpty ? null : _calls.first;

  Future<void> _run(Future<void> Function() job, String okMsg) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
      await _load(quiet: true);
      if (mounted) showRishtaSnack(context, okMsg);
    } catch (e) {
      if (mounted) {
        showRishtaSnack(context, SpaceService.friendly(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String text, String yes) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.ivory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Text(title, style: AppText.display(26)),
        content: Text(text, style: AppText.body(14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Not yet',
                style: AppText.body(14,
                    color: AppColors.dustyRose, weight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(yes,
                style: AppText.body(14,
                    color: AppColors.burgundy, weight: FontWeight.w800)),
          ),
        ],
      ),
    );
    return r == true;
  }

  Widget _themed(BuildContext ctx, Widget? child) => Theme(
    data: Theme.of(ctx).copyWith(
      colorScheme: Theme.of(ctx).colorScheme.copyWith(
        primary: AppColors.burgundy,
        onPrimary: Colors.white,
        surface: AppColors.ivory,
        onSurface: AppColors.charcoal,
      ),
    ),
    child: child ?? const SizedBox.shrink(),
  );

  Future<void> _addSlot() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 14)),
      builder: _themed,
    );
    if (date == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(minutes: 5))),
      builder: _themed,
    );
    if (t == null || !mounted) return;

    final dt = DateTime(date.year, date.month, date.day, t.hour, t.minute);
    if (_picked.any((p) => p == dt)) {
      showRishtaSnack(context, 'You already added that time.', error: true);
      return;
    }
    setState(() {
      _picked.add(dt);
      _picked.sort();
    });
  }

  Future<void> _send() async {
    if (_picked.isEmpty) return;
    final slots = List<DateTime>.from(_picked);
    await _run(() async {
      await _svc.propose(widget.matchId, slots, note: _note.text.trim());
      if (mounted) {
        setState(() {
          _picked.clear();
          _note.clear();
        });
      }
    }, 'Times sent. ${widget.name} picks one. No back and forth.');
  }

  Future<void> _accept(CallInfo c, DateTime slot) async {
    final ok = await _confirm('Confirm this time?',
        '${_full(slot)}, for a short first call.', 'Confirm');
    if (!ok) return;
    await _run(() => _svc.respond(c.id, 'accept', slot: slot),
        'Call confirmed for ${_full(slot)}.');
  }

  Future<void> _decline(CallInfo c) async {
    final ok = await _confirm(
        'None of these work?',
        '${widget.name} will be asked for new times. Nothing is closed.',
        'Ask for new times');
    if (!ok) return;
    await _run(() => _svc.respond(c.id, 'decline'),
        'Let ${widget.name} know. They can suggest new times.');
  }

  Future<void> _cancel(CallInfo c, {required bool confirmed}) async {
    final ok = await _confirm(
      confirmed ? 'Cancel this call?' : 'Withdraw your times?',
      confirmed
          ? '${widget.name} will be told it cannot happen at this time. You can plan another.'
          : 'You can send new times afterwards.',
      confirmed ? 'Cancel call' : 'Withdraw',
    );
    if (!ok) return;
    await _run(() => _svc.respond(c.id, 'cancel'),
        confirmed ? 'Call cancelled.' : 'Times withdrawn.');
  }

  void _join(CallInfo c) {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    Navigator.of(context).push(
      rishtaRoute(CallRoomScreen(
        callId: c.id,
        userId: uid,
        userName: AuthService().firstName,
        peerName: widget.name,
      )),
    );
  }

  // ───────────── build ─────────────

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
                  ],
                ),
              ),
              Expanded(child: _body()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.gold));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Could not load', style: AppText.display(32)),
              const SizedBox(height: 8),
              Text(_error!,
                  textAlign: TextAlign.center, style: AppText.body(14.5)),
              const SizedBox(height: 20),
              RishtaButton(
                  label: 'Try again',
                  width: 180,
                  height: 50,
                  onPressed: _load),
            ],
          ),
        ),
      );
    }

    final a = _active;
    final latest = _latest;
    final Widget main;
    if (a == null) {
      main = latest?.status == 'completed' ? _doneCard() : _composer(latest);
    } else if (a.status == 'confirmed') {
      final start = a.startAt ?? DateTime.now();
      final ph = _phase(start);
      main = ph == _Phase.done ? _doneCard() : _confirmedCard(a, start, ph);
    } else if (a.proposerIsMe) {
      main = _waitingCard(a);
    } else {
      main = _pickCard(a);
    }

    return RefreshIndicator(
      color: AppColors.burgundy,
      onRefresh: () => _load(quiet: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 40),
        children: [
          Reveal(
            delay: const Duration(milliseconds: 40),
            child: Text('Your video call', style: AppText.display(40)),
          ),
          const SizedBox(height: 6),
          Reveal(
            delay: const Duration(milliseconds: 140),
            child: Text(
              'A short first call, about 20 minutes. Times are shown in your phone\'s local time.',
              style:
              AppText.body(13.5, color: AppColors.charcoal.withAlpha(175)),
            ),
          ),
          const SizedBox(height: 18),
          Reveal(delay: const Duration(milliseconds: 240), child: main),
          const SizedBox(height: 16),
          const Reveal(
            delay: Duration(milliseconds: 340),
            child: _TipsCard(),
          ),
        ],
      ),
    );
  }

  // ───────────── states ─────────────

  Widget _composer(CallInfo? latest) {
    final notice = switch (latest?.status) {
      'declined' => latest!.proposerIsMe
          ? '${widget.name} could not make those times. Suggest a few new ones.'
          : 'You asked for new times. Suggest a few that suit you.',
      'cancelled' =>
      'The last plan was cancelled. No problem, suggest new times.',
      _ => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (notice != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _Banner(
                icon: Icons.refresh_rounded,
                color: AppColors.dustyRose,
                text: notice),
          ),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Suggest up to three times', style: AppText.display(26)),
              const SizedBox(height: 4),
              Text(
                '${widget.name} picks one with a single tap. No back and forth.',
                style: AppText.body(13,
                    color: AppColors.charcoal.withAlpha(175)),
              ),
              const SizedBox(height: 16),
              for (final t in _picked)
                _SlotTile(
                  time: t,
                  onRemove: () => setState(() => _picked.remove(t)),
                ),
              if (_picked.length < 3)
                RishtaButton(
                  label: _picked.isEmpty ? 'Add a time' : 'Add another time',
                  icon: Icons.add_rounded,
                  style: RishtaButtonStyle.outlineDark,
                  height: 50,
                  width: double.infinity,
                  onPressed: _addSlot,
                ),
              const SizedBox(height: 16),
              RishtaField(
                controller: _note,
                label: 'A short note (optional)',
                icon: Icons.edit_note_rounded,
                maxLines: 2,
                maxLength: 140,
                keyboardType: TextInputType.multiline,
              ),
              const SizedBox(height: 8),
              RishtaButton(
                label: 'Send times',
                loading: _busy,
                width: double.infinity,
                onPressed: _picked.isEmpty ? null : _send,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _waitingCard(CallInfo a) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Pill(
              icon: Icons.hourglass_top_rounded,
              color: AppColors.gold,
              text: 'Waiting for ${widget.name} to pick'),
          const SizedBox(height: 14),
          Text('Your suggested times', style: AppText.display(26)),
          const SizedBox(height: 12),
          for (final t in a.slots)
            _SlotTile(time: t, passed: t.isBefore(DateTime.now())),
          if ((a.note ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Your note: ${a.note}',
                style: AppText.body(12.5,
                    color: AppColors.charcoal.withAlpha(165))),
          ],
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _busy ? null : () => _cancel(a, confirmed: false),
              child: Text('Withdraw these times',
                  style: AppText.body(13.5,
                      color: AppColors.dustyRose, weight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pickCard(CallInfo a) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Pill(
              icon: Icons.mark_email_unread_outlined,
              color: AppColors.burgundy,
              text: '${widget.name} suggested times'),
          const SizedBox(height: 14),
          Text('Pick one that suits you', style: AppText.display(26)),
          const SizedBox(height: 12),
          for (final t in a.slots)
            _SlotTile(
              time: t,
              passed: t.isBefore(DateTime.now()),
              onPick: (_busy || t.isBefore(DateTime.now()))
                  ? null
                  : () => _accept(a, t),
            ),
          if ((a.note ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('${widget.name}: ${a.note}',
                style: AppText.display(20,
                    weight: FontWeight.w500,
                    style: FontStyle.italic,
                    color: AppColors.charcoal,
                    height: 1.2)),
          ],
          const SizedBox(height: 14),
          RishtaButton(
            label: 'None of these work',
            style: RishtaButtonStyle.outlineDark,
            height: 50,
            width: double.infinity,
            onPressed: _busy ? null : () => _decline(a),
          ),
        ],
      ),
    );
  }

  Widget _confirmedCard(CallInfo a, DateTime start, _Phase ph) {
    final live = ph == _Phase.live;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.burgundy, AppColors.burgundyDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.gold.withAlpha(150)),
        boxShadow: [
          BoxShadow(
            color: AppColors.burgundy.withAlpha(90),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_available_rounded,
                  size: 20, color: AppColors.gold),
              const SizedBox(width: 8),
              Text('Call confirmed',
                  style: AppText.body(13,
                      weight: FontWeight.w800, color: AppColors.goldLight)),
            ],
          ),
          const SizedBox(height: 12),
          Text(_day(start),
              style: AppText.display(40, color: AppColors.ivory)),
          Text(_time(start),
              style: AppText.display(30,
                  weight: FontWeight.w500, color: AppColors.goldLight)),
          const SizedBox(height: 10),
          Text('With ${widget.name}  ·  ${_until(start)}',
              style: AppText.body(13.5,
                  weight: FontWeight.w700,
                  color: AppColors.ivory.withAlpha(220))),
          const SizedBox(height: 20),
          RishtaButton(
            label: 'Join call',
            icon: Icons.videocam_rounded,
            style: RishtaButtonStyle.gold,
            width: double.infinity,
            onPressed: () => _join(a),
          ),
          if (!live) ...[
            const SizedBox(height: 8),
            Text('The join button appears 10 minutes before the call.',
                style: AppText.body(12,
                    color: AppColors.ivory.withAlpha(170))),
          ],
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: _busy ? null : () => _cancel(a, confirmed: true),
              child: Text('I cannot make it',
                  style: AppText.body(13.5,
                      weight: FontWeight.w800,
                      color: AppColors.ivory.withAlpha(200))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _doneCard() {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Pill(
              icon: Icons.check_circle_outline_rounded,
              color: AppColors.gold,
              text: 'Your call has taken place'),
          const SizedBox(height: 14),
          Text('Back to your path', style: AppText.display(28)),
          const SizedBox(height: 6),
          Text(
            'Go back and answer the next question: are you ready to involve your families? Take a moment first if you need it.',
            style: AppText.body(13.5, height: 1.45),
          ),
          const SizedBox(height: 16),
          RishtaButton(
            label: 'Back to your path',
            width: double.infinity,
            height: 50,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── pieces ─────────────────────────

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(195),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.blush, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.burgundy.withAlpha(22),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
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
            child: Text(text,
                style: AppText.body(12.5,
                    weight: FontWeight.w800, color: color)),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.blush.withAlpha(150),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withAlpha(110)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style:
                AppText.body(12.5, weight: FontWeight.w700, height: 1.35)),
          ),
        ],
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.time,
    this.onRemove,
    this.onPick,
    this.passed = false,
  });
  final DateTime time;
  final VoidCallback? onRemove;
  final VoidCallback? onPick;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    final pickable = onPick != null;
    return Opacity(
      opacity: passed ? 0.5 : 1,
      child: GestureDetector(
        onTap: onPick == null
            ? null
            : () {
          HapticFeedback.selectionClick();
          onPick!();
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(215),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: pickable ? AppColors.gold : AppColors.blush,
              width: 1.3,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: AppColors.blush),
                child: const Icon(Icons.event_rounded,
                    size: 21, color: AppColors.burgundy),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_day(time), style: AppText.display(24, height: 1.1)),
                    Text(_time(time),
                        style: AppText.body(13.5, weight: FontWeight.w700)),
                  ],
                ),
              ),
              if (passed)
                Text('Passed',
                    style: AppText.body(12,
                        weight: FontWeight.w800, color: AppColors.dustyRose))
              else if (pickable)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFFE6CE96), AppColors.gold]),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text('Pick',
                      style: AppText.body(13,
                          weight: FontWeight.w800,
                          color: AppColors.burgundyDeep)),
                ),
              if (onRemove != null)
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded,
                      size: 20, color: AppColors.dustyRose),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipsCard extends StatelessWidget {
  const _TipsCard();

  static const _tips = <(IconData, String)>[
    (Icons.light_mode_outlined, 'Find a quiet, well-lit spot.'),
    (Icons.timer_outlined,
    'Keep it light. Twenty minutes is plenty for a first call.'),
    (Icons.logout_rounded, 'Either of you can end the call, with no explanation.'),
    (Icons.style_outlined,
    'Keep a conversation card ready in case it goes quiet.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.blush.withAlpha(150),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.gold.withAlpha(90)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Before you call', style: AppText.display(24)),
          const SizedBox(height: 10),
          for (final t in _tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(t.$1, size: 17, color: AppColors.burgundy),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(t.$2, style: AppText.body(12.5, height: 1.4)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}