import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Ilustrasi peta statis (jalan, blok, taman, pin + lingkaran akurasi).
/// TODO: ganti dengan peta sungguhan (flutter_map / google_maps_flutter).
class MapPlaceholder extends StatelessWidget {
  const MapPlaceholder({super.key, this.height = 260, this.onLocateTap});

  final double height;
  final VoidCallback? onLocateTap;

  static Widget _block({
    required double left,
    required double top,
    required double width,
    required double height,
    required Color color,
    String? label,
    double radius = 16,
  }) {
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: label == null
            ? null
            : Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary.withValues(alpha: 0.8),
                ),
              ),
      ),
    );
  }

  static Widget _road({
    required double left,
    required double top,
    required double width,
    required double height,
  }) {
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: const ColoredBox(color: Colors.white),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            final h = c.maxHeight;
            final pinX = w * 0.4225;
            final pinY = h * 0.615;
            final circle = (w * 0.16).clamp(56.0, 96.0);

            return Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: AppColors.mapBase),
                ),
                _block(
                  left: w * 0.06,
                  top: h * 0.12,
                  width: w * 0.28,
                  height: h * 0.26,
                  color: AppColors.mapBlock,
                  label: 'Coblong',
                ),
                _block(
                  left: w * 0.62,
                  top: h * 0.06,
                  width: w * 0.28,
                  height: h * 0.34,
                  color: AppColors.mapPark,
                  label: 'Taman warga',
                  radius: 20,
                ),
                _block(
                  left: w * 0.55,
                  top: h * 0.78,
                  width: w * 0.30,
                  height: h * 0.30,
                  color: AppColors.mapBlock,
                ),
                // Jalan
                _road(left: w * 0.09, top: 0, width: w * 0.03, height: h),
                _road(left: w * 0.40, top: 0, width: w * 0.045, height: h),
                _road(left: w * 0.78, top: h * 0.36, width: w * 0.025, height: h),
                _road(left: 0, top: h * 0.58, width: w, height: h * 0.07),
                _road(left: 0, top: h * 0.83, width: w, height: h * 0.035),
                Positioned(
                  left: w * 0.52,
                  top: h * 0.47,
                  child: Text(
                    'Jl. Sekeloa',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary.withValues(alpha: 0.9),
                    ),
                  ),
                ),
                // Lingkaran akurasi + pin
                Positioned(
                  left: pinX - circle / 2,
                  top: pinY - circle / 2,
                  width: circle,
                  height: circle,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withValues(alpha: 0.15),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: pinX - 26,
                  top: pinY - 50,
                  child: const Icon(
                    Icons.location_on,
                    size: 52,
                    color: AppColors.primary,
                  ),
                ),
                // Tombol "lokasi saya"
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Material(
                    color: Colors.white,
                    elevation: 2,
                    shadowColor: Colors.black26,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: onLocateTap,
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.my_location,
                          size: 22,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
