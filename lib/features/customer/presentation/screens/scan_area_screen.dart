import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/config/app_defaults.dart';
import '../../data/category_store.dart';
import '../../models/business_category.dart';
import '../../models/scan_params.dart';
import '../widgets/category_choice_tile.dart';
import '../widgets/location_off_view.dart';
import '../widgets/login_required_sheet.dart';
import 'scanning_animation_screen.dart';

class ScanAreaScreen extends StatefulWidget {
  const ScanAreaScreen({super.key, this.locationActive = true});

  /// `false` = langsung tampilkan "Lokasi Tidak Aktif" tanpa mencoba GPS
  /// (berguna untuk melihat tampilannya).
  final bool locationActive;

  @override
  State<ScanAreaScreen> createState() => _ScanAreaScreenState();
}

class _ScanAreaScreenState extends State<ScanAreaScreen> {
  static const double _minRadius = 100;
  static const double _maxRadius = 4000;
  static const double _step = 100;

  final _locationService = const LocationService();

  UserLocation? _userLocation;
  bool _isSampleLocation = false;
  late bool _locating = widget.locationActive;
  String? _locationError;

  /// Awalnya semua kategori dipilih (setelah kategori dimuat dari server).
  final Set<String> _selected = {};
  bool _defaultsApplied = false;

  /// Mode tamu: radius dikunci (lihat GuestLimits). Pengguna login bebas
  /// memilih 100 m – 4 km.
  bool get _isGuest => !SessionStore.instance.isLoggedIn;
  late double _radius =
      _isGuest ? GuestLimits.scanRadiusMeters.toDouble() : 1000;

  @override
  void initState() {
    super.initState();
    CategoryStore.instance.addListener(_onCategories);
    CategoryStore.instance.load();
    _applyDefaults();
    if (widget.locationActive) _resolveLocation();
  }

  List<BusinessCategory> get _selectedCategories => [
        for (final c in CategoryStore.instance.scanCategories)
          if (_selected.contains(c.id)) c,
      ];

  String get _locationLabel {
    final loc = _userLocation!;
    if (_isSampleLocation) return 'Titik contoh · Coblong, Bandung';
    return 'Lokasi kamu · ${loc.latitude.toStringAsFixed(4)}, '
        '${loc.longitude.toStringAsFixed(4)}';
  }

  void _showRadiusLocked() {
    LoginRequiredSheet.show(
      context,
      icon: Icons.radar,
      title: 'Radius scan terkunci',
      message:
          'Tamu dibatasi radius ${Formatters.meters(GuestLimits.scanRadiusMeters)}. '
          'Masuk atau daftar untuk memilih radius 100 m – 4 km.',
    );
  }

  void _toggle(BusinessCategory c, bool value) {
    setState(() => value ? _selected.add(c.id) : _selected.remove(c.id));
  }

  /// Ambil lokasi GPS. Jika GPS mati / izin diblokir permanen dan
  /// [openSettingsOnFailure] true, arahkan pengguna ke pengaturan.
  Future<void> _resolveLocation({bool openSettingsOnFailure = false}) async {
    setState(() {
      _locating = true;
      _locationError = null;
    });

    final result = await _locationService.getCurrentLocation();
    if (!mounted) return;

    switch (result) {
      case LocationSuccess(:final location):
        setState(() {
          _userLocation = location;
          _isSampleLocation = false;
          _locating = false;
        });
      case LocationError(:final failure, :final message):
        setState(() {
          _locating = false;
          _locationError = message;
        });
        if (openSettingsOnFailure) {
          if (failure == LocationFailure.serviceDisabled) {
            await _locationService.openLocationSettings();
          } else if (failure == LocationFailure.permissionDeniedForever) {
            await _locationService.openAppSettings();
          }
        }
    }
  }

  @override
  void dispose() {
    CategoryStore.instance.removeListener(_onCategories);
    super.dispose();
  }

  void _applyDefaults() {
    if (_defaultsApplied || !CategoryStore.instance.loaded) return;
    _selected.addAll(CategoryStore.instance.scanCategories.map((c) => c.id));
    _defaultsApplied = true;
  }

  void _onCategories() {
    if (!mounted) return;
    setState(_applyDefaults);
  }

  /// Memakai titik pusat cadangan (AppDefaults, diatur lewat env.json).
  /// TODO: ganti dengan layar pilih titik manual di peta.
  void _useSampleLocation() {
    setState(() {
      _userLocation = UserLocation(
        latitude: AppDefaults.fallbackLat,
        longitude: AppDefaults.fallbackLon,
        accuracyMeters: 0,
        timestamp: DateTime.now(),
      );
      _isSampleLocation = true;
      _locationError = null;
      _locating = false;
    });
    LocationStore.instance.update(_userLocation!);
  }

