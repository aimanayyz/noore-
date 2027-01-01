import 'package:supabase_flutter/supabase_flutter.dart';

class JournalEntry {
  const JournalEntry(this.id, this.mood, this.body, this.at);
  final String id;
  final String? mood;
  final String body;
  final DateTime at;

  factory JournalEntry.fromMap(Map<String, dynamic> m) => JournalEntry(
    m['id'].toString(),
    m['mood']?.toString(),
    (m['body'] ?? '').toString(),
    DateTime.tryParse((m['created_at'] ?? '').toString())?.toLocal() ??
        DateTime.now(),
  );
}

class JournalService {
  SupabaseClient get _c => Supabase.instance.client;

  Future<List<JournalEntry>> list() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) return [];
    final rows = await _c
        .from('decision_journals')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    return (rows as List)
        .map((e) => JournalEntry.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> add(String? mood, String body) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) throw const AuthException('Please log in again.');
    await _c
        .from('decision_journals')
        .insert({'user_id': uid, 'mood': mood, 'body': body});
  }

  Future<void> update(String id, String? mood, String body) async {
    await _c.from('decision_journals').update({
      'mood': mood,
      'body': body,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', id);
  }

  Future<void> delete(String id) async {
    await _c.from('decision_journals').delete().eq('id', id);
  }
}