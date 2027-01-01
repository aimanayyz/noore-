import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  SupabaseClient get _client => Supabase.instance.client;

  Future<AuthResponse> signUp({
    required String fullName,
    required String email,
    required String password,
  }) =>
      _client.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': fullName},
      );

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) =>
      _client.auth.signInWithPassword(email: email, password: password);

  Future<void> logout() => _client.auth.signOut();

  Future<void> resetPassword(String email) =>
      _client.auth.resetPasswordForEmail(email);

  User? get currentUser => _client.auth.currentUser;

  bool get isLoggedIn => _client.auth.currentSession != null;

  /// Greeting ke liye pehla naam.
  String get firstName {
    final u = currentUser;
    final full = (u?.userMetadata?['full_name'] as String?)?.trim();
    if (full != null && full.isNotEmpty) return full.split(' ').first;
    final email = u?.email;
    if (email != null && email.contains('@')) return email.split('@').first;
    return 'there';
  }
}