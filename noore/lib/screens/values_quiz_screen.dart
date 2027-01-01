import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/quiz_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_background.dart';
import '../widgets/motion.dart';
import '../widgets/rings_emblem.dart';
import '../widgets/rishta_button.dart';
import '../widgets/snack.dart';

class _Q {
  const _Q(this.topic, this.icon, this.scenario, this.options);
  final String topic;
  final IconData icon;
  final String scenario;
  final List<String> options;
}

// Har sawal ke options ek spectrum par hain (0 se 3).
const _questions = <_Q>[
  _Q(
    'Family',
    Icons.family_restroom_rounded,
    'Your parents are getting older and need daily care. What do you do?',
    [
      'We arrange professional care and visit often',
      'We live nearby and share the care',
      'We stay in the same city and take turns hosting them',
      'They move in with us',
    ],
  ),
  _Q(
    'Money',
    Icons.savings_outlined,
    'An unexpected bonus arrives. Where does it go?',
    [
      'All of it into savings',
      'Mostly savings, a small treat',
      'Half saved, half enjoyed',
      'Something we will remember together',
    ],
  ),
  _Q(
    'Career',
    Icons.work_outline_rounded,
    'One of you is offered a big role in another city. What happens?',
    [
      'We stay. Stability matters more',
      'We try long distance for a while',
      'We move if the offer is truly great',
      'We go. Growth comes first',
    ],
  ),
  _Q(
    'Faith',
    Icons.mosque_outlined,
    'How present should faith be in your daily home life?',
    [
      'A quiet, private matter',
      'Observed on main occasions',
      'Part of our daily routine',
      'The centre of how we run our home',
    ],
  ),
  _Q(
    'Conflict',
    Icons.forum_outlined,
    'You have had an argument and you are still upset. What do you need?',
    [
      'Space first, talk later',
      'A few hours, then we talk',
      'To talk it through the same day',
      'To settle it before we sleep',
    ],
  ),
  _Q(
    'Social life',
    Icons.groups_2_outlined,
    'It is a free weekend. What sounds best?',
    [
      'Quiet time at home',
      'A small family gathering',
      'Close friends over',
      'Out with a big group',
    ],
  ),
  _Q(
    'Children',
    Icons.child_care_rounded,
    'When do you picture starting a family?',
    [
      'Not soon. Career and savings first',
      'After two or three years',
      'Within a year or two',
      'As soon as possible',
    ],
  ),
  _Q(
    'Big decisions',
    Icons.home_work_outlined,
    'You are choosing a home to buy. Who has a say?',
    [
      'Just the two of us decide',
      'We listen to family but decide ourselves',
      'We consult the elders and weigh their view',
      'The elders\' guidance carries the final say',
    ],
  ),
  _Q(
    'Work and home',
    Icons.balance_rounded,
    'Once children arrive, how should work and home look?',
    [
      'Both of us keep full careers',
      'Both work, with flexible hours',
      'One career pauses for a few years',
      'Home is the main focus',
    ],
  ),
  _Q(
    'Life vision',
    Icons.landscape_outlined,
    'Ten years from now, which life do you picture?',
    [
      'Quiet, rooted in one place',
      'Settled, with room to travel',
      'Building something ambitious',
      'Living abroad or on the move',
    ],
  ),
];

class ValuesQuizScreen extends StatefulWidget {
  const ValuesQuizScreen({super.key});

  @override
  State<ValuesQuizScreen> createState() => _ValuesQuizScreenState();
}

class _ValuesQuizScreenState extends State<ValuesQuizScreen> {
  final _service = QuizService();
  final _answers = <int, int>{}; // sawal ka index (0..9) -> jawab (0..3)

