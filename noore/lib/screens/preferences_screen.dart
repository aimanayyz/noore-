import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/preferences_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_background.dart';
import '../widgets/motion.dart';
import '../widgets/rishta_button.dart';
import '../widgets/snack.dart';

class _Breaker {
  const _Breaker(this.key, this.label, this.icon);
  final String key;
  final String label;
  final IconData icon;
}

const _breakers = <_Breaker>[
  _Breaker('smoking', 'Smokes', Icons.smoking_rooms_outlined),
  _Breaker('alcohol', 'Drinks alcohol', Icons.local_bar_outlined),
  _Breaker('no_children', 'Does not want children', Icons.child_care_rounded),
  _Breaker('faith', 'Faith practice very different from mine',
      Icons.mosque_outlined),
  _Breaker('family_distance', 'Wants distance from my family',
      Icons.family_restroom_rounded),
  _Breaker('abroad', 'Wants to settle abroad', Icons.flight_takeoff_rounded),
  _Breaker('career', 'Expects me to give up my career',
      Icons.work_off_outlined),
  _Breaker('dowry', 'Expects dowry or lavish demands',
      Icons.request_quote_outlined),
  _Breaker('debt', 'Heavy debt, no financial plan',
      Icons.account_balance_wallet_outlined),
  _Breaker('temper', 'Short temper or disrespect', Icons.mood_bad_outlined),
];

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  static const _locations = ['Same city', 'Open to relocating', 'Anywhere'];
  static const _educations = ['Any', "Bachelor's", "Master's", 'PhD'];

  final _service = PreferencesService();

  RangeValues _age = const RangeValues(24, 32);
  String _location = _locations[0];
  String _education = _educations[0];
  final Set<String> _picked = {};

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    try {
      final p = await _service.fetch();
      if (p == null || !mounted) return;
      final lo = (p['age_min'] as num?)?.toDouble();
      final hi = (p['age_max'] as num?)?.toDouble();
      final loc = p['location_pref']?.toString();
      final edu = p['min_education']?.toString();
      final list = (p['deal_breakers'] as List?)?.map((e) => e.toString());
      setState(() {
        if (lo != null && hi != null) {
          _age = RangeValues(lo.clamp(18, 60), hi.clamp(18, 60));
        }
        if (_locations.contains(loc)) _location = loc!;
        if (_educations.contains(edu)) _education = edu!;
        if (list != null) {
          _picked
            ..clear()
            ..addAll(list.where((k) => _breakers.any((b) => b.key == k)));
        }
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toggle(String key) {
    if (_picked.contains(key)) {
      HapticFeedback.selectionClick();
      setState(() => _picked.remove(key));
    } else if (_picked.length >= 3) {
      HapticFeedback.mediumImpact();
      showRishtaSnack(
          context, 'You can choose only 3. Tap one to remove it first.',
          error: true);
    } else {
      HapticFeedback.selectionClick();
      setState(() => _picked.add(key));
    }
  }

  Future<void> _save() async {
    if (_picked.length != 3) {
      HapticFeedback.mediumImpact();
      showRishtaSnack(
          context, 'Choose exactly 3 deal-breakers. ${_picked.length} of 3 so far.',
          error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await _service.save(
        ageMin: _age.start.round(),
        ageMax: _age.end.round(),
        locationPref: _location,
        minEducation: _education,
        dealBreakers: _picked.toList(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PostgrestException catch (e) {
      if (mounted) showRishtaSnack(context, e.message, error: true);
    } on AuthException catch (e) {
      if (mounted) showRishtaSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) {
        showRishtaSnack(
            context, 'Could not save preferences. Please check your internet connection and try again.',
            error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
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
                      onTap: () => Navigator.of(context).pop(false),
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
              Expanded(
                child: _loading
                    ? const Center(
                    child: CircularProgressIndicator(color: AppColors.gold))
                    : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Reveal(
                        delay: const Duration(milliseconds: 80),
                        child: Text('Who fits your life',
                            style: AppText.display(42)),
                      ),
                      const SizedBox(height: 8),
                      Reveal(
                        delay: const Duration(milliseconds: 180),
                        child: Text(
                          'These shape the five people we choose for you each day.',
                          style: AppText.body(15,
                              color:
                              AppColors.charcoal.withAlpha(185)),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Reveal(
                        delay: const Duration(milliseconds: 280),
                        child: _ageSection(),
                      ),
                      const SizedBox(height: 26),
                      Reveal(
                        delay: const Duration(milliseconds: 380),
                        child: _chipSection(
                          'Where they live',
                          _locations,
                          _location,
                              (v) => setState(() => _location = v),
                        ),
                      ),
                      const SizedBox(height: 26),
                      Reveal(
                        delay: const Duration(milliseconds: 480),
                        child: _chipSection(
                          'Minimum education',
                          _educations,
                          _education,
                              (v) => setState(() => _education = v),
                        ),
                      ),
                      const SizedBox(height: 30),
                      Reveal(
                        delay: const Duration(milliseconds: 580),
                        child: _breakerSection(),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: RishtaButton(
                  label: 'Save preferences',
                  loading: _saving,
                  width: double.infinity,
                  onPressed: _loading ? null : _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ageSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Age range',
              style: AppText.body(13,
                  color: AppColors.dustyRose, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('${_age.start.round()} to ${_age.end.round()} years',
              style: AppText.display(34)),
          const SizedBox(height: 6),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 6,
              activeTrackColor: AppColors.gold,
              inactiveTrackColor: AppColors.blush,
              thumbColor: AppColors.burgundy,
              overlayColor: AppColors.gold.withAlpha(50),
            ),
            child: RangeSlider(
              values: _age,
              min: 18,
              max: 60,
              divisions: 42,
              onChanged: (v) {
                if (v.start.round() != _age.start.round() ||
                    v.end.round() != _age.end.round()) {
                  HapticFeedback.selectionClick();
                }
                setState(() => _age = v);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipSection(String title, List<String> options, String value,
      ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(title,
              style: AppText.body(13,
                  color: AppColors.dustyRose, weight: FontWeight.w700)),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: options.map((o) {
            final sel = o == value;
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(o);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                padding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  gradient: sel
                      ? const LinearGradient(colors: [
                    AppColors.burgundy,
                    AppColors.burgundyDeep
                  ])
                      : null,
                  color: sel ? null : Colors.white.withAlpha(190),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: sel ? AppColors.gold : AppColors.blush,
                      width: 1.3),
                  boxShadow: sel
                      ? [
                    BoxShadow(
                      color: AppColors.burgundy.withAlpha(70),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                      : [],
                ),
                child: Text(o,
                    style: AppText.body(14,
                        weight: FontWeight.w700,
                        color: sel ? AppColors.ivory : AppColors.charcoal)),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _breakerSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your 3 deal-breakers', style: AppText.display(30)),
        const SizedBox(height: 4),
        Text('Pick the three things you cannot compromise on.',
            style: AppText.body(13.5,
                color: AppColors.charcoal.withAlpha(170))),
        const SizedBox(height: 14),
        Row(
          children: [
            ...List.generate(3, (i) {
              final filled = i < _picked.length;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                width: filled ? 26 : 14,
                height: 14,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: filled ? AppColors.gold : AppColors.blush,
                  borderRadius: BorderRadius.circular(8),
                ),
              );
            }),
            const SizedBox(width: 6),
            Text('${_picked.length} of 3 chosen',
                style: AppText.body(12.5,
                    color: _picked.length == 3
                        ? AppColors.burgundy
                        : AppColors.dustyRose,
                    weight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 16),
        for (final b in _breakers)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _BreakerTile(
              breaker: b,
              selected: _picked.contains(b.key),
              dimmed: _picked.length >= 3 && !_picked.contains(b.key),
              onTap: () => _toggle(b.key),
            ),
          ),
      ],
    );
  }
}

class _BreakerTile extends StatelessWidget {
  const _BreakerTile({
    required this.breaker,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });
  final _Breaker breaker;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: dimmed ? 0.5 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
              colors: [AppColors.burgundy, AppColors.burgundyDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
                : null,
            color: selected ? null : Colors.white.withAlpha(200),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selected ? AppColors.gold : AppColors.blush,
                width: 1.3),
            boxShadow: selected
                ? [
              BoxShadow(
                color: AppColors.burgundy.withAlpha(80),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ]
                : [],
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
                child: Icon(breaker.icon,
                    size: 19,
                    color:
                    selected ? AppColors.goldLight : AppColors.burgundy),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(breaker.label,
                    style: AppText.body(14.5,
                        weight: FontWeight.w600,
                        height: 1.35,
                        color: selected
                            ? AppColors.ivory
                            : AppColors.charcoal)),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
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
      ),
    );
  }
}