import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'backend.dart';
import 'remote_profile.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

enum SignUpOutcome { signedIn, needsEmailConfirmation }

/// Semua urusan akun lewat Supabase Auth. Peran dibaca dari tabel `profiles`
/// di server — tidak pernah dari input pengguna.
class AuthService {
  AuthService._();

  static SupabaseClient get _c => Backend.client;

  static Session? get currentSession => _c.auth.currentSession;

  static Future<RemoteProfile> fetchProfile(String userId) async {
    final row =
        await _c.from('profiles').select().eq('id', userId).maybeSingle();
    if (row == null) {
      throw const AuthFailure('Profil akun tidak ditemukan. Hubungi admin.');
    }
    return RemoteProfile.fromRow(row);
  }

  static Future<RemoteProfile> signIn({
    required String email,
    required String password,
  }) async {
    final res = await _c.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = res.user;
    if (user == null) throw const AuthFailure('Gagal masuk. Coba lagi.');
    return fetchProfile(user.id);
  }

  /// [role]: 'customer' atau 'mitra'. Server menolak/mengabaikan nilai lain
  /// (peran admin tidak pernah bisa dipilih dari aplikasi).
  static Future<(SignUpOutcome, RemoteProfile?)> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? whatsapp,
  }) async {
    final res = await _c.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'full_name': fullName.trim(),
        'role': role,
        if (whatsapp != null && whatsapp.isNotEmpty) 'whatsapp': whatsapp,
      },
    );
    final user = res.user;
    if (user == null) throw const AuthFailure('Pendaftaran gagal. Coba lagi.');

    // Tanpa sesi = Supabase meminta konfirmasi email dulu.
    if (res.session == null) return (SignUpOutcome.needsEmailConfirmation, null);
    return (SignUpOutcome.signedIn, await fetchProfile(user.id));
  }

  static Future<void> signOut() => _c.auth.signOut();

  // Web: tautan email kembali ke alamat aplikasi ini. Mobile: Site URL Supabase.
  static Future<void> sendPasswordReset(String email) => _c.auth
      .resetPasswordForEmail(email.trim(), redirectTo: kIsWeb ? Uri.base.origin : null);

  /// Sandi baru dari tautan reset (sesi pemulihan aktif). `null` = berhasil.
  static Future<String?> setNewPassword(String next) async {
    try {
      await _c.auth.updateUser(UserAttributes(password: next));
      return null;
    } catch (e) {
      return messageFor(e);
    }
  }

  /// Memverifikasi sandi lama, lalu mengganti. `null` = berhasil.
  static Future<String?> changePassword({
    required String email,
    required String current,
    required String next,
  }) async {
    try {
      await _c.auth.signInWithPassword(email: email.trim(), password: current);
    } on AuthException {
      return 'Kata sandi saat ini salah.';
    } catch (e) {
      return messageFor(e);
    }
    try {
      await _c.auth.updateUser(UserAttributes(password: next));
      return null;
    } catch (e) {
      return messageFor(e);
    }
  }

  /// Pesan kesalahan ramah (bahasa Indonesia).
  static String messageFor(Object error) {
    if (error is AuthFailure) return error.message;

    if (error is AuthException) {
      final m = error.message.toLowerCase();
      if (m.contains('invalid login credentials')) {
        return 'Email atau kata sandi salah.';
      }
      if (m.contains('email not confirmed')) {
        return 'Email belum dikonfirmasi. Cek kotak masuk emailmu.';
      }
      if (m.contains('already registered') || m.contains('already been registered')) {
        return 'Email ini sudah terdaftar. Silakan masuk.';
      }
      if (m.contains('rate limit') || m.contains('too many')) {
        return 'Terlalu banyak percobaan. Coba lagi beberapa menit lagi.';
      }
      if (m.contains('password should be') || m.contains('weak password')) {
        return 'Kata sandi terlalu lemah. Gunakan kombinasi yang lebih panjang.';
      }
      if (m.contains('same password') || m.contains('different from the old')) {
        return 'Kata sandi baru harus berbeda dari yang lama.';
      }
      return 'Autentikasi gagal. Coba lagi.';
    }

    if (error is PostgrestException) {
      if (error.message.contains('row-level security')) {
        return 'Akunmu tidak bisa melakukan tindakan ini.';
      }
      // Pesan dari RAISE EXCEPTION di database sudah berbahasa Indonesia.
      return error.message;
    }

    final text = error.toString();
    if (text.contains('SocketException') ||
        text.contains('ClientException') ||
        text.contains('Failed host lookup') ||
        text.contains('XMLHttpRequest')) {
      return 'Tidak bisa terhubung ke server. Periksa koneksi internet.';
    }
    return 'Terjadi kesalahan. Coba lagi.';
  }
}
