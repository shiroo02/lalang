import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Ikon + nama aplikasi (header kecil di layar autentikasi).
class LalangBrand extends StatelessWidget {
  const LalangBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color.fromARGB(255, 0, 102, 255),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.pin_drop_outlined, color: Colors.white),
        ),
        const SizedBox(width: 12),
        const Text(
          'Lalang',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
      ],
    );
  }
}
