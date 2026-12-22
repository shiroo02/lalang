/// Validasi sisi UI (bukan logika backend).
class Validators {
  Validators._();

  static String? required(String? value, {String field = 'Kolom ini'}) {
    if (value == null || value.trim().isEmpty) return '$field wajib diisi';
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email wajib diisi';
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(value.trim())) return 'Format email tidak valid';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Kata sandi wajib diisi';
    if (value.length < 6) return 'Kata sandi minimal 6 karakter';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Konfirmasi kata sandi wajib diisi';
    if (value != original) return 'Kata sandi tidak sama';
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nomor WhatsApp wajib diisi';
    }
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 9 || digits.length > 14) {
      return 'Nomor WhatsApp tidak valid';
    }
    return null;
  }

  static String? price(String? value, {required String field}) {
    if (value == null || value.trim().isEmpty) return '$field wajib diisi';
    return null;
  }

  /// Harga maks tidak boleh lebih kecil dari harga min.
  static String? maxPrice(String? value, String minText) {
    final base = price(value, field: 'Harga maks');
    if (base != null) return base;
    final min = int.tryParse(minText.replaceAll('.', ''));
    final max = int.tryParse(value!.replaceAll('.', ''));
    if (min != null && max != null && max < min) return 'Maks harus ≥ min';
    return null;
  }
}
