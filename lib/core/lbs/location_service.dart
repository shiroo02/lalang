import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// Penyebab gagalnya pengambilan lokasi.
enum LocationFailure {
  /// GPS / layanan lokasi perangkat mati.
  serviceDisabled,

  /// Pengguna menolak izin (masih bisa diminta lagi).
  permissionDenied,

  /// Pengguna menolak permanen — hanya bisa diubah lewat pengaturan aplikasi.
  permissionDeniedForever,

  /// Sinyal GPS tidak didapat dalam batas waktu.
  timeout,

  unknown,
}

/// Titik lokasi pengguna (dipisah dari tipe Position agar UI tidak
/// bergantung langsung pada package geolocator).
class UserLocation {
  const UserLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.timestamp,
    this.isManual = false,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final DateTime timestamp;

  /// `true` = dipilih pengguna di peta, bukan dari GPS.
  final bool isManual;
}

sealed class LocationResult {
  const LocationResult();
}

class LocationSuccess extends LocationResult {
  const LocationSuccess(this.location);

  final UserLocation location;
}

class LocationError extends LocationResult {
  const LocationError(this.failure);

  final LocationFailure failure;

  /// Pesan siap tampil ke pengguna.
  String get message {
    switch (failure) {
      case LocationFailure.serviceDisabled:
        return 'GPS belum aktif. Aktifkan GPS untuk memindai UMKM di sekitarmu.';
      case LocationFailure.permissionDenied:
        return 'Izin lokasi ditolak. Izinkan akses lokasi agar Lalang bisa '
            'menemukan usaha terdekat.';
      case LocationFailure.permissionDeniedForever:
        return 'Izin lokasi diblokir. Buka pengaturan aplikasi untuk '
            'mengizinkan akses lokasi.';
      case LocationFailure.timeout:
        return 'Lokasi belum didapat. Coba lagi di tempat dengan sinyal GPS '
            'yang lebih baik.';
      case LocationFailure.unknown:
        return 'Terjadi kendala saat membaca lokasi. Silakan coba lagi.';
    }
  }
}

/// Membungkus package `geolocator`: cek GPS → cek/minta izin → ambil posisi.
/// Tidak pernah melempar exception; semua kegagalan dikembalikan sebagai
/// [LocationError].
class LocationService {
  const LocationService();

  Future<LocationResult> getCurrentLocation({
    Duration timeout = const Duration(seconds: 15),
  }) async {
    try {
      // 1. Layanan lokasi (GPS) harus menyala
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationError(LocationFailure.serviceDisabled);
      }

      // 2. Cek izin; jika belum diputuskan, minta ke pengguna
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationError(LocationFailure.permissionDenied);
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationError(LocationFailure.permissionDeniedForever);
      }

      // 3. Ambil posisi saat ini
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      );

      final location = UserLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
        timestamp: position.timestamp,
      );
      LocationStore.instance.update(location);
      return LocationSuccess(location);
    } on TimeoutException {
      return const LocationError(LocationFailure.timeout);
    } on LocationServiceDisabledException {
      return const LocationError(LocationFailure.serviceDisabled);
    } on PermissionDeniedException {
      return const LocationError(LocationFailure.permissionDenied);
    } catch (_) {
      return const LocationError(LocationFailure.unknown);
    }
  }

  /// Lokasi saat ini TANPA memunculkan dialog izin: hanya jika GPS menyala dan
  /// izin sudah diberikan sebelumnya. Selain itu mengembalikan null.
  Future<UserLocation?> currentIfPermitted() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final result = await getCurrentLocation();
      return result is LocationSuccess ? result.location : null;
    } catch (_) {
      return null;
    }
  }

  /// Membuka pengaturan GPS perangkat (untuk [LocationFailure.serviceDisabled]).
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  /// Membuka pengaturan aplikasi (untuk
  /// [LocationFailure.permissionDeniedForever]).
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}

/// Lokasi terakhir yang berhasil diketahui (dipakai bersama, mis. oleh
/// notifikasi "lapak baru di sekitarmu").
class LocationStore extends ChangeNotifier {
  LocationStore._();

  static final LocationStore instance = LocationStore._();

  UserLocation? _last;

  UserLocation? get last => _last;

  String get label => switch (_last) {
        null => 'Pilih lokasi',
        UserLocation(isManual: true) => 'Titik pilihanmu',
        _ => 'Lokasi saat ini',
      };

  void update(UserLocation location) {
    _last = location;
    notifyListeners();
  }
}
