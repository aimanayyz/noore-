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
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _auth = AuthService();
  late final AnimationController _shake = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 450));
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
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
      await _auth.login(email: _email.text.trim(), password: _password.text);
      if (!mounted) return;
      Navigator.of(context)
          .pushAndRemoveUntil(revealRoute(const HomeScreen()), (_) => false);
    } on AuthException catch (e) {
      if (mounted) showRishtaSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) {
        showRishtaSnack(context,
            'Could not reach server. Please check your internet connection and try again.',
            error: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      showRishtaSnack(
          context, 'Please enter your email address above first.',
          error: true);
      return;
    }
    try {
      await _auth.resetPassword(email);
      if (mounted) showRishtaSnack(context, 'Password reset link sent to $email');
    } on AuthException catch (e) {
      if (mounted) showRishtaSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) {
        showRishtaSnack(
            context,
            'Could not reach server. Please check your internet connection and try again.',
            error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Welcome back',
      subtitle:
      'Your matches and conversations are waiting where you left them.',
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
                delay: const Duration(milliseconds: 400),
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
                delay: const Duration(milliseconds: 520),
                child: RishtaField(
                  controller: _password,
                  label: 'Password',
                  icon: Icons.lock_outline_rounded,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  autofillHints: const [AutofillHints.password],
                  validator: (v) =>
                  (v == null || v.isEmpty) ? 'Enter your password' : null,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _forgot,
                  child: Text('Forgot password?',
                      style: AppText.body(13.5,
                          color: AppColors.dustyRose,
                          weight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 6),
              Reveal(
                delay: const Duration(milliseconds: 640),
                child: RishtaButton(
                  label: 'Log in',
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
            .pushReplacement(rishtaRoute(const SignupScreen())),
        child: Text.rich(
          TextSpan(
            style: AppText.body(14.5),
            children: [
              const TextSpan(text: 'New to Nooré?  '),
              TextSpan(
                text: 'Create an account',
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