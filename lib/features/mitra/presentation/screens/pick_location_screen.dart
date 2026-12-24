import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/lbs/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/circle_icon_button.dart';
import '../../../../core/widgets/map_control_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/config/app_defaults.dart';
import '../../../../core/config/map_config.dart';

/// Peta layar penuh untuk memilih titik lokasi usaha: geser peta sampai pin
/// (di tengah) tepat di lokasi usaha, lalu tekan "Pilih Titik Ini".
/// Mengembalikan [LatLng] yang dipilih, atau null jika dibatalkan.
class PickLocationScreen extends StatefulWidget {
  const PickLocationScreen({
    super.key,
    required this.initial,
    this.subject = 'usaha',
  });

  /// Pelanggan memilih sendiri titik pencarian. Hasilnya disimpan di
  /// [LocationStore] sehingga dipakai Beranda, Jelajahi, dan Scan Area.
  static Future<UserLocation?> pickSearchPoint(BuildContext context) async {
    final last = LocationStore.instance.last;
    final point = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => PickLocationScreen(
          subject: 'pencarian',
          initial: LatLng(
            last?.latitude ?? AppDefaults.fallbackLat,
            last?.longitude ?? AppDefaults.fallbackLon,
          ),
        ),
      ),
    );
    if (point == null) return null;
    final location = UserLocation(
      latitude: point.latitude,
      longitude: point.longitude,
      accuracyMeters: 0,
      timestamp: DateTime.now(),
      isManual: true,
    );
    LocationStore.instance.update(location);
    return location;
  }

  final LatLng initial;

  /// Titik untuk apa: 'usaha' (Mitra) atau 'pencarian' (Scan Area).
  final String subject;

  @override
  State<PickLocationScreen> createState() => _PickLocationScreenState();
}

class _PickLocationScreenState extends State<PickLocationScreen> {
  final MapController _map = MapController();
  final _service = const LocationService();
  late final ValueNotifier<LatLng> _center = ValueNotifier(widget.initial);

  bool _locating = false;
  String? _error;

  @override
  void dispose() {
    _center.dispose();
    _map.dispose();
    super.dispose();
  }

  void _zoom(double delta) {
    final camera = _map.camera;
    _map.move(
      camera.center,
      (camera.zoom + delta).clamp(3.0, 19.0).toDouble(),
    );
  }

  Future<void> _useMyLocation() async {
    setState(() {
      _locating = true;
      _error = null;
    });

    final result = await _service.getCurrentLocation();
    if (!mounted) return;

    switch (result) {
      case LocationSuccess(:final location):
        setState(() => _locating = false);
        _map.move(LatLng(location.latitude, location.longitude), 17);
      case LocationError(:final message):
        setState(() {
          _locating = false;
          _error = message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: widget.initial,
              initialZoom: 17,
              minZoom: 3,
              maxZoom: 19,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onPositionChanged: (camera, hasGesture) {
                _center.value = camera.center;
              },
            ),
            children: [
              MapConfig.tileLayer(),
              MapConfig.attribution(alignment: AttributionAlignment.bottomLeft),
            ],
          ),

          // Pin di tengah peta (ujung pin tepat di titik tengah)
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -26),
                child: const Icon(
                  Icons.location_on,
                  size: 52,
                  color: AppColors.accentOrange,
                ),
              ),
            ),
          ),

          // Bar atas
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  CircleIconButton.back(context),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.navy.withValues(alpha: 0.12),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Text(
                        'Geser peta untuk menentukan titik ${widget.subject}',
                        style: const TextStyle(
                          fontSize: AppText.body,
                          fontWeight: FontWeight.w600,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Kontrol zoom & lokasi
          Positioned(
            right: 16,
            top: MediaQuery.paddingOf(context).top + 96,
            child: Column(
              children: [
                MapControlButton(icon: Icons.add, onTap: () => _zoom(1)),
                const SizedBox(height: 8),
                MapControlButton(icon: Icons.remove, onTap: () => _zoom(-1)),
                const SizedBox(height: 8),
                MapControlButton(
                  icon: _locating ? Icons.hourglass_top : Icons.my_location,
                  onTap: _locating ? null : _useMyLocation,
                ),
              ],
            ),
          ),

          // Kartu bawah
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.12),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.fieldFill,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.primaryLight,
                            child: Icon(Icons.location_on_outlined,
                                size: 20, color: AppColors.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Titik lokasi ${widget.subject}',
                                  style: const TextStyle(
                                    fontSize: AppText.button,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                ValueListenableBuilder<LatLng>(
                                  valueListenable: _center,
                                  builder: (context, point, _) => Text(
                                    '${point.latitude.toStringAsFixed(5)}, '
                                    '${point.longitude.toStringAsFixed(5)}',
                                    style: const TextStyle(
                                      fontSize: AppText.body,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: AppText.caption,
                          height: 1.4,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    PrimaryButton(
                      label: 'Pilih Titik Ini',
                      trailingIcon: Icons.check,
                      onPressed: () => Navigator.pop(context, _center.value),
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
