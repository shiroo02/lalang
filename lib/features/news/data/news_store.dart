import 'package:flutter/foundation.dart';

import '../models/lapak_news.dart';
import 'news_repository.dart';

/// Kabar Lapak yang sudah terbit + daftar lapak yang kabarnya dibisukan
/// pelanggan (di memori).
/// TODO: implement backend — tabel kabar & pengaturan bisukan di Supabase,
/// serta pengiriman notifikasi (push) ke pelanggan yang menyimpan lapak.
class NewsStore extends ChangeNotifier {
  NewsStore._();

  static final NewsStore instance = NewsStore._();

  final List<LapakNews> _items = [];
  final Set<String> _muted = {};
  final Set<String> _hidden = {};
  int _seq = 0;

  /// Semua kabar, terbaru di atas.
  List<LapakNews> get all {
    final list = [..._items.where((n) => !_hidden.contains(n.id))];
    list.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return list;
  }

  List<LapakNews> forUmkm(String umkmId) =>
      [for (final n in all) if (n.umkmId == umkmId) n];

  LapakNews? byId(String id) {
    for (final n in _items) {
      if (n.id == id && !_hidden.contains(id)) return n;
    }
    return null;
  }

  /// Disembunyikan oleh admin (moderasi): tidak tampil di mana pun.
  /// TODO: implement backend — status moderasi di server.
  void hide(String id) {
    if (_hidden.add(id)) notifyListeners();
  }

  bool isHidden(String id) => _hidden.contains(id);

  String newId() => 'news_${++_seq}';

  /// Memuat kabar terbaru satu lapak dari server (menggantikan salinan lokal
  /// lapak itu). Gagal dimuat → salinan lama dibiarkan.
  Future<void> loadForLapak(String lapakId, String lapakName) async {
    try {
      final remote = await NewsRepository.latestFor(
        lapakId: lapakId,
        lapakName: lapakName,
      );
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

  void setMuted(String umkmId, bool muted) {
    final changed = muted ? _muted.add(umkmId) : _muted.remove(umkmId);
    if (changed) notifyListeners();
  }
}
