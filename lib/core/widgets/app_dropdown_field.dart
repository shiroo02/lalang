import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Dropdown bergaya sama dengan AppTextField.
class AppDropdownField extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.items,
    required this.onChanged,
    this.label,
    this.hint = 'Pilih salah satu',
    this.initialValue,
    this.validator,
    this.fillColor = AppColors.fieldFill,
    this.borderColor = Colors.transparent,
  });

  final String? label;
  final String hint;
  final List<String> items;
  final String? initialValue;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;
  final Color fillColor;
  final Color borderColor;

  OutlineInputBorder _border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: const TextStyle(
              fontSize: AppText.body,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 8),
        ],
        DropdownButtonFormField<String>(
          initialValue: initialValue,
          isExpanded: true,
          onChanged: onChanged,
          validator: validator,
          borderRadius: BorderRadius.circular(16),
          dropdownColor: Colors.white,
          icon: const Icon(
            Icons.keyboard_arrow_down,
            color: AppColors.textSecondary,
          ),
          style: const TextStyle(fontSize: AppText.body, color: AppColors.navy),
          hint: Text(
            hint,
            style: const TextStyle(
              fontSize: AppText.body,
              color: AppColors.textSecondary,
            ),
          ),
          items: [
            for (final item in items)
              DropdownMenuItem<String>(value: item, child: Text(item)),
          ],
          decoration: InputDecoration(
            filled: true,
            fillColor: fillColor,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            border: _border(borderColor),
            enabledBorder: _border(borderColor),
            focusedBorder: _border(AppColors.primary, 1.5),
            errorBorder: _border(AppColors.error),
            focusedErrorBorder: _border(AppColors.error, 1.5),
            errorStyle: const TextStyle(fontSize: AppText.caption, color: AppColors.error),
          ),
        ),
      ],
    );
  }
}
