import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/backend/auth_service.dart';
import '../../../core/backend/backend.dart';
import '../../admin/data/admin_models.dart' show ReportKind;

/// Mengirim laporan kabar/ulasan ke tabel `reports` (antrean Moderasi admin).
class ReportRepository {
  ReportRepository._();

  static Future<void> submit({
    required ReportKind kind,
    required String targetId,
    required String reason,
    required String note,
  }) async {
    final c = Backend.client;
    final uid = c.auth.currentUser?.id;
    if (uid == null) {
      throw const AuthFailure('Sesi berakhir. Silakan masuk ulang.');
    }
    try {
      await c.from('reports').insert({
        'kind': kind.name,
        kind == ReportKind.news ? 'news_id' : 'review_id': targetId,
        'reporter_id': uid,
        'reason': reason,
        'note': note.isEmpty ? null : note,
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AuthFailure('Kamu sudah melaporkan ini sebelumnya.');
      }
      rethrow;
    }
  }
}
