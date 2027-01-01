import 'package:flutter/material.dart';

import '../services/safety_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_background.dart';
import '../widgets/motion.dart';
import '../widgets/rishta_button.dart';
import '../widgets/snack.dart';
import 'journal_screen.dart';
import 'notifications_screen.dart';

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  final _svc = SafetyService();
  PrivacySettings _s = const PrivacySettings();
  List<BlockedPerson> _blocks = const [];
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
      final s = await _svc.privacy();
      final b = await _svc.blocks();
      if (!mounted) return;
      setState(() {
        _s = s;
        _blocks = b;
      });
    } catch (e) {
      if (mounted) setState(() => _error = SafetyService.friendly(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _change(PrivacySettings next) async {
    final old = _s;
    setState(() => _s = next);
    try {
      await _svc.savePrivacy(next);
    } catch (e) {
      if (!mounted) return;
      setState(() => _s = old);
      showRishtaSnack(context, SafetyService.friendly(e), error: true);
    }
  }

  Future<void> _unblock(BlockedPerson p) async {
    try {
      await _svc.unblock(p.id);
      if (!mounted) return;
      setState(() => _blocks = _blocks.where((b) => b.id != p.id).toList());
      showRishtaSnack(context, 'Unblocked ${p.name}.');
    } catch (e) {
      if (mounted) {
        showRishtaSnack(context, SafetyService.friendly(e), error: true);
      }
    }
  }

  Widget _panel(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white.withAlpha(195),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: AppColors.blush, width: 1.2),
    ),
    child: child,
  );

  Widget _row(IconData icon, String title, String sub, bool value,
      ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.burgundy),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.body(14.5, weight: FontWeight.w800)),
                Text(sub,
                    style: AppText.body(12,
                        color: AppColors.charcoal.withAlpha(160))),
              ],
            ),
          ),
          Switch(
            value: value,
            activeTrackColor: AppColors.gold,
            onChanged: onChanged,
          ),
        ],
      ),
    );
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
              Text('Could not load', style: AppText.display(32)),
              const SizedBox(height: 8),
              Text(_error!,
                  textAlign: TextAlign.center, style: AppText.body(14.5)),
              const SizedBox(height: 20),
              RishtaButton(
                  label: 'Try again', width: 180, height: 50, onPressed: _load),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 40),
      children: [
        Reveal(child: Text('Privacy', style: AppText.display(40))),
        const SizedBox(height: 6),
        Text('You decide what people see about you.',
            style: AppText.body(14, color: AppColors.charcoal.withAlpha(175))),
        const SizedBox(height: 18),
        _panel(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What matches can see', style: AppText.display(26)),
            const SizedBox(height: 4),
            _row(Icons.cake_outlined, 'Age', 'Shown next to your name',
                _s.showAge, (v) => _change(_s.copyWith(showAge: v))),
            _row(Icons.location_on_outlined, 'City', 'Where you live',
                _s.showCity, (v) => _change(_s.copyWith(showCity: v))),
            _row(Icons.school_outlined, 'Education', 'Your education level',
                _s.showEducation, (v) => _change(_s.copyWith(showEducation: v))),
            _row(Icons.work_outline_rounded, 'Profession', 'What you do',
                _s.showProfession,
                    (v) => _change(_s.copyWith(showProfession: v))),
          ],
        )),
        const SizedBox(height: 14),
        _panel(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Take a break', style: AppText.display(26)),
            _row(
                Icons.pause_circle_outline_rounded,
                'Pause my profile',
                'You stop appearing in new daily matches. Existing matches stay.',
                _s.paused,
                    (v) => _change(_s.copyWith(paused: v))),
          ],
        )),
        const SizedBox(height: 14),
        _panel(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Always private', style: AppText.display(26)),
            const SizedBox(height: 8),
            for (final t in const [
              'Your photo stays blurred until you both say interested.',
              'Your chat and Q&A answers are never shown to family.',
              'Family sees only what you choose to share, match by match.',
              'Your deal-breakers and pass reasons are visible only to you.',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lock_outline_rounded,
                        size: 16, color: AppColors.gold),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text(t, style: AppText.body(12.5, height: 1.4))),
                  ],
                ),
              ),
          ],
        )),
        const SizedBox(height: 14),
        _panel(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Blocked people', style: AppText.display(26)),
            const SizedBox(height: 6),
            if (_blocks.isEmpty)
              Text('You have not blocked anyone.',
                  style: AppText.body(13,
                      color: AppColors.charcoal.withAlpha(165))),
            for (final b in _blocks)
              Row(
                children: [
                  Expanded(
                    child: Text(b.name,
                        style: AppText.body(14.5, weight: FontWeight.w800)),
                  ),
                  TextButton(
                    onPressed: () => _unblock(b),
                    child: Text('Unblock',
                        style: AppText.body(13,
                            color: AppColors.burgundy,
                            weight: FontWeight.w800)),
                  ),
                ],
              ),
          ],
        )),
      ],
    );
  }
}
