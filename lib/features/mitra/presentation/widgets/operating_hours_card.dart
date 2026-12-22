import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_switch.dart';
import '../../models/day_schedule.dart';
import 'time_select_field.dart';

/// Card jam operasional Senin–Minggu (switch aktif/libur + jam buka/tutup).
class OperatingHoursCard extends StatelessWidget {
  const OperatingHoursCard({
    super.key,
    required this.schedule,
    required this.onToggle,
    required this.onPickTime,
  });

  final List<DaySchedule> schedule;
  final void Function(int index, bool active) onToggle;

  /// `isOpen = true` untuk jam buka, `false` untuk jam tutup.
  final void Function(int index, bool isOpen) onPickTime;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < schedule.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          schedule[i].name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                      Text(
                        schedule[i].active ? 'Aktif' : 'Libur',
                        style: TextStyle(
                          fontSize: 13,
                          color: schedule[i].active
                              ? AppColors.success
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppSwitch(
                        value: schedule[i].active,
                        onChanged: (v) => onToggle(i, v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TimeSelectField(
                          label: 'Buka',
                          time: schedule[i].open,
                          enabled: schedule[i].active,
                          onTap: () => onPickTime(i, true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TimeSelectField(
                          label: 'Tutup',
                          time: schedule[i].close,
                          enabled: schedule[i].active,
                          onTap: () => onPickTime(i, false),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (i < schedule.length - 1)
              const Divider(height: 1, color: AppColors.border),
          ],
        ],
      ),
    );
  }
}
