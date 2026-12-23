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
}
