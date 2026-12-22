import 'package:flutter/foundation.dart';

import '../../../core/backend/auth_service.dart';
import '../../../core/lbs/location_service.dart';
import '../../../core/session/session_store.dart';
import '../../../core/utils/formatters.dart';
import '../models/app_notification.dart';
import '../models/umkm.dart';
import 'umkm_repository.dart';
import 'notifications_repository.dart';

/// Daftar notifikasi pelanggan: kabar dari lapak favorit (tabel
/// `notifications`), ditambah yang hanya di perangkat selama aplikasi terbuka:
/// ulasan terposting, lapak baru di sekitar (radius 1 km), dan sambutan.
class NotificationsStore extends ChangeNotifier {
  NotificationsStore._() {
    _items.add(_welcome());
  }

  static final NotificationsStore instance = NotificationsStore._();

  /// Patokan "di sekitarmu" untuk notifikasi lapak baru (meter).
  static const int nearbyRadiusMeters = 1000;

  /// Usaha dianggap baru jika mulai buka dalam sekian hari terakhir.
  static const int newWithinDays = 7;

  final List<AppNotification> _items = [];
  final Set<String> _nearbyNotified = {};
  List<AppNotification> _news = const [];
  String? _error;
  int _epoch = 0;
  int _seq = 0;

  /// Pesan jika notifikasi dari server gagal dimuat.
  String? get error => _error;

  AppNotification _welcome() => AppNotification(
        id: 'welcome',
        kind: NotificationKind.welcome,
        title: 'Selamat Datang di Lalang',
        body: 'Temukan UMKM dan jasa lokal di sekitarmu.',
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
        unread: true,
      );

  /// Memuat notifikasi kabar milik akun ini dari server.
  Future<void> load() async {
    if (!SessionStore.instance.isLoggedIn) return;
    final epoch = ++_epoch;
    try {
      final news = await NotificationsRepository.latest();
      if (epoch != _epoch) return; // akun sudah berganti
      _news = news;
      _error = null;
    } catch (e) {
      if (epoch != _epoch) return;
      _error = AuthService.messageFor(e);
    }
    notifyListeners();
  }

  /// Terbaru di atas.
  List<AppNotification> get items {
    final list = [..._items, ..._news];
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  int get unreadCount => items.where((n) => n.unread).length;

  void markRead(String id) {
    if (_news.any((n) => n.id == id && n.unread)) {
      _news = [
        for (final n in _news) n.id == id ? n.copyWith(unread: false) : n,
      ];
      notifyListeners();
      // Gagal disimpan: muncul lagi sebagai belum dibaca saat dimuat ulang.
      NotificationsRepository.markRead(id).ignore();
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
    _epoch++;
    _news = const [];
    _error = null;
    notifyListeners();
  }
}
