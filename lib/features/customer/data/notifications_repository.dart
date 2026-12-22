import '../../../core/backend/backend.dart';
import '../models/app_notification.dart';

/// Notifikasi kabar di Supabase (tabel `notifications`). Barisnya dibuat
/// trigger database saat Mitra menerbitkan kabar; RLS membatasi ke milik sendiri.
class NotificationsRepository {
  NotificationsRepository._();

  static Future<List<AppNotification>> latest() async {
    final rows = await Backend.client
        .from('notifications')
        .select('id, title, body, lapak_id, news_id, read, created_at, '
            'news:lapak_news(photos:news_photos(path, position))')
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(AppNotification.fromNewsRow).toList();
  }

  static Future<void> markRead(String id) async {
    await Backend.client
        .from('notifications')
        .update({'read': true}).eq('id', id);
  }
}
