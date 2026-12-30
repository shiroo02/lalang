import 'package:flutter/material.dart';

import '../core/backend/auth_service.dart';
import '../core/backend/remote_profile.dart';
import '../core/config/app_config.dart';
import '../core/session/profile_store.dart';
import '../core/session/session_store.dart';
import '../features/admin/data/admin_repository.dart';
import '../features/admin/data/admin_store.dart';
import '../features/admin/presentation/admin_shell.dart';
import '../features/auth/auth_resolver.dart';
import '../features/auth/models/user_role.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/auth/presentation/screens/welcome_screen.dart';
import '../features/customer/data/notifications_store.dart';
import '../features/customer/presentation/screens/customer_shell.dart';
import '../features/mitra/data/lapak_store.dart';
import '../features/mitra/presentation/screens/mitra_shell.dart';
import '../features/news/data/news_store.dart';
import '../features/customer/data/discovery_store.dart';
import '../features/customer/data/favorites_store.dart';

class RegisterResult {
  const RegisterResult.ok()
      : error = null,
        needsConfirmation = false;
  const RegisterResult.failed(String this.error) : needsConfirmation = false;
  const RegisterResult.confirm()
      : error = null,
        needsConfirmation = true;

  final String? error;
  final bool needsConfirmation;

  bool get success => error == null && !needsConfirmation;
}

