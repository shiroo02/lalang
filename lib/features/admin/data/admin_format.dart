/// Format tanggal & angka untuk tampilan admin.
class AdminFormat {
  AdminFormat._();

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  static const List<String> _monthsLong = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  /// Urutan hari pada minggu Minggu–Sabtu.
  static const List<String> dayNames = [
    'Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab',
  ];

  static const List<String> dayNamesLong = [
    'Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu',
  ];

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// 2026-11-21 (mudah diurutkan di Excel)
  static String iso(DateTime t) => '${t.year}-${_two(t.month)}-${_two(t.day)}';

  /// "15–21 November 2026" atau "29 Oktober – 4 November 2026".
  static String weekRange(DateTime start) {
    final end = DateTime(start.year, start.month, start.day + 6);
    final sm = _monthsLong[start.month - 1];
    final em = _monthsLong[end.month - 1];
    if (start.year != end.year) {
      return '${start.day} $sm ${start.year} – ${end.day} $em ${end.year}';
    }
    if (start.month != end.month) {
      return '${start.day} $sm – ${end.day} $em ${end.year}';
    }
    return '${start.day}–${end.day} $em ${end.year}';
  }

  /// 09.45
  static String hm(DateTime t) => '${_two(t.hour)}.${_two(t.minute)}';

  /// 21 Nov, 08.40
  static String short(DateTime t) =>
      '${t.day} ${_months[t.month - 1]}, ${hm(t)}';

  /// 21 Nov 2026, 08.40
  static String long(DateTime t) =>
      '${t.day} ${_months[t.month - 1]} ${t.year}, ${hm(t)}';

  /// 1248 -> 1.248
  static String number(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}
