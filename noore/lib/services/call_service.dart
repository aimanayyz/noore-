import 'package:supabase_flutter/supabase_flutter.dart';

class CallInfo {
  const CallInfo({
    required this.id,
    required this.proposerIsMe,
    required this.status,
    required this.slots,
    required this.startAt,
    required this.note,
  });

  final String id;
  final bool proposerIsMe;
  final String status; // proposed / confirmed / declined / cancelled / completed
  final List<DateTime> slots; // local time
  final DateTime? startAt;
  final String? note;

  factory CallInfo.fromMap(Map<String, dynamic> m) {
    final raw = (m['slots'] as List?) ?? const [];
    final callId = m['call_id'] ?? m['id'];
    final isMe = m.containsKey('proposer_is_me')
        ? m['proposer_is_me'] == true
        : m['proposer_id'] == Supabase.instance.client.auth.currentUser?.id;

    return CallInfo(
      id: (callId ?? '').toString(),
      proposerIsMe: isMe,
      status: (m['status'] ?? '').toString(),
      slots: raw.map((e) => DateTime.parse(e.toString()).toLocal()).toList(),
      startAt: DateTime.tryParse((m['start_at'] ?? '').toString())?.toLocal(),
      note: m['note']?.toString(),
    );
  }
}

class CallService {
  SupabaseClient get _c => Supabase.instance.client;

  Future<List<CallInfo>> list(String matchId) async {
    try {
      final r = await _c.rpc('get_calls', params: {'p_match': matchId});
      return (r as List)
          .map((e) => CallInfo.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      // Fallback: direct table select if RPC function is missing
      try {
        final userId = _c.auth.currentUser?.id;
        final res = await _c
            .from('calls')
            .select()
            .eq('match_id', matchId)
            .order('created_at', ascending: false);

        return (res as List).map((m) {
          final map = Map<String, dynamic>.from(m as Map);
          return CallInfo(
            id: (map['id'] ?? map['call_id'] ?? '').toString(),
            proposerIsMe: map['proposer_id'] == userId,
            status: (map['status'] ?? '').toString(),
            slots: ((map['slots'] as List?) ?? const [])
                .map((e) => DateTime.parse(e.toString()).toLocal())
                .toList(),
            startAt:
                DateTime.tryParse((map['start_at'] ?? '').toString())?.toLocal(),
            note: map['note']?.toString(),
          );
        }).toList();
      } catch (_) {
        rethrow;
      }
    }
  }

  Future<void> propose(String matchId, List<DateTime> slots,
      {String? note}) async {
    try {
      await _c.rpc('propose_call', params: {
        'p_match': matchId,
        'p_slots': slots.map((d) => d.toUtc().toIso8601String()).toList(),
        'p_note': note,
      });
    } catch (e) {
      // Fallback: direct table insert
      final userId = _c.auth.currentUser?.id;
      await _c.from('calls').insert({
        'match_id': matchId,
        'proposer_id': userId,
        'status': 'proposed',
        'slots': slots.map((d) => d.toUtc().toIso8601String()).toList(),
        'note': note,
      });
    }
  }

  /// action: accept / decline / cancel
  Future<void> respond(String callId, String action, {DateTime? slot}) async {
    try {
      await _c.rpc('respond_call', params: {
        'p_call': callId,
        'p_action': action,
        'p_slot': slot?.toUtc().toIso8601String(),
      });
    } catch (e) {
      // Fallback: direct table update
      if (action == 'accept') {
        final data = <String, dynamic>{
          'status': 'confirmed',
        };
        if (slot != null) data['start_at'] = slot.toUtc().toIso8601String();
        await _c.from('calls').update(data).eq('id', callId);
      } else if (action == 'decline') {
        await _c.from('calls').update({'status': 'declined'}).eq('id', callId);
      } else if (action == 'cancel') {
        await _c.from('calls').update({'status': 'cancelled'}).eq('id', callId);
      }
    }
  }
}