import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../models/umkm.dart';

/// Chip "Buka" hijau / "Tutup" abu.
class OpenStatusChip extends StatelessWidget {
  const OpenStatusChip(this.umkm, {super.key});

  final Umkm umkm;

  @override
  Widget build(BuildContext context) {
    final closed = umkm.statusLabel == 'Tutup';
    return StatusChip(
      label: umkm.statusLabel,
      background: closed ? AppColors.fieldFill : AppColors.successLight,
      foreground: closed ? AppColors.textSecondary : AppColors.success,
    );
  }
}
