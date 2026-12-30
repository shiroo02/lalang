import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/backend/auth_service.dart';
import '../../../core/backend/backend.dart';
import 'admin_format.dart';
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

  /// Menghapus semua foto satu akun (folder pertama = id akun): akun yang sudah
  /// dihapus admin, atau akun sendiri sebelum dihapus pemiliknya.
  /// Boleh diulang: hanya berkas yang masih tersisa yang diproses.
  static Future<void> deleteUserPhotos(String userId,
      {SupabaseStorageClient? storage}) async {
    // Tanpa id, daftar berkas akan berisi folder SEMUA akun.
    if (userId.isEmpty) throw ArgumentError.value(userId, 'userId');
    for (final name in const ['lapak-photos', 'news-photos']) {
      final bucket = (storage ?? _c.storage).from(name);
      // Daftar dibatasi per halaman; ulangi sampai folder akun kosong.
      while (true) {
        final folders = await bucket.list(path: userId);
        if (folders.isEmpty) break;
        final paths = <String>[
          for (final f in folders)
            for (final file in await bucket.list(path: '$userId/${f.name}'))
              '$userId/${f.name}/${file.name}',
        ];
        // Tanpa izin, Storage tidak memberi galat, hanya tidak menghapus.
        if (paths.isEmpty || (await bucket.remove(paths)).isEmpty) {
          throw const AuthFailure(
              'Foto tidak bisa dihapus: ditolak izin Storage.');
        }
      }
    }
  }

  static const String infoTable = 'info_items';
  static const String categoryTable = 'categories';

  static Future<List<InfoItem>> infos() async {
    final rows = await _c
        .from(infoTable)
        .select()
        .order('created_at', ascending: false);
    return rows.map(InfoItem.fromRow).toList();
  }

  /// Membuat (id kosong) atau memperbarui informasi; mengembalikan id-nya.
  static Future<String> saveInfo(InfoItem item) async {
    final values = {
      'title': item.title,
      'kind': item.type.toLowerCase(),
      'audience': item.audience.toLowerCase(),
      'body': item.body,
      'published': item.published,
      'published_at':
          item.published ? DateTime.now().toUtc().toIso8601String() : null,
    };
    final table = _c.from(infoTable);
    final row = await (item.id.isEmpty
            ? table.insert(values)
            : table.update(values).eq('id', item.id))
        .select('id')
        .single();
    return row['id'] as String;
  }

  static Future<List<CategoryItem>> categories() async {
    final rows =
        await _c.from(categoryTable).select().order('sort_order').order('name');
    return rows.map(CategoryItem.fromRow).toList();
  }

  /// [id] null = kategori baru.
  static Future<void> saveCategory(
      String? id, Map<String, dynamic> values) async {
    final table = _c.from(categoryTable);
    try {
      await (id == null
          ? table.insert(values)
          : table.update(values).eq('id', id));
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AuthFailure('Nama kategori sudah dipakai.');
      }
      rethrow;
    }
  }

  /// Path selalu baru agar ikon lama tidak tertahan di cache browser.
  static Future<void> setCategoryIcon(CategoryItem c, Uint8List png) async {
    final bucket = _c.storage.from('category-icons');
    final path = '${c.id}-${DateTime.now().millisecondsSinceEpoch}.png';
    await bucket.uploadBinary(path, png,
        fileOptions: const FileOptions(contentType: 'image/png'));
    await saveCategory(c.id, {'icon_path': path});
    final old = c.iconPath;
    if (old == null) return;
    try {
      await bucket.remove([old]);
    } catch (_) {
      // Ikon baru sudah terpasang; berkas lama hanya menjadi sisa.
    }
  }

  /// Menghapus satu baris dan mengembalikan isinya utuh, untuk "Urungkan".
  static Future<Map<String, dynamic>> deleteRow(String table, String id) =>
      _c.from(table).delete().eq('id', id).select().single();

  static Future<void> restoreRow(String table, Map<String, dynamic> row) =>
      _c.from(table).insert(row);

  /// Angka ringkasan dari server (kunci: lihat RPC `admin_dashboard`).
  static Future<Map<String, int>> dashboard() async =>
      Map<String, int>.from(await _c.rpc<dynamic>('admin_dashboard') as Map);

  /// Satu nilai per hari (WITA), dari [from] sampai [to].
  static Future<List<int>> trend(
      TrendMetric metric, DateTime from, DateTime to) async {
    final rows = await _c.rpc<dynamic>('admin_trend', params: {
      'p_metric': metric.dbName,
      'p_from': AdminFormat.iso(from),
      'p_to': AdminFormat.iso(to),
    }) as List;
    return [for (final r in rows) (r as Map)['value'] as int];
  }

  static Future<List<ActivityEntry>> activity() async {
    final rows = await _c
        .from('admin_activity')
        .select('text, created_at')
        .order('created_at', ascending: false);
    return rows.map(ActivityEntry.fromRow).toList();
  }

  /// [format]: 'pdf' | 'xlsx'.
  static Future<void> logExport(String format) =>
      _c.rpc<void>('admin_log_export', params: {'p_format': format});
}
