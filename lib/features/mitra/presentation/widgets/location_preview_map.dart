import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/config/map_config.dart';

/// Pratinjau peta (tidak bisa digeser) dengan pin di titik terpilih.
/// Diketuk → membuka layar pilih titik; tanpa [onTap] hanya untuk dilihat.
class LocationPreviewMap extends StatelessWidget {
  const LocationPreviewMap({
    super.key,
    required this.point,
    this.onTap,
    this.height = 220,
  });

  final LatLng point;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            // key: peta dibangun ulang saat titik berubah.
            FlutterMap(
              key: ValueKey('${point.latitude},${point.longitude}'),
              options: MapOptions(
                initialCenter: point,
                initialZoom: 16,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
              ),
              children: [
                MapConfig.tileLayer(),
                const Align(
                  alignment: Alignment.topRight,
                  child: ColoredBox(
                    color: Colors.white70,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Text(
                        MapConfig.attributionText,
                        style: TextStyle(
                          fontSize: AppText.caption,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                  ),
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: point,
                      width: 60,
                      height: 60,
                      alignment: Alignment.topCenter,
                      child: const Icon(
                        Icons.location_on,
                        size: 52,
                        color: AppColors.accentOrange,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            // Lapisan penangkap ketukan
            if (onTap != null)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                ),
              ),
            if (onTap != null)
              Positioned(
                right: 12,
                bottom: 12,
                child: Material(
                  color: Colors.white,
                  elevation: 2,
                  shadowColor: Colors.black26,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: onTap,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit_location_alt_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Ubah titik',
                            style: TextStyle(
                              fontSize: AppText.caption,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
