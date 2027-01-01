import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/journey_data.dart';
import '../services/family_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_background.dart';
import '../widgets/motion.dart';
import '../widgets/rishta_button.dart';
import '../widgets/rishta_field.dart';
import '../widgets/segments.dart';
import '../widgets/snack.dart';

const _relations = ['Mother', 'Father', 'Sibling', 'Relative', 'Guardian'];

String _stanceLabel(String? s) => switch (s) {
  'comfortable' => 'Comfortable',
  'questions' => 'Have questions',
  'concerns' => 'Have concerns',
  _ => '',
};

IconData _stanceIcon(String? s) => switch (s) {
  'comfortable' => Icons.thumb_up_alt_outlined,
  'questions' => Icons.help_outline_rounded,
  _ => Icons.error_outline_rounded,
};

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key, this.matchId, this.name});

  /// Match se kholo to is match ko share karne ke toggles dikhte hain.
  final String? matchId;
  final String? name;

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  final _svc = FamilyService();
  final _code = TextEditingController();
  int _seg = 0;
  List<FamilyLink> _links = const [];
  List<ShareState> _shares = const [];
  List<GuardianRow> _cases = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _code.dispose();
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
      final l = await _svc.myFamily();
      final s = widget.matchId == null
          ? <ShareState>[]
          : await _svc.shareState(widget.matchId!);
      final c = await _svc.cases();
      if (!mounted) return;
      setState(() {
        _links = l;
        _shares = s;
        _cases = c;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = FamilyService.friendly(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() job, String ok) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
      await _load(quiet: true);
      if (mounted) showRishtaSnack(context, ok);
    } catch (e) {
      if (mounted) {
        showRishtaSnack(context, FamilyService.friendly(e), error: true);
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
            child: Text('Keep',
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

  Future<void> _invite() async {
    final rel = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.ivory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Who are you inviting?', style: AppText.display(30)),
              const SizedBox(height: 6),
              Text('They get a private code. They join with it, once.',
                  style: AppText.body(13.5,
                      color: AppColors.charcoal.withAlpha(175))),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final r in _relations)
                    _Chip(label: r, selected: false, onTap: () => Navigator.pop(ctx, r)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (rel == null) return;
    await _run(() async {
      await _svc.invite(rel);
    }, 'Invite ready. Copy the code and send it to them.');
  }

  Future<void> _revoke(FamilyLink l, {bool leave = false}) async {
    final ok = await _confirm(
      leave ? 'Leave this family link?' : 'Remove ${l.relation}?',
      leave
          ? 'You will no longer see what they share.'
          : 'They lose access straight away. You can invite them again later.',
      leave ? 'Leave' : 'Remove',
    );
    if (!ok) return;
    await _run(() => _svc.revoke(l.id), leave ? 'You left.' : 'Removed.');
  }

  Future<void> _join() async {
    final c = _code.text.trim();
    if (c.length < 6) {
      showRishtaSnack(context, 'Enter the 8 character code you were sent.',
          error: true);
      return;
    }
    await _run(() async {
      await _svc.redeem(c);
      _code.clear();
    }, 'Connected. You will see only what they choose to share.');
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
                          border: Border.all(color: AppColors.gold.withAlpha(150)),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            size: 16, color: AppColors.burgundy),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 4),
                child: RishtaSegments(
                  index: _seg,
                  labels: const ['My family', 'As guardian'],
                  onTap: (i) => setState(() => _seg = i),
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
      return const Center(child: CircularProgressIndicator(color: AppColors.gold));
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
              Text(_error!, textAlign: TextAlign.center, style: AppText.body(14.5)),
              const SizedBox(height: 20),
              RishtaButton(label: 'Try again', width: 180, height: 50, onPressed: _load),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.burgundy,
      onRefresh: () => _load(quiet: true),
      child: _seg == 0 ? _mine() : _guardian(),
    );
  }

  // ───────────── My family ─────────────

  Widget _mine() {
    final mid = widget.matchId;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 40),
      children: [
        Reveal(child: Text('Your family', style: AppText.display(38))),
        const SizedBox(height: 8),
        _Panel(
          tint: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.shield_outlined, size: 20, color: AppColors.burgundy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Family sees only what you share: first name, age, city, work, bio, fit score and journey stage. Never photos, chat or Q&A answers. Their feedback is for you alone, and the decision stays yours.',
                  style: AppText.body(12.5, height: 1.45),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (mid != null) ...[
          _sharePanel(mid),
          const SizedBox(height: 16),
        ],
        for (final l in _links) ...[
          _linkTile(l),
          const SizedBox(height: 10),
        ],
        if (_links.length < 3) ...[
          const SizedBox(height: 4),
          RishtaButton(
            label: _links.isEmpty ? 'Invite a family member' : 'Invite another',
            icon: Icons.add_rounded,
            width: double.infinity,
            onPressed: _busy ? null : _invite,
          ),
        ],
      ],
    );
  }

  Widget _sharePanel(String matchId) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Share ${widget.name ?? 'this match'}', style: AppText.display(26)),
          const SizedBox(height: 6),
          if (_shares.isEmpty)
            Text(
              'Once a family member joins with your code, you can choose to share this match with them here.',
              style: AppText.body(13, color: AppColors.charcoal.withAlpha(175)),
            ),
          for (final s in _shares) ...[
            Row(
              children: [
                const Icon(Icons.family_restroom_rounded,
                    size: 20, color: AppColors.burgundy),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.guardianName == null
                        ? s.relation
                        : '${s.relation} (${s.guardianName})',
                    style: AppText.body(14.5, weight: FontWeight.w800),
                  ),
                ),
                Switch(
                  value: s.shared,
                  onChanged: _busy
                      ? null
                      : (v) => _run(
                        () => _svc.setShare(s.linkId, matchId, v),
                    v ? 'Shared with your ${s.relation.toLowerCase()}.' : 'Stopped sharing.',
                  ),
                ),
              ],
            ),
            if (s.stance != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.blush.withAlpha(150),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(_stanceIcon(s.stance), size: 16, color: AppColors.burgundy),
                        const SizedBox(width: 6),
                        Text('${s.relation}: ${_stanceLabel(s.stance)}',
                            style: AppText.body(13,
                                weight: FontWeight.w800, color: AppColors.burgundy)),
                      ],
                    ),
                    if ((s.note ?? '').isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(s.note!,
                          style: AppText.display(19,
                              weight: FontWeight.w500,
                              style: FontStyle.italic,
                              color: AppColors.charcoal,
                              height: 1.2)),
                    ],
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _linkTile(FamilyLink l) {
    final pending = l.status == 'pending';
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: AppColors.burgundy),
                child: const Icon(Icons.family_restroom_rounded,
                    size: 20, color: AppColors.goldLight),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.relation, style: AppText.display(26, height: 1.05)),
                    Text(
                      pending
                          ? 'Waiting to join'
                          : (l.guardianName != null ? 'Joined: ${l.guardianName}' : 'Joined'),
                      style: AppText.body(12.5,
                          weight: FontWeight.w700,
                          color: pending ? AppColors.dustyRose : AppColors.gold),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _busy ? null : () => _revoke(l),
                child: Text('Remove',
                    style: AppText.body(13,
                        color: AppColors.dustyRose, weight: FontWeight.w800)),
              ),
            ],
          ),
          if (pending && l.code != null) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: l.code!));
                HapticFeedback.lightImpact();
                showRishtaSnack(context, 'Code copied.');
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.gold.withAlpha(40),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.gold.withAlpha(150)),
                ),
                child: Column(
                  children: [
                    Text(l.code!,
                        style: AppText.display(34, color: AppColors.burgundy)
                            .copyWith(letterSpacing: 6)),
                    const SizedBox(height: 2),
                    Text('Tap to copy',
                        style: AppText.body(11.5, color: AppColors.dustyRose)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Send this code to them. They open Profile, Family, As guardian, and enter it. It works once.',
              style: AppText.body(12, color: AppColors.charcoal.withAlpha(165)),
            ),
          ],
        ],
      ),
    );
  }

  // ───────────── As guardian ─────────────

  Widget _guardian() {
    final groups = <String, List<GuardianRow>>{};
    for (final r in _cases) {
      groups.putIfAbsent(r.linkId, () => []).add(r);
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 40),
      children: [
        Reveal(child: Text('Guardian space', style: AppText.display(38))),
        const SizedBox(height: 6),
        Text('Someone you love invited you. Enter their code to join.',
            style: AppText.body(13.5, color: AppColors.charcoal.withAlpha(175))),
        const SizedBox(height: 16),
        _Panel(
          child: Column(
            children: [
              RishtaField(
                controller: _code,
                label: 'Invite code',
                icon: Icons.vpn_key_outlined,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _join(),
              ),
              const SizedBox(height: 12),
              RishtaButton(
                label: 'Join',
                loading: _busy,
                width: double.infinity,
                onPressed: _join,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (final e in groups.entries) ...[
          _caseGroup(e.value),
          const SizedBox(height: 18),
        ],
      ],
    );
  }

  Widget _caseGroup(List<GuardianRow> rows) {
    final head = rows.first;
    final shared = rows.where((r) => r.matchId != null).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'You are ${head.ownerName.isEmpty ? 'their' : '${head.ownerName}\'s'} ${head.relation.toLowerCase()}',
                style: AppText.display(26, height: 1.1),
              ),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => _revoke(
                  FamilyLink(head.linkId, head.relation, 'active', null, null),
                  leave: true),
              child: Text('Leave',
                  style: AppText.body(13,
                      color: AppColors.dustyRose, weight: FontWeight.w800)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (shared.isEmpty)
          _Panel(
            tint: true,
            child: Text(
              'Nothing shared yet. ${head.ownerName.isEmpty ? 'They' : head.ownerName} will share a match with you when they choose to.',
              style: AppText.body(13, height: 1.4),
            ),
          ),
        for (final r in shared)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _GuardianMatchCard(
              key: ValueKey('${r.linkId}-${r.matchId}'),
              row: r,
              svc: _svc,
              onSent: () => _load(quiet: true),
            ),
          ),
      ],
    );
  }
}

