import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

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
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          side: const BorderSide(color: AppColors.border),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          // Dari tema, agar tetap memakai Inter.
          textStyle: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
            ],
            // Mengecil bila tombol sempit (mis. dua tombol berdampingan).
            Flexible(
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
            ),
          ],
        ),
      ),
    );
  }
}
