import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/safety_service.dart';
import '../theme/app_theme.dart';
import 'rishta_button.dart';
import 'rishta_field.dart';
import 'snack.dart';

const _reasons = <String, String>{
  'fake_profile': 'Fake or misleading profile',
  'harassment': 'Harassment or disrespect',
  'inappropriate': 'Inappropriate content',
  'scam': 'Asking for money or contact details',
  'underage': 'Appears underage',
  'other': 'Something else',
};

/// true lautata hai agar report ya block hua.
Future<bool> showSafetySheet(BuildContext context,
    {required String targetId, required String name}) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.ivory,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (_) => _SafetySheet(targetId: targetId, name: name),
  );
  return r == true;
}

class _SafetySheet extends StatefulWidget {
  const _SafetySheet({required this.targetId, required this.name});
  final String targetId;
  final String name;

  @override
  State<_SafetySheet> createState() => _SafetySheetState();
}

class _SafetySheetState extends State<_SafetySheet> {
  final _svc = SafetyService();
  final _details = TextEditingController();
  bool _report = false;
  String? _reason;
  bool _alsoBlock = true;
  bool _busy = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _block() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.ivory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Text('Block ${widget.name}?', style: AppText.display(26)),
        content: Text(
            'You will no longer see each other, and any conversation closes. They are not told that you blocked them.',
            style: AppText.body(14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: AppText.body(14,
                    color: AppColors.dustyRose, weight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Block',
                style: AppText.body(14,
                    color: AppColors.burgundy, weight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => _svc.block(widget.targetId), 'Blocked.');
  }

  Future<void> _sendReport() async {
    if (_reason == null) return;
    await _run(
          () => _svc.report(widget.targetId, _reason!,
          details: _details.text.trim(), block: _alsoBlock),
      _alsoBlock
          ? 'Report sent and ${widget.name} is blocked.'
          : 'Report sent. Thank you for keeping this space safe.',
    );
  }

  Future<void> _run(Future<void> Function() job, String okMsg) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
      if (!mounted) return;
      showRishtaSnack(context, okMsg);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        showRishtaSnack(context, SafetyService.friendly(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _tile(IconData icon, String title, String sub, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(205),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.blush, width: 1.3),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: AppColors.burgundy),
              child: Icon(icon, size: 19, color: AppColors.goldLight),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.body(15, weight: FontWeight.w800)),
                  Text(sub,
                      style: AppText.body(12.5,
                          color: AppColors.charcoal.withAlpha(165))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
          children: _report ? _reportView() : _menuView(),
        ),
      ),
    );
  }

  List<Widget> _menuView() => [
    Text('Safety', style: AppText.display(32)),
    const SizedBox(height: 6),
    Text('Only you can see what you choose here.',
        style: AppText.body(13.5, color: AppColors.charcoal.withAlpha(175))),
    const SizedBox(height: 16),
    _tile(Icons.flag_outlined, 'Report ${widget.name}',
        'Tell us what happened. We review every report.',
            () => setState(() => _report = true)),
    _tile(Icons.block_rounded, 'Block ${widget.name}',
        'You stop seeing each other straight away.', _block),
  ];

  List<Widget> _reportView() => [
    Text('Report ${widget.name}', style: AppText.display(30)),
    const SizedBox(height: 6),
    Text('What is the problem?',
        style: AppText.body(13.5, color: AppColors.charcoal.withAlpha(175))),
    const SizedBox(height: 14),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in _reasons.entries)
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _reason = e.key);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: _reason == e.key
                    ? const LinearGradient(
                    colors: [AppColors.burgundy, AppColors.burgundyDeep])
                    : null,
                color: _reason == e.key ? null : Colors.white.withAlpha(200),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: _reason == e.key
                        ? AppColors.gold
                        : AppColors.blush,
                    width: 1.3),
              ),
              child: Text(e.value,
                  style: AppText.body(13,
                      weight: FontWeight.w700,
                      color: _reason == e.key
                          ? AppColors.ivory
                          : AppColors.charcoal)),
            ),
          ),
      ],
    ),
    const SizedBox(height: 14),
    RishtaField(
      controller: _details,
      label: 'More details (optional)',
      icon: Icons.edit_note_rounded,
      maxLines: 3,
      maxLength: 500,
      keyboardType: TextInputType.multiline,
    ),
    Row(
      children: [
        Expanded(
          child: Text('Also block ${widget.name}',
              style: AppText.body(14, weight: FontWeight.w700)),
        ),
        Switch(
          value: _alsoBlock,
          activeTrackColor: AppColors.gold,
          onChanged: (v) => setState(() => _alsoBlock = v),
        ),
      ],
    ),
    const SizedBox(height: 6),
    RishtaButton(
      label: 'Send report',
      loading: _busy,
      width: double.infinity,
      onPressed: _reason == null ? null : _sendReport,
    ),
  ];
}