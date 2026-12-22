import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class ScanMapMarker {
  const ScanMapMarker({
    required this.icon,
    required this.dx,
    required this.dy,
    this.label,
    this.selected = false,
    this.onTap,
  });

  final IconData icon;

  /// Posisi sebagai pecahan 0..1 dari lebar/tinggi peta.
  final double dx;
  final double dy;
  final String? label;
  final bool selected;
  final VoidCallback? onTap;
}

/// Ilustrasi peta kota (jalan, sungai, blok) + marker, lokasi user,
/// lingkaran radius putus-putus, dan tombol zoom.
/// TODO: ganti dengan peta sungguhan (flutter_map / google_maps_flutter).
class ScanMap extends StatelessWidget {
  const ScanMap({
    super.key,
    this.markers = const [],
    this.userPosition = const Offset(0.445, 0.72),
    this.radiusFraction,
    this.routePoints = const [],
    this.showControls = true,
    this.captionBottom = 12,
    this.onZoomIn,
    this.onZoomOut,
    this.onLocate,
  });

  final List<ScanMapMarker> markers;
  final Offset userPosition;

  /// Radius lingkaran sebagai pecahan dari lebar peta. Null = tanpa lingkaran.
  final double? radiusFraction;

  /// Titik-titik jalur rute (pecahan 0..1). Kosong = tanpa rute.
  final List<Offset> routePoints;
  final bool showControls;
  final double captionBottom;
  final VoidCallback? onZoomIn;
  final VoidCallback? onZoomOut;
  final VoidCallback? onLocate;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = c.maxHeight;
        final user = Offset(userPosition.dx * w, userPosition.dy * h);
        final ordered = [
          ...markers.where((m) => !m.selected),
          ...markers.where((m) => m.selected),
        ];

        Widget label(String text, double l, double t, {bool bold = false}) {
          return Positioned(
            left: w * l,
            top: h * t,
            child: Text(
              text,
              style: TextStyle(
                fontSize: bold ? 13 : 11,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                letterSpacing: bold ? 0.5 : 0,
                color: AppColors.textSecondary.withValues(alpha: 0.85),
              ),
            ),
          );
        }

        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _CityMapPainter(
                  userCenter: user,
                  radiusPx: radiusFraction == null ? null : radiusFraction! * w,
                  routePx: [
                    for (final p in routePoints) Offset(p.dx * w, p.dy * h),
                  ],
                ),
              ),
            ),
            label('COBLONG', 0.07, 0.17, bold: true),
            label('Taman lokal', 0.69, 0.15),
            label('Jl. Sekeloa', 0.36, 0.235),
            label('Area kampus', 0.07, 0.80),
            label('Jl. Dipati Ukur', 0.60, 0.955),

            // Lokasi user
            Positioned(
              left: user.dx - 28,
              top: user.dy - 28,
              width: 56,
              height: 56,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.14),
                ),
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ),
            Positioned(
              left: user.dx - 50,
              top: user.dy + 26,
              width: 100,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Lokasi kamu',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),

            // Marker usaha
            for (final m in ordered)
              Positioned(
                left: m.dx * w - 26,
                top: m.dy * h - 26,
                width: 52,
                height: 52,
                child: _MarkerChip(marker: m),
              ),

            if (showControls)
              Positioned(
                top: 12,
                right: 12,
                child: Column(
                  children: [
                    _MapButton(icon: Icons.add, onTap: onZoomIn),
                    const SizedBox(height: 8),
                    _MapButton(icon: Icons.remove, onTap: onZoomOut),
                    const SizedBox(height: 8),
                    _MapButton(icon: Icons.my_location, onTap: onLocate),
                  ],
                ),
              ),

            Positioned(
              left: 12,
              bottom: captionBottom,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Peta ilustrasi · bukan GPS langsung',
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MarkerChip extends StatelessWidget {
  const _MarkerChip({required this.marker});

  final ScanMapMarker marker;

  @override
  Widget build(BuildContext context) {
    final selected = marker.selected;

    return GestureDetector(
      onTap: marker.onTap,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Icon(
              marker.icon,
              size: 24,
              color: selected ? Colors.white : AppColors.primary,
            ),
          ),
          if (marker.label != null)
            Positioned(
              bottom: 58,
              left: -60,
              right: -60,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    marker.label!,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 22, color: AppColors.primary),
        ),
      ),
    );
  }
}

