import 'package:flutter/foundation.dart';

import '../backend/auth_service.dart';
import '../backend/backend.dart';
import '../backend/remote_profile.dart';

/// Profil pengguna yang sedang masuk. Sumber data: tabel `profiles` di server;
/// objek ini hanya salinan di memori untuk tampilan.
class ProfileStore extends ChangeNotifier {
  ProfileStore._();

  static final ProfileStore instance = ProfileStore._();

  String? _id;
  String _role = '';
  String _name = '';
  String _email = '';
  String _whatsapp = '';

  // Khusus Mitra: alamat & titik lokasi bawaan (titik awal saat tambah lapak).
  String _address = '';
  double? _defaultLat;
  double? _defaultLon;

  String? get id => _id;

  /// 'customer' | 'mitra' | 'admin' (dari server).
  String get role => _role;
  String get name => _name;
  String get email => _email;
  String get whatsapp => _whatsapp;
  String get address => _address;
  double? get defaultLat => _defaultLat;
  double? get defaultLon => _defaultLon;

  /// Nama depan untuk sapaan ("Ranif Selamat" -> "Ranif").
  String get firstName {
    final parts = _name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? _name : parts.first;
  }

  /// Menerapkan profil dari server (setelah masuk / daftar / pulihkan sesi).
  void applyRemote(RemoteProfile p) {
    _id = p.id;
    _role = p.role;
    _name = p.fullName;
    _email = p.email;
    _whatsapp = p.whatsapp ?? '';
    _address = p.address ?? '';
    _defaultLat = p.defaultLat;
    _defaultLon = p.defaultLon;
    notifyListeners();
  }

  /// Simpan perubahan ke server, lalu perbarui salinan lokal.
  /// Mengembalikan `null` jika berhasil, atau pesan kesalahan.
  Future<String?> save({
    String? name,
    String? whatsapp,
    String? address,
    double? defaultLat,
    double? defaultLon,
  }) async {
    final id = _id;
    if (id == null) return 'Sesi tidak ditemukan. Silakan masuk ulang.';

    final changes = <String, dynamic>{
      if (name != null && name.trim().isNotEmpty) 'full_name': name.trim(),
      if (whatsapp != null) 'whatsapp': whatsapp.isEmpty ? null : whatsapp,
      if (address != null) 'address': address.isEmpty ? null : address,
      if (defaultLat != null && defaultLon != null) ...{
        'default_lat': defaultLat,
        'default_lon': defaultLon,
      },
    };
    if (changes.isEmpty) return null;

    try {
      await Backend.client.from('profiles').update(changes).eq('id', id);
    } catch (e) {
      return AuthService.messageFor(e);
    }

    update(
      name: name,
      whatsapp: whatsapp,
      address: address,
      defaultLat: defaultLat,
      defaultLon: defaultLon,
    );
    return null;
  }

  /// Memperbarui salinan lokal saja (tanpa ke server).
  void update({
    String? name,
    String? email,
    String? whatsapp,
    String? address,
    double? defaultLat,
    double? defaultLon,
  }) {
    if (name != null && name.isNotEmpty) _name = name;
    if (email != null && email.isNotEmpty) _email = email;
    if (whatsapp != null) _whatsapp = whatsapp;
    if (address != null) _address = address;
    if (defaultLat != null && defaultLon != null) {
      _defaultLat = defaultLat;
      _defaultLon = defaultLon;
    }
    notifyListeners();
  }

  /// Kosongkan (saat keluar akun / mode tamu).
  void reset() {
    _id = null;
    _role = '';
    _name = '';
    _email = '';
    _whatsapp = '';
    _address = '';
    _defaultLat = null;
    _defaultLon = null;
    notifyListeners();
  }
}
