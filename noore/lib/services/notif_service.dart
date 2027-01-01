import 'package:supabase_flutter/supabase_flutter.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.matchId,
    required this.read,
    required this.at,
  });
  final String id;
  final String kind;
  final String title;
  final String body;
  final String? matchId;
  final bool read;
  final DateTime at;

  factory AppNotification.fromMap(Map<String, dynamic> m) => AppNotification(
    id: m['id'].toString(),
    kind: (m['kind'] ?? '').toString(),
    title: (m['title'] ?? '').toString(),
    body: (m['body'] ?? '').toString(),
    matchId: m['match_id']?.toString(),
    read: m['read'] == true,
    at: DateTime.tryParse(
        (m['updated_at'] ?? m['created_at'] ?? '').toString())
        ?.toLocal() ??
        DateTime.now(),
  );
}

class NotifService {
  SupabaseClient get _c => Supabase.instance.client;

  Stream<List<AppNotification>> stream() {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) return Stream<List<AppNotification>>.empty();
    return _c
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', uid)
        .order('updated_at', ascending: false)
        .limit(50)
        .map((rows) => rows.map(AppNotification.fromMap).toList());
  }


  Future<void> markRead(String id) async {
    await _c.from('notifications').update({'read': true}).eq('id', id);
  }

  Future<void> markAllRead() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) return;
    await _c
        .from('notifications')
        .update({'read': true})
        .eq('user_id', uid)
        .eq('read', false);
  }
}