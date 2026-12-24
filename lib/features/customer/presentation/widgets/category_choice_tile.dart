import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../models/business_category.dart';
import 'category_icon.dart';

/// Ubin pilihan kategori dengan centang di pojok (multi-select).
class CategoryChoiceTile extends StatelessWidget {
  const CategoryChoiceTile({
    super.key,
    required this.category,
    required this.selected,
    required this.onChanged,
  });

  final BusinessCategory category;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!selected),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minHeight: 92),
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              // Ketukan ditangani oleh seluruh ubin, bukan checkbox-nya.
              child: IgnorePointer(
                child: SizedBox.square(
                  dimension: 20,
                  child: Checkbox(
                    value: selected,
                    onChanged: (_) {},
                    activeColor: AppColors.primary,
                    checkColor: Colors.white,
                    side: const BorderSide(color: AppColors.border, width: 1.5),
                    shape: const CircleBorder(),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ),
            CategoryIcon(
              category,
              size: 24,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(height: 6),
            // Selalu setinggi dua baris agar semua ubin sama tinggi.
            SizedBox(
              height: MediaQuery.textScalerOf(
                context,
              ).scale(AppText.caption * 1.25 * 2).ceilToDouble(),
              child: Center(
                child: Text(
                  category.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: AppText.caption,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
