import 'package:flutter/foundation.dart';

import '../../../core/backend/auth_service.dart';
import '../models/lapak_news.dart';
import 'news_repository.dart';

/// Kabar Lapak yang sudah terbit + daftar lapak yang kabarnya dibisukan
/// pelanggan; salinan di memori dari tabel `lapak_news` dan `news_mutes`.
class NewsStore extends ChangeNotifier {
  NewsStore._();

  static final NewsStore instance = NewsStore._();

  final List<LapakNews> _items = [];
  final Set<String> _muted = {};
  int _muteEpoch = 0;

  /// Semua kabar, terbaru di atas.
  List<LapakNews> get all {
    final list = [..._items];
    list.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return list;
  }

  List<LapakNews> forUmkm(String umkmId) =>
      [for (final n in all) if (n.umkmId == umkmId) n];

  /// Memuat kabar terbaru satu lapak dari server (menggantikan salinan lokal
  /// lapak itu). Gagal dimuat → salinan lama dibiarkan.
  Future<void> loadForLapak(String lapakId) async {
    try {
      final remote = await NewsRepository.latestFor(lapakId);
      _items.removeWhere((n) => n.umkmId == lapakId);
      _items.addAll(remote);
      notifyListeners();
    } catch (_) {
      // Diam: tampilan memakai data yang sudah ada.
    }
  }

  void publish(LapakNews news) {
    _items.add(news);
    notifyListeners();
  }

  bool isMuted(String umkmId) => _muted.contains(umkmId);

  Future<void> loadMutes() async {
    final epoch = ++_muteEpoch;
    try {
      final ids = await NewsRepository.mutedLapakIds();
      if (epoch != _muteEpoch) return; // akun sudah berganti
      _muted
        ..clear()
        ..addAll(ids);
      notifyListeners();
    } catch (_) {
      // Diam: pengaturan bisukan tetap ditegakkan server.
    }
  }

  /// Mengembalikan `null` jika berhasil, atau pesan kesalahan.
  Future<String?> setMuted(String umkmId, bool muted) async {
    final epoch = ++_muteEpoch;
    try {
      await NewsRepository.setMuted(umkmId, muted);
    } catch (e) {
      return AuthService.messageFor(e);
    }
    if (epoch != _muteEpoch) return null;
    muted ? _muted.add(umkmId) : _muted.remove(umkmId);
    notifyListeners();
    return null;
  }

  /// Dipanggil saat berganti akun.
  void resetMutes() {
    _muteEpoch++;
    _muted.clear();
    notifyListeners();
  }
}
