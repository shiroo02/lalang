import 'package:flutter/foundation.dart';

/// Status sesi pengguna (sementara di memori).
/// TODO: implement backend — ganti dengan sesi Supabase Auth.
class SessionStore extends ChangeNotifier {
  SessionStore._();

  static final SessionStore instance = SessionStore._();

  bool _loggedIn = false;
  bool _isAdmin = false;

  bool get isLoggedIn => _loggedIn;
  bool get isGuest => !_loggedIn;

  /// `true` hanya jika sesi dibuka lewat jalur masuk admin (AppNavigator).
  bool get isAdmin => _loggedIn && _isAdmin;

  /// [admin] hanya boleh `true` dari AppNavigator.enterAdmin.
  void signIn({bool admin = false}) {
    _loggedIn = true;
    _isAdmin = admin;
    notifyListeners();
  }

  void signOut() {
    _loggedIn = false;
    _isAdmin = false;
    notifyListeners();
  }
}

/// Batas fitur untuk pengguna tanpa akun (tamu).
class GuestLimits {
  GuestLimits._();

  /// Radius scan tetap untuk tamu (meter). Pengguna login bebas 100 m – 4 km.
  static const int scanRadiusMeters = 1000;
}