  void _startScan() {
    final loc = _userLocation;
    if (loc == null) return;

    final params = ScanParams(
      radiusMeters: _radius.round(),
      categories: _selectedCategories,
      userLat: loc.latitude,
      userLon: loc.longitude,
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ScanningAnimationScreen(params: params)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasLocation = _userLocation != null;

    final header = ScreenHeader(
      showBack: true,
      title: 'Scan Area',
      subtitle:
          hasLocation ? 'Atur pencarian di sekitarmu' : 'Lalang · Akses lokasi',
      trailing: const _PinTile(),
    );

    // 1) Sedang mencari lokasi
    if (!hasLocation && _locating) {
      return Scaffold(
        backgroundColor: AppColors.pageBg,
        body: Column(
          children: [
            header,
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      'Mencari lokasimu...',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // 2) Lokasi belum tersedia (GPS mati / izin ditolak)
    if (!hasLocation) {
      return Scaffold(
        backgroundColor: AppColors.pageBg,
        body: Column(
          children: [
            header,
            Expanded(
              child: LocationOffView(
                errorMessage: _locationError,
                onActivateGps: () =>
                    _resolveLocation(openSettingsOnFailure: true),
                onManualPoint: _useSampleLocation,
              ),
            ),
          ],
        ),
      );
    }

    // 3) Lokasi tersedia: pengaturan scan
    final selected = _selectedCategories;
    final radiusLabel = Formatters.meters(_radius.round());

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          header,
          Expanded(
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Pusat area scan
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: AppColors.primary,
                            size: 26,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'PUSAT AREA SCAN',
                                  style: TextStyle(
                                    fontSize: 11,
                                    letterSpacing: 0.6,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _locationLabel,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (kDebugMode && !_isSampleLocation)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _useSampleLocation,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            minimumSize: const Size(0, 36),
                          ),
                          child: const Text(
                            'Pakai titik contoh Coblong (demo)',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 22),

                    const Text(
                      'Mau cari apa hari ini?',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Pilih satu atau beberapa jenis usaha.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    _CategoryGroup(
                      title: 'UMKM',
                      categories: CategoryStore.instance.umkmGroup,
                      selectedIds: _selected,
                      onToggle: _toggle,
                    ),
                    const SizedBox(height: 18),
                    _CategoryGroup(
                      title: 'Jasa',
                      categories: CategoryStore.instance.jasaGroup,
                      selectedIds: _selected,
                      onToggle: _toggle,
                    ),
                    const SizedBox(height: 24),

                    // Slider radius
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Radius scan',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                              // Nilai radius tampil real-time saat slider digeser
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_isGuest) ...[
                                      const Icon(Icons.lock_outline,
                                          size: 15, color: AppColors.primary),
                                      const SizedBox(width: 5),
                                    ],
                                    Text(
                                      radiusLabel,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 6,
                              activeTrackColor: AppColors.primary,
                              inactiveTrackColor: const Color(0xFFE6EDF7),
                              disabledActiveTrackColor:
                                  AppColors.primary.withValues(alpha: 0.45),
                              disabledInactiveTrackColor:
                                  const Color(0xFFE6EDF7),
                              trackShape: const RoundedRectSliderTrackShape(),
                              thumbShape: const _RingThumbShape(radius: 12),
                              overlayColor:
                                  AppColors.primary.withValues(alpha: 0.12),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 22,
                              ),
                              showValueIndicator: ShowValueIndicator.never,
                            ),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _isGuest ? _showRadiusLocked : null,
                              child: AbsorbPointer(
                                absorbing: _isGuest,
                                child: Slider(
                                  value: _radius,
                                  min: _minRadius,
                                  max: _maxRadius,
                                  divisions:
                                      ((_maxRadius - _minRadius) / _step).round(),
                                  label: radiusLabel,
                                  onChanged: _isGuest
                                      ? null
                                      : (v) => setState(() => _radius = v),
                                ),
                              ),
                            ),
                          ),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '100 m · minimum',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                '4 km · maksimum',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Usaha dicari dalam radius $radiusLabel dari lokasimu.',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (_isGuest) ...[
                            const SizedBox(height: 12),
                            _GuestNotice(onTap: _showRadiusLocked),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Ringkasan pilihan
                    Row(
                      children: [
                        Icon(
                          selected.isEmpty
                              ? Icons.info_outline
                              : Icons.check_circle_outline,
                          size: 20,
                          color: selected.isEmpty
                              ? AppColors.textSecondary
                              : AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            selected.isEmpty
                                ? 'Pilih minimal 1 jenis usaha untuk mulai.'
                                : '${selected.length} jenis dipilih: '
                                    '${selected.map((c) => c.label.toLowerCase()).join(', ')}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    PrimaryButton(
                      label: 'Mulai scan',
                      leadingIcon: Icons.radar,
                      onPressed: selected.isEmpty ? null : _startScan,
                    ),
                    const SizedBox(height: 14),
                    const Center(
                      child: Text(
                        'Lebih dekat, lebih mudah mendukung usaha lokal.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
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

class _CategoryGroup extends StatelessWidget {
  const _CategoryGroup({
    required this.title,
    required this.categories,
    required this.selectedIds,
    required this.onToggle,
  });

  final String title;
  final List<BusinessCategory> categories;
  final Set<String> selectedIds;
  final void Function(BusinessCategory category, bool value) onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, c) {
            final itemWidth = (c.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final cat in categories)
                  SizedBox(
                    width: itemWidth,
                    child: CategoryChoiceTile(
                      category: cat,
                      selected: selectedIds.contains(cat.id),
                      onChanged: (v) => onToggle(cat, v),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Thumb slider berbentuk cincin biru dengan isi putih (sesuai desain).
class _RingThumbShape extends SliderComponentShape {
  const _RingThumbShape({this.radius = 12});

  final double radius;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      Size.fromRadius(radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(center, radius, Paint()..color = AppColors.primary);
    canvas.drawCircle(center, radius - 4.5, Paint()..color = Colors.white);
  }
}

/// Catatan "mode tamu" di kartu radius.
class _GuestNotice extends StatelessWidget {
  const _GuestNotice({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mode tamu: radius dibatasi '
              '${Formatters.meters(GuestLimits.scanRadiusMeters)}.',
              style: const TextStyle(fontSize: 12.5, color: AppColors.navy),
            ),
          ),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            child: const Text(
              'Masuk',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
