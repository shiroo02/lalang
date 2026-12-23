import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Tiga kotak angka sejajar: dilihat, klik rute, dan klik WhatsApp.
class StatTiles extends StatelessWidget {
  const StatTiles({
    super.key,
    required this.views,
    required this.routeClicks,
    required this.waClicks,
    this.labels = const ['Dilihat', 'Klik rute', 'Klik WA'],
  });

  final int views;
  final int routeClicks;
  final int waClicks;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      (Icons.visibility_outlined, AppColors.primary, views),
      (Icons.alt_route, AppColors.accentOrange, routeClicks),
      (Icons.chat_outlined, AppColors.success, waClicks),
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (icon, color, value)) in tiles.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: color.withValues(alpha: 0.12),
                      child: Icon(icon, size: 18, color: color),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$value',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      labels[i],
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
