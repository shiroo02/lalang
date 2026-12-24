import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../../core/widgets/status_chip.dart';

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
    return Column(
      children: [
        EmptyState(
          icon: Icons.location_off_outlined,
          title: 'Lokasi Tidak Aktif',
          message:
              'Aktifkan GPS atau izinkan akses lokasi agar Lalang dapat '
              'memindai UMKM di sekitar Anda.',
          actions: [
            const StatusChip(
                label: 'Lokasi belum terdeteksi',
                icon: Icons.error_outline,
                background: AppColors.errorLight,
                foreground: AppColors.error,
              ),
            if (errorMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: AppText.body,
                    height: 1.4,
                    color: AppColors.error,
                  ),
                ),
              ),
            PrimaryButton(
              label: 'Aktifkan GPS',
              trailingIcon: Icons.my_location,
              isLoading: isLoading,
              onPressed: onActivateGps,
            ),
            SecondaryButton(
              label: 'Atur Titik Lokasi Manual di Peta',
              leadingIcon: Icons.map_outlined,
              onPressed: onManualPoint,
            ),
          ],
        ),
        const SizedBox(height: 20),
        const InfoBanner(
          text:
              'Izinkan akses lokasi di pengaturan perangkat untuk '
              'menemukan usaha terdekat.',
        ),
      ],
    );
  }
}
