import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/config/map_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/map_control_button.dart';
import 'category_icon.dart';

class UmkmMapMarker {
  const UmkmMapMarker({
    required this.id,
    required this.icon,
    this.iconUrl,
    required this.position,
    this.label,
    this.selected = false,
    this.onTap,
  });

  final String id;
  final IconData icon;

  /// Ikon kategori unggahan admin; null = pakai [icon].
  final String? iconUrl;
  final LatLng position;

  /// Gelembung nama di atas marker (biasanya hanya untuk yang terpilih).
  final String? label;
  final bool selected;
  final VoidCallback? onTap;
}

/// Peta interaktif (OpenStreetMap lewat flutter_map): geser, cubit untuk zoom,
/// marker usaha, titik "Lokasi kamu", lingkaran radius, jalur rute, dan tombol
/// zoom/lokasi.
///
/// CATATAN: server tile publik OpenStreetMap hanya untuk pemakaian ringan
/// (pengembangan). Untuk rilis, pakai penyedia tile sendiri/berlangganan.
class UmkmMap extends StatelessWidget {
  const UmkmMap({
    super.key,
    required this.controller,
    required this.initialCenter,
    this.initialZoom = 15,
    this.userPosition,
    this.markers = const [],
    this.routePoints = const [],
    this.radiusCenter,
    this.radiusMeters,
    this.onMapReady,
    this.onLocate,
    this.onTap,
    this.overlay,
    this.controlsTop = 12,
    this.bottomInset = 0,
  });

  final MapController controller;
  final LatLng initialCenter;
  final double initialZoom;
  final LatLng? userPosition;
  final List<UmkmMapMarker> markers;

  /// Jalur rute (kosong = tanpa rute).
  final List<LatLng> routePoints;

  /// Lingkaran radius dalam meter di sekitar [radiusCenter].
  final LatLng? radiusCenter;
  final double? radiusMeters;
  final VoidCallback? onMapReady;
  final VoidCallback? onLocate;

  /// Ketukan di bagian peta yang kosong.
  final VoidCallback? onTap;

  /// Widget kiri-bawah peta (mis. chip status lokasi).
  final Widget? overlay;

  /// Jarak tombol zoom/lokasi dari atas (di bawah kontrol yang melayang).
  final double controlsTop;

  /// Bagian bawah yang tertutup panel; atribusi dan [overlay] naik sejauh ini.
  final double bottomInset;

  void _zoom(double delta) {
    final camera = controller.camera;
    controller.move(
      camera.center,
      (camera.zoom + delta).clamp(3.0, 19.0).toDouble(),
    );
  }

  Marker _marker(UmkmMapMarker m) => Marker(
        point: m.position,
        width: 240,
        height: 140,
        child: _UmkmMarkerView(marker: m),
      );

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        FlutterMap(
          mapController: controller,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: initialZoom,
            minZoom: 3,
            maxZoom: 19,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onMapReady: onMapReady,
            onTap: onTap == null ? null : (_, __) => onTap!(),
          ),
          children: [
            MapConfig.tileLayer(),
            if (radiusCenter != null && radiusMeters != null)
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: radiusCenter!,
                    radius: radiusMeters!,
                    useRadiusInMeter: true,
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderColor: AppColors.primary.withValues(alpha: 0.45),
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
            if (routePoints.length >= 2)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: routePoints,
                    strokeWidth: 6,
                    color: AppColors.primary,
                    borderStrokeWidth: 3,
                    borderColor: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ],
              ),
            MarkerLayer(
              // Label digambar di atas pin lain; pin terpilih paling atas.
              markers: [
                for (final m in markers)
                  if (!m.selected) _marker(m),
                if (userPosition != null)
                  Marker(
                    point: userPosition!,
                    width: 160,
                    height: 120,
                    // Tidak menghalangi ketukan ke pin di bawahnya.
                    child: const IgnorePointer(child: _UserDot()),
                  ),
                for (final m in markers)
                  if (m.selected) _marker(m),
              ],
            ),
            Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: MapConfig.attribution(),
            ),
          ],
        ),
        Positioned(
          top: controlsTop,
          right: 12,
          child: Column(
            children: [
              MapControlButton(icon: Icons.add, onTap: () => _zoom(1)),
              const SizedBox(height: 8),
              MapControlButton(icon: Icons.remove, onTap: () => _zoom(-1)),
              const SizedBox(height: 8),
              MapControlButton(icon: Icons.my_location, onTap: onLocate),
            ],
          ),
        ),
        if (overlay != null)
          Positioned(left: 12, bottom: 40 + bottomInset, child: overlay!),
      ],
    );
  }
}

class _UserDot extends StatelessWidget {
  const _UserDot();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary.withValues(alpha: 0.14),
          ),
        ),
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
        ),
        Positioned(
          top: 84,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.12),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: const Text(
                'Lokasi kamu',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: AppText.caption,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _UmkmMarkerView extends StatelessWidget {
  const _UmkmMarkerView({required this.marker});

  final UmkmMapMarker marker;

  @override
  Widget build(BuildContext context) {
    final accent = marker.selected ? AppColors.accentOrange : AppColors.primary;
    // Ikon unggahan admin punya warna sendiri, jadi latarnya tetap putih.
    final uploaded = marker.iconUrl != null;

    return Stack(
      alignment: Alignment.center,
      children: [
        GestureDetector(
          onTap: marker.onTap,
          child: Container(
            width: marker.selected ? 48 : 40,
            height: marker.selected ? 48 : 40,
            decoration: BoxDecoration(
              color: uploaded ? Colors.white : accent,
              shape: BoxShape.circle,
              border: Border.all(
                color: uploaded ? accent : Colors.white,
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: CategoryIcon.raw(
                marker.icon,
                marker.iconUrl,
                size: 20,
                color: uploaded ? accent : Colors.white,
              ),
            ),
          ),
        ),
        if (marker.label != null)
          Positioned(
            top: 8,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: 0.12),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Text(
                  marker.label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: AppText.caption,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
