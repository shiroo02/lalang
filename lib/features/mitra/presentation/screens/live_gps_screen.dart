import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_switch.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../core/config/app_defaults.dart';
import '../../../customer/presentation/widgets/umkm_map.dart';
import '../../data/lapak_store.dart';
import '../widgets/section_card.dart';

class LiveGpsConfig {
  LiveGpsConfig._();

  /// Selang pembaruan posisi selama berbagi lokasi.
  static const Duration updateInterval = Duration(minutes: 2);
}

enum _GpsState { locating, active, error, off }

/// Pelacak lokasi untuk lapak keliling: membaca GPS perangkat, menampilkannya
/// di peta, lalu memperbarui posisi lapak setiap [LiveGpsConfig.updateInterval]
/// selama layar ini terbuka dan "Bagikan Lokasi Real-time" menyala.
class LiveGpsScreen extends StatefulWidget {
  const LiveGpsScreen({
    super.key,
    required this.lapakName,
    this.lapakId,
    this.closedLapakName,
  });

  final String lapakName;

  /// Lapak yang posisinya diperbarui (opsional).
  final String? lapakId;

  /// Lapak yang otomatis tertutup karena lapak ini dibuka (opsional).
  final String? closedLapakName;

  @override
  State<LiveGpsScreen> createState() => _LiveGpsScreenState();
}

class _LiveGpsScreenState extends State<LiveGpsScreen> {
  final MapController _map = MapController();
  final _service = const LocationService();

  Timer? _timer;
  bool _sharing = true;
  bool _busy = false;
  bool _mapReady = false;
  LatLng? _pendingCenter;
  LatLng? _position;
  DateTime? _lastUpdate;
  String? _error;
  LocationFailure? _failure;

  @override
  void initState() {
    super.initState();
    _startSharing();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _map.dispose();
    super.dispose();
  }

  // ---------- berbagi lokasi ----------

  void _startSharing() {
    _timer?.cancel();
    _updatePosition();
    _timer = Timer.periodic(
      LiveGpsConfig.updateInterval,
      (_) => _updatePosition(),
    );
  }

  void _stopSharing() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _updatePosition() async {
    if (_busy) return;
    setState(() => _busy = true);

    final result = await _service.getCurrentLocation();
    if (!mounted) return;

    switch (result) {
      case LocationSuccess(:final location):
        final point = LatLng(location.latitude, location.longitude);
        setState(() {
          _position = point;
          _lastUpdate = DateTime.now();
          _error = null;
          _failure = null;
          _busy = false;
        });
        _moveTo(point);
        _saveToLapak(point);
      case LocationError(:final failure, :final message):
        setState(() {
          _error = message;
          _failure = failure;
          _busy = false;
        });
    }
  }

  String? _lastSyncError;

