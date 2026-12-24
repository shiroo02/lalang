import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../models/business_category.dart';
import 'category_icon.dart';

/// Radar memindai: cincin konsentris, sapuan berputar, gelombang denyut,
/// titik "Kamu" di tengah, dan ikon usaha yang "ditemukan" seiring progress.
class RadarView extends StatelessWidget {
  const RadarView({
    super.key,
    required this.sweep,
    required this.pulse,
    required this.progress,
    required this.categories,
    required this.radiusLabel,
  });

  /// 0..1 berulang — sudut sapuan.
  final Animation<double> sweep;

  /// 0..1 berulang — gelombang denyut.
  final Animation<double> pulse;

  /// 0..1 sekali jalan — kemajuan pemindaian.
  final Animation<double> progress;
  final List<BusinessCategory> categories;
  final String radiusLabel;

  // (sudut derajat, jarak sebagai pecahan radius)
  static const List<(double, double)> _slots = [
    (-128, 0.55),
    (-8, 0.62),
    (72, 0.62),
    (160, 0.60),
    (30, 0.72),
  ];

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, c) {
          final size = c.maxWidth;
          final radius = size / 2;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: Listenable.merge([sweep, pulse]),
                  builder: (_, __) => CustomPaint(
                    painter: _RadarPainter(
                      sweep: sweep.value,
                      pulse: pulse.value,
                    ),
                  ),
                ),
              ),

              // Ikon usaha yang ditemukan
              for (var i = 0; i < categories.length && i < _slots.length; i++)
                Builder(
                  builder: (_) {
                    final (angleDeg, dist) = _slots[i];
                    final a = angleDeg * math.pi / 180;
                    final cx = radius + dist * radius * math.cos(a);
                    final cy = radius + dist * radius * math.sin(a);
                    return Positioned(
                      left: cx - 24,
                      top: cy - 24,
                      width: 48,
                      height: 48,
                      child: _RadarMarker(
                        category: categories[i],
                        progress: progress,
                        threshold: 0.05 + i * 0.14,
                      ),
                    );
                  },
                ),

              // Titik "Kamu" (halo berdenyut pakai Transform.scale)
              Positioned(
                left: radius - 28,
                top: radius - 28,
                width: 56,
                height: 56,
                child: AnimatedBuilder(
                  animation: pulse,
                  builder: (_, child) => Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.scale(
                        scale: 1 + pulse.value * 0.9,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primary
                                .withValues(alpha: (1 - pulse.value) * 0.22),
                          ),
                        ),
                      ),
                      child!,
                    ],
                  ),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: radius - 50,
                top: radius + 34,
                width: 100,
                child: Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Kamu',
                      style: TextStyle(
                        fontSize: AppText.caption,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),

              // Label skala
              Positioned(
                right: size * 0.07,
                bottom: size * 0.09,
                child: Text(
                  radiusLabel,
                  style: const TextStyle(
                    fontSize: AppText.caption,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RadarMarker extends StatelessWidget {
  const _RadarMarker({
    required this.category,
    required this.progress,
    required this.threshold,
  });

  final BusinessCategory category;
  final Animation<double> progress;
  final double threshold;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      builder: (_, child) {
        final t = ((progress.value - threshold) / 0.12).clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.scale(scale: 0.7 + 0.3 * t, child: child),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: CategoryIcon(category, size: 24, color: AppColors.primary),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({required this.sweep, required this.pulse});

  final double sweep;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    // Latar
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = AppColors.primary.withValues(alpha: 0.06),
    );

    // Cincin & garis silang
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.primary.withValues(alpha: 0.18);
    for (final f in const [1.0, 0.72, 0.48, 0.24]) {
      canvas.drawCircle(center, radius * f, ring);
    }
    canvas.drawLine(
      Offset(center.dx - radius, center.dy),
      Offset(center.dx + radius, center.dy),
      ring,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      ring,
    );

    // Gelombang denyut
    canvas.drawCircle(
      center,
      radius * pulse,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.primary.withValues(alpha: (1 - pulse) * 0.35),
    );

    // Sapuan (sudut 0 = jam 12, searah jarum jam)
    final angle = sweep * 2 * math.pi - math.pi / 2;
    const sector = math.pi * 0.42;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final shader = SweepGradient(
      startAngle: 0,
      endAngle: sector,
      colors: [
        AppColors.primary.withValues(alpha: 0.0),
        AppColors.primary.withValues(alpha: 0.38),
      ],
      transform: GradientRotation(angle - sector),
    ).createShader(rect);
    canvas.drawArc(rect, angle - sector, sector, true, Paint()..shader = shader);

    // Garis depan sapuan
    canvas.drawLine(
      center,
      Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      ),
      Paint()
        ..color = AppColors.primary
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) =>
      old.sweep != sweep || old.pulse != pulse;
}
