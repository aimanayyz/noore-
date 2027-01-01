import 'package:supabase_flutter/supabase_flutter.dart';

class PrivacySettings {
  const PrivacySettings({
    this.showAge = true,
    this.showCity = true,
    this.showEducation = true,
    this.showProfession = true,
    this.paused = false,
  });
  final bool showAge, showCity, showEducation, showProfession, paused;

  PrivacySettings copyWith({
    bool? showAge,
    bool? showCity,
    bool? showEducation,
    bool? showProfession,
    bool? paused,
  }) =>
      PrivacySettings(
        showAge: showAge ?? this.showAge,
        showCity: showCity ?? this.showCity,
        showEducation: showEducation ?? this.showEducation,
        showProfession: showProfession ?? this.showProfession,
        paused: paused ?? this.paused,
      );

  factory PrivacySettings.fromMap(Map<String, dynamic> m) => PrivacySettings(
    showAge: m['show_age'] != false,
    showCity: m['show_city'] != false,
    showEducation: m['show_education'] != false,
    showProfession: m['show_profession'] != false,
    paused: m['paused'] == true,
  );
}

class BlockedPerson {
  const BlockedPerson(this.id, this.name);
  final String id;
  final String name;
}

class SafetyService {
  SupabaseClient get _c => Supabase.instance.client;

  Future<PrivacySettings> privacy() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) return const PrivacySettings();
    final r = await _c
        .from('privacy_settings')
        .select()
        .eq('user_id', uid)
        .maybeSingle();
    return r == null ? const PrivacySettings() : PrivacySettings.fromMap(r);
  }

  Future<void> savePrivacy(PrivacySettings s) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) throw const AuthException('Please log in again.');
    await _c.from('privacy_settings').upsert({
      'user_id': uid,
      'show_age': s.showAge,
      'show_city': s.showCity,
      'show_education': s.showEducation,
      'show_profession': s.showProfession,
      'paused': s.paused,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<List<BlockedPerson>> blocks() async {
    final r = await _c.rpc('get_my_blocks');
    return (r as List).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      final n = (m['first_name'] ?? '').toString();
      return BlockedPerson(m['blocked_id'].toString(), n.isEmpty ? 'Someone' : n);
    }).toList();
  }

  Future<void> block(String id) async =>
      _c.rpc('block_user', params: {'p_target': id});

  Future<void> unblock(String id) async =>
      _c.rpc('unblock_user', params: {'p_target': id});

  Future<void> report(String id, String reason,
      {String? details, bool block = false}) async =>
      _c.rpc('report_user', params: {
        'p_target': id,
        'p_reason': reason,
        'p_details': details,
        'p_block': block,
      });

  static String friendly(Object e) {
    final msg = e is PostgrestException ? e.message : e.toString();
    if (msg.contains('report_limit')) {
      return 'You have sent several reports today. Please try again tomorrow.';
    }
    if (msg.contains('not allowed')) return 'You cannot do that here.';
    if (e is PostgrestException) return e.message;
    return 'Something went wrong. Check your connection and try again.';
  }
}