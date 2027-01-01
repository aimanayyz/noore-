import 'package:supabase_flutter/supabase_flutter.dart';

class PreferencesService {
  SupabaseClient get _c => Supabase.instance.client;

  Future<Map<String, dynamic>?> fetch() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) return null;
    return await _c
        .from('preferences')
        .select()
        .eq('user_id', uid)
        .maybeSingle();
  }

  Future<bool> exists() async => (await fetch()) != null;

  Future<void> save({
    required int ageMin,
    required int ageMax,
    required String locationPref,
    required String minEducation,
    required List<String> dealBreakers,
  }) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) throw const AuthException('Please log in again.');
    await _c.from('preferences').upsert({
      'user_id': uid,
      'age_min': ageMin,
      'age_max': ageMax,
      'location_pref': locationPref,
      'min_education': minEducation,
      'deal_breakers': dealBreakers,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }
}