import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_defaults.dart';
import '../theme/app_colors.dart';
import 'lalang_brand.dart';

/// Hero biru bertepi gelombang di puncak layar (termasuk area status bar).
/// [title] otomatis putih tebal. [height] adalah tinggi minimum: hero memanjang
/// bila teks diperbesar pengguna.
class LalangHero extends StatelessWidget {
  const LalangHero({
    super.key,
    required this.title,
    this.subtitle,
    this.height = 220,
    this.showBack = false,
    this.showMap = false,
  });

  final Widget title;
  final String? subtitle;
  final double height;
  final bool showBack;

  /// Peta hias dengan pin, chip usaha, dan chip lokasi (hero besar).
  final bool showMap;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ClipPath(
        clipper: const _WaveClipper(),
        child: CustomPaint(
          painter: _HeroPainter(road: !showMap),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height + top),
            child: Padding(
              // Bawah: ruang gelombang + bagian yang ditimpa ElevatedFormCard.
              padding: EdgeInsets.only(top: top + 16, bottom: 56),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (showBack)
                          IconButton(
                            tooltip: 'Kembali',
                            onPressed: () => Navigator.maybePop(context),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.navy,
                              fixedSize: const Size.square(44),
                            ),
                            icon: const Icon(Icons.arrow_back, size: 22),
                          ),
                        const LalangBrand(),
                        if (showMap) ...[
                          const SizedBox(width: 12),
                          const Flexible(child: _PlaceChip()),
                        ],
                      ],
                    ),
                  ),
                  if (showMap) const ExcludeSemantics(child: _HeroMap()),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DefaultTextStyle.merge(
                          style: TextStyle(
                            fontSize: showMap ? 30 : 24,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                          child: title,
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            subtitle!,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlaceChip extends StatelessWidget {
  const _PlaceChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        shape: StadiumBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
        ),
      ),
      child: const Text(
        AppDefaults.fallbackPlace,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12, color: Colors.white),
      ),
    );
  }
}

/// Peta hias: blok, jalan putus-putus, pin, dan chip usaha.
class _HeroMap extends StatelessWidget {
  const _HeroMap();

  static Widget _pin(double x, double y, Color color, double size) => Align(
        alignment: Alignment(x, y),
        child: CircleAvatar(
          radius: size * 0.75,
          backgroundColor: color.withValues(alpha: 0.25),
          child: Icon(Icons.location_on, color: color, size: size),
        ),
      );

  static Widget _chip(double x, double y, double angle, IconData icon,
          Color color, String label) =>
      Align(
        alignment: Alignment(x, y),
        child: Transform.rotate(
          angle: angle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: ShapeDecoration(
              color: Colors.white,
              shape: const StadiumBorder(),
              shadows: [
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  // Hiasan: ukurannya tidak ikut membesar agar peta tetap muat.
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: CustomPaint(
        painter: const _MapPainter(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Stack(
            children: [
              _pin(-0.65, 0.75, AppColors.accentOrange, 24),
              _pin(0.1, -0.7, Colors.white, 16),
              _pin(0.62, 0.42, Colors.white, 20),
              _chip(-1, -0.6, -0.05, Icons.storefront_outlined,
                  AppColors.primary, 'Warung'),
              _chip(0.95, -0.75, 0.04, Icons.build_outlined,
                  AppColors.accentOrange, 'Bengkel'),
              _chip(-0.12, 0.85, -0.02, Icons.handyman_outlined,
                  AppColors.primary, 'Jasa'),
            ],
          ),
        ),
      ),
    );
  }
}

/// Jalan melengkung melintasi [size] pada ketinggian relatif [y].
Path _roadPath(Size size, double y) {
  final w = size.width, h = size.height;
  return Path()
    ..moveTo(0, h * (y + 0.15))
    ..cubicTo(w * 0.3, h * (y - 0.15), w * 0.45, h * (y + 0.3), w * 0.7, h * y)
    ..quadraticBezierTo(w * 0.85, h * (y - 0.15), w, h * (y - 0.2));
}

Paint _stroke(double alpha, double width) => Paint()
  ..color = Colors.white.withValues(alpha: alpha)
  ..style = PaintingStyle.stroke
  ..strokeWidth = width;

class _HeroPainter extends CustomPainter {
  const _HeroPainter({required this.road});

  final bool road;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ).createShader(rect),
    );
    canvas.drawCircle(
      Offset(size.width, 0),
      size.width * 0.35,
      Paint()..color = Colors.white.withValues(alpha: 0.06),
    );
    if (road) canvas.drawPath(_roadPath(size, 0.55), _stroke(0.1, 10));
  }

  @override
  bool shouldRepaint(_HeroPainter old) => old.road != road;
}

class _MapPainter extends CustomPainter {
  const _MapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final block = Paint()..color = Colors.white.withValues(alpha: 0.08);
    for (final (x, y, w, h) in [
      (0.06, 0.28, 0.2, 0.34),
      (0.3, 0.12, 0.24, 0.4),
      (0.58, 0.4, 0.22, 0.34),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width * x, size.height * y, size.width * w,
              size.height * h),
          const Radius.circular(14),
        ),
        block,
      );
    }

    final road = _roadPath(size, 0.72);
    canvas.drawPath(road, _stroke(0.25, 12));
    final dash = _stroke(0.6, 2);
    for (final metric in road.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 14) {
        canvas.drawPath(metric.extractPath(d, d + 8), dash);
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) => false;
}

class _WaveClipper extends CustomClipper<Path> {
  const _WaveClipper();

  @override
  Path getClip(Size size) {
    final w = size.width, h = size.height;
    return Path()
      ..lineTo(0, h - 8)
      ..cubicTo(w * 0.2, h - 16, w * 0.3, h + 4, w * 0.5, h - 6)
      ..cubicTo(w * 0.7, h - 18, w * 0.8, h, w, h - 12)
      ..lineTo(w, 0)
      ..close();
  }

  @override
  bool shouldReclip(_WaveClipper old) => false;
}
