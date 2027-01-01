import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_background.dart';
import '../widgets/rishta_button.dart';
import '../widgets/rishta_field.dart';
import '../widgets/snack.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  static const _total = 3;
  static const _genders = ['Male', 'Female'];
  static const _educations = [
    'Intermediate',
    "Bachelor's",
    "Master's",
    'PhD',
    'Other',
  ];

  final _pages = PageController();
  final _keys = List.generate(_total, (_) => GlobalKey<FormState>());
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _city = TextEditingController();
  final _profession = TextEditingController();
  final _bio = TextEditingController();
  final _service = ProfileService();
  final _auth = AuthService();

  String? _gender;
  String? _education;
  int _step = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name.text =
        (_auth.currentUser?.userMetadata?['full_name'] as String?) ?? '';
    _loadExisting();
  }

  /// Agar profile pehle se bani hai to fields bhar do (edit mode).
  Future<void> _loadExisting() async {
    try {
      final p = await _service.fetch();
      if (p == null || !mounted) return;
      setState(() {
        _name.text = (p['full_name'] ?? _name.text).toString();
        _age.text = (p['age'] ?? '').toString();
        _city.text = (p['city'] ?? '').toString();
        _profession.text = (p['profession'] ?? '').toString();
        _bio.text = (p['bio'] ?? '').toString();
        final g = p['gender']?.toString();
        final e = p['education']?.toString();
        _gender = _genders.contains(g) ? g : null;
        _education = _educations.contains(e) ? e : null;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    _age.dispose();
    _city.dispose();
    _profession.dispose();
    _bio.dispose();
    super.dispose();
  }

  void _goTo(int step) {
    setState(() => _step = step);
    _pages.animateToPage(step,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic);
  }

  void _back() {
    FocusScope.of(context).unfocus();
    if (_step == 0) {
      Navigator.of(context).pop(false);
    } else {
      _goTo(_step - 1);
    }
  }

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    var ok = _keys[_step].currentState!.validate();
    if (_step == 0 && _gender == null) {
      ok = false;
      showRishtaSnack(context, 'Select an option for gender.', error: true);
    }
    if (_step == 1 && _education == null) {
      ok = false;
      showRishtaSnack(context, 'Choose your education level.', error: true);
    }
    if (!ok) {
      HapticFeedback.mediumImpact();
      return;
    }
    if (_step < _total - 1) {
      _goTo(_step + 1);
    } else {
      await _save();
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await _service.save(
        fullName: _name.text.trim(),
        age: int.parse(_age.text.trim()),
        gender: _gender!,
        city: _city.text.trim(),
        education: _education!,
        profession: _profession.text.trim(),
        bio: _bio.text.trim(),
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
            context, 'Could not save profile. Please check your internet connection and try again.',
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
                      onTap: _back,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(200),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: AppColors.gold.withAlpha(150)),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            size: 16, color: AppColors.burgundy),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                        child: _ThreadProgress(step: _step, total: _total)),
                    const SizedBox(width: 16),
                    Text('${_step + 1}/$_total',
                        style: AppText.body(13,
                            color: AppColors.dustyRose,
                            weight: FontWeight.w800)),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _page(
                      key: _keys[0],
                      title: 'About you',
                      subtitle:
                      'The basics, so people know who they are meeting.',
                      children: [
                        RishtaField(
                          controller: _name,
                          label: 'Full name',
                          icon: Icons.person_outline_rounded,
                          textInputAction: TextInputAction.next,
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'Enter your full name'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        RishtaField(
                          controller: _age,
                          label: 'Age',
                          icon: Icons.cake_outlined,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          validator: (v) {
                            final n = int.tryParse((v ?? '').trim());
                            if (n == null) return 'Enter your age';
                            if (n < 18 || n > 80) {
                              return 'Age must be between 18 and 80';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 22),
                        const _Label('Gender'),
                        _ChoiceWrap(
                          options: _genders,
                          value: _gender,
                          onChanged: (v) => setState(() => _gender = v),
                        ),
                      ],
                    ),
                    _page(
                      key: _keys[1],
                      title: 'Your world',
                      subtitle: 'Where you live and what you do.',
                      children: [
                        RishtaField(
                          controller: _city,
                          label: 'City',
                          icon: Icons.location_city_outlined,
                          textInputAction: TextInputAction.next,
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'Enter your city'
                              : null,
                        ),
                        const SizedBox(height: 22),
                        const _Label('Education'),
                        _ChoiceWrap(
                          options: _educations,
                          value: _education,
                          onChanged: (v) => setState(() => _education = v),
                        ),
                        const SizedBox(height: 22),
                        RishtaField(
                          controller: _profession,
                          label: 'Profession',
                          icon: Icons.work_outline_rounded,
                          textInputAction: TextInputAction.done,
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'Enter your profession'
                              : null,
                        ),
                      ],
                    ),
                    _page(
                      key: _keys[2],
                      title: 'In your words',
                      subtitle:
                      'A few honest lines. This is what your matches read first.',
                      children: [
                        RishtaField(
                          controller: _bio,
                          label: 'About me',
                          icon: Icons.edit_note_rounded,
                          maxLines: 6,
                          maxLength: 300,
                          keyboardType: TextInputType.multiline,
                          validator: (v) => (v == null || v.trim().length < 20)
                              ? 'Write at least 20 characters'
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: RishtaButton(
                  label: _step == _total - 1 ? 'Save profile' : 'Continue',
                  loading: _saving,
                  width: double.infinity,
                  onPressed: _next,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _page({
    required GlobalKey<FormState> key,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      child: Form(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.display(42)),
            const SizedBox(height: 8),
            Text(subtitle,
                style: AppText.body(15,
                    color: AppColors.charcoal.withAlpha(185))),
            const SizedBox(height: 26),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _ThreadProgress extends StatelessWidget {
  const _ThreadProgress({required this.step, required this.total});
  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: (step + 1) / total),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Container(
        height: 6,
        decoration: BoxDecoration(
          color: AppColors.blush,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: v,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: const LinearGradient(
                    colors: [Color(0xFFE6CE96), AppColors.gold]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(text,
          style: AppText.body(13,
              color: AppColors.dustyRose, weight: FontWeight.w700)),
    );
  }
}

class _ChoiceWrap extends StatelessWidget {
  const _ChoiceWrap({
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final List<String> options;
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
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
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              gradient: sel
                  ? const LinearGradient(
                  colors: [AppColors.burgundy, AppColors.burgundyDeep])
                  : null,
              color: sel ? null : Colors.white.withAlpha(190),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: sel ? AppColors.gold : AppColors.blush, width: 1.3),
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
    );
  }
}