  int _i = 0;
  bool _forward = true;
  bool _loading = true;
  bool _saving = false;
  bool _done = false;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  /// Pehle ke jawab hon to wapas bhar do aur pehle adhoore sawal se shuru karo.
  Future<void> _loadExisting() async {
    try {
      final saved = await _service.fetchAnswers();
      if (!mounted) return;
      saved.forEach((qid, a) {
        if (qid >= 1 && qid <= _questions.length) _answers[qid - 1] = a;
      });
      for (var k = 0; k < _questions.length; k++) {
        if (!_answers.containsKey(k)) {
          _i = k;
          break;
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _select(int choice) {
    if (_locked || _saving) return;
    HapticFeedback.selectionClick();
    setState(() {
      _answers[_i] = choice;
      _locked = true;
    });
    Future.delayed(const Duration(milliseconds: 480), () {
      if (!mounted) return;
      _locked = false;
      if (_i < _questions.length - 1) {
        setState(() {
          _forward = true;
          _i++;
        });
      } else {
        _finish();
      }
    });
  }

  void _back() {
    if (_locked || _saving) return;
    if (_i == 0) {
      Navigator.of(context).pop(false);
    } else {
      setState(() {
        _forward = false;
        _i--;
      });
    }
  }

  Future<void> _finish() async {
    if (_answers.length < _questions.length) return;
    setState(() => _saving = true);
    try {
      await _service.saveAll({
        for (final e in _answers.entries) e.key + 1: e.value,
      });
      if (!mounted) return;
      setState(() => _done = true);
    } on PostgrestException catch (e) {
      if (mounted) {
        showRishtaSnack(context, '${e.message}\nTap your answer again to retry.',
            error: true);
      }
    } on AuthException catch (e) {
      if (mounted) showRishtaSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) {
        showRishtaSnack(context,
            'Could not save answer. Please check your internet connection and try again.',
            error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_loading || _saving) {
      body = const Center(
        key: ValueKey('loading'),
        child: CircularProgressIndicator(color: AppColors.gold),
      );
    } else if (_done) {
      body = _doneView();
    } else {
      body = _questionView();
    }

    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              if (!_done) _topBar(),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 380),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: Offset(_forward ? 0.12 : -0.12, 0),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: body,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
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
                border: Border.all(color: AppColors.gold.withAlpha(150)),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  size: 16, color: AppColors.burgundy),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Row(
              children: List.generate(_questions.length, (k) {
                final answered = _answers.containsKey(k);
                final current = k == _i;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOut,
                    height: 6,
                    margin: EdgeInsets.only(
                        right: k == _questions.length - 1 ? 0 : 4),
                    decoration: BoxDecoration(
                      color: answered
                          ? AppColors.gold
                          : (current
                          ? AppColors.dustyRose
                          : AppColors.blush),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(width: 16),
          Text('${_i + 1}/${_questions.length}',
              style: AppText.body(13,
                  color: AppColors.dustyRose, weight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _questionView() {
    final q = _questions[_i];
    final chosen = _answers[_i];
    return SingleChildScrollView(
      key: ValueKey('q$_i'),
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.blush.withAlpha(170),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.gold.withAlpha(110)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(q.icon, size: 16, color: AppColors.burgundy),
                const SizedBox(width: 8),
                Text(q.topic,
                    style: AppText.body(12.5,
                        color: AppColors.burgundy, weight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(q.scenario, style: AppText.display(31, height: 1.12)),
          if (_i == 0) ...[
            const SizedBox(height: 8),
            Text('Pick what feels most like you. There is no right answer.',
                style: AppText.body(13.5,
                    color: AppColors.charcoal.withAlpha(170))),
          ],
          const SizedBox(height: 24),
          for (var k = 0; k < q.options.length; k++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Reveal(
                delay: Duration(milliseconds: 90 * k),
                dy: 0.08,
                child: _OptionCard(
                  text: q.options[k],
                  selected: chosen == k,
                  onTap: () => _select(k),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _doneView() {
    return Center(
      key: const ValueKey('done'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const RingsEmblem(size: 120),
            const SizedBox(height: 26),
            Reveal(
              delay: const Duration(milliseconds: 500),
              child: Text('Your values are saved',
                  textAlign: TextAlign.center, style: AppText.display(38)),
            ),
            const SizedBox(height: 10),
            Reveal(
              delay: const Duration(milliseconds: 700),
              child: Text(
                'We will use them to show why two people fit, and where they differ.',
                textAlign: TextAlign.center,
                style: AppText.body(15,
                    color: AppColors.charcoal.withAlpha(185)),
              ),
            ),
            const SizedBox(height: 32),
            Reveal(
              delay: const Duration(milliseconds: 900),
              child: RishtaButton(
                label: 'Back to home',
                width: double.infinity,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.text,
    required this.selected,
    required this.onTap,
  });
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
            colors: [AppColors.burgundy, AppColors.burgundyDeep],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : null,
          color: selected ? null : Colors.white.withAlpha(200),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
              color: selected ? AppColors.gold : AppColors.blush, width: 1.3),
          boxShadow: selected
              ? [
            BoxShadow(
              color: AppColors.burgundy.withAlpha(80),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ]
              : [],
        ),
        child: Row(
          children: [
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
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                text,
                style: AppText.body(14.5,
                    weight: FontWeight.w600,
                    height: 1.4,
                    color: selected ? AppColors.ivory : AppColors.charcoal),
              ),
            ),
          ],
        ),
      ),
    );
  }
}