  /// Mengirim posisi terbaru ke server agar tampil di peta pelanggan.
  Future<void> _saveToLapak(LatLng point) async {
    final id = widget.lapakId;
    if (id == null) return;

    final error = await LapakStore.instance.pushLiveLocation(
      id,
      point.latitude,
      point.longitude,
    );
    if (!mounted) return;
    if (error != null && error != _lastSyncError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lokasi belum terkirim: $error')),
      );
    }
    _lastSyncError = error;
  }

  void _onToggleSharing(bool value) {
    setState(() => _sharing = value);
    if (value) {
      _startSharing();
    } else {
      _stopSharing();
    }
  }

  Future<void> _openSettingsForFailure() async {
    if (_failure == LocationFailure.serviceDisabled) {
      await _service.openLocationSettings();
    } else if (_failure == LocationFailure.permissionDeniedForever) {
      await _service.openAppSettings();
    }
  }

  // ---------- peta ----------

  void _onMapReady() {
    _mapReady = true;
    final pending = _pendingCenter;
    if (pending != null) {
      _map.move(pending, 16);
      _pendingCenter = null;
    }
  }

  void _moveTo(LatLng point, {double zoom = 16}) {
    if (_mapReady) {
      _map.move(point, zoom);
    } else {
      _pendingCenter = point;
    }
  }

  void _onLocate() {
    final p = _position;
    if (p != null) {
      _moveTo(p);
    } else {
      _updatePosition();
    }
  }

  // ---------- tampilan ----------

  _GpsState get _gpsState {
    if (!_sharing) return _GpsState.off;
    if (_error != null) return _GpsState.error;
    if (_position == null) return _GpsState.locating;
    return _GpsState.active;
  }

  @override
  Widget build(BuildContext context) {
    final mapHeight =
        (MediaQuery.sizeOf(context).height * 0.38).clamp(260.0, 420.0);
    final state = _gpsState;
    final position = _position;
    final last = LocationStore.instance.last;
    final initialCenter = position ??
        (last != null
            ? LatLng(last.latitude, last.longitude)
            : LatLng(
                AppDefaults.fallbackLat,
                AppDefaults.fallbackLon,
              ));

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false, // hero mengisi area status bar
        child: SingleChildScrollView(
          child: Column(
            children: [
              const LalangHero(
                height: 0,
                showBack: true,
                title: Text('Pelacak Lokasi Keliling (Live GPS)'),
                subtitle: 'Lalang · Jangkau pelanggan di sekitar',
              ),
              ElevatedFormCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: SizedBox(
                        height: mapHeight,
                        child: UmkmMap(
                          controller: _map,
                          initialCenter: initialCenter,
                          initialZoom: 16,
                          markers: [
                            if (position != null)
                              UmkmMapMarker(
                                id: 'lapak',
                                icon: Icons.local_shipping_outlined,
                                position: position,
                                label: widget.lapakName,
                                selected: true,
                              ),
                          ],
                          onMapReady: _onMapReady,
                          onLocate: _onLocate,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      children: [
                        const Text(
                          'Posisi Anda saat ini',
                          style: TextStyle(
                            fontSize: AppText.caption,
                            fontWeight: FontWeight.w600,
                            color: AppColors.navy,
                          ),
                        ),
                        Text(
                          position == null
                              ? 'Belum ada posisi'
                              : '${position.latitude.toStringAsFixed(4)}, '
                                  '${position.longitude.toStringAsFixed(4)}',
                          style: const TextStyle(
                            fontSize: AppText.caption,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.lapakName,
                      style: const TextStyle(
                        fontSize: AppText.section,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        StatusChip(
                          label: 'Mode keliling',
                          background: AppColors.primaryLight,
                          foreground: AppColors.primary,
                        ),
                        StatusChip(
                          label: 'Buka',
                          icon: Icons.check_circle_outline,
                          background: AppColors.successLight,
                          foreground: AppColors.success,
                        ),
                      ],
                    ),
                    if (widget.closedLapakName != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Setelah pindah lapak, ${widget.closedLapakName} tutup.',
                        style: const TextStyle(
                          fontSize: AppText.caption,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  children: [
                    _GpsCard(
                      state: state,
                      error: _error,
                      lastUpdate: _lastUpdate,
                      onRetry: _updatePosition,
                      onOpenSettings: (_failure == LocationFailure.serviceDisabled ||
                              _failure == LocationFailure.permissionDeniedForever)
                          ? _openSettingsForFailure
                          : null,
                    ),
                    const SizedBox(height: 16),
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Bagikan Lokasi Real-time',
                                  style: TextStyle(
                                    fontSize: AppText.button,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                              AppSwitch(
                                value: _sharing,
                                activeColor: AppColors.primary,
                                onChanged: _onToggleSharing,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Posisi Anda diperbarui ke peta pelanggan setiap '
                            '${LiveGpsConfig.updateInterval.inMinutes} menit '
                            'selama layar ini terbuka.',
                            style: const TextStyle(
                              fontSize: AppText.body,
                              height: 1.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (_sharing) ...[
                            const SizedBox(height: 6),
                            TextButton.icon(
                              onPressed: _busy ? null : _updatePosition,
                              icon: _busy
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.refresh, size: 18),
                              label: const Text(
                                'Perbarui sekarang',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(0, 36),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const InfoBanner(
                      text: 'Pembaruan berjalan saat layar ini terbuka. '
                          'Pembaruan di latar belakang butuh layanan khusus '
                          'dan belum tersedia.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GpsCard extends StatelessWidget {
  const _GpsCard({
    required this.state,
    required this.error,
    required this.lastUpdate,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final _GpsState state;
  final String? error;
  final DateTime? lastUpdate;
  final VoidCallback onRetry;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final Color bg;
    final String title;
    final String subtitle;

    switch (state) {
      case _GpsState.active:
        color = AppColors.success;
        bg = AppColors.successLight;
        title = 'GPS Keliling Aktif';
        subtitle = lastUpdate == null
            ? 'Lokasi usaha siap dibagikan'
            : 'Lokasi usaha siap dibagikan · diperbarui '
                '${Formatters.time(TimeOfDay.fromDateTime(lastUpdate!))}';
      case _GpsState.locating:
        color = AppColors.primary;
        bg = AppColors.primaryLight;
        title = 'Mencari sinyal GPS...';
        subtitle = 'Mohon tunggu sebentar';
      case _GpsState.error:
        color = AppColors.error;
        bg = AppColors.errorLight;
        title = 'GPS bermasalah';
        subtitle = error ?? 'Lokasi belum bisa dibaca';
      case _GpsState.off:
        color = AppColors.textSecondary;
        bg = AppColors.fieldFill;
        title = 'GPS Keliling Nonaktif';
        subtitle = 'Lokasi usaha tidak dibagikan';
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.12),
                  border: Border.all(color: color.withValues(alpha: 0.25)),
                ),
                child: state == _GpsState.locating
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: color,
                        ),
                      )
                    : Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color,
                        ),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: AppText.section,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: AppText.body, height: 1.4, color: color),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (state == _GpsState.error) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: onRetry,
                  child: const Text(
                    'Coba lagi',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (onOpenSettings != null)
                  TextButton(
                    onPressed: onOpenSettings,
                    child: const Text(
                      'Buka pengaturan',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
