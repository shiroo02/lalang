/// Statistik performa satu lapak.
class LapakStats {
  const LapakStats({
    required this.daily,
    required this.weekly,
    required this.routeClicks7,
    required this.waClicks7,
    required this.routeClicks30,
    required this.waClicks30,
    this.dailyLabels = const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'],
    this.weeklyLabels = const ['Mg 1', 'Mg 2', 'Mg 3', 'Mg 4'],
  });

  /// Profil dilihat per hari (7 hari terakhir, terlama dulu).
  final List<int> daily;
  final List<String> dailyLabels;

  /// Profil dilihat per minggu (4 minggu terakhir, terlama dulu).
  final List<int> weekly;
  final List<String> weeklyLabels;

  final int routeClicks7;
  final int waClicks7;
  final int routeClicks30;
  final int waClicks30;

  /// Statistik kosong (lapak baru yang belum punya data).
  static const LapakStats zero = LapakStats(
    daily: [0, 0, 0, 0, 0, 0, 0],
    weekly: [0, 0, 0, 0],
    routeClicks7: 0,
    waClicks7: 0,
    routeClicks30: 0,
    waClicks30: 0,
  );
}
