import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/backend/auth_service.dart';
import '../../data/umkm_repository.dart';
import '../../models/scan_params.dart';
import '../../models/umkm.dart';
import '../widgets/radar_view.dart';
import '../widgets/scan_filter_chips.dart';
import 'scan_results_screen.dart';

class ScanningAnimationScreen extends StatefulWidget {
  const ScanningAnimationScreen({super.key, required this.params});

  final ScanParams params;

  @override
  State<ScanningAnimationScreen> createState() =>
      _ScanningAnimationScreenState();
}

class _ScanningAnimationScreenState extends State<ScanningAnimationScreen>
    with TickerProviderStateMixin {
  late final AnimationController _sweep;
  late final AnimationController _pulse;
  late final AnimationController _progress;
  late final Animation<double> _progressCurve;

  @override
  void initState() {
    super.initState();

    // Sapuan radar berputar terus
    _sweep = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    // Gelombang denyut dari pusat
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    // Pencarian ke server berjalan bersamaan dengan animasi (±4,5 detik).
    _search = _fetch()..ignore();

    // Animasi pemindaian
    _progress = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4500),
    );
    _progressCurve = CurvedAnimation(parent: _progress, curve: Curves.easeInOut);
    _progress.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) _goToResults();
    });
    _progress.forward();
  }

  late final Future<List<Umkm>> _search;

  /// Lapak dalam radius scan (dihitung server), lalu disaring menurut jenis
  /// usaha yang dipilih.
  Future<List<Umkm>> _fetch() async {
    final p = widget.params;
    final all = await UmkmRepository.nearby(
      lat: p.userLat,
      lon: p.userLon,
      radiusM: p.radiusMeters.round(),
    );
    final ids = {for (final c in p.categories) c.id};
    return ids.isEmpty
        ? all
        : [
            for (final u in all)
              if (ids.contains(u.category.id)) u,
          ];
  }

  Future<void> _goToResults() async {
    final List<Umkm> results;
    try {
      results = await _search;
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AuthService.messageFor(e))),
      );
      Navigator.pop(context);
      return;
    }
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ScanResultsScreen(params: widget.params, results: results),
      ),
    );
  }

  @override
  void dispose() {
    _sweep.dispose();
    _pulse.dispose();
    _progress.dispose();
    super.dispose();
  }

  /// (nama tahap, batas akhir kemajuannya)
  static const List<(String, double)> _stages = [
    ('Memeriksa area', 0.34),
    ('Mencocokkan jenis usaha', 0.78),
    ('Menyiapkan hasil', 1),
  ];

  @override
  Widget build(BuildContext context) {
    final params = widget.params;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.primaryLight, Colors.white],
          ),
        ),
        width: double.infinity,
        height: double.infinity,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              children: [
                _SummaryPill(params.summary),
                const SizedBox(height: 6),
                const Text(
                  'Berpusat di titik pencarianmu',
                  style:
                      TextStyle(fontSize: AppText.caption, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: RadarView(
                    sweep: _sweep,
                    pulse: _pulse,
                    progress: _progressCurve,
                    categories: params.categories,
                    radiusLabel: params.radiusLabel,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Mencari yang dekat...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppText.title,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Usaha lokal di sekitarmu sedang dipindai.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(fontSize: AppText.body, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                ScanFilterChips(categories: params.categories),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: AnimatedBuilder(
                    animation: _progressCurve,
                    builder: (_, __) => Column(
                      children: [
                        for (var i = 0; i < _stages.length; i++)
                          _StageRow(
                            label: _stages[i].$1,
                            start: i == 0 ? 0 : _stages[i - 1].$2,
                            end: _stages[i].$2,
                            progress: _progressCurve.value,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Batalkan scan',
                    style: TextStyle(
                      fontSize: AppText.body,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: Colors.black26,
      shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_on_outlined,
                size: 18, color: AppColors.accentOrange),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: AppText.body,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu tahap pemindaian: selesai, sedang berjalan (dengan persen), menunggu.
class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.label,
    required this.start,
    required this.end,
    required this.progress,
  });

  final String label;
  final double start;
  final double end;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final done = progress >= end;
    final active = !done && progress >= start;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done
                  ? AppColors.successLight
                  : active
                      ? AppColors.primaryLight
                      : AppColors.fieldFill,
            ),
            child: active
                ? CircularProgressIndicator(
                    value: (progress - start) / (end - start),
                    strokeWidth: 2,
                  )
                : Icon(
                    done ? Icons.check : Icons.schedule,
                    size: 16,
                    color: done ? AppColors.success : AppColors.textSecondary,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: AppText.body,
                fontWeight: done || active ? FontWeight.w600 : FontWeight.w400,
                color: active
                    ? AppColors.primary
                    : done
                        ? AppColors.navy
                        : AppColors.textSecondary,
              ),
            ),
          ),
          if (active)
            Text(
              '${(progress * 100).round()}%',
              style: const TextStyle(
                fontSize: AppText.caption,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }
}
