import 'package:flutter/material.dart';

import '../../../../core/backend/auth_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/pull_refresh.dart';
import '../../data/lapak_repository.dart';
import '../../data/lapak_store.dart';
import '../../models/lapak.dart';
import '../../models/lapak_stats.dart';
import '../widgets/bar_chart.dart';
import '../widgets/choice_pill.dart';
import '../widgets/lapak_picker.dart';
import '../widgets/section_card.dart';
import '../widgets/stat_tiles.dart';

enum StatsRange {
  days7('7 Hari Terakhir', '7 hari terakhir'),
  days30('30 Hari Terakhir', '30 hari terakhir');

  const StatsRange(this.label, this.footerLabel);

  final String label;
  final String footerLabel;
}

/// Tab "Statistik" untuk Mitra.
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

  Future<void> _refresh() {
    final id = _selected?.id;
    return Future.wait([
      LapakStore.instance.load(),
      if (id != null) _loadStats(id),
    ]);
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

  Future<void> _pickLapak(Lapak current) async {
    final id = await showLapakPicker(
      context,
      title: 'Pilih lapak',
      currentId: current.id,
    );
    if (id != null && mounted) setState(() => _selectedId = id);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    if (selected != null && _statsFor != selected.id) {
      _statsFor = selected.id;
      _stats = null;
      final id = selected.id;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadStats(id));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: PullRefresh(
        onRefresh: _refresh,
        child: Column(
          children: [
            const LalangHero(
              trailing: SizedBox.shrink(), // judulnya butuh lebar penuh
              title: Text('Statistik Performa Usaha'),
              subtitle: 'Lihat jangkauan usaha Anda',
            ),
            if (selected == null)
              const ElevatedFormCard(
                child: EmptyState(
                  icon: Icons.bar_chart,
                  title: 'Belum ada lapak untuk ditampilkan statistiknya.',
                ),
              )
            else
              ..._content(selected),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(Lapak selected) {
    final stats = _stats ?? LapakStats.zero;
    final is7 = _range == StatsRange.days7;
    final series = is7 ? stats.daily : stats.weekly;
    final popular = [..._lapaks]..sort((a, b) => b.views.compareTo(a.views));

    return [
      ElevatedFormCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LapakField(name: selected.name, onTap: () => _pickLapak(selected)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in StatsRange.values)
                  ChoicePill(
                    label: r.label,
                    selected: r == _range,
                    onTap: () => setState(() => _range = r),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            if (_statsLoading && _stats == null)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(minHeight: 3),
              ),
            if (_statsError != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Statistik gagal dimuat. $_statsError',
                      style: const TextStyle(
                        fontSize: AppText.body,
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
            BarChart(
              title: is7
                  ? 'Profil dilihat per hari'
                  : 'Profil dilihat per minggu (4 minggu terakhir)',
              unit: 'Kunjungan',
              labels: is7 ? stats.dailyLabels : stats.weeklyLabels,
              values: series,
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          children: [
            StatTiles(
              views: is7 ? stats.views7 : stats.views30,
              routeClicks: is7 ? stats.routeClicks7 : stats.routeClicks30,
              waClicks: is7 ? stats.waClicks7 : stats.waClicks30,
              labels: const [
                'Total Profil Dilihat',
                'Permintaan Rute Navigasi',
                'Interaksi Chat WhatsApp',
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Total interaksi untuk ${_range.footerLabel}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: AppText.caption,
                color: AppColors.textSecondary,
              ),
            ),
            if (popular.length > 1) ...[
              const SizedBox(height: 16),
              SectionCard(
                title: 'Lapak terpopuler',
                subtitle: '7 hari terakhir',
                child: Column(
                  children: [
                    for (final (i, l) in popular.indexed)
                      _PopularRow(rank: i + 1, lapak: l),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}

/// Kolom pilihan lapak yang membuka sheet.
class _LapakField extends StatelessWidget {
  const _LapakField({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.fieldFill,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.storefront_outlined, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: AppText.body,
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
    );
  }
}

/// Peringkat lapak menurut jumlah dilihat.
class _PopularRow extends StatelessWidget {
  const _PopularRow({required this.rank, required this.lapak});

  final int rank;
  final Lapak lapak;

  @override
  Widget build(BuildContext context) {
    final first = rank == 1;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: first ? AppColors.primary : AppColors.primaryLight,
            foregroundColor: first ? Colors.white : AppColors.primary,
            child: Text(
              '$rank',
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lapak.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${lapak.views} Dilihat · ${lapak.waClicks} Klik WA',
                  style: const TextStyle(
                    fontSize: AppText.caption,
                    color: AppColors.textSecondary,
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
