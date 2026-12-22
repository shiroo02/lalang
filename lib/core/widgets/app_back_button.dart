import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Tombol kembali kotak bergaris tepi di pojok kiri atas.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onPressed ?? () => Navigator.maybePop(context),
        child: const SizedBox(
          width: 48,
          height: 48,
          child: Icon(Icons.arrow_back, size: 22, color: AppColors.navy),
        ),
      ),
    );
  }
}
