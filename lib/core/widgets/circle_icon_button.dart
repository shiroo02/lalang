import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Tombol ikon bulat putih di atas hero, foto, atau peta.
/// [flat] untuk di atas latar putih (tanpa bayangan, abu muda).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color = AppColors.navy,
    this.flat = false,
  });

  /// Tombol kembali baku.
  CircleIconButton.back(BuildContext context, {super.key, this.flat = false})
      : icon = Icons.arrow_back,
        tooltip = 'Kembali',
        color = AppColors.navy,
        onPressed = (() => Navigator.maybePop(context));

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color color;
  final bool flat;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: flat ? AppColors.fieldFill : Colors.white,
        foregroundColor: color,
        fixedSize: const Size.square(44),
        elevation: flat ? 0 : 2,
        shadowColor: Colors.black26,
        side: flat ? const BorderSide(color: AppColors.border) : null,
      ),
      icon: Icon(icon, size: 22),
    );
  }
}
