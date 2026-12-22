import 'models/user_role.dart';

enum AuthDestination { admin, customer, provider, roleMismatch }

/// Menentukan ke mana pengguna diarahkan setelah masuk, berdasarkan peran dari
/// SERVER (`profiles.role`) — bukan dari email atau kode aplikasi.
///
/// Aturan:
/// 1. Akun admin SELALU ke dashboard admin, apa pun peran yang dipilih di
///    layar Pilih Peran.
/// 2. Pelanggan dan Mitra hanya bisa masuk lewat perannya sendiri; jika salah
///    pilih peran, masuk ditolak (roleMismatch) dan sesi ditutup.
/// 3. Peran tak dikenal ditolak — tidak pernah jatuh ke admin.
class AuthResolver {
  AuthResolver._();

  static AuthDestination resolve({
    required String serverRole,
    required UserRole chosenRole,
  }) {
    switch (serverRole) {
      case 'admin':
        return AuthDestination.admin;
      case 'mitra':
        return chosenRole == UserRole.provider
            ? AuthDestination.provider
            : AuthDestination.roleMismatch;
      case 'customer':
        return chosenRole == UserRole.customer
            ? AuthDestination.customer
            : AuthDestination.roleMismatch;
      default:
        return AuthDestination.roleMismatch;
    }
  }

  /// Memulihkan sesi (tanpa pilihan peran): ikuti peran dari server.
  /// Peran tak dikenal diperlakukan sebagai pelanggan (hak paling rendah).
  static AuthDestination destinationFor(String serverRole) {
    switch (serverRole) {
      case 'admin':
        return AuthDestination.admin;
      case 'mitra':
        return AuthDestination.provider;
      default:
        return AuthDestination.customer;
    }
  }
}
