import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/screen_header.dart';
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

  String _stage(double p) {
    if (p < 0.34) return 'Memeriksa area';
    if (p < 0.78) return 'Mencocokkan jenis usaha';
    return 'Menyiapkan hasil';
  }

  @override
  Widget build(BuildContext context) {
    final params = widget.params;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          const ScreenHeader(
            showBack: true,
            title: 'Sedang memindai',
            subtitle: 'Coblong, Bandung',
            trailing: _PinTile(),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                child: Column(
                  children: [
                    const Text(
                      'Mencari yang dekat...',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Usaha lokal di sekitarmu sedang dipindai.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 340),
                      child: RadarView(
                        sweep: _sweep,
                        pulse: _pulse,
                        progress: _progressCurve,
                        categories: params.categories,
                        radiusLabel: params.radiusLabel,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Progres
                    AnimatedBuilder(
                      animation: _progressCurve,
                      builder: (_, __) {
                        final p = _progressCurve.value;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _stage(p),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                                Text(
                                  '${(p * 100).round()}%',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: p,
                                minHeight: 8,
                                backgroundColor: const Color(0xFFE6EDF7),
                                valueColor: const AlwaysStoppedAnimation(
                                  AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Area diperiksa → cocokkan filter → siapkan hasil',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Ringkasan pengaturan
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            params.summary,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ScanFilterChips(categories: params.categories),
                          const SizedBox(height: 12),
                          const Text(
                            'Berpusat di lokasi kamu · Coblong, Bandung',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Batalkan scan'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PinTile extends StatelessWidget {
  const _PinTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(Icons.pin_drop_outlined, color: AppColors.primary),
    );
  }
}
