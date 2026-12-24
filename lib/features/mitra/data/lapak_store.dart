import 'package:flutter/foundation.dart';

import '../../../core/backend/auth_service.dart';
import '../models/lapak.dart';
import 'lapak_repository.dart';

/// Aturan bisnis lapak Mitra (juga ditegakkan di server).
class LapakRules {
  LapakRules._();

  /// Jumlah maksimum lapak per akun.
  static const int maxPerAccount = 3;

  /// `true`: lapak yang belum disetujui (menunggu / ditolak) tidak bisa dibuka.
  static const bool requireApprovalToOpen = true;
}

/// Daftar lapak milik Mitra yang sedang masuk. Sumber data: Supabase;
/// objek ini adalah salinan di memori untuk tampilan (Home, Lapak Saya,
/// Statistik). Semua perubahan ditulis ke server dulu, baru memperbarui salinan.
class LapakStore extends ChangeNotifier {
  LapakStore._();

  static final LapakStore instance = LapakStore._();

  List<Lapak> _items = const [];
  bool _loading = false;
  bool _loaded = false;
  DateTime? _loadedAt;
  String? _error;
  int _epoch = 0; // untuk mengabaikan hasil muat yang sudah usang

  List<Lapak> get items => List.unmodifiable(_items);
  bool get loading => _loading;
  bool get loaded => _loaded;

  /// Kapan daftar terakhir berhasil dimuat dari server.
  DateTime? get loadedAt => _loadedAt;
  String? get error => _error;

  bool get canAdd => _items.length < LapakRules.maxPerAccount;

  Lapak? byId(String id) {
    for (final l in _items) {
      if (l.id == id) return l;
    }
    return null;
  }

  /// Memuat lapak milik akun yang sedang masuk dari server.
  Future<void> load() async {
    final epoch = ++_epoch;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final list = await LapakRepository.fetchMine();
      if (epoch != _epoch) return;
      _items = list;
      _loaded = true;
      _loadedAt = DateTime.now();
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

  /// Membuat lapak baru (status awal: menunggu verifikasi). Melempar
  /// exception jika gagal — tangkap di pemanggil.
  Future<Lapak> create(LapakInput input) async {
    final lapak = await LapakRepository.create(input);
    _items = [..._items, lapak];
    notifyListeners();
    return lapak;
  }

  /// Menyimpan perubahan lapak. Lapak yang ditolak otomatis diajukan ulang.
  Future<Lapak> save(Lapak current, LapakInput input) async {
    final lapak = await LapakRepository.update(current, input);
    _items = [for (final l in _items) l.id == lapak.id ? lapak : l];
    notifyListeners();
    return lapak;
  }

  /// Hanya satu lapak yang boleh buka: membuka satu menutup yang lain
  /// (ditegakkan di server). Mengembalikan pesan kesalahan atau `null`.
  Future<String?> setOpen(String id, bool open) async {
    try {
      await LapakRepository.setOpen(id, open);
    } catch (e) {
      return AuthService.messageFor(e);
    }
    _items = [
      for (final l in _items)
        open
            ? l.copyWith(isOpen: l.id == id)
            : (l.id == id ? l.copyWith(isOpen: false) : l),
    ];
    notifyListeners();
    return null;
  }

  Future<String?> remove(Lapak lapak) async {
    try {
      await LapakRepository.delete(lapak);
    } catch (e) {
      return AuthService.messageFor(e);
    }
    _items = [
      for (final l in _items)
        if (l.id != lapak.id) l,
    ];
    notifyListeners();
    return null;
  }

  /// Memindahkan titik lapak tetap.
  Future<String?> updateLocation(String id, double lat, double lon) async {
    try {
      await LapakRepository.updateFixedLocation(id, lat, lon);
    } catch (e) {
      return AuthService.messageFor(e);
    }
    final lapak = byId(id);
    if (lapak != null) {
      _items = [
        for (final l in _items)
          l.id == id ? lapak.copyWith(latitude: lat, longitude: lon) : l,
      ];
      notifyListeners();
    }
    return null;
  }

  /// Live GPS lapak keliling: kirim posisi terbaru ke server.
  Future<String?> pushLiveLocation(String id, double lat, double lon) async {
    try {
      await LapakRepository.pushLiveLocation(id, lat, lon);
    } catch (e) {
      return AuthService.messageFor(e);
    }
    final lapak = byId(id);
    if (lapak != null) {
      _items = [
        for (final l in _items)
          l.id == id ? lapak.copyWith(latitude: lat, longitude: lon) : l,
      ];
      notifyListeners();
    }
    return null;
  }

  /// Akun Mitra baru: mulai dari daftar kosong.
  void startNewAccount() {
    _epoch++;
    _items = const [];
    _loaded = true;
    _loadedAt = null;
    _loading = false;
    _error = null;
    notifyListeners();
  }

  /// Kosongkan (saat keluar akun).
  void reset() {
    _epoch++;
    _items = const [];
    _loaded = false;
    _loadedAt = null;
    _loading = false;
    _error = null;
    notifyListeners();
  }
}
