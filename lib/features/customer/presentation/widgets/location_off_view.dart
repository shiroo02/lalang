import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';

/// Tampilan "Lokasi Tidak Aktif" (GPS mati / izin ditolak).
class LocationOffView extends StatelessWidget {
  const LocationOffView({
    super.key,
    required this.onActivateGps,
    required this.onManualPoint,
    this.errorMessage,
    this.isLoading = false,
  });

  final VoidCallback onActivateGps;
  final VoidCallback onManualPoint;

  /// Penyebab kegagalan dari LocationService (opsional).
  final String? errorMessage;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        children: [
          const _LocationOffIllustration(),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.errorLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 7, color: AppColors.error),
                SizedBox(width: 6),
                Text(
                  'Lokasi belum terdeteksi',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.error,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Lokasi Tidak Aktif',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Aktifkan GPS atau izinkan akses lokasi agar Lalang dapat '
            'memindai UMKM di sekitar Anda.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.error,
                ),
              ),
            ),
          ],
          const SizedBox(height: 28),
          PrimaryButton(
            label: 'Aktifkan GPS',
            leadingIcon: Icons.my_location,
            isLoading: isLoading,
            onPressed: onActivateGps,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onManualPoint,
            child: const Text(
              'Atur Titik Lokasi Manual di Peta',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                Icon(Icons.shield_outlined, color: AppColors.primary, size: 22),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Izinkan akses lokasi di pengaturan perangkat untuk '
                    'menemukan usaha terdekat.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationOffIllustration extends StatelessWidget {
  const _LocationOffIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      height: 250,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Lingkaran latar
          Positioned(
            top: 0,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryLight.withValues(alpha: 0.7),
              ),
            ),
          ),
          // Kartu peta
          Positioned(
            bottom: 30,
            child: Container(
              width: 250,
              height: 120,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xFFE2ECFA),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFD3E1F5)),
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: 40,
                    top: 0,
                    bottom: 0,
                    width: 14,
                    child: const ColoredBox(color: Colors.white),
                  ),
                  Positioned(
                    right: 40,
                    top: 0,
                    bottom: 0,
                    width: 14,
                    child: const ColoredBox(color: Colors.white),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 46,
                    height: 12,
                    child: const ColoredBox(color: Colors.white),
                  ),
                  Positioned(
                    left: 66,
                    bottom: 14,
                    width: 28,
                    height: 20,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.mapPark,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 14,
                    width: 28,
                    height: 20,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.mapPark,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Bayangan pin
          Positioned(
            bottom: 62,
            child: Container(
              width: 80,
              height: 14,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                color: AppColors.primary.withValues(alpha: 0.25),
              ),
            ),
          ),
          // Pin
          const Positioned(
            top: 28,
            child: SizedBox(
              width: 112,
              height: 150,
              child: CustomPaint(painter: _PinPainter()),
            ),
          ),
          // Badge silang merah
          Positioned(
            top: 110,
            right: 62,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 22),
            ),
          ),
          // Titik dekorasi
          Positioned(
            left: 18,
            top: 38,
            child: _dot(8),
          ),
          Positioned(
            right: 18,
            top: 46,
            child: _dot(10),
          ),
        ],
      ),
    );
  }

  Widget _dot(double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary.withValues(alpha: 0.25),
        ),
      );
}

class _PinPainter extends CustomPainter {
  const _PinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final cx = size.width / 2;

    final head = Path()
      ..addOval(Rect.fromCircle(center: Offset(cx, r), radius: r));
    final tail = Path()
      ..moveTo(cx - r * 0.82, r + r * 0.58)
      ..lineTo(cx, size.height)
      ..lineTo(cx + r * 0.82, r + r * 0.58)
      ..close();
    final pin = Path.combine(PathOperation.union, head, tail);

    canvas.drawPath(pin, Paint()..color = AppColors.primary);
    canvas.drawCircle(Offset(cx, r), r * 0.46, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
