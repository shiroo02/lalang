enum AuthDestination { admin, customer, provider }

/// Menentukan ke mana pengguna diarahkan setelah masuk, daftar, atau memulihkan
/// sesi, berdasarkan peran dari SERVER (`profiles.role`), bukan dari email,
/// pilihan pengguna, atau kode aplikasi.
class AuthResolver {
  AuthResolver._();

  /// Peran tak dikenal diperlakukan sebagai pelanggan (hak paling rendah),
  /// tidak pernah jatuh ke admin.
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
