import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../models/business_category.dart';

/// Deretan chip kategori yang dipilih (layar memindai & hasil scan).
class ScanFilterChips extends StatelessWidget {
  const ScanFilterChips({super.key, required this.categories});

  final List<BusinessCategory> categories;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final c in categories)
          StatusChip(
            label: c.label,
            background: AppColors.primaryLight,
            foreground: AppColors.primary,
          ),
      ],
    );
  }
}
