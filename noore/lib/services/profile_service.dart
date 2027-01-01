import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileService {
  SupabaseClient get _c => Supabase.instance.client;
  static const _bucket = 'avatars';

  /// Apni profile (nahi bani to null).
  Future<Map<String, dynamic>?> fetch() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) return null;
    return await _c.from('profiles').select().eq('id', uid).maybeSingle();
  }

  Future<void> save({
    required String fullName,
    required int age,
    required String gender,
    required String city,
    required String education,
    required String profession,
    required String bio,
  }) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) throw const AuthException('Please log in again.');
    await _c.from('profiles').upsert({
      'id': uid,
      'full_name': fullName,
      'age': age,
      'gender': gender,
      'city': city,
      'education': education,
      'profession': profession,
      'bio': bio,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  /// Photo upload karke path profile mein save karta hai.
  Future<void> uploadPhoto(Uint8List bytes) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) throw const AuthException('Please log in again.');
    final path = '$uid/avatar.jpg';
    await _c.storage.from(_bucket).uploadBinary(
      path,
      bytes,
      fileOptions: const FileOptions(
        upsert: true,
        contentType: 'image/jpeg',
      ),
    );

    final existing = await fetch();
    final data = <String, dynamic>{
      'id': uid,
      'photo_url': path,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (existing == null || existing['full_name'] == null) {
      data['full_name'] = existing?['full_name'] ?? '';
    }

    await _c.from('profiles').upsert(data);
  }

  /// Private photo dekhne ke liye 1 ghante ka temporary link.
  Future<String?> signedPhotoUrl(String? path) async {
    if (path == null || path.isEmpty) return null;
    return _c.storage.from(_bucket).createSignedUrl(path, 3600);
  }

  /// 10% account + 7 text fields x 10% + photo 20% = 100%
  static double completion(Map<String, dynamic>? p) {
    if (p == null) return 0.1;
    const keys = [
      'full_name', 'age', 'gender', 'city', 'education', 'profession', 'bio'
    ];
    var filled = 0;
    for (final k in keys) {
      final v = p[k];
      if (v != null && v.toString().trim().isNotEmpty) filled++;
    }
    final hasPhoto = (p['photo_url'] ?? '').toString().isNotEmpty;
    return 0.1 + filled * 0.1 + (hasPhoto ? 0.2 : 0);
  }
}