import 'package:supabase_flutter/supabase_flutter.dart';

class FamilyLink {
  const FamilyLink(this.id, this.relation, this.status, this.code, this.guardianName);
  final String id;
  final String relation;
  final String status; // pending / active
  final String? code;
  final String? guardianName;

  factory FamilyLink.fromMap(Map<String, dynamic> m) => FamilyLink(
        m['link_id'].toString(),
        (m['relation'] ?? '').toString(),
        (m['status'] ?? '').toString(),
        m['code']?.toString(),
        m['guardian_name']?.toString(),
      );
}

class ShareState {
  const ShareState(this.linkId, this.relation, this.guardianName, this.shared,
      this.stance, this.note);
  final String linkId;
  final String relation;
  final String? guardianName;
  final bool shared;
  final String? stance;
  final String? note;

  factory ShareState.fromMap(Map<String, dynamic> m) => ShareState(
        m['link_id'].toString(),
        (m['relation'] ?? '').toString(),
        m['guardian_name']?.toString(),
        m['shared'] == true,
        m['stance']?.toString(),
        m['note']?.toString(),
      );
}

class GuardianRow {
  const GuardianRow({
    required this.linkId,
    required this.relation,
    required this.ownerName,
    required this.matchId,
    required this.firstName,
    required this.age,
    required this.city,
    required this.education,
    required this.profession,
    required this.bio,
    required this.score,
    required this.stage,
    required this.journeyStatus,
    required this.stance,
    required this.note,
  });
  final String linkId;
  final String relation;
  final String ownerName;
  final String? matchId;
  final String firstName;
  final int age;
  final String city;
  final String education;
  final String profession;
  final String bio;
  final int score;
  final int stage;
  final String? journeyStatus;
  final String? stance;
  final String? note;

  factory GuardianRow.fromMap(Map<String, dynamic> m) => GuardianRow(
        linkId: m['link_id'].toString(),
        relation: (m['relation'] ?? '').toString(),
        ownerName: (m['owner_name'] ?? '').toString(),
        matchId: m['match_id']?.toString(),
        firstName: (m['first_name'] ?? '').toString(),
        age: (m['age'] as num?)?.toInt() ?? 0,
        city: (m['city'] ?? '').toString(),
        education: (m['education'] ?? '').toString(),
        profession: (m['profession'] ?? '').toString(),
        bio: (m['bio'] ?? '').toString(),
        score: (m['score'] as num?)?.toInt() ?? 0,
        stage: (m['stage'] as num?)?.toInt() ?? 1,
        journeyStatus: m['journey_status']?.toString(),
        stance: m['stance']?.toString(),
        note: m['note']?.toString(),
      );
}

class FamilyService {
  SupabaseClient get _c => Supabase.instance.client;

  List<Map<String, dynamic>> _rows(dynamic r) => (r as List)
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();

  Future<List<FamilyLink>> myFamily() async =>
      _rows(await _c.rpc('get_my_family')).map(FamilyLink.fromMap).toList();

  Future<List<ShareState>> shareState(String matchId) async =>
      _rows(await _c.rpc('get_share_state', params: {'p_match': matchId}))
          .map(ShareState.fromMap)
          .toList();

  Future<List<GuardianRow>> cases() async =>
      _rows(await _c.rpc('get_guardian_cases')).map(GuardianRow.fromMap).toList();

  Future<String> invite(String relation) async =>
      (await _c.rpc('create_family_invite', params: {'p_relation': relation}))
          .toString();

  Future<void> revoke(String linkId) async =>
      _c.rpc('revoke_family_link', params: {'p_link': linkId});

  Future<String> redeem(String code) async =>
      (await _c.rpc('redeem_family_code', params: {'p_code': code})).toString();

  Future<void> setShare(String linkId, String matchId, bool share) async =>
      _c.rpc('share_match',
          params: {'p_link': linkId, 'p_match': matchId, 'p_share': share});

  Future<void> feedback(
          String linkId, String matchId, String stance, String? note) async =>
      _c.rpc('submit_family_feedback', params: {
        'p_link': linkId,
        'p_match': matchId,
        'p_stance': stance,
        'p_note': note,
      });

  static String friendly(Object e) {
    final msg = e is PostgrestException ? e.message : e.toString();
    if (msg.contains('family_limit')) {
      return 'You can have up to 3 family members at a time. Remove one first.';
    }
    if (msg.contains('code_invalid')) {
      return 'That code is not valid, or it has already been used.';
    }
    if (msg.contains('code_own')) return 'You cannot use your own invite code.';
    if (msg.contains('not allowed')) return 'You cannot do that here.';
    if (e is PostgrestException) return e.message;
    return 'Something went wrong. Check your connection and try again.';
  }
}