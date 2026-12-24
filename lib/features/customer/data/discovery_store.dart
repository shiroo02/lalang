import 'package:flutter/foundation.dart';

import '../../../core/backend/auth_service.dart';
import '../../../core/lbs/location_service.dart';
import '../models/umkm.dart';
import 'umkm_repository.dart';

enum FeedStatus { loading, ready, needsLocation, error }

/// Isi Beranda pelanggan: lapak terdekat dari server, dibagi per kelompok
/// (Toko, UMKM, Jasa). Radius ditentukan server: tamu 1 km, pengguna login
/// sampai 10 km.
class DiscoveryStore extends ChangeNotifier {
  DiscoveryStore._();

  static final DiscoveryStore instance = DiscoveryStore._();

  /// Radius pencarian untuk Beranda (meter).
  static const int feedRadiusM = 5000;

  FeedStatus _status = FeedStatus.loading;
  String? _error;
  List<Umkm> _toko = const [];
  List<Umkm> _umkm = const [];
  List<Umkm> _jasa = const [];
  DateTime? _loadedAt;
  int _epoch = 0;

  FeedStatus get status => _status;
  String? get error => _error;

  /// Kapan isi terakhir berhasil dimuat.
  DateTime? get loadedAt => _loadedAt;
  List<Umkm> get toko => _toko;
  List<Umkm> get umkm => _umkm;
  List<Umkm> get jasa => _jasa;

  /// Memuat ulang. Memakai lokasi terakhir; jika belum ada, mencoba GPS
  /// (tanpa memunculkan dialog izin). Tanpa lokasi → [FeedStatus.needsLocation].
  ///
  /// [keepContent]: isi yang sudah tampil dibiarkan selama memuat (tarik untuk
  /// segarkan), tidak diganti tampilan memuat.
  Future<void> refresh({bool keepContent = false}) async {
    final epoch = ++_epoch;
    if (!keepContent) _status = FeedStatus.loading;
    if (_status != FeedStatus.error) _error = null;
    notifyListeners();

    try {
      var loc = LocationStore.instance.last;
      if (loc == null) {
        loc = await const LocationService().currentIfPermitted();
        if (loc != null) LocationStore.instance.update(loc);
      }
      if (epoch != _epoch) return;
      if (loc == null) {
        _status = FeedStatus.needsLocation;
        _error = null;
        notifyListeners();
        return;
      }

      final all = await UmkmRepository.nearby(
        lat: loc.latitude,
        lon: loc.longitude,
        radiusM: feedRadiusM,
      );
      if (epoch != _epoch) return;

      List<Umkm> group(String g, int n) =>
          [for (final u in all) if (u.category.dbGroup == g) u].take(n).toList();
      _toko = group('toko', 3);
      _umkm = group('umkm', 4);
      _jasa = group('jasa', 3);
      _status = FeedStatus.ready;
      _loadedAt = DateTime.now();
      _error = null;
    } catch (e) {
      if (epoch != _epoch) return;
      _error = AuthService.messageFor(e);
      _status = FeedStatus.error;
    }
    notifyListeners();
  }

  void reset() {
    _epoch++;
    _toko = const [];
    _umkm = const [];
    _jasa = const [];
    _loadedAt = null;
    _status = FeedStatus.loading;
    _error = null;
    notifyListeners();
  }
}