/// Navigasi lintas-alur: masuk, daftar, mode tamu, keluar.
class AppNavigator {
  AppNavigator._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static void _replaceAll(BuildContext context, Widget screen) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => screen),
      (route) => false,
    );
  }

  /// Menghapus data milik pengguna sebelumnya.
  static void _resetUserData() {
    NotificationsStore.instance.reset();
    NewsStore.instance.resetMutes();
    FavoritesStore.instance.reset();
    DiscoveryStore.instance.reset();
    LapakStore.instance.reset();
    AdminStore.instance.reset();
    ProfileStore.instance.reset();
  }

  /// Menyiapkan sesi untuk profil dari server dan mengembalikan layar
  /// utamanya. Dipakai setelah masuk/daftar dan saat memulihkan sesi.
  static Widget openSession(RemoteProfile profile, AuthDestination dest) {
    _resetUserData();
    ProfileStore.instance.applyRemote(profile);

    switch (dest) {
      case AuthDestination.admin:
        SessionStore.instance.signIn(admin: true);
        AdminStore.instance.load();
        return const AdminShell();
      case AuthDestination.provider:
        SessionStore.instance.signIn();
        LapakStore.instance.load(); // lapak milik akun ini dari server
        return const MitraShell();
      case AuthDestination.customer:
        SessionStore.instance.signIn();
        FavoritesStore.instance.load(); // favorit milik akun ini dari server
        NotificationsStore.instance.load();
        NewsStore.instance.loadMutes();
        return const CustomerShell();
    }
  }

  /// Satu-satunya jalur "Masuk". Mengembalikan `null` jika berhasil, atau
  /// pesan kesalahan. Tujuan ditentukan peran dari SERVER; pengguna tidak
  /// memilih peran saat masuk (lihat [AuthResolver]).
  static Future<String?> signIn(
    BuildContext context, {
    required String email,
    required String password,
  }) async {
    try {
      final profile = await AuthService.signIn(email: email, password: password);

      if (profile.isRestricted) {
        await AuthService.signOut();
        final reason = (profile.restrictionReason ?? '').trim();
        return reason.isEmpty
            ? 'Akunmu sedang dibatasi. Hubungi admin untuk bantuan.'
            : 'Akunmu sedang dibatasi: $reason';
      }

      if (!context.mounted) return null;
      final dest = AuthResolver.destinationFor(profile.role);
      _replaceAll(context, openSession(profile, dest));
      return null;
    } catch (e) {
      return AuthService.messageFor(e);
    }
  }

  /// Daftar akun baru. Peran akun ('customer' / 'mitra') ditentukan dari
  /// [role]; admin tidak bisa dibuat dari sini. Jika [openApp] false, sesi
  /// disiapkan tetapi layar tidak berpindah (dipakai alur pendaftaran Mitra).
  static Future<RegisterResult> register(
    BuildContext context, {
    required UserRole role,
    required String fullName,
    required String email,
    required String password,
    String? whatsapp,
    bool openApp = true,
  }) async {
    try {
      final (outcome, profile) = await AuthService.signUp(
        email: email,
        password: password,
        fullName: fullName,
        role: role == UserRole.provider ? 'mitra' : 'customer',
        whatsapp: whatsapp,
      );
      if (outcome == SignUpOutcome.needsEmailConfirmation || profile == null) {
        return const RegisterResult.confirm();
      }

      final dest = AuthResolver.destinationFor(profile.role);
      final home = openSession(profile, dest);
      if (openApp && context.mounted) _replaceAll(context, home);
      return const RegisterResult.ok();
    } catch (e) {
      return RegisterResult.failed(AuthService.messageFor(e));
    }
  }

  /// Masuk ke aplikasi utama (dipakai setelah Mitra mengajukan lapak pertama).
  static void enterApp(BuildContext context, UserRole role) {
    SessionStore.instance.signIn();
    _replaceAll(
      context,
      role == UserRole.provider ? const MitraShell() : const CustomerShell(),
    );
  }

  /// Pelanggan masuk tanpa akun (mode tamu, fitur dibatasi).
  static void enterAsGuest(BuildContext context) {
    SessionStore.instance.signOut();
    _resetUserData();
    _replaceAll(context, const CustomerShell());
  }

  /// Keluar: tutup sesi di server, kembali ke layar awal.
  static Future<void> signOut(BuildContext context) async {
    // Status lokal lebih dulu agar pendengar sesi tidak menavigasi dua kali.
    SessionStore.instance.signOut();
    _resetUserData();
    try {
      if (AppConfig.isConfigured) await AuthService.signOut();
    } catch (_) {
      // Tetap keluar secara lokal walau jaringan bermasalah.
    }
    if (!context.mounted) return;
    _replaceAll(context, const WelcomeScreen());
  }

  /// Menghapus akun sendiri secara permanen, lalu keluar. Mengembalikan `null`
  /// jika berhasil, atau pesan kesalahan (akun tetap masuk).
  ///
  /// Status dicek sebelum apa pun dihapus: akun yang dibatasi ditolak server,
  /// jadi fotonya tidak boleh terlanjur hilang.
  /// Foto dihapus LEBIH DULU: bila gagal, akunnya masih ada dan bisa dicoba
  /// lagi. Urutan sebaliknya bisa meninggalkan foto publik tanpa pemilik.
  static Future<String?> deleteAccount(BuildContext context) async {
    final id = ProfileStore.instance.id;
    if (id == null) return 'Sesi tidak ditemukan. Silakan masuk ulang.';
    var photosTouched = false;
    try {
      if (await AuthService.isRestricted(id)) {
        return 'Akunmu sedang dibatasi. Hubungi admin.';
      }
      photosTouched = ProfileStore.instance.role == 'mitra';
      await AdminRepository.deleteUserPhotos(id);
      await AuthService.deleteAccount();
    } catch (e) {
      final message = AuthService.messageFor(e);
      return photosTouched
          ? '$message Sebagian foto mungkin sudah terhapus.'
          : message;
    }
    if (context.mounted) await signOut(context);
    return null;
  }

  /// Sesi berakhir dari sisi server (token kedaluwarsa / keluar di tempat
  /// lain): kembalikan ke layar awal.
  static void handleRemoteSignOut() {
    if (!SessionStore.instance.isLoggedIn) return;
    SessionStore.instance.signOut();
    _resetUserData();
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  /// Dari mode tamu: buka layar Masuk (tumpuk, bisa kembali ke mode tamu).
  static void openLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  /// Dari mode tamu: buka layar Daftar.
  static void openRegister(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RegisterScreen(role: UserRole.customer),
      ),
    );
  }
}
