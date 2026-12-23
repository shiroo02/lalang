import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Ikon + nama aplikasi berwarna putih, untuk di atas `LalangHero`.
class LalangBrand extends StatelessWidget {
  const LalangBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          child: const Icon(Icons.location_on, color: AppColors.accentOrange),
        ),
        const SizedBox(width: 10),
        const Text(
          'Lalang',
          textScaler: TextScaler.noScaling, // bagian dari logo
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
