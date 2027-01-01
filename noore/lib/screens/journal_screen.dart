import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/journal_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_background.dart';
import '../widgets/motion.dart';
import '../widgets/rishta_button.dart';
import '../widgets/rishta_field.dart';
import '../widgets/snack.dart';

const _moods = <String, (String, IconData)>{
  'hopeful': ('Hopeful', Icons.wb_sunny_outlined),
  'calm': ('Calm', Icons.spa_outlined),
  'unsure': ('Unsure', Icons.help_outline_rounded),
  'worried': ('Worried', Icons.cloud_outlined),
};

const _prompts = <String>[
  'What do I feel when I think about this person?',
  'What did I learn about myself today?',
  'What is my gut telling me, and why?',
  'What would I want to ask next?',
];

const _mon = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct',
  'Nov', 'Dec'
];

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final _svc = JournalService();
  List<JournalEntry> _list = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final l = await _svc.list();
      if (!mounted) return;
      setState(() => _list = l);
    } catch (_) {
      if (mounted) {
        setState(() =>
        _error = 'Could not load your journal. Check your connection.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([JournalEntry? entry]) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.ivory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => _EntrySheet(entry: entry, svc: _svc),
    );
    if (changed == true) _load();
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
              Text(_error!,
                  textAlign: TextAlign.center, style: AppText.body(14.5)),
              const SizedBox(height: 16),
              RishtaButton(
                  label: 'Try again', width: 180, height: 50, onPressed: _load),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 40),
      children: [
        Reveal(child: Text('Decision journal', style: AppText.display(40))),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.blush.withAlpha(150),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.gold.withAlpha(90)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lock_outline_rounded,
                  size: 18, color: AppColors.burgundy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'A private place to think. Only you can read this. It is never shown to matches or family.',
                  style: AppText.body(12.5, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        RishtaButton(
          label: 'Write an entry',
          icon: Icons.edit_outlined,
          width: double.infinity,
          onPressed: () => _edit(),
        ),
        const SizedBox(height: 18),
        if (_list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Text(
              'No entries yet. Writing things down makes big decisions clearer.',
              textAlign: TextAlign.center,
              style:
              AppText.body(14, color: AppColors.charcoal.withAlpha(165)),
            ),
          ),
        for (final e in _list)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () => _edit(e),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(200),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.blush, width: 1.3),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (e.mood != null && _moods[e.mood] != null) ...[
                          Icon(_moods[e.mood]!.$2,
                              size: 16, color: AppColors.burgundy),
                          const SizedBox(width: 6),
                          Text(_moods[e.mood]!.$1,
                              style: AppText.body(12.5,
                                  weight: FontWeight.w800,
                                  color: AppColors.burgundy)),
                          const SizedBox(width: 10),
                        ],
                        Text('${e.at.day} ${_mon[e.at.month - 1]}',
                            style: AppText.body(12,
                                color: AppColors.dustyRose,
                                weight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(e.body,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.display(20,
                            weight: FontWeight.w500,
                            color: AppColors.charcoal,
                            height: 1.2)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _EntrySheet extends StatefulWidget {
  const _EntrySheet({required this.entry, required this.svc});
  final JournalEntry? entry;
  final JournalService svc;

  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  late final TextEditingController _text =
  TextEditingController(text: widget.entry?.body ?? '');
  late String? _mood = widget.entry?.mood;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = _text.text.trim();
    if (t.isEmpty) {
      showRishtaSnack(context, 'Write a few words first.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      if (widget.entry == null) {
        await widget.svc.add(_mood, t);
      } else {
        await widget.svc.update(widget.entry!.id, _mood, t);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        showRishtaSnack(context, 'Could not save. Try again.', error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.ivory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Text('Delete this entry?', style: AppText.display(26)),
        content: Text('This cannot be undone.', style: AppText.body(14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Keep',
                style: AppText.body(14,
                    color: AppColors.dustyRose, weight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete',
                style: AppText.body(14,
                    color: AppColors.burgundy, weight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await widget.svc.delete(widget.entry!.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        showRishtaSnack(context, 'Could not delete. Try again.', error: true);
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.entry == null ? 'New entry' : 'Edit entry',
                style: AppText.display(30)),
            const SizedBox(height: 12),
            Text('How are you feeling?',
                style: AppText.body(13,
                    color: AppColors.dustyRose, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in _moods.entries)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _mood = _mood == e.key ? null : e.key);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: _mood == e.key
                            ? const LinearGradient(colors: [
                          AppColors.burgundy,
                          AppColors.burgundyDeep
                        ])
                            : null,
                        color: _mood == e.key
                            ? null
                            : Colors.white.withAlpha(200),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: _mood == e.key
                                ? AppColors.gold
                                : AppColors.blush,
                            width: 1.3),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(e.value.$2,
                              size: 16,
                              color: _mood == e.key
                                  ? AppColors.goldLight
                                  : AppColors.burgundy),
                          const SizedBox(width: 6),
                          Text(e.value.$1,
                              style: AppText.body(13,
                                  weight: FontWeight.w700,
                                  color: _mood == e.key
                                      ? AppColors.ivory
                                      : AppColors.charcoal)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Need a starting point?',
                style: AppText.body(13,
                    color: AppColors.dustyRose, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final p in _prompts)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () {
                          _text.text = _text.text.isEmpty
                              ? '$p\n'
                              : '${_text.text}\n$p\n';
                          _text.selection = TextSelection.collapsed(
                              offset: _text.text.length);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withAlpha(35),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: AppColors.gold.withAlpha(140)),
                          ),
                          child: Text(p,
                              style: AppText.body(12,
                                  weight: FontWeight.w700,
                                  color: AppColors.burgundy)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            RishtaField(
              controller: _text,
              label: 'Your thoughts',
              icon: Icons.edit_note_rounded,
              maxLines: 8,
              maxLength: 1000,
              keyboardType: TextInputType.multiline,
            ),
            const SizedBox(height: 8),
            RishtaButton(
              label: 'Save entry',
              loading: _busy,
              width: double.infinity,
              onPressed: _save,
            ),
            if (widget.entry != null)
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _delete,
                  child: Text('Delete this entry',
                      style: AppText.body(13.5,
                          color: AppColors.dustyRose,
                          weight: FontWeight.w800)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}