import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Tombol bulat putih untuk kontrol peta (zoom, lokasi saya).
class MapControlButton extends StatelessWidget {
  const MapControlButton({super.key, required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black26,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 22, color: AppColors.primary),
        ),
      ),
    );
  }
}
