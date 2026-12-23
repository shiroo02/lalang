import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Tombol biru utama (full width) yang dipakai di semua layar: pil bergradien.
/// [trailingIcon] tampil dalam lingkaran putih di ujung kanan.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.trailingIcon,
    this.isLoading = false,
    this.height = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool isLoading;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final alpha = enabled ? 1.0 : 0.4;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leadingIcon != null) ...[
          Icon(leadingIcon, size: 20),
          const SizedBox(width: 8),
        ],
        // Mengecil bila tombol sempit (mis. dua tombol berdampingan).
        Flexible(
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      height: height,
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: alpha),
            AppColors.primaryDark.withValues(alpha: alpha),
          ],
        ),
        shadows: [
          if (enabled)
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.transparent,
          disabledForegroundColor: Colors.white,
          shadowColor: Colors.transparent,
          elevation: 0,
          shape: const StadiumBorder(),
          padding: trailingIcon == null
              ? null
              : const EdgeInsets.symmetric(horizontal: 12),
          // Dari tema, agar tetap memakai Inter.
          textStyle: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : trailingIcon == null
                ? content
                : Row(
                    children: [
                      const SizedBox(width: 32), // penyeimbang lingkaran ikon
                      Expanded(child: Center(child: content)),
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primary,
                        child: Icon(trailingIcon, size: 18),
                      ),
                    ],
                  ),
      ),
    );
  }
}
