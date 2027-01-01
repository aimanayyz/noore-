import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_shell.dart';
import '../widgets/motion.dart';
import '../widgets/rishta_button.dart';
import '../widgets/rishta_field.dart';
import '../widgets/snack.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _auth = AuthService();
  late final AnimationController _shake = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 450));
  bool _loading = false;
  String _pw = '';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _shake.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.mediumImpact();
      _shake.forward(from: 0);
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await _auth.signUp(
        fullName: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
      );
      if (!mounted) return;
      if (res.session != null) {
        Navigator.of(context)
            .pushAndRemoveUntil(revealRoute(const HomeScreen()), (_) => false);
      } else {
        // Supabase mein email confirmation on hai
        await _showVerifySheet(_email.text.trim());
        if (!mounted) return;
        Navigator.of(context)
            .pushReplacement(rishtaRoute(const LoginScreen()));
      }
    } on AuthException catch (e) {
      if (mounted) showRishtaSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) {
        showRishtaSnack(
            context, 'Could not reach server. Please check your internet connection and try again.',
            error: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showVerifySheet(String email) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.ivory,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(28, 28, 28, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.4, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFFE6CE96), AppColors.gold],
                  ),
                ),
                child: const Icon(Icons.mark_email_read_outlined,
                    size: 36, color: AppColors.burgundyDeep),
              ),
            ),
            const SizedBox(height: 20),
            Text('Check your inbox', style: AppText.display(32)),
            const SizedBox(height: 8),
            Text(
              'We sent a verification link to $email. Open it, then log in.',
              textAlign: TextAlign.center,
              style: AppText.body(14.5),
            ),
            const SizedBox(height: 24),
            RishtaButton(
              label: 'Go to log in',
              width: double.infinity,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Begin your path',
      subtitle: 'A few details to create your account. Your profile comes next.',
      body: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) => Transform.translate(
          offset: Offset(
              math.sin(_shake.value * math.pi * 5) * 10 * (1 - _shake.value),
              0),
          child: child,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Reveal(
                delay: const Duration(milliseconds: 380),
                child: RishtaField(
                  controller: _name,
                  label: 'Full name',
                  icon: Icons.person_outline_rounded,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter your full name'
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              Reveal(
                delay: const Duration(milliseconds: 470),
                child: RishtaField(
                  controller: _email,
                  label: 'Email',
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return 'Enter your email';
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
                      return 'That email does not look right';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 16),
              Reveal(
                delay: const Duration(milliseconds: 560),
                child: RishtaField(
                  controller: _password,
                  label: 'Password',
                  icon: Icons.lock_outline_rounded,
                  isPassword: true,
                  textInputAction: TextInputAction.next,
                  onChanged: (v) => setState(() => _pw = v),
                  validator: (v) => (v == null || v.length < 8)
                      ? 'Use at least 8 characters'
                      : null,
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                child: _StrengthMeter(password: _pw),
              ),
              const SizedBox(height: 16),
              Reveal(
                delay: const Duration(milliseconds: 650),
                child: RishtaField(
                  controller: _confirm,
                  label: 'Confirm password',
                  icon: Icons.verified_user_outlined,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: (v) =>
                  v != _password.text ? 'Passwords do not match' : null,
                ),
              ),
              const SizedBox(height: 26),
              Reveal(
                delay: const Duration(milliseconds: 740),
                child: RishtaButton(
                  label: 'Create account',
                  loading: _loading,
                  width: double.infinity,
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ),
      ),
      footer: GestureDetector(
        onTap: () => Navigator.of(context)
            .pushReplacement(rishtaRoute(const LoginScreen())),
        child: Text.rich(
          TextSpan(
            style: AppText.body(14.5),
            children: [
              const TextSpan(text: 'Already registered?  '),
              TextSpan(
                text: 'Log in',
                style: AppText.body(14.5,
                    color: AppColors.burgundy, weight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StrengthMeter extends StatelessWidget {
  const _StrengthMeter({required this.password});
  final String password;

  int get _score {
    var s = 0;
    if (password.length >= 8) s++;
    if (RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password)) {
      s++;
    }
    if (RegExp(r'\d').hasMatch(password)) s++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) s++;
    return s;
  }

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox(width: double.infinity);
    final s = _score;
    const labels = ['Too short', 'Weak', 'Fair', 'Good', 'Strong'];
    final colors = [
      AppColors.dustyRose,
      AppColors.dustyRose,
      AppColors.gold,
      AppColors.gold,
      AppColors.burgundy,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: List.generate(
                4,
                    (i) => Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOut,
                    height: 5,
                    margin: EdgeInsets.only(right: i == 3 ? 0 : 5),
                    decoration: BoxDecoration(
                      color: i < s ? colors[s] : AppColors.blush,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(labels[s],
              style: AppText.body(12.5,
                  color: colors[s], weight: FontWeight.w800)),
        ],
      ),
    );
  }
}