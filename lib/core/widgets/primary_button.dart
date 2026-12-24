import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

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
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool isLoading;
  /// Tinggi minimum; bertambah bila teksnya dua baris.
  final double height;

  /// Merah, untuk keluar, melaporkan, atau menghapus.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final alpha = enabled ? 1.0 : 0.4;
    final color = danger ? AppColors.error : AppColors.primary;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leadingIcon != null) ...[
          Icon(leadingIcon, size: 20),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(label, maxLines: 2, textAlign: TextAlign.center),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: height),
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: alpha),
            (danger ? color : AppColors.primaryDark).withValues(alpha: alpha),
          ],
        ),
        shadows: [
          if (enabled)
            BoxShadow(
              color: color.withValues(alpha: 0.25),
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          // Dari tema, agar tetap memakai Inter.
          textStyle: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(fontSize: AppText.button, fontWeight: FontWeight.w600),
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
                      // heightFactor: tombol tidak boleh mengisi seluruh tinggi layar.
                      Expanded(child: Center(heightFactor: 1, child: content)),
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.white,
                        foregroundColor: color,
                        child: Icon(trailingIcon, size: 18),
                      ),
                    ],
                  ),
      ),
    );
  }
}
