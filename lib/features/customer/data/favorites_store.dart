import 'package:flutter/foundation.dart';

import '../../../core/backend/auth_service.dart';
import '../../../core/lbs/location_service.dart';
import '../../../core/session/session_store.dart';
import '../models/umkm.dart';
import 'umkm_repository.dart';

/// Lapak favorit pengguna (tabel `favorites`), dipakai bersama oleh Home,
/// Detail Lapak, dan Tersimpan. Tamu (belum login) selalu kosong.
class FavoritesStore extends ChangeNotifier {
  FavoritesStore._();

  static final FavoritesStore instance = FavoritesStore._();

  final Set<String> _ids = {};
  List<Umkm> _items = const [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;
  int _epoch = 0;

  bool get _loggedIn => SessionStore.instance.isLoggedIn;

  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;

  bool isFavorite(String id) => _loggedIn && _ids.contains(id);

  /// Daftar lapak favorit (kosong untuk tamu).
  List<Umkm> get items => _loggedIn ? _items : const [];

  /// Memuat favorit dari server (id + data lapaknya).
  Future<void> load() async {
    if (!_loggedIn) return;
    final epoch = ++_epoch;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final ids = await UmkmRepository.favoriteIds();
      final loc = LocationStore.instance.last;
      final items = await UmkmRepository.byIds(
        ids,
        lat: loc?.latitude,
        lon: loc?.longitude,
      );
      if (epoch != _epoch) return;
      _ids
        ..clear()
        ..addAll(ids);
      _items = items;
      _loaded = true;
    } catch (e) {
      if (epoch != _epoch) return;
      _error = AuthService.messageFor(e);
    } finally {
      if (epoch == _epoch) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  /// Simpan / hapus dari favorit. Tampilan berubah langsung; jika server
  /// menolak, perubahan dibatalkan. Mengembalikan pesan kesalahan atau `null`.
  Future<String?> toggle(String id) async {
    if (!_loggedIn) return null; // tamu tidak bisa menyimpan

    final wasFavorite = _ids.contains(id);
    if (wasFavorite) {
      _ids.remove(id);
      _items = [
        for (final u in _items)
          if (u.id != id) u,
      ];
    } else {
      _ids.add(id);
    }
    notifyListeners();

    try {
      if (wasFavorite) {
        await UmkmRepository.removeFavorite(id);
      } else {
        await UmkmRepository.addFavorite(id);
        load(); // isi ulang daftar agar kartu lapak yang baru disimpan muncul
      }
      return null;
    } catch (e) {
      if (wasFavorite) {
        _ids.add(id);
      } else {
        _ids.remove(id);
      }
      notifyListeners();
      return AuthService.messageFor(e);
    }
  }

  void reset() {
    _epoch++;
    _ids.clear();
    _items = const [];
    _loading = false;
    _loaded = false;
    _error = null;
    notifyListeners();
  }
}
