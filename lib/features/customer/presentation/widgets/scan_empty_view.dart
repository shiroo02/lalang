import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';

/// Tampilan "Yah, belum ada lapak di dekat sini." (hasil scan kosong).
class ScanEmptyView extends StatelessWidget {
  const ScanEmptyView({super.key, required this.onEnlargeRadius});

  final VoidCallback onEnlargeRadius;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _EmptyRadarIllustration(),
            const SizedBox(height: 24),
            const Text(
              'Yah, belum ada lapak di dekat sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                height: 1.25,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Tidak ada UMKM atau jasa yang ditemukan dalam radius ini. '
              'Coba perbesar jangkauan radius scan kamu.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: 'Perbesar Radius Scan',
              onPressed: onEnlargeRadius,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyRadarIllustration extends StatelessWidget {
  const _EmptyRadarIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 230,
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 200,
            height: 200,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFF0F4FA),
            ),
          ),
          Container(
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryLight.withValues(alpha: 0.8),
            ),
          ),
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFB4BDCB), width: 2),
            ),
          ),
          const SizedBox(
            width: 200,
            height: 200,
            child: CustomPaint(painter: _HandsPainter()),
          ),
          Positioned(
            right: 40,
            bottom: 38,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border, width: 2),
              ),
              child: const Icon(
                Icons.close,
                color: AppColors.textSecondary,
                size: 26,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HandsPainter extends CustomPainter {
  const _HandsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final paint = Paint()
      ..color = const Color(0xFFB4BDCB)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c, Offset(c.dx, c.dy - 62), paint);
    canvas.drawLine(c, Offset(c.dx + 44, c.dy - 44), paint);
    canvas.drawCircle(c, 5, Paint()..color = const Color(0xFFB4BDCB));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