class _GuardianMatchCard extends StatefulWidget {
  const _GuardianMatchCard(
      {super.key, required this.row, required this.svc, required this.onSent});
  final GuardianRow row;
  final FamilyService svc;
  final VoidCallback onSent;

  @override
  State<_GuardianMatchCard> createState() => _GuardianMatchCardState();
}

class _GuardianMatchCardState extends State<_GuardianMatchCard> {
  late String? _stance = widget.row.stance;
  late final TextEditingController _note =
  TextEditingController(text: widget.row.note ?? '');
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_stance == null || _busy) return;
    setState(() => _busy = true);
    try {
      await widget.svc.feedback(
          widget.row.linkId, widget.row.matchId!, _stance!, _note.text.trim());
      widget.onSent();
      if (mounted) showRishtaSnack(context, 'Sent privately to ${widget.row.ownerName.isEmpty ? 'them' : widget.row.ownerName}.');
    } catch (e) {
      if (mounted) {
        showRishtaSnack(context, FamilyService.friendly(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.row;
    final stageTitle = r.journeyStatus == 'closed'
        ? 'Closed'
        : journeyStages[(r.stage - 1).clamp(0, journeyStages.length - 1)].title;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('${r.firstName}, ${r.age}',
                    style: AppText.display(30, height: 1.05)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.gold.withAlpha(50),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('${r.score}% fit',
                    style: AppText.body(12.5,
                        weight: FontWeight.w800, color: AppColors.burgundy)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('${r.profession}  ·  ${r.city}',
              style: AppText.body(13, weight: FontWeight.w700)),
          Text('${r.education}  ·  Stage: $stageTitle',
              style: AppText.body(12.5, color: AppColors.charcoal.withAlpha(165))),
          if (r.bio.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(r.bio.trim(),
                style: AppText.display(20,
                    weight: FontWeight.w500,
                    style: FontStyle.italic,
                    color: AppColors.charcoal,
                    height: 1.2)),
          ],
          const SizedBox(height: 14),
          Text('How do you feel about this match?',
              style: AppText.body(13, weight: FontWeight.w800, color: AppColors.burgundy)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in const ['comfortable', 'questions', 'concerns'])
                _Chip(
                  label: _stanceLabel(s),
                  icon: _stanceIcon(s),
                  selected: _stance == s,
                  onTap: () => setState(() => _stance = s),
                ),
            ],
          ),
          const SizedBox(height: 12),
          RishtaField(
            controller: _note,
            label: 'A short note (optional)',
            icon: Icons.edit_note_rounded,
            maxLines: 3,
            maxLength: 300,
            keyboardType: TextInputType.multiline,
          ),
          const SizedBox(height: 6),
          RishtaButton(
            label: r.stance == null ? 'Send feedback' : 'Update feedback',
            loading: _busy,
            height: 50,
            width: double.infinity,
            onPressed: _stance == null ? null : _send,
          ),
          const SizedBox(height: 8),
          Text('Only they see this. It is advice, and the decision is theirs.',
              style: AppText.body(11.5, color: AppColors.charcoal.withAlpha(150))),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.tint = false});
  final Widget child;
  final bool tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tint ? AppColors.blush.withAlpha(150) : Colors.white.withAlpha(195),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: tint ? AppColors.gold.withAlpha(90) : AppColors.blush, width: 1.2),
      ),
      child: child,
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap, this.icon});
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(colors: [AppColors.burgundy, AppColors.burgundyDeep])
              : null,
          color: selected ? null : Colors.white.withAlpha(200),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.gold : AppColors.blush, width: 1.3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: selected ? AppColors.goldLight : AppColors.burgundy),
              const SizedBox(width: 6),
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