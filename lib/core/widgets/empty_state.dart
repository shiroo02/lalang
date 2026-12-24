import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Keadaan kosong / terkunci / lokasi mati: ikon dalam lingkaran, judul,
/// penjelasan, lalu [actions]. Tidak menggulir sendiri.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String? message;

  /// Biasanya `PrimaryButton`, lalu `SecondaryButton` / tautan.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 56,
          backgroundColor: AppColors.primaryLight.withValues(alpha: 0.6),
          child: CircleAvatar(
            radius: 38,
            backgroundColor: AppColors.primaryLight,
            child: Icon(icon, size: 40, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: AppText.title,
            height: 1.25,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        if (message != null) ...[
          const SizedBox(height: 10),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: AppText.body,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
        if (actions.isNotEmpty) const SizedBox(height: 24),
        for (final (i, action) in actions.indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          action,
        ],
      ],
    );
  }
}
