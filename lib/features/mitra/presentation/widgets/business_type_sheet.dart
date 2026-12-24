import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../models/business_type.dart';

/// Bottom sheet "Jenis lapak" (toko tetap / keliling). Mengembalikan pilihan
/// atau null jika ditutup.
Future<BusinessType?> showBusinessTypeSheet(BuildContext context) {
  return AppSheet.show<BusinessType>(
    context,
    AppSheet(
      title: 'Jenis lapak baru',
      subtitle: 'Pilih sesuai cara usahamu melayani pelanggan.',
      child: Column(
        children: [
        for (final type in BusinessType.values) ...[
          Material(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.pop(context, type),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(type.icon, color: Colors.white),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            type.title,
                            style: const TextStyle(
                              fontSize: AppText.button,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            type.subtitle,
                            style: const TextStyle(
                              fontSize: AppText.caption,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        ],
      ),
    ),
  );
}
