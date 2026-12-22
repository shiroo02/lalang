import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Tampilkan label keterangan "contoh / usulan" seperti di desain.
/// Ubah ke `false` untuk menyembunyikan semuanya sekaligus (mis. saat rilis).
const bool kShowDemoLabels = true;

class DemoLabel extends StatelessWidget {
  const DemoLabel(this.text, {super.key, this.bottomGap = 12});

  final String text;
  final double bottomGap;

  @override
  Widget build(BuildContext context) {
    if (!kShowDemoLabels) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          letterSpacing: 0.6,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
