import 'package:flutter/foundation.dart';

import '../../../core/lbs/location_service.dart';
import '../../../core/session/session_store.dart';
import '../../../core/utils/formatters.dart';
import '../../news/data/news_store.dart';
import '../models/app_notification.dart';
import '../models/umkm.dart';
import 'umkm_repository.dart';
import 'favorites_store.dart';

/// Daftar notifikasi pelanggan (di memori), menggabungkan:
/// kabar dari lapak favorit (yang tidak dibisukan), ulasan terposting,
/// lapak baru di sekitar (radius 1 km), dan sambutan.
/// TODO: implement backend — notifikasi dari Supabase / push notification.
class NotificationsStore extends ChangeNotifier {
  NotificationsStore._() {
    _items.add(_welcome());
    // Teruskan perubahan sumber kabar & favorit ke pendengar notifikasi.
    NewsStore.instance.addListener(notifyListeners);
    FavoritesStore.instance.addListener(notifyListeners);
  }

  static final NotificationsStore instance = NotificationsStore._();

  /// Patokan "di sekitarmu" untuk notifikasi lapak baru (meter).
  static const int nearbyRadiusMeters = 1000;

  /// Usaha dianggap baru jika mulai buka dalam sekian hari terakhir.
  static const int newWithinDays = 7;

  final List<AppNotification> _items = [];
  final Set<String> _nearbyNotified = {};
  final Set<String> _readNews = {};
  int _seq = 0;

  AppNotification _welcome() => AppNotification(
        id: 'welcome',
        kind: NotificationKind.welcome,
        title: 'Selamat Datang di Lalang',
        body: 'Temukan UMKM dan jasa lokal di sekitarmu.',
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
        unread: true,
      );

  /// Kabar dari lapak yang disimpan dan tidak dibisukan (khusus yang login).
  List<AppNotification> _newsNotifications() {
    if (!SessionStore.instance.isLoggedIn) return const [];
    final news = NewsStore.instance;
    return [
      for (final n in news.all)
        if (FavoritesStore.instance.isFavorite(n.umkmId) &&
            !news.isMuted(n.umkmId))
          AppNotification(
            id: 'news_${n.id}',
            kind: NotificationKind.lapakNews,
            title: n.title,
            body: '${n.lapakName} baru mengabarkan: ${n.body}',
            createdAt: n.publishedAt,
            umkmId: n.umkmId,
            newsId: n.id,
            thumbAsset: n.photoAssets.isNotEmpty ? n.photoAssets.first : null,
            thumbBytes: n.photos.isNotEmpty ? n.photos.first : null,
            unread: !_readNews.contains(n.id),
          ),
    ];
  }

  /// Terbaru di atas.
  List<AppNotification> get items {
    final list = [..._items, ..._newsNotifications()];
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  int get unreadCount => items.where((n) => n.unread).length;

  void markRead(String id) {
    if (id.startsWith('news_')) {
      if (_readNews.add(id.substring(5))) notifyListeners();
      return;
    }
    final i = _items.indexWhere((n) => n.id == id);
    if (i == -1 || !_items[i].unread) return;
    _items[i] = _items[i].copyWith(unread: false);
    notifyListeners();
  }

  /// Dipanggil setelah ulasan berhasil dikirim.
  void addReviewPosted(Umkm umkm) {
    _items.add(
      AppNotification(
        id: 'review_${++_seq}',
        kind: NotificationKind.reviewPosted,
        title: 'Ulasan Berhasil Diposting!',
        body: 'Ulasanmu untuk ${umkm.name} sudah tampil.',
        createdAt: DateTime.now(),
        umkmId: umkm.id,
        unread: true,
      ),
    );
    notifyListeners();
  }

  /// Membuat notifikasi untuk lapak BARU (disetujui dalam [newWithinDays] hari)
  /// yang berada dalam radius [nearbyRadiusMeters] dari [location], dari data
  /// server. Tiap lapak hanya sekali.
  Future<void> syncNearby(UserLocation? location) async {
    if (location == null) return;

    try {
      final list = await UmkmRepository.nearby(
        lat: location.latitude,
        lon: location.longitude,
        radiusM: nearbyRadiusMeters,
      );

      var added = false;
      final now = DateTime.now();
      for (final u in list) {
        final approved = u.approvedAt;
        if (approved == null) continue;
        if (now.difference(approved).inDays > newWithinDays) continue;
        if (!_nearbyNotified.add(u.id)) continue;

        _items.add(
          AppNotification(
            id: 'nearby_${u.id}',
            kind: NotificationKind.newNearby,
            title: 'Lapak Baru di Sekitarmu',
            body: '${u.name} baru buka di radius '
                '${Formatters.meters(nearbyRadiusMeters)} dari lokasimu.',
            createdAt: approved,
            umkmId: u.id,
            unread: true,
          ),
        );
        added = true;
      }
      if (added) notifyListeners();
    } catch (_) {
      // Diam: notifikasi ini tambahan, bukan fitur utama.
    }
  }

  /// Dipanggil saat keluar akun / masuk sebagai tamu.
  void reset() {
    _items
      ..clear()
      ..add(_welcome());
    _nearbyNotified.clear();
    _readNews.clear();
    notifyListeners();
  }
}
