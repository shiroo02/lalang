import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final fromEnd = digits.length - i;
    buffer.write(digits[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buffer.write('.');
  }
  return buffer.toString();
}

/// Mengubah "10000" menjadi "10.000" saat mengetik.
class ThousandsSeparatorFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();

    final text = _groupThousands(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class Formatters {
  Formatters._();

  /// 6:00 -> "06.00"
  static String time(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h.$m';
  }

  /// 300 -> "300 m", 1000 -> "1 km", 1500 -> "1,5 km"
  static String meters(int m) {
    if (m < 1000) return '$m m';
    if (m % 1000 == 0) return '${m ~/ 1000} km';
    return '${(m / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  /// 4.9 -> "4,9"
  static String rating(double r) => r.toStringAsFixed(1).replaceAll('.', ',');

  /// 10000 -> "Rp 10.000"
  static String rupiah(int value) => 'Rp ${_groupThousands(value.toString())}';

  /// (10000, 35000) -> "Rp 10.000–Rp 35.000"
  static String priceRange(int min, int max) => '${rupiah(min)}–${rupiah(max)}';

  /// "Baru saja", "5 menit lalu", "2 jam lalu", "Kemarin", "3 hari lalu"
  static String timeAgo(DateTime time, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(time);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays == 1) return 'Kemarin';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    if (diff.inDays < 14) return 'Seminggu lalu';
    if (diff.inDays < 30) return '${diff.inDays ~/ 7} minggu lalu';
    return '${(diff.inDays / 30).floor()} bulan lalu';
  }
}
