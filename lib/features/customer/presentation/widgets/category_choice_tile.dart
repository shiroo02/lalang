import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../models/business_category.dart';
import 'category_icon.dart';

/// Ubin pilihan kategori dengan Checkbox di kanan (multi-select).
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
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            CategoryIcon(
              category,
              size: 21,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  category.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.primary : AppColors.navy,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            // Ketukan ditangani oleh seluruh ubin, bukan checkbox-nya.
            IgnorePointer(
              child: Transform.scale(
                scale: 1.15,
                child: Checkbox(
                  value: selected,
                  onChanged: (_) {},
                  activeColor: AppColors.primary,
                  checkColor: Colors.white,
                  side: const BorderSide(color: AppColors.border, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
