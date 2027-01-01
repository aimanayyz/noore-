import 'package:supabase_flutter/supabase_flutter.dart';

class JourneyInfo {
  const JourneyInfo({
    required this.stage,
    required this.status,
    required this.myChoice,
    required this.myHint,
    required this.partnerAnswered,
    required this.outcome,
    required this.timeHint,
    required this.closedByMe,
    required this.closureNote,
    required this.closedAt,
  });

  final int stage; // 1..5
  final String status; // active / completed / closed
  final String? myChoice;
  final String? myHint;
  final bool partnerAnswered;
  final String? outcome; // null / more_time / not_comfortable
  final String? timeHint;
  final bool closedByMe;
  final String? closureNote;
  final DateTime? closedAt;

  factory JourneyInfo.fromMap(Map<String, dynamic> m) => JourneyInfo(
    stage: (m['stage'] as num?)?.toInt() ?? 1,
    status: (m['status'] ?? 'active').toString(),
    myChoice: m['my_choice']?.toString(),
    myHint: m['my_hint']?.toString(),
    partnerAnswered: m['partner_answered'] == true,
    outcome: m['outcome']?.toString(),
    timeHint: m['time_hint']?.toString(),
    closedByMe: m['closed_by_me'] == true,
    closureNote: m['closure_note']?.toString(),
    closedAt:
    DateTime.tryParse((m['closed_at'] ?? '').toString())?.toLocal(),
  );
}

class JourneyService {
  SupabaseClient get _c => Supabase.instance.client;

  Future<JourneyInfo> get(String matchId) async {
    final r = await _c.rpc('get_journey', params: {'p_match': matchId});
    final rows = r as List;
    if (rows.isEmpty) throw StateError('empty journey');
    return JourneyInfo.fromMap(Map<String, dynamic>.from(rows.first as Map));
  }

  /// 'sealed', 'both', 'advanced' ya 'completed'
  Future<String> setReadiness(String matchId, String choice,
      {String? hint}) async {
    final r = await _c.rpc('set_readiness', params: {
      'p_match': matchId,
      'p_choice': choice,
      'p_hint': hint,
    });
    return r.toString();
  }

  Future<void> close(String matchId, {String? note}) async {
    await _c.rpc('close_journey', params: {
      'p_match': matchId,
      'p_note': note,
    });
  }
}