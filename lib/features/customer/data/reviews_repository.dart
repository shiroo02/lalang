import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/backend/auth_service.dart';
import '../../../core/backend/backend.dart';
import '../models/review.dart';

/// Ulasan di Supabase (tabel `reviews`, satu per pengguna per lapak).
class ReviewsRepository {
  ReviewsRepository._();

  static SupabaseClient get _c => Backend.client;

  static const String _columns =
      'id, lapak_id, user_id, author_name, rating, body, hidden, created_at';

  static String get _uid {
    final id = _c.auth.currentUser?.id;
    if (id == null) {
      throw const AuthFailure('Sesi berakhir. Silakan masuk ulang.');
    }
    return id;
  }

  /// Ulasan yang tampil untuk satu lapak, terbaru di atas.
  static Future<List<Review>> forLapak(String lapakId) async {
    final rows = await _c
        .from('reviews')
        .select(_columns)
        .eq('lapak_id', lapakId)
        .eq('hidden', false)
        .order('created_at', ascending: false);
    return rows.map(Review.fromRow).toList();
  }

  /// Ulasan yang ditulis akun ini, termasuk yang disembunyikan admin.
  static Future<List<Review>> mine() async {
    final rows = await _c
        .from('reviews')
        .select(_columns)
        .eq('user_id', _uid)
        .order('created_at', ascending: false);
    return rows.map(Review.fromRow).toList();
  }

  /// Nama penulis diisi server dari profil.
  static Future<void> add({
    required String lapakId,
    required int rating,
    required String text,
  }) async {
    try {
      await _c.from('reviews').insert({
        'lapak_id': lapakId,
        'user_id': _uid,
        'rating': rating,
        'body': text,
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AuthFailure('Kamu sudah memberi ulasan untuk lapak ini.');
      }
      rethrow;
    }
  }
}