class _CityMapPainter extends CustomPainter {
  _CityMapPainter({
    required this.userCenter,
    this.radiusPx,
    this.routePx = const [],
  });

  final Offset userCenter;
  final double? radiusPx;
  final List<Offset> routePx;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.mapBase);

    void block(double l, double t, double bw, double bh, Color color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * l, h * t, w * bw, h * bh),
          const Radius.circular(18),
        ),
        Paint()..color = color,
      );
    }

    // Blok bangunan & taman
    block(0.04, 0.06, 0.22, 0.20, AppColors.mapBlock);
    block(0.30, 0.06, 0.22, 0.20, AppColors.mapBlock);
    block(0.60, 0.10, 0.08, 0.15, AppColors.mapBlock);
    block(0.63, 0.06, 0.26, 0.22, AppColors.mapPark);
    block(0.06, 0.36, 0.18, 0.22, AppColors.mapBlock);
    block(0.60, 0.34, 0.20, 0.22, AppColors.mapBlock);
    block(0.05, 0.70, 0.22, 0.24, AppColors.mapPark);
    block(0.62, 0.68, 0.24, 0.26, AppColors.mapBlock);
    block(0.36, 0.34, 0.12, 0.20, AppColors.mapBlock);
    block(0.34, 0.62, 0.12, 0.16, AppColors.mapBlock);

    // Sungai
    final river = Path()
      ..moveTo(w * 0.96, -4)
      ..cubicTo(w * 0.88, h * 0.30, w * 1.02, h * 0.50, w * 0.86, h + 4);
    canvas.drawPath(
      river,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.075
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFD3E5F5),
    );

    // Jalan lokal
    final road = Paint()..color = Colors.white;
    canvas.drawRect(Rect.fromLTWH(w * 0.29, h * 0.27, w * 0.04, h * 0.80), road);
    canvas.drawRect(Rect.fromLTWH(w * 0.53, h * 0.27, w * 0.035, h * 0.80), road);
    canvas.drawRect(Rect.fromLTWH(w * 0.29, h * 0.27, w * 0.285, h * 0.035), road);
    canvas.drawRect(Rect.fromLTWH(w * 0.29, h * 0.58, w * 0.285, h * 0.03), road);

    // Jalan utama (lengkung)
    final main = Path()
      ..moveTo(w * 0.03, h * 1.03)
      ..cubicTo(w * 0.40, h * 0.70, w * 0.80, h * 0.62, w * 0.76, -h * 0.03);
    canvas.drawPath(
      main,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.085
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFE4E8E2),
    );
    canvas.drawPath(
      main,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.07
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFBFAF6),
    );

    // Lingkaran radius putus-putus
    final r = radiusPx;
    if (r != null && r > 0) {
      final circle = Path()
        ..addOval(Rect.fromCircle(center: userCenter, radius: r));
      canvas.drawCircle(
        userCenter,
        r,
        Paint()..color = AppColors.primary.withValues(alpha: 0.04),
      );
      final dashPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = AppColors.textSecondary.withValues(alpha: 0.55);
      for (final metric in circle.computeMetrics()) {
        var d = 0.0;
        while (d < metric.length) {
          canvas.drawPath(metric.extractPath(d, d + 7), dashPaint);
          d += 13;
        }
      }
    }

    // Jalur rute
    if (routePx.length >= 2) {
      final path = Path()..moveTo(routePx.first.dx, routePx.first.dy);
      for (final p in routePx.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = AppColors.primary,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CityMapPainter old) =>
      old.userCenter != userCenter ||
      old.radiusPx != radiusPx ||
      old.routePx != routePx;
}
