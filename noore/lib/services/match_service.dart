import 'package:supabase_flutter/supabase_flutter.dart';

List<int> _ints(dynamic v) =>
    (v as List? ?? const []).map((e) => (e as num).toInt()).toList();

class DailyMatch {
  const DailyMatch({
    required this.id,
    required this.firstName,
    required this.age,
    required this.city,
    required this.education,
    required this.profession,
    required this.bio,
    required this.hasPhoto,
    required this.score,
    required this.inTune,
    required this.differ,
    this.reasonTopic,
  });

  final String id;
  final String firstName;
  final int age;
  final String city;
  final String education;
  final String profession;
  final String bio;
  final bool hasPhoto;
  final int score;
  final List<int> inTune;
  final List<int> differ;
  final int? reasonTopic; // interest bhejne wale ko kis value ne khincha

  factory DailyMatch.fromMap(Map<String, dynamic> m) => DailyMatch(
    id: m['candidate_id'].toString(),
    firstName: (m['first_name'] ?? '').toString(),
    age: (m['age'] as num?)?.toInt() ?? 0,
    city: (m['city'] ?? '').toString(),
    education: (m['education'] ?? '').toString(),
    profession: (m['profession'] ?? '').toString(),
    bio: (m['bio'] ?? '').toString(),
    hasPhoto: m['has_photo'] == true,
    score: (m['score'] as num?)?.toInt() ?? 0,
    inTune: _ints(m['in_tune']),
    differ: _ints(m['differ']),
    reasonTopic: (m['reason_topic'] as num?)?.toInt(),
  );
}

class MatchedPerson {
  const MatchedPerson({
    required this.matchId,
    required this.otherId,
    required this.firstName,
    required this.age,
    required this.city,
    required this.profession,
    required this.bio,
    required this.photoPath,
    required this.score,
    required this.matchedAt,
  });

  final String matchId;
  final String otherId;
  final String firstName;
  final int age;
  final String city;
  final String profession;
  final String bio;
  final String? photoPath;
  final int score;
  final DateTime matchedAt;

  factory MatchedPerson.fromMap(Map<String, dynamic> m) => MatchedPerson(
    matchId: m['match_id'].toString(),
    otherId: m['other_id'].toString(),
    firstName: (m['first_name'] ?? '').toString(),
    age: (m['age'] as num?)?.toInt() ?? 0,
    city: (m['city'] ?? '').toString(),
    profession: (m['profession'] ?? '').toString(),
    bio: (m['bio'] ?? '').toString(),
    photoPath: m['photo_path']?.toString(),
    score: (m['score'] as num?)?.toInt() ?? 0,
    matchedAt:
    DateTime.tryParse((m['matched_at'] ?? '').toString())?.toLocal() ??
        DateTime.now(),
  );
}

class MatchService {
  SupabaseClient get _c => Supabase.instance.client;

  List<Map<String, dynamic>> _rows(dynamic r) => (r as List)
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();

  Future<List<DailyMatch>> today() async =>
      _rows(await _c.rpc('get_daily_matches')).map(DailyMatch.fromMap).toList();

  Future<List<DailyMatch>> received() async =>
      _rows(await _c.rpc('get_interests_received'))
          .map(DailyMatch.fromMap)
          .toList();

  Future<List<MatchedPerson>> myMatches() async =>
      _rows(await _c.rpc('get_my_matches')).map(MatchedPerson.fromMap).toList();

  /// {target_id: state}  state: pending / matched / closed / passed
  Future<Map<String, String>> states() async {
    final rows = _rows(await _c.rpc('get_my_decisions'));
    return {
      for (final r in rows) r['target_id'].toString(): r['state'].toString(),
    };
  }

  /// Result: 'matched', 'sent' ya 'passed'
  Future<String> decide(String target, String choice,
      {int? topic, String? reason}) async {
    final r = await _c.rpc('decide', params: {
      'p_target': target,
      'p_choice': choice,
      'p_topic': topic,
      'p_reason': reason,
    });
    return r.toString();
  }

  Future<String?> signedPhoto(String? path) async {
    if (path == null || path.isEmpty) return null;
    return _c.storage.from('avatars').createSignedUrl(path, 3600);
  }
}