import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/lalang_logo_mark.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/backend/auth_service.dart';
import '../../data/lapak_repository.dart';
import '../../models/lapak_stats.dart';
import '../../data/lapak_store.dart';
import '../../models/lapak.dart';
import '../widgets/bar_chart_card.dart';

enum StatsRange {
  days7('7 Hari Terakhir', '7 hari terakhir'),
  days30('30 Hari Terakhir', '30 hari terakhir');

  const StatsRange(this.label, this.footerLabel);

  final String label;
  final String footerLabel;
}

/// Tab "Statistik" untuk Mitra.
/// TODO: implement backend — ambil data statistik dari Supabase.
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  List<Lapak> get _lapaks => LapakStore.instance.items;
  String? _selectedId;
  StatsRange _range = StatsRange.days7;

  LapakStats? _stats;
  String? _statsFor;
  bool _statsLoading = false;
  String? _statsError;

  /// Memuat statistik 30 hari lapak [id] dari server.
  Future<void> _loadStats(String id) async {
    if (!mounted) return;
    setState(() {
      _statsLoading = true;
      _statsError = null;
    });
    try {
      final stats = await LapakRepository.fetchStats(id);
      if (!mounted || _statsFor != id) return;
      setState(() {
        _stats = stats;
        _statsLoading = false;
      });
    } catch (e) {
      if (!mounted || _statsFor != id) return;
      setState(() {
        _statsError = AuthService.messageFor(e);
        _statsLoading = false;
      });
    }
  }

  /// Lapak terpilih (belum dipilih / sudah dihapus → lapak pertama).
  Lapak? get _selected {
    final lapaks = _lapaks;
    if (lapaks.isEmpty) return null;
    return lapaks.firstWhere(
      (l) => l.id == _selectedId,
      orElse: () => lapaks.first,
    );
  }

  @override
  void initState() {
    super.initState();
    LapakStore.instance.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    LapakStore.instance.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _pickLapak() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Pilih lapak',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              for (final l in _lapaks)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.storefront_outlined,
                      color: AppColors.primary),
                  title: Text(
                    l.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  trailing: l.id == _selected?.id
                      ? const Icon(Icons.check_circle, color: AppColors.primary)
                      : null,
                  onTap: () => Navigator.pop(ctx, l.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (id != null && mounted) setState(() => _selectedId = id);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    if (selected == null) {
      return const Scaffold(
        backgroundColor: AppColors.pageBg,
        body: Column(
          children: [
            ScreenHeader(
              title: 'Statistik Performa Usaha',
              subtitle: 'Lalang · Lihat jangkauan usaha Anda',
              titleSize: 24,
            ),
            Expanded(
              child: Center(
                child: Text(
                  'Belum ada lapak untuk ditampilkan statistiknya.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (_statsFor != selected.id) {
      _statsFor = selected.id;
      _stats = null;
      final id = selected.id;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadStats(id));
    }
    final stats = _stats ?? LapakStats.zero;
    final is7 = _range == StatsRange.days7;
    final series = is7 ? stats.daily : stats.weekly;
    final totalViews = series.fold<int>(0, (a, b) => a + b);
    final routeClicks = is7 ? stats.routeClicks7 : stats.routeClicks30;
    final waClicks = is7 ? stats.waClicks7 : stats.waClicks30;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          ScreenHeader(
            title: 'Statistik Performa Usaha',
            subtitle: 'Lalang · Lihat jangkauan usaha Anda',
            titleSize: 24,
            trailing: const LalangLogoMark(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                if (_statsLoading) const LinearProgressIndicator(minHeight: 3),
                if (_statsError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Statistik gagal dimuat. $_statsError',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _loadStats(selected.id),
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  ),

                // Pilih lapak
                Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: _pickLapak,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 18,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.storefront_outlined,
                              color: AppColors.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              selected.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          const Icon(Icons.keyboard_arrow_down,
                              color: AppColors.textSecondary),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Periode
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    PopupMenuButton<StatsRange>(
                      onSelected: (r) => setState(() => _range = r),
                      itemBuilder: (_) => [
                        for (final r in StatsRange.values)
                          PopupMenuItem(value: r, child: Text(r.label)),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_month_outlined,
                                size: 18, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Text(
                              _range.label,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const Icon(Icons.keyboard_arrow_down,
                                size: 18, color: AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                    const Text(
                      'Data contoh',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                BarChartCard(
                  title: is7 ? 'Profil dilihat per hari' : 'Profil dilihat per minggu',
                  unit: 'Kunjungan',
                  labels: is7 ? stats.dailyLabels : stats.weeklyLabels,
                  values: series,
                ),
                const SizedBox(height: 14),

                _StatCard(
                  icon: Icons.visibility_outlined,
                  label: 'Total Profil Dilihat',
                  value: totalViews,
                ),
                const SizedBox(height: 12),
                _StatCard(
                  icon: Icons.alt_route,
                  label: 'Permintaan Rute Navigasi',
                  value: routeClicks,
                ),
                const SizedBox(height: 12),
                _StatCard(
                  icon: Icons.chat_bubble_outline,
                  label: 'Interaksi Chat WhatsApp',
                  value: waClicks,
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'Total interaksi untuk ${_range.footerLabel} · Data contoh',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: AppColors.navy,
              ),
            ),
          ),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
