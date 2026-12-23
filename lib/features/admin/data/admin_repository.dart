import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/backend/backend.dart';
import 'admin_models.dart';

/// Data & tindakan admin di Supabase. Hak akses ditegakkan server (RLS dan
/// pemeriksaan `is_admin()` di setiap RPC).
///
/// shortcut: tiap daftar maksimal 1000 baris (batas bawaan Supabase), pakai
/// `range()` bila datanya melewati itu.
class AdminRepository {
  AdminRepository._();

  static SupabaseClient get _c => Backend.client;

  static Future<List<LapakSubmission>> submissions() async {
    // Tanpa petunjuk FK, `profiles` ambigu (owner_id dan decided_by).
    final rows = await _c
        .from('lapak')
        .select('id, seq, owner_id, name, type, whatsapp, address, lat, lon, '
            'is_open, status, decision_note, decided_at, created_at, '
            'owner:profiles!lapak_owner_id_fkey(full_name), '
            'category:categories(name, grp), '
            'photos:lapak_photos(path, position)')
        .order('created_at', ascending: false);
    return rows.map(LapakSubmission.fromRow).toList();
  }

  static Future<void> decideLapak(String id, bool approve, String note) =>
      _c.rpc<void>('admin_decide_lapak',
          params: {'p_lapak': id, 'p_approve': approve, 'p_note': note});

  static Future<List<ContentReport>> reports() async {
    final rows = await _c
        .from('reports')
        .select('id, seq, kind, reason, note, status, decision_note, '
            'created_at, '
            'news:lapak_news(title, body, hidden, created_at, lapak(name)), '
            'review:reviews(author_name, rating, body, hidden, created_at, '
            'lapak(name))')
        .order('created_at', ascending: false);
    return rows.map(ContentReport.fromRow).toList();
  }

  static Future<void> resolveReport(String id, bool hide, String note) =>
      _c.rpc<void>('admin_resolve_report',
          params: {'p_report': id, 'p_hide': hide, 'p_note': note});

  static Future<List<AdminUser>> users() async {
    final rows = await _c
        .from('profiles')
        .select('id, full_name, email, role, status, restriction_reason')
        .inFilter('role', ['customer', 'mitra'])
        .order('created_at', ascending: false);
    return rows.map(AdminUser.fromRow).toList();
  }

  static Future<void> setRestricted(
          String id, bool restricted, String reason) =>
      _c.rpc<void>('admin_set_restricted', params: {
        'p_user': id,
        'p_restricted': restricted,
        'p_reason': reason,
      });

  static Future<void> deleteUser(String id, String reason) =>
      _c.rpc<void>('admin_delete_user',
          params: {'p_user': id, 'p_reason': reason});
}
