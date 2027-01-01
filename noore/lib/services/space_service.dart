import 'package:supabase_flutter/supabase_flutter.dart';

class QaRow {
  const QaRow({
    required this.questionId,
    required this.roundNo,
    required this.mine,
    required this.theirs,
    required this.myDone,
    required this.partnerDone,
    required this.revealed,
    required this.roundOpen,
  });

  final int questionId;
  final int roundNo;
  final String? mine;
  final String? theirs;
  final bool myDone;
  final bool partnerDone;
  final bool revealed;
  final bool roundOpen;

  factory QaRow.fromMap(Map<String, dynamic> m) => QaRow(
    questionId: (m['question_id'] as num).toInt(),
    roundNo: (m['round_no'] as num).toInt(),
    mine: m['mine']?.toString(),
    theirs: m['theirs']?.toString(),
    myDone: m['my_done'] == true,
    partnerDone: m['partner_done'] == true,
    revealed: m['revealed'] == true,
    roundOpen: m['round_open'] == true,
  );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.body,
    required this.kind,
    required this.createdAt,
  });

  final String id;
  final String senderId;
  final String body;
  final String kind; // text ya pause
  final DateTime createdAt;

  factory ChatMessage.fromMap(Map<String, dynamic> m) => ChatMessage(
    id: m['id'].toString(),
    senderId: m['sender_id'].toString(),
    body: (m['body'] ?? '').toString(),
    kind: (m['kind'] ?? 'text').toString(),
    createdAt:
    DateTime.tryParse((m['created_at'] ?? '').toString())?.toLocal() ??
        DateTime.now(),
  );
}

class SpaceService {
  SupabaseClient get _c => Supabase.instance.client;

  String? get myId => _c.auth.currentUser?.id;

  Future<List<QaRow>> qa(String matchId) async {
    final r = await _c.rpc('get_qa', params: {'p_match': matchId});
    return (r as List)
        .map((e) => QaRow.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveAnswer(String matchId, int questionId, String text) async {
    await _c.rpc('save_answer', params: {
      'p_match': matchId,
      'p_q': questionId,
      'p_text': text,
    });
  }

  Future<void> send(String matchId, String body, {String kind = 'text'}) async {
    await _c.rpc('send_message', params: {
      'p_match': matchId,
      'p_body': body,
      'p_kind': kind,
    });
  }

  Stream<List<ChatMessage>> messages(String matchId) => _c
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('match_id', matchId)
      .order('created_at', ascending: true)
      .map((rows) => rows.map(ChatMessage.fromMap).toList());

  static String friendly(Object e) {
    final msg = e is PostgrestException ? e.message : e.toString();
    if (msg.contains('contact_blocked')) {
      return 'Phone numbers, links and social handles are held back until you reach the family step. It keeps you both safe.';
    }
    if (msg.contains('slow_down')) {
      return 'Slow down a little. Give them time to read.';
    }
    if (msg.contains('too_short')) {
      return 'Write a little more. Each answer needs at least 20 characters.';
    }
    if (msg.contains('too_long')) return 'That is too long. Please shorten it.';
    if (msg.contains('round_locked')) {
      return 'This round opens after both of you have opened the previous one.';
    }
    if (msg.contains('revealed_locked')) {
      return 'This round is already opened, so the answers are final.';
    }
    if (msg.contains('not allowed')) {
      return 'You can only do this with your own matches.';
    }
    if (msg.contains('stage_locked')) {
      return 'This opens once you are both ready to move on from the Intro.';
    }
    if (msg.contains('journey_closed')) {
      return 'This path has been closed, so nothing more can be added.';
    }
    if (msg.contains('journey_completed')) {
      return 'You have already decided together.';
    }
    if (msg.contains('stage_locked')) {
      return 'This opens once you are both ready to move on from the Intro.';
    }
    if (msg.contains('journey_closed')) {
      return 'This path has been closed, so nothing more can be added.';
    }
    if (msg.contains('journey_completed')) {
      return 'You have already decided together.';
    }

    if (e is PostgrestException) return e.message;
    return 'Something went wrong. Check your connection and try again.';
  }
}