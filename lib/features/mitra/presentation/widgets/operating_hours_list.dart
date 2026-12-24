import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_switch.dart';
import '../../models/day_schedule.dart';

/// Jam operasional Senin–Minggu: jam buka–tutup dan switch aktif/libur.
class OperatingHoursList extends StatelessWidget {
  const OperatingHoursList({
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
    return Column(
      children: [
        for (final (i, day) in schedule.indexed) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  // Wrap: jam turun ke baris baru bila teks diperbesar.
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 64),
                        child: Text(
                          day.name,
                          style: const TextStyle(
                            fontSize: AppText.body,
                            fontWeight: FontWeight.w600,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                      if (day.active) ...[
                        _TimeChip(
                          label: 'Jam buka ${day.name}',
                          time: day.open,
                          onTap: () => onPickTime(i, true),
                        ),
                        const Text('–'),
                        _TimeChip(
                          label: 'Jam tutup ${day.name}',
                          time: day.close,
                          onTap: () => onPickTime(i, false),
                        ),
                      ] else
                        const Text(
                          'Libur',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                    ],
                  ),
                ),
                AppSwitch(
                  value: day.active,
                  onChanged: (v) => onToggle(i, v),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({
    required this.label,
    required this.time,
    required this.onTap,
  });

  /// Dibacakan pembaca layar dan tampil saat ditekan lama.
  final String label;
  final TimeOfDay time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Material(
        color: AppColors.fieldFill,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            child: Text(
              Formatters.time(time),
              style: const TextStyle(
                fontSize: AppText.body,
                fontWeight: FontWeight.w600,
                color: AppColors.navy,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
