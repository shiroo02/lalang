import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Logo Lalang untuk header (menggantikan ikon koordinat).
/// File: assets/images/lalang_logo.png — jika belum ada, tampil ikon pin.
class LalangLogoMark extends StatelessWidget {
  const LalangLogoMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/images/lalang_logo.png',
        fit: BoxFit.contain,
        semanticLabel: 'Logo Lalang',
        errorBuilder: (_, __, ___) => Container(
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.pin_drop_outlined, color: AppColors.primary),
        ),
      ),
    );
  }
}
