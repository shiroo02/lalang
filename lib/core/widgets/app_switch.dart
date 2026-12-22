import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Pembungkus `Switch` bawaan Flutter dengan warna sesuai desain:
/// hijau saat aktif, abu-abu saat mati, thumb putih.
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = AppColors.success,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Ganti ke AppColors.primary jika ingin versi biru.
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return Switch(
      value: value,
      onChanged: onChanged,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? activeColor
            : AppColors.switchOff,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      // Ikon transparan membuat thumb tetap besar saat mati (seperti desain).
      thumbIcon: const WidgetStatePropertyAll<Icon?>(
        Icon(Icons.circle, color: Colors.transparent),
      ),
    );
  }
}
