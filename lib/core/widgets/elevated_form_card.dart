import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Kartu putih untuk isi/form di bawah `LalangHero`. Letakkan tepat setelah
/// hero dalam satu Column; kartu naik menimpa hero.
class ElevatedFormCard extends StatelessWidget {
  const ElevatedFormCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });

  final Widget child;

  /// Lebih sempit (16) bila isinya kartu lagi.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -24),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}
