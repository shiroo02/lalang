import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';

/// Grafik batang sederhana (batang tertinggi disorot biru penuh).
class BarChart extends StatelessWidget {
  const BarChart({
    super.key,
    required this.title,
    required this.unit,
    required this.labels,
    required this.values,
  });

  final String title;
  final String unit;
  final List<String> labels;
  final List<int> values;

  static const double _barMaxHeight = 120;

  @override
  Widget build(BuildContext context) {
    final maxValue = values.isEmpty ? 1 : values.reduce(math.max);
    final highlight = values.isEmpty ? -1 : values.indexOf(maxValue);

    return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: AppText.button,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                unit,
                style: const TextStyle(
                  fontSize: AppText.caption,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            // Batang + angka di atasnya, yang ikut membesar.
            height: _barMaxHeight + MediaQuery.textScalerOf(context).scale(26),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < values.length; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${values[i]}',
                          style: const TextStyle(
                            fontSize: AppText.caption,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            begin: 0,
                            end: maxValue == 0 ? 0 : values[i] / maxValue,
                          ),
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOutCubic,
                          builder: (_, t, __) => Container(
                            width: 26,
                            height: math.max(6.0, _barMaxHeight * t),
                            decoration: BoxDecoration(
                              color: i == highlight
                                  ? AppColors.primary
                                  : const Color(0xFFA9C8FF),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final label in labels)
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: AppText.caption,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
    );
  }
}
