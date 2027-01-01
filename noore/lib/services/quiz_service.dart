import 'package:supabase_flutter/supabase_flutter.dart';

class QuizService {
  SupabaseClient get _c => Supabase.instance.client;

  /// {question_id: answer} (question_id 1..10, answer 0..3)
  Future<Map<int, int>> fetchAnswers() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) return {};
    final rows = await _c
        .from('quiz_answers')
        .select('question_id, answer')
        .eq('user_id', uid);
    return {
      for (final r in rows)
        (r['question_id'] as num).toInt(): (r['answer'] as num).toInt(),
    };
  }

  Future<void> saveAll(Map<int, int> answers) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) throw const AuthException('Please log in again.');
    final rows = answers.entries
        .map((e) => {
      'user_id': uid,
      'question_id': e.key,
      'answer': e.value,
    })
        .toList();
    await _c.from('quiz_answers').upsert(rows, onConflict: 'user_id,question_id');
  }

  Future<bool> isComplete() async => (await fetchAnswers()).length >= 10;
}