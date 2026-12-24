import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Tombol pil bergaris tepi, pendamping `PrimaryButton`.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.height = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  /// Tinggi minimum; bertambah bila teksnya dua baris.
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: height),
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          side: const BorderSide(color: AppColors.border),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          // Dari tema, agar tetap memakai Inter.
          textStyle: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(fontSize: AppText.button, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(label, maxLines: 2, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}
